#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRATCH="$(mktemp -d)"
trap 'rm -r "$SCRATCH"' EXIT
# No install below reaches a terminal question (lefthook, remote, CD) when the
# suite itself runs from a terminal; the tty cases get theirs from `script`.
# The doctor runs offline: no `gh` call from the suite.
exec </dev/null
export CWK_DOCTOR_OFFLINE=1
TARGET="$SCRATCH/target"
mkdir -p "$TARGET"

"$ROOT/install.sh" "$TARGET" --no-ci >/dev/null 2>&1
BEFORE="$(jq '[.hooks[][]?.hooks[]?] | length' "$TARGET/.claude/settings.json")"
grep -Fxq core "$TARGET/.claude/INSTALL_PROFILE"
jq -e '[.hooks[][]?.hooks[]?.command] | all(
    contains("no-any-type.sh") or
    contains("no-forbidden-icons.sh") or
    contains("enforce-architecture.py") or
    contains("tdd-") or
    contains("eslint-") or
    contains("format-on-save.sh") | not
)' "$TARGET/.claude/settings.json" >/dev/null
in_doc="$(python3 "$TARGET/.claude/hooks/kit-doctor.py")"
grep -Fq 'No divergence.' <<<"$in_doc"
jq -e '[.hooks.SessionStart[]? | select(.matcher == "clear") | .hooks[].command] | any(endswith("next-feature-on-clear.py"))' "$TARGET/.claude/settings.json" >/dev/null
for script in "$TARGET"/.claude/scripts/*.sh; do
    [[ -x "$script" ]]
done

# A second install re-merges the selected layer into active settings.
"$ROOT/install.sh" "$TARGET" --no-ci >/dev/null 2>&1
[[ ! -e "$TARGET/.claude/settings.json.new" ]]
AFTER="$(jq '[.hooks[][]?.hooks[]?] | length' "$TARGET/.claude/settings.json")"
[[ "$BEFORE" -eq "$AFTER" ]]

# A user-owned key survives another reinstall; hook groups have no duplicates.
jq '.userFixture = true' "$TARGET/.claude/settings.json" >"$SCRATCH/settings.json"
cp "$SCRATCH/settings.json" "$TARGET/.claude/settings.json"
"$ROOT/install.sh" "$TARGET" --no-ci >/dev/null 2>&1
jq -e '.userFixture == true' "$TARGET/.claude/settings.json" >/dev/null
jq -e '[.hooks[][]?.hooks? | map(.command) as $commands | select(($commands | length) != ($commands | unique | length))] | length == 0' \
    "$TARGET/.claude/settings.json" >/dev/null

# React/TS is opt-in and brings every front guardrail back.
REACT_TARGET="$SCRATCH/react-target"
mkdir -p "$REACT_TARGET"
"$ROOT/install.sh" "$REACT_TARGET" --react-ts --no-ci >/dev/null 2>&1
grep -Fxq react-ts "$REACT_TARGET/.claude/INSTALL_PROFILE"
for hook in no-any-type.sh no-forbidden-icons.sh enforce-architecture.py \
            tdd-freeze-tests.sh tdd-require-red.sh tdd-prove-red.sh \
            eslint-check.sh eslint-batch.sh format-on-save.sh; do
    jq -e --arg hook "$hook" '[.hooks[][]?.hooks[]?.command] | any(endswith($hook))' \
        "$REACT_TARGET/.claude/settings.json" >/dev/null
done

# FastAPI is cumulative directly on core and its six hooks stay idempotent.
PY_TARGET="$SCRATCH/python-target"
mkdir -p "$PY_TARGET"
"$ROOT/install.sh" "$PY_TARGET" --fastapi --no-ci >/dev/null 2>&1
for hook in no-any-type-py.py enforce-backend-layers.py tdd-require-red-py.py \
            tdd-freeze-tests-py.py ruff-on-save.sh tdd-prove-red-py.py; do
    jq -e --arg hook "$hook" '[.hooks[][]?.hooks[]?.command] | any(endswith($hook))' \
        "$PY_TARGET/.claude/settings.json" >/dev/null
done
PY_COUNT="$(jq '[.hooks[][]?.hooks[]?.command | select(endswith("-py.py") or endswith("ruff-on-save.sh") or endswith("enforce-backend-layers.py") or endswith("no-any-type-py.py"))] | length' "$PY_TARGET/.claude/settings.json")"
"$ROOT/install.sh" "$PY_TARGET" --fastapi --no-ci >/dev/null 2>&1
[[ "$PY_COUNT" -eq "$(jq '[.hooks[][]?.hooks[]?.command | select(endswith("-py.py") or endswith("ruff-on-save.sh") or endswith("enforce-backend-layers.py") or endswith("no-any-type-py.py"))] | length' "$PY_TARGET/.claude/settings.json")" ]]

# The backend gates are allowlisted, or /loop:ship prompts on each of them and a
# reflex "no" drops one silently. Merged, never duplicated by a second install.
for gate in 'Bash(python -m pytest *)' 'Bash(uv run pytest *)' 'Bash(mypy *)' \
            'Bash(ruff check .)' 'Bash(uv audit *)' 'Bash(pyright *)'; do
    jq -e --arg gate "$gate" '.permissions.allow | index($gate)' "$PY_TARGET/.claude/settings.json" >/dev/null
done
jq -e '.permissions.allow | length == (unique | length)' "$PY_TARGET/.claude/settings.json" >/dev/null
if jq -e '.permissions.allow | index("Bash(ruff check *)")' "$PY_TARGET/.claude/settings.json" >/dev/null; then exit 1; fi

# A fresh Supabase install declares lib/supabase and rewrites its template copies,
# or /kit:doctor reports the installer's own divergence on day one.
SB_TARGET="$SCRATCH/supabase-target"
mkdir -p "$SB_TARGET"
"$ROOT/install.sh" "$SB_TARGET" --supabase --no-ci >/dev/null 2>&1
SB_DOCTOR="$(python3 "$SB_TARGET/.claude/hooks/kit-doctor.py" || true)"
grep -q 'skip        client-copies' <<<"$SB_DOCTOR"
grep -q 'skip        coverage-holes' <<<"$SB_DOCTOR"
# IN54 (kit-prompts step 7) a fresh --supabase install leaves the kit templates as the kit ships them;
# the data client lives in project.json and its 05-testing.md twin.
for f in skills/templates/feature.md skills/patterns/react-query.md skills/templates/fixtures.md \
         skills/templates/tooling-config.md; do
    cmp -s "$SB_TARGET/.claude/$f" "$ROOT/.claude/$f" || { echo "IN54: $f rewritten by the install" >&2; exit 1; }
done
jq -e '.data_client.module == "lib/supabase"' "$SB_TARGET/.claude/project.json" >/dev/null
grep -Fq 'lib/supabase.ts' "$SB_TARGET/.claude/rules/05-testing.md"

# The handoff is ignored on a fresh install and added to an older kit's block.
grep -qxF 'docs/work/*/handoff.md' "$PY_TARGET/.gitignore"
sed -i '/^docs\/work\/\*\/handoff.md$/d; /^\.claude\/\.restart-ready$/d' "$PY_TARGET/.gitignore"
"$ROOT/install.sh" "$PY_TARGET" --fastapi --no-ci >/dev/null 2>&1
grep -qxF 'docs/work/*/handoff.md' "$PY_TARGET/.gitignore"
[[ "$(grep -cxF '.claude/.restart-ready' "$PY_TARGET/.gitignore")" -eq 1 ]]

# The kit's runtime files are ignored on a fresh install, and back-filled into an
# older kit's block (a worktree's scope check would otherwise see them as drift).
for ignored in .claude/.kit-health.jsonl .claude/settings.local.json __pycache__/ .ruff_cache/ .pr-shots/ 'docs/work/*/pr-body.md'; do
    grep -qxF "$ignored" "$PY_TARGET/.gitignore"
done
# pr-screenshots AC6: no allow for the pr-assets script, a push or a gh pr call.
for pr_allow in kit-pr-assets 'Bash(git push' 'Bash(gh pr'; do
    if jq -e --arg a "$pr_allow" '[.permissions.allow[]? | select(contains($a))] | length > 0' \
        "$PY_TARGET/.claude/settings.json" >/dev/null; then exit 1; fi
done
sed -i '/^\.claude\/\.kit-health\.jsonl$/d; /^\.ruff_cache\/$/d; /^\.pr-shots\/$/d; /^docs\/work\/\*\/pr-body.md$/d' "$PY_TARGET/.gitignore"
"$ROOT/install.sh" "$PY_TARGET" --fastapi --no-ci >/dev/null 2>&1
for ignored in .claude/.kit-health.jsonl .ruff_cache/ .pr-shots/ 'docs/work/*/pr-body.md'; do
    [[ "$(grep -cxF "$ignored" "$PY_TARGET/.gitignore")" -eq 1 ]]
done

# IN65 Codex's last message (codex-handoff.sh) is ignored once on a fresh install and in the kit repo.
CODEX_TARGET="$SCRATCH/codex-target"
mkdir -p "$CODEX_TARGET"
"$ROOT/install.sh" "$CODEX_TARGET" --no-ci >/dev/null 2>&1
[[ "$(grep -cxF 'docs/work/*/codex-last-message.txt' "$CODEX_TARGET/.gitignore")" -eq 1 ]] \
    || { echo "IN65: fresh install does not ignore docs/work/*/codex-last-message.txt once" >&2; exit 1; }
git -C "$ROOT" check-ignore -q docs/work/x/codex-last-message.txt \
    || { echo "IN65: the kit repo does not ignore docs/work/x/codex-last-message.txt" >&2; exit 1; }
# IN66 an older block without that line gets it back-filled once on reinstall, not twice.
sed -i '/^docs\/work\/\*\/codex-last-message\.txt$/d' "$CODEX_TARGET/.gitignore"
"$ROOT/install.sh" "$CODEX_TARGET" --no-ci >/dev/null 2>&1
"$ROOT/install.sh" "$CODEX_TARGET" --no-ci >/dev/null 2>&1
[[ "$(grep -cxF 'docs/work/*/codex-last-message.txt' "$CODEX_TARGET/.gitignore")" -eq 1 ]] \
    || { echo "IN66: the top-up does not back-fill codex-last-message.txt exactly once" >&2; exit 1; }

# IW1-IW2 (agent-ia-trial-fixes item 2) a target whose .gitignore ignores .claude/ itself is warned that loop
# worktrees would hold no kit, and its line is left as the project wrote it; .claude/worktrees/ alone is quiet.
for spelling in '.claude/' '.claude' '/.claude' '/.claude/'; do
    IW_TARGET="$SCRATCH/iw-target"
    mkdir -p "$IW_TARGET"
    printf 'node_modules/\n%s\n' "$spelling" >"$IW_TARGET/.gitignore"
    IW_OUT="$("$ROOT/install.sh" "$IW_TARGET" --no-ci 2>&1)"
    grep -Fq 'ignore .claude/ lui-même' <<<"$IW_OUT" \
        || { echo "IW1: no warning for '$spelling' in .gitignore" >&2; exit 1; }
    grep -qxF -- "$spelling" "$IW_TARGET/.gitignore" || { echo "IW1: '$spelling' rewritten by the install" >&2; exit 1; }
    # IW3 (local-kit-tracks): the warning names the supported kit-local fork.
    grep -Fq 'kit-track.py fork' <<<"$IW_OUT" || { echo "IW3: warning for '$spelling' does not name kit-track.py fork" >&2; exit 1; }
    rm -r "$IW_TARGET"
done
IW_TARGET="$SCRATCH/iw-quiet"
mkdir -p "$IW_TARGET"
printf '.claude/worktrees/\n' >"$IW_TARGET/.gitignore"
IW_OUT="$("$ROOT/install.sh" "$IW_TARGET" --no-ci 2>&1)"
if grep -Fq 'ignore .claude/ lui-même' <<<"$IW_OUT"; then echo 'IW2: warned on .claude/worktrees/ alone' >&2; exit 1; fi
# IW4-IW6 (kit-drift-fixes D12): the glob spellings ignore the kit as well and are warned the same way.
for spelling in '.claude/*' '/.claude/**' '**/.claude/'; do
    IW_TARGET="$SCRATCH/iw-glob"
    mkdir -p "$IW_TARGET"
    printf 'node_modules/\n%s\n' "$spelling" >"$IW_TARGET/.gitignore"
    IW_OUT="$("$ROOT/install.sh" "$IW_TARGET" --no-ci 2>&1)"
    grep -Fq 'ignore .claude/ lui-même' <<<"$IW_OUT" \
        || { echo "IW4: no warning for '$spelling' in .gitignore" >&2; exit 1; }
    rm -r "$IW_TARGET"
done

# I1 key and credential files are ignored on a fresh install, counted in the
# closing line, and back-filled once into an older kit's block.
KEY_TARGET="$SCRATCH/key-target"
mkdir -p "$KEY_TARGET"
KEY_OUT="$("$ROOT/install.sh" "$KEY_TARGET" --no-ci 2>&1)"
grep -Fq '29 chemins' <<<"$KEY_OUT"
for ignored in '*.pem' '*.key' 'credentials.*'; do
    [[ "$(grep -cxF "$ignored" "$KEY_TARGET/.gitignore")" -eq 1 ]]
done
sed -i '/^\*\.pem$/d; /^\*\.key$/d; /^credentials\.\*$/d' "$KEY_TARGET/.gitignore"
"$ROOT/install.sh" "$KEY_TARGET" --no-ci >/dev/null 2>&1
for ignored in '*.pem' '*.key' 'credentials.*'; do
    [[ "$(grep -cxF "$ignored" "$KEY_TARGET/.gitignore")" -eq 1 ]]
done

# I2 hold-back: the narrow permissions (P1) reach a target only when its guard
# hooks carry the current guard api; a target's own settings are never removed.
p1_fresh() {
    mkdir -p "$1"
    "$ROOT/install.sh" "$1" --no-ci >/dev/null 2>&1
}
p1_strip() {
    jq 'del(.permissions.defaultMode) | .permissions.allow -= ["Bash(git add *)"]' \
        "$1/.claude/settings.json" >"$SCRATCH/strip.json"
    cp "$SCRATCH/strip.json" "$1/.claude/settings.json"
}
p1_present() {
    jq -e '.permissions.defaultMode == "acceptEdits" and (.permissions.allow | index("Bash(git add *)"))' \
        "$1/.claude/settings.json" >/dev/null
}
p1_absent() {
    jq -e '(.permissions | has("defaultMode") | not) and (.permissions.allow | index("Bash(git add *)") | not)' \
        "$1/.claude/settings.json" >/dev/null
}
p1_rerun() {
    "$ROOT/install.sh" "$1" --no-ci 2>&1
}

# (c) a fresh install carries P1 and keeps it on a re-run.
HC="$SCRATCH/hold-c"
p1_fresh "$HC"
p1_present "$HC"
p1_rerun "$HC" >/dev/null
p1_present "$HC"

# (d) a target's own edits never hold P1 back, and survive.
HD="$SCRATCH/hold-d"
p1_fresh "$HD"
jq '.protected_dirs += ["docs"] | .protected_branches += ["release"]' "$HD/.claude/project.json" >"$HD/pj.tmp"
mv "$HD/pj.tmp" "$HD/.claude/project.json"
p1_strip "$HD"
HD_OUT="$(p1_rerun "$HD")"
p1_present "$HD"
if grep -Fq 'P1 held back' <<<"$HD_OUT"; then exit 1; fi
jq -e '(.protected_dirs | index("docs")) and (.protected_branches | index("release"))' "$HD/.claude/project.json" >/dev/null
PY_OUT="$("$ROOT/install.sh" "$PY_TARGET" --fastapi --no-ci 2>&1)"
if grep -Fq 'P1 held back' <<<"$PY_OUT"; then exit 1; fi

# (DA1) a target's own permissions.deny keeps its entries, first, and gains the
# kit's missing ones in the kit's order, so `Read(!.env.example)` still follows
# `Read(.env.*)`. A re-run adds nothing; a held-back install keeps the deny.
KIT_DENY="$(jq -c '.permissions.deny // []' "$ROOT/.claude/settings.json")"
jq -e 'index("Read(.env.*)") < index("Read(!.env.example)")' <<<"$KIT_DENY" >/dev/null
for carve in 'Read(!.env.*.example)' 'Read(!.env.*.sample)' 'Read(!.env.*.template)'; do
    jq -e --arg carve "$carve" 'index("Read(.env.*)") < index($carve)' <<<"$KIT_DENY" >/dev/null
done
HG="$SCRATCH/deny-own"
p1_fresh "$HG"
jq -e --argjson kit "$KIT_DENY" '.permissions.deny == $kit' "$HG/.claude/settings.json" >/dev/null
jq '.permissions.deny = ["Bash(curl *)", "Read(.env.*)"]' "$HG/.claude/settings.json" >"$SCRATCH/deny.json"
cp "$SCRATCH/deny.json" "$HG/.claude/settings.json"
p1_rerun "$HG" >/dev/null
jq -e --argjson kit "$KIT_DENY" \
    '.permissions.deny == (["Bash(curl *)", "Read(.env.*)"] + ($kit - ["Read(.env.*)"]))
     and (.permissions.deny | index("Read(.env.*)") < index("Read(!.env.example)"))' \
    "$HG/.claude/settings.json" >/dev/null
HG_DENY="$(jq -c '.permissions.deny' "$HG/.claude/settings.json")"
p1_rerun "$HG" >/dev/null
[[ "$(jq -c '.permissions.deny' "$HG/.claude/settings.json")" == "$HG_DENY" ]]

# (g) a deleted guard file is restored by the copy before the settings merge.
HG="$SCRATCH/hold-g"
p1_fresh "$HG"
rm "$HG/.claude/hooks/shell_targets.py"
p1_strip "$HG"
HG_OUT="$(p1_rerun "$HG")"
[[ -f "$HG/.claude/hooks/shell_targets.py" ]]
p1_present "$HG"
if grep -Fq 'P1 held back' <<<"$HG_OUT"; then exit 1; fi

# (I1b) a back-fill into an older block says how many lines it added, never
# that the block was added.
K1B_TARGET="$SCRATCH/key-backfill"
p1_fresh "$K1B_TARGET"
sed -i '/^\*\.pem$/d; /^\*\.key$/d' "$K1B_TARGET/.gitignore"
K1B_OUT="$(p1_rerun "$K1B_TARGET")"
grep -Fq '2 chemins ajoutés' <<<"$K1B_OUT"
if grep -Fq 'bloc « état de session » ajouté' <<<"$K1B_OUT"; then exit 1; fi

