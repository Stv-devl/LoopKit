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
