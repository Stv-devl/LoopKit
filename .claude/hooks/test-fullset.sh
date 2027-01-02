#!/usr/bin/env bash
# Tests for .claude/hooks/kit-fullset.py (fingerprint / run / gate). Plan: docs/work/test-speed/plan.md.
set -euo pipefail

HOOKS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT="$HOOKS_DIR/kit-fullset.py"

if [[ ! -f "$KIT" ]]; then
    echo "kit-fullset.py missing" >&2
    exit 1
fi

for tool in git jq python3 pgrep pkill timeout setsid sha256sum; do
    command -v "$tool" >/dev/null || { echo "test-fullset: $tool is required" >&2; exit 1; }
done
[[ -r /proc/self/stat ]] || { echo "test-fullset: needs /proc (Linux)" >&2; exit 1; }

unset GIT_DIR GIT_INDEX_FILE GIT_WORK_TREE GIT_COMMON_DIR STUB_SLEEP STUB_EXIT STUB_EDIT

SCRATCH="$(cd "$(mktemp -d)" && pwd -P)"
BG_PIDS=()
cleanup() {
    local p
    for p in "${BG_PIDS[@]:-}"; do
        if [[ -n "$p" ]]; then kill -KILL "$p" 2>/dev/null || true; fi
    done
    pkill -KILL -f -- "stubproc:$SCRATCH/" 2>/dev/null || true
    rm -r "$SCRATCH" 2>/dev/null || true
}
trap cleanup EXIT

if git -C "$SCRATCH" rev-parse --show-toplevel >/dev/null 2>&1; then
    echo "test-fullset: the scratch dir $SCRATCH sits inside a git tree" >&2
    exit 1
fi

REPO=""
RECORD=""
SEQ=0
OUT=""
ERR=""
RC=0
LAST=""
FP=""
BGPID=""
CASES=0
DASH='—'

fail() { echo "$1 failed${2:+: $2}" >&2; exit 1; }
okcase() { CASES=$((CASES + 1)); }

cat >"$SCRATCH/stub.tpl" <<'STUB'
#!/usr/bin/env bash
here="$(pwd -P)"
others="$(pgrep -fc -- "stubproc:$here/" || true)"
echo "start others=$others" >>ran.log
if [[ "${STUB_EDIT:-0}" == 1 ]]; then echo "edit $$" >>a.txt; fi
if [[ "${STUB_SLEEP:-0}" != 0 ]]; then
    ( exec -a "stubproc:$here/" sleep "$STUB_SLEEP" )
fi
exit "${STUB_EXIT:-0}"
STUB

# mkfix: a fresh git repo in $SCRATCH; first commit holds .gitignore, a.txt and stub.sh.
mkfix() {
    SEQ=$((SEQ + 1))
    REPO="$SCRATCH/r$SEQ"
    RECORD="$REPO/.claude/.fullset-record.json"
    git init -q -b main "$REPO"
    git -C "$REPO" config user.name kit-test
    git -C "$REPO" config user.email kit-test@example.invalid
    git -C "$REPO" config commit.gpgsign false
    printf 'node_modules/\nran.log\n' >"$REPO/.gitignore"
    printf 'alpha\n' >"$REPO/a.txt"
    cp "$SCRATCH/stub.tpl" "$REPO/stub.sh"
    chmod +x "$REPO/stub.sh"
    git -C "$REPO" add .gitignore a.txt stub.sh
    git -C "$REPO" commit -q -m init
    mkdir -p "$REPO/.claude"
}

# cap <args>: run the kit in $REPO, capture OUT, ERR, RC and LAST (last stdout line).
cap() {
    RC=0
    OUT="$(timeout 25 env -C "$REPO" python3 -I "$KIT" "$@" 2>"$SCRATCH/err")" || RC=$?
    ERR="$(<"$SCRATCH/err")"
    LAST="${OUT##*$'\n'}"
}

