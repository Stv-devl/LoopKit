#!/usr/bin/env bash
# Mechanical eligibility of a small ticket's paths (docs/specs/small-lane.md, S2): under a source root
# of .claude/project.json (`src`, each `app_roots` entry's `src`, each Python server root and its tests),
# outside that root's foundations. Read-only. Prints `ok` and exits 0, or prints the first refusal and
# exits 1, the setting to fill on stderr. Exits 3 when the configuration cannot be read.
# Usage: small-paths.sh <repo-relative path>...

set -euo pipefail

# Project foundations refused on top of the built-in ones: bash globs, `*` spans `/`.
FOUNDATIONS=(
)

FRONT_FOUNDATIONS=("lib" "lib/*" "main.tsx" "routes" "routes/*" "providers" "providers/*")
PYTHON_FOUNDATIONS=("core" "core/*" "models" "models/*" "migrations" "migrations/*" "alembic" "alembic/*" "*/migrations" "*/migrations/*" "*/alembic" "*/alembic/*" "main.py" "__init__.py")
MAX_PATHS=6

if [[ $# -eq 0 ]]; then
    echo "usage: small-paths.sh <path>..." >&2
    exit 2
fi

SMALL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=small-lib.sh
source "$SMALL_DIR/small-lib.sh"
small_roots_load

accepted=()
server=()
foundations=("${FOUNDATIONS[@]}")
while IFS=$'\t' read -r kind root tests _; do
    case "$kind" in
        front)
            accepted+=("$root")
            foundations+=("${FRONT_FOUNDATIONS[@]/#/$root/}")
            ;;
        python)
            accepted+=("$root" "$tests")
            foundations+=("${PYTHON_FOUNDATIONS[@]/#/$root/}" "$tests/conftest.py" "$tests/*/conftest.py")
            ;;
        server) server+=("$root") ;;
    esac
done <<<"$SMALL_ROOTS"

if [[ $# -gt $MAX_PATHS ]]; then
    echo "more than $MAX_PATHS paths: $#"
    exit 1
fi

# Whether <path> matches a foundation glob, ignoring case.
is_foundation() {
    local glob found=1
    shopt -s nocasematch
    for glob in "${foundations[@]}"; do
        # shellcheck disable=SC2053
        if [[ "$1" == $glob ]]; then
            found=0
            break
        fi
    done
    shopt -u nocasematch
    return "$found"
}

# Whether <path> is under one of <root>...
is_under() {
    local path="$1" root
    shift
    for root in "$@"; do
        [[ "$path" == "$root"/* ]] && return 0
    done
    return 1
}

for path in "$@"; do
    if [[ "$path" == *//* || "$path" == */ || "/$path/" == */../* || "/$path/" == */./* ]] \
        || ! is_under "$path" "${accepted[@]}"; then
        echo "outside small allowlist: $path"
        if is_under "$path" "${server[@]}"; then
            echo "a server root without Python code (migrations, functions): small never takes it" >&2
        else
            echo "declare its folder in .claude/project.json: app_roots (front end) or server_roots (Python)" >&2
        fi
        exit 1
    fi
    if is_foundation "$path"; then
        echo "foundation: $path"
        exit 1
    fi
done

echo ok
