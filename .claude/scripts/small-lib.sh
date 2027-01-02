#!/usr/bin/env bash
# Shared helpers of the small-lane scripts (docs/specs/small-lane.md). Sourced, never run.
# Read-only: every function prints to stdout and writes nothing.

SMALL_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC2034  # read by the sourced hook-lib.sh
CWK_HOOK_TIMING=0
# shellcheck source=../hooks/hook-lib.sh
source "$SMALL_LIB_DIR/../hooks/hook-lib.sh"
SMALL_ROOT="$(cd "$SMALL_LIB_DIR/../.." && pwd)"

# The test-first layer words of THIS kit's .claude/project.json, never $CLAUDE_PROJECT_DIR's.
# An unreadable config exits non-zero with the reason: skipping the test-first check is never
# the answer to a file the lane cannot read.
small_tdd_load() {
    local rc=0
    if ! declare -F cwk_tdd_load >/dev/null 2>&1; then
        echo "small lane: hook-lib.sh is older than the small-lane scripts (no cwk_tdd_load)" >&2
        exit 3
    fi
    CLAUDE_PROJECT_DIR="$SMALL_ROOT" cwk_tdd_load || rc=$?
    if [[ "$rc" != 0 ]]; then
        echo "small lane: $CWK_CFG_REASON" >&2
        exit 3
    fi
}

# The source roots of THIS kit's .claude/project.json, in SMALL_ROOTS: the tab-separated records of
# `project_config.py source-roots`. No file means `src` alone; an unreadable one exits 3 with the reason.
SMALL_ROOTS=""
small_roots_load() {
    local config="$SMALL_ROOT/.claude/project.json"
    [[ -z "$SMALL_ROOTS" ]] || return 0
    if [[ ! -e "$config" && ! -L "$config" ]]; then
        SMALL_ROOTS=$'front\tsrc'
        return 0
    fi
    if ! SMALL_ROOTS="$(python3 -I -B "$SMALL_ROOT/.claude/hooks/project_config.py" source-roots "$SMALL_ROOT")" \
        || [[ -z "$SMALL_ROOTS" ]]; then
        echo "small lane: the source roots of .claude/project.json cannot be read" >&2
        exit 3
    fi
}

# The source roots, one record per line.
small_source_roots() {
    small_roots_load
    printf '%s\n' "$SMALL_ROOTS"
}

# The small spec of ticket <name>, repo-relative.
small_spec_file() {
    printf 'docs/specs/small/%s.md' "$1"
}

# The body of section `## <heading>` of a markdown file (or stdin with `-`).
small_section() {
    awk -v h="## $2" '$0 == h { on = 1; next } on && /^## / { exit } on { print }' "$1"
}

# The paths of a spec's `## Files` list, one per line.
small_spec_files() {
    small_section "$1" Files | sed -n 's/^- //p'
}

# The `Base:` line of a spec: `<branch> <sha>`.
small_spec_base() {
    sed -n 's/^Base: //p' "$1" | head -n1
}

