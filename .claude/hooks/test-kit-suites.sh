#!/usr/bin/env bash
# Fixtures for the parallel kit runner (.claude/scripts/kit-suites.sh) and for the shard
# dispatch of .claude/hooks/test-hooks.sh (--list-units, --shard i/N).
#   KS1-KS5, KS16  the real test-hooks.sh, list mode (and no-op run mode for KS16)
#   KS6-KS15       the real runner, on a git-initialised scratch tree full of stubs
# The real test-hooks.sh is never run for real: an unknown word used to start the full
# suite (~35 min), so every call is guarded by a one-time grep for --list-units and bounded
# by `timeout`. Nothing here touches the real tree outside the scratch dirs.

set -uo pipefail

HOOKS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KIT="$(cd "$HOOKS_DIR/../.." && pwd)"
REAL_HOOKS="$HOOKS_DIR/test-hooks.sh"
RUNNER_SRC="$KIT/.claude/scripts/kit-suites.sh"
SCRATCH="$(mktemp -d)"
trap 'rm -rf "$SCRATCH"' EXIT
FAILURES=0
CASES=0
CUR_ID=""
CUR_TITLE=""
DASH='—'
export LC_ALL=C

unset KIT_SUITES_SHARDS KIT_SUITES_JOBS KIT_SUITES_TIMEOUT CWK_UNIT_NOOP CWK_UNIT_TRACE \
    CWK_CASE_PREFIX GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

begin() {
    CUR_ID="$1"
    CUR_TITLE="$2"
    CASES=$((CASES + 1))
}

bad() {
    printf 'FAIL %s / %s: %s\n' "$CUR_ID" "$CUR_TITLE" "$1" >&2
    FAILURES=$((FAILURES + 1))
}

tail_of() { printf '%s\n' "$1" | tail -n 15; }

# ---------------------------------------------------------------------------------------
# The real test-hooks.sh: one wrapper for every call.
# ---------------------------------------------------------------------------------------
HAS_LIST=0
if grep -qF -- '--list-units' "$REAL_HOOKS"; then HAS_LIST=1; fi
TH_ENV=()
TH_OUT=""
TH_ERR=""
TH_RC=0

th() {
    TH_OUT=""
    TH_ERR=""
    TH_RC=0
    if [[ "$HAS_LIST" -ne 1 ]]; then
        bad 'test-hooks.sh has no --list-units'
        return 1
    fi
    TH_OUT="$(cd "$KIT" && env ${TH_ENV[@]+"${TH_ENV[@]}"} timeout -k 5 30 bash "$REAL_HOOKS" "$@" \
        2>"$SCRATCH/th.err" </dev/null)"
    TH_RC=$?
    TH_ERR="$(<"$SCRATCH/th.err")"
    if [[ "$TH_RC" -eq 124 || "$TH_RC" -eq 137 ]]; then
        bad "test-hooks.sh $* timed out after 30s"
        return 1
    fi
    return 0
}

# A case that calls the real file: red at once, without calling it, when --list-units is absent.
th_ready() {
    if [[ "$HAS_LIST" -ne 1 ]]; then
        bad 'test-hooks.sh has no --list-units'
        return 1
    fi
}

ALL_READY=0
ALL_LIST=""
get_all() {
    [[ "$ALL_READY" -eq 1 ]] && return 0
    TH_ENV=()
    th --list-units || return 1
    if [[ "$TH_RC" -ne 0 ]]; then
        bad "--list-units exited $TH_RC, expected 0: $(tail_of "$TH_ERR")"
        return 1
    fi
    ALL_LIST="$TH_OUT"
    ALL_READY=1
}

declare -A SH_CACHE=()
SH_OUT=""
get_shard() {
    local n="$1" i="$2"
    if [[ -n "${SH_CACHE["$i/$n"]+x}" ]]; then
        SH_OUT="${SH_CACHE["$i/$n"]}"
        return 0
    fi
    TH_ENV=()
    th --shard "$i/$n" --list-units || return 1
    if [[ "$TH_RC" -ne 0 ]]; then
        bad "--shard $i/$n --list-units exited $TH_RC, expected 0: $(tail_of "$TH_ERR")"
        return 1
    fi
    SH_CACHE["$i/$n"]="$TH_OUT"
    SH_OUT="$TH_OUT"
}

