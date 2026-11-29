# Plan: simpler PR body — changed files tree and database table   (entry: docs/specs/pr-human-body.md · research: docs/work/pr-human-body/research.md · design: n/a)
Token profile: economy
Base: 64979a8

## Skips
- DB: SKIP. The kit repo has no database. The script only reads `.sql` text in the diff.
- Backend: SKIP, there is no server.
- Front / INTERFACE: SKIP. This pass is kit tooling and prompts only.
- Test-first layers (`utils`/`mapper`/`repository`/`services`): none. No file matches the freeze matcher, so the kit's bash fixture suites are written first, observed red, then made green. They are never rewritten after the go.

## Write chain (sequential)
1. `.claude/hooks/test-pr-body.sh` (PB1-PB14), then `git update-index --chmod=+x` on it (it is created 644 and CI calls it directly). Run it with `bash` and observe red: the script is missing.
2. `.claude/hooks/kit-pr-body.py`, until PB1-PB14 are green.
3. `.claude/hooks/test-hooks.sh`: add G22.021 and G22.022 to `run_auto_mode_step5_cases`. They are expected green at once and pin current hook behaviour (research Trap 1).
4. `.claude/hooks/test-workflow-contracts.sh`: the new order checks (PK32, AMC10, the :966 loop, PK72.x, PK71.9/9b). Run them and observe red against the current github.md and ship.md.
5. `.claude/agents/github.md`, `.claude/commands/loop/ship.md`, `README.md:93`, `docs/Claude_Workflows.md:353`, until step 4 is green.
6. `.claude/hooks/kit-doctor.py` `NON_HOOKS` (+`kit-pr-body.py`, +`test-pr-body.sh`), and the `.github/workflows/kit-ci.yml` step for `test-pr-body.sh`.
6b. The allow entry `Bash(python3 .claude/hooks/kit-pr-body.py --base *)`. First HP_WANT in test-workflow-contracts.sh plus its count (observe red), then the expected list in test-install.sh:314, then `.claude/settings.json` and `install.sh` `PROMPT_ALLOWS` (green). The script is read-only and runs before the PR opens, as `kit-health.py` and `--guarded-block` do. Without the entry, an auto ship prompts and blocked-stops (critic F5, confirmed by the verifier).
7. Refactor under green, then all kit gates (kit-lint through uvx, test-hooks, test-pr-body, workflow contracts, kit-doctor, rules floor, test-kit-doctor).

## Parallel lots (inside this track, same tree)
none. Fully sequential, because steps 4 and 5 read each other and step 6 names step 1-2 files.

## Track isolation
- Worktree: none, single track, main tree on `feat/pr-human-body`.
- Shared foundations touched: none from the app list. Kit-wide surfaces touched: the PR template and the contract suite.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/hooks/kit-pr-body.py` | Create | prints `### Changed files` and `### Database` from `git diff <base>...HEAD` |
| `.claude/hooks/test-pr-body.sh` | Create | fixture-repo suite PB1-PB14, mode 100755 |
| `.claude/hooks/test-hooks.sh` | Edit | G22.021 / G22.022: guarded block inside `<details>` |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | PK32, AMC10, :962-971 loop, PK71.9/9b, PK72.x |
| `.claude/agents/github.md` | Edit | new template order, `<details>`, no commit list, rules :55 and :113-115 |
| `.claude/commands/loop/ship.md` | Edit | step 2 of 4bis: run the script, new placement |
| `.claude/hooks/kit-doctor.py` | Edit | `NON_HOOKS` +2 names |
| `.github/workflows/kit-ci.yml` | Edit | one `run:` step for `test-pr-body.sh` |
| `.claude/settings.json` | Edit | `permissions.allow` + `Bash(python3 .claude/hooks/kit-pr-body.py --base *)` (critic F5) |
| `install.sh` | Edit | `PROMPT_ALLOWS` + the same entry |
| `.claude/hooks/test-install.sh` | Edit | :314 the expected allow list + the same entry, and its `length == 30` check at :319 → 31 (critic F11) |
| `README.md` | Edit | :93, the PR body restated without the commit list |
| `docs/Claude_Workflows.md` | Edit | :353, the same |

