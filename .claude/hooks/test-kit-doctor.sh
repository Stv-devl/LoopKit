#!/usr/bin/env bash
set -euo pipefail
# No `gh` call from the suite unless a case puts its shim first on PATH.
export CWK_DOCTOR_OFFLINE=1

HOOKS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SOURCE_OUTPUT="$(python3 "$HOOKS_DIR/kit-doctor.py")"
grep -q 'version: 0.1.0 (tag: unknown)' <<<"$SOURCE_OUTPUT"

SCRATCH="$(mktemp -d)"
trap 'rm -r "$SCRATCH"' EXIT
mkdir -p "$SCRATCH/.claude/hooks"
cp "$HOOKS_DIR/kit-doctor.py" "$SCRATCH/.claude/hooks/kit-doctor.py"
cp "$HOOKS_DIR/project_config.py" "$SCRATCH/.claude/hooks/project_config.py"
cp "$HOOKS_DIR/../VERSION" "$SCRATCH/.claude/VERSION"
INSTALLED_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'version: 0.1.0 (tag: v0.1.0)' <<<"$INSTALLED_OUTPUT"

rm "$SCRATCH/.claude/VERSION"
UNKNOWN_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'version: unknown (tag: unknown)' <<<"$UNKNOWN_OUTPUT"

mkdir -p "$SCRATCH/.claude/commands/loop" "$SCRATCH/.claude/rules" "$SCRATCH/.claude/guides" "$SCRATCH/templates/github"
printf '### 1. Gates\n```bash\npnpm audit --audit-level=high\n```\n' > "$SCRATCH/.claude/commands/loop/ship.md"
printf '```bash\npnpm audit --prod --audit-level=high\n```\n' > "$SCRATCH/.claude/rules/00-project.md"
printf '      - run: pnpm audit --prod --audit-level=high\n' > "$SCRATCH/templates/github/ci.yml"
AUDIT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  audit-flags' <<<"$AUDIT_OUTPUT"
printf '### 1. Gates\n```bash\npnpm audit --prod --audit-level=high\npnpm audit --dev --audit-level=high || true\n```\n' \
    > "$SCRATCH/.claude/commands/loop/ship.md"
AUDIT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          audit-flags' <<<"$AUDIT_OUTPUT"

git -C "$SCRATCH" init -q
printf 'docs/work/\n.claude/agents/\n' > "$SCRATCH/.gitignore"
IGNORED_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  ignored-loop-paths' <<<"$IGNORED_OUTPUT"
grep -q 'docs/work/' <<<"$IGNORED_OUTPUT"
grep -q '.claude/agents/' <<<"$IGNORED_OUTPUT"
printf 'docs/work/*/handoff.md\n' > "$SCRATCH/.gitignore"
IGNORED_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          ignored-loop-paths' <<<"$IGNORED_OUTPUT"

# DW1-DW4 (agent-ia-trial-fixes item 2): a project that ignores .claude/ itself is told its worktrees hold
# no kit; ignoring only .claude/worktrees/ is the intended layout.
for spelling in '.claude/' '.claude' '/.claude' '/.claude/'; do
    printf '%s\n' "$spelling" > "$SCRATCH/.gitignore"
    WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
    kd_blk="$(grep -A3 'DIVERGENCE  worktree-kit' <<<"$WT_OUTPUT")" && grep -q 'no kit' <<<"$kd_blk" \
        || { echo "DW1/DW3: '$spelling' in .gitignore not reported as worktree-kit" >&2; exit 1; }
done
# DW6 (local-kit-tracks): the worktree-kit divergence names the supported kit-local fork.
kd_blk="$(grep -A3 'DIVERGENCE  worktree-kit' <<<"$WT_OUTPUT")" && grep -Fq 'kit-track.py fork' <<<"$kd_blk" \
    || { echo 'DW6: worktree-kit divergence does not name kit-track.py fork' >&2; exit 1; }
# DW7-DW8 (kit-drift-fixes D13) one remedy per ignore line: a whole-.claude line, with no tracked kit,
# is worktree-kit's alone; a narrower line stays ignored-loop-paths'.
printf '.claude/\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
[[ "$(grep -c 'DIVERGENCE  worktree-kit' <<<"$WT_OUTPUT")" -eq 1 ]] \
    || { echo 'DW7: worktree-kit not reported once' >&2; exit 1; }
grep -q 'ok          ignored-loop-paths' <<<"$WT_OUTPUT" && grep -Fq 'reported by worktree-kit' <<<"$WT_OUTPUT" \
    || { echo 'DW7: ignored-loop-paths reports the whole-.claude line too' >&2; exit 1; }
printf '.claude/agents/\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  ignored-loop-paths' <<<"$WT_OUTPUT" && grep -q '.claude/agents' <<<"$WT_OUTPUT" \
    || { echo 'DW8: a .claude/agents/ line is no longer reported' >&2; exit 1; }
# DW10 (review round 1 F3): a negated line re-includes the path, so it is not an ignored probe.
printf 'settings.json\n!.claude/settings.json\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          ignored-loop-paths' <<<"$WT_OUTPUT" \
    || { echo 'DW10: a negated re-include is reported as an ignored path' >&2; exit 1; }
# DW11 (F4a): worktree-kit owns the exact line it names, whatever its pattern: a lone .claude/hooks/ line is
# reported by worktree-kit only.
printf '.claude/hooks/\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  worktree-kit' <<<"$WT_OUTPUT" \
    || { echo 'DW11: worktree-kit does not report a lone .claude/hooks/ line' >&2; exit 1; }
grep -q 'ok          ignored-loop-paths' <<<"$WT_OUTPUT" \
    || { echo 'DW11: ignored-loop-paths reports the line worktree-kit owns' >&2; exit 1; }
# DW12 (F4b): with `.claude/*` then `.claude/hooks/`, the line worktree-kit names is its own and every other
# ignored folder stays ignored-loop-paths'.
printf '.claude/*\n.claude/hooks/\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
IGNORED_ROW="$(grep -A8 'DIVERGENCE  ignored-loop-paths' <<<"$WT_OUTPUT" || true)"
grep -Fq '.claude/rules/' <<<"$IGNORED_ROW" \
    || { echo 'DW12: .claude/rules/ is reported nowhere' >&2; exit 1; }
! grep -Fq '.claude/hooks/' <<<"$IGNORED_ROW" \
    || { echo 'DW12: .claude/hooks/ is reported twice' >&2; exit 1; }
printf '.claude/worktrees/\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          worktree-kit' <<<"$WT_OUTPUT" || { echo 'DW2: .claude/worktrees/ alone must be ok' >&2; exit 1; }
grep -q 'ok          worktree-kit' <<<"$SOURCE_OUTPUT" || { echo 'DW4: the kit source must be ok' >&2; exit 1; }
# DW5: a project that tracks .claude/hooks stays ok under an ignore rule that does not reach its tracked kit.
printf 'x\n' > "$SCRATCH/.claude/hooks/x"
git -C "$SCRATCH" add -f .claude/hooks/x
git -C "$SCRATCH" -c user.email=fixture@loopkit.invalid -c user.name=Fixture commit -q -m kit
printf '.claude/\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          worktree-kit' <<<"$WT_OUTPUT" || { echo 'DW5: a tracked .claude/hooks must be ok under an ignore rule' >&2; exit 1; }
# DW9 (kit-drift-fixes D13) with a tracked kit worktree-kit is ok, so ignored-loop-paths keeps the line:
# reported once, never zero times.
grep -q 'DIVERGENCE  ignored-loop-paths' <<<"$WT_OUTPUT" \
    || { echo 'DW9: a whole-.claude line over a tracked kit is reported nowhere' >&2; exit 1; }
git -C "$SCRATCH" update-ref -d HEAD
git -C "$SCRATCH" rm -q --cached -f .claude/hooks/x
rm "$SCRATCH/.claude/hooks/x"
# DW13 (review round 2 N1): worktree-kit's remedy covers .claude/ only, so a `*` line it owns still leaves
# docs/work/ to ignored-loop-paths.
printf '*\n!*/\n!src/**\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  worktree-kit' <<<"$WT_OUTPUT" \
    || { echo 'DW13: worktree-kit does not report the `*` line' >&2; exit 1; }
kd_blk="$(grep -A8 'DIVERGENCE  ignored-loop-paths' <<<"$WT_OUTPUT")" && grep -Fq 'docs/work/' <<<"$kd_blk" \
    || { echo 'DW13: docs/work/ under a `*` line is reported nowhere' >&2; exit 1; }
# DW14 (N2): a `!` line that re-includes the kit probe leaves worktree-kit ok.
printf '*\n!*/\n!.claude/**\n' > "$SCRATCH/.gitignore"
WT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          worktree-kit' <<<"$WT_OUTPUT" \
    || { echo 'DW14: a re-included .claude/** is reported as worktree-kit' >&2; exit 1; }
printf 'docs/work/*/handoff.md\n' > "$SCRATCH/.gitignore"