# getfp <id> [dir]: fingerprint of dir (default $REPO) into FP; must be one 64-hex line, exit 0.
getfp() {
    local id="$1" d="${2:-$REPO}"
    RC=0
    OUT="$(timeout 25 env -C "$d" python3 -I "$KIT" fingerprint 2>"$SCRATCH/err")" || RC=$?
    ERR="$(<"$SCRATCH/err")"
    [[ "$RC" -eq 0 ]] || fail "$id" "fingerprint exit $RC in $d: $ERR"
    [[ "$OUT" =~ ^[0-9a-f]{64}$ ]] || fail "$id" "fingerprint is not one 64-hex line: [$OUT]"
    FP="$OUT"
}

nruns() {
    if [[ -f "$REPO/ran.log" ]]; then wc -l <"$REPO/ran.log" | tr -d ' '; else echo 0; fi
}

want_rc() { [[ "$RC" -eq "$2" ]] || fail "$1" "exit $RC, want $2 (stdout: [$OUT] stderr: [$ERR])"; }
want_last() { [[ "$LAST" == "$2" ]] || fail "$1" "last stdout line was [$LAST], want [$2]"; }
want_ran() { want_last "$1" "kit-fullset: ran ($2) $DASH exit $3"; }
want_runs() {
    local n
    n="$(nruns)"
    [[ "$n" == "$2" ]] || fail "$1" "ran.log has $n line(s), want $2"
}

# poll <id> <what> <predicate> [args]: bounded wait, 15 s at most.
poll() {
    local id="$1" what="$2" i
    shift 2
    for ((i = 0; i < 150; i++)); do
        if "$@"; then return 0; fi
        sleep 0.1
    done
    fail "$id" "timed out after 15s waiting for: $what"
}

alive() { kill -0 "$1" 2>/dev/null; }
dead() { ! kill -0 "$1" 2>/dev/null; }
stub_alive() { pgrep -f -- "stubproc:$REPO/" >/dev/null; }
stub_gone() { ! pgrep -f -- "stubproc:$REPO/" >/dev/null; }
rec_is() {
    [[ -f "$RECORD" ]] && [[ "$(jq -r '.state' "$RECORD" 2>/dev/null)" == "$1" ]]
}

# bgrun: start `run -- ./stub.sh` in the background in $REPO (env prefix carries STUB_*); sets BGPID.
bgrun() {
    SEQ=$((SEQ + 1))
    env -C "$REPO" python3 -I "$KIT" run -- ./stub.sh >"$SCRATCH/bg$SEQ.out" 2>&1 &
    BGPID=$!
    BG_PIDS+=("$BGPID")
}

# reap <id> <pid>: wait (bounded) for a background run to exit, return its status in RC.
reap() {
    poll "$1" "run $2 to exit" dead "$2"
    RC=0
    wait "$2" || RC=$?
}

dead_pid() {
    local p
    true &
    p=$!
    wait "$p"
    echo "$p"
}

startof() {
    local s f
    s="$(<"/proc/$1/stat")"
    s="${s##*) }"
    read -r -a f <<<"$s"
    echo "${f[19]}"
}

# mkrec <state> <pid> <pid_start> [jq filter]: a hand-written record with every field its state needs.
mkrec() {
    getfp SETUP
    jq -nc --arg st "$1" --argjson pid "$2" --argjson ps "$3" --arg fp "$FP" '
        {version: 1, run_id: "hand-written-1", cmd: ["./stub.sh"], state: $st, pid: $pid,
         pid_start: $ps, start: $fp, started: "2026-12-13T00:00:00Z"}
        + (if $st == "stopped" then {exit: 143}
           elif $st == "done" then {exit: 0, end: $fp, ended: "2026-12-13T00:00:00Z"}
           else {} end)
        | '"${4:-.}" >"$RECORD"
}

# ---------------------------------------------------------------- the fingerprint

# FS1
mkfix
getfp FS1
fp_a="$FP"
getfp FS1
[[ "$FP" == "$fp_a" ]] || fail FS1 "two calls on an untouched repo differ: $fp_a vs $FP"
git clone -q "$REPO" "$SCRATCH/clone"
getfp FS1 "$SCRATCH/clone"
[[ "$FP" == "$fp_a" ]] || fail FS1 "a clone prints $FP, the original $fp_a"
okcase

