#!/usr/bin/env bash
# kit-pr-body.py: the PR body's changed-files tree and database table
# (docs/work/pr-human-body/plan.md, PB1-PB14).

set -uo pipefail

HOOKS_DIR="${HOOKS_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)}"
SCRIPT="$HOOKS_DIR/kit-pr-body.py"
FAILURES=0
CASES=0
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 GIT_OPTIONAL_LOCKS=0
SCRATCH="$(mktemp -d)"
trap 'rm -r "$SCRATCH"' EXIT
export XDG_CONFIG_HOME="$SCRATCH/.config"

OUT=""
ERR=""
RC=0
REPO=""

fail() {
    printf 'FAIL %s: %s\n' "$1" "$2" >&2
    FAILURES=$((FAILURES + 1))
}

# repo: a fresh repository on main with one seed commit; sets REPO.
repo() {
    CASES=$((CASES + 1))
    REPO="$SCRATCH/case-$CASES"
    git init -q -b main "$REPO"
    git -C "$REPO" config user.name kit-test
    git -C "$REPO" config user.email kit-test@example.invalid
    git -C "$REPO" config commit.gpgsign false
    printf 'seed\n' >"$REPO/seed.txt"
    git -C "$REPO" add -A
    git -C "$REPO" commit -q -m seed
}

# put <path> <printf %b content>: write one file in REPO.
put() {
    mkdir -p "$(dirname "$REPO/$1")"
    printf '%b' "$2" >"$REPO/$1"
}

commit() {
    git -C "$REPO" add -A
    git -C "$REPO" commit -q -m "$1"
}

feat() {
    git -C "$REPO" switch -q -c feat
}

# run <args…>: the script from REPO; a missing script is 127.
run() {
    local errf="$SCRATCH/stderr"
    if [[ ! -f "$SCRIPT" ]]; then
        OUT=""
        ERR="kit-pr-body.py missing"
        RC=127
        return
    fi
    OUT="$(cd "$REPO" && python3 "$SCRIPT" "$@" 2>"$errf")"
    RC=$?
    ERR="$(cat "$errf")"
}

ok_or_fail() {
    [[ "$RC" -eq 0 ]] || { fail "$1" "exit $RC (stderr: $ERR)"; return 1; }
}

has_line() {
    grep -Fxq -- "$2" <<<"$OUT" || fail "$1" "no line [$2] in [$OUT]"
}

lacks() {
    ! grep -Fq -- "$2" <<<"$OUT" || fail "$1" "found [$2] in [$OUT]"
}

# db_rows: the data rows of the Database table, one per line.
db_rows() {
    sed -n '/^### Database$/,$p' <<<"$OUT" | grep '^| ' | tail -n +3
}

TABLE_HEAD='| Table | Change | Detail | RLS | Rollback |
| --- | --- | --- | --- | --- |'

# PB1, PB2: the tree fixture (added, modified, deleted, renamed, binary).
repo
put README.md 'a\nb\nc\n'
put docs/old.md 'old one\nold two\n'
put src/gone.ts 'gone 1\ngone 2\ngone 3\ngone 4\n'
put assets/logo.png '\x89PNG\x00\x01'
commit base
feat
put README.md 'a\nB\nc\n'
put src/app/new.ts 'new A\nnew B\nnew C\nnew D\nnew E\n'
git -C "$REPO" rm -q src/gone.ts
git -C "$REPO" mv docs/old.md docs/guide.md
put assets/logo.png '\x89PNG\x00\x02'
commit change
run --base main
WANT='### Changed files

```text
.
├── README.md  +1 −1
├── assets/
│   └── logo.png  bin
├── docs/
│   └── old.md → guide.md  +0 −0
└── src/
    ├── app/
    │   └── new.ts  +5 −0
    └── gone.ts  deleted
```'
if ok_or_fail PB1; then
    [[ "$OUT" == "$WANT" ]] || fail PB1 "tree was [$OUT], want [$WANT]"
fi
lacks PB2 '### Database'