mkdir -p "$SCRATCH/.claude/skills/templates" "$SCRATCH/.claude/skills/patterns"
# client-copies runs in the kit source only (kit-prompts 4b): the scratch wears the kit markers here.
printf 'x\n' > "$SCRATCH/install.sh"; mkdir -p "$SCRATCH/addons"
python3 -I -B "$HOOKS_DIR/project_config.py" defaults \
    | jq '.data_client.module = "lib/api" | .data_client.own_path = "lib/api.ts"' > "$SCRATCH/.claude/project.json"
printf 'import { client } from "@/lib/client";\n' > "$SCRATCH/.claude/skills/templates/feature.md"
printf 'vi.mock("@/lib/client", () => ({}));\n' > "$SCRATCH/.claude/skills/templates/fixtures.md"
printf 'import { client } from "@/lib/api";\n' > "$SCRATCH/.claude/skills/patterns/react-query.md"
printf "exclude: [\n  ...coverageConfigDefaults.exclude,\n  'src/lib/client.ts',      // FILL: the data client INSTANCE\n]\n" \
    > "$SCRATCH/.claude/skills/templates/tooling-config.md"
CLIENT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  client-copies' <<<"$CLIENT_OUTPUT"
grep -q 'templates/feature.md' <<<"$CLIENT_OUTPUT"
grep -q 'templates/tooling-config.md' <<<"$CLIENT_OUTPUT"
if grep -q 'patterns/react-query.md' <<<"$CLIENT_OUTPUT"; then exit 1; fi
printf "exclude: [\n  ...coverageConfigDefaults.exclude,\n  'src/lib/client.ts',\n]\n" \
    > "$SCRATCH/.claude/skills/templates/tooling-config.md"
CLIENT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'templates/tooling-config.md' <<<"$CLIENT_OUTPUT"
rm "$SCRATCH/.claude/project.json" "$SCRATCH/install.sh"; rmdir "$SCRATCH/addons"

mkdir -p "$SCRATCH/.claude/agents"
printf '| Tier | For | Effort | Agents |\n| --- | --- | --- | --- |\n| `inherit` | gates | set at the call | `reviewer` |\n| `sonnet` | tests | `high` | `test-writer` |\n| `sonnet` | production | `medium` | `github` |\n' \
    > "$SCRATCH/.claude/guides/11-token-budget.md"
printf -- '---\nname: reviewer\nmodel: inherit\n---\n' > "$SCRATCH/.claude/agents/reviewer.md"
printf -- '---\nname: test-writer\nmodel: sonnet\neffort: high\n---\n' > "$SCRATCH/.claude/agents/test-writer.md"
printf -- '---\nname: github\nmodel: sonnet\neffort: high\n---\n' > "$SCRATCH/.claude/agents/github.md"
EFFORT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  agent-efforts' <<<"$EFFORT_OUTPUT"
grep -q 'github' <<<"$(grep -A3 'agent-efforts' <<<"$EFFORT_OUTPUT")"
grep -q 'ok          agent-models' <<<"$EFFORT_OUTPUT"
printf -- '---\nname: github\nmodel: sonnet\neffort: medium\n---\n' > "$SCRATCH/.claude/agents/github.md"
printf -- '---\nname: reviewer\nmodel: inherit\neffort: low\n---\n' > "$SCRATCH/.claude/agents/reviewer.md"
EFFORT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'reviewer' <<<"$(grep -A3 'agent-efforts' <<<"$EFFORT_OUTPUT")"
printf -- '---\nname: reviewer\nmodel: inherit\n---\n' > "$SCRATCH/.claude/agents/reviewer.md"
EFFORT_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          agent-efforts' <<<"$EFFORT_OUTPUT"
rm -r "$SCRATCH/.claude/agents" "$SCRATCH/.claude/guides/11-token-budget.md"

# PR36-PR37 (phase-boundary-restart): the token threshold of the phase restart is compared like the percentages.
cp "$HOOKS_DIR/token-statusline.py" "$SCRATCH/.claude/hooks/token-statusline.py"
tt_run() {
    printf '`.token-delegate` at 70%%, `.token-warning` at 90%%, `.token-stop-agents` at 95%%, `.restart-ready` at 97%%.\n%s\n' "$1" \
        > "$SCRATCH/.claude/guides/11-token-budget.md"
    KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
}
tt_run '`.token-context` at 200000 tokens.'
grep -q 'ok          token-thresholds' <<<"$KD_OUT" || { echo 'PR37: equal token thresholds not ok' >&2; exit 1; }
tt_run '`.token-context` at 150000 tokens.'
grep -q 'DIVERGENCE  token-thresholds' <<<"$KD_OUT" || { echo 'PR36: a different token threshold not reported' >&2; exit 1; }
tt_run 'No token threshold here.'
grep -Eq '(DIVERGENCE|MISSING) +token-thresholds' <<<"$KD_OUT" || { echo 'PR37: a rule without the token threshold not reported' >&2; exit 1; }

# SR1-SR4 (slim-rules): tiers, efforts and thresholds are read in the guide, and every message names it.
sr_guide='.claude/guides/11-token-budget.md'
sr_block() { grep -A4 -E "(DIVERGENCE|MISSING) +$1" <<<"$KD_OUT" || true; }
sr_write() { # <model tier of github> <effort of github> <stop-agents percent> <restart tokens>
    printf '| Tier | For | Effort | Agents |\n| --- | --- | --- | --- |\n| `%s` | production | `%s` | `github` |\n\n`.token-delegate` at 70%%, `.token-warning` at 90%%, `.token-stop-agents` at %s%%, `.restart-ready` at 97%%, `.token-context` at %s tokens.\n' "$@" \
        > "$SCRATCH/$sr_guide"
    KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
}
mkdir -p "$SCRATCH/.claude/agents"
printf -- '---\nname: github\nmodel: sonnet\neffort: medium\n---\n' > "$SCRATCH/.claude/agents/github.md"
sr_write sonnet medium 95 200000
for k in agent-models agent-efforts token-thresholds; do
    grep -q "ok          $k" <<<"$KD_OUT" || { echo "SR1-SR3: $k not ok on equal copies" >&2; exit 1; }
done
sr_write haiku medium 95 200000
grep -Fq "github: $sr_guide → haiku" <<<"$(sr_block agent-models)" || { echo 'SR1: a tier that differs is not reported against the guide' >&2; exit 1; }
sr_write sonnet high 95 200000
grep -Fq "github: $sr_guide → high" <<<"$(sr_block agent-efforts)" || { echo 'SR2: an effort that differs is not reported against the guide' >&2; exit 1; }
sr_write sonnet medium 94 200000
grep -Fq "$sr_guide" <<<"$(sr_block token-thresholds)" || { echo 'SR3: a percent threshold that differs is not reported against the guide' >&2; exit 1; }
sr_write sonnet medium 95 150000
grep -Fq "$sr_guide" <<<"$(sr_block token-thresholds)" || { echo 'SR3: a token threshold that differs is not reported against the guide' >&2; exit 1; }
rm "$SCRATCH/$sr_guide"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
for k in agent-models agent-efforts token-thresholds; do
    ! grep -q "ok          $k" <<<"$KD_OUT" || { echo "SR4: $k is ok with no guide" >&2; exit 1; }
    sr_row="$(grep -E " $k +" <<<"$KD_OUT" || true)"
    grep -Fq "$sr_guide" <<<"$sr_row" || { echo "SR4: $k does not name the missing guide" >&2; exit 1; }
done
# SR8 a rule the kit retired, its `@` line gone: "retired", never "add its @ line"; still imported: no finding.
SR8="$SCRATCH/sr8"
mkdir -p "$SR8/.claude/rules"
printf '# Project icons\n' > "$SR8/.claude/rules/09-icons.md"
printf '# Extra\n' > "$SR8/.claude/rules/20-extra.md"
printf '# Project\n@.claude/rules/20-extra.md\n' > "$SR8/CLAUDE.md"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$SR8" || true)"
sr_row="$(grep -E 'MISSING +rules-loaded' <<<"$KD_OUT" || true)"
grep -Fq '09-icons.md' <<<"$sr_row" && grep -Fq 'retired by the kit' <<<"$sr_row" && grep -Fq 'Non-negotiables' <<<"$sr_row" \
    || { echo 'SR8: an orphan 09-icons.md is not reported as retired' >&2; exit 1; }
! grep -Fq 'add its @ line' <<<"$sr_row" || { echo 'SR8: the doctor asks to load a retired rule' >&2; exit 1; }
grep -Fq 'check it is there' <<<"$sr_row" && ! grep -Fq 'is now in' <<<"$sr_row" \
    || { echo 'SR8: the doctor claims the line has moved without asking to check it' >&2; exit 1; }
