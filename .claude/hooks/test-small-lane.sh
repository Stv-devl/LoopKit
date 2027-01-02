#!/usr/bin/env bash
# Replay the small-lane script fixtures on throwaway git repos.

set -uo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPTS="$KIT/.claude/scripts"
SCRATCH="$(mktemp -d)"
trap 'rm -rf "$SCRATCH"' EXIT
FAILURES=0
CASES=0
RUN_OUT=""
RUN_RC=0

fail() {
    printf 'FAIL %s / %s: %s\n' "$1" "$2" "$3" >&2
    FAILURES=$((FAILURES + 1))
}

run() {
    RUN_OUT="$("$@" 2>/dev/null)"
    RUN_RC=$?
}

expect() {
    local group="$1" case_id="$2" want_out="$3" want_rc="$4"
    CASES=$((CASES + 1))
    if [[ "$RUN_OUT" != "$want_out" || "$RUN_RC" -ne "$want_rc" ]]; then
        fail "$group" "$case_id" "want [$want_out] rc $want_rc, got [$RUN_OUT] rc $RUN_RC"
    fi
}

check() {
    local group="$1" case_id="$2" why="$3"
    shift 3
    CASES=$((CASES + 1))
    if ! "$@"; then
        fail "$group" "$case_id" "$why"
    fi
}

git_q() {
    git -c user.name=fixture -c user.email=fixture@example.invalid -c commit.gpgsign=false "$@" >/dev/null 2>&1
}

make_fixture() {
    local dir
    dir="$(mktemp -d "$SCRATCH/repo.XXXXXX")"
    git_q -C "$dir" init -q -b main
    printf '.claude/worktrees/\n' >"$dir/.gitignore"
    printf '{ "name": "fixture" }\n' >"$dir/package.json"
    mkdir -p "$dir/src/features/a" "$dir/src/features/b" "$dir/src/lib"
    printf 'export const a = 1;\n' >"$dir/src/features/a/a.utils.ts"
    printf 'export const x = 1;\n' >"$dir/src/features/a/x.ts"
    printf 'export const b = 1;\n' >"$dir/src/features/b/b.utils.ts"
    printf 'export const lib = 1;\n' >"$dir/src/lib/x.ts"
    git_q -C "$dir" add -A
    git_q -C "$dir" commit -q -m base
    printf '%s' "$dir"
}