# FS2
mkfix
getfp FS2
base="$FP"
echo edited >>"$REPO/a.txt"
getfp FS2
[[ "$FP" != "$base" ]] || fail FS2 "an unstaged edit left the fingerprint at $base"
mkfix
getfp FS2
base="$FP"
git -C "$REPO" update-index --assume-unchanged a.txt
echo edited >>"$REPO/a.txt"
getfp FS2
[[ "$FP" != "$base" ]] || fail FS2 "an edit hidden by --assume-unchanged left the fingerprint at $base"
okcase

# FS3
mkfix
getfp FS3
base="$FP"
echo staged >>"$REPO/a.txt"
git -C "$REPO" add a.txt
git -C "$REPO" show HEAD:a.txt >"$REPO/a.txt"
getfp FS3
[[ "$FP" != "$base" ]] || fail FS3 "a staged-only change left the fingerprint at $base"
okcase

# FS4
mkfix
getfp FS4
base="$FP"
echo new >"$REPO/b.txt"
getfp FS4
[[ "$FP" != "$base" ]] || fail FS4 "a new untracked non-ignored file left the fingerprint at $base"
okcase

# FS5
mkfix
getfp FS5
base="$FP"
mkdir -p "$REPO/node_modules/pkg"
echo ignored >"$REPO/node_modules/pkg/index.js"
getfp FS5
[[ "$FP" == "$base" ]] || fail FS5 "an ignored file under node_modules/ moved the fingerprint: $base -> $FP"
okcase

# FS6
mkfix
getfp FS6
base="$FP"
mkdir -p "$REPO/docs/work/x"
echo one >"$REPO/docs/work/x/note.md"
getfp FS6
[[ "$FP" == "$base" ]] || fail FS6 "a new untracked docs/work/x file moved the fingerprint: $base -> $FP"
git -C "$REPO" add docs/work/x/note.md
git -C "$REPO" commit -q -m "track note"
getfp FS6
[[ "$FP" == "$base" ]] || fail FS6 "a committed docs/work/x file moved the fingerprint: $base -> $FP"
echo two >>"$REPO/docs/work/x/note.md"
getfp FS6
[[ "$FP" == "$base" ]] || fail FS6 "an edit under docs/work/x moved the fingerprint: $base -> $FP"
okcase

# FS7
mkfix
echo dirty >>"$REPO/a.txt"
echo new >"$REPO/b.txt"
idx="$(git -C "$REPO" rev-parse --path-format=absolute --git-path index)"
idx_before="$(sha256sum <"$idx")"
refs_before="$(git -C "$REPO" for-each-ref; git -C "$REPO" rev-parse HEAD)"
getfp FS7
idx_after="$(sha256sum <"$idx")"
refs_after="$(git -C "$REPO" for-each-ref; git -C "$REPO" rev-parse HEAD)"
[[ "$idx_before" == "$idx_after" ]] || fail FS7 "the real index changed: $idx_before -> $idx_after"
[[ "$refs_before" == "$refs_after" ]] || fail FS7 "refs changed: [$refs_before] -> [$refs_after]"
[[ ! -e "$idx.lock" ]] || fail FS7 "a stale index.lock is left behind"
[[ -z "$(git -C "$REPO" for-each-ref --format='%(refname)' | grep -v '^refs/heads/main$' || true)" ]] \
    || fail FS7 "a ref other than main exists"
NC="$SCRATCH/nocommit"
git init -q -b main "$NC"
echo x >"$NC/f.txt"
getfp FS7 "$NC"
git -C "$REPO" worktree add -q "$SCRATCH/wt" -b wt
getfp FS7 "$SCRATCH/wt"
okcase

# ---------------------------------------------------------------- reuse

# FS8
mkfix
cap run -- ./stub.sh
want_rc FS8 0
want_runs FS8 1
getfp FS8
fp8="$FP"
cap gate -- ./stub.sh
want_rc FS8 0
[[ "$OUT" =~ ^kit-fullset:\ reused\ \(([0-9a-f]{12})\)$ ]] || fail FS8 "gate printed [$OUT], want one 'kit-fullset: reused (<12 hex>)' line"
[[ "${BASH_REMATCH[1]}" == "${fp8:0:12}" ]] || fail FS8 "reused hex ${BASH_REMATCH[1]} is not the first 12 of the fingerprint $fp8"
want_runs FS8 1
okcase