# I4 harness-cd: what an assembled target really receives.
cd_install() {
    mkdir -p "$1"
    "$ROOT/install.sh" "$@" >/dev/null 2>&1 </dev/null
}
CD_TEMPLATE="$ROOT/templates/github/dependabot.yml"
# (I4a) dependabot arrives with the CI.
I4A="$SCRATCH/cd-with-ci"
cd_install "$I4A" --deploy=none
cmp -s "$CD_TEMPLATE" "$I4A/.github/dependabot.yml"
# (I4b) and not without it.
I4B="$SCRATCH/cd-no-ci"
cd_install "$I4B" --no-ci
[ ! -e "$I4B/.github/dependabot.yml" ]
# (I5a) CODEOWNERS arrives with the CI, equal to its template.
cmp -s "$ROOT/templates/github/CODEOWNERS" "$I4A/.github/CODEOWNERS"
# (I5b) and not without it.
[ ! -e "$I4B/.github/CODEOWNERS" ]
# (I4c) every target, each on a fresh directory, since copy_file keeps a first deploy.yml.
for fragment in "$ROOT"/templates/github/publish/*.yml; do
    target="$(basename "$fragment" .yml)"
    target_dir="$SCRATCH/cd-target-$target"
    cd_install "$target_dir" --deploy="$target"
    assembled="$target_dir/.github/workflows/deploy.yml"
    grep -Fxq -- "    if: github.event_name == 'workflow_dispatch' || (github.event.workflow_run.conclusion == 'success' && github.event.workflow_run.event == 'push' && github.event.workflow_run.head_repository.full_name == github.repository && github.event.workflow_run.head_branch == github.event.repository.default_branch)" "$assembled"
    [ "$(grep -c '^    if:' "$assembled")" -eq 1 ]
    [ "$(awk '/^jobs:/ { jobs = 1; next } jobs && /^  [^ #]/ { n++ } END { print n + 0 }' "$assembled")" -eq 1 ]
    assembled_uses="$(grep -E '^[^#]*\buses["'"'"']?[[:space:]]*:' "$assembled")"
    [ -n "$assembled_uses" ]
    if grep -Ev '^[[:space:]]*(- )?uses: [^[:space:]@]+@[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+$' <<<"$assembled_uses"; then exit 1; fi
done
# (I4d) the SSH target carries its host key checks once assembled.
grep -Eq '^ +: "\$\{DEPLOY_KNOWN_HOSTS:\?' "$SCRATCH/cd-target-ssh/.github/workflows/deploy.yml"
grep -Fxq -- "          printf '%s\n' \"\$DEPLOY_KNOWN_HOSTS\" > ~/.ssh/known_hosts" "$SCRATCH/cd-target-ssh/.github/workflows/deploy.yml"
grep -Fxq -- '            -e "ssh -i ~/.ssh/deploy_key -o StrictHostKeyChecking=yes" \' "$SCRATCH/cd-target-ssh/.github/workflows/deploy.yml"
# (I4e) a second install keeps the target's own file and writes the copy beside it.
echo '# local edit' >>"$I4A/.github/dependabot.yml"
cd_install "$I4A" --deploy=none
grep -Fxq '# local edit' "$I4A/.github/dependabot.yml"
cmp -s "$CD_TEMPLATE" "$I4A/.github/dependabot.yml.new"

# HP-B2 harness-prompts: the prompt allows ride with P1. A current install has
# them all, a held-back one none, and a hold-back removes the ones an earlier
# install left while a target's own allow stays.
HP_ALLOWS='["Bash(pnpm exec tsc --noEmit)",
  "Bash(python3 .claude/hooks/kit-attempts.py *)", "Bash(python3 .claude/hooks/kit-doctor.py)",
  "Bash(python3 .claude/hooks/kit-doctor.py *)", "Bash(.claude/scripts/small-dispatch-check.sh *)",
  "Bash(.claude/scripts/small-paths.sh *)", "Bash(.claude/scripts/small-plan.sh *)",
  "Bash(.claude/scripts/small-scope.sh *)", "Bash(git fetch)", "Bash(git fetch *)",
  "Bash(git stash list)", "Bash(python3 .claude/hooks/kit-gate-route.py *)",
  "Bash(python3 .claude/hooks/kit-audit-surface.py *)", "Bash(python3 .claude/hooks/kit-health.py *)",
  "Bash(python3 .claude/hooks/kit-pr-body.py --base *)"]'
for hp_suite in attempts audit-surface gate-route hooks kit-doctor measure rules-floor small-lane; do
    HP_ALLOWS="$(jq -c --arg s "$hp_suite" \
        '. + ["Bash(bash .claude/hooks/test-\($s).sh)", "Bash(bash .claude/hooks/test-\($s).sh *)"]' <<<"$HP_ALLOWS")"
done
jq -e 'length == 31' <<<"$HP_ALLOWS" >/dev/null
hp_all() {
    jq -e --argjson want "$HP_ALLOWS" '(.permissions.allow // []) as $a | all($want[]; . as $w | $a | index($w))' \
        "$1/.claude/settings.json" >/dev/null
}
HPA="$SCRATCH/hp-current"
p1_fresh "$HPA"
hp_all "$HPA"

# HP-A review 5: the argument wildcards of the test, lint, build and typecheck
# runners are retired. A current install drops the ones an earlier install left,
# keeps the bare forms and a target's own allow.
HP_RETIRED='["Bash(pnpm test:run *)", "Bash(pnpm test:coverage *)", "Bash(pnpm typecheck *)",
  "Bash(pnpm lint *)", "Bash(pnpm build *)", "Bash(pnpm vitest run *)", "Bash(pnpm exec vitest run *)",
  "Bash(pnpm exec tsc --noEmit *)", "Bash(pnpm exec playwright test *)"]'
HPR="$SCRATCH/hp-retired"
p1_fresh "$HPR"
jq --argjson r "$HP_RETIRED" '.permissions.allow += $r + ["Bash(make *)"]' \
    "$HPR/.claude/settings.json" >"$SCRATCH/hpr.json"
cp "$SCRATCH/hpr.json" "$HPR/.claude/settings.json"
p1_rerun "$HPR" >/dev/null
jq -e --argjson r "$HP_RETIRED" '(.permissions.allow // []) as $a | all($r[]; . as $w | $a | index($w) | not)' \
    "$HPR/.claude/settings.json" >/dev/null
jq -e '.permissions.allow | index("Bash(make *)") and index("Bash(pnpm test:run)") and index("Bash(pnpm build)")' \
    "$HPR/.claude/settings.json" >/dev/null
p1_present "$HPR"

# Ship audit C2: the kit-development suites (test-install runs install.sh,
# test-workflow-contracts runs workflow.py and codex-handoff.sh) never carry an
# allow into a target: a fresh install has none, a rerun drops an earlier one.
HP_KITDEV='["Bash(bash .claude/hooks/test-install.sh)", "Bash(bash .claude/hooks/test-install.sh *)",
  "Bash(bash .claude/hooks/test-workflow-contracts.sh)", "Bash(bash .claude/hooks/test-workflow-contracts.sh *)"]'
hp_kitdev_none() {
    jq -e --argjson d "$HP_KITDEV" '(.permissions.allow // []) as $a | all($d[]; . as $w | $a | index($w) | not)' \
        "$1/.claude/settings.json" >/dev/null
}
HPD="$SCRATCH/hp-kitdev"
p1_fresh "$HPD"
hp_kitdev_none "$HPD"
jq --argjson d "$HP_KITDEV" '.permissions.allow += $d' "$HPD/.claude/settings.json" >"$SCRATCH/hpd.json"
cp "$SCRATCH/hpd.json" "$HPD/.claude/settings.json"
p1_rerun "$HPD" >/dev/null
hp_kitdev_none "$HPD"
p1_present "$HPD"

# The FastAPI addon allows the exact uv-run lint and type gates, never `uv run *`.
for hp_uv in 'Bash(uv run ruff check .)' 'Bash(uv run ruff check app)' 'Bash(uv run ruff check app/)' \
             'Bash(uv run mypy app)' 'Bash(uv run pyright)'; do
    jq -e --arg a "$hp_uv" '.permissions.allow | index($a)' "$PY_TARGET/.claude/settings.json" >/dev/null
done
if jq -e '.permissions.allow | index("Bash(uv run *)")' "$PY_TARGET/.claude/settings.json" >/dev/null; then exit 1; fi

# (I6) harness-kit-ci K4: the lefthook pre-push is optional, asked only on a
# terminal, default no. `script` gives the install a terminal, fed from a pipe.
LH_TEMPLATE="$ROOT/templates/lefthook.yml"
LH_QUESTION='pre-push local'
lh_tty() {
    mkdir -p "$1"
    printf '%s' "$2" | script -qec "\"$ROOT/install.sh\" \"$1\" --no-ci" /dev/null
}
# (I6a) terminal, Enter → the question is asked, nothing installed.
I6A="$SCRATCH/lh-tty-enter"
I6A_OUT="$(lh_tty "$I6A" $'\n')"
grep -Fq "$LH_QUESTION" <<<"$I6A_OUT"
[ ! -e "$I6A/lefthook.yml" ]
[ -f "$I6A/.claude/settings.json" ]
# (I6b) no terminal → no question, nothing installed.
I6B="$SCRATCH/lh-no-tty"
mkdir -p "$I6B"
I6B_OUT="$("$ROOT/install.sh" "$I6B" --no-ci 2>&1 </dev/null)"
if grep -Fq "$LH_QUESTION" <<<"$I6B_OUT"; then exit 1; fi
[ ! -e "$I6B/lefthook.yml" ]
[ -f "$I6B/.claude/settings.json" ]
# (I6c) --lefthook → installed, equal to the template, no question.
I6C="$SCRATCH/lh-flag"
mkdir -p "$I6C"
I6C_OUT="$("$ROOT/install.sh" "$I6C" --lefthook --no-ci 2>&1 </dev/null)"
cmp -s "$LH_TEMPLATE" "$I6C/lefthook.yml"
if grep -Fq "$LH_QUESTION" <<<"$I6C_OUT"; then exit 1; fi
[ -f "$I6C/.claude/settings.json" ]
# (I6d) terminal, answer o → installed.
I6D="$SCRATCH/lh-tty-yes"
lh_tty "$I6D" $'o\n' >/dev/null
cmp -s "$LH_TEMPLATE" "$I6D/lefthook.yml"
[ -f "$I6D/.claude/settings.json" ]
# (I6e) terminal, input ends before an answer → exit 0, nothing installed.
I6E="$SCRATCH/lh-tty-eof"
lh_tty "$I6E" '' >/dev/null
[ ! -e "$I6E/lefthook.yml" ]
[ -f "$I6E/.claude/settings.json" ]

# IN1-IN3 (app-roots-codegen, amended by project-config): the kit's .claude/project.json
# ships; a v1 file is upgraded in place, keeping its roots, never shadowed by a .new; and
# project_config.py carries its api line.
cmp -s "$ROOT/.claude/project.json" "$TARGET/.claude/project.json"
printf '{"schema_version":1,"app_roots":["frontend"],"codegen_commands":[]}\n' > "$TARGET/.claude/project.json"
rm -f "$TARGET/.claude/project.json.new"
"$ROOT/install.sh" "$TARGET" --no-ci >/dev/null 2>&1
jq -e '.schema_version == 3 and .app_roots == ["frontend"]' "$TARGET/.claude/project.json" >/dev/null
[ ! -e "$TARGET/.claude/project.json.new" ]
grep -q '^# cwk-guard-api: [0-9]' "$TARGET/.claude/hooks/project_config.py"

# IN4-IN13 (project-config step 6): `project_config.py migrate` reads a target's active hooks.
MIGRATE=(python3 -I -B "$ROOT/.claude/hooks/project_config.py" migrate)
# A target holding only the given hook files, each one line per argument after its name.
mig_tree() {
    local dir="$1" file
    shift
    mkdir -p "$dir/.claude/hooks"
    while [[ $# -gt 0 ]]; do
        file="$1"
        shift
        printf '%s\n' "$1" >>"$dir/.claude/hooks/$file"
        shift
    done
}
# IN4 EcoCrew's active hook lines, through a real install.
IN4="$SCRATCH/in4"
mig_tree "$IN4" \
    enforce-git-workflow.sh 'PROTECTED_BRANCHES="main"' \
    prevent-destructive-commands.sh 'PROTECTED_DIRS="frontend|backend|src|shared|app|alembic|\.claude|public|node_modules|dist"' \
    enforce-architecture.py 'DATA_CLIENT_MODULE = "lib/api"' \
    enforce-architecture.py 'DATA_CLIENT_OWN_PATH = "lib/api.ts"' \
    enforce-architecture.py 'COMPOSITION_ROOTS = ("main.tsx", "routes/__root.tsx")' \
    tdd-prove-red.sh 'RUN_TESTS="pnpm --dir frontend exec vitest run"' \
    tdd_py_lib.py 'MODULE_ROOT = "app"' \
    tdd_py_lib.py 'TEST_FIRST_DIRS = ("services/",)' \
    format-on-save.sh 'if PRETTIER=$(cwk_bin prettier); then' \
    eslint-batch.sh 'ESLINT=$(cwk_bin eslint) || exit 0'
"$ROOT/install.sh" "$IN4" --no-ci >/dev/null 2>&1
jq -e '.protected_branches == ["main"]
    and .protected_dirs == ["frontend","backend","src","shared","app","alembic",".claude","public","node_modules","dist"]
    and .data_client.module == "lib/api" and .data_client.own_path == "lib/api.ts"
    and .data_client.composition_roots == ["main.tsx","routes/__root.tsx"]
    and .data_client.shared_dirs == ["components/","hooks/","lib/","types/","stores/","config/"]
    and .test_command == ["pnpm","--dir","frontend","exec","vitest","run"]
    and .fastapi.module_root == "app" and .fastapi.test_first_dirs == ["services"]
    and .formatter == ["prettier","--write"] and .linter == "eslint"
    and .env_template_suffixes == ["example","sample","template"]
    and .tdd_layers == ["repository","services","mapper","utils"]
    and .app_roots == [] and .codegen_commands == []' "$IN4/.claude/project.json" >/dev/null
# IN5 a branch regex `x/.*` becomes the glob `x/*`.
IN5="$SCRATCH/in5"
mig_tree "$IN5" enforce-git-workflow.sh 'PROTECTED_BRANCHES="main|release/.*"'
"${MIGRATE[@]}" "$IN5" >/dev/null 2>&1
jq -e '.protected_branches == ["main","release/*"]' "$IN5/.claude/project.json" >/dev/null
# IN6 a v1 file is upgraded, keeping its roots and codegen, taking the hook values.
IN6="$SCRATCH/in6"
mig_tree "$IN6" enforce-git-workflow.sh 'PROTECTED_BRANCHES="main"'
printf '{"schema_version":1,"app_roots":["frontend"],"codegen_commands":[["supabase","gen","types"]]}\n' \
    >"$IN6/.claude/project.json"
"${MIGRATE[@]}" "$IN6" >/dev/null 2>&1
jq -e '.schema_version == 3 and .app_roots == ["frontend"] and .codegen_commands == [["supabase","gen","types"]]
    and .protected_branches == ["main"]' "$IN6/.claude/project.json" >/dev/null
# IN7 a fresh install writes the kit defaults, and no .new.
IN7="$SCRATCH/in7"
mkdir -p "$IN7"
"$ROOT/install.sh" "$IN7" --no-ci >/dev/null 2>&1
cmp -s <(python3 -I -B "$ROOT/.claude/hooks/project_config.py" defaults) "$IN7/.claude/project.json"
[ ! -e "$IN7/.claude/project.json.new" ]
# IN8 a typed, multi-line, commented EXTERNAL_CLIENTS migrates to the same map.
IN8="$SCRATCH/in8"
mig_tree "$IN8" enforce-backend-layers.py 'EXTERNAL_CLIENTS: dict[str, list[str]] = {
    # the vector store
    "app.core.qdrant": ["core/", "services/search.py"],
    "app.core.mistral": [
        "core/",  # owner
        "services/chat/",
    ],
}'
"${MIGRATE[@]}" "$IN8" >/dev/null 2>&1
jq -e '.fastapi.external_clients == {"app.core.qdrant":["core/","services/search.py"],"app.core.mistral":["core/","services/chat/"]}' \
    "$IN8/.claude/project.json" >/dev/null
# IN9 a value that is not a plain literal keeps the default and says so.
IN9="$SCRATCH/in9"
mig_tree "$IN9" enforce-git-workflow.sh 'PROTECTED_BRANCHES="(main|dev)+"' \
    tdd-prove-red.sh 'RUN_TESTS="pnpm test:run \"$X\""'
IN9_OUT="$("${MIGRATE[@]}" "$IN9" 2>&1)"
jq -e '.protected_branches == ["main","master"] and .test_command == ["pnpm","test:run"]' "$IN9/.claude/project.json" >/dev/null
grep -Fq 'migrate: protected_branches unreadable in enforce-git-workflow.sh, default kept' <<<"$IN9_OUT"
grep -Fq 'migrate: test_command unreadable in tdd-prove-red.sh, default kept' <<<"$IN9_OUT"
# IN10 env copies that disagree: protect-files wins, the other copy is named.
IN10="$SCRATCH/in10"
mig_tree "$IN10" protect-files.sh "ENV_TEMPLATE_RE='\\.(example|dist)\$'" \
    prevent-destructive-commands.sh "    SANITIZED=\$(echo \"\$COMMAND\" | sed -E 's/\\.env\\.(example)//g')"
IN10_OUT="$("${MIGRATE[@]}" "$IN10" 2>&1)"
jq -e '.env_template_suffixes == ["example","dist"]' "$IN10/.claude/project.json" >/dev/null
grep -q 'prevent-destructive-commands.sh' <<<"$IN10_OUT"
# IN11 a second install over a v2 file leaves it byte-identical.
cp "$IN4/.claude/project.json" "$SCRATCH/in4.json"
"$ROOT/install.sh" "$IN4" --no-ci >/dev/null 2>&1
cmp -s "$SCRATCH/in4.json" "$IN4/.claude/project.json"
# IN12 an invalid existing file is left untouched, reported, and the install exits 0.
IN12="$SCRATCH/in12"
mkdir -p "$IN12/.claude"
printf '{"schema_version":2}\n' >"$IN12/.claude/project.json"
IN12_OUT="$("$ROOT/install.sh" "$IN12" --no-ci 2>&1)"
[ "$(cat "$IN12/.claude/project.json")" = '{"schema_version":2}' ]
grep -q 'project.json' <<<"$IN12_OUT"
# IN13 --supabase then --fastapi on a fresh target, then a re-run.
IN13="$SCRATCH/in13"
mkdir -p "$IN13"
"$ROOT/install.sh" "$IN13" --supabase --no-ci >/dev/null 2>&1
"$ROOT/install.sh" "$IN13" --fastapi --no-ci >/dev/null 2>&1
"$ROOT/install.sh" "$IN13" --supabase --fastapi --no-ci >/dev/null 2>&1
jq -e '([.protected_dirs[] | select(. == "supabase")] | length) == 1
    and ([.protected_dirs[] | select(. == "app")] | length) == 1
    and ([.protected_dirs[] | select(. == "alembic")] | length) == 1
    and .data_client.module == "lib/supabase"' "$IN13/.claude/project.json" >/dev/null
for f in "$ROOT"/.claude/hooks/*.sh "$ROOT"/.claude/hooks/*.py; do
    cmp -s "$f" "$IN13/.claude/hooks/$(basename "$f")" || { echo "IN13: $(basename "$f") differs" >&2; exit 1; }
done
in13_rc=0
in13_doc="$(python3 -I -B "$IN13/.claude/hooks/kit-doctor.py" "$IN13" 2>&1)" || in13_rc=$?
if grep -q 'DIVERGENCE  client-copies' <<<"$in13_doc"; then
    echo "IN13: client-copies divergence (kit-doctor exit $in13_rc)" >&2; exit 1
fi

# IN14 (review 1): an ERE branch is mapped to a glob that matches as much, or the default stays.
IN14="$SCRATCH/in14"
mig_tree "$IN14" enforce-git-workflow.sh 'PROTECTED_BRANCHES="main|master|release.*|hotfix-.*|release/.*"'
"${MIGRATE[@]}" "$IN14" >/dev/null 2>&1
jq -e '.protected_branches == ["main","master","release*","hotfix-*","release/*"]' "$IN14/.claude/project.json" >/dev/null
IN14B="$SCRATCH/in14b"
mig_tree "$IN14B" enforce-git-workflow.sh 'PROTECTED_BRANCHES="main|rel.ease"'
IN14B_OUT="$("${MIGRATE[@]}" "$IN14B" 2>&1)"
jq -e '.protected_branches == ["main","master"]' "$IN14B/.claude/project.json" >/dev/null
grep -Fq 'migrate: protected_branches unreadable in enforce-git-workflow.sh, default kept' <<<"$IN14B_OUT"

# IN15 (review 1): a v2 file the user edited survives a reinstall beside a hook holding an old literal.
IN15="$SCRATCH/in15"
mig_tree "$IN15" enforce-git-workflow.sh 'PROTECTED_BRANCHES="main"'
"$ROOT/install.sh" "$IN15" --no-ci >/dev/null 2>&1
jq '.protected_branches = ["main","develop"]' "$IN15/.claude/project.json" >"$SCRATCH/in15.json"
cp "$SCRATCH/in15.json" "$IN15/.claude/project.json"
"$ROOT/install.sh" "$IN15" --no-ci >/dev/null 2>&1
cmp -s "$SCRATCH/in15.json" "$IN15/.claude/project.json"
jq -e '.protected_branches == ["main","develop"]' "$IN15/.claude/project.json" >/dev/null

# IN17 (review 1): wire_fastapi warns on an invalid project.json, as wire_supabase does.
IN17="$SCRATCH/in17"
mkdir -p "$IN17/.claude"
printf '{"schema_version":2}\n' >"$IN17/.claude/project.json"
IN17_OUT="$("$ROOT/install.sh" "$IN17" --fastapi --no-ci 2>&1)"
grep -Fq 'fastapi non câblé' <<<"$IN17_OUT"

# IN20 (review 2): an upgrade that finds no value anywhere writes the defaults and says so.
IN20="$SCRATCH/in20"
mkdir -p "$IN20"
"$ROOT/install.sh" "$IN20" --no-ci >/dev/null 2>&1
rm -f "$IN20/.claude/project.json"
IN20_OUT="$("$ROOT/install.sh" "$IN20" --no-ci 2>&1)"
cmp -s <(python3 -I -B "$ROOT/.claude/hooks/project_config.py" defaults) "$IN20/.claude/project.json"
grep -Fq 'no value found in the active hooks' <<<"$IN20_OUT"
mkdir -p "$SCRATCH/in20-fresh"
if grep -Fq 'no value found' <<<"$("$ROOT/install.sh" "$SCRATCH/in20-fresh" --no-ci 2>&1)"; then
    echo 'IN20: a fresh install must stay silent' >&2; exit 1
fi

# IN21 (review 2): an invalid file with --fastapi says it is unreadable and stays byte-identical.
IN21="$SCRATCH/in21"
mkdir -p "$IN21/.claude"
printf '{"schema_version":2}\n' >"$IN21/.claude/project.json"
cp "$IN21/.claude/project.json" "$SCRATCH/in21.json"
IN21_OUT="$("$ROOT/install.sh" "$IN21" --fastapi --no-ci 2>&1)"
grep -Fq 'illisible : fastapi non câblé' <<<"$IN21_OUT"
cmp -s "$SCRATCH/in21.json" "$IN21/.claude/project.json"

# IN22 (review 2): without python3 the install says python3 is missing, not that the file is invalid.
IN22="$SCRATCH/in22"
IN22_BIN="$SCRATCH/in22-bin"
mkdir -p "$IN22" "$IN22_BIN"
for tool in env bash dirname basename date jq grep sed cat tr head tail cut sort uniq mktemp rm mkdir wc \
            readlink realpath awk ls touch cp mv ln tee chmod find perl id uname git cmp diff expr; do
    [[ -x "$(command -v "$tool" 2>/dev/null)" ]] && ln -sf "$(command -v "$tool")" "$IN22_BIN/$tool"
done
IN22_OUT="$(PATH="$IN22_BIN" "$ROOT/install.sh" "$IN22" --no-ci 2>&1)" || true
grep -Fq 'python3 absent' <<<"$IN22_OUT"
if grep -Fq 'invalide' <<<"$IN22_OUT"; then echo 'IN22: a missing python3 reported as an invalid file' >&2; exit 1; fi

# IN23 (review 2): the same upgrade from the real a8efa59 kit (a v1 file, api-1 reader, literal hooks).
if git -C "$ROOT" cat-file -e a8efa59:.claude/project.json 2>/dev/null; then
    IN23="$SCRATCH/in23"
    mkdir -p "$IN23"
    git -C "$ROOT" archive a8efa59 .claude | tar -x -C "$IN23"
    sed -i 's/^PROTECTED_BRANCHES=.*/PROTECTED_BRANCHES="main|trunk"/' "$IN23/.claude/hooks/enforce-git-workflow.sh"
    sed -i 's/^PROTECTED_DIRS=.*/PROTECTED_DIRS="src|infra|\\.claude"/' "$IN23/.claude/hooks/prevent-destructive-commands.sh"
    sed -i 's/^DATA_CLIENT_MODULE = .*/DATA_CLIENT_MODULE = "lib\/api"/; s/^DATA_CLIENT_OWN_PATH = .*/DATA_CLIENT_OWN_PATH = "lib\/api.ts"/' \
        "$IN23/.claude/hooks/enforce-architecture.py"
    cp "$IN23/.claude/hooks/enforce-git-workflow.sh" "$SCRATCH/in23-old-git.sh"
    "$ROOT/install.sh" "$IN23" --no-ci >/dev/null 2>&1
    jq -e '.schema_version == 3 and .protected_branches == ["main","trunk"]
        and .protected_dirs == ["src","infra",".claude"] and .data_client.module == "lib/api"' \
        "$IN23/.claude/project.json" >/dev/null
    cmp -s "$IN23/.claude/hooks/enforce-git-workflow.sh" "$ROOT/.claude/hooks/enforce-git-workflow.sh"
    IN23_BK=("$IN23"/.claude/kit-backup/*/.claude/hooks/enforce-git-workflow.sh)
    [ "${#IN23_BK[@]}" -eq 1 ] && cmp -s "${IN23_BK[0]}" "$SCRATCH/in23-old-git.sh"
else
    echo 'SKIP IN23: a8efa59 absent'
fi

# IN25 (review 2): one unreadable alternative drops that item only; the readable ones and the
# defaults stay, with one note per dropped item.
IN25="$SCRATCH/in25"
mig_tree "$IN25" enforce-git-workflow.sh 'PROTECTED_BRANCHES="main|release-[0-9]+|hotfix/.*"' \
    prevent-destructive-commands.sh 'PROTECTED_DIRS="src|infra/.*|\.claude|var-data"'
IN25_OUT="$("${MIGRATE[@]}" "$IN25" 2>&1)"
jq -e '(.protected_branches | sort) == ["hotfix/*","main","master"]
    and (.protected_dirs | index("var-data") != null and index("infra/.*") == null
         and index("shared") != null and index("src") != null)' "$IN25/.claude/project.json" >/dev/null
grep -Fq "migrate: protected_branches unreadable in enforce-git-workflow.sh, default kept ('release-[0-9]+' dropped)" <<<"$IN25_OUT"
grep -Fq "migrate: protected_dirs unreadable in prevent-destructive-commands.sh, default kept ('infra/.*' dropped)" <<<"$IN25_OUT"
[ "$(grep -c 'dropped' <<<"$IN25_OUT")" -eq 2 ]

# IN27-IN29, IN41 (kit-boundary step 5): kit-apply.sh applies a /kit:init proposal from the
# user's terminal: validated, the old file backed up, the proposal moved over project.json.
KA="$SCRATCH/ka"
mkdir -p "$KA"
"$ROOT/install.sh" "$KA" --no-ci >/dev/null 2>&1
KA_APPLY="$KA/.claude/scripts/kit-apply.sh"
[[ -x "$KA_APPLY" ]]
cp "$KA/.claude/project.json" "$SCRATCH/ka-old.json"
jq '.protected_branches = ["main", "trunk"]' "$KA/.claude/project.json" >"$KA/.claude/project.proposed.json"
cp "$KA/.claude/project.proposed.json" "$SCRATCH/ka-proposal.json"
# IN27 a valid proposal: exit 0, project.json is the proposal, the old file backed up, the proposal gone.
bash "$KA_APPLY"
cmp -s "$KA/.claude/project.json" "$SCRATCH/ka-proposal.json"
KA_BACKUP=("$KA"/.claude/kit-backup/*/.claude/project.json)
[ "${#KA_BACKUP[@]}" -eq 1 ] && cmp -s "${KA_BACKUP[0]}" "$SCRATCH/ka-old.json"
[[ ! -e "$KA/.claude/project.proposed.json" ]]
# IN28 an invalid proposal (an unknown key): exit 3, the key named, nothing changed, no backup folder.
rm -r "$KA/.claude/kit-backup"
cp "$KA/.claude/project.json" "$SCRATCH/ka-before.json"
jq '.bogus_key = 1' "$KA/.claude/project.json" >"$KA/.claude/project.proposed.json"
KA_CODE=0
KA_OUT="$(bash "$KA_APPLY" 2>&1)" || KA_CODE=$?
[ "$KA_CODE" -eq 3 ]
grep -Fq bogus_key <<<"$KA_OUT"
cmp -s "$KA/.claude/project.json" "$SCRATCH/ka-before.json"
[[ -e "$KA/.claude/project.proposed.json" && ! -e "$KA/.claude/kit-backup" ]]
# IN41 a proposal whose app root is a symlink in the project: valid in the tmp copy, refused on the
# project itself: exit 3, project.json unchanged, the proposal kept, no backup folder left.
mkdir -p "$KA/frontend"
ln -s frontend "$KA/fe"
jq '.app_roots = ["fe"]' "$SCRATCH/ka-before.json" >"$KA/.claude/project.proposed.json"
KA_CODE=0
bash "$KA_APPLY" >/dev/null 2>&1 || KA_CODE=$?
[ "$KA_CODE" -eq 3 ]
cmp -s "$KA/.claude/project.json" "$SCRATCH/ka-before.json"
[[ -e "$KA/.claude/project.proposed.json" && ! -e "$KA/.claude/kit-backup" ]]
# IN29 no proposal: exit 4, nothing written.
rm "$KA/.claude/project.proposed.json"
KA_CODE=0
bash "$KA_APPLY" >/dev/null 2>&1 || KA_CODE=$?
[ "$KA_CODE" -eq 4 ]
cmp -s "$KA/.claude/project.json" "$SCRATCH/ka-before.json"
[[ ! -e "$KA/.claude/kit-backup" ]]