sorted() { printf '%s\n' "$1" | sort; }
count_lines() { printf '%s\n' "$1" | grep -c . || true; }

ks1() {
    th_ready || return
    get_all || return
    local expected listed dup first last
    expected="$({
        grep -oE '^run_[a-z0-9_]+\(\)' "$REAL_HOOKS" | sed 's/()$//'
        echo run_addon_imported_symbols
    } | grep -vxF run_case | sort -u)"
    listed="$ALL_LIST"
    dup="$(printf '%s\n' "$listed" | sort | uniq -d)"
    [[ -z "$dup" ]] || { bad "duplicate unit(s) listed: $dup"; return; }
    first="$(printf '%s\n' "$listed" | head -n 1)"
    last="$(printf '%s\n' "$listed" | tail -n 1)"
    [[ "$first" == run_fixture_sweep ]] || { bad "first unit is [$first], expected run_fixture_sweep"; return; }
    [[ "$last" == run_addon_imported_symbols ]] || { bad "last unit is [$last], expected run_addon_imported_symbols"; return; }
    if [[ "$(sorted "$listed")" != "$(sorted "$expected")" ]]; then
        bad "listed units differ from the file's own run_* definitions: missing [$(comm -13 <(sorted "$listed") <(sorted "$expected") | tr '\n' ' ')] extra [$(comm -23 <(sorted "$listed") <(sorted "$expected") | tr '\n' ' ')]"
    fi
}

ks2() {
    th_ready || return
    get_all || return
    local units n i joined sets
    units="$(count_lines "$ALL_LIST")"
    sets=(1 2 6 7 12 "$units")
    for n in "${sets[@]}"; do
        joined=""
        for ((i = 1; i <= n; i++)); do
            get_shard "$n" "$i" || return
            [[ -n "$SH_OUT" ]] || { bad "shard $i/$n is empty"; return; }
            joined+="$SH_OUT"$'\n'
        done
        if [[ -n "$(printf '%s' "$joined" | sort | uniq -d)" ]]; then
            bad "N=$n: shards overlap on [$(printf '%s' "$joined" | sort | uniq -d | tr '\n' ' ')]"
            return
        fi
        if [[ "$(printf '%s' "$joined" | sort)" != "$(sorted "$ALL_LIST")" ]]; then
            bad "N=$n: the union of the shards differs from --list-units"
            return
        fi
    done
}

ks3() {
    th_ready || return
    get_all || return
    local units n first again
    get_shard 1 1 || return
    [[ "$SH_OUT" == "$ALL_LIST" ]] || { bad "--shard 1/1 --list-units differs from --list-units"; return; }
    units="$(count_lines "$ALL_LIST")"
    for n in 1 2 6 7 12 "$units"; do
        get_shard "$n" 1 || return
        grep -qxF run_fixture_sweep <<<"$SH_OUT" \
            || { bad "run_fixture_sweep is not in shard 1/$n"; return; }
    done
    TH_ENV=()
    th --shard 3/7 --list-units || return
    first="$TH_OUT"
    th --shard 3/7 --list-units || return
    again="$TH_OUT"
    [[ -n "$first" && "$first" == "$again" ]] || bad "two calls of --shard 3/7 --list-units differ: [$first] vs [$again]"
}

