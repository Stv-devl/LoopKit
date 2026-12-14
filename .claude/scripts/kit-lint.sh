#!/usr/bin/env bash
# kit-lint.sh — the kit repo's local twin of the lint steps in .github/workflows/kit-ci.yml.
#
# /loop:ship runs it from the kit repo's `extra-gates` (.claude/overlays/commands/loop/ship.md),
# so a pass cannot ship green and then fail CI on lint. Same tools, versions, flags and paths
# as kit-ci.yml (test-workflow-contracts.sh K4a/K4b pin the pair), through pinned uvx runners
# so nothing has to be installed system-wide.
#
# Every step runs, even after a failure; one line per step:
#   kit-lint: <step> ok | FAIL (the tool's output above it) | MISSING: <reason>
# MISSING comes only from the runner probe (`--version`), FAIL only from a lint run after a
# passing probe. Exit 0 when every step is ok, 1 otherwise, 2 outside the kit source or on a
# bad argument.
#
# pipe-grep needs no runner: it refuses a producer piped into a quiet grep in any kit script under
# pipefail (grep quits on the first match, the producer dies of SIGPIPE, pipefail fails the line at
# random). kit-ci.yml's lint job runs it alone: `kit-lint.sh --only pipe-grep`.
set -uo pipefail

ONLY=""
case "${1:-}" in
    "") ;;
    --only)
        ONLY="${2:-}"
        if [[ "$ONLY" != pipe-grep ]]; then
            echo "kit-lint: unknown step for --only: '${ONLY}' (the only one is pipe-grep)" >&2
            exit 2
        fi
        ;;
    *)
        echo "kit-lint: unknown argument '$1' (usage: kit-lint.sh [--only pipe-grep])" >&2
        exit 2
        ;;
esac

ROOT="${KIT_LINT_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"
SHELLCHECK_RUNNER=(--from shellcheck-py==0.11.0.1 shellcheck)
RUFF_RUNNER=(ruff@0.17.4)
ACTIONLINT_RUNNER=(--from actionlint-py==1.7.12.24 actionlint)

if [[ ! -e "$ROOT/install.sh" || ! -d "$ROOT/addons" || -e "$ROOT/.claude/INSTALL_PROFILE" ]]; then
    echo "kit-lint: kit source only (root install.sh and addons/, no .claude/INSTALL_PROFILE): $ROOT" >&2
    exit 2
fi
cd "$ROOT" || exit 2

STATUS=0
WORK="$(mktemp -d)"
trap 'rm -r "$WORK"' EXIT

# probe <step> <runner...>: prints the MISSING line and returns 1 when the runner cannot run.
probe() {
    local step="$1" out
    shift
    if ! command -v uvx >/dev/null 2>&1; then
        echo "kit-lint: $step MISSING: uvx not found"
        return 1
    fi
    if ! out="$(uvx "$@" --version 2>&1)"; then
        printf '%s\n' "$out"
        echo "kit-lint: $step MISSING: runner failed ($(head -n 1 <<<"$out"))"
        return 1
    fi
    return 0
}

# report <step> <rc> <output>
report() {
    if [[ "$2" -eq 0 ]]; then
        echo "kit-lint: $1 ok"
    else
        printf '%s\n' "$3"
        echo "kit-lint: $1 FAIL"
        STATUS=1
    fi
}