printf '# Project\n@.claude/rules/09-icons.md\n' > "$SR8/CLAUDE.md"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$SR8" || true)"
sr_row="$(grep -E 'MISSING +rules-loaded' <<<"$KD_OUT" || true)"
! grep -Fq '09-icons.md' <<<"$sr_row" || { echo 'SR8: an imported 09-icons.md is reported' >&2; exit 1; }
grep -Fq '20-extra.md' <<<"$sr_row" && grep -Fq 'add its @ line' <<<"$sr_row" \
    || { echo 'SR8: an ordinary orphan rule lost its advice' >&2; exit 1; }
rm -r "$SR8"
# ST8-ST12 a path-scoped rule (`paths:` header) loads on demand: no `@` line wanted, one that is there is reported.
ST8="$SCRATCH/st8"
st_rule='.claude/rules/07-backend.md'
mkdir -p "$ST8/.claude/rules"
printf '<!-- budget: 9 lines -->\n# Db\n' > "$ST8/.claude/rules/06-database.md"
st_run() { # <CLAUDE.md rule lines> <rule text, printf format>: KD_OUT and the rows of the two checks
    printf '<!-- budget: 9 lines -->\n%s\n' "$1" > "$ST8/CLAUDE.md"
    # shellcheck disable=SC2059  # the format is the fixture
    printf -- "$2" > "$ST8/$st_rule"
    KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$ST8" || true)"
    st_loaded="$(grep -E ' rules-loaded ' <<<"$KD_OUT" || true)"
    st_budget="$(grep -E ' rules-budget ' <<<"$KD_OUT" || true)"
}
st_need() { grep -Fq -- "$2" <<<"$3" || { echo "$1: missing '$2' in: $3" >&2; exit 1; }; }
st_not() { ! grep -Fq -- "$2" <<<"$3" || { echo "$1: unexpected '$2' in: $3" >&2; exit 1; }; }
st_db='@.claude/rules/06-database.md'
st_head='---\npaths:\n  - "**/*.py"\n---\n'
st_body='<!-- budget: 3 lines -->\n# Backend\nrule\n'
st_run "$st_db" "$st_head$st_body"
st_need ST8 'ok ' "$st_loaded"
st_need ST8 '1 loaded on demand' "$st_loaded"
st_not ST8 'MISSING' "$st_loaded"
st_need 'ST11 floor' 'session floor: 4 lines' "$st_budget"
st_need 'ST11 budgeted' '3 file(s) budgeted' "$st_budget"
st_not 'ST11 header not counted' 'OVER' "$st_budget"
st_run "$st_db" "$st_head${st_body}one too many\n"
st_need 'ST11 over budget' "$st_rule: 4 lines, budget 3 (+1)" "$st_budget"
st_run "$st_db" "$st_head# Backend\n"
st_need 'ST11 no budget' "$st_rule declares no budget" "$st_budget"
st_run "$st_db @$st_rule" "$st_head$st_body"
st_need ST9 'MISSING' "$st_loaded"
st_need ST9 "remove only \`@$st_rule\` from its line" "$st_loaded"
st_not ST9 '06-database.md' "$st_loaded"
st_need 'ST9 an @ import is in the floor' 'session floor: 7 lines' "$st_budget"
st_run "$st_db" "$st_body"
st_need ST10 'add its @ line' "$st_loaded"
st_need ST10 'loads at launch' "$st_loaded"
st_not ST10 'never loaded' "$KD_OUT"
for st_bad in '---\npaths:\n  - "**/*.py"\n' '---\npaths:\n---\n' '---\npaths: []\n---\n' '---\nname: x\n---\n'; do
    st_run "$st_db" "$st_bad$st_body"
    st_need "ST12 ${st_bad//\\n/ }" 'add its @ line' "$st_loaded"
    st_run "$st_db @$st_rule" "$st_bad$st_body"
    st_not "ST12 imported, ${st_bad//\\n/ }" 'MISSING' "$st_loaded"
done
st_run "$st_db" '---\npaths: ["**/*.py"]\n---\n'"$st_body"
st_need 'ST12 inline list' '1 loaded on demand' "$st_loaded"
rm -r "$ST8"
# SR22-SR25 an installed project tiers its own agent in the `agent-tiers` section of the guide's overlay.
SR22="$SCRATCH/sr22"
sr_overlay='.claude/overlays/guides/11-token-budget.md'
mkdir -p "$SR22/.claude/agents" "$SR22/.claude/guides" "$SR22/.claude/overlays/guides"
printf 'profile=core\n' > "$SR22/.claude/INSTALL_PROFILE"
printf '| Tier | For | Effort | Agents |\n| --- | --- | --- | --- |\n| `sonnet` | production | `medium` | `github` |\n' \
    > "$SR22/$sr_guide"
printf -- '---\nname: github\nmodel: sonnet\neffort: medium\n---\n' > "$SR22/.claude/agents/github.md"
printf -- '---\nname: my-auditor\nmodel: sonnet\neffort: high\n---\n' > "$SR22/.claude/agents/my-auditor.md"
sr_run() {
    KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$SR22" || true)"
}
sr_rows() { # <row>...: the project section of the overlay
    { printf '## agent-tiers\n\n'; printf '%s\n' "$@"; printf '\n## Local rules\n'; } > "$SR22/$sr_overlay"
    sr_run
}
sr_untiered() { # <case>: my-auditor is reported untiered, with the overlay as its home
    local block
    block="$(sr_block agent-models)"
    grep -Eq 'MISSING +agent-models' <<<"$block" && grep -Fq 'my-auditor' <<<"$block" && grep -Fq "$sr_overlay" <<<"$block" \
        || { echo "$1: an untiered project agent is not sent to the overlay" >&2; exit 1; }
}
sr_run
sr_untiered 'SR22 (no overlay)'
cp "$HOOKS_DIR/../../templates/overlays/guides/11-token-budget.md" "$SR22/$sr_overlay" 2>/dev/null \
    || [[ ! -d "$HOOKS_DIR/../../addons" ]] || { echo 'SR22: the kit ships no overlay template for the tiers' >&2; exit 1; }
sr_run
sr_untiered 'SR22 (template left as shipped)'
sr_rows '<!-- FILL: one row per agent. -->' '| `sonnet` | audits | `high` | `my-auditor` |'
sr_untiered 'SR22 (row beside the FILL note)'
grep -Fq 'FILL note removed' <<<"$(sr_block agent-models)" \
    || { echo 'SR22: a row ignored because of a leftover FILL note is not explained' >&2; exit 1; }
sr_rows '| `sonnet` | audits | `high` | `my-auditor` |'
for k in agent-models agent-efforts; do
    grep -q "ok          $k" <<<"$KD_OUT" || { echo "SR23: $k not ok with a matching overlay row" >&2; exit 1; }
done
sr_rows '| `haiku` | audits | `high` | `my-auditor` |'
grep -Fq "my-auditor: $sr_overlay → haiku" <<<"$(sr_block agent-models)" \
    || { echo 'SR24: a model that differs is not reported against the overlay' >&2; exit 1; }
sr_rows '| `sonnet` | audits | `low` | `my-auditor` |'
grep -Fq "my-auditor: $sr_overlay → low" <<<"$(sr_block agent-efforts)" \
    || { echo 'SR24: an effort that differs is not reported against the overlay' >&2; exit 1; }
sr_rows '| `sonnet` | audits | `high` | `my-auditor`, `gone-agent` |'
grep -Fq "($sr_overlay assigns sonnet)" <<<"$(sr_block agent-models)" \
    || { echo 'SR24: a row with no agent file does not name the overlay' >&2; exit 1; }
sr_rows '| `sonnet` | audits | `high` | `my-auditor` |' '| `haiku` | cheaper | `low` | `github` |'
for k in agent-models agent-efforts; do
    grep -q "ok          $k" <<<"$KD_OUT" || { echo "SR25: an overlay row overrides the guide for $k" >&2; exit 1; }
done
# SR26 a guide that is there but whose tier table no longer parses is said, never silent.
printf '# Token budget\n\nTier: sonnet, agents: github.\n' > "$SR22/$sr_guide"
sr_run
sr_row="$(grep -E 'MISSING +agent-models' <<<"$KD_OUT" || true)"
grep -Fq "$sr_guide" <<<"$sr_row" || { echo 'SR26: an unparsable tier table is not reported against the guide' >&2; exit 1; }
rm -r "$SR22"
rm -r "$SCRATCH/.claude/agents"
rm "$SCRATCH/.claude/hooks/token-statusline.py"

printf 'Fork `.claude/worktrees/small-<name>`, list `.claude/worktrees/small-*`, read `.claude/nonexistent-x.md`.\n' \
    > "$SCRATCH/.claude/commands/loop/small-probe.md"
SHIPPED_OUTPUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q '\.claude/nonexistent-x\.md' <<<"$SHIPPED_OUTPUT"
if grep -q '\.claude/worktrees/small' <<<"$SHIPPED_OUTPUT"; then exit 1; fi
rm "$SCRATCH/.claude/commands/loop/small-probe.md"