kit_variant() {
    local dir="$1" config_jq="${2:-.}" with_board="${3:-}" f
    mkdir -p "$dir/.claude/scripts" "$dir/.claude/hooks"
    cp "$SCRIPTS"/*.sh "$dir/.claude/scripts/"
    for f in hook-lib.sh hook-guarded.sh project_config.py project-defaults.records; do
        cp "$KIT/.claude/hooks/$f" "$dir/.claude/hooks/"
    done
    python3 -I -B "$KIT/.claude/hooks/project_config.py" defaults | jq "$config_jq" >"$dir/.claude/project.json"
    [[ -z "$with_board" ]] || cp "$KIT/.claude/hooks/next-feature-on-clear.py" "$dir/.claude/hooks/"
}

SELECTORS_SED='.tdd_layers += ["selectors"]'

group_paths() {
    local repo kit_copy path seven=() six=()
    repo="$(make_fixture)"
    cd "$repo" || return

    run "$SCRIPTS/small-paths.sh" src/features/a/a.utils.ts src/features/a/a.utils.test.ts
    expect small-paths P1 "ok" 0

    for path in package.json vite.config.ts .claude/hooks/x.sh docs/x.md CLAUDE.md pnpm-lock.yaml; do
        run "$SCRIPTS/small-paths.sh" "$path"
        expect small-paths "P2 $path" "outside small allowlist: $path" 1
    done

    kit_copy="$SCRATCH/kit-p3"
    mkdir -p "$kit_copy/.claude/scripts" "$kit_copy/.claude/hooks"
    sed 's|^FOUNDATIONS=(|FOUNDATIONS=( "src/features/core/*"|' "$SCRIPTS/small-paths.sh" >"$kit_copy/.claude/scripts/small-paths.sh"
    chmod +x "$kit_copy/.claude/scripts/small-paths.sh"
    [[ -f "$SCRIPTS/small-lib.sh" ]] && cp "$SCRIPTS/small-lib.sh" "$kit_copy/.claude/scripts/"
    cp "$KIT/.claude/hooks/hook-lib.sh" "$kit_copy/.claude/hooks/"
    for path in src/lib/x.ts src/routes/x.tsx src/main.tsx src/providers/x.tsx src/features/core/x.ts; do
        run "$kit_copy/.claude/scripts/small-paths.sh" "$path"
        expect small-paths "P3 $path" "foundation: $path" 1
    done

    for n in 1 2 3 4 5 6 7; do seven+=("src/features/a/f$n.ts"); done
    six=("${seven[@]:0:6}")
    run "$SCRIPTS/small-paths.sh" "${seven[@]}"
    expect small-paths "P4 seven" "more than 6 paths: 7" 1
    run "$SCRIPTS/small-paths.sh" "${six[@]}"
    expect small-paths "P4 six" "ok" 0

    repo="$(make_fixture)"
    cd "$repo" || return
    local before after replay_ok=1
    before="$(git status --porcelain --ignored; ls -a .claude 2>/dev/null)"
    run "$SCRIPTS/small-paths.sh" src/features/a/a.utils.ts
    [[ "$RUN_OUT" == "ok" ]] || replay_ok=0
    run "$SCRIPTS/small-paths.sh" package.json
    [[ "$RUN_OUT" == "outside small allowlist: package.json" ]] || replay_ok=0
    run "$kit_copy/.claude/scripts/small-paths.sh" src/lib/x.ts
    [[ "$RUN_OUT" == "foundation: src/lib/x.ts" ]] || replay_ok=0
    run "$SCRIPTS/small-paths.sh" "${seven[@]}"
    [[ "$RUN_OUT" == "more than 6 paths: 7" ]] || replay_ok=0
    after="$(git status --porcelain --ignored; ls -a .claude 2>/dev/null)"
    check small-paths P5 "a run changed the tree or did not answer" \
        test "$before" == "$after" -a "$replay_ok" -eq 1 -a ! -e .claude/.hook-timings.log -a ! -e "$kit_copy/.claude/.hook-timings.log"

    for path in src/../package.json /etc/passwd; do
        run "$SCRIPTS/small-paths.sh" "$path"
        expect small-paths "P6 $path" "outside small allowlist: $path" 1
    done

    for path in src/features//a.ts src/features/a/ src/features/a//; do
        run "$SCRIPTS/small-paths.sh" "$path"
        expect small-paths "P7 malformed $path" "outside small allowlist: $path" 1
    done
    for path in src/lib src/routes src/providers src/Lib/x.ts src/LIB/x.ts src/Main.tsx src/Routes/x.tsx src/Providers/x.tsx; do
        run "$SCRIPTS/small-paths.sh" "$path"
        expect small-paths "P7 foundation $path" "foundation: $path" 1
    done
    cd "$KIT" || return
}

ROOTS_JQ='.app_roots = ["frontend"] | .server_roots = ["backend/app", "backend/alembic"]'

# paths_err <kit> <path>...: the stderr of that kit's small-paths.sh.
paths_err() {
    local kit="$1"
    shift
    { "$kit/.claude/scripts/small-paths.sh" "$@" >/dev/null; } 2>&1
}

# P8-P17 (small-anywhere): every declared source root, its foundations, and nothing else.
group_roots() {
    local kit="$SCRATCH/kit-roots" bad="$SCRATCH/kit-roots-bad" none="$SCRATCH/kit-roots-none" chat=frontend/src/features/agent-chat path err
    kit_variant "$kit" "$ROOTS_JQ"

    run "$kit/.claude/scripts/small-paths.sh" "$chat/components/ChatPanel.tsx" "$chat/components/ChatPanel.test.tsx" \
        "$chat/utils.ts" "$chat/utils.test.ts"
    expect small-paths P8 "ok" 0

    for path in frontend/src/lib/x.ts frontend/src/main.tsx frontend/src/routes/x.tsx frontend/src/providers/x.tsx frontend/src/Lib/x.ts; do
        run "$kit/.claude/scripts/small-paths.sh" "$path"
        expect small-paths "P9 $path" "foundation: $path" 1
    done

    run "$kit/.claude/scripts/small-paths.sh" backend/app/services/x.py backend/tests/services/test_x.py
    expect small-paths P10 "ok" 0

    for path in backend/app/core/x.py backend/app/main.py backend/app/models/x.py backend/app/__init__.py \
        backend/app/migrations/x.py backend/app/alembic/x.py backend/tests/conftest.py backend/tests/services/conftest.py; do
        run "$kit/.claude/scripts/small-paths.sh" "$path"
        expect small-paths "P11 $path" "foundation: $path" 1
    done

    for path in backend/app/db/migrations/0001.py backend/app/db/alembic/versions/x.py; do
        run "$kit/.claude/scripts/small-paths.sh" "$path"
        expect small-paths "P11 $path" "foundation: $path" 1
    done
    run "$kit/.claude/scripts/small-paths.sh" backend/app/services/migrations_helper.py
    expect small-paths "P18 a file named like a migrations folder" "ok" 0

    path=backend/alembic/versions/x.py
    run "$kit/.claude/scripts/small-paths.sh" "$path"
    expect small-paths P12 "outside small allowlist: $path" 1
    err="$(paths_err "$kit" "$path")"
    check small-paths "P12 message" "got [$err]" grep -Fq 'small never takes it' <<<"$err"

    path=mobile/src/x.ts
    run "$kit/.claude/scripts/small-paths.sh" "$path"
    expect small-paths P13 "outside small allowlist: $path" 1
    err="$(paths_err "$kit" "$path")"
    check small-paths "P13 names app_roots" "got [$err]" grep -Fq 'app_roots' <<<"$err"
    check small-paths "P13 names server_roots" "got [$err]" grep -Fq 'server_roots' <<<"$err"

    run "$kit/.claude/scripts/small-paths.sh" src/features/a/x.ts
    expect small-paths P14 "ok" 0

    for path in frontend/package.json backend/pyproject.toml; do
        run "$kit/.claude/scripts/small-paths.sh" "$path"
        expect small-paths "P15 $path" "outside small allowlist: $path" 1
    done

    kit_variant "$bad" '.app_roots = "bad"'
    run "$bad/.claude/scripts/small-paths.sh" src/features/a/x.ts
    expect small-paths P16 "" 3
    err="$(paths_err "$bad" src/features/a/x.ts)"
    check small-paths "P16 reason" "got [$err]" grep -Fq 'project.json' <<<"$err"

    kit_variant "$none"
    run "$none/.claude/scripts/small-paths.sh" src/features/a/x.ts
    expect small-paths "P17 empty app_roots, src" "ok" 0
    run "$none/.claude/scripts/small-paths.sh" frontend/src/x.ts
    expect small-paths "P17 empty app_roots, frontend" "outside small allowlist: frontend/src/x.ts" 1
    rm "$none/.claude/project.json"
    run "$none/.claude/scripts/small-paths.sh" src/features/a/x.ts
    expect small-paths "P17 no project.json, src" "ok" 0
    run "$none/.claude/scripts/small-paths.sh" frontend/src/x.ts
    expect small-paths "P17 no project.json, frontend" "outside small allowlist: frontend/src/x.ts" 1
}

# lib_call <kit> <function> [<arg>...]: one function of that kit's small-lib.sh.
lib_call() {
    # shellcheck disable=SC2016  # expanded by the inner bash
    run bash -c 'source "$1/.claude/scripts/small-lib.sh"; shift; "$@"' _ "$@"
}

# L1-L5, Q20-Q22 (small-anywhere): the Python layers, their tests, and their place in the plan.
group_layers() {
    local kit="$SCRATCH/kit-layers" flat="$SCRATCH/kit-layers-flat" repo sha plan chain first after path want pair addon_lib
    kit_variant "$kit" "$ROOTS_JQ"
    kit_variant "$flat" '.server_roots = ["app"]'

    lib_call "$kit" small_layer backend/app/services/a/x.py
    expect layers "L1 layer" "backend-services" 0
    lib_call "$kit" small_test_of backend/app/services/a/x.py
    expect layers "L1 test" "backend/tests/services/a/test_x.py" 0
    lib_call "$kit" small_needs_test backend-services
    expect layers "L1 needs a test" "" 0
    lib_call "$kit" small_layer backend/tests/services/a/test_x.py
    expect layers "L1 the test's own layer" "test" 0

    for pair in backend/app/schemas/x.py=backend-schemas backend/app/api/x.py=backend-api backend/app/other.py=backend \
        backend/app/services.py=backend-services; do
        lib_call "$kit" small_layer "${pair%%=*}"
        expect layers "L2 ${pair%%=*}" "${pair#*=}" 0
    done
    for path in backend-schemas backend-api backend; do
        lib_call "$kit" small_needs_test "$path"
        expect layers "L2 $path needs no test" "" 1
    done

    lib_call "$kit" small_layer backend/app/services/__init__.py
    expect layers L3 "backend" 0

    lib_call "$flat" small_test_of app/services/x.py
    expect layers L4 "tests/services/test_x.py" 0

    addon_lib="$KIT/addons/fastapi/hooks"
    [[ -d "$addon_lib" ]] || addon_lib="$KIT/.claude/hooks"
    if [[ -f "$addon_lib/tdd_py_lib.py" ]]; then
        for pair in "$kit=backend/app/services/a/x.py" "$kit=backend/app/services.py" "$kit=backend/app/api/x.py" \
            "$flat=app/services/x.py" "$flat=app/services.py"; do
            path="${pair#*=}"
            want="$(CLAUDE_PROJECT_DIR="${pair%%=*}" python3 -I -B - "$addon_lib" "$path" <<'PY'
import sys

sys.path.insert(0, sys.argv[1])
import tdd_py_lib

tdd_py_lib.configure()
print(tdd_py_lib.test_for_impl(sys.argv[2]))
PY
)"
            check layers "L5 addon answer for $path" "the addon's rule gave nothing" test -n "$want"
            lib_call "${pair%%=*}" small_test_of "$path"
            expect layers "L5 $path" "$want" 0
        done
    fi

    repo="$(make_fixture)"; cd "$repo" || return
    sha="$(git rev-parse HEAD)"
    write_small_spec "$repo" py "main $sha" '- backend/app/services/x.py
- backend/tests/services/test_x.py
- backend/app/api/x.py
- backend/tests/api/test_x.py' '#### backend/tests/services/test_x.py
- [ ] S1 the service sums the amounts

#### backend/tests/api/test_x.py
- [ ] A1 the route returns the sum'
    run "$kit/.claude/scripts/small-plan.sh" small-py
    plan=docs/work/small-py/plan.md
    expect layers "Q20 exit" "plan: $plan" 0
    chain="$(sed -n '/^## Write chain/,/^## Parallel/p' "$plan" 2>/dev/null)"
    check layers "Q20 service leg" "chain: $chain" grep -Fxq -- '- backend-services: backend/app/services/x.py — RED→GREEN' <<<"$chain"
    check layers "Q20 api leg" "chain: $chain" grep -Fxq -- '- backend-api: backend/app/api/x.py' <<<"$chain"
    check layers "Q20 no unmapped, no empty backend line" "chain: $chain" \
        test -n "$chain" -a -z "$(grep -E '^- (unmapped|backend(-schemas)?):' <<<"$chain")"
    first="$(sed -n '/^### Test-first/,/^### Test-after/p' "$plan" 2>/dev/null)"
    after="$(sed -n '/^### Test-after/,/^## /p' "$plan" 2>/dev/null)"
    check layers "Q21 service cases test-first" "test-first: $first" grep -Fxq -- '- [ ] S1 the service sums the amounts' <<<"$first"
    check layers "Q21 api cases test-after" "test-after: $after" grep -Fxq -- '- [ ] A1 the route returns the sum' <<<"$after"

    write_small_spec "$repo" front "main $sha" '- src/features/a/a.utils.ts
- src/features/a/a.utils.test.ts
- src/features/a/Card.tsx' '#### src/features/a/a.utils.test.ts
- [ ] U1 total sums the item prices'
    run "$SCRIPTS/small-plan.sh" small-front
    expect layers "Q22 exit" "plan: docs/work/small-front/plan.md" 0
    RUN_OUT="$(cat docs/work/small-front/plan.md)"
    want='# Plan: Show the front card with its total. (entry: docs/specs/small/front.md · research: inline (dispatch) · design: n/a)
Pipeline: small
Token profile: economy

## Skips
- Interface : SKIP — small lane, no new screen.
- Plan-critic : SKIP — small lane, the committed spec is the validated contract.
- Research fan-out : SKIP — done inline at dispatch, its traps are the Vigilance.

## Write chain (sequential)
- DB: SKIP
- backend: SKIP
- types: SKIP
- schemas: SKIP
- errors: SKIP
- gateway: SKIP
- utils: src/features/a/a.utils.ts — RED→GREEN
- mapper: SKIP
- repository: SKIP
- hooks: SKIP
- store: SKIP
- components: src/features/a/Card.tsx
- forms: SKIP
- wiring: SKIP

## Parallel lots (inside this track, same tree)
none — fully sequential

## Track isolation
- Worktree: `.claude/worktrees/small-front` on `feat/small-front`
- Shared foundations touched: none

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `src/features/a/a.utils.ts` | Edit | small ticket |
| `src/features/a/a.utils.test.ts` | Create | small ticket |
| `src/features/a/Card.tsx` | Create | small ticket |

## Contracts
`total(items: Item[]): number`

## Test plan (gate — validated by the user before EXECUTE)

### Test-first

#### src/features/a/a.utils.test.ts
- [ ] U1 total sums the item prices

### Test-after

## Vigilance (carried from research)
- the total ignores negative items

## Acceptance criteria (carried from the entry artifact)
- [ ] the card shows the total

## Plan critic
Plan critic: skipped (small lane)
- surviving blockers: none

## Gate
- '"$(date +%F)"' go
- Contract: as written'
    expect layers Q22 "$want" 0
    cd "$KIT" || return
}

write_small_spec() {
    local repo="$1" name="$2" base="$3" files="$4" blocks="$5"
    mkdir -p "$repo/docs/specs/small"
    {
        printf '# Small: %s ticket\nPipeline: small\nToken profile: economy\nBase: %s\n\n' "$name" "$base"
        printf '## Objective\nShow the %s card with its total.\n\n' "$name"
        printf '## Files\n%s\n\n' "$files"
        printf '## Contracts\n`total(items: Item[]): number`\n\n'
        printf '## Vigilance\n- the total ignores negative items\n\n'
        printf '## Done when\n- [ ] the card shows the total\n\n'
        printf '## Test cases\n%s\n\n' "$blocks"
        printf '## Verify\npnpm test:run\n'
    } >"$repo/docs/specs/small/$name.md"
}

has_line() {
    grep -Fxq -- "$1" "$2"
}

group_plan() {
    local repo sha plan files blocks ok
    repo="$(make_fixture)"
    cd "$repo" || return
    printf 'export const toA = 1;\n' >src/features/a/a.mapper.ts
    git_q add -A
    git_q commit -q -m mapper
    sha="$(git rev-parse HEAD)"
    files='- src/features/a/utils.ts
- src/features/a/utils.test.ts
- src/features/a/a.mapper.ts
- src/features/a/a.mapper.test.ts
- src/features/a/useA.ts
- src/features/a/useA.test.ts
- src/features/a/Card.tsx
- src/features/a/Card.test.tsx'
    blocks='#### src/features/a/utils.test.ts
- [ ] U1 total sums the item prices
- [ ] U2 total skips an item with a negative price

#### src/features/a/a.mapper.test.ts
- [ ] M1 toA maps a raw row to an Item

#### src/features/a/useA.test.ts
- [ ] useA returns the items once loaded

#### src/features/a/Card.test.tsx
- [ ] the card renders the total'
    write_small_spec "$repo" a "main $sha" "$files" "$blocks"
    run "$SCRIPTS/small-plan.sh" small-a
    plan="docs/work/small-a/plan.md"
    expect small-plan "Q1 exit" "plan: $plan" 0

    ok=1
    [[ -f "$plan" ]] || ok=0
    if [[ "$ok" -eq 1 ]]; then
        [[ "$(head -n1 "$plan")" == "# Plan: Show the a card with its total. (entry: docs/specs/small/a.md · research: inline (dispatch) · design: n/a)" ]] || ok=0
        [[ "$(sed -n 2p "$plan")" == "Pipeline: small" ]] || ok=0
        [[ "$(sed -n 3p "$plan")" == "Token profile: economy" ]] || ok=0
    fi
    check small-plan "Q1 header" "header lines differ" test "$ok" -eq 1

    ok=1
    for heading in '## Skips' '## Write chain' '## Parallel lots' '## Track isolation' '## Files' '## Contracts' \
        '## Test plan' '### Test-first' '### Test-after' '## Vigilance' '## Acceptance criteria' '## Plan critic' '## Gate'; do
        grep -q "^$heading" "$plan" 2>/dev/null || ok=0
    done
    check small-plan "Q1 sections" "a template section is missing" test "$ok" -eq 1

    ok=1
    local skips
    skips="$(sed -n '/^## Skips/,/^## /p' "$plan" 2>/dev/null)" || ok=0
    grep -qi 'interface' <<<"$skips" || ok=0
    grep -qi 'plan-critic' <<<"$skips" || ok=0
    check small-plan "Q1 skips" "Skips does not name interface and plan-critic" test "$ok" -eq 1

    ok=1
    local chain
    chain="$(sed -n '/^## Write chain/,/^## Parallel/p' "$plan" 2>/dev/null)"
    for layer in utils mapper hooks components; do
        grep -Eq "^- ${layer}: src/" <<<"$chain" || ok=0
    done
    for layer in types schemas errors gateway repository store forms DB backend wiring; do
        grep -Eq "^- ${layer}: SKIP$" <<<"$chain" || ok=0
    done
    grep -q 'test\.ts' <<<"$chain" && ok=0
    check small-plan "Q1 write chain" "layers present/SKIP wrong, or a test file under a layer" test "$ok" -eq 1

    ok=1
    has_line '| `src/features/a/a.mapper.ts` | Edit | small ticket |' "$plan" 2>/dev/null || ok=0
    has_line '| `src/features/a/utils.ts` | Create | small ticket |' "$plan" 2>/dev/null || ok=0
    has_line '| `src/features/a/Card.test.tsx` | Create | small ticket |' "$plan" 2>/dev/null || ok=0
    check small-plan "Q1 files" "Create/Edit rows wrong" test "$ok" -eq 1

    ok=1
    local first after
    first="$(sed -n '/^### Test-first/,/^### Test-after/p' "$plan" 2>/dev/null)"
    after="$(sed -n '/^### Test-after/,/^## /p' "$plan" 2>/dev/null)"
    grep -Fxq -- '- [ ] U1 total sums the item prices' <<<"$first" || ok=0
    grep -Fxq -- '- [ ] U2 total skips an item with a negative price' <<<"$first" || ok=0
    grep -Fxq -- '- [ ] M1 toA maps a raw row to an Item' <<<"$first" || ok=0
    grep -Fxq -- '#### src/features/a/utils.test.ts' <<<"$first" || ok=0
    grep -Fxq -- '- [ ] useA returns the items once loaded' <<<"$after" || ok=0
    grep -Fxq -- '- [ ] the card renders the total' <<<"$after" || ok=0
    grep -Fxq -- '#### src/features/a/Card.test.tsx' <<<"$after" || ok=0
    grep -Fq 'useA returns' <<<"$first" && ok=0
    check small-plan "Q1 test plan" "blocks not verbatim under the right heading" test "$ok" -eq 1

    ok=1
    has_line 'Plan critic: skipped (small lane)' "$plan" 2>/dev/null || ok=0
    has_line '- surviving blockers: none' "$plan" 2>/dev/null || ok=0
    has_line '- Contract: as written' "$plan" 2>/dev/null || ok=0
    local criteria vigilance
    criteria="$(sed -n '/^## Acceptance criteria/,/^## /p' "$plan" 2>/dev/null)" || ok=0
    vigilance="$(sed -n '/^## Vigilance/,/^## /p' "$plan" 2>/dev/null)" || ok=0
    grep -Fxq -- '- [ ] the card shows the total' <<<"$criteria" || ok=0
    grep -Fxq -- '- the total ignores negative items' <<<"$vigilance" || ok=0
    check small-plan "Q1 tail" "critic, gate, criteria or vigilance lines wrong" test "$ok" -eq 1

    if [[ -f "$plan" ]]; then
        sed -i 's/^- \[ \] U1 total sums the item prices$/- [ ] U1 total adds the item prices/' "$plan"
    fi
    run "$SCRIPTS/small-plan.sh" --check small-a
    expect small-plan "Q2 reworded" "reworded: - [ ] U1 total sums the item prices" 1

    write_small_spec "$repo" b "main $sha" '- src/features/b/b.utils.ts
- src/features/b/b.utils.test.ts' '#### src/features/b/other.test.ts
- [ ] U1 something'
    run "$SCRIPTS/small-plan.sh" small-b
    expect small-plan "Q2 no block" "no block: src/features/b/b.utils.test.ts" 1

    write_small_spec "$repo" c "main $sha" '- src/features/a/data.json
- src/features/a/x.ts' ''
    run "$SCRIPTS/small-plan.sh" small-c
    check small-plan "Q3 unmapped" "unmapped path not listed" \
        grep -Fxq -- '- unmapped: src/features/a/data.json' docs/work/small-c/plan.md

    mkdir -p docs/work/other docs/specs
    printf 'keep\n' >docs/work/other/plan.md
    write_small_spec "$repo" other "main $sha" '- src/features/a/x.ts' ''
    cp docs/specs/small/other.md docs/specs/other.md
    run "$SCRIPTS/small-plan.sh" "small-/../other"
    check small-plan "Q4 invalid name" "an invalid name reached another plan: [$RUN_OUT] rc $RUN_RC" \
        test "$RUN_RC" -eq 2 -a -z "$RUN_OUT" -a "$(cat docs/work/other/plan.md)" == keep
    run "$SCRIPTS/small-plan.sh" --check "small-A_b"
    expect small-plan "Q4 invalid check" "" 2

    kit_variant "$SCRATCH/kit-q5" "$SELECTORS_SED"
    write_small_spec "$repo" d "main $sha" '- src/features/a/selectors.ts
- src/features/a/x.ts' ''
    run "$SCRATCH/kit-q5/.claude/scripts/small-plan.sh" small-d
    check small-plan "Q5 unknown layer kept" "a path of an unknown layer was dropped" \
        grep -Fxq -- '- selectors: src/features/a/selectors.ts — RED→GREEN' docs/work/small-d/plan.md

    # Q6 (ship audit C1): a planted root module is never imported by the script's Python.
    for q6_mod in re pathlib json; do
        printf 'open(%s, "w").close()\n' "'$SCRATCH/q6-$q6_mod-ran'" >"$repo/$q6_mod.py"
    done
    run "$SCRIPTS/small-plan.sh" small-a
    check small-plan "Q6 planted module" "a planted root re.py/pathlib.py/json.py ran" \
        test ! -e "$SCRATCH/q6-re-ran" -a ! -e "$SCRATCH/q6-pathlib-ran" -a ! -e "$SCRATCH/q6-json-ran"
    rm -f "$repo/re.py" "$repo/pathlib.py" "$repo/json.py"
    cd "$KIT" || return
}

fork_small() {
    local repo="$1" name="$2" wt files="" path
    shift 2
    wt="$repo/.claude/worktrees/small-$name"
    git_q -C "$repo" worktree add -q "$wt" -b "feat/small-$name"
    for path in "$@"; do files+="- $path"$'\n'; done
    write_small_spec "$wt" "$name" "$(git -C "$repo" branch --show-current) $(git -C "$repo" rev-parse HEAD)" "${files%$'\n'}" ''
    git_q -C "$wt" add "docs/specs/small/$name.md"
    git_q -C "$wt" commit -q -m "spec: small $name"
}

write_board() {
    local repo="$1" entry="$2" state="$3"
    mkdir -p "$repo/docs/product"
    printf '| Feature / story | Entry artifact | Pipeline | State | Shipped |\n| --- | --- | --- | --- | --- |\n| feature x | %s | light | %s | — |\n' \
        "$entry" "$state" >"$repo/docs/product/backlog.md"
}

dispatch() {
    run "$SCRIPTS/small-dispatch-check.sh" "$@"
}

group_dispatch() {
    local repo A=(src/features/a/a.utils.ts src/features/a/a.utils.test.ts) B=(src/features/b/b.utils.ts src/features/b/b.utils.test.ts)
    local C=(src/features/c/c.ts) D=(src/features/d/d.ts) clean

    repo="$(make_fixture)"; cd "$repo" || return
    dispatch a "${A[@]}"; expect dispatch "D1 a" "ok" 0
    fork_small "$repo" a "${A[@]}"
    clean="$(git status --porcelain)"
    check dispatch "D1 clean after a" "main tree dirty after fork: [$clean]" test -z "$clean"
    dispatch b "${B[@]}"; expect dispatch "D1 b" "ok" 0
    fork_small "$repo" b "${B[@]}"
    clean="$(git status --porcelain)"
    check dispatch "D1 clean after b" "main tree dirty after fork: [$clean]" test -z "$clean"

    repo="$(make_fixture)"; cd "$repo" || return
    fork_small "$repo" a "${A[@]}"
    dispatch b src/features/a/a.utils.ts src/features/a/a.utils.test.ts
    expect dispatch D2 "waits behind small-a: src/features/a/a.utils.ts" 1

    repo="$(make_fixture)"; cd "$repo" || return
    fork_small "$repo" a "${A[@]}"
    git_q merge -q --ff-only feat/small-a
    dispatch b "${A[@]}"; expect dispatch "D3 merged blocks nothing" "ok" 0
    fork_small "$repo" c "${C[@]}"
    fork_small "$repo" d "${D[@]}"
    dispatch b "${A[@]}"; expect dispatch "D3 merged off the ceiling" "ok" 0

    repo="$(make_fixture)"; cd "$repo" || return
    fork_small "$repo" a "${A[@]}"
    fork_small "$repo" c "${C[@]}"
    fork_small "$repo" d "${D[@]}"
    dispatch b "${B[@]}"; expect dispatch D4 "queued" 1

    repo="$(make_fixture)"; cd "$repo" || return
    git_q branch feat/small-a
    dispatch a "${A[@]}"; expect dispatch D5 "exists: propose a-2" 1

    repo="$(make_fixture)"; cd "$repo" || return
    printf 'export const x = 2;\n' >src/features/a/x.ts
    dispatch b "${B[@]}"; expect dispatch "D6 dirty src" "main tree dirty: src/features/a/x.ts" 1
    git_q checkout -- src/features/a/x.ts
    git_q checkout -q --detach
    dispatch b "${B[@]}"; expect dispatch "D6 detached" "main tree detached" 1
    git_q checkout -q main
    write_board "$repo" docs/specs/x.md "IN LOOP"
    dispatch b "${B[@]}"; expect dispatch "D6 main-tree loop" "waits behind main-tree loop x" 1
    write_board "$repo" docs/specs/x.md "READY"
    mkdir -p docs/specs; printf '# Spec: x\n' >docs/specs/x.md
    dispatch b "${B[@]}"; expect dispatch "D6 dirty board and spec pass" "ok" 0

    repo="$(make_fixture)"; cd "$repo" || return
    git_q worktree add -q .claude/worktrees/feat-x -b feat/feat-x
    dispatch b "${B[@]}"; expect dispatch "D7 no Files list" "waits behind feat-x: no Files list yet" 1
    fork_small "$repo" c "${C[@]}"
    fork_small "$repo" d "${D[@]}"
    dispatch b "${B[@]}"; expect dispatch "D7 counted" "queued" 1

    repo="$(make_fixture)"; cd "$repo" || return
    dispatch a src/features/a/a.utils.ts
    expect dispatch D8 "no test file: src/features/a/a.utils.ts" 1

    repo="$(make_fixture)"; cd "$repo" || return
    fork_small "$repo" a "${A[@]}"
    git_q -C .claude/worktrees/small-a checkout -q --detach
    dispatch b "${A[@]}"; expect dispatch D9 "waits behind small-a: src/features/a/a.utils.ts" 1

    repo="$(make_fixture)"; cd "$repo" || return
    write_board "$repo" docs/specs/feat-x.md "IN LOOP"
    git_q worktree add -q .claude/worktrees/feat-x -b feat/feat-x
    mkdir -p .claude/worktrees/feat-x/docs/work/feat-x
    printf '## Files\n| Path | Create/Edit | Role |\n| --- | --- | --- |\n| `src/features/b/b.utils.ts` | Edit | x |\n\n## Contracts\n' \
        >.claude/worktrees/feat-x/docs/work/feat-x/plan.md
    dispatch b "${B[@]}"; expect dispatch D10 "waits behind feat-x: src/features/b/b.utils.ts" 1

    repo="$(make_fixture)"; cd "$repo" || return
    git_q worktree add -q .claude/worktrees/small-a -b feat/small-a
    dispatch b "${B[@]}"; expect dispatch "D11 failed dispatch" "waits behind small-a: no spec commit (failed dispatch)" 1
    fork_small "$repo" c "${C[@]}"
    fork_small "$repo" d "${D[@]}"
    dispatch b "${B[@]}"; expect dispatch "D11 counted" "queued" 1

    repo="$(make_fixture)"; cd "$repo" || return
    fork_small "$repo" a "${A[@]}"
    git_q checkout -q -b other
    git_q branch -f main feat/small-a
    dispatch b "${A[@]}"; expect dispatch D12 "ok" 0

    repo="$(make_fixture)"; cd "$repo" || return
    dispatch "../x" "${A[@]}"; expect dispatch "D13 invalid name" "" 2
    dispatch "A_b" "${A[@]}"; expect dispatch "D13 invalid chars" "" 2

    repo="$(make_fixture)"; cd "$repo" || return
    git_q worktree add -q .claude/worktrees/feat-x -b feat/feat-x
    mkdir -p .claude/worktrees/feat-x/docs/work/feat-x
    printf '## Files\n| Path | Create/Edit | Role |\n| --- | --- | --- |\n| `src/features/b/b.utils.ts`, `src/features/b/b.utils.test.ts` | Edit | x |\n| `src/features/a/x.ts` (new) | Create | y |\n\n## Contracts\n' \
        >.claude/worktrees/feat-x/docs/work/feat-x/plan.md
    dispatch b src/features/b/b.utils.test.ts
    expect dispatch "D14 grouped cell" "waits behind feat-x: src/features/b/b.utils.test.ts" 1
    dispatch b src/features/a/x.ts
    expect dispatch "D14 new marker" "waits behind feat-x: src/features/a/x.ts" 1

    repo="$(make_fixture)"; cd "$repo" || return
    dispatch b src/features/b/hooks.ts src/features/b/hooks.test.tsx; expect dispatch "D15 tsx test" "ok" 0
    dispatch b src/features/b/hooks.ts; expect dispatch "D15 no test" "no test file: src/features/b/hooks.ts" 1

    cd "$KIT" || return
}

group_dispatch2() {
    local repo A=(src/features/a/a.utils.ts src/features/a/a.utils.test.ts) B=(src/features/b/b.utils.ts src/features/b/b.utils.test.ts)
    local C=(src/features/c/c.ts) D=(src/features/d/d.ts)

    repo="$(make_fixture)"; cd "$repo" || return
    kit_variant "$SCRATCH/kit-d16" "$SELECTORS_SED"
    run "$SCRATCH/kit-d16/.claude/scripts/small-dispatch-check.sh" b src/features/b/selectors.ts
    expect dispatch "D16 layer words from the hook lib" "no test file: src/features/b/selectors.ts" 1

    # SL1-SL3 (project-config step 2): the layer words come from the scripts' own kit
    # project.json, and an unreadable one refuses instead of skipping the test-first check.
    repo="$(make_fixture)"; cd "$repo" || return
    kit_variant "$SCRATCH/kit-sl1" '.tdd_layers += ["usecase"]'
    printf 'export const u = 1;\n' >src/features/b/b.usecase.ts
    git_q add -A; git_q commit -q -m usecase
    RUN_OUT="$(CLAUDE_PROJECT_DIR="$KIT" "$SCRATCH/kit-sl1/.claude/scripts/small-dispatch-check.sh" b src/features/b/b.usecase.ts 2>/dev/null)"
    RUN_RC=$?
    expect dispatch "SL1 layer words from the kit's own project.json" "no test file: src/features/b/b.usecase.ts" 1
    kit_variant "$SCRATCH/kit-sl2" '.tdd_layers = "bad"'
    write_small_spec "$repo" sl "main $(git rev-parse HEAD)" '- src/features/b/b.utils.ts' ''
    sl_err="$("$SCRATCH/kit-sl2/.claude/scripts/small-plan.sh" small-sl 2>&1 >/dev/null)"
    sl_rc=$?
    check small-plan "SL2 invalid project.json refuses" "rc $sl_rc, stderr [$sl_err]" \
        test "$sl_rc" -ne 0 -a -n "$(grep -F 'project.json' <<<"$sl_err")"
    run "$SCRATCH/kit-sl1/.claude/scripts/small-dispatch-check.sh" b src/features/b/b.utils.ts src/features/b/b.utils.test.ts
    expect dispatch "SL3 a valid config with its test file is ok" "ok" 0
    run "$SCRATCH/kit-sl2/.claude/scripts/small-dispatch-check.sh" b src/features/b/b.utils.ts src/features/b/b.utils.test.ts
    check dispatch "SL3 invalid project.json never ok" "got [$RUN_OUT] rc $RUN_RC" \
        test "$RUN_RC" -ne 0 -a "$RUN_OUT" != ok

    # SL4 (review 1; the SL1 plan line, on small-plan.sh): a custom tdd_layers word gets its
    # own RED→GREEN leg in the plan's write chain, never an unmapped line.
    write_small_spec "$repo" sl4 "main $(git rev-parse HEAD)" \
        $'- src/features/b/b.usecase.ts\n- src/features/b/b.usecase.test.ts' \
        $'#### src/features/b/b.usecase.test.ts\n- [ ] S1 the usecase returns the card'
    run "$SCRATCH/kit-sl1/.claude/scripts/small-plan.sh" small-sl4
    expect small-plan "SL4 plan for a custom layer" "plan: docs/work/small-sl4/plan.md" 0
    check small-plan "SL4 custom layer has a RED→GREEN leg" "write chain: $(sed -n '/^## Write chain/,/^## Parallel/p' docs/work/small-sl4/plan.md 2>/dev/null)" \
        grep -Fxq -- '- usecase: src/features/b/b.usecase.ts — RED→GREEN' docs/work/small-sl4/plan.md
    check small-plan "SL4 custom layer is not unmapped" "unmapped line present" \
        test -z "$(grep -F 'unmapped' docs/work/small-sl4/plan.md 2>/dev/null)"

    repo="$(make_fixture)"; cd "$repo" || return
    git_q mv src/features/a/x.ts src/features/a/y.ts
    dispatch b "${B[@]}"; expect dispatch "D17 rename shows the new path" "main tree dirty: src/features/a/y.ts" 1
    git_q reset -q --hard
    mkdir -p src/features/c
    printf 'x\n' >"src/features/c/with space.ts"
    dispatch b "${B[@]}"; expect dispatch "D17 untracked real path" "main tree dirty: src/features/c/with space.ts" 1

    repo="$(make_fixture)"; cd "$repo" || return
    kit_variant "$SCRATCH/kit-d18"
    write_board "$repo" docs/specs/x.md READY
    run "$SCRATCH/kit-d18/.claude/scripts/small-dispatch-check.sh" b "${B[@]}"
    expect dispatch "D18 board helper missing" "board unreadable" 1

    repo="$(make_fixture)"; cd "$repo" || return
    git_q checkout -q -b topic
    fork_small "$repo" a "${A[@]}"
    git_q checkout -q main
    git_q merge -q --ff-only feat/small-a
    git_q branch -d topic
    dispatch b "${A[@]}"; expect dispatch "D19 base gone, merged" "ok" 0

    repo="$(make_fixture)"; cd "$repo" || return
    git_q checkout -q -b topic
    fork_small "$repo" a "${A[@]}"
    git_q checkout -q main
    git_q branch -D topic
    dispatch b "${A[@]}"; expect dispatch "D19 base gone, in flight" "waits behind small-a: src/features/a/a.utils.ts" 1

    repo="$(make_fixture)"; cd "$repo" || return
    kit_variant "$SCRATCH/kit-d20" "" board
    write_board "$repo" docs/specs/x.md READY
    run "$SCRATCH/kit-d20/.claude/scripts/small-dispatch-check.sh" b "${B[@]}"
    check dispatch "D20 dispatch leaves no bytecode in the hooks folder" \
        "found: $(find "$SCRATCH/kit-d20/.claude/hooks" -name '*.pyc' | tr '\n' ' ')" \
        test -z "$(find "$SCRATCH/kit-d20/.claude/hooks" -name '*.pyc')"

    # D21 (loop-to-pr review 1): with a remote a small ticket merges on GitHub, a squash leaving its
    # branch no ancestor of the base. Its PR read MERGED frees its Files and its track; an open PR,
    # or no remote, keeps it in flight.
    gh_shim "$SCRATCH/gh-merged" MERGED
    gh_shim "$SCRATCH/gh-open" OPEN
    repo="$(make_fixture)"; cd "$repo" || return
    git_q remote add origin "$repo/.origin-unused"
    fork_small "$repo" a "${A[@]}"
    PATH="$SCRATCH/gh-merged:$PATH" run "$SCRIPTS/small-dispatch-check.sh" b "${A[@]}"
    expect dispatch "D21 squash-merged ticket not counted" "ok" 0
    PATH="$SCRATCH/gh-open:$PATH" run "$SCRIPTS/small-dispatch-check.sh" b "${A[@]}"
    expect dispatch "D21.2 open PR still in flight" "waits behind small-a: src/features/a/a.utils.ts" 1
    fork_small "$repo" c "${C[@]}"
    fork_small "$repo" d "${D[@]}"
    PATH="$SCRATCH/gh-merged:$PATH" run "$SCRIPTS/small-dispatch-check.sh" b "${B[@]}"
    expect dispatch "D21.3 merged ticket off the ceiling" "ok" 0
    repo="$(make_fixture)"; cd "$repo" || return
    fork_small "$repo" a "${A[@]}"
    PATH="$SCRATCH/gh-merged:$PATH" run "$SCRIPTS/small-dispatch-check.sh" b "${A[@]}"
    expect dispatch "D21.4 no remote, local ancestry only" "waits behind small-a: src/features/a/a.utils.ts" 1

    # D22: an IN LOOP row whose handoff awaits its PR's merge no longer holds the main tree,
    # unless HEAD is that pass's own branch.
    repo="$(make_fixture)"; cd "$repo" || return
    write_board "$repo" docs/specs/x.md "IN LOOP"
    mkdir -p docs/work/x
    printf -- '---\nphase: awaiting-merge\n---\n' >docs/work/x/handoff.md
    dispatch b "${B[@]}"; expect dispatch "D22 awaiting merge, HEAD elsewhere" "ok" 0
    git_q checkout -q -b feat/x
    dispatch b "${B[@]}"; expect dispatch "D22.2 awaiting merge, HEAD on its branch" "waits behind main-tree loop x" 1
    git_q checkout -q main
    printf -- '---\nphase: execute\n---\n' >docs/work/x/handoff.md
    dispatch b "${B[@]}"; expect dispatch "D22.3 handoff still executing" "waits behind main-tree loop x" 1
    cd "$KIT" || return
}

gh_shim() {
    mkdir -p "$1"
    printf '#!/usr/bin/env bash\nif [[ "${1:-}" == repo ]]; then echo "{\\"defaultBranchRef\\":{\\"name\\":\\"main\\"}}"; exit 0; fi\nif [[ "${1:-}" == pr && "${2:-}" == view ]]; then echo "{\\"state\\":\\"%s\\",\\"baseRefName\\":\\"main\\",\\"mergedAt\\":\\"2026-11-19T10:00:00Z\\",\\"number\\":7}"; exit 0; fi\nexit 1\n' "$2" >"$1/gh"
    chmod +x "$1/gh"
}

scope() {
    run "$SCRIPTS/small-scope.sh" "$@"
}

group_scope() {
    local repo wt A=(src/features/a/a.utils.ts src/features/a/a.utils.test.ts)

    repo="$(make_fixture)"
    fork_small "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    printf 'export const a = 2;\n' >src/features/a/a.utils.ts
    printf 'test("a", () => {});\n' >src/features/a/a.utils.test.ts
    scope a; expect scope C1 "ok" 0

    printf 'export const b = 2;\n' >src/features/b/b.utils.ts
    scope a; expect scope "C2 edit outside" "scope drift: src/features/b/b.utils.ts" 1
    git_q checkout -- src/features/b/b.utils.ts
    printf 'export const n = 1;\n' >src/features/b/new.ts
    scope a; expect scope "C2 untracked outside" "scope drift: src/features/b/new.ts" 1
    rm src/features/b/new.ts
    printf '{ "name": "fixture", "private": true }\n' >package.json
    scope a
    check scope "C2 package.json" "no refusal line names package.json: [$RUN_OUT] rc $RUN_RC" \
        test "$RUN_RC" -eq 1 -a "$(grep -c 'package.json' <<<"$RUN_OUT")" -ge 1
    git_q checkout -- package.json

    repo="$(make_fixture)"
    fork_small "$repo" m src/features/a/moved.ts
    wt="$repo/.claude/worktrees/small-m"; cd "$wt" || return
    git_q mv src/lib/x.ts src/features/a/moved.ts
    scope m
    check scope C3 "the move source is not named: [$RUN_OUT] rc $RUN_RC" \
        test "$RUN_RC" -eq 1 -a "$(grep -c 'src/lib/x.ts' <<<"$RUN_OUT")" -ge 1

    repo="$(make_fixture)"
    fork_small "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    printf -- '- src/features/b/b.utils.ts\n' >>docs/specs/small/a.md
    scope a; expect scope C4 "spec edited" 1

    repo="$(make_fixture)"
    fork_small "$repo" a "${A[@]}"
    fork_small "$repo" b src/features/b/b.utils.ts src/features/b/b.utils.test.ts
    printf 'export const b = 3;\n' >"$repo/.claude/worktrees/small-b/src/features/b/b.utils.ts"
    git_q -C "$repo/.claude/worktrees/small-b" commit -q -am "b: change"
    git_q -C "$repo" merge -q --ff-only feat/small-b
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    git_q rebase -q main
    printf 'export const a = 3;\n' >src/features/a/a.utils.ts
    scope a; expect scope C5 "ok" 0

    repo="$(make_fixture)"
    fork_small "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    printf 'export const lib = 2;\n' >src/lib/x.ts
    git_q commit -q -am "out of scope"
    git_q rm -q docs/specs/small/a.md
    git_q commit -q -m "drop spec"
    git_q checkout -q HEAD~2 -- docs/specs/small/a.md
    git_q add docs/specs/small/a.md
    git_q commit -q -m "spec again"
    scope a
    check scope "C6 spec re-added" "a deleted-then-re-added spec was accepted: [$RUN_OUT] rc $RUN_RC" \
        test "$RUN_RC" -eq 1 -a "$(grep -c 'spec edited' <<<"$RUN_OUT")" -ge 1 -a "$(grep -c 'src/lib/x.ts' <<<"$RUN_OUT")" -ge 1

    repo="$(make_fixture)"
    fork_small "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    printf 'export const y = 1;\n' >src/lib/y.ts
    git_q add src/lib/y.ts
    rm src/lib/y.ts
    scope a
    check scope "C7 staged then deleted" "a staged-then-deleted foundation file was missed: [$RUN_OUT] rc $RUN_RC" \
        test "$RUN_RC" -eq 1 -a "$(grep -c 'src/lib/y.ts' <<<"$RUN_OUT")" -ge 1

    repo="$(make_fixture)"
    printf '.claude/worktrees/\n.claude/.kit-health.jsonl\n' >"$repo/.gitignore"
    git_q -C "$repo" commit -q -am "ignore health log"
    fork_small "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    mkdir -p .claude
    printf '{}\n' >.claude/.kit-health.jsonl
    scope a; expect scope "C8 ignored health log" "ok" 0

    repo="$(make_fixture)"
    fork_small "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    scope "a/../b"; expect scope "C9 invalid name" "" 2
    cd "$KIT" || return
}

# C10-C15 (small-anywhere): the scope of a ticket whose spec git ignores.
group_sealed() {
    local repo wt A=(src/features/a/a.utils.ts src/features/a/a.utils.test.ts) SCOPE=.claude/scripts/small-scope.sh
    repo="$(make_local_fixture)"
    fork_sealed "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    run "$SCOPE" a
    expect sealed "C15 copied kit and docs" "ok" 0
    printf 'export const a = 2;\n' >src/features/a/a.utils.ts
    printf 'test("a", () => {});\n' >src/features/a/a.utils.test.ts
    run "$SCOPE" a
    expect sealed C10 "ok" 0
    git_q add -A
    git_q commit -q -m work
    run "$SCOPE" a
    expect sealed "C10 committed" "ok" 0

    printf 'export const b = 2;\n' >src/features/b/b.utils.ts
    run "$SCOPE" a
    expect sealed C11 "scope drift: src/features/b/b.utils.ts" 1
    git_q checkout -- src/features/b/b.utils.ts

    printf 'export const b = 3;\n' >"$repo/src/features/b/b.utils.ts"
    git_q -C "$repo" commit -q -am 'the base moves'
    git_q rebase -q main
    run "$SCOPE" a
    expect sealed C14 "ok" 0
    git_q -C "$repo" checkout -q -b elsewhere
    git_q -C "$repo" branch -D main
    printf 'export const a = 4;\n' >src/features/a/a.utils.ts
    run "$SCOPE" a
    check sealed "C14 base branch gone" "its own files were reported, or nothing ran: [$RUN_OUT] rc $RUN_RC" \
        test "$RUN_RC" -eq 1 -a "$RUN_OUT" == "scope drift: src/features/b/b.utils.ts"

    repo="$(make_local_fixture)"
    fork_sealed "$repo" a "${A[@]}"
    wt="$repo/.claude/worktrees/small-a"; cd "$wt" || return
    printf -- '- src/features/b/b.utils.ts\n' >>docs/specs/small/a.md
    run "$SCOPE" a
    expect sealed C12 "spec edited" 1
    rm docs/specs/small/a.md
    run "$SCOPE" a
    expect sealed C13 "spec edited" 1
    cd "$KIT" || return
}

group_clear() {
    local hook="$KIT/.claude/hooks/next-feature-on-clear.py" small other slug
    small="$SCRATCH/clear/.claude/worktrees/small-a"
    other="$SCRATCH/clear-other"
    write_board "$small" docs/specs/x.md READY
    write_board "$other" docs/specs/x.md READY
    RUN_OUT="$(printf '{"source":"clear"}' | CLAUDE_PROJECT_DIR="$small" python3 "$hook" 2>/dev/null)"
    RUN_RC=$?
    expect clear "N1 small worktree silent" "" 0
    RUN_OUT="$(printf '{"source":"clear"}' | CLAUDE_PROJECT_DIR="$other" python3 "$hook" 2>/dev/null)"
    check clear "N1 other root names the feature" "got [$RUN_OUT]" grep -Fq 'Next feature (topmost READY): feature x' <<<"$RUN_OUT"

    for slug in "docs/specs/small/a.md=small-a" "docs/specs/x.md=x" "docs/stories/inbox/1.2.md=inbox-1.2" \
        "docs/work/login-loop/debug.md=login-loop" "docs/work/login-loop/plan.md=login-loop"; do
        RUN_OUT="$(python3 -I - "$hook" "${slug%%=*}" <<'PY' 2>/dev/null
import importlib.util
import sys

spec = importlib.util.spec_from_file_location("next_feature_on_clear", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
print(module.loop_slug(sys.argv[2]))
PY
)"
        RUN_RC=$?
        expect clear "N2 ${slug%%=*}" "${slug#*=}" 0
    done

    local track="$SCRATCH/clear-track/.claude/worktrees/inbox-1.3"
    write_board "$track" docs/specs/x.md READY
    mkdir -p "$track/.claude"
    printf '{}\n' >"$track/.claude/.kit-snapshot"
    RUN_OUT="$(printf '{"source":"clear"}' | CLAUDE_PROJECT_DIR="$track" python3 "$hook" 2>/dev/null)"
    RUN_RC=$?
    expect clear "N3 kit-local track worktree silent" "" 0

    local nosnap="$SCRATCH/clear-track-nosnap/.claude/worktrees/inbox-1.3"
    write_board "$nosnap" docs/specs/x.md READY
    RUN_OUT="$(printf '{"source":"clear"}' | CLAUDE_PROJECT_DIR="$nosnap" python3 "$hook" 2>/dev/null)"
    check clear "N3b worktree without .kit-snapshot names the feature" "got [$RUN_OUT]" \
        grep -Fq 'Next feature (topmost READY): feature x' <<<"$RUN_OUT"
}

# make_local_fixture [<config jq>]: a project that ignores its kit and its docs, the kit installed in it.
make_local_fixture() {
    local dir
    dir="$(make_fixture)"
    printf '.claude/\ndocs/\n' >"$dir/.gitignore"
    git_q -C "$dir" commit -q -am 'ignore the kit and the docs'
    kit_variant "$dir" "${1:-.}" board
    cp "$SCRIPTS/kit-track.py" "$dir/.claude/scripts/"
    printf '%s' "$dir"
}

# fork_sealed <repo> <name> <path>...: a ticket forked by that repo's own kit-track.py, its spec outside git,
# with the test cases of $BLOCKS.
BLOCKS=""
fork_sealed() {
    local repo="$1" name="$2" files="" path draft
    shift 2
    for path in "$@"; do files+="- $path"$'\n'; done
    draft="$(mktemp -d "$SCRATCH/draft.XXXXXX")"
    write_small_spec "$draft" "$name" "$(git -C "$repo" branch --show-current) $(git -C "$repo" rev-parse HEAD)" "${files%$'\n'}" "$BLOCKS"
    RUN_OUT="$(cd "$repo" && python3 .claude/scripts/kit-track.py fork "small-$name" --spec "$draft/docs/specs/small/$name.md" 2>&1)"
    RUN_RC=$?
}

# D23 (small-anywhere): a project that ignores .claude/ and docs/ dispatches a small ticket, as does a
# tracked kit under the same ignore line.
group_kitlocal() {
    local repo B=(src/features/b/b.utils.ts src/features/b/b.utils.test.ts)
    repo="$(make_local_fixture)"; cd "$repo" || return
    run .claude/scripts/small-dispatch-check.sh b "${B[@]}"
    expect kitlocal D23 "ok" 0

    # Q23: the plan is generated inside the forked worktree, by its own copy of the kit.
    local wt="$repo/.claude/worktrees/small-a"
    BLOCKS=$'#### src/features/b/b.utils.test.ts\n- [ ] U1 b is one'
    fork_sealed "$repo" a "${B[@]}"
    BLOCKS=""
    check kitlocal "Q23 fork" "no worktree: $RUN_OUT" test -d "$wt"
    if [[ -d "$wt" ]]; then
        cd "$wt" || return
        run .claude/scripts/small-plan.sh small-a
        expect kitlocal "Q23 plan" "plan: docs/work/small-a/plan.md" 0
        check kitlocal "Q23 files" "the plan does not list the spec's Files" \
            test "$(grep -c '^| `src/features/b/b.utils' docs/work/small-a/plan.md)" -eq 2
        check kitlocal "Q23 clean" "status: $(git status --porcelain)" test -z "$(git status --porcelain)"
    fi

    repo="$(make_fixture)"; cd "$repo" || return
    mkdir -p .claude/hooks
    printf 'x\n' >.claude/hooks/x
    git_q add -f .claude/hooks/x
    printf '.claude/\n' >.gitignore
    git_q commit -q -am 'tracked kit'
    dispatch b "${B[@]}"
    expect kitlocal D23.2 "ok" 0
}

# ticket_commit <worktree> <path>: one commit on that path, and the ticket's work folder.
ticket_commit() {
    local wt="$1" path="$2" slug="${1##*/}"
    mkdir -p "$wt/$(dirname "$path")" "$wt/docs/work/$slug"
    printf 'export const changed = "%s";\n' "$slug" >"$wt/$path"
    git_q -C "$wt" add -- "$path"
    git_q -C "$wt" commit -q -m "$slug"
    printf 'plan of %s\n' "$slug" >"$wt/docs/work/$slug/plan.md"
}

