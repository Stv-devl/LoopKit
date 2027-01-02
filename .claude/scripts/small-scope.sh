#!/usr/bin/env bash
# Scope of a small ticket (docs/specs/small-lane.md, S5), from inside its worktree.
# Read-only. Prints `ok` and exits 0, or every refusal, one per line, and exits 1.
# The base is the parent of the first commit that added the spec, recomputed at each run. A spec git
# ignores has no commit: kit-track.py sealed it, so its base is where the branch leaves the snapshot's
# base branch, and the snapshot's sha256 says whether it was edited.
# Usage: small-scope.sh <name>

set -euo pipefail

SMALL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=small-lib.sh
source "$SMALL_DIR/small-lib.sh"

if [[ $# -ne 1 ]]; then
    echo "usage: small-scope.sh <name>" >&2
    exit 2
fi
name="$1"
if ! small_valid_name "$name"; then
    echo "invalid name: $name" >&2
    exit 2
fi
cd "$(git rev-parse --show-toplevel)"
spec="$(small_spec_file "$name")"
small_roots_load

# The commit the sealed ticket's branch leaves its base at; the snapshot's own when no base branch is left.
sealed_base() {
    local base ref
    local -a refs=()
    base="$(small_snapshot_field . base)"
    for ref in "refs/heads/$base" "refs/remotes/origin/$base"; do
        if git show-ref --verify --quiet "$ref"; then refs+=("$ref"); fi
    done
    if [[ ${#refs[@]} -gt 0 ]] && git merge-base HEAD "${refs[@]}"; then
        return
    fi
    small_snapshot_field . base_sha
}

sealed="$(small_sealed . "$name")"
if [[ -n "$sealed" ]]; then
    base_commit="$(sealed_base)"
    files=""
    [[ ! -f "$spec" ]] || files="$(small_spec_files "$spec")"
else
    spec_commit="$(git log --diff-filter=A --format=%H --reverse -- "$spec" | sed -n 1p)"
    if [[ -z "$spec_commit" ]]; then
        echo "no spec commit: $spec" >&2
        exit 2
    fi
    base_commit="$spec_commit^"
    files="$(git show "$spec_commit:$spec" | small_spec_files -)"
fi

# Whether the spec differs from the one the user validated.
spec_edited() {
    if [[ -n "$sealed" ]]; then
        [[ ! -f "$spec" || "$(small_sha256 "$spec")" != "$sealed" ]]
        return
    fi
    ! git diff --quiet "$spec_commit" -- "$spec" \
        || [[ -n "$(git log --diff-filter=D --format=%H "$spec_commit..HEAD" -- "$spec")" ]]
}

excluded=(-- . ":!$spec" ":!docs/work/small-$name/")
problems=()

while IFS= read -r path; do
    [[ -n "$path" ]] || continue
    grep -Fxq -- "$path" <<<"$files" || problems+=("scope drift: $path")
    if ! verdict="$("$SMALL_DIR/small-paths.sh" "$path")"; then
        problems+=("$verdict")
    fi
done < <({
    git diff --no-renames --name-only "$base_commit" "${excluded[@]}"
    git diff --cached --no-renames --name-only "$base_commit" "${excluded[@]}"
    git ls-files --others --exclude-standard "${excluded[@]}"
} | sort -u)

if spec_edited; then problems+=("spec edited"); fi

if [[ ${#problems[@]} -gt 0 ]]; then
    printf '%s\n' "${problems[@]}"
    exit 1
fi
echo ok