# KD harness-kit-ci: github-protection, informational only, through a gh shim
# driven by GH_SHIM_RULES / GH_SHIM_PROT / GH_SHIM_AUTH / GH_SHIM_HANG, every
# call logged to $GH_SHIM_LOG.
GH_WS="$SCRATCH/ghws"
mkdir -p "$GH_WS/bin" "$GH_WS/nogh"
cat > "$GH_WS/bin/gh" <<'SHIM'
#!/bin/sh
printf '%s\n' "$*" >> "$GH_SHIM_LOG"
case "$1" in
    auth) exit "${GH_SHIM_AUTH:-0}" ;;
    repo) printf '{"nameWithOwner":"o/r","defaultBranchRef":{"name":"%s"}}\n' "${GH_SHIM_DEFAULT:-main}"; exit 0 ;;
    api)
        [ "${GH_SHIM_HANG:-0}" = 1 ] && exec sleep 30
        case "$*" in
            *rules/branches*) printf '%s' "${GH_SHIM_RULES:-[]}"; exit 0 ;;
            *protection*)
                printf 'HTTP/2.0 %s X\n\n{}\n' "${GH_SHIM_PROT:-404}"
                [ "${GH_SHIM_PROT:-404}" = 200 ] && exit 0
                exit 1 ;;
        esac ;;
esac
exit 1
SHIM
chmod +x "$GH_WS/bin/gh"
ln -s "$(python3 -I -c 'import sys; print(sys.executable)')" "$GH_WS/nogh/python3"
ln -s "$(command -v git)" "$GH_WS/nogh/git"
export GH_SHIM_LOG="$GH_WS/gh.log"
# kd_run <env assignments...>: the doctor on the scratch kit, online, shim first.
kd_run() {
    : > "$GH_SHIM_LOG"
    env -u CWK_DOCTOR_OFFLINE PATH="$GH_WS/bin:$PATH" "$@" \
        python3 "$SCRATCH/.claude/hooks/kit-doctor.py"
}
# KD1 a ruleset applies to main → nothing.
KD_OUT="$(kd_run GH_SHIM_RULES='[{"type":"pull_request"},{"type":"non_fast_forward"},{"type":"deletion"}]' || true)"
if grep -q 'github-protection' <<<"$KD_OUT"; then exit 1; fi
grep -q 'rules/branches/main' "$GH_SHIM_LOG"
# KD2 no ruleset, classic protection present (200) → nothing.
set +e; KD_OUT="$(kd_run GH_SHIM_RULES='[]' GH_SHIM_PROT=200)"; KD2_CODE=$?; set -e
if grep -q 'github-protection' <<<"$KD_OUT"; then exit 1; fi
# KD3 neither (404) → one INFO line, exit code unchanged.
set +e; KD_OUT="$(kd_run GH_SHIM_RULES='[]' GH_SHIM_PROT=404)"; KD3_CODE=$?; set -e
[ "$(grep -c 'INFO        github-protection' <<<"$KD_OUT")" -eq 1 ]
grep -q 'main has no ruleset and no classic protection' <<<"$KD_OUT"
[ "$KD3_CODE" -eq "$KD2_CODE" ]
# KD3b the INFO line never counts as a divergence: same count line with and without it.
KD3B_WITHOUT="$(kd_run GH_SHIM_RULES='[]' GH_SHIM_PROT=200 || true)"
KD3B_WITH="$(kd_run GH_SHIM_RULES='[]' GH_SHIM_PROT=404 || true)"
grep -q 'INFO        github-protection' <<<"$KD3B_WITH"
KD3B_COUNT="$(grep -E '^[0-9]+ divergence\(s\)' <<<"$KD3B_WITHOUT")"
[ "$(grep -E '^[0-9]+ divergence\(s\)' <<<"$KD3B_WITH")" == "$KD3B_COUNT" ]
# KD4 protection not readable (403) → one INFO line naming it.
KD_OUT="$(kd_run GH_SHIM_RULES='[]' GH_SHIM_PROT=403 || true)"
[ "$(grep -c 'INFO        github-protection' <<<"$KD_OUT")" -eq 1 ]
grep -q 'not readable' <<<"$KD_OUT"
# KD5 no gh on PATH → nothing.
KD_OUT="$(env -u CWK_DOCTOR_OFFLINE PATH="$GH_WS/nogh" python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
if grep -q 'github-protection' <<<"$KD_OUT"; then exit 1; fi
# KD5b that run reached the wiring section: a doctor that never started proves nothing.
grep -qx 'WIRING' <<<"$KD_OUT"
# KD6 gh not authenticated → nothing, and no api call.
KD_OUT="$(kd_run GH_SHIM_AUTH=1 GH_SHIM_PROT=404 || true)"
if grep -q 'github-protection' <<<"$KD_OUT"; then exit 1; fi
if grep -q '^api' "$GH_SHIM_LOG"; then exit 1; fi
# KD7 gh hangs → nothing, and the doctor returns within 12 s.
KD_START="$(date +%s)"
KD_OUT="$(kd_run GH_SHIM_HANG=1 || true)"
[ $(( $(date +%s) - KD_START )) -le 12 ]
if grep -q 'github-protection' <<<"$KD_OUT"; then exit 1; fi
# KD8 offline → nothing, and no gh call at all.
: > "$GH_SHIM_LOG"
KD_OUT="$(PATH="$GH_WS/bin:$PATH" CWK_DOCTOR_OFFLINE=1 GH_SHIM_RULES='[]' GH_SHIM_PROT=404 \
    python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
if grep -q 'github-protection' <<<"$KD_OUT"; then exit 1; fi
[ ! -s "$GH_SHIM_LOG" ]
# KD24 (loop-to-pr) the rules are read on the default branch gh names, not on `main`.
KD_OUT="$(kd_run GH_SHIM_DEFAULT=trunk GH_SHIM_RULES='[]' GH_SHIM_PROT=404 || true)"
grep -q 'rules/branches/trunk' "$GH_SHIM_LOG" || { echo 'KD24: rules not read on the default branch' >&2; exit 1; }
if grep -q 'branches/main' "$GH_SHIM_LOG"; then echo 'KD24: main read anyway' >&2; exit 1; fi
grep -q 'trunk has no ruleset and no classic protection' <<<"$KD_OUT" || { echo 'KD24: finding does not name trunk' >&2; exit 1; }
# KD25 a ruleset missing a type the loop record's barrier needs → one INFO naming the missing ones.
KD_OUT="$(kd_run GH_SHIM_RULES='[{"type":"deletion"}]' || true)"
[ "$(grep -c 'INFO        github-protection' <<<"$KD_OUT")" -eq 1 ] || { echo 'KD25: no single INFO line' >&2; exit 1; }
grep -q 'pull_request' <<<"$KD_OUT" && grep -q 'non_fast_forward' <<<"$KD_OUT" \
    || { echo 'KD25: the missing types are not named' >&2; exit 1; }
KD_OUT="$(kd_run GH_SHIM_RULES='[{"type":"pull_request"},{"type":"deletion"},{"type":"non_fast_forward"},{"type":"required_signatures"}]' || true)"
if grep -q 'github-protection' <<<"$KD_OUT"; then echo 'KD25: all three types still reported' >&2; exit 1; fi
# KD26 loop-record.py is wired (not mute) and its record is a known runtime path, on the kit source.
if grep -q 'loop-record' <<<"$SOURCE_OUTPUT"; then echo 'KD26: the kit source reports loop-record' >&2; exit 1; fi
KP="$SCRATCH/kp26"
mkdir -p "$KP"
"$(cd "$HOOKS_DIR/../.." && pwd)/install.sh" "$KP" --no-ci >/dev/null 2>&1
printf 'The record lives in `.claude/.loop-record.json`.\n' >>"$KP/.claude/guides/orchestrate.md"
KD_OUT="$(python3 "$KP/.claude/hooks/kit-doctor.py" || true)"
if grep -q 'loop-record' <<<"$KD_OUT"; then echo 'KD26: an install reports loop-record' >&2; exit 1; fi
# KD9 an unfilled CODEOWNERS owner is a placeholder, in the kit template and on a target.
mkdir -p "$SCRATCH/.github"
printf '%s\n' '# FILL: replace @OWNER' '/.claude/hooks/ @OWNER' > "$SCRATCH/templates/github/CODEOWNERS"
cp "$SCRATCH/templates/github/CODEOWNERS" "$SCRATCH/.github/CODEOWNERS"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -Eq '(^|[[:space:]])templates/github/CODEOWNERS[[:space:]]+\(1\)' <<<"$KD_OUT"
grep -Eq '(^|[[:space:]])\.github/CODEOWNERS[[:space:]]+\(1\)' <<<"$KD_OUT"

# KD1-KD4 (app-roots-codegen): .claude/project.json is checked through the one reader.
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          project-config' <<<"$KD_OUT"
printf '{"schema_version":1,"app_roots":[],"codegen_commands":[],"extra":1}\n' > "$SCRATCH/.claude/project.json"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  project-config' <<<"$KD_OUT"
grep -q 'extra' <<<"$KD_OUT"
printf '{"schema_version":1,"app_roots":["frontend"],"codegen_commands":[]}\n' > "$SCRATCH/.claude/project.json"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  project-config' <<<"$KD_OUT"
grep -q 'frontend' <<<"$KD_OUT"
mkdir -p "$SCRATCH/frontend"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'ok          project-config' <<<"$KD_OUT"
rm "$SCRATCH/.claude/project.json"

