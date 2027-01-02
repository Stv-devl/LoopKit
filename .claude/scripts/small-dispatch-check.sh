#!/usr/bin/env bash
# Dispatch preconditions of a small ticket (docs/specs/small-lane.md, S4), from any
# worktree of the repo. Read-only. Prints `ok` and exits 0, or one refusal line and exits 1; exits 3
# when the configuration cannot be read.
# Usage: small-dispatch-check.sh <name> <repo-relative path>...
#        small-dispatch-check.sh --status   one tab-separated line per small worktree: its name, its
#                                           state, the fact that decides it, then each closing command

set -euo pipefail

SMALL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=small-lib.sh
source "$SMALL_DIR/small-lib.sh"

MAX_TRACKS=3
BOARD=docs/product/backlog.md

# One line per small worktree. A ticket that holds a snapshot is closed by kit-track.py, which brings
# its ignored documents back; a bare `git worktree remove` would delete them, so on a kit-local
# project a ticket that holds such documents and no snapshot is offered no command.
print_status() {
    local dir track state source branch remove kit_local=0
    ! small_kit_local || kit_local=1
    for dir in .claude/worktrees/small-*/; do
        [[ -d "$dir" ]] || continue
        dir="${dir%/}"
        track="${dir##*/}"
        branch="feat/$track"
        IFS=$'\t' read -r state source < <(small_state "${track#small-}")
        if [[ "$kit_local" -eq 1 && ! -f "$dir/$SMALL_SNAPSHOT" ]] \
            && [[ -n "$(git -C "$dir" ls-files --others --ignored --exclude-standard -- \
                "$(small_spec_file "${track#small-}")" "docs/work/$track")" ]]; then
            printf '%s\t%s\t%s; no snapshot: save its ignored documents first\n' "$track" "$state" "$source"
            continue
        fi
        remove="git worktree remove $dir"
        if [[ -f "$dir/$SMALL_SNAPSHOT" ]]; then
            remove="python3 .claude/scripts/kit-track.py close $track"
            [[ "$state" != ejected ]] || remove+=" --ejected"
            [[ "$source" != "PR MERGED" ]] || remove+=" --merged"
        fi
        case "$state" in
            "in flight") printf '%s\t%s\t%s\n' "$track" "$state" "$source" ;;
            ejected) printf '%s\t%s\t%s\t%s\n' "$track" "$state" "$source" "$remove" ;;
            *) printf '%s\t%s\t%s\t%s\tgit branch -d %s\n' "$track" "$state" "$source" "$remove" "$branch" ;;
        esac
    done
}

