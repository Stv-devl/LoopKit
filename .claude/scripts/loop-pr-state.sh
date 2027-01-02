#!/usr/bin/env bash
# Usage: loop-pr-state.sh [--chain] <branch> [<branch>…]
#
# The closing rule of a pass whose PR awaits merge (docs/specs/loop-to-pr.md, step 6). With one
# branch, prints exactly one word and exits 0; with several, prints one `<branch> <word>` line per
# branch, in argument order, and exits 0:
#   open              the PR is open
#   closable          merged into the default branch
#   stacked:<base>    merged into another feature branch (without --chain)
#   closed            closed unmerged
#   none              no PR for the branch
#   unknown           gh missing, unauthenticated or failing
#   orphaned:<base>   (--chain) merged into <base> after <base> itself had merged, and the head of the
#                     branch's own PR is not found in the default branch known locally
# --chain follows each stacked hop and prints `closable` when every hop merged into the next before
# that next one merged, or when the head of the branch's own PR is an ancestor of
# refs/remotes/origin/<default> (a rescue PR carried it). An ancestry that cannot be checked is never
# `closable`. Reads only, fetches nothing: a stale remote ref answers `orphaned`.

set -u

chain=0
if [[ "${1:-}" == --chain ]]; then
    chain=1
    shift
fi
usage() {
    echo "usage: loop-pr-state.sh [--chain] <branch> [<branch>…]" >&2
    exit 2
}
[[ $# -ge 1 ]] || usage
for arg in "$@"; do
    [[ -n "$arg" && "$arg" != -* ]] || usage
done

# report <branch> <word>: the bare word for a single branch, `<branch> <word>` for several.
report() {
    if [[ $# -eq 2 && $multi -eq 1 ]]; then echo "$1 $2"; else echo "$2"; fi
}
multi=0
[[ $# -gt 1 ]] && multi=1

# all_unknown <branch>…: the preflight failed, every branch reports `unknown`.
all_unknown() {
    local b
    for b in "$@"; do report "$b" unknown; done
    exit 0
}

command -v gh >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || all_unknown "$@"

default="$(gh repo view --json defaultBranchRef 2>/dev/null | jq -r '.defaultBranchRef.name // empty' 2>/dev/null)"
[[ -n "$default" ]] || all_unknown "$@"

# pr_fields <branch>: "<state>\t<base>\t<mergedAt>\t<head commit>", `none`, or `unknown`. An absent value
# is `-`: a tab `read` collapses an empty field and would shift the next one into its place.
pr_fields() {
    local out err rc
    err="$(mktemp)"
    out="$(gh pr view "$1" --json state,baseRefName,mergedAt,number,headRefOid 2>"$err")"
    rc=$?
    if [[ $rc -ne 0 ]]; then
        if grep -qi 'no pull requests found' "$err"; then echo none; else echo unknown; fi
        rm -f "$err"
        return
    fi
    rm -f "$err"
    out="$(jq -r 'select((.state | type) == "string" and (.baseRefName | type) == "string")
        | [.state, .baseRefName, .mergedAt, .headRefOid]
        | map(if type == "string" and . != "" then . else "-" end) | @tsv' <<<"$out" 2>/dev/null)"
    [[ -n "$out" ]] && echo "$out" || echo unknown
}

# in_default <commit>: the commit is an ancestor of the default branch's remote ref, as known locally.
in_default() {
    [[ "$1" =~ ^[0-9a-f]{40}([0-9a-f]{24})?$ ]] \
        && git merge-base --is-ancestor "$1" "refs/remotes/origin/$default" >/dev/null 2>&1
}

# pr_word <branch>: the one word for this branch, its hop count and merge time starting fresh.
pr_word() {
    local branch="$1" merged_at="" hops=0 own_head="" fields state base at head
    while :; do
        fields="$(pr_fields "$branch")"
        if [[ "$fields" == none || "$fields" == unknown ]]; then
            [[ $hops -eq 0 ]] && echo "$fields" || echo "stacked:$branch"
            return
        fi
        IFS=$'\t' read -r state base at head <<<"$fields"
        [[ "$at" != - ]] || at=""
        [[ $hops -gt 0 ]] || own_head="$head"
        case "$state" in
            OPEN) echo open; return ;;
            CLOSED) echo closed; return ;;
            MERGED) ;;
            *) echo unknown; return ;;
        esac
        if [[ $hops -gt 0 && ( -z "$at" || -z "$merged_at" || ! "$merged_at" < "$at" ) ]]; then
            if in_default "$own_head"; then echo closable; else echo "orphaned:$branch"; fi
            return
        fi
        if [[ "$base" == "$default" ]]; then
            echo closable
            return
        fi
        if [[ $chain -eq 0 ]]; then
            echo "stacked:$base"
            return
        fi
        hops=$((hops + 1))
        if [[ $hops -gt 20 ]]; then
            echo unknown
            return
        fi
        merged_at="$at"
        branch="$base"
    done
}

for b in "$@"; do
    report "$b" "$(pr_word "$b")"
done