# PD1-PD7 (project-config step 1b): every value twin reads .claude/project.json, never hook text.
pd_json() {
    python3 -I -B "$HOOKS_DIR/project_config.py" defaults | jq "$1" > "$SCRATCH/.claude/project.json"
}
pd_run() {
    python3 "$SCRATCH/.claude/hooks/kit-doctor.py" "$@" || true
}
mkdir -p "$SCRATCH/.claude/rules" "$SCRATCH/.claude/agents" "$SCRATCH/.claude/commands/audit" \
    "$SCRATCH/.claude/skills/templates"
printf -- '- Recursive delete on: `src/`, `shared/`, `.claude/`, `public/`, `node_modules/`,\n  `dist/`\n\nend\n' \
    > "$SCRATCH/CLAUDE.md"
printf '| Where does the client live? | `src/lib/client.ts` |\n' > "$SCRATCH/.claude/rules/01-stack.md"
printf "TEST_FIRST = '{repository,services,mapper,utils}'\n" > "$SCRATCH/.claude/skills/templates/tooling-config.md"
printf 'src/**/*.{repository,services,mapper,utils}.ts\n' > "$SCRATCH/.claude/commands/audit/mutation.md"
printf '```bash\npnpm test:run\n```\n' > "$SCRATCH/.claude/rules/00-project.md"
printf 'they are not yours to interpret: a commit on `main`/`master` and a signed or\n' \
    > "$SCRATCH/.claude/agents/github.md"
jq -n '{permissions: {deny: ["Read(.env.*)"], allow: ["Read(!.env.example)", "Read(!.env.sample)",
    "Read(!.env.template)", "Read(!.env.*.example)", "Read(!.env.*.sample)", "Read(!.env.*.template)"]}}' \
    > "$SCRATCH/.claude/settings.json"
rm -f "$SCRATCH/.claude/hooks/enforce-architecture.py" "$SCRATCH/.claude/hooks/hook-lib.sh" \
    "$SCRATCH/.claude/hooks/prevent-destructive-commands.sh"

pd_json '.'
KD_OUT="$(pd_run)"
grep -q 'ok          protected-dirs' <<<"$KD_OUT"
grep -q 'ok          data-client' <<<"$KD_OUT"
grep -q 'skip        tdd-layers' <<<"$KD_OUT"
grep -q 'ok          env-suffixes' <<<"$KD_OUT"
grep -q 'DIVERGENCE  protected-branches' <<<"$KD_OUT" && exit 1

# PD1 protected_dirs plus frontend, not in CLAUDE.md.
pd_json '.protected_dirs += ["frontend"]'
grep -q 'DIVERGENCE  protected-dirs' <<<"$(pd_run)"
# PD2 data_client lib/api against an 01-stack.md naming src/lib/client.ts.
pd_json '.data_client.module = "lib/api" | .data_client.own_path = "lib/api.ts"'
grep -q 'DIVERGENCE  data-client' <<<"$(pd_run)"
# PD3 a usecase layer against the default tooling-config (tdd-layers is kit-source only).
pd_json '.tdd_layers += ["usecase"]'
printf 'x\n' > "$SCRATCH/install.sh"; mkdir -p "$SCRATCH/addons"
grep -q 'DIVERGENCE  tdd-layers' <<<"$(pd_run)"
rm "$SCRATCH/install.sh"; rmdir "$SCRATCH/addons"
# PD4 a different test command is INFO, never a divergence.
pd_json '.test_command = ["npm", "test"]'
KD_OUT="$(pd_run)"
grep -q 'INFO        test-command' <<<"$KD_OUT"
grep -q 'DIVERGENCE  test-command' <<<"$KD_OUT" && exit 1
# PD5 (kit-prompts 4b) protected_branches has no prompt copy left: no protected-branches row.
pd_json '.protected_branches = ["main"]'
grep -q 'protected-branches' <<<"$(pd_run)" && { echo 'PD5: a protected-branches row is left' >&2; exit 1; }
# PD6 `kit-doctor.py <root>` reads that root's file: an invalid one is reported, the twins are not checked.
mkdir -p "$SCRATCH/other/.claude"
printf '{"schema_version":2}\n' > "$SCRATCH/other/.claude/project.json"
KD_OUT="$(pd_run "$SCRATCH/other")"
grep -q 'DIVERGENCE  project-config' <<<"$KD_OUT"
grep -q 'not checked' <<<"$KD_OUT"
# PD7 env_template_suffixes ["example"] against the default settings.json Read entries.
pd_json '.env_template_suffixes = ["example"]'
grep -q 'DIVERGENCE  env-suffixes' <<<"$(pd_run)"
rm "$SCRATCH/.claude/project.json"

# KD10 A worktree under .claude/worktrees/ is another track's tree: its docs are not this
# kit's, so a path one of them names is never reported missing here.
mkdir -p "$SCRATCH/.claude/worktrees/other/.claude/rules"
printf 'See `.claude/hooks/kd10-absent.sh`.\n' > "$SCRATCH/.claude/worktrees/other/.claude/rules/x.md"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
if grep -q 'kd10-absent' <<<"$KD_OUT"; then echo 'KD10: a worktree doc was scanned' >&2; exit 1; fi
rm -r "$SCRATCH/.claude/worktrees"

# KD11 A tmp project with the stamp and no markers: mode "installed", no `stamp` divergence.
printf 'core\n' > "$SCRATCH/.claude/INSTALL_PROFILE"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'mode: installed project' <<<"$KD_OUT"
if grep -q 'DIVERGENCE  stamp' <<<"$KD_OUT"; then echo 'KD11: a stamped project reported' >&2; exit 1; fi
# KD12 A tmp project without the stamp and without the markers: `DIVERGENCE stamp`, naming install.sh.
rm "$SCRATCH/.claude/INSTALL_PROFILE"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -q 'DIVERGENCE  stamp' <<<"$KD_OUT"
kd_blk="$(grep -A1 'DIVERGENCE  stamp' <<<"$KD_OUT")"
grep -q 'install.sh' <<<"$kd_blk"
# KD13 The kit repo with no stamp: mode "kit source", and no `stamp` row.
grep -q 'mode: kit source' <<<"$SOURCE_OUTPUT"
if grep -qE '^  [A-Za-z]+ +stamp ' <<<"$SOURCE_OUTPUT"; then echo 'KD13: the kit repo has a stamp row' >&2; exit 1; fi
# KD14 (ship-audit-surface) server-roots: 02-architecture.md's `Server roots:` line against
# project.json; a deleted Backend section is fine only with no root.
mkdir -p "$SCRATCH/.claude/rules"
KD_ARCH="$SCRATCH/.claude/rules/02-architecture.md"
kd_roots() {
    python3 -I -B "$HOOKS_DIR/project_config.py" defaults | jq --argjson r "$1" '.server_roots = $r' \
        > "$SCRATCH/.claude/project.json"
    python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true
}
printf '# Arch\n\n## Backend (fill or delete)\n\nNone.\nServer roots: none.\n\n## Router\n' > "$KD_ARCH"
grep -Eq 'ok +server-roots' <<<"$(kd_roots '[]')" || { echo 'KD11: none ↔ [] not ok' >&2; exit 1; }
printf '# Arch\n\n## Backend\n\nServer roots: `app`, `alembic`.\n\n## Router\n' > "$KD_ARCH"
grep -Eq 'ok +server-roots' <<<"$(kd_roots '["app","alembic"]')" || { echo 'KD11: app/alembic pair not ok' >&2; exit 1; }
grep -Eq 'DIVERGENCE +server-roots' <<<"$(kd_roots '["supabase"]')" || { echo 'KD11: drift not red' >&2; exit 1; }
printf '# Arch\n\n## Backend\n\nNone.\n\n## Router\n' > "$KD_ARCH"
grep -Eq 'MISSING +server-roots' <<<"$(kd_roots '[]')" || { echo 'KD11: missing line not red' >&2; exit 1; }
printf '# Arch\n\n## Router\n' > "$KD_ARCH"
grep -Eq 'ok +server-roots' <<<"$(kd_roots '[]')" || { echo 'KD11: deleted section with no root not ok' >&2; exit 1; }
grep -Eq 'MISSING +server-roots' <<<"$(kd_roots '["app"]')" || { echo 'KD11: deleted section with roots not red' >&2; exit 1; }
# KD28 (python-red-import) a multi-segment root is compared whole: `backend/app` agrees with
# itself and diverges from `app`.
printf '# Arch\n\n## Backend\n\nServer roots: `backend/app`.\n\n## Router\n' > "$KD_ARCH"
grep -Eq 'ok +server-roots' <<<"$(kd_roots '["backend/app"]')" || { echo 'KD28: backend/app pair not ok' >&2; exit 1; }
printf '# Arch\n\n## Backend\n\nServer roots: `app`.\n\n## Router\n' > "$KD_ARCH"
grep -Eq 'DIVERGENCE +server-roots' <<<"$(kd_roots '["backend/app"]')" || { echo 'KD28: backend/app against app not red' >&2; exit 1; }
# KD29-KD30 (kit-drift-fixes D5) a declared root that is not on disk is reported, even when the rule
# line agrees with it; once the folder exists it is not.
printf '# Arch\n\n## Backend\n\nServer roots: `backend/app`.\n\n## Router\n' > "$KD_ARCH"
KD_OUT="$(kd_roots '["backend/app"]')"
grep -Eq 'MISSING +server-roots' <<<"$KD_OUT" && grep -Fq 'backend/app: not a directory' <<<"$KD_OUT" \
    || { echo 'KD29: a declared root absent on disk is not reported' >&2; exit 1; }