LOCAL_DISPATCH=.claude/scripts/small-dispatch-check.sh

# tree_listing <dir>...: every file with its size, git's own folder left out.
tree_listing() {
    find "$@" -path '*/.git' -prune -o -type f -printf '%p %s\n' | sort
}

# D24-D29, D34-D36 (small-anywhere): the dispatch in both layouts.
group_anywhere() {
    local repo kit="$SCRATCH/kit-any" bad="$SCRATCH/kit-any-bad" path before after
    local A=(src/features/a/a.utils.ts src/features/a/a.utils.test.ts) B=(src/features/b/b.utils.ts src/features/b/b.utils.test.ts)
    kit_variant "$kit" "$ROOTS_JQ" board

    repo="$(make_fixture)"; cd "$repo" || return
    run "$kit/$LOCAL_DISPATCH" b backend/app/services/x.py
    expect anywhere "D24 no test" "no test file: backend/app/services/x.py" 1
    run "$kit/$LOCAL_DISPATCH" b backend/app/services/x.py backend/tests/services/test_x.py
    expect anywhere "D24 with its test" "ok" 0

    for path in frontend/src/x.ts backend/app/x.py backend/tests/x.py backend/alembic/x.py; do
        mkdir -p "$(dirname "$path")"
        printf 'x\n' >"$path"
        run "$kit/$LOCAL_DISPATCH" b "${B[@]}"
        expect anywhere "D27 $path" "main tree dirty: $path" 1
        rm "$path"
    done

    repo="$(make_local_fixture)"; cd "$repo" || return
    fork_sealed "$repo" a "${A[@]}"
    run "$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere "D25 other files" "ok" 0
    run "$LOCAL_DISPATCH" b "${A[@]}"
    expect anywhere "D25 D26 same file, just forked" "waits behind small-a: src/features/a/a.utils.ts" 1
    printf '{ "name": "moved" }\n' >package.json
    git_q commit -q -am 'the base moves'
    git_q -C .claude/worktrees/small-a rebase -q main
    run "$LOCAL_DISPATCH" b "${A[@]}"
    expect anywhere "D26 rebased before its first commit" "waits behind small-a: src/features/a/a.utils.ts" 1
    rm .claude/worktrees/small-a/docs/specs/small/a.md
    run "$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere "D25 sealed spec gone" "waits behind small-a: its spec is missing" 1

    repo="$(make_local_fixture)"; cd "$repo" || return
    fork_sealed "$repo" a "${A[@]}"
    printf 'export const a = 9;\n' >src/features/a/a.utils.ts
    git_q commit -q -am 'the base moves on the ticket file'
    git_q -C .claude/worktrees/small-a rebase -q main
    run "$LOCAL_DISPATCH" b "${A[@]}"
    expect anywhere "D39 rebased on a base that touched its file" "waits behind small-a: src/features/a/a.utils.ts" 1
    run "$LOCAL_DISPATCH" --status
    expect anywhere "D39 status of that ticket" $'small-a\tin flight\tnot merged into main' 0

    local undone merged wt=.claude/worktrees/small-a
    merged=$'small-a\tmerged, to clean\tancestor of main\tpython3 .claude/scripts/kit-track.py close small-a\tgit branch -d feat/small-a'

    for undone in "D41 --soft HEAD~1" "D42 --hard main"; do
        repo="$(make_local_fixture)"; cd "$repo" || return
        fork_sealed "$repo" a "${A[@]}"
        ticket_commit "$repo/$wt" src/features/a/a.utils.ts
        # shellcheck disable=SC2086  # the two words of the reset
        git_q -C "$wt" reset ${undone#* }
        run "$LOCAL_DISPATCH" --status
        expect anywhere "${undone%% *} commit reset away, status" $'small-a\tin flight\tnot merged into main' 0
        run "$LOCAL_DISPATCH" b "${A[@]}"
        expect anywhere "${undone%% *} commit reset away, same file" "waits behind small-a: src/features/a/a.utils.ts" 1
    done

    repo="$(make_local_fixture)"; cd "$repo" || return
    fork_sealed "$repo" a "${A[@]}"
    ticket_commit "$repo/$wt" src/features/a/a.utils.ts
    ticket_commit "$repo/$wt" src/features/a/a.utils.test.ts
    git_q -C "$wt" reset --hard HEAD~1
    git_q merge -q --ff-only feat/small-a
    run "$LOCAL_DISPATCH" --status
    expect anywhere "D43 second commit reset away, first one merged" "$merged" 0

    repo="$(make_local_fixture)"; cd "$repo" || return
    fork_sealed "$repo" a "${A[@]}"
    ticket_commit "$repo/$wt" src/features/a/a.utils.ts
    printf '{ "name": "moved" }\n' >package.json
    git_q commit -q -am 'the base moves'
    git_q -C "$wt" rebase -q main
    git_q merge -q --ff-only feat/small-a
    run "$LOCAL_DISPATCH" --status
    expect anywhere "D44 rebased after its commit, then merged" "$merged" 0

    repo="$(make_local_fixture)"; cd "$repo" || return
    printf 'x\n' >README.md
    run "$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere "D28 any other file" "main tree dirty: README.md" 1
    rm README.md
    mkdir -p docs/specs/small
    printf 'Base: main\n' >docs/specs/small/b.md
    run "$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere D29 "exists: propose b-2" 1

    repo="$(make_local_fixture)"; cd "$repo" || return
    printf '.claude/\n' >.gitignore
    write_board "$repo" docs/specs/x.md READY
    git_q add .gitignore docs
    git_q commit -q -m 'docs versioned'
    write_board "$repo" docs/specs/y.md READY
    run "$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere "D28 the board" "ok" 0
    rm docs/product/backlog.md
    run "$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere "D28 a deleted board" "main tree dirty: docs/product/backlog.md" 1

    repo="$(make_fixture)"; cd "$repo" || return
    printf '.claude/worktrees/\ndocs/\n' >.gitignore
    git_q commit -q -am 'ignore the docs'
    dispatch b "${B[@]}"
    expect anywhere D34 "docs/ is ignored but the kit is versioned: small has nowhere to keep the ticket's spec; go through /loop:spec" 1

    kit_variant "$bad" '.server_roots = "bad"' board
    run "$bad/$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere D35 "" 3

    repo="$(make_local_fixture)"; cd "$repo" || return
    fork_sealed "$repo" a "${A[@]}"
    before="$(tree_listing "$repo")"
    run "$LOCAL_DISPATCH" b "${B[@]}"
    expect anywhere "D36 dispatch" "ok" 0
    run "$LOCAL_DISPATCH" --status
    after="$(tree_listing "$repo")"
    check anywhere "D36 untouched" "$(diff <(echo "$before") <(echo "$after"))" test "$before" == "$after"
    check anywhere "D36 no bytecode" "a __pycache__ appeared" test -z "$(find "$repo" -name __pycache__)"
    cd "$KIT" || return
}

# closing_commands <worktree name>: the commands --status offers for it, one per line, from $RUN_OUT.
closing_commands() {
    awk -F '\t' -v n="$1" '$1 == n { for (i = 4; i <= NF; i++) print $i }' <<<"$RUN_OUT"
}

# D30-D33, D37, D38 (small-anywhere): the four states, and the command each one offers.
group_status() {
    local repo wt name status cmd failed t=$'\t'
    repo="$(make_local_fixture)"; cd "$repo" || return
    run "$LOCAL_DISPATCH" --status
    expect status D38 "" 0

    for name in a b c d; do fork_sealed "$repo" "$name" "src/features/$name/x.ts"; done
    for name in a b d; do ticket_commit "$repo/.claude/worktrees/small-$name" "src/features/$name/x.ts"; done
    printf 'review FAIL\n' >.claude/worktrees/small-b/docs/work/small-b/ejected
    wt="$repo/.claude/worktrees/small-c"
    jq 'del(.files["docs/specs/small/c.md"])' "$wt/.claude/.kit-snapshot" >"$SCRATCH/snap-c" && cp "$SCRATCH/snap-c" "$wt/.claude/.kit-snapshot"
    rm "$wt/docs/specs/small/c.md"
    mkdir -p "$wt/docs/work/small-c"
    printf 'plan of small-c\n' >"$wt/docs/work/small-c/plan.md"
    git_q merge -q --ff-only feat/small-d
    run "$LOCAL_DISPATCH" --status
    expect status D30 "small-a${t}in flight${t}not merged into main
small-b${t}ejected${t}marker${t}python3 .claude/scripts/kit-track.py close small-b --ejected
small-c${t}failed dispatch${t}no sealed spec${t}python3 .claude/scripts/kit-track.py close small-c${t}git branch -d feat/small-c
small-d${t}merged, to clean${t}ancestor of main${t}python3 .claude/scripts/kit-track.py close small-d${t}git branch -d feat/small-d" 0

    status="$RUN_OUT"
    for name in b c d; do
        RUN_OUT="$status"
        failed=""
        while IFS= read -r cmd; do
            [[ -n "$cmd" ]] && { bash -c "$cmd" >/dev/null 2>&1 || failed+="[$cmd] "; }
        done < <(closing_commands "small-$name")
        check status "D32 small-$name commands" "failed: $failed" test -z "$failed"
        check status "D32 small-$name removed" "the worktree is still there" test ! -e ".claude/worktrees/small-$name"
        check status "D32 small-$name documents" "its work folder did not come back" \
            test "$(cat "docs/work/small-$name/plan.md" 2>/dev/null)" == "plan of small-$name"
    done

    repo="$(make_fixture)"; cd "$repo" || return
    for name in a b d; do
        fork_small "$repo" "$name" "src/features/$name/x.ts"
        ticket_commit "$repo/.claude/worktrees/small-$name" "src/features/$name/x.ts"
    done
    printf 'review FAIL\n' >.claude/worktrees/small-b/docs/work/small-b/ejected
    git_q -C .claude/worktrees/small-b add docs/work/small-b/ejected
    git_q -C .claude/worktrees/small-b commit -q -m ejected
    git_q worktree add -q .claude/worktrees/small-c -b feat/small-c
    git_q merge -q --ff-only feat/small-d
    run "$SCRIPTS/small-dispatch-check.sh" --status
    expect status D31 "small-a${t}in flight${t}not merged into main
small-b${t}ejected${t}marker${t}git worktree remove .claude/worktrees/small-b
small-c${t}failed dispatch${t}no spec commit${t}git worktree remove .claude/worktrees/small-c${t}git branch -d feat/small-c
small-d${t}merged, to clean${t}ancestor of main${t}git worktree remove .claude/worktrees/small-d${t}git branch -d feat/small-d" 0

    gh_shim "$SCRATCH/gh-status" MERGED
    repo="$(make_local_fixture)"; cd "$repo" || return
    git_q remote add origin "$repo/.origin-unused"
    fork_sealed "$repo" a src/features/a/x.ts
    ticket_commit "$repo/.claude/worktrees/small-a" src/features/a/x.ts
    PATH="$SCRATCH/gh-status:$PATH" run "$LOCAL_DISPATCH" --status
    expect status D33 "small-a${t}merged, to clean${t}PR MERGED${t}python3 .claude/scripts/kit-track.py close small-a --merged${t}git branch -d feat/small-a" 0

    repo="$(make_local_fixture)"; cd "$repo" || return
    fork_sealed "$repo" a src/features/a/x.ts
    ticket_commit "$repo/.claude/worktrees/small-a" src/features/a/x.ts
    git_q checkout -q -b side
    git_q branch -f main feat/small-a
    run "$LOCAL_DISPATCH" --status
    cmd="$(closing_commands small-a | head -n 1)"
    check status "D37 command" "got [$cmd]" test "$cmd" == "python3 .claude/scripts/kit-track.py close small-a"
    bash -c "$cmd" >/dev/null 2>&1
    check status "D37 closed" "the worktree is still there" test -n "$cmd" -a ! -e .claude/worktrees/small-a
    check status "D37 documents" "its work folder did not come back" test "$(cat docs/work/small-a/plan.md 2>/dev/null)" == "plan of small-a"

    repo="$(make_local_fixture)"; cd "$repo" || return
    git_q worktree add -q .claude/worktrees/small-m -b feat/small-m
    mkdir -p .claude/worktrees/small-m/docs/work/small-m
    printf 'plan of small-m\n' >.claude/worktrees/small-m/docs/work/small-m/plan.md
    run "$LOCAL_DISPATCH" --status
    expect status "D40 no snapshot, ignored documents, no command" \
        "small-m${t}failed dispatch${t}no spec commit; no snapshot: save its ignored documents first" 0
    cd "$KIT" || return
}

# With arguments, only the named groups run (`test-small-lane.sh paths scope`), without the floor.
if [[ $# -gt 0 ]]; then
    for group in "$@"; do
        if ! declare -F "group_$group" >/dev/null; then
            fail harness group "unknown group: $group"
            continue
        fi
        "group_$group"
    done
else
    group_paths
    group_roots
    group_layers
    group_plan
    group_dispatch
    group_dispatch2
    group_scope
    group_sealed
    group_clear
    group_kitlocal
    group_anywhere
    group_status
fi

if [[ $# -eq 0 && "$CASES" -lt 215 ]]; then
    fail harness floor "only $CASES case(s) ran, expected at least 215"
fi

if [[ "$FAILURES" -gt 0 ]]; then
    printf '%d fixture failure(s) across %d case(s).\n' "$FAILURES" "$CASES" >&2
    exit 1
fi
printf 'small lane fixtures: %d case(s), all green.\n' "$CASES"