# PB3: CREATE TABLE with an FK, RLS and 2 policies, with a real DOWN.
repo
feat
put supabase/migrations/20261129100000_create_notes.sql '-- UP
BEGIN;
CREATE TABLE notes (
  id uuid PRIMARY KEY,
  owner_id uuid NOT NULL REFERENCES users(id),
  body text
);
ALTER TABLE notes ENABLE ROW LEVEL SECURITY;
CREATE POLICY notes_select ON notes FOR SELECT USING (owner_id = auth.uid());
CREATE POLICY notes_insert ON notes FOR INSERT WITH CHECK (owner_id = auth.uid());
COMMIT;
-- DOWN
BEGIN;
DROP TABLE notes;
COMMIT;
'
commit migration
run --base main
WANT="### Database

$TABLE_HEAD
| notes | create | id, owner_id → users(id), body | on, 2 policies | ✔ |"
if ok_or_fail PB3; then
    [[ "$OUT" == *$'\n\n'"$WANT" ]] || fail PB3 "output was [$OUT], want it to end with [$WANT]"
fi

# PB4: DROP COLUMN with an empty DOWN template.
repo
feat
put db/migrations/20261129110000_drop_legacy.sql '-- UP
BEGIN;
ALTER TABLE profiles DROP COLUMN legacy_flag;
COMMIT;
-- DOWN
BEGIN;
-- Rollback
COMMIT;
'
commit migration
run --base main
if ok_or_fail PB4; then
    [[ "$(db_rows)" == '| profiles | alter | drop legacy_flag | — | ✘ |' ]] \
        || fail PB4 "rows were [$(db_rows)]"
fi

# PB5: an unrecognised statement gives an other row.
repo
feat
put migrations/20261129120000_index.sql 'CREATE INDEX notes_owner_idx ON notes (owner_id);\n'
commit migration
run --base main
if ok_or_fail PB5; then
    [[ "$(db_rows)" == '| — | other | migrations/20261129120000_index.sql: CREATE INDEX | — | ✘ |' ]] \
        || fail PB5 "rows were [$(db_rows)]"
fi

# PB6: .sql outside migrations/ and a non-sql file under migrations/.
repo
feat
put docs/schema.sql 'CREATE TABLE x (id int);\n'
put migrations/notes.md 'notes\n'
commit files
run --base main
if ok_or_fail PB6; then
    lacks PB6 '### Database'
    has_line PB6 '│   └── schema.sql  +1 −0'
    has_line PB6 '    └── notes.md  +1 −0'
fi

# PB7: a dollar-quoted body is not split on its semicolons.
repo
feat
put migrations/20261129130000_fn.sql 'CREATE FUNCTION f() RETURNS int AS $$ BEGIN; RETURN 1; END; $$ LANGUAGE plpgsql;
-- DOWN
DROP FUNCTION f();
'
commit migration
run --base main
if ok_or_fail PB7; then
    [[ "$(db_rows)" == '| — | other | migrations/20261129130000_fn.sql: CREATE FUNCTION | — | ✔ |' ]] \
        || fail PB7 "rows were [$(db_rows)]"
fi

# PB8: one table in two files merges into one row; one file has no DOWN.
repo
feat
put migrations/1_a.sql 'ALTER TABLE notes ADD COLUMN title text;
-- DOWN
ALTER TABLE notes DROP COLUMN title;
'
put migrations/2_b.sql 'ALTER TABLE notes DROP COLUMN body;\n'
commit migrations
run --base main
if ok_or_fail PB8; then
    [[ "$(db_rows)" == '| notes | alter | add title, drop body | — | ✘ |' ]] \
        || fail PB8 "rows were [$(db_rows)]"
fi

# PB9: DROP TABLE and DROP POLICY rows, in statement order.
repo
feat
put migrations/3_c.sql 'DROP TABLE old_logs;
DROP POLICY p ON notes;
-- DOWN
CREATE TABLE old_logs (id int);
'
commit migration
run --base main
if ok_or_fail PB9; then
    [[ "$(db_rows)" == $'| old_logs | drop | — | — | ✔ |\n| notes | rls | — | 1 dropped | ✔ |' ]] \
        || fail PB9 "rows were [$(db_rows)]"
fi