# IN30-IN40 (kit-boundary step 6): kit code is overwritten from the kit after a backup of the
# files that differ; prompts, rules and docs keep their .new; settings.json still merges.
KO="$SCRATCH/ko"
mkdir -p "$KO"
"$ROOT/install.sh" "$KO" --no-ci >/dev/null 2>&1
# IN34 a fresh install writes the stamp.
grep -Fxq core "$KO/.claude/INSTALL_PROFILE"
# IN31 an up-to-date project: no backup folder, no .new under hooks/ or scripts/, said.
KO_OUT="$("$ROOT/install.sh" "$KO" --no-ci 2>&1)"
[[ ! -e "$KO/.claude/kit-backup" ]]
[ -z "$(find "$KO/.claude/hooks" "$KO/.claude/scripts" -name '*.new')" ]
grep -Fq 'kit code: up to date' <<<"$KO_OUT"
grep -Fxq core "$KO/.claude/INSTALL_PROFILE"
# IN30, IN32, IN33, IN35, IN39 in one re-install.
printf '# local\n' >>"$KO/.claude/hooks/hook-lib.sh"
for f in .claude/hooks/hook-lib.sh workflow.sh workflow.py codex-handoff.sh .claude/scripts/small-lib.sh; do
    [[ "$f" == .claude/hooks/hook-lib.sh ]] || printf '# local\n' >>"$KO/$f"
    mkdir -p "$SCRATCH/ko-old/$(dirname "$f")"
    cp "$KO/$f" "$SCRATCH/ko-old/$f"
done
for f in CLAUDE.md .claude/rules/00-project.md .claude/commands/kit/init.md docs/ADAPTATION.md; do
    printf 'local line\n' >>"$KO/$f"
done
rm "$KO/.claude/scripts/small-plan.sh"
printf 'mine\n' >"$KO/.claude/hooks/my-hook.sh"
KO_OUT="$("$ROOT/install.sh" "$KO" --no-ci 2>&1)"
KO_BK=("$KO"/.claude/kit-backup/*)
[ "${#KO_BK[@]}" -eq 1 ] && [[ -d "${KO_BK[0]}" ]]
grep -Fq ".claude/kit-backup/${KO_BK[0]##*/}" <<<"$KO_OUT"
for f in .claude/hooks/hook-lib.sh workflow.sh workflow.py codex-handoff.sh .claude/scripts/small-lib.sh; do
    cmp -s "$KO/$f" "$ROOT/$f"
    cmp -s "${KO_BK[0]}/$f" "$SCRATCH/ko-old/$f"
    [[ ! -e "$KO/$f.new" ]]
done
for f in CLAUDE.md .claude/rules/00-project.md docs/ADAPTATION.md; do
    [[ -e "$KO/$f.new" ]]
done
# kit-prompts step 5: init.md is a kit prompt, overwritten with its backup, never left in .new.
cmp -s "$KO/.claude/commands/kit/init.md" "$ROOT/.claude/commands/kit/init.md"
grep -Fxq 'local line' "${KO_BK[0]}/.claude/commands/kit/init.md"
[[ ! -e "$KO/.claude/commands/kit/init.md.new" ]]
[[ ! -e "$KO/.claude/settings.json.new" ]]
cmp -s "$KO/.claude/scripts/small-plan.sh" "$ROOT/.claude/scripts/small-plan.sh"
[[ ! -e "${KO_BK[0]}/.claude/scripts/small-plan.sh" ]]
grep -Fxq mine "$KO/.claude/hooks/my-hook.sh"
[[ ! -e "${KO_BK[0]}/.claude/hooks/my-hook.sh" ]]
# IN32 with --fastapi, the addon's tdd_py_lib.py too.
KF="$SCRATCH/kf"
mkdir -p "$KF"
"$ROOT/install.sh" "$KF" --fastapi --no-ci >/dev/null 2>&1
printf '# local\n' >>"$KF/.claude/hooks/tdd_py_lib.py"
cp "$KF/.claude/hooks/tdd_py_lib.py" "$SCRATCH/kf-old.py"
"$ROOT/install.sh" "$KF" --fastapi --no-ci >/dev/null 2>&1
cmp -s "$KF/.claude/hooks/tdd_py_lib.py" "$ROOT/addons/fastapi/hooks/tdd_py_lib.py"
KF_BK=("$KF"/.claude/kit-backup/*/.claude/hooks/tdd_py_lib.py)
[ "${#KF_BK[@]}" -eq 1 ] && cmp -s "${KF_BK[0]}" "$SCRATCH/kf-old.py"
# IN34 --react-ts writes its own stamp.
KR="$SCRATCH/kr"
mkdir -p "$KR"
"$ROOT/install.sh" "$KR" --react-ts --no-ci >/dev/null 2>&1
grep -Fxq react-ts "$KR/.claude/INSTALL_PROFILE"
# IN36 the kit dir itself, or a link to it, is refused before anything is written.
KC="$SCRATCH/kitcopy"
mkdir -p "$KC"
tar -C "$ROOT" --exclude=./.git --exclude=./node_modules -cf - . | tar -C "$KC" -xf -
rm -f "$KC/.claude/INSTALL_PROFILE"
ln -s "$KC" "$SCRATCH/kitlink"
for KC_TARGET in "$KC" "$SCRATCH/kitlink"; do
    KC_CODE=0
    KC_OUT="$("$KC/install.sh" "$KC_TARGET" --no-ci 2>&1)" || KC_CODE=$?
    [ "$KC_CODE" -eq 1 ]
    grep -Fq "$KC" <<<"$KC_OUT"
    [[ ! -e "$KC/.claude/INSTALL_PROFILE" ]]
    [ -z "$(find "$KC" -name '*.new' -print -quit)" ]
done
# IN37 guard hooks with an older cwk-guard-api: P1 is applied all the same, never held back.
KP="$SCRATCH/kp"
mkdir -p "$KP"
"$ROOT/install.sh" "$KP" --no-ci >/dev/null 2>&1
sed -i 's/^# cwk-guard-api: .*/# cwk-guard-api: 1/' "$KP/.claude/hooks/enforce-git-workflow.sh" "$KP/.claude/hooks/hook-guarded.sh"
KP_OUT="$("$ROOT/install.sh" "$KP" --no-ci 2>&1)"
P1_EXPECTED='["Bash(git add *)", "Bash(git commit -m *)", "Bash(git switch -c *)",
              "Bash(git branch --show-current)", "Bash(git worktree list)"]'