## Contracts

### `kit-pr-body.py`
- Call: `python3 .claude/hooks/kit-pr-body.py --base <ref>` from the repo root. `--base` is required. ship.md passes `origin/<recorded base>` after `git fetch origin <base>`.
- Reads `git -c core.quotePath=false diff -z --find-renames --numstat <base>...HEAD` and `… --name-status` (three dots, so commits on the base after the fork are ignored). Migration text is read with `git show HEAD:<path>`.
- Prints to stdout, in this order, each section only when it applies:
  1. `### Changed files`, a blank line, then a fenced ```` ```text ```` block: line 1 is `.`, then the tree. Children are sorted by name in codepoint order, directories and files mixed. A directory is shown as `name/`. Connectors are `├── ` / `└── `, with `│   ` / `    ` for nesting. A leaf is `<name>  <stat>`, two spaces before the stat. The stat is `+N −M` (U+2212), or `bin` for a binary file, or `deleted` for a removed file. A rename leaf sits at the new path as `<old> → <new name>`, where `<old>` is the old basename when the directory is unchanged and the old full path otherwise. No `+ ~ -` marker (open question 3).
  2. A blank line, then `### Database`, a blank line, then the table `| Table | Change | Detail | RLS | Rollback |` and `| --- | --- | --- | --- | --- |`.
- Database presence: at least one path in the diff ends in `.sql` and has a segment named exactly `migrations` (open question 7).
- SQL parsing per migration file:
  - The UP part is everything before a line `-- DOWN` (case-insensitive, surrounding spaces trimmed), or the whole file when there is no such line.
  - The text is split on `;`, except inside `'…'` or `$tag$…$tag$`.
  - `BEGIN`, `COMMIT`, empty statements and `--` comments are ignored.
- Rows: one per table, in order of first appearance (files sorted by path, then statement order). A table touched in several files merges into one row.
  - `CREATE TABLE t (…)`: change `create`. Detail lists the columns in order, a column with `REFERENCES r(c)` shown as `col → r(c)`. A table-level `FOREIGN KEY (col) REFERENCES r(c)` marks its column the same way.
  - `ALTER TABLE t ADD [COLUMN] c` / `DROP [COLUMN] c` / `ALTER [COLUMN] c`: change `alter`, detail `add c` / `drop c` / `alter c`, comma-joined.
  - `DROP TABLE t`: change `drop`, detail `—`.
  - `ALTER TABLE t ENABLE ROW LEVEL SECURITY`: RLS gets `on`. `CREATE POLICY p ON t`: +1 policy. `DROP POLICY p ON t`: +1 dropped.
  - The RLS cell is parts joined by `, `: `on`, `N policies` / `1 policy`, `N dropped`. It is `—` when the table has none of them.
  - Change is the kinds in first-seen order, comma-joined. `rls` is used only when the row has no other kind.
  - Rollback is `✔` when every file that touched the table has a `-- DOWN` part holding at least one statement other than `BEGIN`/`COMMIT`/comments, otherwise `✘` (open question 6).
- Unrecognised statements give one row per file, `| — | other | <path>: <first two words of each unrecognised statement, upper-case, comma-joined, de-duplicated> | — | <that file's rollback> |`.
- A deleted migration file gives `| — | other | <path>: deleted | — | — |`.
- Empty diff: stdout is empty, exit 0.
- A git failure (bad base) prints `kit-pr-body: cannot diff <base>...HEAD: <git stderr first line>` to stderr, nothing to stdout, exit 2.
- The output never contains a string that matches `ATTRIBUTION_RE` (enforce-git-workflow.sh:1982).

