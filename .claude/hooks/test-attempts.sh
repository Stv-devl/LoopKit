#!/usr/bin/env bash
set -euo pipefail

HOOKS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRATCH="$(mktemp -d)"
export CLAUDE_PROJECT_DIR="$SCRATCH" CWK_HEALTH_LOG=0
trap 'rm -r "$SCRATCH"' EXIT
mkdir -p "$SCRATCH/docs/work/example"
ARTIFACT="$SCRATCH/docs/work/example/plan.md"
touch "$ARTIFACT"
BOARD="$SCRATCH/docs/product/backlog.md"
mkdir -p "$(dirname "$BOARD")"
cp "$HOOKS_DIR/fixtures/_harness/backlog.md" "$BOARD"

python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" tests first --now 2026-08-28T10:00:00Z >/dev/null
python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" tests second --now 2026-08-28T10:01:00Z >/dev/null
set +e
THIRD="$(python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" tests third \
    --now 2026-08-28T10:02:00Z --board "$BOARD" --unit 'Example bug')"
CODE=$?
set -e
[[ "$CODE" -eq 3 ]]
jq -e '.blocked == true and .count == 3 and .reason == "third"' <<<"$THIRD" >/dev/null
jq -e '.tests == {count: 3, last: "2026-08-28T10:02:00Z", reason: "third"}' \
    "$SCRATCH/docs/work/example/attempts.json" >/dev/null
grep -Fq '| Example bug | docs/work/example/debug.md | BUG | BLOCKED — tests failed 3x : third | — |' "$BOARD"

python3 "$HOOKS_DIR/kit-attempts.py" pass "$ARTIFACT" tests >/dev/null
jq -e 'has("tests") | not' "$SCRATCH/docs/work/example/attempts.json" >/dev/null

# B2a harness-prompts: an artifact outside docs/work/<slug>/<file>, or a board
# outside docs/product/<file>, is refused before any read or write.
refused() {
    local expect="$1" err code
    shift
    set +e
    err="$(cd "$SCRATCH/a/b" && python3 "$HOOKS_DIR/kit-attempts.py" "$@" 2>&1 >/dev/null)"
    code=$?
    set -e
    [[ "$code" -eq 2 ]] || { echo "expected exit 2, got $code: $*" >&2; exit 1; }
    grep -Fq "kit-attempts: $expect must live at" <<<"$err" \
        || { echo "missing refusal message for: $*" >&2; exit 1; }
}
ARTIFACT_MSG=artifact
mkdir -p "$SCRATCH/a/b"
refused "$ARTIFACT_MSG" fail .claude/hooks/x.md g r
[[ ! -e "$SCRATCH/a/b/.claude/hooks/attempts.json" ]]
refused "$ARTIFACT_MSG" fail .claude/hooks/docs/work/x/plan.md g r
[[ ! -e "$SCRATCH/a/b/.claude/hooks/docs/work/x/attempts.json" ]]
refused "$ARTIFACT_MSG" fail .git/docs/work/x/plan.md g r
[[ ! -e "$SCRATCH/a/b/.git/docs/work/x/attempts.json" ]]
refused "$ARTIFACT_MSG" fail docs/work/plan.md g r
[[ ! -e "$SCRATCH/a/b/docs/work/attempts.json" ]]
refused "$ARTIFACT_MSG" fail docs/work/a/b/plan.md g r
[[ ! -e "$SCRATCH/a/b/docs/work/a/b/attempts.json" ]]
refused "$ARTIFACT_MSG" fail docs/work/../../.claude/x/plan.md g r
[[ ! -e "$SCRATCH/a/b/.claude/x/attempts.json" ]]
refused "$ARTIFACT_MSG" pass .claude/hooks/x.md g
refused "$ARTIFACT_MSG" show .claude/hooks/x.md
[[ ! -e "$SCRATCH/a/b/.claude/hooks/attempts.json" ]]

TRACK="$SCRATCH/.claude/worktrees/small-x/docs/work/small-x/plan.md"
mkdir -p "$(dirname "$TRACK")"
python3 "$HOOKS_DIR/kit-attempts.py" fail "$TRACK" tests worktree --now 2026-08-28T10:00:00Z >/dev/null
jq -e '.tests.count == 1' "$SCRATCH/.claude/worktrees/small-x/docs/work/small-x/attempts.json" >/dev/null