jq -e --argjson p1 "$P1_EXPECTED" '.permissions.defaultMode == "acceptEdits"
    and ((.permissions.allow // []) as $a | $p1 | all(. as $x | $a | index($x)))' \
    "$KP/.claude/settings.json" >/dev/null
if grep -Fq 'P1 held back' <<<"$KP_OUT"; then exit 1; fi
# IN38 a v1 project.json is upgraded on re-install and keeps its app root.
mkdir -p "$KP/web"
printf '{"schema_version":1,"app_roots":["web"],"codegen_commands":[]}\n' >"$KP/.claude/project.json"
"$ROOT/install.sh" "$KP" --no-ci >/dev/null 2>&1
jq -e '.schema_version == 3 and .app_roots == ["web"]' "$KP/.claude/project.json" >/dev/null
# IN40 an upgrade from hooks that still hold the values, with no project.json: migrate reads
# them before the overwrite.
if git -C "$ROOT" cat-file -e ac3c9a4^:.claude/hooks/enforce-git-workflow.sh 2>/dev/null; then
    KV="$SCRATCH/kv"
    mkdir -p "$KV"
    git -C "$ROOT" archive ac3c9a4^ .claude | tar -x -C "$KV"
    rm -f "$KV/.claude/project.json"
    sed -i 's/^PROTECTED_BRANCHES=.*/PROTECTED_BRANCHES="main|develop"/' "$KV/.claude/hooks/enforce-git-workflow.sh"
    "$ROOT/install.sh" "$KV" --no-ci >/dev/null 2>&1
    jq -e '.protected_branches == ["main","develop"]' "$KV/.claude/project.json" >/dev/null
    cmp -s "$KV/.claude/hooks/enforce-git-workflow.sh" "$ROOT/.claude/hooks/enforce-git-workflow.sh"
fi

# IN27-IN29 (ship-audit-surface): v3 adds server_roots. A v2 file migrates with the roots its
# protected dirs imply; wiring an addon adds its roots, once.
v2_doc() { jq --argjson d "$1" 'del(.server_roots) | .schema_version = 2 | .protected_dirs = $d' "$ROOT/.claude/project.json"; }
IN27="$SCRATCH/in27"
mkdir -p "$IN27/.claude"
v2_doc '["src","shared",".claude"]' >"$IN27/.claude/project.json"
"${MIGRATE[@]}" "$IN27" >/dev/null 2>&1
jq -e '.schema_version == 3 and .server_roots == [] and (keys_unsorted | last) == "server_roots"' \
    "$IN27/.claude/project.json" >/dev/null
IN28="$SCRATCH/in28"
mkdir -p "$IN28/.claude"
v2_doc '["src","shared","app","alembic",".claude"]' >"$IN28/.claude/project.json"
"${MIGRATE[@]}" "$IN28" >/dev/null 2>&1
jq -e '.schema_version == 3 and .server_roots == ["app","alembic"]' "$IN28/.claude/project.json" >/dev/null
v2_doc '["src","shared","supabase",".claude"]' >"$IN28/.claude/project.json"
"${MIGRATE[@]}" "$IN28" >/dev/null 2>&1
jq -e '.schema_version == 3 and .server_roots == ["supabase"]' "$IN28/.claude/project.json" >/dev/null
IN29="$SCRATCH/in29"
mkdir -p "$IN29/.claude"
cp "$ROOT/.claude/project.json" "$IN29/.claude/project.json"
WIRE=(python3 -I -B "$ROOT/.claude/hooks/project_config.py" wire "$IN29")
"${WIRE[@]}" fastapi >/dev/null 2>&1
jq -e '.server_roots == ["app","alembic"]' "$IN29/.claude/project.json" >/dev/null
"${WIRE[@]}" supabase >/dev/null 2>&1
"${WIRE[@]}" fastapi >/dev/null 2>&1
jq -e '.server_roots == ["app","alembic","supabase"]' "$IN29/.claude/project.json" >/dev/null
# IN73 (kit-drift-fixes D3, amended in review round 1): prefixed roots are the project's own; re-wiring
# fastapi adds no bare `app`/`alembic` to server_roots, but protected_dirs still gains them (it is what
# makes `rm -rf backend/app` a protected-directory deny).
IN73="$SCRATCH/in73"
mkdir -p "$IN73/.claude"
jq '.server_roots = ["backend/app","backend/alembic"] | .protected_dirs -= ["app","alembic"]' \
    "$ROOT/.claude/project.json" >"$IN73/.claude/project.json"
cp "$IN73/.claude/project.json" "$SCRATCH/in73-before.json"
python3 -I -B "$ROOT/.claude/hooks/project_config.py" wire "$IN73" fastapi >/dev/null 2>&1
jq -e --slurpfile b "$SCRATCH/in73-before.json" \
    '.server_roots == $b[0].server_roots and (.protected_dirs | index("app") != null and index("alembic") != null)' "$IN73/.claude/project.json" >/dev/null \
    || { echo 'IN73: wire fastapi changed server_roots on prefixed roots, or left app/alembic out of protected_dirs' >&2; exit 1; }

# IN41 (review 1, F1, re-decided on kit-boundary): a target whose reader carries the previous api
# number is migrated by the kit's reader and gets the current one; nothing is held back.
IN41="$SCRATCH/in41"
mkdir -p "$IN41"
"$ROOT/install.sh" "$IN41" --no-ci >/dev/null 2>&1
sed -i 's/^# cwk-guard-api: .*/# cwk-guard-api: 4/' "$IN41/.claude/hooks/project_config.py"
v2_doc '["src","shared","supabase",".claude"]' >"$IN41/.claude/project.json"
IN41_OUT="$("$ROOT/install.sh" "$IN41" --no-ci 2>&1)"
jq -e '.schema_version == 3 and .server_roots == ["supabase"]' "$IN41/.claude/project.json" >/dev/null
grep -q '^# cwk-guard-api: 5$' "$IN41/.claude/hooks/project_config.py"
if grep -Fq 'non migré' <<<"$IN41_OUT"; then echo 'IN41: install still says non migré' >&2; exit 1; fi

# IN42 (review 1, F5): a v1 file migrates with the server roots of the active hooks' protected dirs.
IN42="$SCRATCH/in42"
mkdir -p "$IN42/.claude/hooks"
printf '{"schema_version":1,"app_roots":[],"codegen_commands":[]}\n' >"$IN42/.claude/project.json"
printf 'PROTECTED_DIRS="src|shared|supabase|\\.claude"\n' >"$IN42/.claude/hooks/prevent-destructive-commands.sh"
"${MIGRATE[@]}" "$IN42" >/dev/null 2>&1
jq -e '.schema_version == 3 and .server_roots == ["supabase"]' "$IN42/.claude/project.json" >/dev/null

# IN43 (review 1, F5): the same from an absent file.
IN43="$SCRATCH/in43"
mkdir -p "$IN43/.claude/hooks"
printf 'PROTECTED_DIRS="src|shared|app|alembic|\\.claude"\n' >"$IN43/.claude/hooks/prevent-destructive-commands.sh"
"${MIGRATE[@]}" "$IN43" >/dev/null 2>&1
jq -e '.schema_version == 3 and .server_roots == ["app","alembic"]' "$IN43/.claude/project.json" >/dev/null

# ---- kit-prompts step 5: kit prompts are copy_kit, listed in .claude/kit-manifest.
fail_in() { echo "$1" >&2; exit 1; }
# in_backups_with <target> <rel>: how many backup runs hold <rel>.
in_backups_with() {
    local n=0 d
    for d in "$1"/.claude/kit-backup/*/; do
        [[ -e "$d$2" ]] && n=$((n + 1))
    done
    echo "$n"
}
# IN44 a fresh install writes the sorted manifest of the kit's four prompt dirs, nothing else.
IN44="$SCRATCH/in44"
mkdir -p "$IN44"
"$ROOT/install.sh" "$IN44" --no-ci >/dev/null 2>&1
MAN="$IN44/.claude/kit-manifest"
[[ -f "$MAN" ]] || fail_in 'IN44: no .claude/kit-manifest'
LC_ALL=C sort -c "$MAN" || fail_in 'IN44: manifest not sorted'
KIT_PROMPTS="$(cd "$ROOT" && find .claude/agents .claude/commands .claude/skills .claude/guides -type f \
    ! -name '*.pyc' ! -name '.DS_Store' | wc -l)"
[[ "$(wc -l <"$MAN")" -eq "$KIT_PROMPTS" ]] || fail_in "IN44: $(wc -l <"$MAN") lines, kit has $KIT_PROMPTS"
grep -Ev '^\.claude/(agents|commands|skills|guides)/' "$MAN" && fail_in 'IN44: a line outside the four dirs'
# IN45 --fastapi also lists the addon prompts.
IN45="$SCRATCH/in45"
mkdir -p "$IN45"
"$ROOT/install.sh" "$IN45" --fastapi --no-ci >/dev/null 2>&1
grep -q '^\.claude/commands/backend/' "$IN45/.claude/kit-manifest" || fail_in 'IN45: no backend command listed'
grep -Fxq .claude/commands/database/migration.md "$IN45/.claude/kit-manifest" || fail_in 'IN45: migration.md not listed'
# IN46 a re-install over an edited ship.md overwrites it, keeps the old copy, lists it as adapted.
printf 'adapted\n' >>"$IN44/.claude/commands/loop/ship.md"
cp "$IN44/.claude/commands/loop/ship.md" "$SCRATCH/in46-ship.md"
mkdir -p "$IN44/.claude/skills/own"
printf 'own\n' >"$IN44/.claude/skills/own/SKILL.md"
IN46_OUT="$("$ROOT/install.sh" "$IN44" --no-ci 2>&1)"
cmp -s "$IN44/.claude/commands/loop/ship.md" "$ROOT/.claude/commands/loop/ship.md" || fail_in 'IN46: ship.md not overwritten'
IN46_BK=("$IN44"/.claude/kit-backup/*/.claude/commands/loop/ship.md)
cmp -s "${IN46_BK[0]}" "$SCRATCH/in46-ship.md" || fail_in 'IN46: backup differs from the adapted copy'
[[ ! -e "$IN44/.claude/commands/loop/ship.md.new" ]] || fail_in 'IN46: ship.md.new written'
IN46_BLOCK="$(sed -n '/prompts adaptés/,/^$/p' <<<"$IN46_OUT")"
grep -Fq '.claude/commands/loop/ship.md' <<<"$IN46_BLOCK" || fail_in 'IN46: ship.md not in the adapted block'
grep -Fq '/kit:init' <<<"$IN46_BLOCK" || fail_in 'IN46: the adapted block does not name /kit:init'
# IN47 a project-owned skill is untouched, unlisted, never backed up.
grep -Fxq own "$IN44/.claude/skills/own/SKILL.md" || fail_in 'IN47: own skill changed'
grep -Fq .claude/skills/own "$IN44/.claude/kit-manifest" && fail_in 'IN47: own skill listed'
[[ "$(in_backups_with "$IN44" .claude/skills/own/SKILL.md)" -eq 0 ]] || fail_in 'IN47: own skill backed up'
# IN48 the ship overlay is seeded from the kit template; an edited overlay is kept.
cmp -s "$IN45/.claude/overlays/commands/loop/ship.md" "$ROOT/templates/overlays/commands/loop/ship.md" \
    || fail_in 'IN48: overlay not seeded'
printf '## extra-gates\npnpm test:py\n' >"$IN45/.claude/overlays/commands/loop/ship.md"
cp "$IN45/.claude/overlays/commands/loop/ship.md" "$SCRATCH/in48-overlay.md"
"$ROOT/install.sh" "$IN45" --fastapi --no-ci >/dev/null 2>&1
cmp -s "$IN45/.claude/overlays/commands/loop/ship.md" "$SCRATCH/in48-overlay.md" || fail_in 'IN48: edited overlay replaced'
# IN49 a previous entry whose file exists stays listed; one whose file is gone is dropped.
printf 'x\n' >"$IN44/.claude/skills/patterns/from-earlier.md"
printf '%s\n' .claude/skills/patterns/from-earlier.md .claude/skills/patterns/gone.md >>"$IN44/.claude/kit-manifest"
"$ROOT/install.sh" "$IN44" --no-ci >/dev/null 2>&1
grep -Fxq .claude/skills/patterns/from-earlier.md "$IN44/.claude/kit-manifest" || fail_in 'IN49: surviving entry dropped'
grep -Fxq .claude/skills/patterns/gone.md "$IN44/.claude/kit-manifest" && fail_in 'IN49: gone entry kept'
# IN50 a re-install with no change: kit code up to date, the same manifest.
cp "$IN44/.claude/kit-manifest" "$SCRATCH/in50-manifest"
IN50_OUT="$("$ROOT/install.sh" "$IN44" --no-ci 2>&1)"
grep -Fq 'kit code: up to date' <<<"$IN50_OUT" || fail_in 'IN50: not up to date'
grep -Fq 'prompts adaptés' <<<"$IN50_OUT" && fail_in 'IN50: an adapted block on a no-change run'
cmp -s "$IN44/.claude/kit-manifest" "$SCRATCH/in50-manifest" || fail_in 'IN50: manifest changed'
# IN51 an EcoCrew-shaped target: no project.json, older hooks, six adapted prompts, an own pattern.
IN51="$SCRATCH/in51"
mkdir -p "$IN51"
"$ROOT/install.sh" "$IN51" --no-ci >/dev/null 2>&1
rm "$IN51/.claude/project.json" "$IN51/.claude/kit-manifest"
printf '# older\n' >>"$IN51/.claude/hooks/hook-lib.sh"
IN51_ADAPTED=(.claude/agents/github.md .claude/commands/loop/ship.md .claude/skills/e2e-playwright/SKILL.md
    .claude/skills/templates/tooling-config.md .claude/guides/review/correctness.md .claude/guides/10-worktrees.md)
for f in "${IN51_ADAPTED[@]}"; do
    printf 'ecocrew value\n' >>"$IN51/$f"
    mkdir -p "$SCRATCH/in51-old/$(dirname "$f")"
    cp "$IN51/$f" "$SCRATCH/in51-old/$f"
done
printf 'snap\n' >"$IN51/.claude/skills/patterns/snapshot-tests.md"
IN51_OUT="$("$ROOT/install.sh" "$IN51" --no-ci 2>&1)"
jq -e '.schema_version == 3' "$IN51/.claude/project.json" >/dev/null || fail_in 'IN51: no project.json v3'
IN51_BLOCK="$(sed -n '/prompts adaptés/,/^$/p' <<<"$IN51_OUT")"
for f in "${IN51_ADAPTED[@]}"; do
    IN51_BK=("$IN51"/.claude/kit-backup/*/"$f")
    cmp -s "${IN51_BK[0]}" "$SCRATCH/in51-old/$f" || fail_in "IN51: $f backup differs"
    grep -Fq "$f" <<<"$IN51_BLOCK" || fail_in "IN51: $f not listed as adapted"
done
grep -Fxq snap "$IN51/.claude/skills/patterns/snapshot-tests.md" || fail_in 'IN51: snapshot-tests.md changed'
grep -Fq snapshot-tests.md <<<"$IN51_OUT" && fail_in 'IN51: snapshot-tests.md listed'
grep -Fq snapshot-tests.md "$IN51/.claude/kit-manifest" && fail_in 'IN51: snapshot-tests.md in the manifest'
# IN52 --fastapi over an adapted fastapi migration.md: the fastapi copy, the adapted one backed up, listed once.
MIG=.claude/commands/database/migration.md
printf 'adapted\n' >>"$IN45/$MIG"
cp "$IN45/$MIG" "$SCRATCH/in52-mig.md"
IN52_OUT="$("$ROOT/install.sh" "$IN45" --fastapi --no-ci 2>&1)"
cmp -s "$IN45/$MIG" "$ROOT/addons/fastapi/commands/database/migration.md" || fail_in 'IN52: not the fastapi copy'
IN52_BK=("$IN45"/.claude/kit-backup/*/"$MIG")
cmp -s "${IN52_BK[0]}" "$SCRATCH/in52-mig.md" || fail_in 'IN52: backup differs from the adapted copy'
[[ ! -e "$IN45/$MIG.new" ]] || fail_in 'IN52: migration.md.new written'
[[ "$(grep -Fc "$MIG" <<<"$IN52_OUT")" -eq 1 ]] || fail_in 'IN52: migration.md not listed exactly once'
# IN53 a second --fastapi run with no edit: no backup of it, no adapted line.
IN53_BEFORE="$(in_backups_with "$IN45" "$MIG")"
IN53_OUT="$("$ROOT/install.sh" "$IN45" --fastapi --no-ci 2>&1)"
cmp -s "$IN45/$MIG" "$ROOT/addons/fastapi/commands/database/migration.md" || fail_in 'IN53: not the fastapi copy'
[[ "$(in_backups_with "$IN45" "$MIG")" -eq "$IN53_BEFORE" ]] || fail_in 'IN53: migration.md backed up'
grep -Fq "$MIG" <<<"$IN53_OUT" && fail_in 'IN53: migration.md listed'
# IN56 after --fastapi, a re-install with no addon flag keeps the fastapi migration.md.
IN56="$SCRATCH/in56"
mkdir -p "$IN56"
"$ROOT/install.sh" "$IN56" --fastapi --no-ci >/dev/null 2>&1
IN56_OUT="$("$ROOT/install.sh" "$IN56" --no-ci 2>&1)"
cmp -s "$IN56/$MIG" "$ROOT/addons/fastapi/commands/database/migration.md" || fail_in 'IN56: fastapi migration.md replaced'
[[ "$(in_backups_with "$IN56" "$MIG")" -eq 0 ]] || fail_in 'IN56: migration.md backed up'
grep -Fq "$MIG" <<<"$IN56_OUT" && fail_in 'IN56: migration.md listed'
# IN57 the same after --supabase, scoped to migration.md.
IN57="$SCRATCH/in57"
mkdir -p "$IN57"
"$ROOT/install.sh" "$IN57" --supabase --no-ci >/dev/null 2>&1
IN57_OUT="$("$ROOT/install.sh" "$IN57" --no-ci 2>&1)"
cmp -s "$IN57/$MIG" "$ROOT/addons/supabase/commands/database/migration.md" || fail_in 'IN57: supabase migration.md replaced'
[[ "$(in_backups_with "$IN57" "$MIG")" -eq 0 ]] || fail_in 'IN57: migration.md backed up'
grep -Fq "$MIG" <<<"$IN57_OUT" && fail_in 'IN57: migration.md listed'
# IN58 both addons, a hand-merged migration.md, a re-install with no addon flag: left in place, named.
IN58="$SCRATCH/in58"
mkdir -p "$IN58"
"$ROOT/install.sh" "$IN58" --supabase --no-ci >/dev/null 2>&1
"$ROOT/install.sh" "$IN58" --fastapi --no-ci >/dev/null 2>&1
printf 'merged by hand\n' >>"$IN58/$MIG"
cp "$IN58/$MIG" "$SCRATCH/in58-mig.md"
IN58_BEFORE="$(in_backups_with "$IN58" "$MIG")"
IN58_OUT="$("$ROOT/install.sh" "$IN58" --no-ci 2>&1)"
cmp -s "$IN58/$MIG" "$SCRATCH/in58-mig.md" || fail_in 'IN58: the merge was replaced'
[[ "$(in_backups_with "$IN58" "$MIG")" -eq "$IN58_BEFORE" ]] || fail_in 'IN58: migration.md backed up'
grep -Fq 'prompts adaptés' <<<"$IN58_OUT" && in58_blk="$(grep -A20 'prompts adaptés' <<<"$IN58_OUT")" && grep -Fq "$MIG" <<<"$in58_blk" \
    && fail_in 'IN58: migration.md listed as adapted'
grep -Fq "$MIG" <<<"$IN58_OUT" || fail_in 'IN58: migration.md not named in the summary'
grep -Fxq "$MIG" "$IN58/.claude/kit-manifest" || fail_in 'IN58: migration.md left the manifest'
# IN55 the closing summary's addon paragraph names .claude/overlays/ and no prompt to edit.
IN55_PARA="$(sed -n '/^Addon installé ?/,/^Lanceur supervisé/p' <<<"$IN52_OUT")"
grep -Fq '.claude/overlays/' <<<"$IN55_PARA" || fail_in 'IN55: no .claude/overlays/ in the addon paragraph'
IN55_BAD="$(grep -oE '[A-Za-z0-9./_-]*(agents|commands|skills|guides)/[A-Za-z0-9/._-]+\.md' <<<"$IN55_PARA" \
    | grep -vE '^\.claude/overlays/' | grep -vE '^\.claude/skills/patterns/[A-Z]+-ADDON\.md$' || true)"
[[ -z "$IN55_BAD" ]] || fail_in "IN55: prompt paths outside .claude/overlays/: $IN55_BAD"

# IN59 (loop-to-pr) core and react installs keep the three loop-record.py handlers and the three
# loop allows; install.sh's PROMPT_ALLOWS lists the allows too.
IN59_ALLOWS=('Bash(python3 .claude/hooks/loop-record.py --clear)' 'Bash(python3 .claude/hooks/loop-record.py --block)'
    'Bash(.claude/scripts/loop-pr-state.sh *)'
    'Bash(.claude/scripts/case-hash.sh *)')
for in59 in "$TARGET" "$REACT_TARGET"; do
    for pair in 'PreToolUse AskUserQuestion' 'PostToolUse AskUserQuestion' 'PostToolUse Bash'; do
        jq -e --arg e "${pair% *}" --arg m "${pair#* }" \
            '[.hooks[$e][]? | select(.matcher == $m) | .hooks[].command] | any(contains("loop-record.py"))' \
            "$in59/.claude/settings.json" >/dev/null || fail_in "IN59: $in59 lacks the loop-record.py $pair handler"
    done
    for allow in "${IN59_ALLOWS[@]}"; do
        jq -e --arg a "$allow" '.permissions.allow | index($a)' "$in59/.claude/settings.json" >/dev/null \
            || fail_in "IN59: $in59 lacks the allow $allow"
    done
    # IN67 (guard) `--release` is the user's lift of a blocked record: never an allow entry.
    ! jq -e '.permissions.allow[]? | select(contains("loop-record.py --release"))' "$in59/.claude/settings.json" >/dev/null \
        || fail_in "IN67: $in59 allows loop-record.py --release"
done
! grep -q 'loop-record.py --release' "$ROOT/.claude/settings.json" \
    || fail_in "IN67: the kit's settings.json names loop-record.py --release"
! grep -q 'loop-record.py --release' "$ROOT/install.sh" \
    || fail_in "IN67: install.sh names loop-record.py --release"
IN59_PROMPT="$(sed -n "/^PROMPT_ALLOWS='/,/'\$/p" "$ROOT/install.sh" | sed "1s/^PROMPT_ALLOWS='//; \$s/'\$//")"
for allow in "${IN59_ALLOWS[@]}"; do
    jq -e --arg a "$allow" 'index($a)' <<<"$IN59_PROMPT" >/dev/null || fail_in "IN59: PROMPT_ALLOWS lacks $allow"
done

# IN60 an installed project denies a Write to loop-record.py: kit code.
IN60_OUT="$(jq -cn --arg f "$TARGET/.claude/hooks/loop-record.py" --arg c "$TARGET" \
    '{tool_name:"Write", cwd:$c, tool_input:{file_path:$f, content:"x = 1\n"}}' \
    | CLAUDE_PROJECT_DIR="$TARGET" CWK_HOOK_TIMING=0 CWK_HEALTH_LOG=0 "$TARGET/.claude/hooks/protect-files.sh" 2>/dev/null || true)"
jq -e '.hookSpecificOutput.permissionDecision == "deny"' <<<"$IN60_OUT" >/dev/null 2>&1 \
    || fail_in "IN60: a Write to loop-record.py is not denied: ${IN60_OUT:0:200}"
grep -Fq 'kit code' <<<"$IN60_OUT" || fail_in 'IN60: the deny is not the kit-code one'

# IN61 a loop record in the kit tree never reaches the target, whose .gitignore ignores it.
IN61_KIT="$SCRATCH/in61-kit"
mkdir -p "$IN61_KIT"
tar -C "$ROOT" --exclude=./.git --exclude=./node_modules --exclude=./.claude/worktrees -cf - . | tar -x -C "$IN61_KIT"
printf '{"version":1}\n' >"$IN61_KIT/.claude/.loop-record.json"
IN61="$SCRATCH/in61"
mkdir -p "$IN61"
"$IN61_KIT/install.sh" "$IN61" --no-ci >/dev/null 2>&1
[[ ! -e "$IN61/.claude/.loop-record.json" ]] || fail_in 'IN61: the kit record was copied'
grep -qxF '.claude/.loop-record.json' "$IN61/.gitignore" || fail_in 'IN61: .gitignore lacks the record'

# IN62 a project installed before the record existed (its .gitignore already carries the kit block)
# gets the record line appended on the next install, once.
IN62="$SCRATCH/in62"
mkdir -p "$IN62"
printf '# === LoopKit — état de session ===\n.claude/worktrees/\n' >"$IN62/.gitignore"
"$ROOT/install.sh" "$IN62" --no-ci >/dev/null 2>&1
grep -qxF '.claude/.loop-record.json' "$IN62/.gitignore" || fail_in 'IN62: an existing kit block lacks the record line'
"$ROOT/install.sh" "$IN62" --no-ci >/dev/null 2>&1
[[ "$(grep -cxF '.claude/.loop-record.json' "$IN62/.gitignore")" -eq 1 ]] || fail_in 'IN62: the record line is not written exactly once'

# PR34 (phase-boundary-restart): both restart files are ignored on a fresh install, and added once to an older block.
for f in .claude/.token-context .claude/.token-restart-request; do
    grep -qxF "$f" "$IN61/.gitignore" || fail_in "PR34: a fresh install does not ignore $f"
    [[ "$(grep -cxF "$f" "$IN62/.gitignore")" -eq 1 ]] || fail_in "PR34: $f is not once in an older block"
done
# PR47 a core install, run twice (IN62), has the Stop hook once and no eslint batch.
stop_hooks() { jq -c '[(.hooks.Stop // [])[].hooks[].command | split("/") | last] | sort' "$1/.claude/settings.json"; }
[[ "$(stop_hooks "$IN62")" == '["phase-restart.py"]' ]] || fail_in "PR47: Stop is $(stop_hooks "$IN62")"
[[ -f "$IN62/.claude/hooks/phase-restart.py" ]] || fail_in 'PR47: the hook is not installed'
# PR35 a kit tree holding both files gives neither to the target; --react-ts, run twice, has each Stop hook once.
printf 'session: s\n' >"$IN61_KIT/.claude/.token-context"
printf '{}\n' >"$IN61_KIT/.claude/.token-restart-request"
PR35="$SCRATCH/pr35"
mkdir -p "$PR35"
"$IN61_KIT/install.sh" "$PR35" --react-ts --no-ci >/dev/null 2>&1
"$IN61_KIT/install.sh" "$PR35" --react-ts --no-ci >/dev/null 2>&1
for f in .claude/.token-context .claude/.token-restart-request; do
    [[ ! -e "$PR35/$f" ]] || fail_in "PR35: $f was installed"
done
[[ "$(stop_hooks "$PR35")" == '["eslint-batch.sh","phase-restart.py"]' ]] || fail_in "PR35: Stop is $(stop_hooks "$PR35")"

# IN63 (auto-mode) a core install keeps the `^arbiter$` SubagentStop entry beside eslint-batch.sh, the two
# new loop-record allows, the record lock ignored, and lists arbiter.md in the manifest.
IN63="$SCRATCH/in63"
mkdir -p "$IN63/.claude"
printf '%s\n' '{"hooks":{"SubagentStop":[{"hooks":[{"type":"command","command":"$CLAUDE_PROJECT_DIR/.claude/hooks/eslint-batch.sh","timeout":120}]}]}}' \
    >"$IN63/.claude/settings.json"
"$ROOT/install.sh" "$IN63" --no-ci >/dev/null 2>&1
jq -e '[.hooks.SubagentStop[] | select(.matcher == "^arbiter$") | .hooks[].command
        | select(test("loop-record\\.py"))] | length == 1' "$IN63/.claude/settings.json" >/dev/null \
    || fail_in 'IN63: no ^arbiter$ SubagentStop entry running loop-record.py'
jq -e '[.hooks.SubagentStop[].hooks[].command | select(test("eslint-batch\\.sh"))] | length == 1' \
    "$IN63/.claude/settings.json" >/dev/null || fail_in 'IN63: the eslint-batch.sh SubagentStop entry is gone'
for a in 'Bash(python3 .claude/hooks/loop-record.py --mode)' 'Bash(python3 .claude/hooks/loop-record.py --guarded-block)'; do
    jq -e --arg a "$a" '.permissions.allow | index($a) != null' "$IN63/.claude/settings.json" >/dev/null \
        || fail_in "IN63: allow missing: $a"
done
grep -qxF '.claude/.loop-record.lock' "$IN63/.gitignore" || fail_in 'IN63: the record lock is not ignored'
grep -qF '.claude/agents/arbiter.md' "$IN63/.claude/kit-manifest" || fail_in 'IN63: arbiter.md not in the manifest'

# IN64 an update from a kit that wrote relative hook commands (`.claude/hooks/x`) keeps one entry per
# hook, the kit's `$CLAUDE_PROJECT_DIR` form with its onFailure; a user's own relative hook survives.
IN64="$SCRATCH/in64"
mkdir -p "$IN64/.claude"
printf '%s\n' '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":".claude/hooks/prevent-destructive-commands.sh","timeout":5}]},{"matcher":"Read","hooks":[{"type":"command","command":".claude/hooks/protect-files.sh","timeout":5},{"type":"command","command":".claude/hooks/my-own-check.sh","timeout":5}]}]}}' \
    >"$IN64/.claude/settings.json"
"$ROOT/install.sh" "$IN64" --react-ts --no-ci >/dev/null 2>&1
jq -e '[.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks[].command
        | select(endswith("prevent-destructive-commands.sh"))] == ["$CLAUDE_PROJECT_DIR/.claude/hooks/prevent-destructive-commands.sh"]' \
    "$IN64/.claude/settings.json" >/dev/null || fail_in 'IN64: prevent-destructive-commands.sh is not one kit-form entry'