# PB10: a deleted migration file.
repo
put supabase/migrations/0_old.sql 'CREATE TABLE t (id int);\n'
commit base
feat
git -C "$REPO" rm -q supabase/migrations/0_old.sql
commit delete
run --base main
if ok_or_fail PB10; then
    [[ "$(db_rows)" == '| — | other | supabase/migrations/0_old.sql: deleted | — | — |' ]] \
        || fail PB10 "rows were [$(db_rows)]"
    has_line PB10 '        └── 0_old.sql  deleted'
fi

# PB11: an empty diff prints nothing.
repo
feat
run --base main
if ok_or_fail PB11; then
    [[ -z "$OUT" ]] || fail PB11 "stdout not empty: [$OUT]"
fi

# PB12: a path with a space and a non-ASCII letter is shown raw.
repo
feat
put 'docs/é t.md' 'x\n'
commit odd
run --base main
if ok_or_fail PB12; then
    has_line PB12 '    └── é t.md  +1 −0'
fi

# PB13: a base git cannot resolve.
repo
feat
run --base nope
[[ "$RC" -eq 2 ]] || fail PB13 "exit $RC, want 2 (stderr: $ERR)"
[[ -z "$OUT" ]] || fail PB13 "stdout not empty: [$OUT]"
[[ "$ERR" == *'kit-pr-body: cannot diff nope...HEAD'* ]] || fail PB13 "stderr was [$ERR]"

# PB14: commits on the base after the fork are not in the tree.
repo
feat
put feature.md 'f\n'
commit feature
git -C "$REPO" switch -q main
put late.md 'late\n'
commit late
git -C "$REPO" switch -q feat
run --base main
if ok_or_fail PB14; then
    lacks PB14 'late.md'
    has_line PB14 '└── feature.md  +1 −0'
fi

# PB15: a base shaped like an option never reaches git as an option.
repo
feat
run --base=--output="$SCRATCH/pwned"
[[ "$RC" -eq 2 ]] || fail PB15 "exit $RC, want 2 (stderr: $ERR)"
[[ -z "$OUT" ]] || fail PB15 "stdout not empty: [$OUT]"
[[ "$ERR" == *'kit-pr-body: cannot diff'* ]] || fail PB15 "stderr was [$ERR]"
[[ ! -e "$SCRATCH/pwned...HEAD" ]] || fail PB15 "git wrote $SCRATCH/pwned...HEAD"

# PB16: a base of -p is refused.
repo
feat
run --base -p
[[ "$RC" -eq 2 ]] || fail PB16 "exit $RC, want 2 (stderr: $ERR)"
[[ -z "$OUT" ]] || fail PB16 "stdout not empty: [$OUT]"

# migration_rows <id> <path> <content> <want>: one new file, then the Database rows.
migration_rows() {
    repo
    feat
    put "$2" "$3"
    commit migration
    run --base main
    if ok_or_fail "$1"; then
        [[ "$(db_rows)" == "$4" ]] || fail "$1" "rows were [$(db_rows)], want [$4]"
    fi
}

# PB17: a rollback written as the Supabase template writes it counts.
migration_rows PB17 supabase/migrations/20261224100000_notes.sql 'BEGIN;
CREATE TABLE notes (id uuid);
COMMIT;

-- Rollback (manual — DO NOT uncomment in this file):
-- BEGIN;
--   DROP TABLE IF EXISTS notes;
-- COMMIT;
' '| notes | create | id | — | ✔ |'

# PB17 (more): a statement on several commented lines, and a DO block whose body has its own BEGIN.
for body in '--   ALTER TABLE notes\n--     DROP COLUMN title;' "-- DO \$\$\n-- BEGIN\n--   PERFORM cron.unschedule('x');\n-- END \$\$;" \
    '-- CREATE OR REPLACE FUNCTION f() RETURNS trigger LANGUAGE plpgsql AS $function$\n-- BEGIN\n--   NEW.a = 1;\n--   RETURN NEW;\n-- END;\n-- $function$;' \
    "-- DO \$body\$\n-- BEGIN\n--   PERFORM cron.unschedule('x');\n-- END \$body\$;" \
    '--   UPDATE `notes` SET a = 1;' '--   UPDATE "user-notes" SET a = 1;' '--   DROP ROUTINE f();'; do
    migration_rows "PB17 $body" db/migrations/20261224100000_notes.sql \
        "CREATE TABLE notes (id uuid);\n-- Rollback (manual):\n-- BEGIN;\n$body\n-- COMMIT;\n" '| notes | create | id | — | ✔ |'