# The layer of a Python path under a declared Python root or its tests; status 1, silent, elsewhere.
small_python_layer() {
    local path="$1" base="${1##*/}" kind root tests dirs dir inner
    while IFS=$'\t' read -r kind root tests dirs; do
        [[ "$kind" == python ]] || continue
        if [[ "$path" == "$tests"/* && "$base" == test_*.py ]]; then
            echo test
            return 0
        fi
        [[ "$path" == "$root"/* ]] || continue
        inner="${path#"$root"/}"
        if [[ "$base" != __init__.py ]]; then
            for dir in ${dirs//,/ }; do
                if [[ "$inner" == "$dir"/* || "$inner" == "$dir.py" ]]; then
                    echo backend-services
                    return 0
                fi
            done
            case "$inner" in
                schemas/*) echo backend-schemas; return 0 ;;
                api/*) echo backend-api; return 0 ;;
            esac
        fi
        echo backend
        return 0
    done <<<"$SMALL_ROOTS"
    return 1
}

# The write-chain layer of a path: test, types, schemas, errors, gateway, utils,
# mapper, repository, hooks, store, forms, components, backend-schemas, backend-services,
# backend-api, backend, or unmapped.
small_layer() {
    local path="$1" base="${1##*/}"
    if [[ "$base" == *.py ]]; then
        small_roots_load
        small_python_layer "$path" || echo unmapped
        return
    fi
    case "$base" in
        *.test.ts | *.test.tsx) echo test; return ;;
        types.ts | *.types.ts) echo types; return ;;
        schemas.ts | *.schema.ts | *.schemas.ts) echo schemas; return ;;
        *.errors.ts) echo errors; return ;;
        *.gateway.ts) echo gateway; return ;;
    esac
    small_tdd_load
    if [[ "$path" =~ $CWK_TDD_IMPL_RE ]]; then
        case "${BASH_REMATCH[2]}" in
            services | repository) echo repository ;;
            *) echo "${BASH_REMATCH[2]}" ;;
        esac
        return
    fi
    case "$base" in
        hooks.ts | use*.ts | use*.tsx) echo hooks ;;
        *.store.ts) echo store ;;
        *Form.tsx | *.form.tsx) echo forms ;;
        *.tsx) echo components ;;
        *) echo unmapped ;;
    esac
}

# The test files that cover module <path>, one per line: `<base>.test.ts` and `<base>.test.tsx`, or for a
# Python module its one mirror, `<tests root>/<same folders>/test_<name>.py`.
small_test_of() {
    local kind root tests inner folder
    if [[ "$1" == *.py ]]; then
        small_roots_load
        while IFS=$'\t' read -r kind root tests _; do
            [[ "$kind" == python && "$1" == "$root"/* ]] || continue
            inner="${1#"$root"/}"
            folder=""
            [[ "$inner" != */* ]] || folder="${inner%/*}/"
            printf '%s/%stest_%s\n' "$tests" "$folder" "${inner##*/}"
            return
        done <<<"$SMALL_ROOTS"
    fi
    printf '%s.test.ts\n%s.test.tsx\n' "${1%.*}" "${1%.*}"
}

# Whether a layer needs a test file: a test-first layer word of the hook lib, hooks, or backend-services.
small_needs_test() {
    local layer="$1" word
    small_tdd_load
    [[ "$layer" == hooks || "$layer" == backend-services ]] && return 0
    for word in ${CWK_TDD_LAYERS//|/ }; do
        [[ "$word" == "$layer" ]] && return 0
    done
    return 1
}

# Whether the current tree's project keeps its kit out of git: .claude/ ignored, no kit tracked. The
# same test as kit-track.py's `kit_local`.
small_kit_local() {
    git check-ignore -q .claude/hooks/probe 2>/dev/null \
        && [[ -z "$(git ls-tree -r --name-only HEAD -- .claude/hooks 2>/dev/null)" ]]
}

# The snapshot kit-track.py leaves in the worktrees it forks.
SMALL_SNAPSHOT=.claude/.kit-snapshot

# The sha256 of a file.
small_sha256() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | cut -d' ' -f1
    else
        shasum -a 256 "$1" | cut -d' ' -f1
    fi
}

# The sha256 the snapshot of <worktree> holds for the spec of ticket <name>, or nothing.
small_sealed() {
    [[ -f "$1/$SMALL_SNAPSHOT" ]] || return 0
    jq -r --arg f "$(small_spec_file "$2")" '.files[$f] // empty' "$1/$SMALL_SNAPSHOT" 2>/dev/null || true
}

# One string field of the snapshot of <worktree>: `base` or `base_sha`.
small_snapshot_field() {
    jq -r --arg k "$2" '.[$k] // empty' "$1/$SMALL_SNAPSHOT" 2>/dev/null || true
}