jq -e '[.hooks.PreToolUse[] | select(.matcher == "Read") | .hooks[] | select(.command | endswith("protect-files.sh"))]
        == [{"type":"command","command":"$CLAUDE_PROJECT_DIR/.claude/hooks/protect-files.sh","timeout":5,"onFailure":"block"}]' \
    "$IN64/.claude/settings.json" >/dev/null || fail_in 'IN64: protect-files.sh on Read is not the one kit entry with onFailure block'
jq -e '[.hooks.PreToolUse[] | select(.matcher == "Read") | .hooks[].command] | index(".claude/hooks/my-own-check.sh") != null' \
    "$IN64/.claude/settings.json" >/dev/null || fail_in "IN64: the user's own relative hook was dropped"

# IN70 kit-ship-lint: a fresh install gets the seeded overlay template, never the kit repo's own
# ship overlay (its extra-gates runs kit-lint.sh), not even as a .new.
IN70="$SCRATCH/in70"
mkdir -p "$IN70"
"$ROOT/install.sh" "$IN70" --no-ci </dev/null >/dev/null 2>&1
cmp -s "$IN70/.claude/overlays/commands/loop/ship.md" "$ROOT/templates/overlays/commands/loop/ship.md" \
    || fail_in 'IN70: the target ship overlay is not the seeded template'
if grep -rlF 'kit-lint.sh' "$IN70/.claude/overlays" >/dev/null; then
    fail_in 'IN70: a target overlay names kit-lint.sh'
fi
# IN71 a re-install over an overlay equal to the template leaks nothing and keeps it byte-identical.
cp "$IN70/.claude/overlays/commands/loop/ship.md" "$SCRATCH/in71-overlay.md"
"$ROOT/install.sh" "$IN70" --no-ci </dev/null >/dev/null 2>&1
if grep -rlF 'kit-lint.sh' "$IN70/.claude/overlays" >/dev/null; then
    fail_in 'IN71: a re-install leaked kit-lint.sh into the overlays'
fi
cmp -s "$IN70/.claude/overlays/commands/loop/ship.md" "$SCRATCH/in71-overlay.md" \
    || fail_in 'IN71: the ship overlay changed on re-install'
# IN72 the kit repo's kit-lint allows never ride to a target.
if jq -e '[.permissions.allow[] | select(contains("kit-lint"))] | length > 0' \
    "$IN70/.claude/settings.json" >/dev/null; then
    fail_in 'IN72: a target settings.json allows kit-lint'
fi
# IN74 (kit-drift-fixes D6): /kit:init's detect-server-roots runs without a prompt in a target, on its
# exact read-only form only.
jq -e '.permissions.allow | index("Bash(python3 -I .claude/hooks/project_config.py detect-server-roots .)") != null' \
    "$IN70/.claude/settings.json" >/dev/null \
    || fail_in 'IN74: a target settings.json lacks the exact detect-server-roots allow'
if jq -e '[.permissions.allow[] | select(contains("project_config.py") and endswith("*)"))] | length > 0' \
    "$IN70/.claude/settings.json" >/dev/null; then
    fail_in 'IN74: a target settings.json allows a wider project_config.py form'
fi

# IN75-IN82 (nextjs-addon): --nextjs installs the App Router addon over core 01/02/04.
NX="$ROOT/addons/nextjs"
NX_RULES=(01-stack.md 02-architecture.md 04-state.md)
# IN75 fresh --nextjs install: the three overrides, the marker, the profile, the patterns.
IN75="$SCRATCH/in75"
mkdir -p "$IN75"
"$ROOT/install.sh" "$IN75" --nextjs --no-ci >/dev/null 2>&1 || fail_in 'IN75: --nextjs install failed'
for r in "${NX_RULES[@]}"; do
    cmp -s "$IN75/.claude/rules/$r" "$NX/rules/$r" || fail_in "IN75: $r is not the nextjs override"
done
grep -Fq 'Next.js' "$IN75/.claude/rules/01-stack.md" || fail_in 'IN75: 01-stack does not name Next.js'
grep -Fq 'App Router' "$IN75/.claude/rules/01-stack.md" || fail_in 'IN75: 01-stack does not name the App Router'
grep -Fq 'Vite 8' "$IN75/.claude/rules/01-stack.md" && fail_in 'IN75: 01-stack still names Vite 8'
NX_MARKER="$IN75/.claude/skills/patterns/NEXTJS-ADDON.md"
[[ -f "$NX_MARKER" ]] || fail_in 'IN75: NEXTJS-ADDON.md marker missing'
[[ "$(cat "$IN75/.claude/INSTALL_PROFILE")" == react-ts ]] || fail_in 'IN75: profile is not react-ts'
for p in nextjs-server-components nextjs-server-actions nextjs-route-handlers nextjs-query-hydration; do
    [[ -f "$IN75/.claude/skills/patterns/$p.md" ]] || fail_in "IN75: pattern $p.md missing"
done
[[ -f "$IN75/.claude/skills/templates/nextjs-page.md" ]] || fail_in 'IN75: template nextjs-page.md missing'
for s in 'create-next-app --src-dir' 'pass 2' 'pass 3'; do
    grep -Fq "$s" "$NX_MARKER" || fail_in "IN75: the README does not say: $s"
done
# IN76 --nextjs wires project.json: composition root app/layout.tsx, client and dirs unchanged.
[[ "$(jq -c .data_client.composition_roots "$IN75/.claude/project.json")" == '["app/layout.tsx"]' ]] \
    || fail_in 'IN76: composition_roots is not ["app/layout.tsx"]'
[[ "$(jq -r .data_client.own_path "$IN75/.claude/project.json")" == lib/client.ts ]] \
    || fail_in 'IN76: own_path is not lib/client.ts'
IN76R="$SCRATCH/in76-react"
mkdir -p "$IN76R"
"$ROOT/install.sh" "$IN76R" --react-ts --no-ci >/dev/null 2>&1
for k in protected_dirs server_roots; do
    [[ "$(jq -c ".$k" "$IN75/.claude/project.json")" == "$(jq -c ".$k" "$IN76R/.claude/project.json")" ]] \
        || fail_in "IN76: $k differs from a plain --react-ts install"
done
# IN77 kit-doctor finds no divergence on the --nextjs project.
in77_doc="$(python3 "$IN75/.claude/hooks/kit-doctor.py" "$IN75")" && grep -Fq 'No divergence.' <<<"$in77_doc" \
    || fail_in 'IN77: kit-doctor reports a divergence on a --nextjs project'
# IN78 the installed rules state the server-first doctrine.
NX_STATE="$IN75/.claude/rules/04-state.md"
NX_ARCH="$IN75/.claude/rules/02-architecture.md"
grep -Fq 'Server Action' "$NX_STATE" || fail_in 'IN78: 04-state does not name Server Action'
grep -Fq 'Result<T>' "$NX_STATE" || fail_in 'IN78: 04-state does not name Result<T>'
in78_l="$(grep -F 'Server Component' "$NX_STATE")" && grep -Fq 'repository' <<<"$in78_l" \
    || fail_in 'IN78: 04-state has no line with Server Component and repository'
in78_l="$(grep -F 'TanStack Query' "$NX_STATE")" && grep -Fq 'interactive client state' <<<"$in78_l" \
    || fail_in 'IN78: 04-state has no line with TanStack Query and interactive client state'
in78_l="$(grep -F '"use client"' "$NX_ARCH")" && grep -Fq 'data client' <<<"$in78_l" \
    || fail_in 'IN78: 02-architecture has no line with "use client" and data client'
grep -Fq 'composition root: `src/app/layout.tsx`' "$NX_ARCH" || fail_in 'IN78: 02 composition root line missing'
grep -Fq 'server-only' "$IN75/.claude/rules/01-stack.md" || fail_in 'IN78: 01-stack does not name server-only'
# IN79 a re-install with no flag keeps the three overrides and the marker.
"$ROOT/install.sh" "$IN75" --no-ci >/dev/null 2>&1 || fail_in 'IN79: re-install failed'
for r in "${NX_RULES[@]}"; do
    cmp -s "$IN75/.claude/rules/$r" "$NX/rules/$r" || fail_in "IN79: $r replaced on re-install"
done
cmp -s "$NX_MARKER" "$NX/README.md" || fail_in 'IN79: NEXTJS-ADDON.md replaced on re-install'
# IN80 --nextjs --react-ts installs the same.
IN80="$SCRATCH/in80"
mkdir -p "$IN80"
"$ROOT/install.sh" "$IN80" --nextjs --react-ts --no-ci >/dev/null 2>&1 || fail_in 'IN80: --nextjs --react-ts failed'
for r in "${NX_RULES[@]}"; do
    cmp -s "$IN80/.claude/rules/$r" "$NX/rules/$r" || fail_in "IN80: $r is not the nextjs override"
done
[[ "$(cat "$IN80/.claude/INSTALL_PROFILE")" == react-ts ]] || fail_in 'IN80: profile is not react-ts'
# IN81 --nextjs with --supabase or --fastapi is refused before any write, naming both flags.
for other in --supabase --fastapi; do
    IN81="$SCRATCH/in81$other"
    mkdir -p "$IN81"
    if IN81_ERR="$("$ROOT/install.sh" "$IN81" --nextjs "$other" --no-ci 2>&1 >/dev/null)"; then
        fail_in "IN81: --nextjs $other was accepted"
    fi
    grep -Fq -- '--nextjs' <<<"$IN81_ERR" && grep -Fq -- "$other" <<<"$IN81_ERR" \
        || fail_in "IN81: the refusal does not name --nextjs and $other"
    [[ ! -e "$IN81/.claude" ]] || fail_in "IN81: --nextjs $other wrote .claude/"
done
# IN82 wire nextjs: idempotent, and a project's own composition_roots is kept.
WIRE_NX=(python3 -I -B "$ROOT/.claude/hooks/project_config.py" wire)
IN82_OUT="$("${WIRE_NX[@]}" "$IN75" nextjs)" || fail_in 'IN82: wire nextjs failed on the IN75 project'
[[ -z "$IN82_OUT" ]] || fail_in "IN82: a second wire nextjs changed: $IN82_OUT"
IN82="$SCRATCH/in82"
mkdir -p "$IN82/.claude"
jq '.data_client.composition_roots = ["src-custom.tsx"]' "$IN75/.claude/project.json" >"$IN82/.claude/project.json"
"${WIRE_NX[@]}" "$IN82" nextjs >/dev/null || fail_in 'IN82: wire nextjs failed on a custom project'
[[ "$(jq -c .data_client.composition_roots "$IN82/.claude/project.json")" == '["src-custom.tsx"]' ]] \
    || fail_in 'IN82: wire nextjs replaced a custom composition_roots'
# IN83 (review round 1): the installed examples fit the shared Result, the layers, authz and a11y.
NX_PAT="$IN75/.claude/skills/patterns"
NX_TPL="$IN75/.claude/skills/templates/nextjs-page.md"
if grep -Fq 'result.ok' "$NX_PAT"/nextjs-*.md "$NX_TPL"; then
    fail_in 'IN83: an installed nextjs file branches on result.ok (the shared Result has success)'
fi
in83_be="$(sed -n '/^## Backend/,/^## Router/p' "$NX_ARCH")" || fail_in 'IN83: 02-architecture is unreadable'
grep -Fq 'front-end only' <<<"$in83_be" \
    && fail_in 'IN83: the 02 Backend section still says front-end only'
grep -Fq 'export function getQueryClient' "$NX_PAT/nextjs-query-hydration.md" \
    || fail_in 'IN83: the hydration pattern does not export getQueryClient'
grep -Eq '^function getQueryClient' "$NX_PAT/nextjs-query-hydration.md" \
    && fail_in 'IN83: the hydration pattern has a file-local getQueryClient'
for s in htmlFor aria-invalid; do
    grep -Fq "$s" "$NX_PAT/nextjs-server-actions.md" || fail_in "IN83: the server-actions form lacks $s"
done
grep -Fq '{state.message}' "$NX_PAT/nextjs-server-actions.md" \
    && fail_in 'IN83: the server-actions form renders state.message raw'
in83_l="$(grep -F 'listProjects(' "$NX_PAT/nextjs-route-handlers.md")" && grep -Fq 'user.id' <<<"$in83_l" \
    || fail_in 'IN83: the route handler listProjects call is not scoped to user.id'

# IN84 (review round 2): the hydration client carries lib-core's defaults, no undefined identifier.
grep -Fq 'LIB_CORE_DEFAULT_OPTIONS' "$NX_PAT/nextjs-query-hydration.md" \
    && fail_in 'IN84: the hydration pattern uses the undefined LIB_CORE_DEFAULT_OPTIONS'
grep -Fq 'isNonRetryable' "$NX_PAT/nextjs-query-hydration.md" \
    || fail_in 'IN84: the hydration pattern does not carry the retry predicate (isNonRetryable)'

# IN85-IN92 (nextjs-ci): the Next CI, no CD under Next, the Next templates, the Vite install untouched.
NX_CI="$ROOT/addons/nextjs/github/ci.yml"
# IN85 a --nextjs install with CI gets the addon ci.yml and no deploy.yml.
IN85="$SCRATCH/in85"
mkdir -p "$IN85"
"$ROOT/install.sh" "$IN85" --nextjs </dev/null >/dev/null 2>&1 || fail_in 'IN85: --nextjs install with CI failed'
[[ -f "$NX_CI" ]] || fail_in 'IN85: addons/nextjs/github/ci.yml missing'
cmp -s "$IN85/.github/workflows/ci.yml" "$NX_CI" || fail_in 'IN85: installed ci.yml is not the addon ci.yml'
[[ ! -e "$IN85/.github/workflows/deploy.yml" ]] || fail_in 'IN85: a --nextjs install wrote a deploy.yml'
# IN86 --nextjs --no-ci writes no ci.yml.
IN86="$SCRATCH/in86"
mkdir -p "$IN86"
"$ROOT/install.sh" "$IN86" --nextjs --no-ci </dev/null >/dev/null 2>&1 || fail_in 'IN86: --nextjs --no-ci install failed'
[[ ! -e "$IN86/.github/workflows/ci.yml" ]] || fail_in 'IN86: --nextjs --no-ci wrote a ci.yml'
# IN90 kit-doctor finds no divergence on the --nextjs project with its CI installed.
in90_doc="$(python3 "$IN85/.claude/hooks/kit-doctor.py" "$IN85")" && grep -Fq 'No divergence.' <<<"$in90_doc" \
    || fail_in 'IN90: kit-doctor reports a divergence on a --nextjs project with CI'