mkdir -p "$SCRATCH/a/b/src"
printf 'untouched\n' > "$SCRATCH/a/b/src/a.md"
python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" boardgate one >/dev/null
python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" boardgate two >/dev/null
cp "$SCRATCH/docs/work/example/attempts.json" "$SCRATCH/attempts.before"
refused board fail "$ARTIFACT" boardgate three --board src/a.md --unit 'Example bug'
[[ "$(cat "$SCRATCH/a/b/src/a.md")" == untouched ]]
cmp -s "$SCRATCH/attempts.before" "$SCRATCH/docs/work/example/attempts.json"

# MB1-MB5 (kit-attempts-missing-board): at the ceiling, a board step that cannot apply warns on
# stderr, keeps the JSON and exit 3, and never writes the board.
mb_fail() {
    local key="$1" reason="$2"
    shift 2
    set +e
    python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" "$key" "$reason" "$@" \
        >"$SCRATCH/mb.out" 2>"$SCRATCH/mb.err"
    MB_CODE=$?
    set -e
}
mb_ceiling() {
    local key="$1"
    shift
    python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" "$key" one >/dev/null
    python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" "$key" two >/dev/null
    mb_fail "$key" three "$@"
    [[ "$MB_CODE" -eq 3 ]] || { echo "$key: expected exit 3, got $MB_CODE" >&2; cat "$SCRATCH/mb.err" >&2; exit 1; }
    jq -e --arg g "$key" '.blocked == true and .count == 3 and .gate == $g' "$SCRATCH/mb.out" >/dev/null \
        || { echo "$key: stdout JSON not blocked/count 3/gate" >&2; exit 1; }
    jq -e --arg g "$key" '.[$g].count == 3' "$SCRATCH/docs/work/example/attempts.json" >/dev/null \
        || { echo "$key: attempts.json count is not 3" >&2; exit 1; }
    [[ "$(wc -l <"$SCRATCH/mb.err")" -eq 1 ]] \
        || { echo "$key: expected exactly one stderr line" >&2; cat "$SCRATCH/mb.err" >&2; exit 1; }
    ! grep -q Traceback "$SCRATCH/mb.err" || { echo "$key: traceback on stderr" >&2; exit 1; }
}

mb_ceiling mb1 --board "$SCRATCH/docs/product/missing.md" --unit 'Example bug'
grep -Fq 'kit-attempts: board' "$SCRATCH/mb.err" || { echo 'MB1: no board warning' >&2; exit 1; }
grep -Fq 'not found, unit not marked BLOCKED' "$SCRATCH/mb.err" || { echo 'MB1: no not-found warning' >&2; exit 1; }
[[ ! -e "$SCRATCH/docs/product/missing.md" ]] || { echo 'MB1: the absent board was created' >&2; exit 1; }

cp "$BOARD" "$SCRATCH/board.mb2"
mb_ceiling mb2 --board "$BOARD" --unit 'No such unit'
grep -Fq "kit-attempts: unit 'No such unit' matched 0 board lines, unit not marked BLOCKED" "$SCRATCH/mb.err" \
    || { echo 'MB2: no 0-match warning' >&2; exit 1; }
cmp -s "$SCRATCH/board.mb2" "$BOARD" || { echo 'MB2: board changed' >&2; exit 1; }

DUP="$SCRATCH/docs/product/dup.md"
cp "$HOOKS_DIR/fixtures/_harness/backlog.md" "$DUP"
printf '%s\n' '| Example bug | docs/work/other/debug.md | BUG | IN LOOP | — |' >>"$DUP"
cp "$DUP" "$SCRATCH/dup.before"
mb_ceiling mb3 --board "$DUP" --unit 'Example bug'
grep -Fq 'matched 2 board lines, unit not marked BLOCKED' "$SCRATCH/mb.err" \
    || { echo 'MB3: no 2-match warning' >&2; exit 1; }
cmp -s "$SCRATCH/dup.before" "$DUP" || { echo 'MB3: dup board changed' >&2; exit 1; }

