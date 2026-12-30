#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CORE_CEILING=471

# body_of <file>: the rule without its closed `---` header, which Claude Code removes before loading.
body_of() {
    awk 'NR == 1 && $0 == "---" { head = 1 } { line[NR] = $0 } head && !end && NR > 1 && $0 == "---" { end = NR }
         END { for (i = end + 1; i <= NR; i++) print line[i] }' "$1"
}
# is_scoped <file>: a closed header whose `paths:` holds a pattern, the rule kit-doctor.py applies too.
is_scoped() {
    awk 'NR == 1 { if ($0 != "---") exit; next }
         $0 == "---" { closed = 1; exit }
         /^paths:[ \t]*\[?[ \t]*["'\'']?[^] \t"'\''[#]/ { found = 1 }
         /^paths:[ \t]*$/ { list = 1; next }
         list && /^[ \t]*-[ \t]*[^ \t]/ { found = 1 }
         list && /^[^ \t#-]/ { list = 0 }
         END { exit !(closed && found) }' "$1"
}
# budget_of <file> / addon_of <file>: `budget: N lines` and `addon +N` on the body's first line.
budget_of() { body_of "$1" | sed -n '1s/^<!-- budget: \([0-9][0-9]*\) lines.*/\1/p'; }
addon_of() { body_of "$1" | sed -n '1s/^<!-- budget: [0-9]* lines · addon +\([0-9][0-9]*\) ·.*/\1/p'; }

# In the kit, each addon rule's `addon +N` is its budget minus the budget of the
# core rule it replaces (0 when it replaces none): the allowance cannot drift.
if [[ -d "$ROOT/addons" ]]; then
    for f in "$ROOT"/addons/*/rules/*.md; do
        [[ -e "$f" ]] || continue
        rel="${f#"$ROOT"/}"
        extra="$(addon_of "$f")"
        [[ -n "$extra" ]] || { echo "addon rule without an 'addon +N' allowance: $rel" >&2; exit 1; }
        core="$ROOT/.claude/rules/$(basename "$f")"
        core_budget=0
        [[ -f "$core" ]] && core_budget="$(budget_of "$core")"
        want=$(( $(budget_of "$f") - ${core_budget:-0} ))
        [[ "$extra" -eq "$want" ]] || {
            echo "$rel: addon +$extra, expected +$want (its budget minus the core rule's)" >&2
            exit 1
        }
    done
fi

# floor_of <root>: "<lines every session loads> <addon allowances>".
floor_of() {
    local f extra total allowance=0
    total="$(wc -l < "$1/CLAUDE.md")"
    for f in "$1"/.claude/rules/*.md; do
        if is_scoped "$f" && ! grep -Fq "@.claude/rules/${f##*/}" "$1/CLAUDE.md"; then continue; fi
        extra="$(addon_of "$f")"
        allowance=$(( allowance + ${extra:-0} ))
        total=$(( total + $(body_of "$f" | wc -l) ))
    done
    printf '%s %s\n' "$total" "$allowance"
}

# ST17 the budget and the allowance are read after a `paths:` header, and a path-scoped rule counts in
# neither the total nor the ceiling, unless CLAUDE.md imports it. A header without `paths:` changes nothing.
ST17="$(mktemp -d)"
mkdir -p "$ST17/.claude/rules"
st_rule="$ST17/.claude/rules/07-backend.md"
st_text='<!-- budget: 3 lines · addon +3 · x -->\n# Backend\nrule\n'
printf '# Project\n' > "$ST17/CLAUDE.md"
st_is() { [[ "$2" == "$3" ]] || { echo "ST17 $1: expected '$3', got '$2'" >&2; rm -r "$ST17"; exit 1; }; }
printf "$st_text" > "$st_rule"
st_is 'no header' "$(floor_of "$ST17")" '4 3'
printf -- "---\npaths:\n  - \"**/*.py\"\n---\n$st_text" > "$st_rule"
st_is 'budget after the header' "$(budget_of "$st_rule") $(addon_of "$st_rule")" '3 3'
st_is 'path-scoped' "$(floor_of "$ST17")" '1 0'
printf '# Project @.claude/rules/07-backend.md\n' > "$ST17/CLAUDE.md"
st_is 'path-scoped and imported' "$(floor_of "$ST17")" '4 3'
printf '# Project\n' > "$ST17/CLAUDE.md"
printf -- "---\nname: x\n---\n$st_text" > "$st_rule"
st_is 'header without paths' "$(floor_of "$ST17")" '4 3'
rm -r "$ST17"

read -r TOTAL ALLOWANCE <<<"$(floor_of "$ROOT")"
CEILING=$(( CORE_CEILING + ALLOWANCE ))
[[ "$TOTAL" -le "$CEILING" ]] || {
    echo "session floor regression: $TOTAL lines (ceiling $CEILING = core $CORE_CEILING, ratcheted down from 622 then 520 by the 2026 slimmings, + addon allowances $ALLOWANCE). In a project updated from an older kit, merge the rules' .new files." >&2
    exit 1
}

# SR20 the bans no hook enforces: "<loaded file>|<phrase>". One that leaves its rule fails here, whatever
# guide received it. In the kit only: an installed project words its own rules.
BANS=(
    'CLAUDE.md|No star, rocket or lightning icon or emoji anywhere'
    'CLAUDE.md|Never write SQL by hand'
    '.claude/rules/05-testing.md|never watch mode'
    '.claude/rules/05-testing.md|No snapshot in these layers'
    '.claude/rules/05-testing.md|without reading the implementation'
    '.claude/rules/05-testing.md|write a case that fails because the defect exists'
    '.claude/rules/05-testing.md|Never mock a pure function'
    '.claude/rules/05-testing.md|Never compute the expected value with the module/helper under test'
    '.claude/rules/05-testing.md|three wiring files and only three'
    '.claude/rules/11-token-budget.md|A gate never runs below the session model'
    '.claude/rules/11-token-budget.md|never merely separate outputs'
    '.claude/rules/11-token-budget.md|Never sleep/poll'
    '.claude/rules/11-token-budget.md|start no agent'
    'addons/fastapi/rules/07-backend.md|never bare `pytest`'
    'addons/fastapi/rules/07-backend.md|Never bare `uvx pip-audit`'
    'addons/fastapi/rules/07-backend.md|both audited at `/loop:ship`'
    'addons/fastapi/rules/07-backend.md|never on the frozen tests'
    'addons/fastapi/rules/07-backend.md|`ruff check` belongs to the ship gate'
    'addons/fastapi/rules/07-backend.md|reported, never invented'
    'addons/fastapi/rules/07-backend.md|No `Any`'
    'addons/fastapi/rules/07-backend.md|No business logic in `api/`'
    'addons/fastapi/rules/07-backend.md|No HTTP in `services/`'
    'addons/fastapi/rules/07-backend.md|only in `core/{client}.py`'
    'addons/fastapi/rules/07-backend.md|Every endpoint carries its auth dependency'
    'addons/fastapi/rules/07-backend.md|Every DB query and every vector query filters by the isolation key'
    'addons/fastapi/rules/07-backend.md|Never write SQL by hand outside a migration'
    'addons/fastapi/rules/07-backend.md|never say the backend freeze is mutation-checked'
    'addons/fastapi/rules/07-backend.md|has no lint behind it'
    'addons/fastapi/rules/07-backend.md|without its tests in the same diff = FAIL'
    'addons/fastapi/rules/07-backend.md|**cross-tenant test**'
    'addons/fastapi/rules/06-database.md|Writing a revision file by hand'
    'addons/fastapi/rules/06-database.md|Changing the DB directly with SQL outside a migration'
    'addons/fastapi/rules/06-database.md|Applying an autogenerated migration without reading it'
    'addons/fastapi/rules/06-database.md|Every query filters by `tenant_id`'
    'addons/supabase/rules/06-database.md|Creating a migration filename by hand'
    'addons/supabase/rules/06-database.md|Hand-writing a migration on a declarative-schema project'
    'addons/supabase/rules/06-database.md|Modifying the DB directly without capturing it in a migration'
    'addons/supabase/rules/06-database.md|`supabase migration list` first, always'
    'addons/supabase/rules/06-database.md|has RLS enabled'
    'addons/supabase/rules/06-database.md|Never authorize on `user_metadata`'
    'addons/supabase/rules/06-database.md|never in anything the browser loads'
)
# flat <file>: its text on one line, so a wrapped phrase still matches.
flat() { tr -s ' \n' '  ' <"$1"; }
# holds <text> <phrase>
holds() { [[ "$1" == *"$2"* ]]; }
# bans_held <root>: every ban is still said by its file under that root.
bans_held() {
    local ban file phrase
    for ban in "${BANS[@]}"; do
        file="${ban%%|*}"
        phrase="${ban#*|}"
        holds "$(flat "$1/$file")" "$phrase" || { echo "SR20: a ban left the loaded rules: $file no longer says '$phrase'" >&2; return 1; }
    done
}
if [[ -d "$ROOT/addons" ]]; then
    bans_held "$ROOT" || exit 1
    # The same check on a copy with one phrase deleted: it must fail, and name that phrase.
    SCRATCH="$(mktemp -d)"
    trap 'rm -r "$SCRATCH"' EXIT
    for ban in "${BANS[@]}"; do
        file="${ban%%|*}"
        mkdir -p "$SCRATCH/$(dirname "$file")"
        cp "$ROOT/$file" "$SCRATCH/$file"
    done
    file="${BANS[0]%%|*}"
    phrase="${BANS[0]#*|}"
    text="$(flat "$ROOT/$file")"
    printf '%s' "${text//"$phrase"/}" > "$SCRATCH/$file"
    if said="$(bans_held "$SCRATCH" 2>&1)"; then echo "SR20: the check passes with '$phrase' deleted" >&2; exit 1; fi
    grep -Fq "$phrase" <<<"$said" || { echo "SR20: the check failed on something else than the deleted phrase: $said" >&2; exit 1; }
    for file in CLAUDE.md .claude/rules/05-testing.md .claude/rules/06-database.md .claude/rules/11-token-budget.md; do
        grep -Fq "@$file" "$ROOT/CLAUDE.md" || [[ "$file" == CLAUDE.md ]] || { echo "SR20: $file is not loaded" >&2; exit 1; }
    done
fi

ROUTER="$ROOT/.claude/skills/project-rules/SKILL.md"
grep -Fq 'name: project-rules' "$ROUTER"
for path in \
    .claude/skills/templates/lib-core.md \
    .claude/skills/templates/feature.md \
    .claude/skills/templates/component.md \
    .claude/skills/templates/page.md \
    .claude/skills/patterns/react-query.md \
    .claude/skills/patterns/a11y.md \
    .claude/skills/patterns/tests.md \
    .claude/skills/patterns/msw.md \
    .claude/guides/05-testing.md; do
    [[ -f "$ROOT/$path" ]] || { echo "router target missing: $path" >&2; exit 1; }
done

echo "rules floor fixture: $TOTAL lines (ceiling $CEILING), green."