# pipe_grep_step: one `<path>:<line>: …` line per hit, then the step line. A file is in scope when
# it holds a `set -…o pipefail` line; `\`-continued lines are joined (the hit names the first);
# comment lines are skipped; `||` never counts as a pipe.
pipe_grep_step() {
    local f hits=""
    for f in .claude/hooks/*.sh .claude/scripts/*.sh ./*.sh addons/*/hooks/*.sh; do
        [[ -f "$f" ]] || continue
        hits+="$(awk -v file="${f#./}" '
            function hit(l,   seg) {
                gsub(/\|\|/, "  ", l)
                while (match(l, /\|[[:space:]]*grep([[:space:]]+-[^[:space:]]+)*/)) {
                    seg = substr(l, RSTART, RLENGTH)
                    if (seg ~ /[[:space:]]-[a-zA-Z]*q[a-zA-Z]*([[:space:]]|$)/) return 1
                    if (seg ~ /[[:space:]]--(quiet|silent)([[:space:]]|$)/) return 1
                    l = substr(l, RSTART + RLENGTH)
                }
                return 0
            }
            { lines[NR] = $0 }
            /^[[:space:]]*set[[:space:]]+-[a-zA-Z]*o[[:space:]]+pipefail/ { pf = 1 }
            END {
                if (!pf) exit
                i = 1
                while (i <= NR) {
                    s = i; l = lines[i]
                    while (l ~ /\\$/ && i < NR) { sub(/\\$/, " ", l); i++; l = l lines[i] }
                    i++
                    if (l ~ /^[[:space:]]*#/) continue
                    if (hit(l)) printf "%s:%d: pipe into grep -q under pipefail\n", file, s
                }
            }' "$f")"$'\n'
    done
    hits="$(grep -v '^$' <<<"$hits")"
    if [[ -z "$hits" ]]; then report pipe-grep 0 ""; else report pipe-grep 1 "$hits"; fi
}

if [[ "$ONLY" == pipe-grep ]]; then
    pipe_grep_step
    exit "$STATUS"
fi

out=""
rc=0
if probe shellcheck "${SHELLCHECK_RUNNER[@]}"; then
    out="$(uvx "${SHELLCHECK_RUNNER[@]}" -S warning .claude/hooks/*.sh .claude/scripts/*.sh 2>&1)"
    rc=$?
    report shellcheck "$rc" "$out"
else
    STATUS=1
fi

if probe ruff "${RUFF_RUNNER[@]}"; then
    out="$(uvx "${RUFF_RUNNER[@]}" check --select E4,E7,E9,F .claude/hooks .claude/scripts 2>&1)"
    rc=$?
    report ruff "$rc" "$out"
else
    STATUS=1
fi

ACTIONLINT_OK=0
if probe actionlint "${ACTIONLINT_RUNNER[@]}"; then
    ACTIONLINT_OK=1
    out="$(uvx "${ACTIONLINT_RUNNER[@]}" .github/workflows/*.yml 2>&1)"
    rc=$?
    report actionlint "$rc" "$out"
else
    STATUS=1
fi

for f in templates/github/publish/*.yml; do
    t="$(basename "$f" .yml)"
    if [[ "$ACTIONLINT_OK" -ne 1 ]]; then
        echo "kit-lint: actionlint-targets:$t MISSING: actionlint runner unavailable"
        continue
    fi
    d="$(mktemp -d "$WORK/target.XXXXXX")"
    if ! out="$(./install.sh "$d" --deploy="$t" </dev/null 2>&1)"; then
        report "actionlint-targets:$t" 1 "$out"
        continue
    fi
    out="$(uvx "${ACTIONLINT_RUNNER[@]}" "$d"/.github/workflows/*.yml 2>&1)"
    rc=$?
    report "actionlint-targets:$t" "$rc" "$out"
done

if [[ "$ACTIONLINT_OK" -ne 1 ]]; then
    echo "kit-lint: actionlint-targets:nextjs MISSING: actionlint runner unavailable"
else
    d="$(mktemp -d "$WORK/target.XXXXXX")"
    if ! out="$(./install.sh "$d" --nextjs </dev/null 2>&1)"; then
        report "actionlint-targets:nextjs" 1 "$out"
    else
        out="$(uvx "${ACTIONLINT_RUNNER[@]}" "$d"/.github/workflows/*.yml 2>&1)"
        rc=$?
        report "actionlint-targets:nextjs" "$rc" "$out"
    fi
fi

pipe_grep_step

exit "$STATUS"