# IN87 a re-install without the flag never drops the core Vite ci.yml beside the Next one.
"$ROOT/install.sh" "$IN85" </dev/null >/dev/null 2>&1 || fail_in 'IN87: re-install without --nextjs failed'
cmp -s "$IN85/.github/workflows/ci.yml" "$NX_CI" || fail_in 'IN87: re-install changed ci.yml'
if [[ -e "$IN85/.github/workflows/ci.yml.new" ]]; then
    cmp -s "$IN85/.github/workflows/ci.yml.new" "$NX_CI" || fail_in 'IN87: ci.yml.new is not the addon ci.yml'
fi
# IN88 a Next project refuses --deploy, fresh with --nextjs or re-installed without it.
IN88="$SCRATCH/in88"
mkdir -p "$IN88"
in88_err="$("$ROOT/install.sh" "$IN88" --nextjs --deploy=vercel </dev/null 2>&1 >/dev/null)" && in88_rc=0 || in88_rc=$?
[[ "$in88_rc" -ne 0 ]] || fail_in 'IN88: --nextjs --deploy=vercel was accepted'
grep -Fq -- '--nextjs' <<<"$in88_err" && grep -Fq -- '--deploy' <<<"$in88_err" \
    || fail_in "IN88: the refusal does not name --nextjs and --deploy: $in88_err"
[[ ! -e "$IN88/.claude" ]] || fail_in 'IN88: the refused install wrote .claude/'
"$ROOT/install.sh" "$IN85" --deploy=vercel </dev/null >/dev/null 2>&1 \
    && fail_in 'IN88: a Next project re-installed with --deploy=vercel was accepted'
[[ ! -e "$IN85/.github/workflows/deploy.yml" && ! -e "$IN85/.github/workflows/deploy.yml.new" ]] \
    || fail_in 'IN88: a Next project got a deploy.yml'
# IN89 the installed templates are the Next versions, and stay so after a re-install without the flag.
IN89="$SCRATCH/in89"
mkdir -p "$IN89"
"$ROOT/install.sh" "$IN89" --nextjs --no-ci </dev/null >/dev/null 2>&1 || fail_in 'IN89: --nextjs install failed'
in89_check() {
    local tc="$IN89/.claude/skills/templates/tooling-config.md" ci="$IN89/.claude/skills/templates/ci.md" s
    for s in 'vitest.config.mts' 'eslint-config-next'; do
        grep -Fq "$s" "$tc" || fail_in "IN89 ($1): tooling-config.md lacks $s"
    done
    grep -Eq '^## `vite\.config\.ts`' "$tc" && fail_in "IN89 ($1): tooling-config.md keeps the vite.config.ts section"
    for s in 'next build' 'NEXT_PUBLIC_' '`Gates`' '## CD: not covered for Next'; do
        grep -Fq "$s" "$ci" || fail_in "IN89 ($1): ci.md lacks $s"
    done
    grep -Fq 'vite.config' "$ci" && fail_in "IN89 ($1): ci.md still names vite.config"
    return 0
}
in89_check fresh
"$ROOT/install.sh" "$IN89" --no-ci </dev/null >/dev/null 2>&1 || fail_in 'IN89: re-install without --nextjs failed'
in89_check re-install
# IN91 the README no longer lists CI as not covered nor asks to adapt the templates by hand.
IN91_MARKER="$IN85/.claude/skills/patterns/NEXTJS-ADDON.md"
grep -Fq 'CI and ship gates (pass 3)' "$IN91_MARKER" && fail_in 'IN91: the README still lists CI and ship gates as not covered'
grep -Fq 'adapt them by hand' "$IN91_MARKER" && fail_in 'IN91: the README still asks to adapt the templates by hand'
grep -Fq 'still describe Vite' "$IN91_MARKER" && fail_in 'IN91: the README still says the templates describe Vite'
grep -Fq 'pass 3' "$IN91_MARKER" || fail_in 'IN91: the README no longer names pass 3'
# IN92 a Vite install keeps the core ci.yml (with the shared scan) and the core templates.
IN92="$SCRATCH/in92"
mkdir -p "$IN92"
"$ROOT/install.sh" "$IN92" </dev/null >/dev/null 2>&1 || fail_in 'IN92: Vite install failed'
cmp -s "$IN92/.github/workflows/ci.yml" "$ROOT/templates/github/ci.yml" || fail_in 'IN92: Vite ci.yml is not the core template'
grep -Fq "grep -rnE '(VITE|NEXT_PUBLIC)_[A-Z0-9_]*(SECRET|PRIVATE|SERVICE_ROLE|PASSWORD|TOKEN|_KEY)'" \
    "$IN92/.github/workflows/ci.yml" || fail_in 'IN92: Vite ci.yml does not carry the shared scan pattern'
grep -Fq 'name: Upload build' "$IN92/.github/workflows/ci.yml" || fail_in 'IN92: Vite ci.yml lost its Upload build step'
grep -Eq '^## `vite\.config\.ts`' "$IN92/.claude/skills/templates/tooling-config.md" \
    || fail_in 'IN92: Vite tooling-config.md lost its vite.config.ts section'
grep -Fq 'eslint-config-next' "$IN92/.claude/skills/templates/tooling-config.md" \
    && fail_in 'IN92: Vite tooling-config.md names eslint-config-next'
grep -Fq '## CD: not covered for Next' "$IN92/.claude/skills/templates/ci.md" \
    && fail_in 'IN92: Vite ci.md carries the Next CD section'

# IN93 a Next --no-ci install never tells the user to re-run with --deploy=.
IN93="$SCRATCH/in93"
mkdir -p "$IN93"
IN93_OUT="$("$ROOT/install.sh" "$IN93" --nextjs --no-ci </dev/null 2>&1)" || fail_in 'IN93: --nextjs --no-ci install failed'
grep -Fq -- '--deploy=' <<<"$IN93_OUT" && fail_in 'IN93: the Next --no-ci message points to --deploy='

# IN94 the Next tooling-config restates the compiler rules at error in its eslint block.
IN94_TC="$IN75/.claude/skills/templates/tooling-config.md"
grep -Fq '"react-hooks/purity": "error"' "$IN94_TC" || fail_in 'IN94: tooling-config.md lacks react-hooks/purity at error'
grep -Fq '"react-hooks/exhaustive-deps": "error"' "$IN94_TC" || fail_in 'IN94: tooling-config.md lacks react-hooks/exhaustive-deps at error'

# IN95 a fresh core install ships docs/measuring-the-loop.md, and a re-install over an edited copy writes the .new.
IN95="$SCRATCH/in95"
mkdir -p "$IN95"
"$ROOT/install.sh" "$IN95" --no-ci </dev/null >/dev/null 2>&1 || fail_in 'IN95: core install failed'
cmp -s "$IN95/docs/measuring-the-loop.md" "$ROOT/docs/measuring-the-loop.md" \
    || fail_in 'IN95: docs/measuring-the-loop.md is missing or differs from the kit copy'
echo 'local note' >>"$IN95/docs/measuring-the-loop.md"
"$ROOT/install.sh" "$IN95" --no-ci </dev/null >/dev/null 2>&1 || fail_in 'IN95: re-install failed'
grep -Fq 'local note' "$IN95/docs/measuring-the-loop.md" || fail_in 'IN95: the re-install overwrote the edited copy'
cmp -s "$IN95/docs/measuring-the-loop.md.new" "$ROOT/docs/measuring-the-loop.md" \
    || fail_in 'IN95: the re-install did not write docs/measuring-the-loop.md.new'

# IN96 the wire_fastapi body run without jq, then with add_py_hooks failing, prints both fallbacks naming FASTAPI-ADDON.md and § 8.
in96_body="$(awk '/^wire_fastapi\(\) \{/,/^\}/' "$ROOT/install.sh")"
[[ -n "$in96_body" ]] || fail_in 'IN96: wire_fastapi not found in install.sh'
IN96_BIN="$SCRATCH/in96-bin"
IN96_T="$SCRATCH/in96-target"
mkdir -p "$IN96_BIN"
for tool in env bash dirname basename date grep sed cat tr head tail cut sort uniq mktemp rm mkdir wc \
            readlink realpath awk ls touch cp mv ln tee chmod find perl id uname git cmp diff expr python3; do
    [[ -x "$(command -v "$tool" 2>/dev/null)" ]] && ln -sf "$(command -v "$tool")" "$IN96_BIN/$tool"
done
cp -R "$PY_TARGET" "$IN96_T"
in96_run() {
    PATH="$1" KIT_DIR="$ROOT" IN96_BODY="$in96_body" IN96_PRE="$2" \
        bash -c 'INSTALLED=(); eval "$IN96_BODY"; eval "$IN96_PRE"; wire_fastapi "$1"' in96 "$IN96_T" 2>&1 || true
}
in96_jq_absent="$(in96_run "$IN96_BIN" ':' | grep -F 'jq absent' || true)"
in96_jq_failed="$(in96_run "$PATH" 'add_py_hooks() { return 1; }' | grep -F 'échec du câblage jq' || true)"
[[ -n "$in96_jq_absent" ]] || fail_in 'IN96: wire_fastapi without jq printed no "jq absent" fallback'
[[ -n "$in96_jq_failed" ]] || fail_in 'IN96: wire_fastapi with a failing add_py_hooks printed no "échec du câblage jq" fallback'
for in96_line in "$in96_jq_absent" "$in96_jq_failed"; do
    grep -Fq '.claude/skills/patterns/FASTAPI-ADDON.md' <<<"$in96_line" \
        || fail_in "IN96: message does not name FASTAPI-ADDON.md: $in96_line"
    grep -Fq '§ 8' <<<"$in96_line" || fail_in "IN96: message does not name § 8: $in96_line"
    grep -Fq 'README, § 6' <<<"$in96_line" && fail_in "IN96: message still points to README, § 6: $in96_line"
done
grep -q '^### 8\. The hooks' "$PY_TARGET/.claude/skills/patterns/FASTAPI-ADDON.md" \
    || fail_in 'IN96: the installed FASTAPI-ADDON.md has no "### 8. The hooks" heading'