# FS9
R9=""
for kind in unstaged staged untracked; do
    mkfix
    [[ -n "$R9" ]] || R9="$REPO"
    cap run -- ./stub.sh
    want_rc FS9 0
    case "$kind" in
        unstaged) echo more >>"$REPO/a.txt" ;;
        staged)
            echo more >>"$REPO/a.txt"
            git -C "$REPO" add a.txt
            git -C "$REPO" show HEAD:a.txt >"$REPO/a.txt"
            ;;
        untracked) echo new >"$REPO/b.txt" ;;
    esac
    cap gate -- ./stub.sh
    want_rc FS9 0
    want_ran FS9 "fingerprint changed" 0
    want_runs FS9 2
done
okcase

# FS10
REPO="$R9"
cap gate -- ./stub.sh
want_rc FS10 0
[[ "$OUT" =~ ^kit-fullset:\ reused\ \([0-9a-f]{12}\)$ ]] || fail FS10 "second gate printed [$OUT], want a reused line"
want_runs FS10 2
okcase

# ---------------------------------------------------------------- the exit code is the command's

# FS11
mkfix
STUB_EXIT=1 cap gate -- ./stub.sh
want_rc FS11 1
want_ran FS11 "no record" 1
jq -e '.exit == 1' "$RECORD" >/dev/null || fail FS11 "the record lacks \"exit\": 1: $(<"$RECORD")"
STUB_EXIT=1 cap gate -- ./stub.sh
want_rc FS11 1
want_ran FS11 "red (exit 1)" 1
okcase

# FS12
mkfix
STUB_EXIT=1 cap run -- ./stub.sh
want_rc FS12 1
cap gate -- ./stub.sh
want_rc FS12 0
want_ran FS12 "red (exit 1)" 0
okcase

# ---------------------------------------------------------------- every other record state runs

# FS13
mkfix
cap gate -- ./stub.sh
want_rc FS13 0
want_ran FS13 "no record" 0
want_runs FS13 1
printf '{' >"$RECORD"
cap gate -- ./stub.sh
want_rc FS13 0
want_ran FS13 "unreadable record" 0
want_runs FS13 2
okcase

# FS14
mkfix
mkrec "done" "$(dead_pid)" 1 'del(.end, .exit)'
cap gate -- ./stub.sh
want_rc FS14 0
want_ran FS14 "partial record" 0
want_runs FS14 1
mkrec "done" "$(dead_pid)" 1 '.version = 2'
cap gate -- ./stub.sh
want_rc FS14 0
want_ran FS14 "partial record" 0
want_runs FS14 2
okcase

# FS15
mkfix
STUB_SLEEP=60 bgrun
poll FS15 "the first stub to start" stub_alive
kill -TERM "$BGPID"
reap FS15 "$BGPID"
want_rc FS15 143
jq -e '.state == "stopped"' "$RECORD" >/dev/null || fail FS15 "record is not stopped: $(<"$RECORD")"
poll FS15 "the stopped run's stub to be gone" stub_gone
before="$(nruns)"
cap gate -- ./stub.sh
want_rc FS15 0
want_ran FS15 "stopped" 0
want_runs FS15 $((before + 1))
okcase

# FS16
mkfix
STUB_SLEEP=60 bgrun
first="$BGPID"
poll FS16 "the first run's record" rec_is running
poll FS16 "the first stub to start" stub_alive
rid1="$(jq -r '.run_id' "$RECORD")"
cap gate -- ./stub.sh
want_rc FS16 0
want_ran FS16 "still running" 0
reap FS16 "$first"
want_rc FS16 143
poll FS16 "the first stub to be gone" stub_gone
want_runs FS16 2
jq -e --arg rid "$rid1" '.state == "done" and .exit == 0 and .run_id != $rid' "$RECORD" >/dev/null \
    || fail FS16 "the record is not the gate's own done record: $(<"$RECORD")"
okcase

# FS17
mkfix
mkrec running "$(dead_pid)" 1
cap gate -- ./stub.sh
want_rc FS17 0
want_ran FS17 "still running" 0
want_runs FS17 1
okcase

