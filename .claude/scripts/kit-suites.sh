#!/usr/bin/env bash
# Run every kit suite in parallel and name the red ones: each .claude/hooks/test-*.sh,
# test-hooks.sh split in N shards (--shard i/N), then kit-doctor. One line per job as it
# ends, one summary line, exit 1 iff a job is red. A red job is never retried.
#
#   kit-suites.sh [--shards N] [--list-jobs] [--only <job>]...
#   env: KIT_SUITES_JOBS (parallel cap, default nproc), KIT_SUITES_TIMEOUT (per job, s, default 1800)

set -uo pipefail

KIT_SUITES_SHARDS=12

usage() {
    printf 'usage: kit-suites.sh [--shards N] [--list-jobs] [--only <job>]...\n' >&2
    exit 2
}

ROOT="$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel 2>/dev/null)" \
    || { printf 'kit-suites: not inside a git work tree\n' >&2; exit 2; }
HOOKS="$ROOT/.claude/hooks"

shards="$KIT_SUITES_SHARDS"
list=0
only=()
while (($#)); do
    case "$1" in
        --shards)
            [[ $# -ge 2 && "$2" =~ ^[1-9][0-9]{0,3}$ ]] || usage
            shards="$2"
            shift 2
            ;;
        --list-jobs) list=1; shift ;;
        --only)
            [[ $# -ge 2 && -n "$2" ]] || usage
            only+=("$2")
            shift 2
            ;;
        *) usage ;;
    esac
done

cap="${KIT_SUITES_JOBS:-$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)}"
limit="${KIT_SUITES_TIMEOUT:-1800}"
[[ "$cap" =~ ^[1-9][0-9]*$ && "$limit" =~ ^[1-9][0-9]*$ ]] || usage

# The jobs keep the caller's locale (a hook's UTF-8 cases fail under C); only the order is C.
jobs=()
while IFS= read -r f; do
    [[ -n "$f" ]] && jobs+=("$f")
done < <(for f in "$HOOKS"/test-*.sh; do
    [[ -e "$f" && "${f##*/}" != test-hooks.sh ]] && printf '%s\n' "${f##*/}"
done | LC_ALL=C sort)
if [[ -e "$HOOKS/test-hooks.sh" ]]; then
    for ((i = 1; i <= shards; i++)); do jobs+=("test-hooks.sh [$i/$shards]"); done
fi
jobs+=(kit-doctor)

if ((${#only[@]})); then
    picked=()
    for o in "${only[@]}"; do
        found=0
        for j in "${jobs[@]}"; do [[ "$j" == "$o" ]] && found=1; done
        ((found)) || usage
    done
    for j in "${jobs[@]}"; do
        for o in "${only[@]}"; do
            if [[ "$j" == "$o" ]]; then picked+=("$j"); break; fi
        done
    done
    jobs=("${picked[@]}")
fi

if ((list)); then
    printf '%s\n' "${jobs[@]}"
    exit 0
fi

TIMEOUT_BIN="$(command -v timeout || command -v gtimeout)" \
    || { printf 'kit-suites: needs timeout (coreutils)\n' >&2; exit 2; }

# A test seam of test-hooks.sh left exported would turn every shard into a 0-case green run.
unset CWK_UNIT_NOOP CWK_UNIT_TRACE CWK_CASE_PREFIX

LOGS="$(mktemp -d)"
trap 'rm -rf "$LOGS"' EXIT

# On INT/TERM/HUP: signal each running job's timeout (its own process group), reap, exit 128+sig.
stop_jobs() {
    local sig="$1" code="$2" f p i alive
    trap '' INT TERM HUP
    printf 'kit-suites: interrupted (%s), stopping the running jobs\n' "$sig" >&2
    for f in "$LOGS"/*.pid; do
        [[ -e "$f" ]] || continue
        p="$(<"$f")"
        [[ "$p" =~ ^[0-9]+$ ]] || continue
        kill -TERM -- "-$p" 2>/dev/null
        kill -TERM "$p" 2>/dev/null
    done
    for ((i = 0; i < 60; i++)); do
        alive=0
        for f in "$LOGS"/*.pid; do
            [[ -e "$f" ]] || continue
            p="$(<"$f")"
            if kill -0 "$p" 2>/dev/null; then alive=1; fi
        done
        ((alive)) || break
        sleep 0.2
    done
    for f in "$LOGS"/*.pid; do
        [[ -e "$f" ]] || continue
        p="$(<"$f")"
        kill -KILL -- "-$p" 2>/dev/null
        kill -KILL "$p" 2>/dev/null
    done
    wait 2>/dev/null
    exit "$code"
}
trap 'stop_jobs INT 130' INT
trap 'stop_jobs TERM 143' TERM
trap 'stop_jobs HUP 129' HUP

# run_job <index>: runs one job, then writes "<rc> <seconds>" (or "notexec 0") to <index>.done.
run_job() {
    local idx="$1" name="${jobs[$1]}" start="$SECONDS" rc file
    local -a cmd
    case "$name" in
        kit-doctor) cmd=(python3 "$HOOKS/kit-doctor.py") ;;
        "test-hooks.sh ["*)
            file="$HOOKS/test-hooks.sh"
            local s="${name#*[}"
            cmd=("$file" --shard "${s%]}")
            ;;
        *) file="$HOOKS/$name"; cmd=("$file") ;;
    esac
    if [[ -n "${file:-}" && ! -x "$file" ]]; then
        printf 'notexec 0\n' >"$LOGS/$idx.tmp"
    else
        cd "$ROOT" || exit 2
        "$TIMEOUT_BIN" -k 10 "$limit" "${cmd[@]}" >"$LOGS/$idx.log" 2>&1 </dev/null &
        printf '%s\n' "$!" >"$LOGS/$idx.pid"
        wait "$!"
        rc=$?
        rm -f "$LOGS/$idx.pid"
        printf '%s %s\n' "$rc" "$((SECONDS - start))" >"$LOGS/$idx.tmp"
    fi
    mv "$LOGS/$idx.tmp" "$LOGS/$idx.done"
}

red=0
# report <index>: the job's one line, and under a red one its FAIL lines or its last 20 lines.
report() {
    local idx="$1" name="${jobs[$1]}" rc secs log="$LOGS/$1.log" fails
    read -r rc secs <"$LOGS/$idx.done"
    if [[ "$rc" == 0 ]]; then
        printf 'kit-suites: %s ok (%ss) — %s\n' "$name" "$secs" "$(grep -v '^[[:space:]]*$' "$log" | tail -n 1)"
        return
    fi
    red=$((red + 1))
    if [[ "$rc" == notexec ]]; then
        printf 'kit-suites: %s FAIL (not executable)\n' "$name"
        return
    fi
    if [[ "$rc" == 124 ]] || { [[ "$rc" == 137 ]] && ((secs >= limit)); }; then
        printf 'kit-suites: %s TIMEOUT (%ss)\n' "$name" "$secs"
    else
        printf 'kit-suites: %s FAIL (exit %s)\n' "$name" "$rc"
    fi
    fails="$(grep '^[[:space:]]*FAIL' "$log")"
    if [[ -n "$fails" ]]; then
        printf '%s\n' "$fails" | sed 's/^/  /'
    else
        tail -n 20 "$log" | sed 's/^/  /'
    fi
}

# A suite must never stage into the repo it tests: the index listing is kept before the jobs and compared after.
git -C "$ROOT" ls-files --stage >"$LOGS/index.before" 2>/dev/null

wall_start="$SECONDS"
total="${#jobs[@]}"
next=0
running=0
reported=()
while ((next < total || running > 0)); do
    while ((running < cap && next < total)); do
        run_job "$next" &
        next=$((next + 1))
        running=$((running + 1))
    done
    if ((BASH_VERSINFO[0] > 4 || (BASH_VERSINFO[0] == 4 && BASH_VERSINFO[1] >= 3))); then
        wait -n 2>/dev/null
    else
        sleep 0.2
    fi
    for ((k = 0; k < next; k++)); do
        if [[ -e "$LOGS/$k.done" && -z "${reported[k]:-}" ]]; then
            report "$k"
            reported[k]=1
            running=$((running - 1))
        fi
    done
done
wait

git -C "$ROOT" ls-files --stage >"$LOGS/index.after" 2>/dev/null
if ! cmp -s "$LOGS/index.before" "$LOGS/index.after"; then
    red=$((red + 1))
    changed="$(diff "$LOGS/index.before" "$LOGS/index.after" | awk -F '\t' '/^[<>] /{print $2}' | sort -u)"
    shown="$(printf '%s\n' "$changed" | head -n 10 | paste -sd ' ' -)"
    (($(printf '%s\n' "$changed" | wc -l) > 10)) && shown="$shown …"
    printf 'kit-suites: FAIL repo index changed during the run: %s\n' "$shown"
fi

printf 'kit-suites: %d job(s), %d red, %ds wall\n' "$total" "$red" "$((SECONDS - wall_start))"
((red == 0))