ks4() {
    th_ready || return
    get_all || return
    local units trace v
    units="$(count_lines "$ALL_LIST")"
    trace="$SCRATCH/ks4.trace"
    for v in '0/3' '4/3' '1/0' 'a/b' '3' '1/3/5' '01/3' '' "1/$((units + 1))"; do
        rm -f "$trace"
        TH_ENV=(CWK_UNIT_NOOP=1 "CWK_UNIT_TRACE=$trace")
        th --shard "$v" || { TH_ENV=(); return; }
        TH_ENV=()
        [[ "$TH_RC" -eq 2 ]] || { bad "--shard [$v]: exit $TH_RC, expected 2"; return; }
        grep -qi 'usage' <<<"$TH_ERR" || { bad "--shard [$v]: no usage line on stderr: [$TH_ERR]"; return; }
        ! grep -qF 'Hook fixtures' <<<"$TH_OUT" || { bad "--shard [$v]: a Hook fixtures line reached stdout"; return; }
        [[ ! -s "$trace" ]] || { bad "--shard [$v]: a unit ran before the refusal"; return; }
    done
}

ks5() {
    th_ready || return
    local trace v
    trace="$SCRATCH/ks5.trace"
    for v in '--shrad 1/2' '--list-unit'; do
        rm -f "$trace"
        TH_ENV=(CWK_UNIT_NOOP=1 "CWK_UNIT_TRACE=$trace")
        # shellcheck disable=SC2086
        th $v || { TH_ENV=(); return; }
        TH_ENV=()
        [[ "$TH_RC" -eq 2 ]] || { bad "[$v]: exit $TH_RC, expected 2"; return; }
        grep -qi 'usage' <<<"$TH_ERR" || { bad "[$v]: no usage line on stderr: [$TH_ERR]"; return; }
        ! grep -qF 'Hook fixtures' <<<"$TH_OUT" || { bad "[$v]: a Hook fixtures line reached stdout"; return; }
        [[ ! -s "$trace" ]] || { bad "[$v]: a unit ran before the refusal"; return; }
    done
}

ks16() {
    th_ready || return
    get_all || return
    local trace n i traced all_traced
    trace="$SCRATCH/ks16.trace"
    for n in 2 7; do
        all_traced=""
        for ((i = 1; i <= n; i++)); do
            get_shard "$n" "$i" || return
            rm -f "$trace"
            TH_ENV=(CWK_UNIT_NOOP=1 "CWK_UNIT_TRACE=$trace")
            th --shard "$i/$n" || { TH_ENV=(); return; }
            TH_ENV=()
            [[ "$TH_RC" -eq 0 ]] || { bad "no-op run --shard $i/$n exited $TH_RC: $(tail_of "$TH_ERR")"; return; }
            traced="$(cat "$trace" 2>/dev/null || true)"
            [[ "$traced" == "$SH_OUT" ]] || { bad "--shard $i/$n traced [$traced], its list prints [$SH_OUT]"; return; }
            all_traced+="$traced"$'\n'
        done
        [[ "$(printf '%s' "$all_traced" | sort)" == "$(sorted "$ALL_LIST")" ]] \
            || { bad "N=$n: the traces over i, sorted, differ from --list-units sorted"; return; }
    done
    rm -f "$trace"
    TH_ENV=(CWK_UNIT_NOOP=1 "CWK_UNIT_TRACE=$trace")
    th || { TH_ENV=(); return; }
    TH_ENV=()
    [[ "$TH_RC" -eq 0 ]] || { bad "no-op unsharded run exited $TH_RC: $(tail_of "$TH_ERR")"; return; }
    traced="$(cat "$trace" 2>/dev/null || true)"
    [[ "$traced" == "$ALL_LIST" ]] || bad "the unsharded run traced a different list than --list-units"
}

# ---------------------------------------------------------------------------------------
# The runner, on a git-initialised scratch tree.
# ---------------------------------------------------------------------------------------
TREE=""
RUN_ENV=()
R_OUT=""
R_ERR=""
R_RC=0
R_SECS=0
R_MERGE=1

runner_ready() {
    if [[ ! -f "$RUNNER_SRC" ]]; then
        bad 'kit-suites.sh missing'
        return 1
    fi
}

put_stub() {
    cat >"$TREE/.claude/hooks/$1"
    chmod 755 "$TREE/.claude/hooks/$1"
}