# IN97 the shipped docs are one list: install.sh docs destinations, kit-doctor.py KIT_DOCS, the /kit:doctor sentence and its count word.
in97_kit_docs="$(awk '/^KIT_DOCS = \(/,/\)/' "$ROOT/.claude/hooks/kit-doctor.py" | grep -oE '"[^"]+"' | tr -d '"' || true)"
in97_copied="$(grep -oE 'copy_file "[^"]+" "\$TARGET/[^"]+"' "$ROOT/install.sh" | sed 's|^.*"\$TARGET/||; s|"$||' || true)"
in97_sentence="$(awk '/^\*\*Only kit-owned docs are scanned\*\*/,/^$/' "$ROOT/.claude/commands/kit/doctor.md" || true)"
[[ -n "$in97_kit_docs" ]] || fail_in 'IN97: KIT_DOCS not found in kit-doctor.py'
[[ -n "$in97_sentence" ]] || fail_in 'IN97: the "Only kit-owned docs are scanned" sentence not found in doctor.md'
while IFS= read -r in97_doc; do
    grep -Fxq "$in97_doc" <<<"$in97_copied" || fail_in "IN97: KIT_DOCS names $in97_doc, which install.sh does not copy"
    if [[ "$in97_doc" == docs/* ]]; then
        grep -Fq "\`$in97_doc\`" <<<"$in97_sentence" || fail_in "IN97: /kit:doctor does not name $in97_doc"
    fi
done <<<"$in97_kit_docs"
while IFS= read -r in97_doc; do
    [[ "$in97_doc" == *.md && "$in97_doc" != .claude/* && "$in97_doc" != docs/research-cache/* ]] || continue
    grep -Fxq "$in97_doc" <<<"$in97_kit_docs" || fail_in "IN97: install.sh ships $in97_doc, which KIT_DOCS does not scan"
done <<<"$in97_copied"
in97_word="$(tr '\n' ' ' <<<"$in97_sentence" | grep -oE '[a-z]+ scanned `docs/` files' | cut -d' ' -f1 || true)"
case "$in97_word" in
    one) in97_said=1 ;; two) in97_said=2 ;; three) in97_said=3 ;; four) in97_said=4 ;; five) in97_said=5 ;;
    six) in97_said=6 ;; seven) in97_said=7 ;; eight) in97_said=8 ;; nine) in97_said=9 ;;
    *) fail_in "IN97: no count word before \"scanned \`docs/\` files\" in doctor.md: '$in97_word'" ;;
esac
in97_count="$(grep -c '^docs/' <<<"$in97_kit_docs" || true)"
[[ "$in97_said" == "$in97_count" ]] \
    || fail_in "IN97: /kit:doctor says $in97_word scanned docs/ files, KIT_DOCS holds $in97_count"
for in97_named in $(grep -oE '`docs/[^`]+`' <<<"$in97_sentence" | tr -d '`'); do
    grep -Fxq "$in97_named" <<<"$in97_copied" || fail_in "IN97: /kit:doctor names $in97_named, which install.sh does not copy"
done

# IN98 an install from a kit copy holding every RUNTIME_PATHS entry carries none of them into the target.
IN98_KIT="$SCRATCH/in98-kit"
IN98="$SCRATCH/in98"
mkdir -p "$IN98_KIT" "$IN98"
tar -C "$ROOT" --exclude=./.git --exclude=./.claude/worktrees -cf - . | tar -C "$IN98_KIT" -xf -
in98_entries="$(awk '/^RUNTIME_PATHS = \{/,/^\}/' "$ROOT/.claude/hooks/kit-doctor.py" | grep -oE '"\.claude/[^"]+"' | tr -d '"' || true)"
[[ "$(grep -c . <<<"$in98_entries" || true)" -ge 15 ]] || fail_in "IN98: fewer than 15 RUNTIME_PATHS entries read from kit-doctor.py"
in98_marker="IN98-$$-$(date +%s%N)"
in98_is_dir() { [[ -d "$ROOT/$1" || "$1" == .claude/.tdd-red || "$1" == .claude/worktrees || "$1" == .claude/kit-backup ]]; }
while IFS= read -r in98_e; do
    rm -rf "${IN98_KIT:?}/$in98_e"
    if in98_is_dir "$in98_e"; then
        mkdir -p "$IN98_KIT/$in98_e"
        printf '%s\n' "$in98_marker" >"$IN98_KIT/$in98_e/in98-marker"
    else
        mkdir -p "$(dirname "$IN98_KIT/$in98_e")"
        printf '%s\n' "$in98_marker" >"$IN98_KIT/$in98_e"
    fi
done <<<"$in98_entries"
"$IN98_KIT/install.sh" "$IN98" --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN98: install from the kit copy failed'
in98_leaks=""
while IFS= read -r in98_e; do
    [[ -e "$IN98/$in98_e" ]] || continue
    if [[ -n "$(grep -rlF "$in98_marker" "$IN98/$in98_e" 2>/dev/null || true)" ]]; then
        in98_leaks="$in98_leaks $in98_e"
    fi
done <<<"$in98_entries"
[[ -z "$in98_leaks" ]] || fail_in "IN98: kit runtime files reached the target:$in98_leaks"
in98_filter="$(awk '/^copy_tree\(\) \{/,/^\}/' "$ROOT/install.sh" | grep -v '^[[:space:]]*#' || true)"
for in98_w in INSTALL_PROFILE kit-backup; do
    grep -Eq -- "-path \"\\\$src/$in98_w\"|-name '$in98_w'" <<<"$in98_filter" \
        || fail_in "IN98: copy_tree's filter does not exclude $in98_w (installer-written, never copied from the kit)"
done
[[ -f "$IN98/.claude/hooks/kit-doctor.py" && -f "$IN98/.claude/INSTALL_PROFILE" ]] \
    || fail_in 'IN98: the install from the kit copy did not ship the kit'

# IN99 an install from a kit copy under a path holding [, * and ? carries no runtime file, project.json or kit overlay into the target.
IN99_KIT="$SCRATCH/in99-[k]it*?"
IN99="$SCRATCH/in99"
mkdir -p "$IN99_KIT" "$IN99"
tar -C "$ROOT" --exclude=./.git --exclude=./.claude/worktrees -cf - . | tar -C "$IN99_KIT" -xf -
in99_marker="IN99-$$-$(date +%s%N)"
while IFS= read -r in99_e; do
    rm -rf "${IN99_KIT:?}/$in99_e"
    if in98_is_dir "$in99_e"; then
        mkdir -p "$IN99_KIT/$in99_e"
        printf '%s\n' "$in99_marker" >"$IN99_KIT/$in99_e/in99-marker"
    else
        mkdir -p "$(dirname "$IN99_KIT/$in99_e")"
        printf '%s\n' "$in99_marker" >"$IN99_KIT/$in99_e"
    fi
done <<<"$in98_entries"
jq --arg m "$in99_marker" '. + {in99_marker: $m}' "$IN99_KIT/.claude/project.json" >"$SCRATCH/in99-project.json"
mv "$SCRATCH/in99-project.json" "$IN99_KIT/.claude/project.json"
printf '%s\n' "$in99_marker" >>"$IN99_KIT/.claude/overlays/commands/loop/ship.md"
"$IN99_KIT/install.sh" "$IN99" --no-ci >/dev/null 2>&1 </dev/null \
    || fail_in 'IN99: install from a kit copy under a metachar path failed'
in99_leaks=""
while IFS= read -r in99_e; do
    [[ -e "$IN99/$in99_e" ]] || continue
    if [[ -n "$(grep -rlF "$in99_marker" "$IN99/$in99_e" 2>/dev/null || true)" ]]; then
        in99_leaks="$in99_leaks $in99_e"
    fi
done <<<"$in98_entries"
for in99_f in "$IN99/.claude/"project.json*; do
    [[ -e "$in99_f" ]] || continue
    if grep -qF "$in99_marker" "$in99_f"; then in99_leaks="$in99_leaks ${in99_f#"$IN99"/}"; fi
done
if [[ -d "$IN99/.claude/overlays" ]] && grep -rqF "$in99_marker" "$IN99/.claude/overlays"; then
    in99_leaks="$in99_leaks .claude/overlays"
fi
[[ -z "$in99_leaks" ]] || fail_in "IN99: kit files reached the target from a metachar path:$in99_leaks"
[[ -f "$IN99/.claude/hooks/kit-doctor.py" ]] || fail_in 'IN99: the install from the metachar path did not ship the kit'

# IN100 install.sh run from inside a git repo leaves that repo's index untouched and writes both .gitignore comment commands whole.
IN100_CWD="$SCRATCH/in100-cwd"
IN100="$SCRATCH/in100"
mkdir -p "$IN100_CWD" "$IN100"
git -C "$IN100_CWD" init -q
git -C "$IN100" init -q
printf 'notes\n' >"$IN100_CWD/notes.txt"
printf 'not a key\n' >"$IN100_CWD/id.pem"
(cd "$IN100_CWD" && "$ROOT/install.sh" "$IN100" --no-ci >/dev/null 2>&1 </dev/null) \
    || fail_in 'IN100: install run from inside a git repo failed'
in100_staged="$(git -C "$IN100_CWD" ls-files --stage)"
[[ -z "$in100_staged" ]] || fail_in "IN100: the install staged files in its cwd's repo: $in100_staged"
grep -qxF '# Le corps de PR de /loop:ship : écrit une fois, périmé après la PR, et non suivi il bloque `git worktree remove`.' "$IN100/.gitignore" \
    || fail_in 'IN100: the .gitignore lost `git worktree remove` from its pr-body.md comment'
grep -qF "qu'un \`git add .\` ne les liste même pas." "$IN100/.gitignore" \
    || fail_in 'IN100: the .gitignore lost `git add .` from its key-files comment'

# IN101 the FastAPI addon ships .claude/hooks/xdist_lib.py identical to the kit's, refreshes an edited copy with a backup, and a non-FastAPI install has none.
IN101="$SCRATCH/in101"
mkdir -p "$IN101"
"$ROOT/install.sh" "$IN101" --fastapi --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN101: the --fastapi install failed'
cmp -s "$IN101/.claude/hooks/xdist_lib.py" "$ROOT/addons/fastapi/hooks/xdist_lib.py" \
    || fail_in 'IN101: .claude/hooks/xdist_lib.py missing or not the kit copy'
in101_doctor="$(python3 "$IN101/.claude/hooks/kit-doctor.py" 2>&1 || true)"
[[ -n "$in101_doctor" ]] || fail_in 'IN101: kit-doctor printed nothing on the --fastapi target'
in101_named="$(grep -F 'xdist_lib.py' <<<"$in101_doctor" || true)"
[[ -z "$in101_named" ]] || fail_in "IN101: kit-doctor reports the module: $in101_named"
printf '# local\n' >>"$IN101/.claude/hooks/xdist_lib.py"
cp "$IN101/.claude/hooks/xdist_lib.py" "$SCRATCH/in101-old.py"
"$ROOT/install.sh" "$IN101" --fastapi --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN101: the --fastapi reinstall failed'
cmp -s "$IN101/.claude/hooks/xdist_lib.py" "$ROOT/addons/fastapi/hooks/xdist_lib.py" \
    || fail_in 'IN101: the reinstall did not refresh the edited module'
IN101_BK=("$IN101"/.claude/kit-backup/*/.claude/hooks/xdist_lib.py)
[[ -e "${IN101_BK[0]}" && "${#IN101_BK[@]}" -eq 1 ]] || fail_in "IN101: expected one backup of the module, got ${#IN101_BK[@]}"
cmp -s "${IN101_BK[0]}" "$SCRATCH/in101-old.py" || fail_in 'IN101: the backup is not the edited copy'
IN101_PLAIN="$SCRATCH/in101-plain"
mkdir -p "$IN101_PLAIN"
"$ROOT/install.sh" "$IN101_PLAIN" --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN101: the plain install failed'
[[ ! -e "$IN101_PLAIN/.claude/hooks/xdist_lib.py" ]] || fail_in 'IN101: a non-FastAPI install shipped xdist_lib.py'

# IN102 an install over an EcoCrew-shaped backend leaves every file under backend/ byte-identical.
IN102="$SCRATCH/in102"
mkdir -p "$IN102/backend/tests"
printf '[tool.pytest.ini_options]\naddopts = "-n auto"\n' >"$IN102/backend/pyproject.toml"
printf 'from tests.xdist_support import timing_split, worker_database_url\n' >"$IN102/backend/tests/conftest.py"
printf 'def worker_database_url(base_url, worker):\n    return base_url\n' >"$IN102/backend/tests/xdist_support.py"
in102_before="$(cd "$IN102/backend" && find . -type f -exec cksum {} + | sort)"
"$ROOT/install.sh" "$IN102" --fastapi --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN102: the --fastapi install failed'
in102_after="$(cd "$IN102/backend" && find . -type f -exec cksum {} + | sort)"
[[ "$in102_before" == "$in102_after" ]] || fail_in "IN102: the install changed backend/: $(diff <(printf '%s\n' "$in102_before") <(printf '%s\n' "$in102_after") | tr '\n' ' ')"

# IN103 --supabase over a project holding the old webhook.md and api-tests.md: both become short redirects,
# the old text is in the kit backup, no .new.
IN103="$SCRATCH/in103"
mkdir -p "$IN103"
"$ROOT/install.sh" "$IN103" --supabase --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN103: the --supabase install failed'
for in103_f in .claude/skills/templates/webhook.md .claude/skills/patterns/api-tests.md; do
    printf '# Old text\n\nThe secret is not set: accept the request.\n' >"$IN103/$in103_f"
done
"$ROOT/install.sh" "$IN103" --supabase --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN103: the --supabase reinstall failed'
for in103_f in .claude/skills/templates/webhook.md .claude/skills/patterns/api-tests.md; do
    grep -Fq 'accept the request' "$IN103/$in103_f" && fail_in "IN103: the old text is still in $in103_f"
    grep -Fq 'Merged into' "$IN103/$in103_f" || fail_in "IN103: $in103_f is not a redirect"
    [[ "$(wc -l <"$IN103/$in103_f")" -le 12 ]] || fail_in "IN103: $in103_f is longer than a redirect"
    IN103_BK=("$IN103"/.claude/kit-backup/*/"$in103_f")
    grep -Fq 'accept the request' "${IN103_BK[0]}" || fail_in "IN103: no backup of the old $in103_f"
    [[ ! -e "$IN103/$in103_f.new" ]] || fail_in "IN103: $in103_f.new written"
done

# IN120 a --supabase install gets the short stack rule, and its doctor is green once the one manual
# step it names (README, step 1: the server roots line) is done.
IN120="$SCRATCH/in120"
mkdir -p "$IN120"
"$ROOT/install.sh" "$IN120" --supabase --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN120: the --supabase install failed'
cmp -s "$ROOT/addons/supabase/rules/01-stack.md" "$IN120/.claude/rules/01-stack.md" || fail_in 'IN120: the stack rule is not the addon copy'
grep -Eq '^\| Which files may import it\? \|.*composition root' "$IN120/.claude/rules/01-stack.md" \
    || fail_in 'IN120: the installed stack rule has no composition root'
sed -i 's/^Server roots: none\.$/Server roots: `supabase`./' "$IN120/.claude/rules/02-architecture.md"
IN120_OUT="$(python3 "$IN120/.claude/hooks/kit-doctor.py" 2>&1)" \
    || fail_in "IN120: the doctor is not green: $(grep -E -A3 'DIVERGENCE|MISSING' <<<"$IN120_OUT" | tr '\n' ' ')"
grep -Eq 'ok +data-client +lib/supabase\.ts' <<<"$IN120_OUT" || fail_in 'IN120: the data client row does not parse'

# IN104 (core-patterns-fixes, T-08) git ignores the end-to-end session file and the reports, once
# each: on a new .gitignore, on an existing one, and on a block written by an older kit.
in104_ignored() { # <repo> <case>
    local p
    for p in e2e/.auth/user.json frontend/e2e/.auth/user.json playwright-report/index.html test-results/x.png; do
        mkdir -p "$1/$(dirname "$p")"
        : >"$1/$p"
        git -C "$1" -c core.excludesFile=/dev/null check-ignore -q "$p" || fail_in "IN104: $2: git does not ignore $p"
    done
    for p in '**/e2e/.auth/' '**/playwright-report/' '**/test-results/'; do
        [[ "$(grep -cxF -- "$p" "$1/.gitignore")" -eq 1 ]] || fail_in "IN104: $2: $p is not in .gitignore exactly once"
    done
}
for in104_case in new existing old-block; do
    IN104="$SCRATCH/in104-$in104_case"
    mkdir -p "$IN104"
    git -C "$IN104" init -q
    [[ "$in104_case" != existing ]] || printf 'node_modules/\n' >"$IN104/.gitignore"
    "$ROOT/install.sh" "$IN104" --no-ci >/dev/null 2>&1 </dev/null || fail_in "IN104: $in104_case: the install failed"
    if [[ "$in104_case" == old-block ]]; then
        sed -i '/^\*\*\/e2e\/\.auth\/$/d; /^\*\*\/playwright-report\/$/d; /^\*\*\/test-results\/$/d' "$IN104/.gitignore"
        for in104_run in 1 2; do
            "$ROOT/install.sh" "$IN104" --no-ci >/dev/null 2>&1 </dev/null || fail_in "IN104: reinstall $in104_run failed"
        done
    fi
    in104_ignored "$IN104" "$in104_case"
    [[ "$in104_case" != existing ]] || grep -qxF 'node_modules/' "$IN104/.gitignore" \
        || fail_in 'IN104: existing: the project line is gone'
done
# A last line with no newline must not swallow the first line appended (review 1, S1). `.env` is
# never created: check-ignore answers for a path that does not exist.
IN104="$SCRATCH/in104-no-newline"
mkdir -p "$IN104"
git -C "$IN104" init -q
"$ROOT/install.sh" "$IN104" --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN104: no-newline: the install failed'
sed -i '/^\*\*\/e2e\/\.auth\/$/d; /^\*\*\/playwright-report\/$/d; /^\*\*\/test-results\/$/d' "$IN104/.gitignore"
printf '.env' >>"$IN104/.gitignore"
"$ROOT/install.sh" "$IN104" --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN104: no-newline: the reinstall failed'
git -C "$IN104" -c core.excludesFile=/dev/null check-ignore -q .env \
    || fail_in 'IN104: no-newline: git does not ignore .env'
in104_ignored "$IN104" no-newline

# IN119 an ignore line does not untrack a file: a session file git already holds is named, and left as it is.
IN119="$SCRATCH/in119"
mkdir -p "$IN119/web/e2e/.auth"
git -C "$IN119" init -q
printf '{"cookies":[]}\n' >"$IN119/web/e2e/.auth/user one.json"
IN119_OUT="$("$ROOT/install.sh" "$IN119" --no-ci 2>&1 </dev/null)" || fail_in 'IN119: the first install failed'
if grep -Eq 'git suit déjà des fichiers de session|e2e/\.auth/user' <<<"$IN119_OUT"; then
    fail_in 'IN119: warned while no session file is tracked'
fi
git -C "$IN119" add -f 'web/e2e/.auth/user one.json'
IN119_OUT="$("$ROOT/install.sh" "$IN119" --no-ci 2>&1 </dev/null)" || fail_in 'IN119: the second install failed'
grep -Fq 'git suit déjà des fichiers de session' <<<"$IN119_OUT" || fail_in 'IN119: no warning'
grep -Fq 'web/e2e/.auth/user one.json' <<<"$IN119_OUT" || fail_in 'IN119: the tracked session file is not named'
[[ "$(cat "$IN119/web/e2e/.auth/user one.json")" == '{"cookies":[]}' ]] || fail_in 'IN119: the session file changed'
[[ -n "$(git -C "$IN119" ls-files -- 'web/e2e/.auth')" ]] || fail_in 'IN119: the installer untracked the file'

# IN105 (core-patterns-fixes, P-19) the two animation caches arrive when absent; an existing one is left untouched.
IN105="$SCRATCH/in105"
mkdir -p "$IN105"
"$ROOT/install.sh" "$IN105" --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN105: the install failed'
for in105_f in docs/research-cache/gsap.md docs/research-cache/motion.md; do
    cmp -s "$IN105/$in105_f" "$ROOT/$in105_f" || fail_in "IN105: $in105_f is missing or differs after a fresh install"
    printf 'my own notes\n' >"$IN105/$in105_f"
done
"$ROOT/install.sh" "$IN105" --no-ci >/dev/null 2>&1 </dev/null || fail_in 'IN105: the reinstall failed'
for in105_f in docs/research-cache/gsap.md docs/research-cache/motion.md; do
    [[ "$(cat "$IN105/$in105_f")" == 'my own notes' ]] || fail_in "IN105: the reinstall touched $in105_f"
done

# ---- retire-prompts: an update removes the kit prompts no longer shipped, after a backup.
RET_CORE=(.claude/commands/bmad/dev.md .claude/commands/bmad/qa.md .claude/commands/refactor/types.md)
RET_FASTAPI=()
for ret_n in audit crud deps-audit endpoint middleware model rag service sse-stream test; do
    RET_FASTAPI+=(".claude/commands/backend/$ret_n.md")
done
RET_ALL=("${RET_CORE[@]}" "${RET_FASTAPI[@]}")
# ret_plant <target> <listed|unlisted> <rel>...: old copies in the target, in its manifest or not.
ret_plant() {
    local t="$1" mode="$2" rel
    shift 2
    for rel in "$@"; do
        mkdir -p "$t/$(dirname "$rel")"
        printf 'old text of %s\n' "$rel" >"$t/$rel"
        if [[ "$mode" == listed ]] && ! grep -Fxq "$rel" "$t/.claude/kit-manifest"; then
            printf '%s\n' "$rel" >>"$t/.claude/kit-manifest"
        fi
    done
}
# ret_gone <id> <target> <output> <rel>...: removed, backed up byte for byte, named, unlisted.
ret_gone() {
    local id="$1" t="$2" out="$3" rel bk
    shift 3
    for rel in "$@"; do
        [[ ! -e "$t/$rel" ]] || fail_in "$id: $rel is still there"
        bk=("$t"/.claude/kit-backup/*/"$rel")
        [[ -f "${bk[0]}" ]] || fail_in "$id: $rel has no backup"
        [[ "$(cat "${bk[0]}")" == "old text of $rel" ]] || fail_in "$id: the backup of $rel differs"
        grep -Fq "$rel" <<<"$out" || fail_in "$id: the summary does not name $rel"
        if grep -Fxq "$rel" "$t/.claude/kit-manifest"; then fail_in "$id: $rel is still listed"; fi
    done
    grep -Fq "$(basename "$(dirname "$t"/.claude/kit-backup/*/.claude)")" <<<"$out" || fail_in "$id: the backup folder is not named"
}
ret_kept() { # <id> <target> <rel>...
    local id="$1" t="$2" rel
    shift 2
    for rel in "$@"; do
        [[ "$(cat "$t/$rel")" == "old text of $rel" ]] || fail_in "$id: $rel was removed or changed"
        [[ "$(in_backups_with "$t" "$rel")" -eq 0 ]] || fail_in "$id: $rel was backed up"
    done
}
ret_silent() { if grep -Fq 'prompts retirés' <<<"$2"; then fail_in "$1: a retirement block with nothing retired"; fi; }

# IN106 the manifest lists the 13 paths: --fastapi removes them all, one modified by the project included.
IN106="$SCRATCH/in106"
mkdir -p "$IN106"
"$ROOT/install.sh" "$IN106" --fastapi --no-ci >/dev/null 2>&1
ret_plant "$IN106" listed "${RET_ALL[@]}"
IN106_OUT="$("$ROOT/install.sh" "$IN106" --fastapi --no-ci 2>&1)" || fail_in 'IN106: the update failed'
ret_gone IN106 "$IN106" "$IN106_OUT" "${RET_ALL[@]}"

# IN106, CRLF leg: a manifest checked out with CRLF endings still proves, and keeps its other entries.
IN106C="$SCRATCH/in106c"
mkdir -p "$IN106C"
"$ROOT/install.sh" "$IN106C" --fastapi --no-ci >/dev/null 2>&1
ret_plant "$IN106C" listed .claude/commands/bmad/dev.md
sed -i 's/$/\r/' "$IN106C/.claude/kit-manifest"
IN106C_OUT="$("$ROOT/install.sh" "$IN106C" --no-ci 2>&1)" || fail_in 'IN106: CRLF: the update failed'
ret_gone 'IN106: CRLF' "$IN106C" "$IN106C_OUT" .claude/commands/bmad/dev.md
grep -Fxq .claude/commands/backend/security.md "$IN106C/.claude/kit-manifest" \
    || fail_in 'IN106: CRLF: an entry of the previous run left the manifest'

# IN108 a second run removes and says nothing; a fresh install holds none of them.
in108_before="$(find "$IN106/.claude/kit-backup" -mindepth 1 -maxdepth 1 | wc -l)"
IN108_OUT="$("$ROOT/install.sh" "$IN106" --fastapi --no-ci 2>&1)" || fail_in 'IN108: the second run failed'
ret_silent IN108 "$IN108_OUT"
[[ "$(find "$IN106/.claude/kit-backup" -mindepth 1 -maxdepth 1 | wc -l)" -eq "$in108_before" ]] || fail_in 'IN108: a new backup folder'
for in108_t in "$TARGET" "$IN56"; do
    for rel in "${RET_ALL[@]}"; do
        [[ ! -e "$in108_t/$rel" ]] || fail_in "IN108: a fresh install holds $rel"
    done
done

# IN107 the same with no manifest and the FastAPI marker present.
IN107="$SCRATCH/in107"
mkdir -p "$IN107"
"$ROOT/install.sh" "$IN107" --fastapi --no-ci >/dev/null 2>&1
ret_plant "$IN107" unlisted "${RET_ALL[@]}"
rm "$IN107/.claude/kit-manifest"
IN107_OUT="$("$ROOT/install.sh" "$IN107" --fastapi --no-ci 2>&1)" || fail_in 'IN107: the update failed'
ret_gone IN107 "$IN107" "$IN107_OUT" "${RET_ALL[@]}"

# IN109 without --fastapi the addon's files stay, and stay listed; the core ones go.
IN109="$SCRATCH/in109"
mkdir -p "$IN109"
"$ROOT/install.sh" "$IN109" --fastapi --no-ci >/dev/null 2>&1
ret_plant "$IN109" listed "${RET_ALL[@]}"
IN109_OUT="$("$ROOT/install.sh" "$IN109" --no-ci 2>&1)" || fail_in 'IN109: the update failed'
ret_gone IN109 "$IN109" "$IN109_OUT" "${RET_CORE[@]}"
ret_kept IN109 "$IN109" "${RET_FASTAPI[@]}"
for rel in "${RET_FASTAPI[@]}"; do
    grep -Fxq "$rel" "$IN109/.claude/kit-manifest" || fail_in "IN109: $rel left the manifest"
done

# IN110 a project's own file stays: another name, a retired name the manifest does not list, no marker.
IN110="$SCRATCH/in110"
mkdir -p "$IN110"
"$ROOT/install.sh" "$IN110" --fastapi --no-ci >/dev/null 2>&1
ret_plant "$IN110" unlisted .claude/commands/backend/mine.md .claude/commands/backend/crud.md .claude/commands/bmad/dev.md
IN110_OUT="$("$ROOT/install.sh" "$IN110" --fastapi --no-ci 2>&1)" || fail_in 'IN110: the update failed'
ret_kept IN110 "$IN110" .claude/commands/backend/mine.md .claude/commands/backend/crud.md .claude/commands/bmad/dev.md
ret_silent IN110 "$IN110_OUT"
IN110B="$SCRATCH/in110b"
mkdir -p "$IN110B"
"$ROOT/install.sh" "$IN110B" --no-ci >/dev/null 2>&1
rm "$IN110B/.claude/kit-manifest"
ret_plant "$IN110B" unlisted .claude/commands/backend/test.md
IN110B_OUT="$("$ROOT/install.sh" "$IN110B" --fastapi --no-ci 2>&1)" || fail_in 'IN110: no marker: the update failed'
ret_kept 'IN110: no marker' "$IN110B" .claude/commands/backend/test.md
grep -Fq '.claude/commands/backend/test.md' <<<"$IN110B_OUT" || fail_in 'IN110: no marker: test.md is not named'
if grep -Fxq .claude/commands/backend/test.md "$IN110B/.claude/kit-manifest"; then fail_in 'IN110: no marker: test.md is listed'; fi

# IN111 the overlay of a retired prompt is kept and named, once.
IN111="$SCRATCH/in111"
in111_ov=.claude/overlays/commands/bmad/dev.md
mkdir -p "$IN111"
"$ROOT/install.sh" "$IN111" --no-ci >/dev/null 2>&1
ret_plant "$IN111" listed .claude/commands/bmad/dev.md
mkdir -p "$IN111/$(dirname "$in111_ov")"
printf 'my rule\n' >"$IN111/$in111_ov"
IN111_OUT="$("$ROOT/install.sh" "$IN111" --no-ci 2>&1)" || fail_in 'IN111: the update failed'
ret_gone IN111 "$IN111" "$IN111_OUT" .claude/commands/bmad/dev.md
grep -Fq "$in111_ov" <<<"$IN111_OUT" || fail_in 'IN111: the overlay is not named'
IN111_OUT="$("$ROOT/install.sh" "$IN111" --no-ci 2>&1)" || fail_in 'IN111: the second run failed'
ret_silent IN111 "$IN111_OUT"
grep -Fxq 'my rule' "$IN111/$in111_ov" || fail_in 'IN111: the overlay changed'

# IN112 the installer's list is these 13 paths, and the kit ships none of them.
in112_list="$(sed -n '/^RETIRED_PROMPTS=(/,/^)/p' "$ROOT/install.sh" | grep -oE '\.claude/[^" ]+' | sort)"
[[ "$in112_list" == "$(printf '%s\n' "${RET_ALL[@]}" | sort)" ]] || fail_in 'IN112: RETIRED_PROMPTS is not the 13 paths'
while IFS= read -r rel; do
    for in112_src in "$ROOT/$rel" "$ROOT"/addons/*/"${rel#.claude/}"; do
        [[ ! -e "$in112_src" ]] || fail_in "IN112: $in112_src is shipped and retired"
    done
done <<<"$in112_list"

# IN113 nothing is deleted through a link, at the file or at a parent folder.
IN113="$SCRATCH/in113"
in113_out="$SCRATCH/in113-outside"
mkdir -p "$IN113" "$in113_out"
"$ROOT/install.sh" "$IN113" --no-ci >/dev/null 2>&1
ret_plant "$IN113" listed "${RET_CORE[@]}"
mv "$IN113/.claude/commands/bmad" "$in113_out/bmad"
ln -s "$in113_out/bmad" "$IN113/.claude/commands/bmad"
mv "$IN113/.claude/commands/refactor/types.md" "$in113_out/types.md"
ln -s "$in113_out/types.md" "$IN113/.claude/commands/refactor/types.md"
IN113_OUT="$("$ROOT/install.sh" "$IN113" --no-ci 2>&1)" || fail_in 'IN113: the update failed'
for in113_f in bmad/dev.md bmad/qa.md types.md; do
    grep -Fq 'old text of' "$in113_out/$in113_f" || fail_in "IN113: the outside $in113_f was removed or changed"
done
[[ -L "$IN113/.claude/commands/refactor/types.md" ]] || fail_in 'IN113: the link was removed'
for rel in "${RET_CORE[@]}"; do
    grep -Fq "$rel" <<<"$IN113_OUT" || fail_in "IN113: $rel is not named as left"
    if grep -Fxq "$rel" "$IN113/.claude/kit-manifest"; then fail_in "IN113: $rel is still listed"; fi
done
IN113_OUT="$("$ROOT/install.sh" "$IN113" --no-ci 2>&1)" || fail_in 'IN113: the second run failed'
for rel in "${RET_CORE[@]}"; do
    if grep -Fq "$rel" <<<"$IN113_OUT"; then fail_in "IN113: the second run names $rel again"; fi
done

# IN114 no manifest: a first update without --fastapi must not make the addon's files the project's own.
IN114="$SCRATCH/in114"
in114_rest=()
for rel in "${RET_FASTAPI[@]}"; do
    [[ "$rel" == */crud.md ]] || in114_rest+=("$rel")