cp "$BOARD" "$SCRATCH/board.mb5"
for n in 1 2; do
    mb_fail mb5 "below $n" --board "$BOARD" --unit 'Example bug'
    [[ "$MB_CODE" -eq 0 ]] || { echo "MB5: call $n expected exit 0, got $MB_CODE" >&2; exit 1; }
    jq -e --argjson n "$n" '.blocked == false and .count == $n' "$SCRATCH/mb.out" >/dev/null \
        || { echo "MB5: call $n JSON not blocked false/count $n" >&2; exit 1; }
    [[ ! -s "$SCRATCH/mb.err" ]] || { echo "MB5: call $n wrote stderr" >&2; exit 1; }
done
cmp -s "$SCRATCH/board.mb5" "$BOARD" || { echo 'MB5: board changed below the ceiling' >&2; exit 1; }

mkdir "$SCRATCH/docs/product/dir.md"
mb_ceiling mb4 --board "$SCRATCH/docs/product/dir.md" --unit 'Example bug'
grep -Fq 'kit-attempts: board' "$SCRATCH/mb.err" || { echo 'MB4: no board warning' >&2; exit 1; }
grep -Fq 'unreadable' "$SCRATCH/mb.err" || { echo 'MB4: no unreadable warning' >&2; exit 1; }
grep -Fq 'unit not marked BLOCKED' "$SCRATCH/mb.err" || { echo 'MB4: no not-marked warning' >&2; exit 1; }

# BU1-BU10 (kit-attempts-board-unit): --unit matches the Feature / story cell or the entry-artifact
# path, one row counted once; relative docs/ paths missing from cwd resolve against cwd's work tree.
unset GIT_DIR GIT_WORK_TREE
BU_HEAD="$(head -2 "$HOOKS_DIR/fixtures/_harness/backlog.md")"
BU_LINE='| plan x 2.3 — titre | docs/stories/x/2.3.md | full | IN LOOP | — |'
bu_done() {
    printf '| plan x 2.3 — titre | docs/stories/x/2.3.md | full | BLOCKED — %s failed 3x : three | — |' "$1"
}
bu_board() {
    local name="$1"
    shift
    printf '%s\n' "$BU_HEAD" "$@" >"$SCRATCH/docs/product/$name.md"
}
bu_clean() {
    local key="$1"
    shift
    python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" "$key" one >/dev/null
    python3 "$HOOKS_DIR/kit-attempts.py" fail "$ARTIFACT" "$key" two >/dev/null
    mb_fail "$key" three "$@"
    [[ "$MB_CODE" -eq 3 ]] || { echo "$key: expected exit 3, got $MB_CODE" >&2; cat "$SCRATCH/mb.err" >&2; exit 1; }
    jq -e --arg g "$key" '.blocked == true and .count == 3 and .gate == $g' "$SCRATCH/mb.out" >/dev/null \
        || { echo "$key: stdout JSON not blocked/count 3/gate" >&2; exit 1; }
    [[ ! -s "$SCRATCH/mb.err" ]] || { echo "$key: stderr not empty" >&2; cat "$SCRATCH/mb.err" >&2; exit 1; }
}
bu_sub() {
    local dir="$1"
    shift
    set +e
    (cd "$dir" && python3 "$HOOKS_DIR/kit-attempts.py" "$@") >"$SCRATCH/bu.out" 2>"$SCRATCH/bu.err"
    BU_CODE=$?
    set -e
}

bu_board bu1 "$BU_LINE"
bu_clean bu1 --board "$SCRATCH/docs/product/bu1.md" --unit docs/stories/x/2.3.md
grep -Fxq "$(bu_done bu1)" "$SCRATCH/docs/product/bu1.md" || { echo 'BU1: story path did not mark the line' >&2; exit 1; }
! grep -Fq 'IN LOOP' "$SCRATCH/docs/product/bu1.md" || { echo 'BU1: an IN LOOP row is left' >&2; exit 1; }

bu_board bu2 "$BU_LINE" '| plan y 1.1 | docs/stories/x/2.3.md | full | IN LOOP | — |'
cp "$SCRATCH/docs/product/bu2.md" "$SCRATCH/bu2.before"
mb_ceiling bu2 --board "$SCRATCH/docs/product/bu2.md" --unit docs/stories/x/2.3.md
grep -Fq "kit-attempts: unit 'docs/stories/x/2.3.md' matched 2 board lines, unit not marked BLOCKED" "$SCRATCH/mb.err" \
    || { echo 'BU2: no 2-match warning' >&2; exit 1; }
