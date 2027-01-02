#!/usr/bin/env bash
# Usage: coverage-relay.sh   (no argument, run at the project root)
#
# Says whether the root `test:coverage` script only relays to a workspace package whose own script is a
# run-once coverage run (docs/specs/trial-false-signals.md, 3). /loop:ship runs it before its vitest block.
#   exit 0  `coverage relay: <folder> (<script>)`
#   exit 1  `no relay: …` (the root script runs coverage itself) or `no coverage: <reason>`
# A relay is exactly one of these, with nothing before or after:
#   pnpm --filter|-F <package name | ./folder> [run] <script>     (or --filter=<…>)
#   pnpm --dir|-C <folder> [run] <script>
# One hop only. Reads package.json files; runs and writes nothing.

set -u

no() {
    printf 'no coverage: %s\n' "$1"
    exit 1
}

# script_of <package.json> <name>: that script's text, empty when absent or unreadable.
script_of() { jq -r --arg n "$2" '.scripts[$n]? // "" | strings' "$1" 2>/dev/null; }

[[ $# -eq 0 ]] || { echo 'usage: coverage-relay.sh' >&2; exit 2; }
command -v jq >/dev/null 2>&1 || no 'jq is missing'
[[ -f package.json ]] || no 'no package.json here'
root_script="$(script_of package.json test:coverage)"
[[ -n "$root_script" ]] || no 'no root test:coverage script'
if [[ "$root_script" == *'vitest run'* && "$root_script" == *--coverage* ]]; then
    printf 'no relay: the root test:coverage runs coverage itself\n'
    exit 1
fi

name='[A-Za-z0-9@._/-]+'
relay="^pnpm (--filter[ =]|-F |--dir[ =]|-C )($name) (run )?([A-Za-z0-9:_.-]+)\$"
[[ "$root_script" =~ $relay ]] || no 'the root test:coverage is not run-once with coverage, nor a plain pnpm relay'
option="${BASH_REMATCH[1]}"
target="${BASH_REMATCH[2]}"
script="${BASH_REMATCH[4]}"
[[ "$target" != -* && "$target" != *...* && "$script" != -* ]] || no "the relay target $target is not one package"

if [[ "$option" == --dir* || "$option" == -C* || "$target" == ./* ]]; then
    folder="${target#./}"
    folder="${folder%/}"
    [[ -n "$folder" && "/$folder/" != *"/../"* && "/$folder/" != *"/./"* && "$folder" != /* ]] \
        || no "the relay folder $target leaves the project"
    [[ -f "$folder/package.json" ]] || no "no package.json in $folder"
else
    found=()
    while IFS= read -r -d '' file; do
        [[ "$(jq -r '.name? // "" | strings' "$file" 2>/dev/null)" != "$target" ]] || found+=("${file#./}")
    done < <(find . -name node_modules -prune -o -name .git -prune -o -name .claude -prune -o -name package.json ! -path ./package.json -type f -print0)
    [[ ${#found[@]} -eq 1 ]] || no "${#found[@]} packages are named $target"
    folder="${found[0]%/package.json}"
fi

text="$(script_of "$folder/package.json" "$script")"
[[ -n "$text" ]] || no "$folder has no $script script"
[[ "$text" == *'vitest run'* && "$text" == *--coverage* && "$text" != *--watch* ]] \
    || no "$folder $script is not a run-once coverage run: $text"
printf 'coverage relay: %s (%s)\n' "$folder" "$text"