mkdir -p "$SCRATCH/backend/app"
if grep -Fq 'backend/app: not a directory' <<<"$(kd_roots '["backend/app"]')"; then
    echo 'KD30: a present root reported missing' >&2; exit 1
fi
rm -r "$SCRATCH/backend"
rm "$KD_ARCH" "$SCRATCH/.claude/project.json"

# KD31-KD42 (doctor-server-root-coverage) with the FastAPI addon's marker, a git-tracked module_root
# folder under no declared server root is MISSING, at any depth and marker-less; tracked files only,
# segment-bounded, nested segments read as the twin `_split_root` reads them, per-file coverage; no git or a failing git is a skip row, never a
# crash. Failures are collected so the whole block runs (its RED list is read off one run).
KD_FAIL=()
KC_LINE='tracked files under no server root'
KC_MARKER="$SCRATCH/.claude/skills/patterns/FASTAPI-ADDON.md"
mkdir -p "$(dirname "$KC_MARKER")"
printf 'x\n' > "$KC_MARKER"
kc_arch() {
    if [[ -z "$1" ]]; then
        printf '# Arch\n\n## Backend\n\nServer roots: none.\n\n## Router\n' > "$KD_ARCH"
    else
        printf '# Arch\n\n## Backend\n\nServer roots: `%s`.\n\n## Router\n' "$1" > "$KD_ARCH"
    fi
}
kc_track() {
    local f
    for f in "$@"; do
        mkdir -p "$(dirname "$SCRATCH/$f")"
        printf 'x\n' > "$SCRATCH/$f"
        git -C "$SCRATCH" add -- "$f"
    done
}
kc_clean() {
    local d
    git -C "$SCRATCH" rm -q --cached -r --ignore-unmatch -- . >/dev/null
    for d in "$@"; do rm -r "${SCRATCH:?}/$d"; done
}
kc_count() { sed -n 's/^\([0-9][0-9]*\) divergence.*/\1/p' <<<"$1" | head -1; }

kc_arch ''
KC_BASE="$(kc_count "$(kd_roots '[]')")"
KC_BASE="${KC_BASE:-0}"

kc_track services/api/app/main.py services/api/app/routes.py
KD_OUT="$(kd_roots '[]')"
KC_N="$(kc_count "$KD_OUT")"
grep -Eq 'MISSING +server-roots' <<<"$KD_OUT" \
    && [[ "$(grep -cF "services/api/app: $KC_LINE" <<<"$KD_OUT" || true)" -eq 1 ]] \
    && kd_blk="$(grep -F "services/api/app: $KC_LINE" <<<"$KD_OUT")" \
    && grep -Fq 'add it to server_roots in .claude/project.json' <<<"$kd_blk" \
    && [[ "${KC_N:-0}" -eq $((KC_BASE + 1)) ]] \
    || KD_FAIL+=(KD31)
kc_clean services

kc_track backend/app/routes.py
grep -Fq "backend/app: $KC_LINE" <<<"$(kd_roots '[]')" || KD_FAIL+=(KD32)

kc_arch backend/app
KD_OUT="$(kd_roots '["backend/app"]')"
grep -Eq 'ok +server-roots' <<<"$KD_OUT" && ! grep -Fq "$KC_LINE" <<<"$KD_OUT" || KD_FAIL+=(KD33)
kc_arch backend
grep -Fq "$KC_LINE" <<<"$(kd_roots '["backend"]')" && KD_FAIL+=(KD34)
kc_clean backend

kc_arch ''
rm "$KC_MARKER"
kc_track services/api/app/main.py
grep -Fq "$KC_LINE" <<<"$(kd_roots '[]')" && KD_FAIL+=(KD35)
printf 'x\n' > "$KC_MARKER"
kc_clean services

mkdir -p "$SCRATCH/services/api/app"
printf 'x\n' > "$SCRATCH/services/api/app/main.py"
grep -Fq "$KC_LINE" <<<"$(kd_roots '[]')" && KD_FAIL+=(KD36)
kc_clean services

kc_track webapp/x.py apps/y.py app.py myapp/z.py src/app_x/w.py
grep -Fq "$KC_LINE" <<<"$(kd_roots '[]')" && KD_FAIL+=(KD37)
kc_clean webapp apps app.py myapp src

kc_track svc/src_app/a.py svc/app/b.py
python3 -I -B "$HOOKS_DIR/project_config.py" defaults \
    | jq '.server_roots = [] | .fastapi.module_root = "src_app"' > "$SCRATCH/.claude/project.json"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -Fq "svc/src_app: $KC_LINE" <<<"$KD_OUT" && ! grep -Fq "svc/app: $KC_LINE" <<<"$KD_OUT" \
    || KD_FAIL+=(KD38)
kc_clean svc

kc_arch backend/ap
kc_track backend/app/routes.py
grep -Fq "backend/app: $KC_LINE" <<<"$(kd_roots '["backend/ap"]')" || KD_FAIL+=(KD39)
kc_clean backend

kc_arch backend/app/api
kc_track backend/app/api/r.py backend/app/models.py
grep -Fq "backend/app: $KC_LINE" <<<"$(kd_roots '["backend/app/api"]')" || KD_FAIL+=(KD40a)
kc_clean backend
kc_track backend/app/api/r.py
grep -Fq "$KC_LINE" <<<"$(kd_roots '["backend/app/api"]')" && KD_FAIL+=(KD40b)
kc_clean backend

kc_arch ''
kc_track backend/app/app/x.py
KD_OUT="$(kd_roots '[]')"
grep -Fq "backend/app: $KC_LINE" <<<"$KD_OUT" && ! grep -Fq "backend/app/app: $KC_LINE" <<<"$KD_OUT" \
    || KD_FAIL+=(KD42)
kc_clean backend

kc_track x/app/y/app/c.py
KD_OUT="$(kd_roots '[]')"
grep -Fq "x/app/y/app: $KC_LINE" <<<"$KD_OUT" && ! grep -Fq "x/app: $KC_LINE" <<<"$KD_OUT" \
    || KD_FAIL+=(KD43)
kc_clean x

kc_arch backend/app
kc_track backend/app/routes.py frontend/src/app/store.ts android/app/build.gradle
KD_OUT="$(kd_roots '["backend/app"]')"
grep -Eq 'ok +server-roots' <<<"$KD_OUT" && ! grep -Fq "$KC_LINE" <<<"$KD_OUT" || KD_FAIL+=(KD44)
kc_clean backend frontend android

kc_arch ''
KC_LATIN="$(printf 'latin/app/caf\351.py')"
mkdir -p "$SCRATCH/latin/app"
if { printf 'x\n' > "$SCRATCH/$KC_LATIN"; } 2>/dev/null && git -C "$SCRATCH" add -- "$KC_LATIN" 2>/dev/null; then
    KD_OUT="$(kd_roots '[]' 2>&1)"
    ! grep -q Traceback <<<"$KD_OUT" \
        && grep -Fq "latin/app: $KC_LINE" <<<"$KD_OUT" \
        && grep -Eq 'divergence\(s\)|No divergence\.' <<<"$KD_OUT" \
        || KD_FAIL+=(KD45)
else
    echo 'KD45 skipped: this filesystem refuses non-UTF-8 names' >&2
fi
kc_clean latin || true
rm "$KC_MARKER" "$KD_ARCH" "$SCRATCH/.claude/project.json"