# FS18
mkfix
setsid sleep 300 &
SP=$!
BG_PIDS+=("$SP")
is_sleep() { [[ "$(cat "/proc/$1/comm" 2>/dev/null)" == sleep ]]; }
poll FS18 "setup: pid $SP to become the test's sleep" is_sleep "$SP"
mkrec running "$SP" "$(($(startof "$SP") + 1000))"
cap gate -- ./stub.sh
want_rc FS18 0
want_ran FS18 "still running" 0
want_runs FS18 1
alive "$SP" || fail FS18 "the unrelated sleep (pid $SP, wrong pid_start) was killed"
kill "$SP" 2>/dev/null || true
wait "$SP" 2>/dev/null || true
okcase

# FS19
mkfix
STUB_EDIT=1 cap run -- ./stub.sh
want_rc FS19 0
jq -e '.state == "done" and .start != .end' "$RECORD" >/dev/null \
    || fail FS19 "start and end are equal although the stub edited a.txt: $(<"$RECORD")"
cap gate -- ./stub.sh
want_rc FS19 0
want_ran FS19 "tree moved during the run" 0
okcase

# FS20
mkfix
cap run -- ./stub.sh
want_rc FS20 0
cap gate -- ./stub.sh --other
want_rc FS20 0
want_ran FS20 "other command" 0
want_runs FS20 2
okcase

# FS21
mkfix
getfp FS21
before="$FP"
cap run -- ./stub.sh
want_rc FS21 0
[[ -f "$RECORD" ]] || fail FS21 "setup: run wrote no record"
fs21_st="$(git -C "$REPO" status --porcelain -uall)" || fail FS21 "setup: git status failed"
grep -qF '?? .claude/.fullset-record.json' <<<"$fs21_st" \
    || fail FS21 "setup: the record is not untracked and non-ignored: $fs21_st"
getfp FS21
[[ "$FP" == "$before" ]] || fail FS21 "the record moved the fingerprint: $before -> $FP"
okcase

# FS22
mkfix
STUB_SLEEP=60 bgrun
first="$BGPID"
poll FS22 "the first run's record" rec_is running
poll FS22 "the first stub to start" stub_alive
rid1="$(jq -r '.run_id' "$RECORD")"
cap run -- ./stub.sh
want_rc FS22 0
reap FS22 "$first"
want_rc FS22 143
poll FS22 "the first stub to be gone" stub_gone
want_runs FS22 2
[[ "$(tail -n1 "$REPO/ran.log")" == "start others=0" ]] \
    || fail FS22 "the second stub started while the first was still alive: $(tail -n1 "$REPO/ran.log")"
jq -e --arg rid "$rid1" '.state == "done" and .run_id != $rid' "$RECORD" >/dev/null \
    || fail FS22 "the record is not the second run's: $(<"$RECORD")"
okcase

# FS23
mkfix
usage_refused() {
    local id="$1"
    shift
    cap "$@"
    want_rc "$id" 2
    [[ -n "$ERR" ]] || fail "$id" "no usage line on stderr for: $*"
    [[ ! -e "$REPO/ran.log" ]] || fail "$id" "a command ran for: $*"
    [[ ! -e "$RECORD" ]] || fail "$id" "a record was written for: $*"
}
usage_refused FS23 run
usage_refused FS23 run --
usage_refused FS23 run ./stub.sh
usage_refused FS23 gate
usage_refused FS23 gate --
usage_refused FS23 gate ./stub.sh
usage_refused FS23 frobnicate
REPO="$SCRATCH/nogit"
RECORD="$REPO/.claude/.fullset-record.json"
mkdir -p "$REPO"
for sub in run gate; do
    cap "$sub" -- touch ran.flag
    want_rc FS23 2
    [[ -n "$ERR" ]] || fail FS23 "no usage line outside a git repo for $sub"
    [[ ! -e "$REPO/ran.flag" ]] || fail FS23 "$sub ran its command outside a git repo"
    [[ ! -e "$RECORD" ]] || fail FS23 "$sub wrote a record outside a git repo"
done
okcase

# FS24
mkfix
STUB_SLEEP=2 bgrun
first="$BGPID"
poll FS24 "the run's record" rec_is running
mkrec "done" 0 0
reap FS24 "$first"
want_rc FS24 0
jq -e '.run_id == "hand-written-1" and .state == "done"' "$RECORD" >/dev/null \
    || fail FS24 "the late end-write overwrote the hand-written record: $(<"$RECORD")"