### PR body template (github.md), the new fixed order
```
<One line: what this does …>
**Where to look**: <1-3 lines: the file or decision to open first; and what you are not sure of, one line each>
**Decided without you**: <auto / released record only>
<python3 .claude/hooks/kit-pr-body.py --base origin/<recorded base> output (after `git fetch origin <base>`), verbatim: ### Changed files, then ### Database when printed>
**Screenshots** — <unchanged>
**Gates**: <one line>
**Plan**: <the path of the user's 3-minute view: docs/work/<slug>/plan.md in `moi`, docs/specs/<slug>.md in `auto`; `/loop:small`: docs/specs/small/<name>.md>
<details><summary>Review details</summary>
(blank line)
**Contract contradiction** · **Frozen cases** · **Open questions** · **Review** · ### Guarded files touched (the block verbatim, never indented)
</details>
```
- `**Uncertain**` and the `- \`<sha>\`` commit list are removed. `<details>` is written only when one of its blocks is non-empty.
- github.md:102 ("Drop `Uncertain`, …") loses `Uncertain`. The four section anchors stay byte for byte: `## PR title and body`, `**Body**: in this order`, `### The rules that make it short`, `The test plan is linked by path` (the section() inputs of PK71.x, PK32, AMC10 and the :962 loop).
- ship.md step 2 (:200-210): it runs the script, writes `**Plan**:` instead of `**Pour toi :**`, and places `Decided without you` after `Where to look`, with `Contract contradiction` and `Guarded files touched` inside `<details>`. The old "after the summary" sentence goes away.
- RLS-only row: Detail `—`. An empty dollar tag `$$` is a `$tag$` with an empty tag.
- Rule :55 becomes "a one-line summary, where to look, then the changed-files tree".
- The rule bullet :113-115 ("One line per commit …") becomes "**No commit list.** The tree is the map; the commits are one click away."
- "No section headers" allows the script's `###` and the guarded block's.

## Test plan (gate — validated before EXECUTE)

### Test-first
none, no file under the freeze matcher.

### Test-after — kit shell fixture suites (written first, observed red, never rewritten)

#### .claude/hooks/test-pr-body.sh (ids PB)
Fixtures follow the test-pr-assets.sh harness: `GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1`, `mktemp -d` scratch, `git init -q -b main`, a user set, `commit.gpgsign false`.

The **tree fixture** has a base commit with `README.md` (3 lines `a`,`b`,`c`), `docs/old.md` (2 lines `old one`, `old two`), `src/gone.ts` (4 lines `gone 1` … `gone 4`) and `assets/logo.png` (bytes `\x89PNG\x00\x01`). Branch `feat` then: changes README line `b`→`B`, adds `src/app/new.ts` (5 lines `new A` … `new E`, sharing no line with `src/gone.ts`, so git pairs no rename), deletes `src/gone.ts`, `git mv docs/old.md docs/guide.md` (content unchanged), and rewrites `assets/logo.png` (bytes `\x89PNG\x00\x02`). Run with `--base main`.

**Core behaviour**
- [ ] PB1 *(red)* tree fixture: stdout is exactly this hand-written block (AC1):
  ````
  ### Changed files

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
  ```
  ````
- [ ] PB2 *(red)* tree fixture (no `.sql` anywhere): stdout holds no `### Database` (AC2)
- [ ] PB3 *(red)* `feat` adds `supabase/migrations/20261129100000_create_notes.sql` = `-- UP` / `BEGIN;` / `CREATE TABLE notes (` / `  id uuid PRIMARY KEY,` / `  owner_id uuid NOT NULL REFERENCES users(id),` / `  body text` / `);` / `ALTER TABLE notes ENABLE ROW LEVEL SECURITY;` / `CREATE POLICY notes_select ON notes FOR SELECT USING (owner_id = auth.uid());` / `CREATE POLICY notes_insert ON notes FOR INSERT WITH CHECK (owner_id = auth.uid());` / `COMMIT;` / `-- DOWN` / `BEGIN;` / `DROP TABLE notes;` / `COMMIT;`. Stdout ends with exactly `### Database` / blank / `| Table | Change | Detail | RLS | Rollback |` / `| --- | --- | --- | --- | --- |` / `| notes | create | id, owner_id → users(id), body | on, 2 policies | ✔ |` (AC3)
- [ ] PB4 *(red)* `feat` adds `db/migrations/20261129110000_drop_legacy.sql` = `-- UP` / `BEGIN;` / `ALTER TABLE profiles DROP COLUMN legacy_flag;` / `COMMIT;` / `-- DOWN` / `BEGIN;` / `-- Rollback` / `COMMIT;`. The table row is exactly `| profiles | alter | drop legacy_flag | — | ✘ |` (AC3, empty DOWN gives ✘)
- [ ] PB5 *(red)* `feat` adds `migrations/20261129120000_index.sql` = `CREATE INDEX notes_owner_idx ON notes (owner_id);`. The table row is exactly `| — | other | migrations/20261129120000_index.sql: CREATE INDEX | — | ✘ |` (AC4)