done

# PB18: a migration written from the core template, as the command ships it.
CORE_SQL="$(awk '/^```sql$/ { on = 1; next } /^```$/ { if (on) exit } on' "$HOOKS_DIR/../commands/database/migration.md" \
    | sed -e 's/^-- DDL.*/CREATE TABLE notes (id uuid);/' -e 's/^--   \.\.\.$/--   DROP TABLE notes;/')"
migration_rows PB18 db/migrations/20261224100000_notes.sql "$CORE_SQL" '| notes | create | id | — | ✔ |'

# PB19: the down markers of runners that skip the section.
for marker in '-- +goose Down' '-- migrate:down' '-- migrate:down transaction:false'; do
    migration_rows "PB19 $marker" db/migrations/20261224100000_notes.sql "CREATE TABLE notes (id uuid);
$marker
DROP TABLE notes;
" '| notes | create | id | — | ✔ |'
done

# PB20: an Alembic revision gives one row, read without importing it.
ALEMBIC_HEAD='"""add lots"""\n\nraise SystemExit("imported")\n\n\ndef upgrade() -> None:\n    op.create_table("lots")\n\n\n'
ALEMBIC=backend/alembic/versions/a1b2_lots.py
migration_rows PB20 "$ALEMBIC" "${ALEMBIC_HEAD}def downgrade() -> None:\n    op.drop_table(\"lots\")\n" \
    "| — | other | $ALEMBIC: Alembic revision | — | ✔ |"

# PB21: a rollback comment that holds no SQL statement is not a rollback.
for body in '-- BEGIN;\n--   ...\n-- COMMIT;' '-- Drop it by hand' '-- restore the backup;' \
    '-- BEGIN;\n--   Drop it by hand\n-- COMMIT;' '-- Drop the column by hand; data is lost'; do
    migration_rows "PB21 $body" db/migrations/20261224100000_notes.sql \
        "CREATE TABLE notes (id uuid);\n-- Rollback (manual):\n$body\n" '| notes | create | id | — | ✘ |'
done

# PB22: live SQL after a commented rollback is still a change.
migration_rows PB22 db/migrations/20261224100000_notes.sql 'CREATE TABLE notes (id uuid);
-- Rollback (manual):
--   DROP TABLE notes;

DROP TABLE legacy;
' '| notes | create | id | — | ✔ |
| legacy | drop | — | — | ✔ |'

# PB23: an Alembic revision that cannot be undone.
for body in 'def downgrade() -> None:\n    pass\n' 'def downgrade() -> None:\n    """No way back."""\n' \
    'def downgrade() -> None:\n    raise NotImplementedError\n' 'def downgrade( -> None:\n' '' \
    'def downgrade() -> None:\n    return\n' 'def downgrade() -> None:\n    return None\n'; do
    migration_rows "PB23 $body" "$ALEMBIC" "$ALEMBIC_HEAD$body" "| — | other | $ALEMBIC: Alembic revision | — | ✘ |"
done
repo
put "$ALEMBIC" 'def downgrade():\n    pass\n'
commit base
feat
git -C "$REPO" rm -q "$ALEMBIC"
commit removed
run --base main
if ok_or_fail 'PB23 deleted'; then
    [[ "$(db_rows)" == "| — | other | $ALEMBIC: deleted | — | — |" ]] || fail 'PB23 deleted' "rows were [$(db_rows)]"
fi

# PB24: other Python files are not migrations.
repo
feat
put backend/alembic/env.py 'def downgrade():\n    pass\n'
put backend/alembic/versions/__init__.py ''
put src/versions/a1b2_lots.py 'def downgrade():\n    pass\n'
commit python
run --base main
if ok_or_fail PB24; then
    lacks PB24 '### Database'
fi

printf 'kit-pr-body: %d cases, %d failures\n' "$CASES" "$FAILURES"
[[ "$FAILURES" -eq 0 ]]