new_tree() {
    TREE="$(mktemp -d "$SCRATCH/tree.XXXXXX")"
    RUN_ENV=()
    R_MERGE=1
    git -C "$TREE" init -q
    mkdir -p "$TREE/.claude/scripts" "$TREE/.claude/hooks"
    cp "$RUNNER_SRC" "$TREE/.claude/scripts/kit-suites.sh"
    chmod 755 "$TREE/.claude/scripts/kit-suites.sh"
    put_stub test-a.sh <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo "$(basename "$0")" >>"$ROOT/ran.log"
echo 'A: 3 case(s), all green.'
EOF
    put_stub test-b.sh <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo "$(basename "$0")" >>"$ROOT/ran.log"
echo 'B: 2 case(s), all green.'
echo ''
EOF
    put_stub test-hooks.sh <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
UNITS=(u1 u2 u3 u4 u5)
i=1
n=1
list=0
while (($#)); do
    case "$1" in
        --list-units) list=1 ;;
        --shard) shift; i="${1%/*}"; n="${1#*/}" ;;
    esac
    shift
done
sel=()
for k in "${!UNITS[@]}"; do
    if ((k % n == i - 1)); then sel+=("${UNITS[k]}"); fi
done
if ((list)); then
    printf '%s\n' "${sel[@]}"
    exit 0
fi
rc=0
for u in "${sel[@]}"; do
    echo "$u" >>"$ROOT/unit.log"
    if grep -qx "$u" "$ROOT/fail-units" 2>/dev/null; then
        echo "FAIL stub / $u: broken" >&2
        rc=1
    fi
done
if ((rc)); then
    echo "1 fixture failure(s) across ${#sel[@]} case(s)." >&2
    exit 1
fi
echo "Hook fixtures: ${#sel[@]} case(s), all green."
EOF
    cat >"$TREE/.claude/hooks/kit-doctor.py" <<'EOF'
#!/usr/bin/env python3
print("doctor: all clear")
EOF
    chmod 755 "$TREE/.claude/hooks/kit-doctor.py"
}

seal_tree() {
    local f
    git -C "$TREE" add -A >/dev/null 2>&1
    for f in "$TREE"/.claude/hooks/test-*.sh; do
        [[ -x "$f" ]] || git -C "$TREE" update-index --chmod=-x -- "${f#"$TREE"/}" >/dev/null 2>&1
    done
    git -C "$TREE" -c user.name=fixture -c user.email=fixture@example.invalid \
        -c commit.gpgsign=false commit -q -m stub >/dev/null 2>&1
}

run_runner() {
    local start="$SECONDS"
    if [[ "$R_MERGE" -eq 1 ]]; then
        R_OUT="$(cd "$TREE" && env ${RUN_ENV[@]+"${RUN_ENV[@]}"} timeout -k 5 120 \
            "$TREE/.claude/scripts/kit-suites.sh" "$@" 2>&1 </dev/null)"
        R_RC=$?
        R_ERR=""
    else
        R_OUT="$(cd "$TREE" && env ${RUN_ENV[@]+"${RUN_ENV[@]}"} timeout -k 5 120 \
            "$TREE/.claude/scripts/kit-suites.sh" "$@" 2>"$SCRATCH/r.err" </dev/null)"
        R_RC=$?
        R_ERR="$(<"$SCRATCH/r.err")"
    fi
    R_SECS=$((SECONDS - start))
}

want_line() {
    local n
    n="$(grep -cE -- "$1" <<<"$R_OUT")"
    [[ "$n" -eq 1 ]] || { bad "expected exactly one line matching /$1/, got $n; output: $(tail_of "$R_OUT")"; return 1; }
}

want_rc() {
    [[ "$R_RC" -eq "$1" ]] || { bad "runner exit $R_RC, expected $1; output: $(tail_of "$R_OUT")"; return 1; }
}

ok_re() { printf '^kit-suites: %s ok \\([0-9]+s\\) %s %s$' "$1" "$DASH" "$2"; }