okcase

# FS25-FS32 (trial-false-signals): `run --base <rev> --surface <path>` starts the command only when the
# diff since the base touches a surface. mksurf: a fixture whose first commit holds both sides; sets BASE.
mksurf() {
    mkfix
    mkdir -p "$REPO/backend/app" "$REPO/backend-old" "$REPO/frontend"
    printf 'one\n' >"$REPO/backend/app/a.py"
    printf 'one\n' >"$REPO/backend-old/x.py"
    printf 'one\n' >"$REPO/frontend/a.ts"
    git -C "$REPO" add backend backend-old frontend
    git -C "$REPO" commit -q -m sides
    BASE="$(git -C "$REPO" rev-parse HEAD)"
}
want_idle() {
    want_rc "$1" 0
    want_last "$1" "kit-fullset: not started (no change under $2)"
    want_runs "$1" 0
    [[ ! -e "$RECORD" ]] || fail "$1" "a skipped run wrote a record: $(<"$RECORD")"
}

# FS25
mksurf
printf 'two\n' >"$REPO/frontend/a.ts"
cap run --base "$BASE" --surface backend/ -- ./stub.sh
want_idle FS25 backend
okcase

# FS26
mksurf
printf 'two\n' >"$REPO/backend/app/a.py"
git -C "$REPO" commit -q -am backend
printf 'two\n' >"$REPO/frontend/a.ts"
cap run --base "$BASE" --surface backend/ -- ./stub.sh
want_rc FS26 0
want_runs FS26 1
rec_is "done" || fail FS26 "no done record after a backend change"
okcase

# FS27
mksurf
printf 'new\n' >"$REPO/backend/b.py"
cap run --base "$BASE" --surface docs --surface backend -- ./stub.sh
want_rc FS27 0
want_runs FS27 1
git -C "$REPO" add backend/b.py
cap run --base "$BASE" --surface backend -- ./stub.sh
want_rc FS27 0
want_runs FS27 2
okcase

# FS28
mksurf
git -C "$REPO" mv backend/app/a.py frontend/a.py
git -C "$REPO" commit -q -m moved
cap run --base "$BASE" --surface backend -- ./stub.sh
want_rc FS28 0
want_runs FS28 1
okcase

# FS29
mksurf
printf 'two\n' >"$REPO/backend-old/x.py"
cap run --base "$BASE" --surface backend -- ./stub.sh
want_idle FS29 backend
okcase

# FS30
mksurf
for base in 1111111111111111111111111111111111111111 --help; do
    rm -f "$REPO/ran.log"
    cap run --base "$base" --surface backend -- ./stub.sh
    want_rc FS30 0
    want_runs FS30 1
    [[ "$ERR" == *'base'* ]] || fail FS30 "the unreadable base $base is not named on stderr: [$ERR]"
done
okcase

# FS31
mksurf
printf 'two\n' >"$REPO/frontend/a.ts"
cap run --base "$BASE" --surface backend -- ./stub.sh
want_idle FS31 backend
cap gate -- ./stub.sh
want_rc FS31 0
want_ran FS31 'no record' 0
want_runs FS31 1
okcase

# FS32
mksurf
usage_refused FS32 run --base "$BASE" -- ./stub.sh
usage_refused FS32 run --surface backend -- ./stub.sh
usage_refused FS32 run --base "$BASE" --surface /backend -- ./stub.sh
usage_refused FS32 run --base "$BASE" --surface ../backend -- ./stub.sh
usage_refused FS32 run --base "$BASE" --surface . -- ./stub.sh
usage_refused FS32 run --base "$BASE" --surface -- ./stub.sh
usage_refused FS32 run --base "$BASE" --base "$BASE" --surface backend -- ./stub.sh
usage_refused FS32 run --base "$BASE" --surface backend ./stub.sh
usage_refused FS32 gate --base "$BASE" --surface backend -- ./stub.sh
okcase

echo "test-fullset: $CASES cases ok"
[[ "$CASES" -eq 32 ]] || fail FLOOR "expected 32 cases, ran $CASES"