**Business rules**
- [ ] PB6 *(red)* `feat` adds `docs/schema.sql` (a `CREATE TABLE x (id int);`) and `migrations/notes.md`: no `### Database`, and both files are in the tree
- [ ] PB7 *(red)* `feat` adds `migrations/20261129130000_fn.sql` = `CREATE FUNCTION f() RETURNS int AS $$ BEGIN; RETURN 1; END; $$ LANGUAGE plpgsql;` plus `-- DOWN` / `DROP FUNCTION f();`. The table has exactly one data row `| — | other | migrations/20261129130000_fn.sql: CREATE FUNCTION | — | ✔ |` (the dollar quote is not split)
- [ ] PB8 *(red)* two files, `migrations/1_a.sql` = `ALTER TABLE notes ADD COLUMN title text;` + `-- DOWN` + `ALTER TABLE notes DROP COLUMN title;`, and `migrations/2_b.sql` = `ALTER TABLE notes DROP COLUMN body;` (no DOWN). One row: `| notes | alter | add title, drop body | — | ✘ |`
- [ ] PB9 *(red)* `migrations/3_c.sql` = `DROP TABLE old_logs;` / `DROP POLICY p ON notes;` / `-- DOWN` / `CREATE TABLE old_logs (id int);`. Rows, in order: `| old_logs | drop | — | — | ✔ |` and `| notes | rls | — | 1 dropped | ✔ |`
- [ ] PB10 *(red)* base has `supabase/migrations/0_old.sql`, which `feat` deletes. Row `| — | other | supabase/migrations/0_old.sql: deleted | — | — |`, and the tree leaf `0_old.sql  deleted`

**Edge cases**
- [ ] PB11 *(red)* `feat` with no change against `main` (same commit): stdout empty, exit 0
- [ ] PB12 *(red)* `feat` adds `docs/é t.md` (1 line): the tree carries the leaf `é t.md  +1 −0` raw (no quoting, no octal escapes)
- [ ] PB13 *(red)* `--base nope`: exit 2, stdout empty, stderr contains `kit-pr-body: cannot diff nope...HEAD`
- [ ] PB14 *(red)* after `feat` forks, `main` gets a new commit adding `late.md`: the tree from `--base main` holds no `late.md` (three-dot diff)

#### .claude/hooks/test-hooks.sh — `run_auto_mode_step5_cases`, allow fixture (`$tmp/allow`, after G22.003)
- [ ] G22.021 *(green, pin)* body `Summary.\n\n<details><summary>Review details</summary>\n\n%s\n\n</details>\n` with the expected block: `am_pr` allow (AC6)
- [ ] G22.022 *(green, pin)* the same body with every line of the block indented by two spaces: `am_pr` deny, needle `--guarded-block` (byte for byte still enforced)