ks6() {
    runner_ready || return
    new_tree
    seal_tree
    run_runner --shards 2
    want_rc 0 || return
    want_line "$(ok_re 'test-a\.sh' 'A: 3 case\(s\), all green\.')" || return
    want_line "$(ok_re 'test-b\.sh' 'B: 2 case\(s\), all green\.')" || return
    want_line "$(ok_re 'test-hooks\.sh \[1/2\]' 'Hook fixtures: 3 case\(s\), all green\.')" || return
    want_line "$(ok_re 'test-hooks\.sh \[2/2\]' 'Hook fixtures: 2 case\(s\), all green\.')" || return
    want_line "$(ok_re 'kit-doctor' 'doctor: all clear')" || return
    want_line '^kit-suites: 5 job\(s\), 0 red, [0-9]+s wall$' || return
}

ks7() {
    runner_ready || return
    new_tree
    put_stub test-b.sh <<'EOF'
#!/usr/bin/env bash
echo 'FAIL b / case-1: broken' >&2
exit 1
EOF
    seal_tree
    run_runner --shards 2
    want_rc 1 || return
    want_line '^kit-suites: test-b\.sh FAIL \(exit 1\)$' || return
    local blk
    blk="$(grep -A3 -E '^kit-suites: test-b\.sh FAIL \(exit 1\)$' <<<"$R_OUT")" && grep -qF 'FAIL b / case-1: broken' <<<"$blk" \
        || { bad "the FAIL line is not printed under the red line: $(tail_of "$R_OUT")"; return; }
    want_line "$(ok_re 'test-a\.sh' 'A: 3 case\(s\), all green\.')" || return
    want_line "$(ok_re 'test-hooks\.sh \[1/2\]' 'Hook fixtures: 3 case\(s\), all green\.')" || return
    want_line "$(ok_re 'test-hooks\.sh \[2/2\]' 'Hook fixtures: 2 case\(s\), all green\.')" || return
    want_line "$(ok_re 'kit-doctor' 'doctor: all clear')" || return
    want_line '^kit-suites: 5 job\(s\), 1 red, [0-9]+s wall$' || return
}

ks8() {
    runner_ready || return
    new_tree
    printf 'u4\n' >"$TREE/fail-units"
    seal_tree
    run_runner --shards 2
    want_rc 1 || return
    want_line '^kit-suites: test-hooks\.sh \[2/2\] FAIL \(exit 1\)$' || return
    local blk
    blk="$(grep -A3 -E '^kit-suites: test-hooks\.sh \[2/2\] FAIL' <<<"$R_OUT")" && grep -qF 'FAIL stub / u4: broken' <<<"$blk" \
        || { bad "the failing unit's FAIL line is not printed under the red line: $(tail_of "$R_OUT")"; return; }
    want_line "$(ok_re 'test-hooks\.sh \[1/2\]' 'Hook fixtures: 3 case\(s\), all green\.')" || return
    want_line "$(ok_re 'test-a\.sh' 'A: 3 case\(s\), all green\.')" || return
    want_line "$(ok_re 'test-b\.sh' 'B: 2 case\(s\), all green\.')" || return
    want_line '^kit-suites: 5 job\(s\), 1 red, [0-9]+s wall$' || return
}

ks9() {
    runner_ready || return
    local n logged
    for n in 1 2 5; do
        new_tree
        seal_tree
        run_runner --shards "$n"
        want_rc 0 || return
        logged="$(sort "$TREE/unit.log" 2>/dev/null | tr '\n' ' ')"
        [[ "$logged" == 'u1 u2 u3 u4 u5 ' ]] \
            || { bad "--shards $n executed the fake units as [$logged], expected exactly u1 u2 u3 u4 u5 once each"; return; }
    done
}

ks10() {
    runner_ready || return
    new_tree
    put_stub test-b.sh <<'EOF'
#!/usr/bin/env bash
echo 'last words before the kill'
kill -9 $$
EOF
    seal_tree
    run_runner --shards 2
    want_rc 1 || return
    want_line '^kit-suites: test-b\.sh FAIL \(exit 137\)$' || return
    local blk
    blk="$(grep -A25 -E '^kit-suites: test-b\.sh FAIL \(exit 137\)$' <<<"$R_OUT")" && grep -qF 'last words before the kill' <<<"$blk" \
        || { bad "the killed job's last lines are not printed: $(tail_of "$R_OUT")"; return; }
}