cmp -s "$SCRATCH/bu2.before" "$SCRATCH/docs/product/bu2.md" || { echo 'BU2: board changed' >&2; exit 1; }

bu_board bu3 "$BU_LINE" '| docs/stories/x/2.3.md | docs/stories/y/1.1.md | full | IN LOOP | — |'
cp "$SCRATCH/docs/product/bu3.md" "$SCRATCH/bu3.before"
mb_ceiling bu3 --board "$SCRATCH/docs/product/bu3.md" --unit docs/stories/x/2.3.md
grep -Fq "kit-attempts: unit 'docs/stories/x/2.3.md' matched 2 board lines, unit not marked BLOCKED" "$SCRATCH/mb.err" \
    || { echo 'BU3: no 2-match warning' >&2; exit 1; }
cmp -s "$SCRATCH/bu3.before" "$SCRATCH/docs/product/bu3.md" || { echo 'BU3: board changed' >&2; exit 1; }

bu_board bu4 "$BU_LINE"
bu_clean bu4 --board "$SCRATCH/docs/product/bu4.md" --unit 'plan x 2.3 — titre'
grep -Fxq "$(bu_done bu4)" "$SCRATCH/docs/product/bu4.md" || { echo 'BU4: first cell did not mark the line' >&2; exit 1; }

bu_board bu5 '| docs/stories/z/9.9.md | docs/stories/z/9.9.md | full | IN LOOP | — |'
bu_clean bu5 --board "$SCRATCH/docs/product/bu5.md" --unit docs/stories/z/9.9.md
grep -Fxq '| docs/stories/z/9.9.md | docs/stories/z/9.9.md | full | BLOCKED — bu5 failed 3x : three | — |' \
    "$SCRATCH/docs/product/bu5.md" || { echo 'BU5: a row matching twice was not marked once' >&2; exit 1; }

BUG="$SCRATCH/bugit"
mkdir -p "$BUG/docs/work/bu" "$BUG/docs/product" "$BUG/src" "$BUG/backend"
git -C "$BUG" init -q
touch "$BUG/docs/work/bu/plan.md"
printf '%s\n' "$BU_HEAD" "$BU_LINE" >"$BUG/docs/product/backlog.md"
printf 'untouched\n' >"$BUG/src/a.md"

for n in one two; do
    bu_sub "$BUG/backend" fail docs/work/bu/plan.md bu6 "$n"
    [[ "$BU_CODE" -eq 0 ]] || { echo "BU6: call $n expected exit 0, got $BU_CODE" >&2; cat "$SCRATCH/bu.err" >&2; exit 1; }
done
bu_sub "$BUG/backend" fail docs/work/bu/plan.md bu6 three --board docs/product/backlog.md --unit docs/stories/x/2.3.md
[[ "$BU_CODE" -eq 3 ]] || { echo "BU6: expected exit 3, got $BU_CODE" >&2; cat "$SCRATCH/bu.err" >&2; exit 1; }
[[ ! -s "$SCRATCH/bu.err" ]] || { echo 'BU6: stderr not empty' >&2; cat "$SCRATCH/bu.err" >&2; exit 1; }
jq -e '.bu6.count == 3' "$BUG/docs/work/bu/attempts.json" >/dev/null \
    || { echo 'BU6: root attempts.json count is not 3' >&2; exit 1; }
[[ ! -e "$BUG/backend/docs" ]] || { echo 'BU6: wrote under the subfolder' >&2; exit 1; }
grep -Fxq "$(bu_done bu6)" "$BUG/docs/product/backlog.md" || { echo 'BU6: root board line not marked' >&2; exit 1; }

for n in one two; do
    bu_sub "$BUG/backend" fail docs/work/bu/plan.md bu7 "$n"
    [[ "$BU_CODE" -eq 0 ]] || { echo "BU7: call $n expected exit 0, got $BU_CODE" >&2; exit 1; }
done
cp "$BUG/docs/work/bu/attempts.json" "$SCRATCH/bu7.before"
bu_sub "$BUG/backend" fail docs/work/bu/plan.md bu7 three --board docs/product/../../src/a.md --unit docs/stories/x/2.3.md
[[ "$BU_CODE" -eq 2 ]] || { echo "BU7: expected exit 2, got $BU_CODE" >&2; exit 1; }
grep -Fq 'kit-attempts: board must live at' "$SCRATCH/bu.err" || { echo 'BU7: no board refusal' >&2; exit 1; }
[[ "$(cat "$BUG/src/a.md")" == untouched ]] || { echo 'BU7: src/a.md changed' >&2; exit 1; }
cmp -s "$SCRATCH/bu7.before" "$BUG/docs/work/bu/attempts.json" || { echo 'BU7: attempts.json changed' >&2; exit 1; }