#### .claude/hooks/test-workflow-contracts.sh
Shared needle list `pr_order=('<One line: what this does' '**Where to look**' '**Decided without you**' '### Changed files' '### Database' '**Screenshots** —' '**Gates**' '**Plan**:' '<details><summary>Review details</summary>' '**Contract contradiction**' '**Frozen cases**' '**Open questions**' '**Review**' '### Guarded files touched' '</details>')`. Every check below runs on `pr_template`, the `'**Body**: in this order'` … `'### The rules that make it short'` section, never on the whole file.
- [ ] PK32 *(red)* `in_order "$pr_template" "${pr_order[@]}"` (AC5)
- [ ] AMC10 *(red)* the same check under its own id (AC5)
- [ ] PK72 *(red)* the old-order fixture `pr_old` is a literal heredoc of the current template's labels in today's order (summary, Decided, Contract contradiction, Where to look, Pour toi, Uncertain, `- \`<sha>\``, Screenshots, Guarded files touched, Frozen cases, Open questions, Review, Gates). `! in_order "$pr_old" "${pr_order[@]}"`, which proves the pin fails on the old order (AC5)
- [ ] PK72.2 *(red)* `pr_template` lacks `- \`<sha>\`` and lacks `**Uncertain**` (AC5)
- [ ] PK72.3 *(red)* `pr_template` has a blank line right after `<details><summary>Review details</summary>` (the line that follows it in `pr_template` is empty)
- [ ] PK72.8 *(red)* ship.md lacks `the \`**Pour toi :**\` line` and lacks `\`Contract contradiction\` (when any) after the summary`, and has `inside \`<details>\`` (F3)
- [ ] HP-B2 *(red)* `HP_WANT` gains `"Bash(python3 .claude/hooks/kit-pr-body.py --base *)"`, and its exact-count assertion (test-workflow-contracts.sh:~771) goes up by one. It fails until settings.json and install.sh carry the entry (F5)
- [ ] PK72.9 *(red)* github.md, README.md and docs/Claude_Workflows.md lack `Uncertain` outside the `Where to look` placeholder (that is, `grep -c Uncertain` on README.md and Claude_Workflows.md is 0, and github.md holds it only in the `**Where to look**` line, if at all) (F2)
- [ ] PK72.4 *(red)* ship.md has `python3 .claude/hooks/kit-pr-body.py --base`
- [ ] PK72.5 *(red)* github.md has `**No commit list.**` and lacks `one line per commit` (case-insensitive)
- [ ] PK72.6 *(red)* kit-ci.yml has `run: .claude/hooks/test-pr-body.sh`
- [ ] PK72.7 *(red)* README.md and docs/Claude_Workflows.md lack `one line per commit` / `une ligne par commit`
- [ ] :962-971 loop: its needle list becomes `pr_order` (via PK32). The `'one line per commit'` needle at :971 is replaced by `'kit-pr-body.py'` *(red)*
- [ ] PK71.9 rewritten `in_order "$pk_gh_tpl" '**Gates**' '**Plan**:'`, PK71.9b `has_in "$pk_pr" 'the \`**Plan**:\` line'`. PK71.17 is unchanged (the `docs/work/<slug>/plan.md in \`moi\`` text stays in the Plan line) *(red)*

## Vigilance (carried from research)
- The guarded block inside `<details>` stays contiguous and unindented. G22.021/022 pin it, and the hook (`enforce-git-workflow.sh:2164-2187`) is untouched.
- The order checks are scoped to the template section, never the whole github.md (the first occurrence in the rules prose would satisfy them).
- `- \`<sha>\``, `**Uncertain**` and `one line per commit` are gone from github.md, its checks, README.md:93 and Claude_Workflows.md:353. No live prompt still restates the commit list (grep at review).
- `kit-pr-body.py` and `test-pr-body.sh` are in `kit-doctor.py` `NON_HOOKS`. kit-doctor and test-kit-doctor are green.
- numstat: renames through `-z` (no `{a => b}` parsing), binary `-\t-` → `bin`, quotePath false (PB12).
- `<details>` with a blank line after `</summary>` and before `</details>`.
- The script output never matches `ATTRIBUTION_RE`.
- Run ruff and shellcheck through `uvx ruff@0.17.4` and `uvx --from shellcheck-py shellcheck` before ship.
- In `auto`, kit writes are refused (spec auto-mode V8). If EXECUTE hits that deny, it is a blocked stop: no workaround, no shell write.
- The `**Plan**:` line keeps the three real paths PK71.17 pins.
- (critic F1) PB14 is part of step 2's exit, and the diff is three-dot.
- (critic F2/F3) No `Uncertain` and no old "after the summary" placement survive in github.md, ship.md, README.md or Claude_Workflows.md (PK72.8, PK72.9).
- (critic F6) The PB1 fixture contents are disjoint literals, so git pairs no rename.
- (critic F7) `test-pr-body.sh` is tracked 100755 (`git ls-files -s`).
- (critic F8) ship.md and the template both say `--base origin/<base>` after the fetch.
- (critic F9) The four section() anchors of github.md stay byte for byte.
- Hors vue : aucun (critic F4).
- (critic F11) test-install.sh's `length == 30` count moves with the HP_ALLOWS entry.