ks11() {
    runner_ready || return
    new_tree
    put_stub test-b.sh <<'EOF'
#!/usr/bin/env bash
sleep 6061
EOF
    seal_tree
    RUN_ENV=(KIT_SUITES_TIMEOUT=2)
    run_runner --shards 2
    want_rc 1 || return
    want_line '^kit-suites: test-b\.sh TIMEOUT \([0-9]+s\)$' || return
    if [[ "$R_SECS" -gt 20 ]]; then bad "the runner took ${R_SECS}s, expected under 20s"; return; fi
    sleep 1
    if pgrep -f 'sleep 6061' >/dev/null || pgrep -f "$TREE/.claude/hooks/test-b.sh" >/dev/null; then
        pkill -f 'sleep 6061' 2>/dev/null
        pkill -f "$TREE/.claude/hooks/test-b.sh" 2>/dev/null
        bad "a process of the timed-out stub is still alive after the runner returned"
    fi
}

ks12() {
    runner_ready || return
    new_tree
    put_stub test-c.sh <<'EOF'
#!/usr/bin/env bash
echo 'C: 1 case(s), all green.'
EOF
    chmod 644 "$TREE/.claude/hooks/test-c.sh"
    seal_tree
    run_runner --shards 2
    want_rc 1 || return
    want_line '^kit-suites: test-c\.sh FAIL \(not executable\)$' || return
}

ks13() {
    runner_ready || return
    new_tree
    put_stub test-b.sh <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
n=$(( $(cat "$ROOT/counter" 2>/dev/null || echo 0) + 1 ))
echo "$n" >"$ROOT/counter"
if ((n == 1)); then
    echo 'FAIL b / flaky: first run fails' >&2
    exit 1
fi
echo 'B: 1 case(s), all green.'
EOF
    seal_tree
    run_runner --shards 2
    want_rc 1 || return
    want_line '^kit-suites: test-b\.sh FAIL \(exit 1\)$' || return
    [[ "$(cat "$TREE/counter" 2>/dev/null)" == 1 ]] \
        || bad "the failing job ran $(cat "$TREE/counter" 2>/dev/null || echo '?') time(s), expected exactly 1 (no retry)"
}