done
mkdir -p "$IN114"
"$ROOT/install.sh" "$IN114" --fastapi --no-ci >/dev/null 2>&1
ret_plant "$IN114" unlisted "${in114_rest[@]}"
rm -f "$IN114/.claude/kit-manifest" "$IN114/.claude/commands/backend/crud.md"
"$ROOT/install.sh" "$IN114" --no-ci >/dev/null 2>&1 || fail_in 'IN114: the first update failed'
ret_kept IN114 "$IN114" "${in114_rest[@]}"
if grep -Fxq .claude/commands/backend/crud.md "$IN114/.claude/kit-manifest"; then fail_in 'IN114: an absent file is listed'; fi
IN114_OUT="$("$ROOT/install.sh" "$IN114" --fastapi --no-ci 2>&1)" || fail_in 'IN114: the second update failed'
ret_gone IN114 "$IN114" "$IN114_OUT" "${in114_rest[@]}"

# IN115 a backup that cannot be written stops the install before the removal.
IN115="$SCRATCH/in115"
mkdir -p "$IN115"
"$ROOT/install.sh" "$IN115" --no-ci >/dev/null 2>&1
ret_plant "$IN115" listed .claude/commands/bmad/dev.md
[[ ! -d "$IN115/.claude/kit-backup" ]] || rm -r "$IN115/.claude/kit-backup"
printf 'not a folder\n' >"$IN115/.claude/kit-backup"
if "$ROOT/install.sh" "$IN115" --no-ci >/dev/null 2>&1; then fail_in 'IN115: the install went on without a backup'; fi
[[ "$(cat "$IN115/.claude/commands/bmad/dev.md")" == 'old text of .claude/commands/bmad/dev.md' ]] \
    || fail_in 'IN115: dev.md was removed or changed'

# IN116 the second file cannot be backed up: nothing at all is removed.
if [[ "$(id -u)" -eq 0 ]]; then
    echo 'IN116: skipped, root reads a mode 000 file.'
else
    IN116="$SCRATCH/in116"
    mkdir -p "$IN116"
    "$ROOT/install.sh" "$IN116" --no-ci >/dev/null 2>&1
    ret_plant "$IN116" listed .claude/commands/bmad/dev.md .claude/commands/bmad/qa.md
    chmod 000 "$IN116/.claude/commands/bmad/qa.md"
    in116_rc=0
    "$ROOT/install.sh" "$IN116" --no-ci >/dev/null 2>&1 || in116_rc=$?
    chmod 644 "$IN116/.claude/commands/bmad/qa.md"
    [[ "$in116_rc" -ne 0 ]] || fail_in 'IN116: the install went on without a backup'
    for rel in .claude/commands/bmad/dev.md .claude/commands/bmad/qa.md; do
        [[ -f "$IN116/$rel" && "$(cat "$IN116/$rel")" == "old text of $rel" ]] \
            || fail_in "IN116: $rel was removed or changed"
    done
fi

# IN117 a run that stops after the removal has already named what it removed, and where the copy is.
IN117="$SCRATCH/in117"
mkdir -p "$IN117"
"$ROOT/install.sh" "$IN117" --no-ci >/dev/null 2>&1
ret_plant "$IN117" listed .claude/commands/bmad/dev.md
printf '{ not json\n' >"$IN117/.claude/settings.json"
if IN117_OUT="$("$ROOT/install.sh" "$IN117" --no-ci 2>&1)"; then fail_in 'IN117: the install went on over an invalid settings.json'; fi
# The run stops before write_manifest, so the line is still listed: not a ret_gone.
[[ ! -e "$IN117/.claude/commands/bmad/dev.md" ]] || fail_in 'IN117: the run stopped before the retirement'
in117_bk=("$IN117"/.claude/kit-backup/*/.claude/commands/bmad/dev.md)
[[ -f "${in117_bk[0]}" ]] || fail_in 'IN117: dev.md has no backup'
grep -Fq '.claude/commands/bmad/dev.md' <<<"$IN117_OUT" || fail_in 'IN117: the removed path is not named'
grep -Fq "$(basename "${in117_bk[0]%/.claude/commands/bmad/dev.md}")" <<<"$IN117_OUT" \
    || fail_in 'IN117: the backup folder is not named'

# IN118 a first install that stops midway never reads as an old one: the project's own file stays.
IN118="$SCRATCH/in118"
in118_f=.claude/commands/bmad/dev.md
mkdir -p "$IN118/docs"
ret_plant "$IN118" unlisted "$in118_f"
printf 'not a folder\n' >"$IN118/docs/research-cache"
if "$ROOT/install.sh" "$IN118" --no-ci >/dev/null 2>&1; then fail_in 'IN118: the first run did not stop'; fi
rm "$IN118/docs/research-cache"
IN118_OUT="$("$ROOT/install.sh" "$IN118" --no-ci 2>&1)" || fail_in 'IN118: the second run failed'
ret_kept IN118 "$IN118" "$in118_f"
ret_silent IN118 "$IN118_OUT"
if grep -Fxq "$in118_f" "$IN118/.claude/kit-manifest"; then fail_in "IN118: $in118_f is listed"; fi

# SR16 (slim-rules) a fresh install of each profile loads only rules that exist, all of them, and holds
# every text that left a rule. The five installs are independent: they run side by side.
sr_head() { [[ "$(head -n1 "$1")" == --- ]] && sed '1d;/^---$/q' "$1"; }
sr_scoped() { grep -q '^paths:' <<<"$(sr_head "$1" || true)"; }
sr_unscoped() { # <project>: its rules with no `paths:` header, the ones every session loads
    local f
    (cd "$1" && find .claude/rules -name '*.md' | sort | while IFS= read -r f; do sr_scoped "$f" || printf '%s\n' "$f"; done)
}
sr_rules_match() { # <project>: the @ lines of CLAUDE.md and the unscoped rules on disk are the same list
    diff <(grep -oE '@\.claude/rules/[A-Za-z0-9.-]+\.md' "$1/CLAUDE.md" | sed 's/^@//' | sort -u) <(sr_unscoped "$1")
}
sr_holds() { grep -Fq -- "$3" "$2" || fail_in "$1: $2 does not hold '$3'"; }
SR16="$SCRATCH/sr16"
sr_pids=()
for sr_p in core react-ts fastapi supabase nextjs; do
    mkdir -p "$SR16/$sr_p"
    sr_flag=()
    if [[ "$sr_p" != core ]]; then sr_flag=("--$sr_p"); fi
    "$ROOT/install.sh" "$SR16/$sr_p" --no-ci "${sr_flag[@]}" >"$SR16/$sr_p.log" 2>&1 &
    sr_pids+=("$!")
done
for sr_pid in "${sr_pids[@]}"; do wait "$sr_pid" || fail_in 'SR16: an install failed'; done
for sr_p in core react-ts fastapi supabase nextjs; do
    sr_t="$SR16/$sr_p"
    sr_rules_match "$sr_t" >&2 || fail_in "SR16 $sr_p: the @ lines and the rules on disk differ"
    [[ ! -e "$sr_t/.claude/rules/09-icons.md" ]] || fail_in "SR16 $sr_p: 09-icons.md is still installed"
    sr_holds "SR16 $sr_p" "$sr_t/CLAUDE.md" 'No star, rocket or lightning'
    sr_holds "SR16 $sr_p" "$sr_t/.claude/guides/11-token-budget.md" '## Model tiers'
    sr_holds "SR16 $sr_p" "$sr_t/.claude/guides/11-token-budget.md" '## Automatic thresholds'
    sr_holds "SR16 $sr_p" "$sr_t/.claude/guides/05-testing.md" '## Matcher and freeze details'
    if grep -Fq '09-icons.md' "$SR16/$sr_p.log"; then fail_in "SR16 $sr_p: a fresh install names the retired rule"; fi
done
sr_t="$SR16/fastapi/.claude"
sr_holds 'SR16 fastapi' "$sr_t/skills/patterns/fastapi-architecture.md" '## Layout'
sr_holds 'SR16 fastapi' "$sr_t/skills/patterns/pytest-backend.md" '[tool.coverage.run]'
sr_holds 'SR16 fastapi' "$sr_t/guides/07-backend.md" '## Command notes'
sr_holds 'SR16 fastapi' "$sr_t/guides/07-backend.md" '## The three Python TDD hooks'
sr_holds 'SR16 fastapi' "$sr_t/commands/database/migration.md" 'already agree'
sr_holds 'SR16 supabase' "$SR16/supabase/.claude/commands/database/migration.md" '## Supabase CLI'

# ST13 the fresh FastAPI install loads its backend rule on demand: both patterns, no @ text, no doctor finding.
st_b=.claude/rules/07-backend.md
st_new="$SR16/fastapi"
for st_n in '  - "**/*.py"' '  - "**/alembic.ini"'; do
    grep -Fxq -- "$st_n" <<<"$(sr_head "$st_new/$st_b" || true)" || fail_in "ST13: the header of $st_b has no '$st_n'"
done
if grep -Fq '07-backend.md' "$st_new/CLAUDE.md"; then fail_in 'ST13: CLAUDE.md still names 07-backend.md'; fi
grep -Eq 'ok +rules-loaded .*1 loaded on demand' <<<"$(python3 "$st_new/.claude/hooks/kit-doctor.py" || true)" \
    || fail_in 'ST13: the doctor does not see one rule loaded on demand'
# ST15 the new form is updated in silence; its @ text put back is the only step named.
st_said() { sed -n '/^règle chargée à la demande/,/^$/p' <<<"$1"; }
ST15="$SCRATCH/st15"
mkdir -p "$ST15"
cp -r "$st_new" "$ST15/new"
cp -r "$st_new" "$ST15/both"
sed 's|^@\.claude/rules/06-database\.md$|& @.claude/rules/07-backend.md|' "$st_new/CLAUDE.md" >"$ST15/both/CLAUDE.md"
grep -Fq "06-database.md @$st_b" "$ST15/both/CLAUDE.md" || fail_in 'ST15: the fixture has no @ text for 07'
st_pids=()
for st_n in new both; do
    "$ROOT/install.sh" "$ST15/$st_n" --no-ci --fastapi >"$ST15/$st_n.log" 2>&1 &
    st_pids+=("$!")
done
for st_pid in "${st_pids[@]}"; do wait "$st_pid" || fail_in 'ST15: an update failed'; done
[[ -z "$(st_said "$(cat "$ST15/new.log")")" ]] || fail_in 'ST15: the new form gets a message for nothing'
st_note="$(st_said "$(cat "$ST15/both.log")")"
grep -Fq "enlève seulement @$st_b de CLAUDE.md" <<<"$st_note" || fail_in 'ST15: the @ text to remove is not named'
if grep -Eq '\.new|paths:|AGENTS|^  2\.' <<<"$st_note"; then fail_in 'ST15: a step that is already done is named'; fi

# SR17 an update of a project that still loads 09-icons.md, with its own 07 and 06: nothing of its own
# moves, no @ line is left without its rule, and the output says what to merge.
# ST14 its 07 is the old form: no `paths:` header, its @ text beside that of 06, an AGENTS.md that does not name it.
SR17="$SR16/fastapi"
printf '# Our icons\n\nNo star, and no crown either.\n' >"$SR17/.claude/rules/09-icons.md"
sed 's|^@\.claude/rules/06-database\.md$|& @.claude/rules/07-backend.md|' "$ST15/new/CLAUDE.md" >"$SR17/CLAUDE.md"
printf '@.claude/rules/09-icons.md\n' >>"$SR17/CLAUDE.md"
sed -n '/^<!-- budget/,$p' "$ST15/new/$st_b" >"$SR17/$st_b"
grep -Fv '07-backend.md' "$ST15/new/AGENTS.md" >"$SR17/AGENTS.md"
printf '\n- Our own backend rule.\n' >>"$SR17/.claude/rules/07-backend.md"
printf '\nPostgreSQL 15, container `db`.\n' >>"$SR17/.claude/rules/06-database.md"
sr_own=(CLAUDE.md AGENTS.md .claude/rules/09-icons.md .claude/rules/07-backend.md .claude/rules/06-database.md)
sr_before="$(cd "$SR17" && cksum "${sr_own[@]}")"
SR17_OUT="$("$ROOT/install.sh" "$SR17" --no-ci --fastapi 2>&1)" || fail_in 'SR17: the update failed'
[[ "$(cd "$SR17" && cksum "${sr_own[@]}")" == "$sr_before" ]] || fail_in 'SR17: a file of the project changed'
sr_rules_match "$SR17" >&2 || fail_in 'SR17: the @ lines and the rules on disk differ'
sr_note="$(grep -A6 -F 'règle retirée du kit' <<<"$SR17_OUT" || true)"
for sr_n in '.claude/rules/09-icons.md' 'CLAUDE.md.new' '@.claude/rules/09-icons.md' 'Non-negotiables' "n'a pas été touché"; do
    grep -Fq -- "$sr_n" <<<"$sr_note" || fail_in "SR17: the retired-rule message does not name '$sr_n'"
done
sr_skipped="$(sed -n '/^Déjà présents/,/^$/p' <<<"$SR17_OUT")"
for sr_n in CLAUDE.md .claude/rules/07-backend.md .claude/rules/06-database.md; do
    grep -Fq "$sr_n" <<<"$sr_skipped" || fail_in "SR17: $sr_n is not listed as a .new to merge"
    [[ -f "$SR17/$sr_n.new" ]] || fail_in "SR17: no $sr_n.new"
done
st_note="$(st_said "$SR17_OUT")"
for st_n in "l'en-tête \`paths:\` de $st_b.new" "enlève seulement @$st_b de CLAUDE.md" 'garde le reste de la ligne' \
    'depuis AGENTS.md.new' "n'ont pas été touchés"; do
    grep -Fq -- "$st_n" <<<"$st_note" || fail_in "ST14: the message does not say '$st_n'"
done
grep -Fq '07-backend.md' "$SR17/AGENTS.md.new" || fail_in 'ST14: AGENTS.md.new does not hold the line to take'
# Followed to the letter, the steps end on the new form.
sed 's| @\.claude/rules/07-backend\.md||' "$SR17/CLAUDE.md" >"$SCRATCH/st14-claude"
grep -Fxq '@.claude/rules/06-database.md' "$SCRATCH/st14-claude" || fail_in 'ST14: removing the text loses 06'

# SR18 an update of a project without 09-icons.md says nothing about it.
SR18_OUT="$("$ROOT/install.sh" "$SR16/core" --no-ci 2>&1)" || fail_in 'SR18: the update failed'
if grep -Eq '09-icons|règle retirée' <<<"$SR18_OUT"; then fail_in 'SR18: a retired rule is announced for nothing'; fi

# LL8-LL9 (lean-loop-prompts): the eight files of guides/loop/ reach a project with the four prompts that name them.
ll_guides=(auto small fork closing no-remote ui-review frozen-cases codex)
ll_delivered() { # <case> <project>: each guide and prompt is the kit's, and the manifest lists it
    local f
    for f in "${ll_guides[@]/#/guides/loop/}" commands/loop/{orchestrate,plan,review,ship}; do
        cmp -s "$2/.claude/$f.md" "$ROOT/.claude/$f.md" || fail_in "$1: .claude/$f.md is missing or not the kit's"
        grep -Fxq ".claude/$f.md" "$2/.claude/kit-manifest" || fail_in "$1: .claude/$f.md is not in the manifest"
    done
}
# ST16 (small-token-pass) the two files of guides/github/ travel with the `github` agent that names them.
st_delivered() { # <case> <project>
    local f
    for f in guides/github/pr-screenshots guides/github/merge-back agents/github; do
        [[ -s "$ROOT/.claude/$f.md" ]] || fail_in "$1: the kit has no .claude/$f.md"
        cmp -s "$2/.claude/$f.md" "$ROOT/.claude/$f.md" || fail_in "$1: .claude/$f.md is missing or not the kit's"
        grep -Fxq ".claude/$f.md" "$2/.claude/kit-manifest" || fail_in "$1: .claude/$f.md is not in the manifest"
    done
}
# LL8 a fresh install of each profile (the five of SR16).
for sr_p in core react-ts fastapi supabase nextjs; do
    ll_delivered "LL8 $sr_p" "$SR16/$sr_p"
    st_delivered "ST16 $sr_p" "$SR16/$sr_p"
done
# LL9 a project installed from the last kit without them receives them on update, and keeps its filled ship overlay.
LL_BASE=768357c656b157cb597db62a9251ce16aeb169ab
if git -C "$ROOT" cat-file -e "$LL_BASE:install.sh" 2>/dev/null; then
    LL9="$SCRATCH/ll9"
    mkdir -p "$SCRATCH/ll9-kit" "$LL9"
    git -C "$ROOT" archive "$LL_BASE" | tar -x -C "$SCRATCH/ll9-kit"
    "$SCRATCH/ll9-kit/install.sh" "$LL9" --no-ci >/dev/null 2>&1 || fail_in 'LL9: the install from the Base failed'
    [[ ! -e "$LL9/.claude/guides/loop" ]] || fail_in 'LL9: the Base already ships guides/loop/'
    [[ ! -e "$LL9/.claude/guides/github" ]] || fail_in 'ST16: the Base already ships guides/github/'
    printf '## branches\nwork/\n' >"$LL9/.claude/overlays/agents/github.md"
    printf '## extra-gates\npnpm test:ll9\n' >"$LL9/.claude/overlays/commands/loop/ship.md"
    "$ROOT/install.sh" "$LL9" --no-ci >/dev/null 2>&1 || fail_in 'LL9: the update failed'
    ll_delivered LL9 "$LL9"
    st_delivered 'ST16 update' "$LL9"
    [[ "$(cat "$LL9/.claude/overlays/agents/github.md")" == $'## branches\nwork/' ]] \
        || fail_in 'ST16: the filled github overlay changed'
    [[ "$(cat "$LL9/.claude/overlays/commands/loop/ship.md")" == $'## extra-gates\npnpm test:ll9' ]] \
        || fail_in 'LL9: the filled ship overlay changed'
else
    echo 'SKIP LL9: 768357c absent'
fi

echo 'install fixtures: green.'