# The commit that added the spec of ticket <name> on its branch, or nothing.
small_spec_commit() {
    local ref="refs/heads/feat/small-$1"
    git show-ref --verify --quiet "$ref" || return 0
    git log --diff-filter=A --format=%H -n1 "$ref" -- "$(small_spec_file "$1")"
}

# Whether the branch's PR reads MERGED, with a remote: a squash or rebase leaves the branch no
# ancestor of its base, so ancestry alone never sees it.
small_merged_on_github() {
    local state
    git remote get-url origin >/dev/null 2>&1 || return 1
    state="$("$SMALL_LIB_DIR/loop-pr-state.sh" "$1" 2>/dev/null)" || return 1
    [[ "$state" == closable || "$state" == stacked:* ]]
}

# Whether work committed on the branch <ref> itself is still there, read from its reflog: a ticket just
# forked, or rebased before its first commit, is its base's ancestor too. A `commit` or `cherry-pick`
# entry proves it when no reset of the branch is newer, or when its commit is still in the branch.
# Without a reflog, nothing proves it.
small_has_work() {
    local log sha subject reset=0
    log="$(git reflog show --format='%H%x09%gs' "$1" 2>/dev/null)" || return 1
    while IFS=$'\t' read -r sha subject; do
        case "$subject" in
            reset:* | "branch: Reset"*) reset=1 ;;
            commit* | cherry-pick*)
                if [[ "$reset" -eq 0 ]] || git merge-base --is-ancestor "$sha" "$1" 2>/dev/null; then
                    return 0
                fi
                ;;
        esac
    done <<<"$log"
    return 1
}

# The state of ticket <name>, from the main tree: `in flight`, `ejected`, `failed dispatch` or
# `merged, to clean`, a tab, then the fact that decides it.
small_state() {
    local name="$1" branch="feat/small-$1" tree=".claude/worktrees/small-$1" ref="refs/heads/feat/small-$1"
    local spec marker="docs/work/small-$1/ejected" sealed commit="" base target
    spec="$(small_spec_file "$name")"
    sealed="$(small_sealed "$tree" "$name")"
    if [[ -n "$sealed" ]] && git show-ref --verify --quiet "$ref"; then
        base="$(small_snapshot_field "$tree" base)"
    else
        sealed=""
        commit="$(small_spec_commit "$name")"
        if [[ -z "$commit" ]]; then
            if [[ -f "$tree/$SMALL_SNAPSHOT" ]] && git check-ignore -q "$spec"; then
                printf 'failed dispatch\tno sealed spec\n'
            else
                printf 'failed dispatch\tno spec commit\n'
            fi
            return
        fi
        base="$(git show "$ref:$spec" 2>/dev/null | small_spec_base - | awk '{ print $1 }')" || base=""
    fi
    target="$base"
    git show-ref --verify --quiet "refs/heads/$target" || target="$(git branch --show-current)"
    if [[ -n "$base" && -n "$target" ]] && git merge-base --is-ancestor "$ref" "refs/heads/$target" 2>/dev/null \
        && { [[ -z "$sealed" ]] || small_has_work "$ref"; }; then
        printf 'merged, to clean\tancestor of %s\n' "$target"
    elif small_merged_on_github "$branch"; then
        printf 'merged, to clean\tPR MERGED\n'
    elif { [[ -f "$tree/$SMALL_SNAPSHOT" && -f "$tree/$marker" ]]; } || git cat-file -e "$ref:$marker" 2>/dev/null; then
        printf 'ejected\tmarker\n'
    else
        printf 'in flight\tnot merged into %s\n' "$target"
    fi
}

# Whether <name> is a valid ticket name: lowercase letters, digits and dashes, no leading dash.
small_valid_name() {
    [[ "$1" =~ ^[a-z0-9][a-z0-9-]*$ ]]
}

# The main tree: the first worktree git lists.
small_main_tree() {
    git worktree list --porcelain | sed -n '1s/^worktree //p'
}