# KD46-KD47 (ask-journal-git-false-positive): the health check counts hook asks beside hook denies,
# and a journal of asks alone is a recognised event.
KH_LOG="$SCRATCH/.claude/.kit-health.jsonl"
printf '%s\n' \
    '{"ts":"2026-12-01T10:00:00Z","source":"hook:protect-files","event":"ask","reason":"a","file":""}' \
    '{"ts":"2026-12-01T10:01:00Z","source":"hook:protect-files","event":"ask","reason":"b","file":""}' \
    '{"ts":"2026-12-01T10:02:00Z","source":"hook:enforce-git-workflow","event":"ask","reason":"c","file":""}' \
    '{"ts":"2026-12-01T10:03:00Z","source":"hook:protect-files","event":"deny","reason":"d","file":""}' \
    > "$KH_LOG"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -Fq 'hook asking most often: protect-files (2x)' <<<"$KD_OUT" \
    && grep -Fq 'protect-files: 2 ask(s)' <<<"$KD_OUT" \
    && grep -Fq 'enforce-git-workflow: 1 ask(s)' <<<"$KD_OUT" \
    && grep -Fq 'hook refusing most often: protect-files (1x)' <<<"$KD_OUT" \
    || KD_FAIL+=(KD46)
printf '%s\n' \
    '{"ts":"2026-12-01T10:00:00Z","source":"hook:protect-files","event":"ask","reason":"a","file":""}' \
    '{"ts":"2026-12-01T10:01:00Z","source":"hook:enforce-git-workflow","event":"ask","reason":"b","file":""}' \
    > "$KH_LOG"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
grep -Fq 'records no recognised event yet' <<<"$KD_OUT" && KD_FAIL+=(KD47)
rm "$KH_LOG"

# KD48-KD54 (trial-false-signals): a tracked app folder (`<folder>/package.json` and code in `<folder>/src`)
# that `app_roots` does not declare is an INFO row naming it. kf_doctor <app_roots> <server_roots> sets
# KD_OUT and KD_RC.
KF_LINE='under no declared app root'
kf_doctor() {
    python3 -I -B "$HOOKS_DIR/project_config.py" defaults \
        | jq --argjson a "$1" --argjson s "$2" '.app_roots = $a | .server_roots = $s' > "$SCRATCH/.claude/project.json"
    KD_RC=0
    KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" 2>&1)" || KD_RC=$?
}
kf_row() { grep -Eq "^ *$1 +project-config" <<<"$KD_OUT"; }

kf_doctor '[]' '[]'
KF_N="$(kc_count "$KD_OUT")"
kc_track frontend/package.json frontend/src/a.ts
kf_doctor '[]' '[]'
kf_row INFO && ! kf_row ok && grep -F "frontend: " <<<"$KD_OUT" | grep -F "$KF_LINE" | grep -F app_roots >/dev/null \
    || KD_FAIL+=(KD48)
[[ "$(kc_count "$KD_OUT")" == "$KF_N" ]] || KD_FAIL+=(KD54)
kf_doctor '["frontend"]' '[]'
kf_row ok && ! grep -Fq "$KF_LINE" <<<"$KD_OUT" || KD_FAIL+=(KD50)
kc_track admin/package.json admin/src/pages/b.tsx
kf_doctor '["frontend"]' '[]'
kf_row INFO && grep -Fq "admin: " <<<"$KD_OUT" && ! grep -F "$KF_LINE" <<<"$KD_OUT" | grep -F 'frontend: ' >/dev/null \
    || KD_FAIL+=(KD51)
kc_clean frontend admin

kc_track package.json src/a.ts src/features/src/b.ts
kf_doctor '[]' '[]'
kf_row ok && ! grep -Fq "$KF_LINE" <<<"$KD_OUT" || KD_FAIL+=(KD49)
kc_clean package.json src

kc_track server/package.json server/src/a.ts api/package.json api/src/b.ts
mkdir -p "$SCRATCH/server/src"
kf_doctor '[]' '["server/src","api"]'
kf_row ok && ! grep -Fq "$KF_LINE" <<<"$KD_OUT" || KD_FAIL+=(KD52)
kc_clean server api

kc_track lib/src/a.ts docsite/package.json docsite/src/a.md
kf_doctor '[]' '[]'
kf_row ok && ! grep -Fq "$KF_LINE" <<<"$KD_OUT" || KD_FAIL+=(KD53)
kc_clean lib docsite
rm "$SCRATCH/.claude/project.json"

KD41_DIR="$(mktemp -d /var/tmp/kd41.XXXXXX)"
trap 'rm -r "$SCRATCH" "$KD41_DIR"' EXIT
mkdir -p "$KD41_DIR/.claude/hooks" "$KD41_DIR/.claude/rules" "$KD41_DIR/.claude/skills/patterns" \
    "$KD41_DIR/app" "$KD41_DIR/bin"
cp "$HOOKS_DIR/kit-doctor.py" "$HOOKS_DIR/project_config.py" "$KD41_DIR/.claude/hooks/"
printf 'x\n' > "$KD41_DIR/.claude/skills/patterns/FASTAPI-ADDON.md"
python3 -I -B "$HOOKS_DIR/project_config.py" defaults | jq '.server_roots = []' > "$KD41_DIR/.claude/project.json"
printf '# Arch\n\n## Router\n' > "$KD41_DIR/.claude/rules/02-architecture.md"
printf 'x\n' > "$KD41_DIR/app/main.py"
ln -s "$(python3 -I -c 'import sys; print(sys.executable)')" "$KD41_DIR/bin/python3"
KD_OUT="$(env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE \
    python3 "$KD41_DIR/.claude/hooks/kit-doctor.py" 2>&1 || true)"
grep -Eq 'skip +server-roots +app folders not checked: not a git repository' <<<"$KD_OUT" \
    && grep -Eq 'ok +server-roots +no Backend section, no server root' <<<"$KD_OUT" \
    && ! grep -q Traceback <<<"$KD_OUT" \
    || KD_FAIL+=(KD41)
KD_OUT="$(env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE PATH="$KD41_DIR/bin" \
    python3 "$KD41_DIR/.claude/hooks/kit-doctor.py" 2>&1 || true)"
grep -Eq 'skip +server-roots +app folders not checked: git missing' <<<"$KD_OUT" \
    && grep -Eq 'ok +server-roots +no Backend section, no server root' <<<"$KD_OUT" \
    && ! grep -q Traceback <<<"$KD_OUT" \
    || KD_FAIL+=(KD41b)