ks14_stub() {
    put_stub "$1" <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
mkdir -p "$ROOT/mk"
: >"$ROOT/mk/$(basename "$0")"
for _ in $(seq 1 100); do
    set -- "$ROOT"/mk/*
    if (($# >= 3)); then
        echo 'W: 1 case(s), all green.'
        exit 0
    fi
    sleep 0.1
done
echo "FAIL $(basename "$0") / wait: the other two markers never appeared" >&2
exit 1
EOF
}

ks14() {
    runner_ready || return
    local s reds
    new_tree
    for s in test-a.sh test-b.sh test-c.sh; do ks14_stub "$s"; done
    seal_tree
    RUN_ENV=(KIT_SUITES_JOBS=3)
    run_runner --shards 1
    want_rc 0 || return
    [[ "$(grep -cE '^kit-suites: test-[abc]\.sh ok ' <<<"$R_OUT")" -eq 3 ]] \
        || { bad "with KIT_SUITES_JOBS=3 the three waiting jobs did not all report ok: $(tail_of "$R_OUT")"; return; }
    new_tree
    for s in test-a.sh test-b.sh test-c.sh; do ks14_stub "$s"; done
    seal_tree
    RUN_ENV=(KIT_SUITES_JOBS=1)
    run_runner --shards 1
    reds="$(grep -cE '^kit-suites: test-[abc]\.sh FAIL' <<<"$R_OUT")"
    [[ "$reds" -ge 1 ]] || bad "with KIT_SUITES_JOBS=1 no waiting job failed, so the first run was not concurrent: $(tail_of "$R_OUT")"
}

ks15() {
    runner_ready || return
    local want a
    new_tree
    seal_tree
    run_runner --list-jobs --shards 3
    want_rc 0 || return
    want=$'test-a.sh\ntest-b.sh\ntest-hooks.sh [1/3]\ntest-hooks.sh [2/3]\ntest-hooks.sh [3/3]\nkit-doctor'
    [[ "$R_OUT" == "$want" ]] || { bad "--list-jobs --shards 3 printed [$R_OUT], expected the 6 names in contract order"; return; }
    [[ ! -e "$TREE/ran.log" ]] || { bad "--list-jobs ran a job"; return; }

    run_runner --only test-a.sh
    want_rc 0 || return
    want_line "$(ok_re 'test-a\.sh' 'A: 3 case\(s\), all green\.')" || return
    want_line '^kit-suites: 1 job\(s\), 0 red, [0-9]+s wall$' || return
    [[ "$(cat "$TREE/ran.log" 2>/dev/null)" == test-a.sh ]] \
        || { bad "--only test-a.sh ran [$(tr '\n' ' ' <"$TREE/ran.log")], expected test-a.sh alone"; return; }

    R_MERGE=0
    for a in '--bogus' '--shards 0' '--shards x' '--only nope'; do
        rm -f "$TREE/ran.log"
        # shellcheck disable=SC2086
        run_runner $a
        [[ "$R_RC" -eq 2 ]] || { bad "[$a]: exit $R_RC, expected 2"; return; }
        grep -qi 'usage' <<<"$R_ERR" || { bad "[$a]: no usage line on stderr: [$R_ERR]"; return; }
        [[ ! -e "$TREE/ran.log" ]] || { bad "[$a]: a job ran despite the refusal"; return; }
    done
}

ks17() {
    runner_ready || return
    new_tree
    put_stub test-a.sh <<'EOF'
#!/usr/bin/env bash
echo "locale: ${LC_ALL:-unset}"
EOF
    seal_tree
    RUN_ENV=(LC_ALL=C.UTF-8)
    run_runner --only test-a.sh
    want_rc 0 || return
    want_line "$(ok_re 'test-a\.sh' 'locale: C\.UTF-8')" || return
}

ks18_one() {
    local sig="$1" dest="$2" pid rp i left rc
    new_tree
    put_stub test-a.sh <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
echo $$ >"$ROOT/pid"
exec sleep 7333
EOF
    seal_tree
    set -m
    (cd "$TREE" && exec env KIT_SUITES_TIMEOUT=900 "$TREE/.claude/scripts/kit-suites.sh" --only test-a.sh \
        >"$TREE/runner.out" 2>&1 </dev/null) &
    rp=$!
    set +m
    for ((i = 0; i < 100; i++)); do
        [[ -s "$TREE/pid" ]] && break
        sleep 0.1
    done
    [[ -s "$TREE/pid" ]] || { kill -KILL "$rp" 2>/dev/null; bad "$sig: the stub never started"; return; }
    pid="$(cat "$TREE/pid")"
    if [[ "$dest" == group ]]; then kill "-$sig" -- "-$rp"; else kill "-$sig" "$rp"; fi
    for ((i = 0; i < 75; i++)); do
        kill -0 "$rp" 2>/dev/null || break
        sleep 0.2
    done
    if kill -0 "$rp" 2>/dev/null; then
        kill -KILL "$rp" 2>/dev/null
        kill -KILL "$pid" 2>/dev/null
        pkill -KILL -f "$TREE/.claude/hooks/test-a.sh" 2>/dev/null
        bad "$sig to the runner ($dest): the runner did not exit within 15 s"
        return
    fi
    rc=0
    wait "$rp" 2>/dev/null || rc=$?
    [[ "$rc" -ne 0 ]] || bad "$sig to the runner ($dest): the runner exited 0 instead of a signal status"
    left=1
    for ((i = 0; i < 75; i++)); do
        if ! kill -0 "$pid" 2>/dev/null && ! pgrep -f "$TREE/.claude/hooks/test-a.sh" >/dev/null; then
            left=0
            break
        fi
        sleep 0.2
    done
    if [[ "$left" -eq 1 ]]; then
        kill -KILL "$pid" 2>/dev/null
        pkill -KILL -f "$TREE/.claude/hooks/test-a.sh" 2>/dev/null
        bad "$sig to the runner ($dest): the job's processes survived the runner"
    fi
}

ks18() {
    runner_ready || return
    ks18_one TERM pid
    ks18_one INT group
}

ks19() {
    runner_ready || return
    new_tree
    put_stub test-a.sh <<'EOF'
#!/usr/bin/env bash
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
printf 'stray\n' >"$ROOT/stray.txt"
git -C "$ROOT" add stray.txt
echo 'A: 1 case(s), all green.'
EOF
    seal_tree
    run_runner --only test-a.sh
    want_rc 1 || return
    want_line '^kit-suites: FAIL repo index changed during the run: stray\.txt$' || return
    want_line '^kit-suites: 1 job\(s\), 1 red, [0-9]+s wall$' || return
    new_tree
    seal_tree
    run_runner --only test-a.sh
    want_rc 0 || return
    if grep -q 'repo index changed' <<<"$R_OUT"; then
        bad "a run that staged nothing reported an index change: $(tail_of "$R_OUT")"
    fi
}

begin KS1 'test-hooks.sh --list-units prints exactly the file'"'"'s own run_* units once each, sweep first, addon symbols last'
ks1
begin KS2 'for N in 1, 2, 6, 7, 12 and the unit count the shard lists are disjoint, non-empty and union to --list-units'
ks2
begin KS3 '--shard 1/1 equals --list-units, run_fixture_sweep sits in shard 1 for every N, and --shard 3/7 is stable'
ks3
begin KS4 '--shard refuses malformed values and N above the unit count with exit 2, a usage line and nothing run'
ks4
begin KS5 'an unknown first word starting with -- exits 2 with a usage line instead of running the suite'
ks5
begin KS16 'a no-op run of --shard i/N traces exactly the units its list prints, and the traces union to --list-units'
ks16
begin KS6 'all stubs green: exit 0, one ok line per job ending with the stub last line, summary 5 job(s), 0 red'
ks6
begin KS7 'a red test-b.sh: exit 1, the FAIL (exit 1) line with the FAIL line under it, every other job still ok'
ks7
begin KS8 'a failing fake unit 4 makes test-hooks.sh [2/2] FAIL with the unit FAIL line, [1/2] stays ok'
ks8
begin KS9 'the shard runs execute each of the 5 fake units exactly once for --shards 1, 2 and 5'
ks9
begin KS10 'a job killed by kill -9 with no FAIL line is FAIL (exit 137), its last lines printed, runner exit 1'
ks10
begin KS11 'KIT_SUITES_TIMEOUT=2 on a sleeping job: TIMEOUT, exit 1, back within 20s, no orphan process'
ks11
begin KS12 'a suite committed without the exec bit is FAIL (not executable), runner exit 1'
ks12
begin KS13 'a job failing on its first run is FAIL and is never retried (counter reads 1)'
ks13
begin KS14 'jobs run concurrently: three mutually waiting jobs are ok with KIT_SUITES_JOBS=3 and red with 1'
ks14
begin KS15 '--list-jobs, --only and the refusals of an unknown option, --shards 0, --shards x, --only nope'
ks15
begin KS17 'the runner hands its jobs the caller locale unchanged (a UTF-8 case must not run under C)'
ks17
begin KS18 'SIGTERM to the runner, and SIGINT to its process group, leave no job process alive'
ks18
begin KS19 'a job that stages a file in the runner'"'"'s repo makes the run red and names the path; a run that stages nothing says nothing'
ks19

if [[ "$CASES" -lt 19 ]]; then
    CUR_ID=harness
    CUR_TITLE=floor
    bad "only $CASES case(s) ran, expected 19"
fi

if [[ "$FAILURES" -gt 0 ]]; then
    printf '%d fixture failure(s) across %d case(s).\n' "$FAILURES" "$CASES" >&2
    exit 1
fi
printf 'Kit suites fixtures: %d case(s), all green.\n' "$CASES"