if [[ $# -eq 1 && "$1" == --status ]]; then
    cd "$(small_main_tree)"
    print_status
    exit 0
fi

if [[ $# -lt 2 ]]; then
    echo "usage: small-dispatch-check.sh <name> <path>... | --status" >&2
    exit 2
fi
name="$1"
if ! small_valid_name "$name"; then
    echo "invalid name: $name" >&2
    exit 2
fi
shift
files=("$@")

refuse() {
    echo "$1"
    exit 1
}

small_roots_load
main_tree="$(small_main_tree)"
cd "$main_tree"

# A kit-local project is forked by kit-track.py, which seals a spec git ignores. A versioned kit is
# forked by git alone: there, a spec git ignores would never reach the branch.
kit_local=0
if small_kit_local; then
    kit_local=1
elif git check-ignore -q "$(small_spec_file probe)" 2>/dev/null; then
    refuse "docs/ is ignored but the kit is versioned: small has nowhere to keep the ticket's spec; go through /loop:spec"
fi

in_loop_slugs() {
    [[ -f "$BOARD" ]] || return 0
    python3 -I -B - "$SMALL_DIR/../hooks/next-feature-on-clear.py" "$BOARD" "$branch" <<'PY'
import importlib.util
import sys
from pathlib import Path

spec = importlib.util.spec_from_file_location("next_feature_on_clear", sys.argv[1])
board = importlib.util.module_from_spec(spec)
spec.loader.exec_module(board)
for row in board.board_rows(Path(sys.argv[2])):
    entry = row.get("Entry artifact", "")
    if row.get("State") == "IN LOOP" and entry not in ("", "—"):
        slug = board.loop_slug(entry)
        handoff = board.handoff_of(Path.cwd(), entry)
        if handoff and board.awaits_merge(Path.cwd(), handoff) and sys.argv[3] != f"feat/{slug}":
            continue
        print(slug)
PY
}

# The pathspecs whose changes refuse the dispatch: every source root, or on a kit-local project the whole
# tree but the board, as `kit-track.py fork` does.
watched_paths() {
    local kind root tests
    if [[ "$kit_local" -eq 1 ]]; then
        printf '%s\n' . ":(exclude)$BOARD"
        return
    fi
    while IFS=$'\t' read -r kind root tests _; do
        printf '%s/\n' "$root"
        [[ "$kind" != python ]] || printf '%s/\n' "$tests"
    done <<<"$SMALL_ROOTS"
}

plan_files() {
    local line cell part
    local -a parts
    while IFS= read -r line; do
        [[ "$line" == \|* ]] || continue
        cell="${line#|}"
        cell="${cell%%|*}"
        if [[ "$cell" == *\`* ]]; then
            while [[ "$cell" =~ \`([^\`]+)\` ]]; do
                printf '%s\n' "${BASH_REMATCH[1]}"
                cell="${cell#*"${BASH_REMATCH[0]}"}"
            done
            continue
        fi
        IFS=, read -ra parts <<<"$cell"
        for part in "${parts[@]}"; do
            part="${part#"${part%%[![:space:]]*}"}"
            part="${part%"${part##*[![:space:]]}"}"
            [[ -n "$part" && "$part" != Path && "$part" != -* ]] && printf '%s\n' "$part"
        done
    done < <(small_section "$1" Files)
    return 0
}

branch="$(git branch --show-current)"
[[ -n "$branch" ]] || refuse "main tree detached"
dirty=""
mapfile -t watched < <(watched_paths)
IFS= read -r -d '' dirty < <(git status --porcelain -z --untracked-files=all -- "${watched[@]}") || true
[[ -z "$dirty" ]] || refuse "main tree dirty: ${dirty:3}"
if [[ "$kit_local" -eq 1 && "$(git status --porcelain -- "$BOARD" | cut -c1-2)" == *D* ]]; then
    refuse "main tree dirty: $BOARD"
fi
for path in "${files[@]}"; do
    [[ -z "$(git status --porcelain -- "$path")" ]] || refuse "main tree dirty: $path"
done

board_slugs="$(in_loop_slugs)" || refuse "board unreadable"
while IFS= read -r slug; do
    [[ -z "$slug" || -d ".claude/worktrees/$slug" ]] || refuse "waits behind main-tree loop $slug"
done <<<"$board_slugs"

if git show-ref --verify --quiet "refs/heads/feat/small-$name" \
    || [[ -e ".claude/worktrees/small-$name" ]] \
    || git cat-file -e "HEAD:$(small_spec_file "$name")" 2>/dev/null \
    || { [[ -e "$(small_spec_file "$name")" ]] && git check-ignore -q "$(small_spec_file "$name")"; }; then
    refuse "exists: propose $name-2"
fi

flight_names=()
flight_files=()
for dir in .claude/worktrees/*/; do
    [[ -d "$dir" ]] || continue
    dir="${dir%/}"
    track="${dir##*/}"
    if [[ "$track" == small-* ]]; then
        ticket="${track#small-}"
        spec="$(small_spec_file "$ticket")"
        IFS=$'\t' read -r state source < <(small_state "$ticket")
        [[ "$state" != "merged, to clean" ]] || continue
        flight_names+=("$track")
        if [[ "$state" == "failed dispatch" ]]; then
            flight_files+=("!$source (failed dispatch)")
        elif [[ -z "$(small_sealed "$dir" "$ticket")" ]]; then
            flight_files+=("$(git show "refs/heads/feat/small-$ticket:$spec" | small_spec_files -)")
        elif [[ -f "$dir/$spec" ]]; then
            flight_files+=("$(small_spec_files "$dir/$spec")")
        else
            flight_files+=("!its spec is missing")
        fi
    else
        plan="$dir/docs/work/$track/plan.md"
        flight_names+=("$track")
        if [[ -f "$plan" ]]; then
            flight_files+=("$(plan_files "$plan")")
        else
            flight_files+=("!no Files list yet")
        fi
    fi
done

[[ $((${#flight_names[@]} + 1)) -le $MAX_TRACKS ]] || refuse "queued"

for i in "${!flight_names[@]}"; do
    theirs="${flight_files[$i]}"
    [[ "$theirs" != "!"* ]] || refuse "waits behind ${flight_names[$i]}: ${theirs#!}"
    for path in "${files[@]}"; do
        if grep -Fxq -- "$path" <<<"$theirs"; then
            refuse "waits behind ${flight_names[$i]}: $path"
        fi
    done
done

for path in "${files[@]}"; do
    if small_needs_test "$(small_layer "$path")"; then
        grep -Fxqf <(small_test_of "$path") <<<"$(printf '%s\n' "${files[@]}")" || refuse "no test file: $path"
    fi
done

echo ok