git -C "$BUG" add -A
git -C "$BUG" -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm bu
git -C "$BUG" worktree add -q "$SCRATCH/bugit-track" -b bu-track
mkdir -p "$SCRATCH/bugit-track/backend"
bu_sub "$SCRATCH/bugit-track/backend" fail docs/work/bu/plan.md bu8 one
[[ "$BU_CODE" -eq 0 ]] || { echo "BU8: expected exit 0, got $BU_CODE" >&2; cat "$SCRATCH/bu.err" >&2; exit 1; }
jq -e '.bu8.count == 1' "$SCRATCH/bugit-track/docs/work/bu/attempts.json" >/dev/null \
    || { echo 'BU8: track attempts.json has no bu8 count 1' >&2; exit 1; }
jq -e 'has("bu8") | not' "$BUG/docs/work/bu/attempts.json" >/dev/null || { echo 'BU8: main tree got bu8' >&2; exit 1; }
[[ ! -e "$SCRATCH/bugit-track/backend/docs" ]] || { echo 'BU8: wrote under the track subfolder' >&2; exit 1; }

mkdir -p "$BUG/backend/docs/work/bu"
bu_sub "$BUG/backend" fail docs/work/bu/plan.md bu9 one
[[ "$BU_CODE" -eq 0 ]] || { echo "BU9: expected exit 0, got $BU_CODE" >&2; exit 1; }
jq -e '.bu9.count == 1' "$BUG/backend/docs/work/bu/attempts.json" >/dev/null \
    || { echo 'BU9: present path was rebased' >&2; exit 1; }
jq -e 'has("bu9") | not' "$BUG/docs/work/bu/attempts.json" >/dev/null || { echo 'BU9: root got bu9' >&2; exit 1; }

bu_sub "$SCRATCH/a/b" fail docs/work/bu10/plan.md bu10 one
[[ "$BU_CODE" -eq 0 ]] || { echo "BU10: expected exit 0, got $BU_CODE" >&2; exit 1; }
jq -e '.bu10.count == 1' "$SCRATCH/a/b/docs/work/bu10/attempts.json" >/dev/null \
    || { echo 'BU10: non-git cwd did not write in place' >&2; exit 1; }

# HJ2 then HJ1 (ask-journal-git-false-positive), last so a red HJ1 cannot hide HJ2: the journal on
# writes exactly one gate line; CWK_HEALTH_LOG=0 writes none.
mkdir -p "$SCRATCH/hj2/.claude" "$SCRATCH/hj2/docs/work/hj"
touch "$SCRATCH/hj2/docs/work/hj/plan.md"
env -u CWK_HEALTH_LOG CLAUDE_PROJECT_DIR="$SCRATCH/hj2" \
    python3 "$HOOKS_DIR/kit-attempts.py" fail "$SCRATCH/hj2/docs/work/hj/plan.md" tests x >/dev/null
jq -e -s 'length == 1 and .[0].source == "gate:tests" and .[0].event == "fail" and .[0].reason == "x"' \
    "$SCRATCH/hj2/.claude/.kit-health.jsonl" >/dev/null \
    || { echo 'HJ2: expected exactly one gate:tests fail line with reason x' >&2; exit 1; }
mkdir -p "$SCRATCH/hj1/.claude" "$SCRATCH/hj1/docs/work/hj"
touch "$SCRATCH/hj1/docs/work/hj/plan.md"
CLAUDE_PROJECT_DIR="$SCRATCH/hj1" CWK_HEALTH_LOG=0 \
    python3 "$HOOKS_DIR/kit-attempts.py" fail "$SCRATCH/hj1/docs/work/hj/plan.md" tests x >/dev/null
[[ ! -e "$SCRATCH/hj1/.claude/.kit-health.jsonl" ]] \
    || { echo 'HJ1: CWK_HEALTH_LOG=0 still wrote the journal' >&2; exit 1; }
echo 'attempt counter fixtures: green.'