## Acceptance criteria (carried from the entry artifact)
- [ ] On a fixture repo with added, modified, deleted, renamed and binary files, the tree
      matches a hand-written expected block exactly.
- [ ] No migration in the diff → no `### Database` section.
- [ ] A migration creating a table with an FK and 2 policies gives one row with its
      columns, the FK, `2 policies` and the rollback mark; a `DROP COLUMN` gives its row.
- [ ] An unrecognised statement gives an `other` row.
- [ ] `github.md` shows the new order, the `<details>` part, and no commit list; PK32 and
      AMC10 pin it and fail on the old order.
- [ ] A body with the guarded block inside `<details>` passes the git hook's check.
- [ ] Kit gates green: kit-lint, test-hooks, workflow contracts, kit-doctor, rules floor.

## Open questions (proposed answers, decided at the test-plan gate)
1. Where does the `Pour toi` line go? → The spec's own fallback for a merged plan-control-view: it becomes `**Plan**:` (English), after `**Gates**`, with the same three paths (PK71.9/9b, contract checks).
2. Position of `Decided without you`? → After `**Where to look**`, as the spec's Visible order lists it. ship.md's "after the summary" is rewritten (PK32/AMC10 order).
3. Drop the `+ ~ -` marker? → Yes: `+N −M`, `bin`, `deleted`, and `old → new` for a rename (PB1).
4. Script path? → `.claude/hooks/kit-pr-body.py`, next to kit-pr-assets.py, listed in `NON_HOOKS`. It gets an exact allow entry `Bash(python3 .claude/hooks/kit-pr-body.py --base *)`, following the kit-health.py / `--guarded-block` precedent: read-only, run before the PR. The kit-pr-assets precedent (no entry) is a writing, publishing script run after the PR, so it does not apply (critic F5). This is a permission widening, limited to one read-only script, and it is named in the PR. The suite is `.claude/hooks/test-pr-body.sh` with its own CI step (PK72.6).
5. Prose restatements? → README.md:93 and Claude_Workflows.md:353 lose the commit list (PK72.7). orchestrate.md:61/:289 do not restate the order and are untouched.
6. Rollback ✔? → A `-- DOWN` part holding at least one statement other than BEGIN/COMMIT/comments. The empty template gives ✘ (PB4, PB7, PB8).
7. "Under `migrations/`"? → Any path segment named exactly `migrations`, plus the `.sql` suffix (PB3, PB4, PB6).

## Plan critic
- completeness: 86
- quality: 90 (pass 2; pass 1 was 74 with F5 Major, fixed)
- surviving blockers: none (F11 Minor folded into the Files row of test-install.sh)

## Gate
- 2026-11-29 arbiter go (round 1, auto). Test plan accepted as written. Frozen cases to amend: none.
- Contract: as written (Contract gate 2026-11-29).
- Q1 Pour toi line → `**Plan**:` after `**Gates**`
- Q2 Decided without you → after Where to look
- Q3 marker → dropped (`+N −M`, `bin`, `deleted`, `old → new`)
- Q4 script → `.claude/hooks/kit-pr-body.py`, NON_HOOKS, exact allow entry `Bash(python3 .claude/hooks/kit-pr-body.py --base *)`
- Q5 prose → README.md:93 and Claude_Workflows.md:353 updated
- Q6 rollback ✔ → DOWN holding a real statement
- Q7 migrations → any `migrations` path segment, plus `.sql`
- Arbiter note (not taken): there is no cross-directory rename case.