(( ${#KD_FAIL[@]} == 0 )) || { echo "KD block failed: ${KD_FAIL[*]}" >&2; exit 1; }

# kp_tree <dir> <installed|source>: a tmp root holding the kit's own copies of the prompts the
# twins read; `installed` adds the stamp, `source` the kit markers (install.sh + addons/).
KIT="$(cd "$HOOKS_DIR/../.." && pwd)"
kp_tree() {
    local dir="$1" f
    for f in skills/templates/feature.md skills/templates/fixtures.md skills/patterns/react-query.md \
             skills/templates/tooling-config.md commands/audit/mutation.md agents/github.md rules/05-testing.md; do
        mkdir -p "$(dirname "$dir/.claude/$f")"
        cp "$KIT/.claude/$f" "$dir/.claude/$f"
    done
    if [[ "$2" == installed ]]; then
        printf 'core\n' > "$dir/.claude/INSTALL_PROFILE"
    else
        printf 'x\n' > "$dir/install.sh"; mkdir -p "$dir/addons"
    fi
}
# KD17 (kit-prompts 4b) installed: project values that differ from the kit's prompt defaults
# are no divergence; the prompt-side twins are skipped there.
KP="$SCRATCH/kp17"
kp_tree "$KP" installed
python3 -I -B "$HOOKS_DIR/project_config.py" defaults \
    | jq '.protected_branches = ["develop"] | .data_client.module = "lib/api" | .data_client.own_path = "lib/api.ts"' \
    > "$KP/.claude/project.json"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
if grep -Eq 'DIVERGENCE +(protected-branches|client-copies|tdd-layers)' <<<"$KD_OUT"; then
    echo 'KD17: an installed project diverges from a kit prompt default' >&2; exit 1
fi
grep -Eq 'skip +client-copies' <<<"$KD_OUT" || { echo 'KD17: client-copies not skipped' >&2; exit 1; }
grep -Eq 'skip +tdd-layers' <<<"$KD_OUT" || { echo 'KD17: tdd-layers not skipped' >&2; exit 1; }
# KD20 (kit-prompts 4b) kit source: lib/api in fixtures.md still diverges from lib/client.
KP="$SCRATCH/kp20"
kp_tree "$KP" source
python3 -I -B "$HOOKS_DIR/project_config.py" defaults > "$KP/.claude/project.json"
sed 's#@/lib/client#@/lib/api#' "$KIT/.claude/skills/templates/fixtures.md" > "$KP/.claude/skills/templates/fixtures.md"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
grep -q 'DIVERGENCE  client-copies' <<<"$KD_OUT" || { echo 'KD20: kit-source client-copies lost' >&2; exit 1; }
# KD21 (kit-prompts 4b) installed: 05-testing.md with lib/api.ts and a floor of 80, beside the
# kit tooling-config.md, is no divergence on coverage-holes nor coverage-floor.
KP="$SCRATCH/kp21"
kp_tree "$KP" installed
python3 -I -B "$HOOKS_DIR/project_config.py" defaults > "$KP/.claude/project.json"
sed -e 's#`lib/client\.ts`#`lib/api.ts`#' -e 's#lines 90 / functions 90 / branches 85#lines 80 / functions 80 / branches 80#' \
    "$KIT/.claude/rules/05-testing.md" > "$KP/.claude/rules/05-testing.md"
grep -q 'lib/api.ts' "$KP/.claude/rules/05-testing.md" || { echo 'KD21: fixture did not change' >&2; exit 1; }
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
if grep -Eq 'DIVERGENCE +coverage-(holes|floor)' <<<"$KD_OUT"; then
    echo 'KD21: an installed 05-testing.md diverges from the kit tooling-config' >&2; exit 1
fi
grep -Eq 'skip +coverage-holes' <<<"$KD_OUT" || { echo 'KD21: coverage-holes not skipped' >&2; exit 1; }
grep -Eq 'skip +coverage-floor' <<<"$KD_OUT" || { echo 'KD21: coverage-floor not skipped' >&2; exit 1; }

# KD15 (kit-prompts step 7) kit source: a FILL marker in a prompt is a divergence; the real kit has none.
KP="$SCRATCH/kp15"
kp_tree "$KP" source
python3 -I -B "$HOOKS_DIR/project_config.py" defaults > "$KP/.claude/project.json"
printf -- '---\nname: x\n---\n<!-- FILL: a value -->\n' > "$KP/.claude/agents/x.md"
set +e
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP")"; KD_RC=$?
set -e
grep -q 'DIVERGENCE  prompt-fill' <<<"$KD_OUT" || { echo 'KD15: no prompt-fill divergence' >&2; exit 1; }
[[ "$KD_RC" -eq 1 ]] || { echo "KD15: exit $KD_RC" >&2; exit 1; }
grep -q 'ok          prompt-fill' <<<"$SOURCE_OUTPUT" || { echo 'KD15: the real kit is not ok on prompt-fill' >&2; exit 1; }
# KD16 installed: an overlay section still holding its FILL note is a FILL row naming it; filled, it is gone.
KP="$SCRATCH/kp16"
kp_tree "$KP" installed
python3 -I -B "$HOOKS_DIR/project_config.py" defaults > "$KP/.claude/project.json"
mkdir -p "$KP/.claude/overlays/commands/loop"
printf '## deploy\n\n<!-- FILL: the deploy commands -->\n' > "$KP/.claude/overlays/commands/loop/ship.md"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
kd_blk="$(grep -A30 'FILL        fill-markers' <<<"$KD_OUT")" && grep -Fq '.claude/overlays/commands/loop/ship.md' <<<"$kd_blk" \
    || { echo 'KD16: the unfilled overlay is not listed' >&2; exit 1; }
printf '## deploy\n\npnpm deploy\n' > "$KP/.claude/overlays/commands/loop/ship.md"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
grep -Fq '.claude/overlays/commands/loop/ship.md' <<<"$KD_OUT" && { echo 'KD16: a filled overlay is listed' >&2; exit 1; }
# KD18 installed: no manifest → MISSING naming install.sh; every entry present → ok; a gone entry → MISSING naming it.
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
kd_blk="$(grep -A1 'MISSING     kit-manifest' <<<"$KD_OUT")" && grep -q 'install.sh' <<<"$kd_blk" || { echo 'KD18: absent manifest not reported' >&2; exit 1; }
printf '%s\n' .claude/agents/github.md .claude/commands/audit/mutation.md > "$KP/.claude/kit-manifest"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
grep -q 'ok          kit-manifest' <<<"$KD_OUT" || { echo 'KD18: full manifest not ok' >&2; exit 1; }
printf '%s\n' .claude/agents/github.md .claude/agents/gone.md > "$KP/.claude/kit-manifest"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
grep -q 'MISSING     kit-manifest' <<<"$KD_OUT" && grep -Fq '.claude/agents/gone.md' <<<"$KD_OUT" \
    || { echo 'KD18: a gone entry not reported' >&2; exit 1; }
# KD19 kit source: no kit-manifest row.
if grep -qE '^  [A-Za-z]+ +kit-manifest ' <<<"$SOURCE_OUTPUT"; then echo 'KD19: kit source has a kit-manifest row' >&2; exit 1; fi
# KD22 installed: 7 shared_dirs, stated alike in 02-architecture.md and CLAUDE.md → no count row, no divergence.
KP="$SCRATCH/kp22"
kp_tree "$KP" installed
python3 -I -B "$HOOKS_DIR/project_config.py" defaults \
    | jq '.data_client.shared_dirs = ["components/","hooks/","lib/","types/","stores/","config/","utils/"]' \
    > "$KP/.claude/project.json"
printf '**Forbidden:** `src/components/*`, `src/hooks/*`, `src/lib/*`, `src/types/*`, `src/stores/*`,\n`src/config/*`, `src/utils/*` → `features/*`.\n' \
    > "$KP/.claude/rules/02-architecture.md"
printf 'shared leaf code (`components/`, `hooks/`, `lib/`, `types/`, `stores/`, `config/`, `utils/`) never imports a feature\n' \
    > "$KP/CLAUDE.md"
mkdir -p "$KP/.claude/guides/review"
cp "$KIT/.claude/guides/review/correctness.md" "$KP/.claude/guides/review/correctness.md"
KD_OUT="$(python3 "$HOOKS_DIR/kit-doctor.py" "$KP" || true)"
grep -q 'shared-dirs (count)' <<<"$KD_OUT" && { echo 'KD22: a shared-dirs count row' >&2; exit 1; }
grep -Eq '(DIVERGENCE|MISSING) +shared-dirs' <<<"$KD_OUT" && { echo 'KD22: a shared-dirs divergence' >&2; exit 1; }
# KD23 the kit source names overlays, recipes and the manifest with no MISSING; a fresh install is clean.
if kd_blk="$(grep -A40 'MISSING     shipped-paths' <<<"$SOURCE_OUTPUT")" && grep -Eq '\.claude/(overlays|recipes|kit-manifest)' <<<"$kd_blk"; then
    echo 'KD23: kit source reports an overlay, recipe or manifest path missing' >&2; exit 1
fi
KP="$SCRATCH/kp23"
mkdir -p "$KP"
"$KIT/install.sh" "$KP" --no-ci >/dev/null 2>&1
[[ ! -e "$KP/.claude/recipes" ]] || { echo 'KD23: the install created .claude/recipes' >&2; exit 1; }
kd_doc="$(python3 "$KP/.claude/hooks/kit-doctor.py")" && grep -Fq 'No divergence.' <<<"$kd_doc" || { echo 'KD23: a fresh install diverges' >&2; exit 1; }
# LL10 (lean-loop-prompts) on that clean install, each guides/loop/ file a prompt names is reported once it is gone.
for ll_g in auto small fork closing no-remote ui-review frozen-cases codex; do
    mv "$KP/.claude/guides/loop/$ll_g.md" "$SCRATCH/ll10.md"
    kd_doc="$(python3 "$KP/.claude/hooks/kit-doctor.py" || true)"
    kd_blk="$(grep -A12 -E 'MISSING +shipped-paths' <<<"$kd_doc" || true)"
    grep -Fq "guides/loop/$ll_g.md" <<<"$kd_blk" || { echo "LL10: a missing guides/loop/$ll_g.md is not reported" >&2; exit 1; }
    mv "$SCRATCH/ll10.md" "$KP/.claude/guides/loop/$ll_g.md"
done
# KD27 (auto-mode) arbiter.md, `model: inherit`, no `effort:`, named in the inherit row: no agent finding
# on the kit source; the same agent with `effort: high` → an agent-efforts finding naming it.
for k in agent-models agent-efforts agent-refs; do
    if kd_blk="$(grep -A6 "DIVERGENCE  $k\|MISSING     $k" <<<"$SOURCE_OUTPUT")" && grep -q arbiter <<<"$kd_blk"; then
        echo "KD27: $k reports arbiter on the kit source" >&2; exit 1
    fi
done
mkdir -p "$SCRATCH/.claude/agents"
printf '| Tier | For | Effort | Agents |\n| --- | --- | --- | --- |\n| `inherit` | gates | set at the call | `reviewer`, `arbiter` |\n' \
    > "$SCRATCH/.claude/guides/11-token-budget.md"
printf -- '---\nname: reviewer\nmodel: inherit\n---\n' > "$SCRATCH/.claude/agents/reviewer.md"
printf -- '---\nname: arbiter\nmodel: inherit\neffort: high\n---\n' > "$SCRATCH/.claude/agents/arbiter.md"
KD_OUT="$(python3 "$SCRATCH/.claude/hooks/kit-doctor.py" || true)"
kd_blk="$(grep -A3 'DIVERGENCE  agent-efforts' <<<"$KD_OUT")" && grep -q arbiter <<<"$kd_blk" || { echo 'KD27: effort: high on arbiter not reported' >&2; exit 1; }
rm -r "$SCRATCH/.claude/agents" "$SCRATCH/.claude/guides/11-token-budget.md"

echo 'kit-doctor version fixtures: green.'
