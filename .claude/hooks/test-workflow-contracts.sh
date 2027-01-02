#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DEBUG="$ROOT/.claude/commands/loop/debug.md"
PLAN="$ROOT/.claude/commands/loop/plan.md"
CRITIC="$ROOT/.claude/agents/plan-critic.md"
PRODUCT="$ROOT/.claude/commands/loop/product.md"
ORCHESTRATE="$ROOT/.claude/commands/loop/orchestrate.md"
REVIEW="$ROOT/.claude/commands/loop/review.md"
SMALL="$ROOT/.claude/commands/loop/small.md"
SHIP="$ROOT/.claude/commands/loop/ship.md"
TRACKS="$ROOT/.claude/commands/loop/tracks.md"
WORKTREES="$ROOT/.claude/guides/10-worktrees.md"
GITHUB_AGENT="$ROOT/.claude/agents/github.md"
RESEARCH="$ROOT/.claude/commands/loop/research.md"
SPIKE="$ROOT/.claude/commands/loop/spike.md"
RECIPE="$ROOT/.claude/commands/kit/recipe.md"
# The rare branches of the four big loop prompts (LL1-LL11, at the end of this file).
G_AUTO="$ROOT/.claude/guides/loop/auto.md"
G_SMALL="$ROOT/.claude/guides/loop/small.md"
G_FORK="$ROOT/.claude/guides/loop/fork.md"
G_CLOSING="$ROOT/.claude/guides/loop/closing.md"
G_SHOTS="$ROOT/.claude/guides/github/pr-screenshots.md"
G_MERGE="$ROOT/.claude/guides/github/merge-back.md"
G_FROZEN="$ROOT/.claude/guides/loop/frozen-cases.md"
G_UI="$ROOT/.claude/guides/loop/ui-review.md"
G_LOCAL="$ROOT/.claude/guides/loop/no-remote.md"

grep -Fq 'No fix is written or' "$DEBUG"
grep -Fq 'least two candidate causes' "$DEBUG"
grep -Fq 'LOOPKIT_DEBUG' "$DEBUG"
grep -Fq 'Pipeline` = `BUG`' "$DEBUG"

grep -Fq 'model: inherit' "$CRITIC"
grep -Fq 'completeness:' "$CRITIC"
grep -Fq 'quality:' "$CRITIC"
grep -Fq 'Never average' "$CRITIC"
grep -Fq 'PLAN CRITIC GATE' "$PLAN"
grep -Fq 'Critical/Major claim to a `verifier`' "$PLAN"

grep -Fq '`BUG` (a reproduced defect)' "$PRODUCT"
grep -Fq 'BLOCKED — <gate> failed 3x : <reason>' "$ORCHESTRATE"
grep -Fq 'never start a fourth attempt' "$ORCHESTRATE"

grep -Fq 'at most **3** items' "$REVIEW"
grep -Fq 'On `economy`, stay silent' "$REVIEW"
grep -Fq 'answer: indeterminate' "$SPIKE"
grep -Fq 'one search and two' "$SPIKE"
grep -Fq 'no board line' "$SPIKE"
grep -Fq 'exactly one citation' "$RECIPE"
grep -Fq 'automatic' "$RECIPE"

INTERFACE="$ROOT/.claude/commands/loop/interface.md"
DESIGNER="$ROOT/.claude/agents/designer.md"
skip_line=$(grep -nF 'Skip first' "$REVIEW" | head -1 | cut -d: -f1)
look_line=$(grep -nF '`.claude/guides/loop/ui-review.md`, "Stage 0"' "$REVIEW" | head -1 | cut -d: -f1)
[ -n "$skip_line" ] && [ -n "$look_line" ] && [ "$skip_line" -lt "$look_line" ]
ui_stage0="$(sed -n '/^## Stage 0$/,/^## E2E$/p' "$G_UI")"
grep -Fq 'pnpm dlx impeccable detect' <<<"$ui_stage0"
grep -Fq 'an Impeccable failure is a gap in the gate, never clean' <<<"$ui_stage0"
grep -Fq 'Impeccable findings bypass stage 2' <<<"$ui_stage0"
grep -Fq 'any exit other than 0 or 2 is a gap' <<<"$ui_stage0"
grep -Fq 'an exit 0 that scanned nothing is not' <<<"$ui_stage0"
grep -Fq '22.18' <<<"$ui_stage0"
if grep -Fq 'impeccable install' "$REVIEW" "$G_UI"; then exit 1; fi
if grep -Fiq 'impeccable' "$ROOT/.claude/commands/loop/ship.md"; then exit 1; fi
if grep -Fiq 'impeccable' <<<"$(sed -n '/^## Ship$/,$p' "$G_UI")"; then exit 1; fi
grep -Fq 'Impeccable is never a ship gate' <<<"$ui_stage0"
grep -Fq 'Playwright stays the flow proof' <<<"$ui_stage0"
grep -Fq 'impeccable' "$DESIGNER"
grep -Fq 'frontend-design' "$DESIGNER"
grep -Fq 'Impeccable, loaded by `designer`' "$INTERFACE"
grep -Fq 'only on a UI feature' "$ORCHESTRATE"
grep -Fq 'only on a UI feature' "$PLAN"
[ "$(ls "$ROOT"/.claude/commands/loop/*.md | wc -l)" -eq 13 ]
for f in PRODUCT.md DESIGN.md; do
  [ "$(wc -l < "$ROOT/$f")" -le 10 ]
done
grep -Fq 'docs/product/brief.md' "$ROOT/PRODUCT.md"
grep -Fq 'docs/design-system.md' "$ROOT/DESIGN.md"
grep -Fq 'Impeccable' "$ROOT/docs/Claude_Workflows.md"
grep -Fq '22.18' "$ROOT/docs/ADAPTATION.md"
grep -Fq 'impeccable init' "$ROOT/docs/ADAPTATION.md"

PATTERNS="$ROOT/.claude/skills/patterns"
MOTION="$PATTERNS/motion.md"
GSAP="$PATTERNS/gsap.md"
REVIEWER="$ROOT/.claude/guides/review/ui.md"
grep -Fq '.claude/guides/review/ui.md' "$ROOT/.claude/agents/reviewer.md"
STACK="$ROOT/.claude/rules/01-stack.md"
SPEC="$ROOT/.claude/commands/loop/spec.md"
[ -f "$MOTION" ] && [ -f "$GSAP" ]
grep -Fq '../patterns/motion.md' "$ROOT/.claude/skills/project-rules/SKILL.md"
grep -Fq '../patterns/gsap.md' "$ROOT/.claude/skills/project-rules/SKILL.md"
grep -Fq 'Motion: gsap - <reason>' "$SPEC"
grep -Fq 'Motion: gsap' "$STACK"
grep -Fq 'Animation conformance' "$REVIEWER"
grep -Fq 'GSAP not requested by the spec or design.md is Major' "$REVIEWER"
grep -Fq 'both libraries in one component (Motion and GSAP) is Major' "$REVIEWER"
grep -Fq 'an animated feature without `prefers-reduced-motion` handling is Major' "$REVIEWER"
grep -Fq 'prefers-reduced-motion' "$REVIEWER"
grep -Fq 'Acceptance criteria for animated features' "$MOTION"
grep -Fq 'prefers-reduced-motion' "$MOTION"
grep -Fq 'prefers-reduced-motion' "$PATTERNS/a11y.md"
grep -Fq 'still animates opacity' "$MOTION"
grep -Fq 'Standard no charge' "$GSAP"
grep -Fq 'Webflow' "$GSAP"
grep -Fq 'dynamic import' "$GSAP"
grep -Fq 'never in the same component' "$GSAP"
[ "$(wc -l < "$STACK")" -le 45 ]
if grep -Fq 'patterns/motion' "$ROOT/CLAUDE.md"; then exit 1; fi
grep -Fq 'ne juge pas le mouvement' "$ROOT/docs/Claude_Workflows.md"
grep -Fq 'motifs de code connus' "$ROOT/docs/Claude_Workflows.md"
grep -Fq 'patterns/motion.md' "$ROOT/docs/ADAPTATION.md"
grep -Fq 'motifs de code connus' "$ROOT/docs/ADAPTATION.md"
[ ! -e "$ROOT/package.json" ]
for f in "$MOTION" "$GSAP" "$STACK"; do
  if grep -Eq 'motion@|gsap@|[0-9]+\.[0-9]+\.[0-9]+' "$f"; then exit 1; fi
done

# workflow.py sets the session's model and effort unless the caller already did;
# `--critical` is the launcher's own flag and never reaches claude.
WF_SCRATCH="$(mktemp -d)"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$@" > "%s/args"\n' "$WF_SCRATCH" > "$WF_SCRATCH/claude"
chmod +x "$WF_SCRATCH/claude"
cp "$ROOT/workflow.py" "$WF_SCRATCH/workflow.py"
wf_args() { CLAUDE_WORKFLOW_CLAUDE_BIN="$WF_SCRATCH/claude" python3 "$WF_SCRATCH/workflow.py" "$@" </dev/null >/dev/null 2>&1; tr '\n' ' ' < "$WF_SCRATCH/args"; }
[[ "$(wf_args)" == "--model opus --effort medium " ]]
# ST4 `--critical` leaves the session at medium; ST5 an explicit effort wins, whatever the order.
[[ "$(wf_args --critical)" == "--model opus --effort medium " ]] || { echo 'ST4: --critical must keep the session at medium' >&2; exit 1; }
for wf_line in '--critical --effort high' '--effort high --critical'; do
    # shellcheck disable=SC2086  # split on purpose: one word per argument
    [[ "$(wf_args $wf_line)" == "--model opus --effort high " ]] || { echo "ST5: $wf_line" >&2; exit 1; }
done
[[ "$(wf_args --critical --effort=high)" == "--model opus --effort=high " ]] || { echo 'ST5: --effort=high' >&2; exit 1; }
[[ "$(wf_args --model sonnet -c)" == "--effort medium --model sonnet -c " ]]
[[ "$(wf_args --effort low)" == "--model opus --effort low " ]]
# ST6 one line says so, only when `--critical` changes nothing the caller asked for.
wf_says() { CLAUDE_WORKFLOW_CLAUDE_BIN="$WF_SCRATCH/claude" python3 "$WF_SCRATCH/workflow.py" "$@" </dev/null 2>/dev/null | grep -Fxc "[workflow] --critical ne change plus l'effort de la session (medium) : les gates et l'audit de sécurité restent en high. Pour la session : --effort high." || true; }
[[ "$(wf_says --critical)" == 1 ]] || { echo 'ST6: --critical must print its line once' >&2; exit 1; }
[[ "$(wf_says)$(wf_says --critical --effort high)$(wf_says --critical --effort=low)$(wf_says --effort high)" == 0000 ]] \
    || { echo 'ST6: the line is only for --critical without --effort' >&2; exit 1; }
rm -r "$WF_SCRATCH"

# The supervisor and the Codex launcher run on a scratch project: a copy of both
# scripts, a git repo, fake `claude` and `codex` binaries. Nothing is written in
# this repo's docs/work, which the real supervisor reads.
WS="$(mktemp -d)"
trap 'rm -rf -- "$WS"' EXIT
# No fake session writes a restart request here: a saturation ends it at once, the wait has its own cases (PR30-PR51).
export CLAUDE_WORKFLOW_RESTART_WAIT=0
mkdir -p "$WS/bin" "$WS/.claude"
cp "$ROOT/workflow.py" "$ROOT/codex-handoff.sh" "$WS/"
cp "$ROOT/.claude/workflow-routing.yml" "$WS/.claude/"
git -C "$WS" init -q
git -C "$WS" -c user.email=t@t -c user.name=t commit -q --allow-empty -m base --date '2000-01-01T00:00:00'
GIT_COMMITTER_DATE='2000-01-01T00:00:00' git -C "$WS" -c user.email=t@t -c user.name=t commit -q --amend --allow-empty -m base --date '2000-01-01T00:00:00'
cat > "$WS/bin/codex" <<FAKE
#!/usr/bin/env bash
[[ "\$1" == --version ]] && exit 0
printf '%s\n' "\$*" >> "$WS/codex-calls"
FAKE
cat > "$WS/bin/claude" <<FAKE
#!/usr/bin/env bash
[[ -e "$WS/docs/b6-int" ]] && trap 'exit 7' INT
printf '%s\n' "\$*" >> "$WS/claude-calls"
[[ -e "$WS/block-on-run" ]] && printf '{"version":1,"blocked":true,"blocked_at":"2026-11-23T00:00:00Z"}\n' > "$WS/.claude/.loop-record.json"
[[ -e "$WS/unblock-on-run" ]] && printf '{"version":1,"slug":"feat"}\n' > "$WS/.claude/.loop-record.json"
[[ -e "$WS/say-limit" ]] && { echo "usage: 95%"; sleep 1; echo "usage limit reached"; touch "$WS/.claude/.restart-ready"; read -r -t 5 _ || true; exit 0; }
if [[ ! -e "$WS/saturated-once" || -e "$WS/always-saturate" ]]; then
    touch "$WS/saturated-once" "$WS/.claude/.restart-ready"
    read -r -t 5 _ || true
fi
exit 0
FAKE
chmod +x "$WS/bin/codex" "$WS/bin/claude"
reset_ws() { rm -rf -- "$WS/docs" "$WS/codex-calls" "$WS/claude-calls" "$WS/saturated-once" "$WS/always-saturate" "$WS/say-limit" \
    "$WS/block-on-run" "$WS/unblock-on-run" "$WS/stderr" "$WS/.claude/.loop-record.json"; mkdir -p "$WS/docs/work/feat"; }
cx() { rm -f "$WS/codex-calls"; PATH="$WS/bin:$PATH" "$WS/codex-handoff.sh" "$@" </dev/null >/dev/null 2>&1; }
sup() { rm -f "$WS/claude-calls" "$WS/saturated-once"; PATH="$WS/bin:$PATH" CLAUDE_WORKFLOW_CLAUDE_BIN="$WS/bin/claude" python3 "$WS/workflow.py" "$@" </dev/null >/dev/null 2>&1; }
H="$WS/docs/work/feat/handoff.md"

# codex-handoff.sh: routed model, E16 (offline gates only), E17 (stale handoff).
reset_ws
printf '# plan\n' > "$WS/docs/work/feat/plan.md"; touch -d '1 hour ago' "$WS/docs/work/feat/plan.md"
printf -- '---\nphase: execute\ncodex_safe: yes   # yes only when every gate of this step runs offline\n---\n# Handoff\n' > "$H"
cx docs/work/feat/handoff.md execute-green
grep -q -- '-m gpt-5.6-terra' "$WS/codex-calls"
grep -q -- 'model_reasoning_effort=low' "$WS/codex-calls"
printf -- '---\nphase: execute\ncodex_safe: no\n---\n# Handoff\n' > "$H"
if cx docs/work/feat/handoff.md execute-green; then exit 1; fi
[[ ! -e "$WS/codex-calls" ]]
printf '# Handoff\ncodex_safe: yes\n' > "$H"
if cx docs/work/feat/handoff.md execute-green; then exit 1; fi
printf -- '---\nphase: execute\ncodex_safe: yes\n---\n# Handoff\n' > "$H"; touch -d '2 hours ago' "$H"
if cx docs/work/feat/handoff.md execute-green; then exit 1; fi
[[ ! -e "$WS/codex-calls" ]]
rm "$WS/docs/work/feat/plan.md"; touch -d '1999-12-31' "$H"
if cx docs/work/feat/handoff.md execute-green; then exit 1; fi

# A saturated context restarts Claude on the handoff, never Codex; the third
# saturation of one feature stops. A plan.md alone resumes at the plan gate.
reset_ws
printf '# plan\n' > "$WS/docs/work/feat/plan.md"
sup
[[ "$(wc -l < "$WS/claude-calls")" -eq 2 ]]
wf_call2="$(sed -n 2p "$WS/claude-calls")"
grep -q -- '--model opus --effort medium /loop:orchestrate docs/work/feat/handoff.md' <<<"$wf_call2"
grep -q '^phase: plan$' "$H"
grep -q '^restarts: 1$' "$H"
[[ ! -e "$WS/codex-calls" ]]
touch "$WS/always-saturate"
if sup; then exit 1; fi
grep -q '^restarts: 2$' "$H"
[[ "$(wc -l < "$WS/claude-calls")" -eq 2 ]]
printf -- '---\nphase: execute\nrestarts: two\n---\n# Handoff\n' > "$H"
if sup; then exit 1; fi
[[ "$(wc -l < "$WS/claude-calls")" -eq 1 ]]
# ST7 a restart after `--critical` keeps medium, and the flag never comes back.
reset_ws
printf '# plan\n' > "$WS/docs/work/feat/plan.md"
sup --critical
[[ "$(wc -l < "$WS/claude-calls")" -eq 2 && "$(grep -c -- '--model opus --effort medium' "$WS/claude-calls")" -eq 2 ]] \
    || { echo 'ST7: a restart after --critical must keep medium' >&2; exit 1; }
if grep -q -- '--critical' "$WS/claude-calls"; then echo 'ST7: --critical reached claude' >&2; exit 1; fi

# The newest feature wins over a shipped feature's leftover handoff.
reset_ws
mkdir -p "$WS/docs/work/old"
printf -- '---\nphase: ship\nrestarts: 0\n---\n# Old\n' > "$WS/docs/work/old/handoff.md"; touch -d '1 day ago' "$WS/docs/work/old/handoff.md"
printf '# research\n' > "$WS/docs/work/feat/research.md"
sup
wf_call2="$(sed -n 2p "$WS/claude-calls")"
grep -q 'docs/work/feat/handoff.md' <<<"$wf_call2"
grep -q '^restarts: 0$' "$WS/docs/work/old/handoff.md"

# The old name is still resumed for one version.
reset_ws
printf -- '---\nphase: review\n---\n# Old name\n' > "$WS/docs/work/feat/handoff-codex.md"
sup
wf_call2="$(sed -n 2p "$WS/claude-calls")"
grep -q 'docs/work/feat/handoff-codex.md' <<<"$wf_call2"

# A usage limit never restarts Claude, and a checkpoint refresh keeps the
# handoff's age, so a stale `codex_safe: yes` is still refused (E17 on relay).
reset_ws
printf '# plan\n' > "$WS/docs/work/feat/plan.md"; touch -d '1 hour ago' "$WS/docs/work/feat/plan.md"
printf -- '---\nphase: execute\ncodex_safe: yes\n---\n# Handoff\n' > "$H"; touch -d '2 hours ago' "$H"
touch "$WS/say-limit"
sup || true
[[ "$(wc -l < "$WS/claude-calls")" -eq 1 ]]
[[ ! -e "$WS/codex-calls" ]]
grep -q '^restarts: 0$' "$H"
[[ "$(stat -c %Y "$H")" -lt "$(stat -c %Y "$WS/docs/work/feat/plan.md")" ]]

# WF-B1..B5 (blocked-record lifecycle): a blocked loop record stops the launcher before any session (the
# first launch, a saturation restart, the Codex relay), exit 2, naming the user's lift on stderr.
REC="$WS/.claude/.loop-record.json"
sup_err() {
    rm -f "$WS/claude-calls" "$WS/saturated-once"
    set +e
    PATH="$WS/bin:$PATH" CLAUDE_WORKFLOW_CLAUDE_BIN="$WS/bin/claude" python3 "$WS/workflow.py" </dev/null >/dev/null 2>"$WS/stderr"
    WF_RC=$?
    set -e
}
reset_ws
printf '# plan\n' > "$WS/docs/work/feat/plan.md"
printf '{"version":1,"blocked":true,"blocked_at":"2026-11-23T00:00:00Z"}\n' > "$REC"
sup_err
[[ "$WF_RC" -eq 2 && ! -e "$WS/claude-calls" ]]
grep -q 'one yes/no (Release)' "$WS/stderr"
# WF-B3 (guard) an unreadable record refuses nothing (WF-B2, no record: every sup case above).
printf '{"version":1,' > "$REC"
sup
[[ -e "$WS/claude-calls" ]]
# WF-B4 marked blocked during the session: no restart, the handoff's restarts untouched.
reset_ws
printf '# plan\n' > "$WS/docs/work/feat/plan.md"
printf -- '---\nphase: execute\nrestarts: 0\n---\n# Handoff\n' > "$H"
touch "$WS/block-on-run"
sup_err
[[ "$WF_RC" -eq 2 && "$(wc -l < "$WS/claude-calls")" -eq 1 ]]
grep -q '^restarts: 0$' "$H"
grep -q 'one yes/no (Release)' "$WS/stderr"
# WF-B5 marked blocked, then a usage limit: no Codex relay.
reset_ws
printf '# plan\n' > "$WS/docs/work/feat/plan.md"; touch -d '1 hour ago' "$WS/docs/work/feat/plan.md"
printf -- '---\nphase: execute\ncodex_safe: yes\n---\n# Handoff\n' > "$H"
touch "$WS/block-on-run" "$WS/say-limit"
sup_err
[[ "$WF_RC" -eq 2 && ! -e "$WS/codex-calls" ]]
grep -q 'one yes/no (Release)' "$WS/stderr"
# WF-B6 a blocked record with its slug and handoff: exactly one session, on that handoff (it asks `Release`),
# its status returned (0), no Codex relay after it. WF-B7 no handoff: refused, naming the user's own --release.
# WF-B7b a slug that is not a plain folder name never reaches a path.
b6_ws() {
    reset_ws
    printf '# plan\n' > "$WS/docs/work/feat/plan.md"; touch -d '1 hour ago' "$WS/docs/work/feat/plan.md"
    printf -- '---\nphase: execute\ncodex_safe: yes\n---\n# Handoff\n' > "$H"
    printf '{"version":1,"slug":"feat","blocked":true,"blocked_at":"2026-11-23T00:00:00Z"}\n' > "$REC"
    touch "$WS/unblock-on-run" "$WS/docs/b6-int"
}
b6_ws
touch "$WS/say-limit"
sup_err
# the supervisor interrupts the fake session (restart-ready / usage limit) while it blocks in `read`; the fake traps INT
# (marker docs/b6-int) and exits 7, so the status never depends on whether the ^C hit its `touch` child
[[ "$WF_RC" -eq 7 && "$(wc -l < "$WS/claude-calls")" -eq 1 && ! -e "$WS/codex-calls" ]]
grep -q -- '/loop:orchestrate docs/work/feat/handoff.md$' "$WS/claude-calls"
grep -q 'one yes/no (Release)' "$WS/stderr"
b6_ws
sup_err
[[ "$WF_RC" -eq 7 && "$(wc -l < "$WS/claude-calls")" -eq 1 && ! -e "$WS/codex-calls" ]]
grep -q -- '/loop:orchestrate docs/work/feat/handoff.md$' "$WS/claude-calls"
grep -q 'one yes/no (Release)' "$WS/stderr"
reset_ws
printf '{"version":1,"slug":"feat","blocked":true,"blocked_at":"2026-11-23T00:00:00Z"}\n' > "$REC"
sup_err
[[ "$WF_RC" -eq 2 && ! -e "$WS/claude-calls" ]]
grep -q 'loop-record.py --release' "$WS/stderr"
if grep -Fq './workflow.sh "' "$WS/stderr"; then exit 1; fi
reset_ws
mkdir -p "$WS/docs/x"
printf -- '---\nphase: execute\n---\n# Handoff\n' > "$WS/docs/x/handoff.md"
printf '{"version":1,"slug":"../x","blocked":true,"blocked_at":"2026-11-23T00:00:00Z"}\n' > "$REC"
sup_err
[[ "$WF_RC" -eq 2 && ! -e "$WS/claude-calls" ]]
reset_ws

# Phase 0 resumes a handoff on every phase the template can write.
for phase in research interface plan execute review ship; do
    grep -q "\`$phase\` → Phase" "$ROOT/.claude/commands/loop/orchestrate.md"
done
grep -q 'handoff-codex.md`, its name before 0.2' "$ROOT/.claude/commands/loop/orchestrate.md"
TEMPLATE_PHASES="$(sed -nE 's/^phase: [a-z-]+ +# (.*)$/\1/p' "$ROOT/.claude/commands/handoff/codex.md")"
[[ "$TEMPLATE_PHASES" == "research | interface | plan | execute | review | ship | awaiting-merge" ]]

# After /clear, the SessionStart hook names the next feature: an interrupted one
# first (IN LOOP with a handoff), else the topmost READY line. Only on `clear`.
NX="$WS/next"
rm -rf -- "$NX"; mkdir -p "$NX/docs/product" "$NX/docs/work/checkout-1.1"
next_ctx() { printf '{"hook_event_name":"SessionStart","source":"%s"}' "$1" | CLAUDE_PROJECT_DIR="$NX" python3 "$ROOT/.claude/hooks/next-feature-on-clear.py"; }
cat > "$NX/docs/product/backlog.md" <<'BOARD'
| Feature / story | Entry artifact | Pipeline | State | Shipped |
| --- | --- | --- | --- | --- |
| auth | docs/specs/auth.md | light | SHIPPED | 2026-10-01 |
| billing | docs/specs/billing.md | light | READY | — |
| checkout 1.2 — payment | docs/stories/checkout/1.2.md | full | READY | — |
BOARD
nx_out="$(next_ctx clear)"
grep -q '/loop:orchestrate docs/specs/billing.md' <<<"$nx_out"
nx_out="$(next_ctx clear)"
if grep -q 'checkout/1.2' <<<"$nx_out"; then exit 1; fi
next_ctx clear | python3 -I -c 'import json,sys; d=json.load(sys.stdin); assert d["hookSpecificOutput"]["hookEventName"]=="SessionStart"'
[[ -z "$(next_ctx startup)" ]]
[[ -z "$(next_ctx resume)" ]]
printf '| checkout 1.1 — cart | docs/stories/checkout/1.1.md | full | IN LOOP | — |\n' >> "$NX/docs/product/backlog.md"
printf -- '---\nphase: review\n---\n' > "$NX/docs/work/checkout-1.1/handoff.md"
nx_out="$(next_ctx clear)"
grep -q '/loop:orchestrate docs/work/checkout-1.1/handoff.md' <<<"$nx_out"
sed -i 's/| READY |/| SHIPPED |/; s/| IN LOOP |/| SHIPPED |/' "$NX/docs/product/backlog.md"
sed -i 's/| READY |/| SHIPPED |/' "$NX/docs/product/backlog.md"
nx_out="$(next_ctx clear)"
grep -q 'No READY line' <<<"$nx_out"
rm "$NX/docs/product/backlog.md"
nx_out="$(next_ctx clear)"
grep -q 'No board' <<<"$nx_out"
# Escaped pipes, an indented board, backticked paths, a stuck IN LOOP line,
# bytes that are not UTF-8 and a non-object payload never derail the hook.
printf '  | Feature / story | Entry artifact | Pipeline | State | Shipped |\n  | --- | --- | --- | --- | --- |\n  | a \\| b | `docs/specs/ab.md` | light | READY | — |\n  | c | docs/specs/c.md | light | READY | — |\n' > "$NX/docs/product/backlog.md"
nx_out="$(next_ctx clear)"
grep -q '/loop:orchestrate docs/specs/ab.md' <<<"$nx_out"
printf '| Feature / story | Entry artifact | Pipeline | State | Shipped |\n| --- | --- | --- | --- | --- |\n| cart | docs/stories/shop/1.1.md | full | IN LOOP | — |\n| c | docs/specs/c.md | light | READY | — |\n' > "$NX/docs/product/backlog.md"
nx_out="$(next_ctx clear)"
grep -q 'cart' <<<"$nx_out"
nx_out="$(next_ctx clear)"
grep -q '/loop:orchestrate docs/specs/c.md' <<<"$nx_out"
mkdir -p "$NX/.claude/worktrees/shop-1.1"
nx_out="$(next_ctx clear)"
if grep -q 'cart' <<<"$nx_out"; then exit 1; fi
nx_out="$(next_ctx clear)"
grep -q '/loop:orchestrate docs/specs/c.md' <<<"$nx_out"
rm -r "$NX/.claude/worktrees"
printf '| Feature / story | Entry artifact | Pipeline | State | Shipped |\n| --- | --- | --- | --- | --- |\n| caf\xe9 | docs/specs/cafe.md | light | READY | — |\n' > "$NX/docs/product/backlog.md"
nx_out="$(next_ctx clear)"
grep -q 'docs/specs/cafe.md' <<<"$nx_out"
[[ -z "$(printf '[]' | CLAUDE_PROJECT_DIR="$NX" python3 "$ROOT/.claude/hooks/next-feature-on-clear.py")" ]]

# Work that had no attributed agent (1.8): implementer, test-writer after the
# code, e2e repair, migrations on Opus.
grep -Fq 'name: implementer' "$ROOT/.claude/agents/implementer.md"
grep -Fq '.token-delegate' "$ROOT/.claude/commands/loop/orchestrate.md"
grep -Fq '`implementer`' "$ROOT/.claude/commands/loop/orchestrate.md"
grep -Fq 'after the code' "$ROOT/.claude/agents/test-writer.md"
grep -Fq 'after the code' "$ROOT/.claude/commands/loop/orchestrate.md"
grep -Fq 'repair' "$ROOT/.claude/agents/e2e-tester.md"
grep -Fxq 'model: opus' "$ROOT/.claude/commands/database/migration.md"

# The 70 % delegate marker: written at 70, removed below it.
SL="$WS/sl"; mkdir -p "$SL/.claude"
sl() { printf '{"context_window":{"used_percentage":%s},"workspace":{"project_dir":"%s"}}' "$1" "$SL" | python3 "$ROOT/.claude/hooks/token-statusline.py" >/dev/null; }
sl 69.9; [[ ! -e "$SL/.claude/.token-delegate" ]]
sl 70; [[ -e "$SL/.claude/.token-delegate" ]]
sl 40; [[ ! -e "$SL/.claude/.token-delegate" ]]

# PR1-PR7 (docs/specs/phase-boundary-restart.md): `.token-context` tells the loop the context size in tokens, and
# the fallback handoff carries the profile the pass's own artifacts record.
pr_fail() { echo "$1: $2" >&2; exit 1; }
CTX="$SL/.claude/.token-context"
unset CLAUDE_WORKFLOW_SUPERVISED
slt() {
    printf '{"session_id":"s1","context_window":{"used_percentage":%s,"total_input_tokens":%s},"workspace":{"project_dir":"%s"}}' \
        "$1" "$2" "$SL" | python3 "$ROOT/.claude/hooks/token-statusline.py" >/dev/null
}
slt 50 200000
[[ -e "$CTX" ]] || pr_fail PR1 'no .token-context at 200000 tokens'
[[ "$(cat "$CTX")" == $'session: s1\ntokens: 200000\nrestart: yes\nsupervised: no' ]] || pr_fail PR1 "$(cat "$CTX")"
slt 50 199999
grep -qx 'restart: no' "$CTX" || pr_fail PR2 'restart: yes below the threshold'
CLAUDE_WORKFLOW_SUPERVISED=1 slt 50 200000
grep -qx 'supervised: yes' "$CTX" || pr_fail PR3 'the supervised session is not named'
slt 50 0
[[ ! -e "$CTX" ]] || pr_fail PR4 'a count of 0 left .token-context'
slt 50 200000
sl 50
[[ ! -e "$CTX" ]] || pr_fail PR4 'a payload with no count left .token-context'
slt 50 200000
slt 10 40000
grep -qx 'restart: no' "$CTX" || pr_fail PR5 'restart: yes kept after a compaction'

# One table for both fallback handoffs (PR6 here, PR32 for workflow.py): <case> <expected profile>.
profile_case() {
    local project="$1" work="$1/docs/work/feat"
    rm -rf -- "$project/docs"
    mkdir -p "$work" "$project/docs/specs"
    case "$2" in
        plan)
            printf '# Plan\nToken profile: critical\n' > "$work/plan.md"
            printf '# Research\nToken profile: economy\n' > "$work/research.md" ;;
        research) printf '# Research\nToken profile: standard\n' > "$work/research.md" ;;
        entry)
            printf '# Research: x   (entry: docs/specs/feat.md)\n' > "$work/research.md"
            printf '# Spec\nToken profile: critical\n' > "$project/docs/specs/feat.md"
            touch -d '1 hour ago' "$project/docs/specs/feat.md" ;;
        nowhere) printf '# Research\n' > "$work/research.md" ;;
    esac
}
PROFILE_TABLE=('plan critical' 'research standard' 'entry critical' 'nowhere unknown')
for row in "${PROFILE_TABLE[@]}"; do
    profile_case "$SL" "${row% *}"
    slt 90 200000
    grep -qx "Token profile: ${row#* }" "$SL/docs/work/feat/handoff.md" \
        || pr_fail PR6 "${row% *}: $(grep 'Token profile' "$SL/docs/work/feat/handoff.md")"
done
printf 'mine\n' > "$SL/docs/work/feat/handoff.md"
slt 90 200000
[[ "$(cat "$SL/docs/work/feat/handoff.md")" == mine ]] || pr_fail PR7 'an existing handoff was rewritten'
rm -rf -- "$SL/docs"

# PR8-PR21, PR40-PR42, PR48-PR49: the Stop hook accepts or refuses a restart asked at a phase boundary.
PH="$WS/ph"
ph_paths() {
    PH="$1"
    PHR="$PH/.claude/.token-restart-request"
    PHW="$PH/docs/work/feat"
}
# ph_reset [phase] [last restarted phase]: one requesting handoff, a context above the threshold, session s1.
ph_reset() {
    rm -rf -- "$PH"
    mkdir -p "$PH/.claude" "$PHW"
    printf 'session: s1\ntokens: 210000\nrestart: yes\nsupervised: yes\n' > "$PH/.claude/.token-context"
    printf -- '---\nphase: %s\nrestarts: 0\nphase_restart: requested\nphase_restarted: %s\n---\n# Handoff\nbody\n' \
        "${1:-execute}" "${2:-plan}" > "$PHW/handoff.md"
}
# ph_stop [background_tasks JSON | absent] [cwd] [supervised value] [session]: the hook's stdout, in ph_out.
ph_stop() {
    local tasks="${1:-[]}" cwd="${2:-$PH}" supervised="${3-1}" session="${4:-s1}" payload
    payload="$(jq -nc --arg cwd "$cwd" --arg s "$session" '{hook_event_name: "Stop", session_id: $s, cwd: $cwd, stop_hook_active: false}')"
    [[ "$tasks" == absent ]] || payload="$(jq -c --argjson t "$tasks" '.background_tasks = $t' <<<"$payload")"
    ph_out="$(printf '%s' "$payload" | CLAUDE_PROJECT_DIR="$PH" CLAUDE_WORKFLOW_SUPERVISED="$supervised" \
        python3 -I "$ROOT/.claude/hooks/phase-restart.py")" || pr_fail "${ph_case:-PR8}" 'the hook failed'
}
ph_accepted() {
    [[ -z "$ph_out" ]] || pr_fail "$1" "output on an accepted request: $ph_out"
    [[ -e "$PHR" ]] || pr_fail "$1" 'no request file'
}
# ph_refused <case> <text the reason holds>
ph_refused() {
    [[ "$(jq -r .decision <<<"$ph_out")" == block ]] || pr_fail "$1" "not blocked: $ph_out"
    [[ "$(jq -r .reason <<<"$ph_out")" == 'phase restart refused: '*"$2"*'. Continue with the next phase in this session.' ]] \
        || pr_fail "$1" "reason: $ph_out"
    [[ ! -e "$PHR" ]] || pr_fail "$1" 'a request file after a refusal'
    grep -qx 'phase_restart: refused' "$PHW/handoff.md" || pr_fail "$1" 'the handoff is not set to refused'
}
ph_paths "$PH"
ph_reset
ph_case=PR8
ph_stop '[]'
ph_accepted PR8
[[ "$(jq -c '[.kind, .handoff, .phase, .running]' "$PHR")" == '["phase","docs/work/feat/handoff.md","execute",0]' ]] \
    || pr_fail PR8 "$(cat "$PHR")"

ph_case=PR9
ph_reset
ph_stop '[{"id":"a1","type":"subagent","status":"running"}]'
ph_accepted PR9
[[ "$(jq .running "$PHR")" == 1 ]] || pr_fail PR9 "$(cat "$PHR")"
jq -c '.since = 1000' "$PHR" > "$PHR.new"
mv "$PHR.new" "$PHR"
ph_stop '[]'
[[ "$(jq -c '[.running, .since]' "$PHR")" == '[0,1000]' ]] || pr_fail PR9 "$(cat "$PHR")"

ph_case=PR10
ph_reset
ph_stop absent
ph_accepted PR10
[[ "$(jq -c '[has("running"), .running]' "$PHR")" == '[true,null]' ]] || pr_fail PR10 "$(cat "$PHR")"

ph_case=PR11
ph_reset
sed -i 's/^phase_restart: requested$/phase_restart: none/' "$PHW/handoff.md"
ph_stop
[[ -z "$ph_out" && ! -e "$PHR" ]] || pr_fail PR11 "a restart nobody asked for: $ph_out"

ph_case=PR12
ph_reset
ph_stop '[]' "$PH" ''
ph_refused PR12 'workflow.sh'
grep -qx 'body' "$PHW/handoff.md" || pr_fail PR12 'the handoff lost its body'
ph_case=PR20
ph_stop '[]' "$PH" ''
[[ -z "$ph_out" ]] || pr_fail PR20 "a second refusal: $ph_out"

ph_case=PR13
ph_reset
printf 'session: s1\ntokens: 150000\nrestart: no\nsupervised: yes\n' > "$PH/.claude/.token-context"
ph_stop
ph_refused PR13 150000

ph_case=PR14
ph_reset
rm "$PH/.claude/.token-context"
ph_stop
ph_refused PR14 'context size unknown'
ph_reset
printf 'session: s2\ntokens: 210000\nrestart: yes\nsupervised: yes\n' > "$PH/.claude/.token-context"
ph_stop
ph_refused PR14 'context size unknown'

ph_case=PR15
ph_reset execute execute
ph_stop
ph_refused PR15 execute

ph_case=PR16
for artifact in research.md design.md plan.md; do
    ph_reset
    printf 'x\n' > "$PHW/$artifact"
    touch -d '1 hour ago' "$PHW/handoff.md"
    ph_stop
    ph_refused PR16 "$artifact"
done

ph_case=PR17
for phase in research awaiting-merge shipped; do
    ph_reset "$phase"
    ph_stop
    ph_refused PR17 "$phase"
done

ph_case=PR18
for supervised in 1 ''; do
    ph_reset
    printf '{"version":1,"slug":"feat","blocked":true,"blocked_at":"2026-12-27T10:00:00Z"}\n' > "$PH/.claude/.loop-record.json"
    printf '{"kind":"phase","handoff":"docs/work/feat/handoff.md","phase":"execute","running":1,"since":1,"session":"s1"}\n' > "$PHR"
    ph_stop '[]' "$PH" "$supervised"
    [[ -z "$ph_out" ]] || pr_fail PR18 "a blocked record answered (supervised=$supervised): $ph_out"
    [[ ! -e "$PHR" ]] || pr_fail PR18 "a request file on a blocked record (supervised=$supervised)"
    grep -qx 'phase_restart: refused' "$PHW/handoff.md" || pr_fail PR18 "the handoff is not set to refused (supervised=$supervised)"
done

ph_case=PR19
ph_reset
mkdir -p "$PH/docs/work/other"
cp "$PHW/handoff.md" "$PH/docs/work/other/handoff.md"
ph_stop
ph_refused PR19 'docs/work/other/handoff.md'
grep -qx 'phase_restart: refused' "$PH/docs/work/other/handoff.md" || pr_fail PR19 'the second handoff still requests'

ph_case=PR21
ph_reset
sed -i 's/^phase_restart: requested$/phase_restart: none/' "$PHW/handoff.md"
printf 'docs/work/feat/handoff.md\n' > "$PH/.claude/.restart-ready"
ph_stop
ph_accepted PR21
[[ "$(jq -c '[.kind, .handoff, .phase, .running]' "$PHR")" == '["saturation",null,null,0]' ]] || pr_fail PR21 "$(cat "$PHR")"
ph_reset
printf 'not json' | CLAUDE_PROJECT_DIR="$PH" CLAUDE_WORKFLOW_SUPERVISED=1 python3 -I "$ROOT/.claude/hooks/phase-restart.py" \
    || pr_fail PR21 'malformed stdin is an error'
[[ ! -e "$PHR" ]] || pr_fail PR21 'malformed stdin wrote a request'

ph_case=PR40
ph_reset
ph_stop '[{"id":"a1","type":"subagent","status":"running"}]'
ph_accepted PR40
printf 'session: s1\ntokens: 40000\nrestart: no\nsupervised: yes\n' > "$PH/.claude/.token-context"
ph_stop
ph_refused PR40 40000

ph_case=PR41
ph_reset
ph_stop '[{"id":"a1","type":"subagent","status":"running"}]'
ph_accepted PR41
sed -i 's/^phase_restart: requested$/phase_restart: none/' "$PHW/handoff.md"
ph_stop
[[ -z "$ph_out" && ! -e "$PHR" ]] || pr_fail PR41 "a withdrawn request is still there: $ph_out"

ph_case=PR42
ph_reset
mkdir -p "$PH/.claude/worktrees/feat/src"
ph_stop '[]' "$PH/.claude/worktrees/feat/src"
ph_refused PR42 worktree

ph_case=PR48
ph_paths "$WS/ph-main/.claude/worktrees/feat"
ph_reset
ph_stop
ph_accepted PR48
ph_paths "$WS/ph"

ph_case=PR49
ph_reset
ph_stop '[{"id":"a1","status":"paused"},{"id":"a2","status":"completed"},{"id":"a3"}]'
ph_accepted PR49
[[ "$(jq .running "$PHR")" == 2 ]] || pr_fail PR49 "$(cat "$PHR")"

# ph_foreign <case> <supervised value>: session s2 stops; no output, request file and handoff byte-identical.
ph_foreign() {
    cp "$PHR" "$WS/ph-request"
    cp "$PHW/handoff.md" "$WS/ph-handoff"
    ph_stop '[]' "$PH" "$2" s2
    [[ -z "$ph_out" ]] || pr_fail "$1" "another session was answered (supervised=$2): $ph_out"
    cmp -s "$PHR" "$WS/ph-request" || pr_fail "$1" "another session changed the request (supervised=$2)"
    cmp -s "$PHW/handoff.md" "$WS/ph-handoff" || pr_fail "$1" "another session changed the handoff (supervised=$2)"
}
for supervised in 1 ''; do
    ph_case=PR52
    ph_reset
    ph_stop '[{"id":"a1","type":"subagent","status":"running"}]'
    [[ "$(jq -r .session "$PHR")" == s1 ]] || pr_fail PR52 "no session in: $(cat "$PHR")"
    jq -c '.since = 1000' "$PHR" > "$PHR.new"
    mv "$PHR.new" "$PHR"
    ph_foreign PR52 "$supervised"
    ph_stop '[]'
    [[ "$(jq -c '[.running, .since]' "$PHR" 2>/dev/null)" == '[0,1000]' ]] || pr_fail PR52 'the requester lost its request'

    ph_case=PR53
    ph_reset
    sed -i 's/^phase_restart: requested$/phase_restart: none/' "$PHW/handoff.md"
    printf 'docs/work/feat/handoff.md\n' > "$PH/.claude/.restart-ready"
    ph_stop '[{"id":"a1","type":"subagent","status":"running"}]'
    ph_accepted PR53
    ph_foreign PR53 "$supervised"
    rm "$PH/.claude/.restart-ready"
    ph_foreign PR53 "$supervised"
done

# ph_start <source> <supervised value>: the SessionStart hook's stdout, in ph_out.
ph_start() {
    ph_out="$(printf '{"hook_event_name":"SessionStart","source":"%s","session_id":"s2"}' "$1" \
        | CLAUDE_PROJECT_DIR="$PH" CLAUDE_WORKFLOW_SUPERVISED="$2" python3 -I "$ROOT/.claude/hooks/next-feature-on-clear.py")" \
        || pr_fail "$ph_case" 'the SessionStart hook failed'
}
# ph_pending: an accepted request of session s1 with a task running, its handoff dated 1000.
ph_pending() {
    ph_reset
    ph_stop '[{"id":"a1","type":"subagent","status":"running"}]'
    touch -d @1000 "$PHW/handoff.md"
}
# ph_dropped <case>: no request file, and the handoff no longer requests but keeps its date.
ph_dropped() {
    [[ ! -e "$PHR" ]] || pr_fail "$1" 'the request file is still there'
    grep -qx 'phase_restart: none' "$PHW/handoff.md" || pr_fail "$1" 'the handoff still requests'
    [[ "$(stat -c %Y "$PHW/handoff.md")" == 1000 ]] || pr_fail "$1" 'the handoff lost its date'
}

ph_case=PR62
ph_pending
ph_start clear 1
ph_dropped PR62
[[ "$ph_out" == *'No board'* ]] || pr_fail PR62 "no context: $ph_out"

ph_case=PR63
for row in 'clear ' 'startup 1' 'resume 1'; do
    ph_pending
    cp "$PHR" "$WS/ph-request"
    cp -p "$PHW/handoff.md" "$WS/ph-handoff"
    ph_start "${row% *}" "${row#* }"
    cmp -s "$PHR" "$WS/ph-request" || pr_fail PR63 "the request changed ($row)"
    cmp -s "$PHW/handoff.md" "$WS/ph-handoff" || pr_fail PR63 "the handoff changed ($row)"
done

ph_case=PR64
ph_pending
mkdir -p "$PH/docs/product" "$PH/docs/work/aaa/handoff.md" "$PH/docs/work/bbb"
printf '| Feature / story | Entry artifact | State |\n| --- | --- | --- |\n' > "$PH/docs/product/backlog.md"
printf -- '---\nphase_restart: requested\n---\n\377\n' > "$PH/docs/work/bbb/handoff.md"
ph_start clear 1
ph_dropped PR64
[[ "$ph_out" == *'No READY line'* ]] || pr_fail PR64 "no context: $ph_out"
printf -- '---\nphase_restart: none\n---\n\377\n' | cmp -s - "$PH/docs/work/bbb/handoff.md" || pr_fail PR64 'the second handoff'

ph_case=PR65
ph_pending
ph_start clear 1
ph_stop '[]' "$PH" 1 s2
[[ -z "$ph_out" ]] || pr_fail PR65 "the cleared session was answered: $ph_out"
ph_dropped PR65

ph_case=PR66
ph_pending
printf '{"version":1,"slug":"feat","blocked":true,"blocked_at":"2026-12-27T10:00:00Z"}\n' > "$PH/.claude/.loop-record.json"
printf 'docs/work/feat/handoff.md\n' > "$PH/.claude/.restart-ready"
ph_stop '[]'
[[ -z "$ph_out" ]] || pr_fail PR66 "a blocked record answered: $ph_out"
[[ "$(jq -c '[.kind, .handoff, .running, .session]' "$PHR" 2>/dev/null)" == '["saturation",null,0,"s1"]' ]] \
    || pr_fail PR66 "no saturation request: $(cat "$PHR" 2>/dev/null)"
grep -qx 'phase_restart: refused' "$PHW/handoff.md" || pr_fail PR66 'the handoff is not set to refused'

jq -e '[.hooks.Stop[].hooks[].command | select(endswith("/.claude/hooks/phase-restart.py"))] | length == 1' \
    "$ROOT/.claude/settings.json" >/dev/null || pr_fail PR8 'phase-restart.py is not registered once under Stop'

# PR22-PR33, PR43-PR46, PR50-PR51: the supervisor. One scratch project per case, all run at once, so the
# cases that wait cost the longest of them and not their sum.
SUPS="$WS/sups"
mkdir -p "$SUPS"
# sv_new <case>: a project with a requesting handoff and a fake claude whose first session is `first.sh`.
sv_new() {
    SV="$SUPS/$1"
    mkdir -p "$SV/.claude" "$SV/bin" "$SV/docs/work/feat"
    cp "$ROOT/workflow.py" "$SV/"
    printf -- '---\nphase: execute\nrestarts: 0\nphase_restart: requested\nphase_restarted: plan\n---\n# Handoff\n' \
        > "$SV/docs/work/feat/handoff.md"
    printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s/codex-calls"\n' "$SV" > "$SV/codex-handoff.sh"
    {
        printf '#!/usr/bin/env bash\ntrap "" INT\nSV="%s"\n' "$SV"
        cat <<'FAKE'
R="$SV/.claude/.token-restart-request"
READY="$SV/.claude/.restart-ready"
say() { printf '%s\n' "$1" >> "$SV/log"; }
# request <running> [kind] [handoff]: a phase request also writes `requested` in the handoff, as the loop does.
request() {
    [[ "${2:-phase}" != phase ]] || sed -i 's/^phase_restart: none$/phase_restart: requested/' "$SV/docs/work/feat/handoff.md"
    printf '{"kind":"%s","handoff":%s,"phase":"execute","running":%s,"since":1}\n' \
        "${2:-phase}" "${3:-\"docs/work/feat/handoff.md\"}" "$1" > "$R.tmp"
    mv "$R.tmp" "$R"
}
# work <seconds> <word>: the word once the work is over, `cut` when the supervisor typed before that.
work() { if read -r -t "$1" _; then say cut; exit 0; fi; say "$2"; }
until_exit() { if read -r -t 15 _; then say exit; else say never; fi; }
printf '%s\n' "$*" >> "$SV/calls"
if [[ "$(wc -l < "$SV/calls")" -gt 1 ]]; then
    [[ -e "$SV/.claude/.loop-record.json" ]] && cp "$SV/.claude/.loop-record.json" "$SV/record-2"
    if [[ "$(wc -l < "$SV/calls")" -eq 2 && -e "$SV/second.sh" ]]; then . "$SV/second.sh"; fi
    exit 0
fi
printf '%s\n' "${CLAUDE_WORKFLOW_SUPERVISED:-unset}" > "$SV/supervised"
. "$SV/first.sh"
exit 0
FAKE
    } > "$SV/bin/claude"
    cat > "$SV/first.sh"
    chmod +x "$SV/bin/claude" "$SV/codex-handoff.sh"
}
# sv_run <case> <wait> [argument…]: in the background, status in `rc`.
sv_run() {
    local dir="$SUPS/$1" bound="$2" rc=0
    shift 2
    CLAUDE_WORKFLOW_RESTART_WAIT="$bound" CLAUDE_WORKFLOW_CLAUDE_BIN="$dir/bin/claude" \
        python3 "$dir/workflow.py" "$@" </dev/null >"$dir/out" 2>"$dir/err" || rc=$?
    printf '%s\n' "$rc" > "$dir/rc"
}
# sv_is <case> <sessions> <log words> [status]
sv_is() {
    local dir="$SUPS/$1" words
    words="$(tr '\n' ' ' < "$dir/log" 2>/dev/null || true)"
    [[ "$(wc -l < "$dir/calls")" -eq "$2" && "${words% }" == "$3" ]] \
        || pr_fail "$1" "sessions: $(wc -l < "$dir/calls"), log: $words, stderr: $(cat "$dir/err")"
    [[ "$(cat "$dir/rc")" == "${4:-0}" ]] || pr_fail "$1" "status $(cat "$dir/rc"): $(cat "$dir/err")"
}
sv_field() { grep -qx "$2" "$SUPS/$1/docs/work/feat/handoff.md" || pr_fail "$1" "no \`$2\` in: $(cat "$SUPS/$1/docs/work/feat/handoff.md")"; }
BLOCKED_JSON='{"version":1,"slug":"feat","blocked":true,"blocked_at":"2026-12-27T10:00:00Z"}'

sv_new PR22 <<<'request 0; until_exit'
printf '{"version":1,"slug":"feat","mode":"auto",  "barrier":true}\n' > "$SV/.claude/.loop-record.json"
cp "$SV/.claude/.loop-record.json" "$SV/record-1"
sv_run PR22 20 --permission-mode acceptEdits --effort high 'a prompt' &
sv_new PR24 <<<'request 0; until_exit'
sed -i 's/^restarts: 0$/restarts: 2/' "$SV/docs/work/feat/handoff.md"
sv_run PR24 20 &
sv_new PR25-outside <<<'request 0 phase "\"docs/x/handoff.md\""; work 1.5 alive'
mkdir -p "$SV/docs/x"
cp "$SV/docs/work/feat/handoff.md" "$SV/docs/x/handoff.md"
sv_run PR25-outside 20 &
sv_new PR25-dots <<<'request 0 phase "\"docs/work/../handoff.md\""; work 1.5 alive'
cp "$SV/docs/work/feat/handoff.md" "$SV/docs/handoff.md"
sv_run PR25-dots 20 &
sv_new PR25-missing <<<'request 0 phase "\"docs/work/none/handoff.md\""; work 1.5 alive'
sv_run PR25-missing 20 &
sv_new PR26 <<<'printf "{\"kind\":" > "$R"; work 1.5 alive'
sv_run PR26 0 &
sv_new PR27 <<<'[[ -e "$R" ]] && say leftover; work 1.5 alive'
printf '{"kind":"phase","handoff":"docs/work/feat/handoff.md","phase":"execute","running":0,"since":1}\n' \
    > "$SV/.claude/.token-restart-request"
sv_run PR27 20 &
sv_new PR28 <<<"printf '%s\n' '$BLOCKED_JSON' > \"\$SV/.claude/.loop-record.json\"; request 0; until_exit"
sv_run PR28 20 &
sv_new PR29 <<<'request 1; work 0.5 working; echo "usage limit reached"; until_exit'
sv_run PR29 20 &
sv_new PR30 <<<'touch "$READY"; work 1 finished; request 0 saturation null; until_exit'
sv_run PR30 20 &
sv_new PR31 <<<'request 1; work 1 finished; request 0; until_exit'
sv_run PR31 20 &
for row in "${PROFILE_TABLE[@]}"; do
    sv_new "PR32-${row% *}" <<<'touch "$READY"; until_exit'
    profile_case "$SV" "${row% *}"
    sv_run "PR32-${row% *}" 0 &
done
sv_new PR33-running <<<'request 1; work 0.5 alive; until_exit'
sv_run PR33-running 1 &
sv_new PR33-unknown <<<'request null; work 0.5 alive; until_exit'
sv_run PR33-unknown 1 &
sv_new PR33-saturated <<<'touch "$READY"; work 0.5 alive; until_exit'
sv_run PR33-saturated 1 &
sv_new PR43 <<<'request 1; work 0.6 asked; rm "$R"; work 2.8 alive'
sv_run PR43 2 &
sv_new PR44 <<<'touch "$READY"; work 0.6 asked; rm "$READY"; work 2.8 alive'
sv_run PR44 2 &
sv_new PR45 <<<'printf "{\"version\":1,\"slug\":\"feat\"}\n" > "$SV/.claude/.loop-record.json"; request 0; until_exit'
printf '%s\n' "$BLOCKED_JSON" > "$SV/.claude/.loop-record.json"
sv_run PR45 20 &
sv_new PR46 <<<'request 0; until_exit'
printf '%s\n' "$BLOCKED_JSON" > "$SV/.claude/.loop-record.json"
sv_run PR46 20 &
sv_new PR50 <<<'request 1; work 0.6 asked; sed -i "s/^phase_restart: requested$/phase_restart: none/" "$SV/docs/work/feat/handoff.md"; work 2.8 alive'
sv_run PR50 2 &
sv_new PR51 <<<'request 0; until_exit; rm "$R"; sleep 0.5'
sv_run PR51 20 &
# A handoff dated 1000 before the launch or by the fake session keeps that date once cleared.
sv_new PR54 <<<'grep "^phase_restart:" "$SV/docs/work/feat/handoff.md" > "$SV/seen"; stat -c %Y "$SV/docs/work/feat/handoff.md" >> "$SV/seen"; work 0.3 alive'
touch -d @1000 "$SV/docs/work/feat/handoff.md"
mkdir -p "$SV/docs/work/aaa/handoff.md" "$SV/docs/work/bbb"
printf -- '---\nphase_restart: requested\n---\n\377\n' > "$SV/docs/work/bbb/handoff.md"
sv_run PR54 20 &
sv_new PR55 <<<'request 1; touch -d @1000 "$SV/docs/work/feat/handoff.md"; work 0.3 alive'
sv_run PR55 20 &
sv_new PR56 <<<'request 1; touch -d @1000 "$SV/docs/work/feat/handoff.md"; work 0.5 working; echo "usage limit reached"; until_exit'
printf '#!/usr/bin/env bash\ngrep "^phase_restart:" "%s/docs/work/feat/handoff.md" > "%s/codex-calls"\n' "$SV" "$SV" > "$SV/codex-handoff.sh"
sv_run PR56 20 &
sv_new PR57 <<<"printf '%s\n' '$BLOCKED_JSON' > \"\$SV/.claude/.loop-record.json\"; request 0; touch -d @1000 \"\$SV/docs/work/feat/handoff.md\"; until_exit"
sv_run PR57 20 &
sv_new PR58 <<<'work 0.3 alive'
touch -d @1000 "$SV/docs/work/feat/handoff.md"
printf '{"version":1,"blocked":true,"blocked_at":"2026-12-27T10:00:00Z"}\n' > "$SV/.claude/.loop-record.json"
sv_run PR58 20 &
sv_new PR59 <<<'request 0; until_exit'
sv_run PR59 20 --dangerously-skip-permissions --add-dir a b --mcp-config m1 m2 --disallowedTools WebFetch 'Bash(git push *)' \
    --allowed-tools R S --allowedTools T --disallowed-tools U --tools V W --strict-mcp-config --setting-sources user --restricted 'a prompt' &
SV_VARIADIC=(--add-dir --mcp-config --allowedTools --allowed-tools --disallowedTools --disallowed-tools --tools)
for flag in "${SV_VARIADIC[@]}"; do
    sv_new "PR60$flag" <<<'request 0; until_exit'
    sv_run "PR60$flag" 20 "$flag" x &
done
sv_new PR61 <<<'request 0; until_exit'
printf 'request 0; until_exit\n' > "$SV/second.sh"
sv_run PR61 20 --add-dir ../shared &
wait

sv_is PR22 2 exit
[[ "$(sed -n 2p "$SUPS/PR22/calls")" == '--permission-mode acceptEdits --model opus --effort high /loop:orchestrate docs/work/feat/handoff.md' ]] \
    || pr_fail PR22 "$(cat "$SUPS/PR22/calls")"
cmp -s "$SUPS/PR22/record-1" "$SUPS/PR22/record-2" || pr_fail PR22 'the auto record changed across the restart'
sv_field PR22 'restarts: 0'
sv_field PR22 'phase_restarted: execute'
sv_field PR22 'phase_restart: none'
sv_is PR24 2 exit
sv_field PR24 'restarts: 2'
for row in outside dots missing; do
    sv_is "PR25-$row" 1 alive
    grep -q 'handoff' "$SUPS/PR25-$row/err" || pr_fail "PR25-$row" 'no message on stderr'
done
sv_is PR26 1 alive
sv_is PR27 1 alive
sv_is PR28 1 exit 2
sv_field PR28 'phase_restarted: plan'
sv_is PR29 1 'working exit'
[[ -e "$SUPS/PR29/codex-calls" ]] || pr_fail PR29 'the usage limit did not relay'
sv_is PR30 2 'finished exit'
sv_field PR30 'restarts: 1'
sv_is PR31 2 'finished exit'
for row in "${PROFILE_TABLE[@]}"; do
    sv_is "PR32-${row% *}" 2 exit
    sv_field "PR32-${row% *}" "Token profile: ${row#* }"
done
for row in running unknown saturated; do
    sv_is "PR33-$row" 2 'alive exit'
    grep -q 'après 1 s' "$SUPS/PR33-$row/out" || pr_fail "PR33-$row" "no timeout printed: $(cat "$SUPS/PR33-$row/out")"
    [[ "$(cat "$SUPS/PR33-$row/supervised")" == 1 ]] || pr_fail "PR33-$row" 'the session is not told it is supervised'
done
if grep -q 'après' "$SUPS/PR31/out"; then pr_fail PR31 'a timeout printed for a finished task'; fi
sv_is PR43 1 'asked alive'
sv_is PR44 1 'asked alive'
sv_is PR45 2 exit
[[ "$(grep -c -- '/loop:orchestrate docs/work/feat/handoff.md$' "$SUPS/PR45/calls")" -eq 2 ]] || pr_fail PR45 "$(cat "$SUPS/PR45/calls")"
sv_is PR46 1 exit
sv_is PR50 1 'asked alive'
# sv_cleared <case>: its handoff no longer requests and still has the date 1000.
sv_cleared() {
    sv_field "$1" 'phase_restart: none'
    [[ ! -e "$SUPS/$1/.claude/.token-restart-request" ]] || pr_fail "$1" 'a request file is left behind'
    [[ "$(stat -c %Y "$SUPS/$1/docs/work/feat/handoff.md")" == 1000 ]] || pr_fail "$1" 'the handoff lost its date'
}
sv_is PR54 1 alive
[[ "$(tr '\n' ' ' < "$SUPS/PR54/seen")" == 'phase_restart: none 1000 ' ]] || pr_fail PR54 "the child saw: $(cat "$SUPS/PR54/seen")"
sv_is PR55 1 alive
sv_cleared PR55
sv_is PR56 1 'working exit'
[[ "$(cat "$SUPS/PR56/codex-calls" 2>/dev/null)" == 'phase_restart: none' ]] \
    || pr_fail PR56 "the relay saw: $(cat "$SUPS/PR56/codex-calls" 2>/dev/null)"
sv_cleared PR56
sv_is PR57 1 exit 2
sv_cleared PR57
[[ "$(wc -l < "$SUPS/PR58/err")" -ge 1 && ! -e "$SUPS/PR58/calls" && "$(cat "$SUPS/PR58/rc")" == 2 ]] \
    || pr_fail PR58 "status $(cat "$SUPS/PR58/rc"): $(cat "$SUPS/PR58/err")"
sv_cleared PR58
sv_field PR46 'phase_restart: none'
sv_is PR59 2 exit
[[ "$(sed -n 2p "$SUPS/PR59/calls")" == '--dangerously-skip-permissions --add-dir a b --mcp-config m1 m2 --disallowedTools WebFetch Bash(git push *) --allowed-tools R S --allowedTools T --disallowed-tools U --tools V W --strict-mcp-config --setting-sources user --restricted --model opus --effort medium /loop:orchestrate docs/work/feat/handoff.md' ]] \
    || pr_fail PR59 "$(sed -n 2p "$SUPS/PR59/calls")"
for flag in "${SV_VARIADIC[@]}"; do
    sv_is "PR60$flag" 2 exit
    [[ "$(sed -n 2p "$SUPS/PR60$flag/calls")" == "$flag x --model opus --effort medium /loop:orchestrate docs/work/feat/handoff.md" ]] \
        || pr_fail PR60 "$(sed -n 2p "$SUPS/PR60$flag/calls")"
done
sv_is PR61 3 'exit exit'
[[ "$(sed -n 3p "$SUPS/PR61/calls")" == '--add-dir ../shared --model opus --effort medium /loop:orchestrate docs/work/feat/handoff.md' ]] \
    || pr_fail PR61 "$(sed -n 3p "$SUPS/PR61/calls")"
sv_is PR51 2 exit

# Light loop with one stop fewer (docs/specs/light-fewer-gates.md): the spec
# chains into the loop, the contract is asked at the first gate, the go is
# recorded, case ids, frozen-test corrections confirmed at the merge.
# A section whose end anchor is missing fails instead of reading to the end of
# the file; a section is always assigned first so `set -e` sees that failure.
section() { awk -v s="$2" -v e="$3" '!on && index($0, s) { on = 1; print; next } on && index($0, e) { ended = 1; exit } on; END { exit !ended }' "$1"; }
# A guide's last section has no end anchor: `last_section` fails when the heading is missing.
last_section() { awk -v s="$2" '$0 == s { on = 1 } on; END { exit !on }' "$1"; }
TESTS_GUIDE="$ROOT/.claude/guides/review/tests.md"
TEST_WRITER="$ROOT/.claude/agents/test-writer.md"
SHIP="$ROOT/.claude/commands/loop/ship.md"
PY_FREEZE="$ROOT/addons/fastapi/hooks/tdd-freeze-tests-py.py"
if section "$PLAN" '7. **TEST PLAN GATE' 'no such end anchor' >/dev/null; then exit 1; fi

# PR39: the loop text asks for the restart, and says what happens without it. pr_text <text> <what> <sentence>…
pr_flat() { tr -s ' \n' '  '; }
pr_text() {
    local text="$1" what="$2" want
    shift 2
    for want in "$@"; do [[ "$text" == *"$want"* ]] || pr_fail PR39 "$what does not say: $want"; done
}
pr_text "$(section "$ORCHESTRATE" '## Phase boundaries' '## Gate attempt ceiling' | pr_flat)" 'orchestrate.md, Phase boundaries' \
    '`phase_restart: requested` in the same Edit' 'end the turn, nothing after it' \
    'Pas de redémarrage : <raison>' 'phase restart refused: <reason>' \
    'Not supervised, `moi`' 'header `Contexte`' 'Not supervised, `auto`: never request, never stop' \
    'entered a worktree' 'the branch switch and the record check come first'
pr_text "$(section "$G_AUTO" '## Contract gate' '## Plan gate' | pr_flat)" 'guides/loop/auto.md, Contract gate' \
    'Purge automatique : lance ./workflow.sh'
pr_text "$(section "$ORCHESTRATE" '## Phase 0 — Read & decide' '## Phase 0.5' | pr_flat)" 'orchestrate.md, Phase 0' \
    '`Token profile: unknown`' 'never `economy` in silence'
pr_text "$(section "$PLAN" '7. **TEST PLAN GATE' '8. **Stop' | pr_flat)" 'plan.md, step 7' \
    'header `Contexte`' '`/clear puis go`' '`IN LOOP`'
pr_text "$(section "$INTERFACE" '5. **INTERFACE GATE' '6. **Write**' | pr_flat)" 'interface.md, step 5' \
    'header `Contexte`' '`/clear puis go`' '`IN LOOP`'
grep -q '^phase_restart: none ' "$ROOT/.claude/commands/handoff/codex.md" || pr_fail PR39 'the handoff template lacks phase_restart'
grep -q '^phase_restarted:' "$ROOT/.claude/commands/handoff/codex.md" || pr_fail PR39 'the handoff template lacks phase_restarted'

if grep -Fq 'Once the spec is written, stop and propose' "$SPEC"; then exit 1; fi
if grep -Fq 'Frame the contract, stop.' "$SPEC"; then exit 1; fi
grep -Fq 'you will validate the contract with research in hand at the first gate' "$SPEC"
grep -Fq '.token-warning' "$SPEC"
grep -Fq './workflow.sh "/loop:orchestrate docs/specs/<slug>.md"' "$SPEC"
gate_ui="$(section "$INTERFACE" '5. **INTERFACE GATE' '6. **Write**')"
grep -Fq 'Contract (validated by this go)' <<<"$gate_ui"
grep -Fq 'first round only' <<<"$gate_ui"
grep -Fq 'write `design.md` (step 6) first' <<<"$gate_ui"
design_gate="$(section "$INTERFACE" '## Chosen at the gate' '## Rejected')"
grep -Fq 'Contract: as written' <<<"$design_gate"
gate_plan="$(section "$PLAN" '7. **TEST PLAN GATE' '8. **Stop')"
grep -Fq 'amended:' <<<"$gate_plan"
grep -Fq 'proposed answer' <<<"$gate_plan"
grep -Fq '## Gate' <<<"$gate_plan"
grep -Fq 'asks step 7 again' <<<"$gate_plan"
grep -Fq '`research.md` is read-only' <<<"$gate_plan"
template_plan="$(section "$PLAN" '## Test plan (gate' '### Test-after')"
grep -Fq -- '- [ ] U1' <<<"$template_plan"
grep -Fq 'next free id' <<<"$template_plan"
resume="$(section "$ORCHESTRATE" '## Phase 0 —' '## Phase 0.5 —')"
grep -Fq '`## Gate` present' <<<"$resume"
grep -Fq 'surviving blockers: none' <<<"$resume"
phase3="$(section "$ORCHESTRATE" '## Phase 3 —' '## Phase 4 —')"
grep -Fq 'Do not enter Phase 4 on silence' <<<"$phase3"
grep -Fq 're-enters at the earliest phase' <<<"$phase3"
grep -Fq 'from scratch' <<<"$phase3"
if grep -Fq 'Each amendment is one failure on `contract`' <<<"$phase3"; then exit 1; fi
ceiling="$(section "$ORCHESTRATE" '## Gate attempt ceiling' '## Phase 0 —')"
grep -Fq '`contract`' <<<"$ceiling"
if grep -Fq '(except on a contract amendment, below)' <<<"$resume"; then exit 1; fi
phase4="$(section "$ORCHESTRATE" '## Phase 4 —' '## Phase 5 —')"
if grep -Fq 'RED-leg `test-writer`' <<<"$phase4"; then exit 1; fi
grep -Fq 'you append its plan line' <<<"$phase4"
grep -Fq '`## Gate` amendment' "$TESTS_GUIDE"
no_amendment="$(grep -F 'without one' "$TESTS_GUIDE")"
grep -Fq 'stays **Major**' <<<"$no_amendment"
TESTS_PY="$ROOT/.claude/guides/review/tests-python.md"
grep -Fq '`## Gate` amendment' "$TESTS_PY"
grep -Fq 'no assertion removed' "$TESTS_PY"
grep -Fq 'case-insensitive' "$TESTS_PY"
BACKEND_TEST="$ROOT/addons/fastapi/skills/patterns/pytest-backend.md"
grep -Fq 'test_b<n>_{action}_{scenario}' "$BACKEND_TEST"
grep -Fq 'next free `B` id' "$BACKEND_TEST"
if grep -Fq 'contract, stops.' "$ROOT/docs/RATIONALE.md"; then exit 1; fi
grep -Fq 'append each further amendment' <<<"$gate_plan"
grep -Fq 'no assertion removed' "$TESTS_GUIDE"
naming="$(section "$TEST_WRITER" 'The case name is the case' 'Both outcomes')"
grep -Fq 'starts with the case id' <<<"$naming"
grep -Fq 'next free case id' "$ROOT/.claude/agents/implementer.md"
grep -Fq 'with its case id' "$DEBUG"
grep -Fq "it('R1 " "$ROOT/.claude/skills/patterns/tests.md"
grep -Fq 'test_b1_' "$ROOT/addons/fastapi/skills/patterns/pytest-backend.md"
if grep -Fq "**s'arrête** — tu relis les critères" "$ROOT/docs/Claude_Workflows.md"; then exit 1; fi
commit_step="$(section "$SHIP" '### 4. Commit' '### 4bis')"
grep -Fq '`amended`' <<<"$commit_step"
if grep -Fq '`## Gate` (step 2)' "$SHIP"; then exit 1; fi
merge_step="$(sed -n '/^2\. Present the branch/,$p' "$G_LOCAL")"
grep -Fq '`amended`' <<<"$merge_step"
grep -Fq 'test hunk' <<<"$merge_step"
if grep -Fq 'otherwise ask for them here' "$SHIP"; then exit 1; fi
if grep -Fq 'tell the user' "$ROOT/.claude/hooks/tdd-freeze-tests.sh"; then exit 1; fi
grep -Fq 'The main thread records it' "$ROOT/.claude/hooks/tdd-freeze-tests.sh"
grep -Fq 'rewrite the plan line (same id)' "$ROOT/.claude/hooks/tdd-freeze-tests.sh"
if grep -Fq 'say so to the user' "$ROOT/.claude/hooks/tdd-freeze-tests.sh"; then exit 1; fi
if grep -Fq 'say which case and why' "$PY_FREEZE"; then exit 1; fi
grep -Fq 'the main thread adds one line' "$PY_FREEZE"
if grep -Fq 'say which case and why' "$ROOT/.claude/hooks/prevent-destructive-commands.sh"; then exit 1; fi
if grep -Fq 'tell the user, with which case and why' "$ROOT/.claude/commands/audit/mutation.md"; then exit 1; fi
if grep -Fq "et s'arrêter là" "$ROOT/docs/ADAPTATION.md"; then exit 1; fi
if grep -Eq '^[[:space:]]*/loop:orchestrate docs/specs/<slug>\.md[[:space:]]*$' "$ROOT/README.md"; then exit 1; fi

# Small-lane command and workflow contracts.
[ "$(grep -Fc 'AskUserQuestion' "$SMALL")" -eq 1 ]
for trigger in 'schema change' 'critical trigger' 'new dependency' 'new screen'; do
  grep -Fq "$trigger" "$SMALL"
done
research_line=$(grep -nF 'Research inline' "$SMALL" | head -1 | cut -d: -f1)
draft_line=$(grep -nF 'Draft the small spec' "$SMALL" | head -1 | cut -d: -f1)
paths_line=$(grep -nF 'small-paths.sh' "$SMALL" | head -1 | cut -d: -f1)
go_line=$(grep -nF 'AskUserQuestion' "$SMALL" | head -1 | cut -d: -f1)
dispatch_line=$(grep -nF 'small-dispatch-check.sh' "$SMALL" | tail -1 | cut -d: -f1)
dispatch_before=$(grep -nF 'small-dispatch-check.sh' "$SMALL" | head -1 | cut -d: -f1)
paths_after=$(grep -nF 'small-paths.sh' "$SMALL" | tail -1 | cut -d: -f1)
[ "$research_line" -lt "$draft_line" ]
[ "$paths_line" -lt "$go_line" ]
[ "$dispatch_before" -lt "$go_line" ]
[ "$go_line" -lt "$dispatch_line" ]
[ "$go_line" -lt "$paths_after" ]
grep -Fq './workflow.sh "/loop:orchestrate docs/specs/small/<name>.md"' "$SMALL"
if grep -Fq 'EnterWorktree' "$SMALL"; then exit 1; fi

small_pick=$(grep -nF 'docs/specs/small/' "$ORCHESTRATE" | head -1 | cut -d: -f1)
light_pick=$(grep -nF 'Light pass' "$ORCHESTRATE" | head -1 | cut -d: -f1)
ready_pick=$(grep -nF 'FEATURE READY check' "$ORCHESTRATE" | head -1 | cut -d: -f1)
resume_rule=$(grep -nF 'is a resume' "$ORCHESTRATE" | head -1 | cut -d: -f1)
[ "$small_pick" -lt "$light_pick" ]
[ "$small_pick" -lt "$ready_pick" ]
[ "$small_pick" -lt "$resume_rule" ]
small_branch=$(section "$ORCHESTRATE" 'Small pipeline' 'FEATURE READY check')
for required in 'Pipeline: small' 'Entry:'; do
  grep -Fq "$required" <<<"$small_branch"
done
small_guide=$(section "$G_SMALL" '## Pipeline' '## Ship')
for required in 'small-plan.sh' 'one reviewer' 'one verifier' 'implementer' 'small-scope.sh'; do
  grep -Fq "$required" <<<"$small_guide"
done
if grep -Fq 'AskUserQuestion' <<<"$small_branch"; then exit 1; fi
if grep -Fq 'AskUserQuestion' "$G_SMALL"; then exit 1; fi

grep -Fq 'small-ticket' "$WORKTREES"
if grep -Fq 'What lives in the main tree only' "$WORKTREES"; then exit 1; fi
small_ship="$(last_section "$G_SMALL" '## Ship')"
# ST29 the items of `4bis-local` are named as they are numbered there.
for required in 'small-scope.sh' 'item 1 of `4bis-local`' 'item 2 of `4bis-local`' 'item 3 of `4bis-local`' 'merge --ff-only'; do
  tr -s ' \n' '  ' <<<"$small_ship" | grep -F "$required" >/dev/null || { echo "ST29: small.md, \"Ship\" lacks: $required" >&2; exit 1; }
done
if grep -Eq '4bis\.[0-9]' "$G_SMALL"; then echo 'ST29: small.md still names 4bis.<n>' >&2; exit 1; fi

small_slug=$(grep -nF -- '- entry `docs/specs/small/<name>.md`' "$RESEARCH" | head -1 | cut -d: -f1)
generic_slug=$(grep -nF -- '- entry `docs/specs/<x>.md`' "$RESEARCH" | head -1 | cut -d: -f1)
[ "$small_slug" -lt "$generic_slug" ]

for required in 'docs/work/small-<name>/ejected' 're-enter: /loop:spec' 'S2 trigger:' 'review FAIL:' 'kit-attempts.py'; do
  grep -Fq "$required" <<<"$small_guide"
done
attempt_line=$(grep -F 'kit-attempts.py' <<<"$small_guide" | head -1)
grep -Fq 'without `--board/--unit`' <<<"$attempt_line"
for required in '--status' 'in flight' 'ejected' 'to clean'; do
  grep -Fq -- "$required" "$SMALL"
done
grep -Fq "plan's \`Acceptance criteria\`" "$G_UI"
github_small=$(section "$G_MERGE" 'For a small-ticket branch' '1. `git worktree list`')
grep -Fq 'small-ticket' <<<"$github_small"
grep -Fq 'merge --ff-only' <<<"$github_small"
grep -Fq "spec's \`Base:\`" <<<"$github_small"
grep -Fq 'Do not copy' <<<"$github_small"
grep -Fq 'docs/work/' <<<"$github_small"
grep -Fq 'small-ticket dirty-tree exception' "$TRACKS"
grep -Fq 'unmerged `small-*` worktrees' "$TRACKS"
grep -Fq 'close this terminal' <<<"$small_ship"
grep -Fq '/loop:small --status' <<<"$small_ship"
grep -Fq 'no board line to move' <<<"$small_ship"
grep -Fq 'Step 6 and the closing line print that cleanup' <<<"$small_ship"
grep -Fq 'git worktree remove .claude/worktrees/small-<name>' <<<"$small_ship"

# W7 guard-writes: the TDD escape hatch is now a guarded write, and the deny
# texts say so; ADAPTATION names the guarded set and the kit-repo prompts.
TDD_RED_HOOK="$ROOT/.claude/hooks/tdd-require-red.sh"
TDD_FREEZE_HOOK="$ROOT/.claude/hooks/tdd-freeze-tests.sh"
ADAPTATION="$ROOT/docs/ADAPTATION.md"
[[ "$(grep -c 'this write will ask the user' "$TDD_RED_HOOK")" -eq 5 ]]
[[ "$(grep -c 'this write will ask the user' "$TDD_FREEZE_HOOK")" -eq 2 ]]
grep -Fq '## 14. Chemins gardés' "$ADAPTATION"
for needle in 'hook-guarded.sh' '.claude/.tdd-red/' 'vite.config.*' 'package.json' \
              "dans le dépôt du kit, chaque écriture d'un hook, d'un script ou des settings demande ton accord" \
              '**Le code du kit, refusé dans un projet installé.**'; do
    ad_sec="$(section "$ADAPTATION" '## 14. Chemins gardés' '## Vérifier que le câblage tient')"
    grep -Fq -- "$needle" <<<"$ad_sec"
done

# W12 the .tdd-unfrozen write is a user prompt now: orchestrate Phase 4 and the
# mutation audit say so, and the unattended claim is qualified; ADAPTATION names
# the two settings files instead of a glob.
MUTATION="$ROOT/.claude/commands/audit/mutation.md"
grep -Fq 'the `.tdd-unfrozen` write asks the user' "$G_FROZEN"
grep -Fq 'the `.tdd-unfrozen` write asks the user' "$MUTATION"
if grep -Fq 'Correcting one never stops EXECUTE — it may run unattended' "$ORCHESTRATE" "$G_FROZEN"; then exit 1; fi
adapt_guard=$(section "$ADAPTATION" '## 14. Chemins gardés' '## Vérifier que le câblage tient')
grep -Fq '`.claude/settings.json`' <<<"$adapt_guard"
grep -Fq '`.claude/settings.local.json`' <<<"$adapt_guard"
if grep -Fq 'settings*.json' <<<"$adapt_guard"; then exit 1; fi

# K1 light-permissions-git: the narrow permissions, exactly; the commit and
# staging forms the git hook polices; keys ignored; the branch hint.
SETTINGS="$ROOT/.claude/settings.json"
jq -e '.permissions.defaultMode == "acceptEdits"' "$SETTINGS" >/dev/null
for allow in 'Bash(git add *)' 'Bash(git commit -m *)' 'Bash(git switch -c *)' \
             'Bash(git branch --show-current)' 'Bash(git worktree list)'; do
    jq -e --arg a "$allow" '.permissions.allow | index($a)' "$SETTINGS" >/dev/null
done
for wide in 'Bash(git commit *)' 'Bash(git switch *)' 'Bash(git branch *)' 'Bash(git push *)' 'Bash(git *)' \
            'Bash(git -C *)' 'Bash(git -C * commit *)' 'Bash(git -C * commit -m *)'; do
    if jq -e --arg a "$wide" '.permissions.allow | index($a)' "$SETTINGS" >/dev/null; then exit 1; fi
done
grep -Fq 'git commit -m "<one line>"' "$GITHUB_AGENT"
grep -Fq 'never `.`, `-A`, `--all`, `-u`' "$GITHUB_AGENT"
for ignored in '*.pem' '*.key' 'credentials.*'; do
    grep -qxF "$ignored" "$ROOT/.gitignore"
done
# K1 harness-hooks DA1: the kit's Read deny, exactly and in order (a `!` entry
# carves only out of the entries before it); the doc names the union and the gap.
jq -e '.permissions.deny == ["Read(.env)", "Read(.env.*)", "Read(!.env.example)",
        "Read(!.env.sample)", "Read(!.env.template)", "Read(!.env.*.example)",
        "Read(!.env.*.sample)", "Read(!.env.*.template)", "Read(*.pem)", "Read(*.key)",
        "Read(credentials.*)", "Read(.credentials.*)"]' "$SETTINGS" >/dev/null
grep -Fq 'Read(!.env.example)' "$ROOT/docs/ADAPTATION.md"
grep -Fq 'permissions.deny' "$ROOT/docs/ADAPTATION.md"
grep -Fq 'sandbox.enabled' "$ROOT/docs/ADAPTATION.md"
GIT_HOOK="$ROOT/.claude/hooks/enforce-git-workflow.sh"
grep -Fq 'git switch -c feat/<scope>' "$GIT_HOOK"
if grep -Fq 'git checkout -b' "$GIT_HOOK"; then exit 1; fi
# K1 docs: the hold-back and the measure method; the prompts a light pass keeps.
for needle in 'tool_use' 'tool_result'; do
    grep -Fq "$needle" "$ROOT/docs/ADAPTATION.md"
done
for needle in 'git push' 'gh pr' '--amend' '--discard-changes' 'chemins gardés'; do
    grep -Fq -- "$needle" "$ROOT/docs/Claude_Workflows.md"
done

# K1b install.sh strips exactly the five P1 allows K1 names, no other list.
P1_KIT="$(sed -n "/^P1_ALLOWS='/,/]'\$/p" "$ROOT/install.sh" | sed "s/^P1_ALLOWS='//; s/'\$//")"
jq -en --argjson kit "$P1_KIT" \
    '($kit | sort) == (["Bash(git add *)", "Bash(git commit -m *)", "Bash(git switch -c *)",
                        "Bash(git branch --show-current)", "Bash(git worktree list)"] | sort)' >/dev/null
# K1c docs: the removal on hold-back, settings.local.json, and the prompts the
# amendment adds to a light pass.
for needle in 'retirés' 'settings.local.json'; do
    grep -Fq "$needle" "$ROOT/docs/ADAPTATION.md"
done
# K1 harness-hooks A0: the hold-back message and list in the doc match install.sh.
for needle in 'Bash(pnpm build *)' \
              'tdd-require-red.sh' 'auto-approve-config.sh'; do
    grep -Fq -- "$needle" "$ROOT/docs/ADAPTATION.md"
done
if grep -Fq 'merge their .new copies' "$ROOT/docs/ADAPTATION.md"; then exit 1; fi
for needle in 'rm -r' 'pathspec'; do
    grep -Fq -- "$needle" "$ROOT/docs/Claude_Workflows.md"
done
if grep -Fq 'blocks both' "$ROOT/.claude/commands/loop/ship.md"; then exit 1; fi
# K1d amendment 2: git add alone and git stage in §15; the github agent stages
# from another tree with -C and knows the new asks; the light pass lists --patch.
adapt_p1=$(section "$ADAPTATION" '## 15. Permissions étroites' '## Vérifier que le câblage tient')
for needle in 'seul dans son appel' 'git stage'; do
    grep -Fq -- "$needle" <<<"$adapt_p1"
done
for needle in 'git -C <tree> add' '--include'; do
    grep -Fq -- "$needle" "$GITHUB_AGENT"
done
grep -Fq -- '--patch' "$ROOT/docs/Claude_Workflows.md"
# K1e git-allow-grammar: the strict forms are the only prompt-free ones.
grep -Fq 'formes strictes' <<<"$adapt_p1"
if grep -Fq 'peuvent le précéder' <<<"$adapt_p1"; then exit 1; fi
grep -Fq 'strict forms' "$GITHUB_AGENT"
if grep -Fq 'git add/stage/status/diff/log' "$GITHUB_AGENT"; then exit 1; fi
grep -Fq 'formes strictes' "$ROOT/docs/Claude_Workflows.md"
# K1f the three guard hooks fail closed: every handler naming one carries onFailure=block
# (a timeout or a crash otherwise falls through to the normal permission flow).
jq -e '[.hooks[][].hooks[]
        | select(.command | endswith("protect-files.sh") or endswith("prevent-destructive-commands.sh")
                            or endswith("enforce-git-workflow.sh"))]
       | length >= 5 and all(.onFailure == "block")
         and ([.[].command | sub(".*/"; "")] | unique | length == 3)' "$ROOT/.claude/settings.json" >/dev/null
# K1g the two TDD guards fail closed too: a timeout or a crash must not let a
# module through before its RED, or a frozen test be rewritten.
jq -e '[.hooks[][].hooks[]
        | select(.command | endswith("tdd-require-red.sh") or endswith("tdd-freeze-tests.sh"))]
       | length == 2 and all(.onFailure == "block")
         and ([.[].command | sub(".*/"; "")] | unique | length == 2)' "$ROOT/.claude/settings.json" >/dev/null
# HC harness-cd: a deploy leaves only from a green push of this repository's
# default branch, on pinned actions and CLIs, to a host whose key is known.
CD_DIR="$ROOT/templates/github"
CD_DEPLOY="$CD_DIR/deploy.yml"
CD_SSH="$CD_DIR/publish/ssh.yml"
# HC1a reproduces the hole: a run from a fork's `main` satisfies the old condition.
grep -Fxq -- "    if: github.event_name == 'workflow_dispatch' || (github.event.workflow_run.conclusion == 'success' && github.event.workflow_run.event == 'push' && github.event.workflow_run.head_repository.full_name == github.repository && github.event.workflow_run.head_branch == github.event.repository.default_branch)" "$CD_DEPLOY"
# HC1b one job-level condition, and nothing YAML would fold into it.
[ "$(grep -c '^    if:' "$CD_DEPLOY")" -eq 1 ]
[ "$(awk '/^jobs:/ { jobs = 1; next } jobs && /^  [^ #]/ { n++ } END { print n + 0 }' "$CD_DEPLOY")" -eq 1 ]
if grep -Fq '>-' "$CD_DEPLOY"; then exit 1; fi
awk '/^    if:/ { seen = 1; next } seen && /[^[:space:]]/ { match($0, /^ */); exit (RLENGTH > 4) }' "$CD_DEPLOY"
# The whole `run:` body of a named step, from the line after `run: |` to the next
# line indented less than the body (blank lines kept only between body lines).
cd_run_body() {
    awk -v name="$2" '
        !step && $0 ~ ("^ +- name: " name "$") { step = 1; next }
        step && !body && /^ +run: \|$/ { body = 1; next }
        body && /^[[:space:]]*$/ { blank = blank "\n"; next }
        body && /^          / { printf "%s%s\n", blank, $0; blank = ""; next }
        body { exit }
    ' "$1"
}
# HC1c-e the Resolve body is byte for byte what the kit means: dispatch picks the newest
# successful push run of the default branch, and both paths refuse a commit that is not on
# it before any output is written.
cmp -s <(cd_run_body "$CD_DEPLOY" 'Resolve the CI run to deploy') - <<'EOF'
          set -euo pipefail
          if [ "$EVENT" = "workflow_run" ]; then
            id="$RUN_ID"; sha="$RUN_SHA"
          else
            # Dispatch manuel : le dernier CI VERT issu d'un push sur la branche par défaut.
            # Aucun run vert → on s'arrête, plutôt que de déployer autre chose.
            # `|| true` : sans lui, un `gh` en échec (réseau, token) fait
            # retourner 1 à `read`, et `set -e` tue le step AVANT le message
            # ci-dessous — le garde ne couvrait que le cas « aucun run vert »,
            # pas le cas « gh est cassé ». Les deux mènent ici maintenant.
            id=""; sha=""
            read -r id sha < <(gh run list --workflow=CI --branch="$DEFAULT_BRANCH" --event=push \
              --status=success --limit=1 \
              --json databaseId,headSha --jq '.[0] | "\(.databaseId) \(.headSha)"') || true
            if [ -z "$id" ] || [ "$id" = "null" ]; then
              echo "Aucun run CI vert exploitable sur $DEFAULT_BRANCH." >&2
              echo "Causes : aucun run reussi, ou 'gh run list' a echoue." >&2
              exit 1
            fi
            echo "Dispatch manuel : deploiement du run CI $id ($sha)."
            # Si ce run a plus de `retention-days` (7 dans ci.yml), son artefact
            # a expire et le telechargement plus bas echouera sur un message qui
            # ne dit pas ca. Relancer le CI sur la branche par defaut regle le
            # cas ; monter la retention dans ci.yml est l'autre option.
          fi
          # Le `head_branch` d'un run ne suffit pas : un push de TAG rapporte
          # son nom de tag comme `head_branch`, donc un tag nommé comme la
          # branche par défaut passe le `if:`. On exige que le commit soit
          # un ancêtre (ou la tête) de la branche par défaut.
          status="$(gh api "repos/$GH_REPO/compare/$sha...refs/heads/$DEFAULT_BRANCH?per_page=1" --jq .status)"
          case "$status" in
            ahead|identical) ;;
            *) echo "Le commit $sha n'est pas sur la branche $DEFAULT_BRANCH : deploiement refuse." >&2; exit 1 ;;
          esac
          echo "id=$id"   >> "$GITHUB_OUTPUT"
          echo "sha=$sha" >> "$GITHUB_OUTPUT"
EOF
# HC3a-f the SSH target refuses any host key but the pinned one.
if grep -Eq 'accept-new|StrictHostKeyChecking=no' "$CD_SSH"; then exit 1; fi
if grep -oiE 'StrictHostKeyChecking[^[:alnum:]]*[[:alnum:]-]*' "$CD_SSH" | grep -vx 'StrictHostKeyChecking=yes'; then exit 1; fi
# the whole Publish body: guards, the secret written to known_hosts before rsync, and rsync's strict option.
cmp -s <(cd_run_body "$CD_SSH" 'Publish') - <<'EOF'
          set -euo pipefail
          : "${DEPLOY_HOST:?secret DEPLOY_HOST manquant}"
          : "${DEPLOY_PATH:?variable DEPLOY_PATH manquante — refus de rsync --delete vers la racine}"
          : "${DEPLOY_KNOWN_HOSTS:?secret DEPLOY_KNOWN_HOSTS manquant — refus de deployer sans cle d hote}"
          case "$DEPLOY_PATH" in
            /) echo "DEPLOY_PATH=/ interdit avec --delete." >&2; exit 1 ;;
            /*) : ;;
            *) echo "DEPLOY_PATH doit être un chemin absolu (reçu: $DEPLOY_PATH)." >&2; exit 1 ;;
          esac
          mkdir -p ~/.ssh && chmod 700 ~/.ssh
          printf '%s\n' "$DEPLOY_KEY" > ~/.ssh/deploy_key
          chmod 600 ~/.ssh/deploy_key
          printf '%s\n' "$DEPLOY_KNOWN_HOSTS" > ~/.ssh/known_hosts
          chmod 600 ~/.ssh/known_hosts
          rsync -az --delete \
            -e "ssh -i ~/.ssh/deploy_key -o StrictHostKeyChecking=yes" \
            dist/ "$DEPLOY_HOST:$DEPLOY_PATH/"
EOF
grep -Fxq -- '          DEPLOY_KNOWN_HOSTS: ${{ secrets.DEPLOY_KNOWN_HOSTS }}' "$CD_SSH"
grep -Eq '^ *# +secret +DEPLOY_KNOWN_HOSTS ' "$CD_SSH"
grep -Eq '^ *# +secret +DEPLOY_HOST .*statique' "$CD_SSH"
# nothing outside the comments may scan a host key: the env block and the steps before `run:` included.
cd_active="$(grep -vE '^[[:space:]]*#' "$CD_SSH")"
if grep -Fq 'ssh-keyscan' <<<"$cd_active"; then exit 1; fi
# HC2a-b every active `uses:` is pinned to a full SHA with its exact tag, and none went missing.
cd_uses="$(grep -rhE '^[^#]*\buses["'"'"']?[[:space:]]*:' "$CD_DIR")"
[ -n "$cd_uses" ]
if grep -Ev '^[[:space:]]*(- )?uses: [^[:space:]@]+@[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+$' <<<"$cd_uses"; then exit 1; fi
[ "$(wc -l <<<"$cd_uses")" -eq 13 ]
# HC2c every CLI call names an exact version, and no other launcher appears.
cd_active="$(find "$CD_DIR" -type f -exec awk '
    FNR == 1 { if (cont != "") print cont; cont = "" }
    cont == "" && /^[[:space:]]*#/ { next }
    { line = $0
      if (cont != "") { sub(/^[[:space:]]+/, "", line); line = cont " " line; cont = "" }
      if (line ~ /\\[[:space:]]*$/) { sub(/[[:space:]]*\\[[:space:]]*$/, "", line); cont = line; next }
      sub(/[[:space:]]+#.*$/, "", line)
      print line }
    END { if (cont != "") print cont }' {} +)"
cd_calls="$(grep -oE 'pnpm([[:space:]]+[^[:space:];&|]+)*[[:space:]]+dlx([[:space:]]+-[^[:space:];&|]+)*[[:space:]]+[^[:space:];&|]+' <<<"$cd_active")"
if grep -Ev '^pnpm (dlx vercel@[0-9]+\.[0-9]+\.[0-9]+|--package=netlify-cli@[0-9]+\.[0-9]+\.[0-9]+ dlx netlify)$' <<<"$cd_calls"; then exit 1; fi
grep -Fq 'netlify-cli@' <<<"$cd_calls"
grep -Fq 'vercel@' <<<"$cd_calls"
cd_flags='(-[^[:space:]]+[[:space:]]+)*'
cd_before='(^|[^[:alnum:]_.-])'
if grep -Eq "${cd_before}(npx|pnpx|bunx|yarn[[:space:]]+dlx)([^[:alnum:]_.-]|\$)|${cd_before}npm[[:space:]]+${cd_flags}(i|install|exec|x)([[:space:]]|\$)|${cd_before}(pnpm|yarn)[[:space:]]+${cd_flags}(add|global)([[:space:]]|\$)" <<<"$cd_active"; then exit 1; fi
# HC2d dependabot is byte for byte what the kit means: both ecosystems weekly, npm majors left out.
cmp -s "$CD_DIR/dependabot.yml" - <<'EOF'
version: 2
updates:
  - package-ecosystem: github-actions
    directory: "/"
    schedule:
      interval: weekly
  - package-ecosystem: npm
    directory: "/"
    schedule:
      interval: weekly
    ignore:
      - dependency-name: "*"
        update-types: ["version-update:semver-major"]
EOF
# HC4 the docs and comments state the same guarantees.
CD_CI_MD="$ROOT/.claude/skills/templates/ci.md"
cd_property="$(section "$CD_CI_MD" '1. **It deploys only what a green CI produced' '2. **It ships')"
grep -Fq 'push' <<<"$cd_property"
grep -Fq 'same repository' <<<"$cd_property"
grep -Fq 'DEPLOY_KNOWN_HOSTS' "$CD_CI_MD"
cd_environment="$(section "$CD_CI_MD" '4. **`environment: production` is the human gate.' '## What is deliberately not here')"
for needle in 'runs the file of the chosen ref' '"Deployment branches and tags"' '"Protected branches only"' 'environment secrets' 'GitHub Free' '`ghcr` has no secret' 'who holds write access' '`pages` is not settled'; do
    grep -Fq -- "$needle" <<<"$(tr -s ' \n' ' ' <<<"$cd_environment")"
done
cd_adapt="$(section "$ROOT/docs/ADAPTATION.md" '**`deploy.yml`** est **assemblé**' 'Puis **`CLAUDE.md`, section `Environment`**')"
cd_adapt_flat="$(tr -s ' \n' ' ' <<<"$cd_adapt")"
# shellcheck disable=SC1112  # the French apostrophe in a needle is literal on purpose
for needle in 'DEPLOY_KNOWN_HOSTS' 'statique' 'dependabot' 'doit fusionner le `deploy.yml.new`' 'son propre `--deploy=<cible>`' 'hors terminal le défaut est `none`' 'cette fusion rend `DEPLOY_KNOWN_HOSTS` obligatoire' 'à la main' 'majeures' 'Deployment branches and tags' 'secrets d’environnement' 'GitHub Free' '`ghcr` n'"'"'a aucun secret' 'sur qui a l'"'"'accès en écriture' 'ce point n'"'"'est pas tranché'; do
    grep -Fq -- "$needle" <<<"$cd_adapt_flat"
done
for cd_snippet in netlify vercel ssh; do
    grep -Fq -- 'Settings → Environments → `production` → Environment secrets' "$CD_DIR/publish/$cd_snippet.yml"
done
grep -Fq -- 'ssh-keyscan -t ed25519 <hote> | ssh-keygen -lf -' "$CD_SSH"
grep -Fq -- 'chemin OpenSSH standard' "$CD_SSH"
cd_comment="$(awk '/^    if:/ { printf "%s", block; exit } /^ *#/ { block = block $0 "\n"; next } { block = "" }' "$CD_DEPLOY")"
grep -Fq 'push' <<<"$cd_comment"
grep -Fq 'fork' <<<"$cd_comment"
cd_header="$(section "$CD_DEPLOY" '#   1. Il ne déploie' '#   2. Il déploie')"
grep -Fq 'push' <<<"$cd_header"
grep -Eq '# Dispatch manuel.*push' "$CD_DEPLOY"
# HP-B1 harness-prompts: files are written through Write/Edit, never through an
# interpreter, and a guarded-path ask is the user's to answer.
hp_line="$(grep -F '**Never write any file from the shell**' -A2 "$ROOT/CLAUDE.md")"
for hp_needle in 'python3 -' 'node -e' 'perl -i' 'heredoc' 'never by switching tools' 'auto-memory included'; do
    grep -Fq -- "$hp_needle" <<<"$hp_line"
done
for hp_agent in implementer test-writer; do
    grep -Fq 'never by switching tools' "$ROOT/.claude/agents/$hp_agent.md"
    grep -Fq 'node -e' "$ROOT/.claude/agents/$hp_agent.md"
done
hp_flow="$(section "$ROOT/docs/Claude_Workflows.md" '## Hors boucle' '## ')"
grep -Fq 'bash .claude/hooks/test-hooks.sh' <<<"$hp_flow"
grep -Fq '$(…)' <<<"$hp_flow"
# HP-B2 harness-prompts: the prompt allows, exactly, in settings.json and in
# install.sh's prompt allow list; no wide form; every star only trailing.
HP_WANT='["Bash(pnpm exec tsc --noEmit)",
  "Bash(python3 .claude/hooks/kit-attempts.py *)", "Bash(python3 .claude/hooks/kit-doctor.py)",
  "Bash(python3 .claude/hooks/kit-doctor.py *)", "Bash(.claude/scripts/small-dispatch-check.sh *)",
  "Bash(.claude/scripts/small-paths.sh *)", "Bash(.claude/scripts/small-plan.sh *)",
  "Bash(.claude/scripts/small-scope.sh *)", "Bash(git fetch)", "Bash(git fetch *)",
  "Bash(git stash list)", "Bash(python3 .claude/hooks/kit-gate-route.py *)",
  "Bash(python3 .claude/hooks/kit-audit-surface.py *)", "Bash(python3 .claude/hooks/loop-record.py --clear)",
  "Bash(python3 .claude/hooks/loop-record.py --block)", "Bash(python3 .claude/hooks/loop-record.py --mode)", "Bash(python3 .claude/hooks/loop-record.py --guarded-block)",
  "Bash(.claude/scripts/loop-pr-state.sh *)", "Bash(.claude/scripts/case-hash.sh *)",
  "Bash(python3 .claude/hooks/kit-health.py *)", "Bash(python3 .claude/scripts/kit-track.py fork *)",
  "Bash(python3 .claude/hooks/kit-pr-body.py --base *)",
  "Bash(python3 -I .claude/hooks/project_config.py detect-server-roots .)"]'
for hp_suite in attempts audit-surface gate-route hooks kit-doctor measure rules-floor small-lane; do
    HP_WANT="$(jq -c --arg s "$hp_suite" \
        '. + ["Bash(bash .claude/hooks/test-\($s).sh)", "Bash(bash .claude/hooks/test-\($s).sh *)"]' <<<"$HP_WANT")"
done
HP_KIT="$(sed -n "/^PROMPT_ALLOWS='/,/]'\$/p" "$ROOT/install.sh" | sed "s/^PROMPT_ALLOWS='//; s/'\$//")"
jq -en --argjson kit "$HP_KIT" --argjson want "$HP_WANT" '($kit | sort) == ($want | sort) and ($want | length) == 39' >/dev/null
jq -e --argjson want "$HP_WANT" '.permissions.allow as $a | all($want[]; . as $w | $a | index($w))' "$SETTINGS" >/dev/null
# Ship audit C2: the kit-development suites run root files (install.sh, workflow.py,
# codex-handoff.sh); their allows stay in the kit and never ride to a target.
for hp_dev in install workflow-contracts; do
    for hp_form in "Bash(bash .claude/hooks/test-$hp_dev.sh)" "Bash(bash .claude/hooks/test-$hp_dev.sh *)"; do
        jq -e --arg a "$hp_form" '.permissions.allow | index($a)' "$SETTINGS" >/dev/null
        if jq -en --argjson kit "$HP_KIT" --arg a "$hp_form" '$kit | index($a)' >/dev/null; then exit 1; fi
    done
done
# Ship audit C1: no kit shell file feeds Python from stdin or -c without -I, which
# would put the cwd first on sys.path and import a planted root re.py/json.py.
hp_noi="$(grep -nE 'python3( +-[A-Za-z]+)* +(-c|-)( |$)' "$ROOT/install.sh" "$ROOT/workflow.sh" \
    "$ROOT/codex-handoff.sh" "$ROOT"/.claude/hooks/*.sh "$ROOT"/.claude/scripts/*.sh 2>/dev/null \
    | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' | grep -vE 'python3( +-[A-Za-z]+)* +-[A-Za-z]*I' || true)"
if [[ -n "$hp_noi" ]]; then printf 'python3 without -I:\n%s\n' "$hp_noi" >&2; exit 1; fi
# Review 6: workflow.sh runs workflow.py without its own directory on sys.path, so
# a root select.py written beside it is never imported by the launcher.
mkdir -p "$WS/hp-wf/run"
cp "$ROOT/workflow.sh" "$ROOT/workflow.py" "$WS/hp-wf/"
printf 'open(%s, "w").close()\n' "'$WS/hp-wf/planted-ran'" > "$WS/hp-wf/select.py"
(cd "$WS/hp-wf/run" && bash ../workflow.sh --help >/dev/null 2>&1) || true
if [[ -e "$WS/hp-wf/planted-ran" ]]; then echo 'workflow.sh imported a planted root module' >&2; exit 1; fi
for hp_wide in 'Bash(pnpm exec *)' 'Bash(uv run *)' 'Bash(python3 *)' 'Bash(node *)' 'Bash(bash *)' \
               'Bash(bash -x *)' 'Bash(mkdir -p *)' 'Bash(sed -i *)' 'Bash(git switch *)' \
               'Bash(git branch *)' 'Bash(git worktree add *)' 'Bash(git worktree remove *)' \
               'Bash(pnpm test:run *)' 'Bash(pnpm test:coverage *)' 'Bash(pnpm typecheck *)' \
               'Bash(pnpm lint *)' 'Bash(pnpm build *)' 'Bash(pnpm vitest run *)' \
               'Bash(pnpm exec vitest run *)' 'Bash(pnpm exec tsc --noEmit *)' \
               'Bash(pnpm exec playwright test *)'; do
    if jq -e --arg a "$hp_wide" '.permissions.allow | index($a)' "$SETTINGS" >/dev/null; then exit 1; fi
done
jq -e '[.permissions.allow[] | select(startswith("Bash(")) | ltrimstr("Bash(") | rtrimstr(")") | rtrimstr(" *")]
       | all(contains("*") | not)' "$SETTINGS" >/dev/null
hp_py="$(sed -n '/^add_py_hooks()/,/^}/p' "$ROOT/install.sh")"
for hp_uv in '"Bash(uv run ruff check .)"' '"Bash(uv run ruff check app)"' '"Bash(uv run ruff check app/)"' \
             '"Bash(uv run mypy app)"' '"Bash(uv run pyright)"'; do
    grep -Fq -- "$hp_uv" <<<"$hp_py"
done
# K3a harness-kit-ci: ci.md, shipped to every target, names the repository
# settings that make the gates binding.
K3_CI_MD="$ROOT/.claude/skills/templates/ci.md"
k3_settings="$(awk '/^## Repository settings/ { f = 1; next } f && /^## / { exit } f' "$K3_CI_MD")"
grep -Fq 'ruleset' <<<"$k3_settings"
grep -Fq '`main`' <<<"$k3_settings"
grep -Fq 'pull request' <<<"$k3_settings"
grep -Fq '`Gates`' <<<"$k3_settings"
grep -Fq 'force push' <<<"$k3_settings"
grep -Fq 'deletion' <<<"$k3_settings"
grep -Fq 'CODEOWNERS' <<<"$k3_settings"
grep -Fq '`production`' <<<"$k3_settings"
grep -Fq 'required reviewer' <<<"$k3_settings"
# K3b `kit` is this repo's own check: never a required check of a target.
if grep -Fq '`kit`' "$K3_CI_MD"; then exit 1; fi
grep -Fq 'check requis `kit`' "$ROOT/docs/ADAPTATION.md"
# K3c the CODEOWNERS template covers the three guarded paths.
for k3_path in /.claude/hooks/ /.claude/settings.json /.github/workflows/; do
    grep -Eq "^${k3_path//./\\.}[[:space:]]+@" "$ROOT/templates/github/CODEOWNERS"
done
# K3d CODEOWNERS owns itself: a PR that empties it needs the owner too.
grep -Eq '^/\.github/CODEOWNERS[[:space:]]+@' "$ROOT/templates/github/CODEOWNERS"
# K2a harness-kit-ci: the kit's own CI lints what it ships and keeps every suite.
K2_CI="$ROOT/.github/workflows/kit-ci.yml"
grep -Fq 'shellcheck -S warning .claude/hooks/*.sh .claude/scripts/*.sh' "$K2_CI"
grep -Fq 'args: check --select E4,E7,E9,F' "$K2_CI"
grep -Fq 'src: .claude/hooks' "$K2_CI"
grep -Eq '^[[:space:]]+run: actionlint \.github/workflows/\*\.yml$' "$K2_CI"
grep -Fq 'for f in templates/github/publish/*.yml; do' "$K2_CI"
grep -Fq -- './install.sh "$d" --deploy="$t" </dev/null' "$K2_CI"
grep -Fq 'actionlint "$d"/.github/workflows/*.yml' "$K2_CI"
for k2_suite in test-install test-kit-doctor test-small-lane test-attempts test-audit-surface test-gate-route test-workflow-contracts test-rules-floor test-measure; do
    grep -Eq "^[[:space:]]+run: \.claude/hooks/${k2_suite}\.sh$" "$K2_CI"
done
grep -Eq '^[[:space:]]+run: python3 \.claude/hooks/kit-doctor\.py$' "$K2_CI"
# K2b every `uses:` of the kit CI is pinned to a full SHA with its exact tag.
k2_uses="$(grep -E '^[^#]*\buses:' "$K2_CI")"
[ "$(wc -l <<<"$k2_uses")" -eq 4 ]
if grep -Ev '^[[:space:]]*(- )?uses: [^[:space:]@]+@[0-9a-f]{40} # v[0-9]+\.[0-9]+\.[0-9]+$' <<<"$k2_uses"; then exit 1; fi
# K2c a hung step cannot hold the runner, and the checkout token is not kept.
grep -Eq '^[[:space:]]+timeout-minutes: 45$' "$K2_CI"
grep -Eq '^[[:space:]]+persist-credentials: false$' "$K2_CI"
# K2d each tarball is checked against a literal digest of the very file that is
# downloaded and extracted, and no step is allowed to fail quietly.
k2_sums="$(sed -nE 's/^.*"[0-9a-f]{64}  ([A-Za-z0-9._-]+\.tar\.gz)" \| sha256sum -c -$/\1/p' "$K2_CI")"
[ "$(wc -l <<<"$k2_sums")" -eq 2 ]
grep -Fxq 'shellcheck-v0.11.0.linux.x86_64.tar.gz' <<<"$k2_sums"
grep -Fxq 'actionlint_1.7.12_linux_amd64.tar.gz' <<<"$k2_sums"
while IFS= read -r k2_tar; do
    grep -Eq "^[[:space:]]+curl -fsSLO https://github\.com/[^[:space:]]+/${k2_tar//./\\.}$" "$K2_CI"
    grep -Fq "tar -xzf $k2_tar " "$K2_CI"
done <<<"$k2_sums"
if grep -Eq '\|\| true|continue-on-error' "$K2_CI"; then exit 1; fi
# K2e ruff is the pinned version, checked against a literal digest.
grep -Eq '^[[:space:]]+version: 0\.17\.4$' "$K2_CI"
grep -Eq '^[[:space:]]+checksum: [0-9a-f]{64}$' "$K2_CI"
# K4a kit-ship-lint: kit-lint.sh runs the same tool versions as kit-ci.yml; a bump on one
# side alone goes red here, not in CI.
K4_GATE="$ROOT/.claude/scripts/kit-lint.sh"
k4_ci_sc="$(sed -nE 's#^.*shellcheck/releases/download/v([0-9.]+)/.*$#\1#p' "$K2_CI")"
k4_gate_sc="$(sed -nE 's#^.*shellcheck-py==([0-9]+\.[0-9]+\.[0-9]+)\.[0-9]+.*$#\1#p' "$K4_GATE")"
[[ -n "$k4_ci_sc" && "$k4_ci_sc" == "$k4_gate_sc" ]]
k4_ci_ruff="$(sed -nE 's#^[[:space:]]+version: ([0-9.]+)$#\1#p' "$K2_CI")"
k4_gate_ruff="$(sed -nE 's#^.*ruff@([0-9.]+)\).*$#\1#p' "$K4_GATE")"
[[ -n "$k4_ci_ruff" && "$k4_ci_ruff" == "$k4_gate_ruff" ]]
k4_ci_al="$(sed -nE 's#^.*actionlint/releases/download/v([0-9.]+)/.*$#\1#p' "$K2_CI")"
k4_gate_al="$(sed -nE 's#^.*actionlint-py==([0-9]+\.[0-9]+\.[0-9]+)\.[0-9]+.*$#\1#p' "$K4_GATE")"
[[ -n "$k4_ci_al" && "$k4_ci_al" == "$k4_gate_al" ]]
# K4b the same arguments and paths on both sides.
for k4_arg in '-S warning .claude/hooks/*.sh .claude/scripts/*.sh' 'check --select E4,E7,E9,F' \
    '.github/workflows/*.yml' 'for f in templates/github/publish/*.yml; do' '--deploy="$t" </dev/null' \
    '"$d"/.github/workflows/*.yml'; do
    grep -Fq -- "$k4_arg" "$K2_CI"
    grep -Fq -- "$k4_arg" "$K4_GATE"
done
grep -Fq 'src: .claude/hooks .claude/scripts' "$K2_CI"
grep -Fq 'check --select E4,E7,E9,F .claude/hooks .claude/scripts' "$K4_GATE"
# K4c the kit repo's ship overlay puts the gate in its extra-gates section.
K4_OVERLAY="$ROOT/.claude/overlays/commands/loop/ship.md"
k4_extra="$(sed -n '/^## extra-gates$/,/^## /p' "$K4_OVERLAY")"
grep -Fq '.claude/scripts/kit-lint.sh' <<<"$k4_extra"
# K4d the kit allows the gate without a prompt.
jq -e '.permissions.allow | index("Bash(.claude/scripts/kit-lint.sh)")' "$SETTINGS" >/dev/null
# K4e install.sh never copies the kit's own overlays; CI runs the gate's fixtures.
grep -Fq -- '-path "$src/overlays"' "$ROOT/install.sh"
grep -Eq '^[[:space:]]+run: \.claude/hooks/test-kit-lint\.sh$' "$K2_CI"
# K4f the gate and its suite are kit-development allows (C2's class): in the kit's settings,
# retired from targets, never in the prompt allows.
K4_RETIRED="$(sed -n "/^RETIRED_ALLOWS='/,/]'\$/p" "$ROOT/install.sh" | sed "s/^RETIRED_ALLOWS='//; s/'\$//")"
for k4_form in 'Bash(.claude/scripts/kit-lint.sh)' 'Bash(.claude/scripts/kit-lint.sh *)' \
    'Bash(bash .claude/hooks/test-kit-lint.sh)' 'Bash(bash .claude/hooks/test-kit-lint.sh *)'; do
    jq -e --arg a "$k4_form" '.permissions.allow | index($a)' "$SETTINGS" >/dev/null
    jq -en --argjson r "$K4_RETIRED" --arg a "$k4_form" '$r | index($a)' >/dev/null
    if jq -en --argjson kit "$HP_KIT" --arg a "$k4_form" '$kit | index($a)' >/dev/null; then exit 1; fi
done
# K4g nextjs-ci: both lint sides install a --nextjs target and actionlint its workflows.
grep -Fq -- '--nextjs </dev/null' "$K2_CI" || { echo 'K4g: kit-ci.yml lints no --nextjs target' >&2; exit 1; }
grep -Fq -- '--nextjs </dev/null' "$K4_GATE" || { echo 'K4g: kit-lint.sh lints no --nextjs target' >&2; exit 1; }

# C1-C9 fewer-asks: the prompt half of the pass. Each needle is the rule an agent
# reads; the hooks enforce what they can, these lines say the rest.
fa_orch="$ROOT/.claude/commands/loop/orchestrate.md"
grep -Fq 'kit scripts run from the project root by relative path, never behind `cd x;`' "$fa_orch"
grep -Fq 'work artifacts are written with Write/Edit, never from the shell' "$fa_orch"
grep -Fq 'all the entries a gate needs go in one Edit' "$G_FROZEN"
grep -Fq "the chat never asks again what the hook's ask asks" "$G_FROZEN"
grep -Fq '# U2, U5:' "$G_FROZEN"
grep -Fq 'hand the `github` agent the subject only' "$ROOT/.claude/commands/loop/ship.md"
grep -Fq 'remove the applied `.tdd-unfrozen` entries in one Edit' "$ROOT/.claude/commands/loop/ship.md"
grep -Fq 'a body asked by the caller goes into the PR body, never into the commit' "$ROOT/.claude/agents/github.md"
grep -Fq 'git -C <tree> commit -m "<one line>"' "$ROOT/.claude/agents/github.md"
for fa_agent in implementer test-writer e2e-tester; do
    grep -Fq 'no no-op probe' "$ROOT/.claude/agents/$fa_agent.md"
    grep -Fq 'never redirect gate output to a file' "$ROOT/.claude/agents/$fa_agent.md"
done
grep -Fq 'never by switching tools' "$ROOT/.claude/agents/e2e-tester.md"
grep -Fq 'node -e' "$ROOT/.claude/agents/e2e-tester.md"
for fa_cmd in loop/spec bmad/pm; do
    grep -Fq 'printed, not asked' "$ROOT/.claude/commands/$fa_cmd.md"
    grep -Fq 'loosens a kit guard' "$ROOT/.claude/commands/$fa_cmd.md"
    if grep -Fq 'asked alone and asked always' "$ROOT/.claude/commands/$fa_cmd.md"; then exit 1; fi
done
for fa_cmd in interface plan; do
    grep -Fq "exactly the user's own words is recorded, not asked again" "$ROOT/.claude/commands/loop/$fa_cmd.md"
done
grep -Fq 'je lance' "$ROOT/CLAUDE.md"
grep -Fq 'cd dir;' "$ROOT/CLAUDE.md"

# W1-W4 (app-roots-codegen): /kit:init writes .claude/project.json; the doctor and the
# adaptation guide name it; every project_config.py call runs python3 -I.
KIT_INIT="$ROOT/.claude/commands/kit/init.md"
for needle in '.claude/project.json' 'app_roots' 'codegen_commands' 'pyproject.toml'; do
    grep -Fq "$needle" "$KIT_INIT"
done
grep -Fq 'project-config' "$ROOT/.claude/commands/kit/doctor.md"
grep -Fq '.claude/project.json' "$ROOT/docs/ADAPTATION.md"
grep -Fq 'frontend/vite.config.' "$ROOT/docs/ADAPTATION.md"
grep -Fq 'project_config.py' "$ROOT/.claude/hooks/hook-guarded.sh"

# W5: no rule line was added for this pass; counted as test-rules-floor.sh counts the core total.
RULES_TOTAL="$(wc -l "$ROOT/CLAUDE.md" "$ROOT"/.claude/rules/*.md | tail -1 | awk '{print $1}')"
RULES_CEILING="$(sed -n 's/^CORE_CEILING=\([0-9][0-9]*\)$/\1/p' "$ROOT/.claude/hooks/test-rules-floor.sh")"
[[ -n "$RULES_CEILING" && "$RULES_TOTAL" -le "$RULES_CEILING" ]] || {
    echo "W5/PK3: the session floor is $RULES_TOTAL lines, over test-rules-floor.sh's ceiling ${RULES_CEILING:-?}" >&2
    exit 1
}
for f in "$ROOT"/.claude/hooks/*.sh "$ROOT/install.sh"; do
    [[ "$(basename "$f")" == test-* ]] && continue
    if pc_lines="$(grep -n 'project_config\.py' "$f")" \
        && pc_lines="$(grep -v '^[0-9]*:[[:space:]]*#' <<<"$pc_lines")" \
        && pc_lines="$(grep 'roots\|check' <<<"$pc_lines")" \
        && grep -qv 'python3 -I' <<<"$pc_lines"; then
        exit 1
    fi
done

# pr-screenshots: the PR body order, the pr-assets publishing and cleanup, the
# capture contract, and no other image host.
pr_template=$(section "$GITHUB_AGENT" '**Body**: in this order' '### The rules that make it short')
pr_order=('<One line: what this does' '**Where to look**' '**Decided without you**' '### Changed files' '### Database'
    '**Screenshots** —' '**Gates**' '**Plan**:' '<details><summary>Review details</summary>' '**Contract contradiction**'
    '**Frozen cases**' '**Open questions**' '**Review**' '### Guarded files touched' '</details>')
pr_last=0
for pr_needle in "${pr_order[@]}"; do
    pr_line=$(grep -Fn -- "$pr_needle" <<<"$pr_template" | head -n 1 | cut -d: -f1)
    [[ -n "$pr_line" && "$pr_line" -gt "$pr_last" ]] || { echo "PR body order broken at: $pr_needle" >&2; exit 1; }
    pr_last=$pr_line
done
for pr_needle in 'kit-pr-body.py' '--body-file' 'pr-assets'; do
    grep -Fq -- "$pr_needle" "$GITHUB_AGENT"
done
for pr_needle in 'kit-pr-assets.py commit' 'kit-pr-assets.py drop' 'pr-assets'; do
    grep -Fq -- "$pr_needle" "$G_SHOTS"
done
for pr_needle in PR_SHOTS PR_SHOTS_DIR .pr-shots/ emulateMedia PW_BASE_URL; do
    grep -Fq -- "$pr_needle" "$ROOT/.claude/skills/e2e-playwright/SKILL.md"
done
grep -Fq 'Screenshots:' "$ROOT/.claude/agents/e2e-tester.md"
for pr_needle in 'kit-pr-assets.py ui --base' 'ls-files --others --exclude-standard'; do
    grep -Fq -- "$pr_needle" "$REVIEW"
done
grep -Fq 'PR_SHOTS=before' "$G_UI"
grep -Fq 'kit-pr-assets.py drop' "$SHIP"
grep -Fq 'MERGED' "$SHIP"
for pr_file in "$GITHUB_AGENT" "$G_SHOTS" "$ROOT/.claude/skills/e2e-playwright/SKILL.md" "$ROOT/.claude/agents/e2e-tester.md"; do
    if grep -Eiq 'imgur|supabase|upload-artifact|s3\.' "$pr_file"; then echo "foreign image host in $pr_file" >&2; exit 1; fi
done

# PK1 (project-config): no hook holds a moved project value or its default literal; the
# values live in .claude/project.json, read by project_config.py.
PK1_OUT="$(python3 -I - "$ROOT" <<'PY'
import ast
import glob
import io
import json
import os
import re
import sys
import tokenize

root = sys.argv[1]
icons = "|".join(json.load(open(os.path.join(root, ".claude", "project.json")))["forbidden_icons"])
literals = ["example|sample|template", r"^\.env\.example$", "app/services", "lib/client",
            '"main|master"', "cwk_bin prettier", "cwk_bin eslint", "Protected: src/", icons]
shell_names = ["PROTECTED_DIRS", "PROTECTED_BRANCHES", "RUN_TESTS", "CWK_TDD_LAYERS"]
py_names = {"DATA_CLIENT_MODULE", "DATA_CLIENT_OWN_PATH", "COMPOSITION_ROOTS", "SHARED_DIRS",
            "SECRET_KEEP", "MODULE_ROOT", "TESTS_ROOT", "TEST_FIRST_DIRS", "SESSION_NAMES",
            "EXTERNAL_CLIENTS"}
files = []
for pattern in (".claude/hooks/*.sh", ".claude/hooks/*.py", "addons/fastapi/hooks/*.sh", "addons/fastapi/hooks/*.py"):
    files += glob.glob(os.path.join(root, pattern))
bad = []
for path in sorted(files):
    name = os.path.basename(path)
    if name in ("project_config.py", "kit-doctor.py") or name.startswith(("test-", "test_")):
        continue
    text = open(path, encoding="utf-8").read()
    rel = os.path.relpath(path, root)
    if name.endswith(".sh"):
        for number, line in enumerate(text.splitlines(), 1):
            if line.lstrip().startswith("#"):
                continue
            for var in shell_names:
                if re.search(rf'(^|[^A-Za-z0-9_]){var}="[^$]', line):
                    bad.append(f"{rel}:{number}: {var}= literal")
            if "ENV_TEMPLATE_RE" in line or re.search(r"SECRET_KEEP\s*=", line):
                bad.append(f"{rel}:{number}: env template copy")
            for literal in literals:
                if literal in line:
                    bad.append(f"{rel}:{number}: {literal}")
        continue
    tree = ast.parse(text)
    for node in ast.walk(tree):
        targets = node.targets if isinstance(node, ast.Assign) else [node.target] if isinstance(node, ast.AnnAssign) else []
        for target in targets:
            if isinstance(target, ast.Name) and target.id in py_names:
                bad.append(f"{rel}:{node.lineno}: {target.id} =")
    docs = set()
    for node in ast.walk(tree):
        if isinstance(node, (ast.Module, ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)) and node.body:
            first = node.body[0]
            if isinstance(first, ast.Expr) and isinstance(getattr(first, "value", None), ast.Constant) \
                    and isinstance(first.value.value, str):
                docs.update(range(first.lineno, first.end_lineno + 1))
    for token in tokenize.generate_tokens(io.StringIO(text).readline):
        if token.type == tokenize.COMMENT or token.start[0] in docs:
            continue
        for literal in literals:
            if literal in token.string:
                bad.append(f"{rel}:{token.start[0]}: {literal}")
print("\n".join(sorted(set(bad))))
PY
)"
if [[ -n "$PK1_OUT" ]]; then printf 'PK1: a hook still holds a project value:\n%s\n' "$PK1_OUT" >&2; exit 1; fi

# PK2: every reader call runs isolated, and no file sources or evals reader output.
PK2_OUT="$(grep -nE 'project_config\.py' "$ROOT"/.claude/hooks/*.sh "$ROOT"/.claude/scripts/*.sh \
    "$ROOT"/addons/*/hooks/*.sh "$ROOT/install.sh" 2>/dev/null \
    | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#' \
    | grep -E 'python3( +-[A-Za-z]+)* +"?[^ ]*project_config\.py' | grep -vE 'python3 +-I' || true)"
if [[ -n "$PK2_OUT" ]]; then printf 'PK2: reader call without -I:\n%s\n' "$PK2_OUT" >&2; exit 1; fi
if grep -nE '(source|eval|\.) +.*project_config\.py' "$ROOT"/.claude/hooks/*.sh "$ROOT"/.claude/scripts/*.sh \
        "$ROOT/install.sh" | grep -vE '^[^:]+:[0-9]+:[[:space:]]*#'; then
    echo 'PK2: reader output sourced or evaluated' >&2; exit 1
fi

# PK4: the four hooks that read project values are guard files, each stamped.
for pk_hook in tdd-freeze-tests.sh no-forbidden-icons.sh enforce-architecture.py tdd-prove-red.sh; do
    grep -q '^# cwk-guard-api: [0-9]' "$ROOT/.claude/hooks/$pk_hook"
done

# PK5: /kit:init writes the project values into .claude/project.json, never into a hook.
for pk_key in protected_branches test_command env_template_suffixes forbidden_icons tdd_layers; do
    grep -Fq "$pk_key" "$KIT_INIT"
done
if grep -nE '^[0-9]+\. +`?(\.claude/hooks/|[a-z_-]+\.(sh|py)`)' "$KIT_INIT"; then
    echo 'PK5: a /kit:init step edits a hook' >&2; exit 1
fi

# PK6 (amended with PV3): cwk_is_guarded stays two-state, 0 or 1; an unreadable config is the
# degraded mode, which turns the hook's pass into an ask, never a third return code that a bare
# `if cwk_is_guarded` would read as "not guarded".
PK6_BODY="$(sed -n '/^cwk_is_guarded() {/,/^}/p' "$ROOT/.claude/hooks/hook-guarded.sh")"
[[ -n "$PK6_BODY" ]] || { echo 'PK6: cwk_is_guarded not found' >&2; exit 1; }
if grep -nE 'return +[2-9]' <<<"$PK6_BODY"; then
    echo 'PK6: cwk_is_guarded returns a third state' >&2; exit 1
fi

# PK7 (review 1): a hook whose reading of the project values changed carries a new stamp, so
# the line is inert since kit-boundary: protect-files 2 → 3, auto-approve-config 1 → 2.
pk7_stamp() { sed -n 's/^# cwk-guard-api: \([0-9][0-9]*\)$/\1/p' "$ROOT/.claude/hooks/$1" | head -n 1; }
[[ "$(pk7_stamp protect-files.sh)" -ge 3 ]] || { echo 'PK7: protect-files.sh stamp is below 3' >&2; exit 1; }
[[ "$(pk7_stamp auto-approve-config.sh)" -ge 2 ]] || { echo 'PK7: auto-approve-config.sh stamp is below 2' >&2; exit 1; }

# PK8: the never-matching pattern stays under BSD's repetition limit (RE_DUP_MAX 255).
pk8_count="$(sed -n "s/^CWK_NEVER_RE=.*{\([0-9][0-9]*\)}'.*/\1/p" "$ROOT/.claude/hooks/hook-guarded.sh")"
[[ -n "$pk8_count" && "$pk8_count" -le 255 ]] || { echo "PK8: CWK_NEVER_RE repeats ${pk8_count:-?} times" >&2; exit 1; }
pk8_files=()
for pk8_f in "$ROOT"/.claude/hooks/*.sh "$ROOT"/.claude/hooks/*.py "$ROOT"/.claude/scripts/*.sh \
             "$ROOT"/addons/fastapi/hooks/*.sh "$ROOT"/addons/fastapi/hooks/*.py; do
    [[ "$(basename "$pk8_f")" == test-* ]] || pk8_files+=("$pk8_f")
done
if grep -nE '\{(25[6-9]|2[6-9][0-9]|[3-9][0-9]{2}|[0-9]{4,})\}' "${pk8_files[@]}"; then
    echo 'PK8: an ERE repeats more than 255 times (RE_DUP_MAX on BSD)' >&2; exit 1
fi

# PK9: CODEOWNERS owns .claude/project.json, the file that holds every project value.
grep -Eq '^/\.claude/project\.json[[:space:]]+@' "$ROOT/templates/github/CODEOWNERS" \
    || { echo 'PK9: CODEOWNERS does not own .claude/project.json' >&2; exit 1; }
grep -Fq '.claude/project.json' <<<"$(grep -A4 '^- \*\*`CODEOWNERS`\*\*' "$ROOT/.claude/skills/templates/ci.md")" \
    || { echo 'PK9: ci.md does not list .claude/project.json among the owned paths' >&2; exit 1; }

# review-convergence: the routed gates (plan critic and review), their prose contracts.
rc_has() {
    local id="$1" text="$2" needle
    shift 2
    for needle in "$@"; do
        grep -Fq -- "$needle" <<<"$text" || { echo "$id failed: lacks $needle" >&2; exit 1; }
    done
}
RC_REVIEWER="$ROOT/.claude/agents/reviewer.md"
RC_VERIFIER="$ROOT/.claude/agents/verifier.md"
RC_IMPLEMENTER="$ROOT/.claude/agents/implementer.md"
RC_WORKFLOWS="$ROOT/docs/Claude_Workflows.md"
# T1 plan-critic carries the P1 classes, the kinds, the closure and the rerun answer.
rc_has T1 "$(cat "$CRITIC")" vigilance '(a)' '(b)' '(c)' '(d)' demonstrated interpretation \
    'Closure:' 'fixed | not fixed'
# T2 plan.md step 6 routes through kit-gate-route.py, the unconditional block first.
rc_step6="$(section "$PLAN" '6. **PLAN CRITIC GATE' '7. **TEST PLAN GATE')"
rc_has T2 "$rc_step6" 'rewritten sections' '## Vigilance' 'no failed attempt' kit-gate-route.py \
    write-closure 'narrowing that rewrite' 'never re-entered as `interpretation`' \
    'Critical/Major claim to a `verifier`' 'whatever `next` is'
awk -v a='whatever `next` is' -v b='write-closure' '
    { buf = buf $0 "\n" }
    END { i = index(buf, a); j = index(buf, b); exit !(i > 0 && j > 0 && i < j) }' <<<"$rc_step6" \
    || { echo "T2 failed: whatever \`next\` is must precede the first write-closure" >&2; exit 1; }
# T3 plan.md step 7 opens arbitration and records the pass on the go.
rc_has T3 "$(section "$PLAN" '7. **TEST PLAN GATE' '8. **Stop')" 'Plan critic, open' 'kit-attempts.py pass'
# T4 orchestrate Phase 5 snapshots, routes and re-reviews on the fix diff.
rc_has T4 "$(section "$ORCHESTRATE" '## Phase 5 —' '## Phase 6 —')" 'fix diff' follow-ups.md \
    'kit-gate-route.py snapshot' kit-gate-route.py write-closure 'Growth:'
# T5 reviewer re-review mode, review.md stage 3 routing, ship reads the follow-ups.
rc_has T5 "$(cat "$RC_REVIEWER")" 'fixed | not fixed' regression 'Closure:' fix-introduced 'only when'
rc_has T5 "$(section "$REVIEW" '### Stage 3 — SYNTHESIS' '## Output')" follow-ups.md kit-gate-route.py \
    write-closure
rc_has T5 "$(cat "$SHIP")" follow-ups.md
# T6 implementer answers a fix-introduced finding with the smaller fix and reports growth.
rc_has T6 "$(cat "$RC_IMPLEMENTER")" fix-introduced 'smaller fix' 'Growth:'
# T7 verifier gets the fix base and checks a regression claim.
rc_has T7 "$(cat "$RC_VERIFIER")" fix-base regression
# T8 one source for what records a failed review attempt.
rc_head="$(sed -n 1,15p "$REVIEW")"
! grep -Fq 'Any surviving Critical/Major records one failed attempt' <<<"$rc_head" \
    || { echo "T8 failed: review.md still records its own attempt rule" >&2; exit 1; }
rc_has T8 "$rc_head" kit-gate-route.py
# T9 the plan template records its Base.
rc_has T9 "$(cat "$PLAN")" 'Base: <sha>'
# T10 a Codex fix batch resumes on the fix diff.
rc_has T10 "$(section "$ORCHESTRATE" '`review_status: fixes-handed-to-codex` →' '`ship` → Phase 6')" 'fix diff'
# T11 the French map names the new mechanics.
rc_has T11 "$(cat "$RC_WORKFLOWS")" follow-ups.md fix-introduced Vigilance 'interprétation'
# T12 plan.md step 6 derives leg from the routing file, execute-red always claude.
rc_has T12 "$rc_step6" 'workflow-routing.yml' 'execute-red' 'always `claude`'
# T13 review.md 3bis: a not-fixed finding re-enters the route, the main thread writes its own
# findings' Closure, and only orchestrate Phase 5 increments the round.
rc_3bis="$(section "$REVIEW" '3bis. **Route the survivors' '4. Report the refuted')"
rc_has T13 "$rc_3bis" 'status: not-fixed' 'main thread' 'a fresh `/loop:review` is round 1'

# PK10 (kit-boundary): every kit-code entry but the stamp is guarded, the stamp is not, and
# CWK_KIT_CODE names every entry of the spec's kit-code list.
PK10_OUT="$(CLAUDE_PROJECT_DIR="$ROOT" bash -c '
    source "$1" || exit 99
    for e in "${CWK_KIT_CODE[@]}"; do
        [[ "$e" == .claude/INSTALL_PROFILE ]] && continue
        cwk_is_guarded "${e//\*/x}" || echo "unguarded: $e"
    done
    cwk_is_guarded .claude/INSTALL_PROFILE && echo "guarded stamp"
    for e in .claude/hooks/x .claude/scripts/x addons/fastapi/hooks/x workflow.py workflow.sh \
             codex-handoff.sh install.sh .claude/project.json .claude/INSTALL_PROFILE; do
        cwk_is_kit_code "$e" || echo "not kit code: $e"
    done' _ "$ROOT/.claude/hooks/hook-guarded.sh" 2>&1)" || { echo "PK10: $PK10_OUT" >&2; exit 1; }
[[ -z "$PK10_OUT" ]] || { echo "PK10: $PK10_OUT" >&2; exit 1; }
# PK11 the hold-back is gone from install.sh, and project_config.py has no snapshot subcommand.
for pk_dead in guard_api_missing reader_stale 'P1 held back'; do
    if grep -Fq "$pk_dead" "$ROOT/install.sh"; then echo "PK11: install.sh still holds $pk_dead" >&2; exit 1; fi
done
if grep -qw held "$ROOT/install.sh"; then echo 'PK11: install.sh still holds held' >&2; exit 1; fi
if grep -Eq 'argv\[1\] == "snapshot"|^def snapshot' "$ROOT/.claude/hooks/project_config.py"; then
    echo 'PK11: project_config.py still has a snapshot subcommand' >&2; exit 1
fi
# PK12 /kit:init writes a proposal the user applies; ADAPTATION §15 names the backup, not the hold-back.
for pk_needle in '.claude/project.proposed.json' 'bash .claude/scripts/kit-apply.sh'; do
    grep -Fq "$pk_needle" "$ROOT/.claude/commands/kit/init.md" || { echo "PK12: init.md lacks $pk_needle" >&2; exit 1; }
done
PK12_S15="$(section "$ADAPTATION" '## 15. ' '## Vérifier que le câblage tient')"
grep -Fq '.claude/kit-backup/' <<<"$PK12_S15" || { echo 'PK12: §15 does not name .claude/kit-backup/' >&2; exit 1; }
if grep -Fq 'P1 held back' <<<"$PK12_S15"; then echo 'PK12: §15 still names P1 held back' >&2; exit 1; fi
# PK13 the three guard hooks carry the deny text through CWK_KIT_DENY, never a literal copy.
for pk_hook in protect-files.sh prevent-destructive-commands.sh enforce-git-workflow.sh; do
    grep -Fq 'CWK_KIT_DENY' "$ROOT/.claude/hooks/$pk_hook" || { echo "PK13: $pk_hook ignores CWK_KIT_DENY" >&2; exit 1; }
    if grep -Fq 'kit code changes in the LoopKit repo' "$ROOT/.claude/hooks/$pk_hook"; then
        echo "PK13: $pk_hook copies the deny text" >&2; exit 1
    fi
done
# PK14 (review round 1): the TDD messages that send the agent to .claude/project.json name the route
# that works in an installed project, where that file is kit code.
for pk_needle in '/kit:init' 'bash .claude/scripts/kit-apply.sh'; do
    grep -Fq "$pk_needle" "$ROOT/.claude/hooks/tdd-prove-red.sh" || { echo "PK14: tdd-prove-red.sh lacks $pk_needle" >&2; exit 1; }
done
# ship-audit-surface: step 1bis picks the surfaces from the diff and files the follow-ups.
sa_1bis="$(section "$SHIP" '### 1bis.' '### 2. Acceptance criteria')"
# T14 ship.md 1bis runs the selector, never drops, says not armed, files follow-ups.
rc_has T14 "$sa_1bis" kit-audit-surface.py 'not armed' follow-ups.md 'never drops' \
    'review security ran' 'one `security-auditor`' 'Audit added:' 'the surfaces the user named'
# T15 the guide names the diff as the selector, not one surface per profile reason.
sa_guide="$(section "$ROOT/.claude/guides/ship.md" '## Why `critical` arms an audit' '## Why advancing the state')"
rc_has T15 "$sa_guide" kit-audit-surface.py diff
! grep -Fq 'One surface is one `security-auditor`' <<<"$sa_guide" \
    || { echo "T15 failed: the guide still says one surface is one security-auditor" >&2; exit 1; }
# T16 the ship report carries both not-armed variants.
rc_has T16 "$(section "$SHIP" '## Output' '## Rules')" 'not armed — profile' \
    'not armed — diff touches no audit surface'
# T17 the French map names the selector and the follow-ups beside step 1bis.
rc_has T17 "$(grep -F 1bis "$RC_WORKFLOWS")" kit-audit-surface.py follow-ups.md
# T18 any non-zero exit of the selector stops the ship, not only exit 2.
rc_has T18 "$sa_1bis" 'any non-zero exit'

# ---- kit-prompts step 6: no project value in a kit prompt; values live in overlays/project.json.
kp_dirs=()
for d in "$ROOT"/.claude/{agents,commands,skills,guides} "$ROOT"/addons/*/{agents,commands,skills,guides}; do
    [[ -d "$d" ]] && kp_dirs+=("$d")
done
# kp_prompt_paths <text>: kit prompt paths named in <text> and not under .claude/overlays/, one per line.
kp_prompt_paths() {
    local p rel
    grep -oE '[A-Za-z0-9./_-]*(agents|commands|skills|guides|templates|patterns)/[A-Za-z0-9/._-]+\.md' <<<"$1" \
        | while IFS= read -r p; do
            [[ "$p" == .claude/overlays/* ]] && continue
            rel="${p#.claude/}"
            case "$rel" in templates/* | patterns/*) rel="skills/$rel" ;; esac
            if [[ -f "$ROOT/.claude/$rel" ]] || compgen -G "$ROOT/addons/*/$rel" >/dev/null; then
                printf '%s\n' "$p"
            fi
        done || true
}
# PK15 no FILL marker left in a kit prompt, core or addon.
if grep -rnE -- '<!-- FILL|— FILL>' "${kp_dirs[@]}"; then echo 'PK15: a FILL marker in a kit prompt' >&2; exit 1; fi
# PK16 every slot line names its own overlay, whose template holds the section, and back.
kp16_lines="$(grep -rnoE '\*\*Project slot `[a-z-]+`\*\* — `## [a-z-]+` in `\.claude/overlays/[^`]+`' "$ROOT/.claude" || true)"
[[ -n "$kp16_lines" ]] || { echo 'PK16: no slot line at all' >&2; exit 1; }
while IFS= read -r kp_line; do
    kp_file="${kp_line%%:*}"; kp_rel="${kp_file#"$ROOT/.claude/"}"
    kp_slot="$(sed -E 's/.*\*\*Project slot `([a-z-]+)`.*/\1/' <<<"$kp_line")"
    kp_sect="$(sed -E 's/.*`## ([a-z-]+)` in.*/\1/' <<<"$kp_line")"
    kp_over="$(sed -E 's/.*`\.claude\/overlays\/([^`]+)`.*/\1/' <<<"$kp_line")"
    [[ "$kp_slot" == "$kp_sect" ]] || { echo "PK16: $kp_rel slot $kp_slot names section $kp_sect" >&2; exit 1; }
    [[ "$kp_over" == "$kp_rel" ]] || { echo "PK16: $kp_rel names the overlay of $kp_over" >&2; exit 1; }
    grep -qx "## $kp_slot" "$ROOT/templates/overlays/$kp_rel" 2>/dev/null \
        || { echo "PK16: templates/overlays/$kp_rel lacks ## $kp_slot" >&2; exit 1; }
done <<<"$kp16_lines"
while IFS= read -r -d '' kp_tpl; do
    kp_rel="${kp_tpl#"$ROOT/templates/overlays/"}"
    while IFS= read -r kp_sect; do
        case "$kp_sect" in 'Recipes' | 'Local rules') continue ;; esac
        grep -Fq "**Project slot \`$kp_sect\`**" "$ROOT/.claude/$kp_rel" 2>/dev/null \
            || { echo "PK16: overlay section $kp_rel ## $kp_sect has no slot line" >&2; exit 1; }
    done < <(sed -n 's/^## //p' "$kp_tpl")
done < <(find "$ROOT/templates/overlays" -type f -name '*.md' -print0)
# PK17 github.md reads protected_branches; correctness.md reads data_client.shared_dirs, no count.
kp_gh="$ROOT/.claude/agents/github.md"
grep -Fq 'protected_branches' "$kp_gh" && grep -Fq '.claude/project.json' "$kp_gh" \
    || { echo 'PK17: github.md does not read protected_branches' >&2; exit 1; }
if kp_l="$(grep -F 'a commit on' "$kp_gh")" && grep -Eq '`(main|master)`' <<<"$kp_l"; then echo 'PK17: github.md names a protected branch' >&2; exit 1; fi
kp_cr="$ROOT/.claude/guides/review/correctness.md"
grep -Fq 'data_client.shared_dirs' "$kp_cr" || { echo 'PK17: correctness.md does not read shared_dirs' >&2; exit 1; }
if grep -Eq 'project\.json`,[[:space:]]+[a-z]+[[:space:]]+entries' "$kp_cr"; then echo 'PK17: correctness.md states a count' >&2; exit 1; fi
# PK18 ADAPTATION §2/§9/§10/§12/§13 and init.md steps 2/9/10/12 write overlays or the proposal,
# never a kit prompt; init.md has a Port step naming the backup.
kp_adapt="$ROOT/docs/ADAPTATION.md"
for kp_n in 2 9 10 12 13; do
    kp_text="$(awk -v n="$kp_n" '$0 ~ "^## "n"\\. " { on = 1; print; next } on && /^## [0-9]+\. |^## [A-Z]/ { exit } on' "$kp_adapt")"
    [[ -n "$kp_text" ]] || { echo "PK18: ADAPTATION §$kp_n not found" >&2; exit 1; }
    grep -Eq '\.claude/overlays/|project\.proposed\.json|\.claude/project\.json' <<<"$kp_text" \
        || { echo "PK18: ADAPTATION §$kp_n names no overlay nor project.json" >&2; exit 1; }
    kp_bad="$(kp_prompt_paths "$kp_text")"
    [[ -z "$kp_bad" ]] || { echo "PK18: ADAPTATION §$kp_n names kit prompts: $kp_bad" >&2; exit 1; }
done
kp_init="$ROOT/.claude/commands/kit/init.md"
for kp_n in 2 9 10 12; do
    kp_text="$(awk -v n="$kp_n" '/^## Phase 3/ { p3 = 1; next } p3 && /^## / { exit } p3 && $0 ~ "^"n"\\. " { on = 1; print; next } on && /^[0-9]+\. / { exit } on' "$kp_init")"
    [[ -n "$kp_text" ]] || { echo "PK18: init.md step $kp_n not found" >&2; exit 1; }
    grep -Eq '\.claude/overlays/|project\.proposed\.json|\.claude/project\.json' <<<"$kp_text" \
        || { echo "PK18: init.md step $kp_n names no overlay nor project.json" >&2; exit 1; }
    kp_bad="$(kp_prompt_paths "$kp_text")"
    [[ -z "$kp_bad" ]] || { echo "PK18: init.md step $kp_n names kit prompts: $kp_bad" >&2; exit 1; }
done
kp_port="$(awk '/^## Phase [0-9]+ — Port/ { on = 1; print; next } on && /^## / { exit } on' "$kp_init")"
[[ -n "$kp_port" ]] && grep -Fq '.claude/kit-backup/' <<<"$kp_port" \
    || { echo 'PK18: init.md has no Port step naming .claude/kit-backup/' >&2; exit 1; }
# PK19 recipes, the CLAUDE.md kit-code line, the manifest in README and ADAPTATION.
grep -Fq '.claude/recipes/' "$ROOT/.claude/commands/kit/recipe.md" && grep -Fq '## Recipes' "$ROOT/.claude/commands/kit/recipe.md" \
    || { echo 'PK19: recipe.md does not route an installed project to .claude/recipes/' >&2; exit 1; }
pk19_l="$(grep -F 'Kit code' "$ROOT/CLAUDE.md")" && pk19_l="$(grep -F 'prompts' <<<"$pk19_l")" \
    && grep -Fq '.claude/overlays/' <<<"$pk19_l" \
    || { echo 'PK19: CLAUDE.md kit-code line does not name prompts and overlays' >&2; exit 1; }
grep -Fq '.claude/kit-manifest' "$ROOT/README.md" || { echo 'PK19: README lacks .claude/kit-manifest' >&2; exit 1; }
grep -Fq '.claude/kit-manifest' "$kp_adapt" || { echo 'PK19: ADAPTATION lacks .claude/kit-manifest' >&2; exit 1; }
# PK20 the fastapi README §3/§4 name overlays and no kit prompt to edit; security.md has its section.
kp_fa="$(section "$ROOT/addons/fastapi/README.md" '### 3.' '### 5.')"
grep -Fq '.claude/overlays/' <<<"$kp_fa" || { echo 'PK20: fastapi README §3/§4 name no overlay' >&2; exit 1; }
kp_bad="$(kp_prompt_paths "$kp_fa")"
[[ -z "$kp_bad" ]] || { echo "PK20: fastapi README §3/§4 name kit prompts: $kp_bad" >&2; exit 1; }
grep -qx '## extra-checks' "$ROOT/templates/overlays/guides/review/security.md" 2>/dev/null \
    || { echo 'PK20: security.md overlay lacks ## extra-checks' >&2; exit 1; }
# PK21 the ship bundle-secret scan computes its directories from app_roots, never a literal src/.
kp_ship="$ROOT/.claude/commands/loop/ship.md"
kp_fence="$(awk '/^```bash/ { buf = ""; inb = 1; next } /^```/ && inb { if (buf ~ /Bundle secrets/) { printf "%s", buf; exit } inb = 0; next } inb { buf = buf $0 "\n" }' "$kp_ship")"
[[ -n "$kp_fence" ]] || { echo 'PK21: ship.md bundle-scan fence not found' >&2; exit 1; }
grep -Fq 'app_roots' <<<"$kp_fence" && grep -Fq '.claude/project.json' <<<"$kp_fence" \
    || { echo 'PK21: ship.md bundle-scan fence does not read app_roots from .claude/project.json' >&2; exit 1; }
! grep -Fq 'test -d src/' <<<"$kp_fence" || { echo 'PK21: ship.md bundle-scan fence still tests a literal src/' >&2; exit 1; }
if command -v jq >/dev/null 2>&1; then
    kp_tmp="$(mktemp -d)"
    mkdir -p "$kp_tmp/.claude" "$kp_tmp/frontend/src"
    printf '{"app_roots": ["frontend"]}\n' >"$kp_tmp/.claude/project.json"
    printf 'const a = import.meta.env.VITE_X_SECRET\nVITE_X_SECRET=1\n' >"$kp_tmp/frontend/src/a.ts"
    kp_scan="$(sed -n '/^# Bundle secrets/,$p' <<<"$kp_fence")"
    kp_out="$(cd "$kp_tmp" && bash -c "$kp_scan" 2>&1 || true)"
    rm -rf "$kp_tmp"
    grep -Fq 'frontend/src/a.ts' <<<"$kp_out" || { echo "PK21: executed fence did not scan frontend/src: $kp_out" >&2; exit 1; }
    ! grep -Fq 'SCAN NOT RUN' <<<"$kp_out" || { echo "PK21: executed fence reported SCAN NOT RUN: $kp_out" >&2; exit 1; }
fi
# PK22 every kit prompt importing @/lib/client in an example names data_client.module.
for kp_f in templates/feature.md templates/fixtures.md patterns/react-query.md; do
    kp_p="$ROOT/.claude/skills/$kp_f"
    grep -Fq '@/lib/client' "$kp_p" || continue
    grep -Fq 'data_client.module' "$kp_p" || { echo "PK22: $kp_f imports @/lib/client without naming data_client.module" >&2; exit 1; }
done
# PK23 the bundle-scan fence falls back to src on empty app_roots, and reports each missing root.
kp23_ship="${KP23_SHIP:-$ROOT/.claude/commands/loop/ship.md}"
kp23_fence="$(awk '/^```bash/ { buf = ""; inb = 1; next } /^```/ && inb { if (buf ~ /Bundle secrets/) { printf "%s", buf; exit } inb = 0; next } inb { buf = buf $0 "\n" }' "$kp23_ship")"
if command -v jq >/dev/null 2>&1; then
    kp23_scan="$(sed -n '/^# Bundle secrets/,$p' <<<"$kp23_fence")"
    kp23_tmp="$(mktemp -d)"
    mkdir -p "$kp23_tmp/.claude" "$kp23_tmp/src"
    printf '{"app_roots": []}\n' >"$kp23_tmp/.claude/project.json"
    printf 'VITE_X_SECRET=1\n' >"$kp23_tmp/src/a.ts"
    kp23_out="$(cd "$kp23_tmp" && bash -c "$kp23_scan" 2>&1 || true)"
    rm -rf "$kp23_tmp"
    grep -Fq 'src/a.ts' <<<"$kp23_out" || { echo "PK23: empty app_roots did not fall back to src: $kp23_out" >&2; exit 1; }
    ! grep -Fq 'SCAN NOT RUN' <<<"$kp23_out" || { echo "PK23: empty app_roots reported SCAN NOT RUN: $kp23_out" >&2; exit 1; }
    kp23_tmp="$(mktemp -d)"
    mkdir -p "$kp23_tmp/.claude" "$kp23_tmp/frontend/src"
    printf '{"app_roots": ["frontend","web"]}\n' >"$kp23_tmp/.claude/project.json"
    kp23_out="$(cd "$kp23_tmp" && bash -c "$kp23_scan" 2>&1 || true)"
    rm -rf "$kp23_tmp"
    grep -Fq 'SCAN NOT RUN: no web/src' <<<"$kp23_out" || { echo "PK23: missing web/src not reported: $kp23_out" >&2; exit 1; }
fi
# PK24 the bundle-scan fence also scans <root>/.env.example for each declared root.
kp24_ship="${KP24_SHIP:-$ROOT/.claude/commands/loop/ship.md}"
kp24_fence="$(awk '/^```bash/ { buf = ""; inb = 1; next } /^```/ && inb { if (buf ~ /Bundle secrets/) { printf "%s", buf; exit } inb = 0; next } inb { buf = buf $0 "\n" }' "$kp24_ship")"
if command -v jq >/dev/null 2>&1; then
    kp24_scan="$(sed -n '/^# Bundle secrets/,$p' <<<"$kp24_fence")"
    kp24_tmp="$(mktemp -d)"
    mkdir -p "$kp24_tmp/.claude" "$kp24_tmp/frontend/src"
    printf '{"app_roots": ["frontend"]}\n' >"$kp24_tmp/.claude/project.json"
    printf 'const a = 1\n' >"$kp24_tmp/frontend/src/a.ts"
    printf 'VITE_X_SECRET=\n' >"$kp24_tmp/frontend/.env.example"
    kp24_out="$(cd "$kp24_tmp" && bash -c "$kp24_scan" 2>&1 || true)"
    rm -rf "$kp24_tmp"
    grep -Fq 'frontend/.env.example' <<<"$kp24_out" || { echo "PK24: fence did not scan frontend/.env.example: $kp24_out" >&2; exit 1; }
fi

# github-sync-local: the github agent keeps local in sync, ff-only, never forced.
gs_never='Never `--force`, `reset --hard`, `pull --rebase` or a rebase to make the sync fit.'
gs_sec="$(awk '/^### Keeping local in sync/ { on = 1; print; next } on && /^##/ { exit } on' "$GITHUB_AGENT")"
# GS1 the section exists, before ## Output format.
[[ -n "$gs_sec" ]] || { echo 'GS1: github.md has no ### Keeping local in sync section' >&2; exit 1; }
gs_at="$(grep -n '^### Keeping local in sync' "$GITHUB_AGENT" | head -1 | cut -d: -f1)"
gs_out="$(grep -n '^## Output format' "$GITHUB_AGENT" | head -1 | cut -d: -f1)"
[[ -n "$gs_out" && "$gs_at" -lt "$gs_out" ]] || { echo 'GS1: Keeping local in sync is not before ## Output format' >&2; exit 1; }
# GS2 the three sync commands.
for gs_p in '`git fetch origin`' '`git merge --ff-only origin/<branch>`' '`git fetch origin <base>:<base>`'; do
    grep -Fq "$gs_p" <<<"$gs_sec" || { echo "GS2: sync section lacks $gs_p" >&2; exit 1; }
done
# GS3 the three triggers.
for gs_p in 'after a merge you ran' 'after a PR you merged or found' 'at the start of a task, when origin is ahead'; do
    grep -Fq "$gs_p" <<<"$gs_sec" || { echo "GS3: sync section lacks trigger: $gs_p" >&2; exit 1; }
done
# GS4 report-not-fix, dirty tree, and the one-line Never sentence.
for gs_p in 'Diverged or blocked: report it, change nothing.' 'a dirty tree the fast-forward would overwrite' "$gs_never"; do
    grep -Fq "$gs_p" <<<"$gs_sec" || { echo "GS4: sync section lacks: $gs_p" >&2; exit 1; }
done
# GS5 the Local: report line with its three forms.
gs_local="$(sed -n "${gs_out},\$p" "$GITHUB_AGENT" | grep -E '^- Local:' || true)"
for gs_p in '<old>..<new>' 'up to date' 'diverged:'; do
    grep -Fq "$gs_p" <<<"$gs_local" || { echo "GS5: Output format - Local: line lacks $gs_p" >&2; exit 1; }
done
# GS6a inside the section, force/reset/rebase appear only on the Never line.
gs_bad="$(grep -E -- '--force|reset --hard|rebase' <<<"$gs_sec" | grep -vF "$gs_never" || true)"
[[ -z "$gs_bad" ]] || { echo "GS6a: sync section names force/reset/rebase outside the Never sentence: $gs_bad" >&2; exit 1; }
# GS6b file-wide, reset --hard and pull --rebase only on the Never line.
gs_bad="$(grep -E -- 'reset --hard|pull --rebase' "$GITHUB_AGENT" | grep -vF "$gs_never" || true)"
[[ -z "$gs_bad" ]] || { echo "GS6b: github.md names reset --hard / pull --rebase outside the Never sentence: $gs_bad" >&2; exit 1; }
# GS7 diverged means commits on both sides; a branch only ahead has its own Local: form.
grep -Fq 'commits on both sides' <<<"$gs_sec" || { echo "GS7: sync section does not define diverged as commits on both sides" >&2; exit 1; }
grep -Fq 'ahead:' <<<"$gs_local" || { echo "GS7: Output format - Local: line lacks the ahead: form" >&2; exit 1; }

# PK25-PK39 (loop-to-pr): the pass ends on a PR when a remote exists. Every failing id is reported.
GITHUB_AGENT="$ROOT/.claude/agents/github.md"
ORCH="$ROOT/.claude/commands/loop/orchestrate.md"
TRACKS="$ROOT/.claude/commands/loop/tracks.md"
SMALL_CMD="$ROOT/.claude/commands/loop/small.md"
PK_FAIL=0
pk() { local id="$1"; shift; "$@" || { echo "$id: failed" >&2; PK_FAIL=1; }; }
has() { grep -Fq -- "$2" "$1"; }
lacks() { ! grep -Fq -- "$2" "$1"; }
has_in() { grep -Fq -- "$2" <<<"$1"; }
lacks_in() { ! grep -Fq -- "$2" <<<"$1"; }
in_order() { local text="$1" rest; shift; for n in "$@"; do rest="${text#*"$n"}"; [[ "$rest" != "$text" ]] || return 1; text="$rest"; done; }
pk_pr="$(section "$SHIP" '#### 4bis-PR' '#### 4bis-local' || true)"
pk_local="$(section "$SHIP" '#### 4bis-local' '### 5.' || true)"
# What left ship.md for the guides: g_ship_moved holds every "Ship" section, g_clean the clean-up after a merge.
g_auto_ship="$(last_section "$G_AUTO" '## Ship' || true)"
g_ui_ship="$(last_section "$G_UI" '## Ship' || true)"
g_small_ship="$(last_section "$G_SMALL" '## Ship' || true)"
g_ship_moved="$g_auto_ship
$g_ui_ship
$g_small_ship"
g_clean="$(last_section "$G_CLOSING" '## Clean-up' || true)"
g_local="$(last_section "$G_LOCAL" '## Before the merge' || true)"
for n in "$g_auto_ship" "$g_ui_ship" "$g_small_ship" "$g_clean" "$g_local"; do pk 'PK26 moved section' test -n "$n"; done
pk_outside="$(awk '/^#### 4bis-local/{skip=1; next} /^### 5\./{skip=0} !skip' "$SHIP")
$g_ship_moved"
pk_push='git push -u origin <branch>'
pk_create='gh pr create --repo <owner/repo> --base <recorded base> --head <branch> --title "<title>" --body-file docs/work/<slug>/pr-body.md'

pk PK25 lacks "$GITHUB_AGENT" 'ALWAYS asks for validation before anything'
for n in '`gh pr merge`' 'force-push' '`gh issue`' 'comment' 'explicit go-ahead'; do pk "PK25 $n" has "$GITHUB_AGENT" "$n"; done
pk PK26 test -n "$pk_pr"
for n in 'rebase' 'merge --ff-only' 'je pousse' '--force'; do
    pk "PK26 no $n" lacks_in "$pk_pr" "$n"
    pk "PK26 no $n, guides" lacks_in "$g_auto_ship$g_ui_ship" "$n"
done
for n in 'loop-pr-state.sh --chain' 'MERGED' 'baseRefName'; do pk "PK26 $n" has_in "$pk_pr" "$n"; done
pk_gate="$(section "$PLAN" '7. **' '8. **' || true)"
for n in 'AskUserQuestion' 'every pipeline' 'header `Plan gate`' 'Plan go — docs/work/<slug>/plan.md' 'Frozen cases to amend:'; do
    pk "PK27 $n" has_in "$pk_gate" "$n"
done
pk PK28 has "$G_FROZEN" 'unfreeze-queue.md'
pk PK28.2 has "$G_FROZEN" 'stops once for the whole batch'
for f in "$ORCH" "$G_FROZEN"; do pk "PK28.3 $(basename "$f")" lacks "$f" 'confirms it at the merge'; done
pk PK28.4 grep -Eq 'EnterWorktree[^.]*`path`' "$G_FORK"
pk PK29 has "$TESTS_GUIDE" 'does not match its recorded new title'
pk PK29.2 has "$TESTS_GUIDE" 'no row and no `amended` line'
pk PK30 has "$ROOT/docs/Claude_Workflows.md" 'git push'
pk PK30.2 has "$ROOT/docs/Claude_Workflows.md" 'gh pr'
pk PK31 test -n "$pk_local"
for n in 'Rebase' 'go-ahead'; do pk "PK31 $n" has_in "$g_local" "$n"; done
pk 'PK31 clear' has_in "$g_clean" 'python3 .claude/hooks/loop-record.py --clear'
pk PK32 in_order "$pr_template" "${pr_order[@]}"
pk PK32.2 has "$GITHUB_AGENT" '--body-file'
for f in "$TRACKS" "$SMALL_CMD" "$G_FORK"; do pk "PK33 $(basename "$f")" grep -Eq -- '-b feat/[^ `]+ <base>' "$f"; done
pk PK33.2 lacks "$ROOT/.claude/agents/implementer.md" 'confirms it at the merge'
pk PK34 lacks_in "$pk_outside" "waits for the user's explicit"
pk PK34.2 lacks_in "$pk_outside" 'in the merge presentation (step 4bis, which every pass'
pk PK34.3 has_in "$(section "$SHIP" '### 2. Acceptance' '### 3.' || true)" 'PR body (`Frozen cases`)'
for f in "$G_CLOSING" "$TRACKS"; do
    pk "PK35 $(basename "$f")" has "$f" 'loop-pr-state.sh --chain'
    pk "PK35.2 $(basename "$f")" has "$f" 'phase: awaiting-merge'
done
pk PK35.3 has_in "$(section "$SHIP" '### 5. Advance' '### 6.' || true)" '`closable`'
pk PK36 has "$GITHUB_AGENT" "$pk_push"; pk PK36.2 has "$GITHUB_AGENT" "$pk_create"
pk PK36.3 has_in "$pk_pr" "$pk_push"
pk PK36.4 has_in "$pk_pr" "$pk_create"
for f in "$GITHUB_AGENT" "$G_MERGE"; do
    pk "PK36.5 $(basename "$f")" bash -c 'l="$(grep "gh pr create" "$1")"; [[ -n "$l" ]] && ! grep -vq -- "--repo" <<<"$l"' _ "$f"
done
pk_small="$g_small_ship"
pk_gsmall="$(cat "$G_MERGE" || true)"
for t in "$pk_small" "$pk_gsmall"; do
    pk PK37 has_in "$t" 'gh pr create'
    pk PK37.2 has_in "$t" 'no remote'
    pk PK37.3 has_in "$t" 'merge --ff-only'
done
for n in 'Never push or open a PR without an explicit go-ahead' 'Show the title + body first'; do
    pk "PK38 ship $n" lacks_in "$pk_outside" "$n"
    pk "PK38 github $n" lacks "$GITHUB_AGENT" "$n"
done
pk PK38.2 lacks "$GITHUB_AGENT" 'If push/PR was requested: draft the message, **show it, ask, then run**'
pk PK38.3 has "$GITHUB_AGENT" 'show it, ask, then run'
pk PK39 grep -Eq 'ship \| awaiting-merge' "$ROOT/.claude/commands/handoff/codex.md"
pk PK39.2 has "$ORCH" '`awaiting-merge` →'
pk PK39.3 grep -Eq 'closing check.*SHIPPED|SHIPPED.*closing check' "$ROOT/.claude/commands/loop/product.md"
# LP49 (loop-to-pr) after /clear, an IN LOOP line whose handoff awaits its PR's merge is not an
# interrupted feature: the topmost READY line is proposed and the other named as awaiting merge.
LP49="$WS/lp49"
rm -rf -- "$LP49"; mkdir -p "$LP49/docs/product" "$LP49/docs/work/cart-1.1"
printf '| Feature / story | Entry artifact | Pipeline | State | Shipped |\n| --- | --- | --- | --- | --- |\n| cart 1.1 | docs/stories/cart/1.1.md | full | IN LOOP | — |\n| billing | docs/specs/billing.md | light | READY | — |\n' \
    > "$LP49/docs/product/backlog.md"
printf -- '---\nphase: awaiting-merge\npr: https://github.com/o/r/pull/7\n---\n' > "$LP49/docs/work/cart-1.1/handoff.md"
lp49_ctx() { printf '{"hook_event_name":"SessionStart","source":"clear"}' | CLAUDE_PROJECT_DIR="$LP49" python3 "$ROOT/.claude/hooks/next-feature-on-clear.py"; }
pk LP49 has_in "$(lp49_ctx)" '/loop:orchestrate docs/specs/billing.md'
pk LP49.2 has_in "$(lp49_ctx)" 'awaiting PR merge: cart 1.1'
pk LP49.3 lacks_in "$(lp49_ctx)" 'docs/work/cart-1.1/handoff.md'
printf -- '---\nphase: execute\n---\n' > "$LP49/docs/work/cart-1.1/handoff.md"
pk LP49.4 has_in "$(lp49_ctx)" '/loop:orchestrate docs/work/cart-1.1/handoff.md'
# PK40-PK42 (loop-to-pr review round 1): the closing check never switches an open pass away
# (the new pass stacks), closes a merged main-tree pass from the default branch after the
# fast-forward sync, and the local clean-up leaves a worktree with `keep` then `git worktree remove`.
pk_close="$(section "$G_CLOSING" '## Closing check' '## Clean-up' || true)"
pk PK40.0 test -n "$pk_close"
pk PK40 lacks_in "$pk_close" 'git switch <base>'
pk 'PK40 prompt' lacks_in "$(section "$ORCH" '0. **Closing check**' '1. **Small pipeline**' || true)" 'git switch <base>'
pk PK40.2 has_in "$pk_close" 'will stack on that branch'
pk PK40.3 has_in "$pk_close" 'switch nothing'
pk PK41 in_order "$pk_close" '`closable`' 'git switch <default branch>' 'git fetch origin' \
    'git merge --ff-only origin/<default branch>' '`/loop:ship` step 5' 'git branch -d'
pk PK41.2 in_order "$(grep -F -A6 'closes the pass' "$TRACKS")" 'git switch <default branch>' \
    'git fetch origin' 'git merge --ff-only origin/<default branch>' '`/loop:ship` step 5' 'git branch -d'
pk PK42 has_in "$g_clean" 'ExitWorktree` with `keep`'
for n in "$pk_local" "$g_clean"; do pk PK42.2 lacks_in "$n" 'ExitWorktree` (`remove`)'; done
pk PK42.3 in_order "$g_clean" 'ExitWorktree` with `keep`' 'git worktree remove .claude/worktrees/<slug>' 'git branch -d feat/<slug>'
pk_status="$(section "$SMALL_CMD" '## Status (`--status`)' '## Template' || true)"
pk PK43 has_in "$pk_status" 'loop-pr-state.sh feat/small-<name>'
pk PK43.2 has_in "$pk_status" 'its PR `MERGED`'
# PK44 (loop-to-pr review round 2, N3): the switch and the sync apply to the main tree's handoff only
# (git refuses a branch checked out in the main tree, so a worktree's switch never lands); a worktree
# handoff goes straight to step 5 and the clean-up; the default branch comes from `gh repo view`.
pk PK44 has_in "$pk_close" "the **main tree's** handoff"
pk PK44.2 has_in "$pk_close" 'a worktree handoff skips the switch and the sync'
pk PK44.3 has_in "$pk_close" 'gh repo view --json defaultBranchRef'
pk_tracks_close="$(section "$TRACKS" '**Closing check first**' 'Stories: the directory passed' || true)"
pk PK44.4 test -n "$pk_tracks_close"
pk PK44.5 has_in "$pk_tracks_close" "the **main tree's** handoff"
pk PK44.6 has_in "$pk_tracks_close" 'a worktree handoff skips the switch and the sync'
pk PK44.7 has_in "$pk_tracks_close" 'gh repo view --json defaultBranchRef'
# PK45-PK45.4 (loop-to-pr review round 3, M2): a worktree handoff's step 5 runs in the main tree, which
# must stand on the synced default branch (else report and stop); the record clear and `phase: shipped`
# come before the worktree removal, in both files.
pk PK45 has_in "$pk_close" "a worktree handoff's \`/loop:ship\` step 5 runs in the main tree, which must be on the synced default branch"
pk PK45.2 has_in "$pk_close" 'else report and stop'
pk PK45.3 in_order "$pk_close" '`/loop:ship` step 5' 'loop-record.py --clear' 'phase: shipped' 'worktree removal'
pk PK45.4 has_in "$pk_tracks_close" "a worktree handoff's \`/loop:ship\` step 5 runs in the main tree, which must be on the synced default branch"
pk PK45.5 has_in "$pk_tracks_close" 'else report and stop'
pk PK45.6 in_order "$pk_tracks_close" '`/loop:ship` step 5' 'loop-record.py --clear' 'phase: shipped' 'worktree removal'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK25-PK44: failing, see above' >&2; exit 1; }

# AMC1-AMC19 (docs/specs/auto-mode.md): the auto mode's prompts, agent, budget and wiring.
ARBITER="$ROOT/.claude/agents/arbiter.md"
SPEC_CMD="$ROOT/.claude/commands/loop/spec.md"
INTERFACE_CMD="$ROOT/.claude/commands/loop/interface.md"
REVIEW_CMD="$ROOT/.claude/commands/loop/review.md"
BUDGET_RULE="$ROOT/.claude/rules/11-token-budget.md"
pk AMC1 has "$G_AUTO" '| Gate after the contract | `moi` | `auto` |'
for n in '| Interface: pick a mock-up (UI only) |' '| Contract question at the first gate (B3) |' \
         '| Plan-critic `interpretation` findings |' '| Open questions + test plan |' \
         '| Frozen-test correction (plan or EXECUTE) |' '| Commit, push, PR |' '| Merge of the PR |'; do
    pk "AMC1 $n" has "$G_AUTO" "$n"
done
for n in 'blocked: <cause>' 'no push, no PR' 'a remaining ask' \
         'plan-critic `BLOCKED`' 'an attempts cap' 'a red gate after the fix budget' 'an undecidable case' \
         "changes an acceptance criterion's meaning"; do
    pk "AMC2 $n" has "$G_AUTO" "$n"
done
for n in 'header `Contract gate`' 'Contract go — docs/work/<slug>/research.md' 'Validation: auto' '`as written`' \
         'Contract (validated by this go)'; do
    pk "AMC3 $n" has "$G_AUTO" "$n"
done
amc_claude="$(tr '\n' ' ' <"$ROOT/CLAUDE.md" | tr -s ' ')"
pk AMC4 has_in "$amc_claude" 'never proceed on silence in `moi`'
pk AMC4.2 has "$ROOT/CLAUDE.md" 'Agents: `.claude/agents/` (14)'
pk AMC5 test -f "$ARBITER"
pk AMC5.2 grep -qx 'model: inherit' "$ARBITER"
pk AMC5.3 bash -c '! grep -E "^tools:.*(Write|Edit)" "$1"' _ "$ARBITER"
pk AMC5.4 bash -c '! grep -q "^effort:" "$1"' _ "$ARBITER"
for n in 'ARBITER VERDICT' 'kind: frozen-case' 'sha256:' 'verdict: unfreeze | refuse' '2 rounds' \
         'never the agent that wrote the plan' 'acceptance criterion' 'unfreeze-queue.md' 'git apply --check -' \
         'case-hash.sh'; do
    pk "AMC5 $n" has "$ARBITER" "$n"
done
pk AMC6 grep -Eq '^\| `inherit` \|.*`arbiter`' "$ROOT/.claude/guides/11-token-budget.md"
pk AMC6.2 test "$(wc -l <"$BUDGET_RULE")" -le 21
pk AMC7 has "$SPEC_CMD" '`Validation : moi | auto`'
pk AMC7.2 has "$SPEC_CMD" 'in the same call'
g_auto_plan="$(section "$G_AUTO" '## Plan gate' '## Review' || true)"
for n in '`arbiter`' '2 rounds' 'arbiter go'; do pk "AMC8 $n" has_in "$g_auto_plan" "$n"; done
for n in 'In `auto`' 'no canvas render' 'no gate' 'reasons in `design.md`'; do pk "AMC9 $n" has "$INTERFACE_CMD" "$n"; done
pk AMC10 in_order "$pr_template" "${pr_order[@]}"
pk AMC11 has "$SHIP" 'python3 .claude/hooks/loop-record.py --guarded-block'
pk AMC11.2 has_in "$g_auto_ship" 'a blocked stop pushes nothing'
pk AMC12 has "$TESTS_GUIDE" 'no matching `unfreeze` verdict'
pk AMC12.2 has "$TESTS_GUIDE" 'a `refuse`d case changed'
pk AMC12.3 has "$TESTS_GUIDE" 'does not hash to its verdict'
g_auto_review="$(section "$G_AUTO" '## Review' '## Ship' || true)"
for n in 'In `auto`' 'without asking' '`arbiter`'; do pk "AMC13 $n" has_in "$g_auto_review" "$n"; done
pk AMC14 test "$(grep -c '14 subagents' "$ROOT/README.md")" -ge 2
pk AMC14.2 lacks "$ROOT/README.md" '13 subagents'
for n in 'only opens the `Contract gate`' 'python3 .claude/hooks/loop-record.py --mode' \
         'a restart after `research` reads `--mode`' 'continues in `moi`'; do
    pk "AMC15 $n" has "$ORCH" "$n"
done
for n in 'never issue a command that asks' 'auto mode — blocked stop:' 'without `barrier: true`'; do
    pk "AMC16 $n" has "$G_AUTO" "$n"
done
for n in 'a snapshot update' 'a recursive delete' 'a secret read' 'cannot parse' 'a whole-folder formatter' \
         'written from the shell' 'safe list' 'outside the' 'a codegen target' 'git switch -c feat/<slug>'; do
    pk "AMC16 asks: $n" has "$G_AUTO" "$n"
done
for n in '(`vitest -u`)' '(`rm -r`)' 'a secret read, a command' 'the guard cannot parse' 'or a failed guard' \
         'a whole-folder formatter, a TypeScript' 'a TypeScript source' 'a deleted Vitest cache' \
         'an option off the safe list' 'a kit script' 'a write through a temporary-folder or fd path' \
         'a write outside the' 'a tool option aimed at a folder or file' 'a codegen target'; do
    pk "AMC16 shell asks: $n" has "$G_AUTO" "$n"
done
pk AMC17 jq -e '[.hooks.PreToolUse[] | select(.matcher == "Bash") | .hooks[]
    | select(.command | test("enforce-git-workflow\\.sh")) | .timeout] | length == 1 and .[0] >= 20' "$SETTINGS"
pk AMC18 has "$PLAN" 'In `auto`, `arbitrate` goes to the `arbiter`'
pk AMC18.2 has "$G_FROZEN" 'one fresh `arbiter` per queued case id'
pk AMC19 has "$ORCH" 'Do not enter Phase 4 on silence in `moi`'
pk AMC19.2 has "$ORCH" 'do not enter Phase 3 on silence in `moi`'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'AMC1-AMC19: failing, see above' >&2; exit 1; }

# AMC2 (inverted), AMC20-AMC21, PK46-PK48 (docs/specs/auto-mode-trial-fixes.md): no self clear on a blocked
# stop, imports under an unfreeze verdict, app roots in the ui decision and /kit:init, agent command shapes.
amc_blocked="$(section "$G_AUTO" '**Blocked stop** (`auto` only).' '## Contract gate')"
pk AMC2.inv lacks_in "$amc_blocked" 'python3 .claude/hooks/loop-record.py --clear'
pk AMC20 has_in "$amc_blocked" 'the record kept'
pk AMC20.2 has_in "$amc_blocked" 'never runs `loop-record.py --clear`'
pk AMC20.3 has_in "$amc_blocked" 'only the user lifts it'
pk AMC20.4 has_in "$g_auto_ship" 'opens no PR; the commits stay local and the record is kept'
pk AMC23 has "$ORCH" 'A blocked record stops a resume'
pk AMC23.2 has "$ORCH" 'the only lift'
pk AMC23.3 has_in "$amc_blocked" 'only the user'"'"'s'
pk AMC23.4 has "$G_AUTO" 'never resumes a blocked record in `auto`'
pk AMC23.5 has_in "$g_auto_ship" 'The record allow does not hold on a blocked record'
for f in "$ORCH" "$SHIP" "$G_AUTO" "$ROOT/docs/specs/auto-mode.md" "$ROOT/README.md"; do
    pk "AMC24 no gate-go lift $f" lacks "$f" 'gate go lifts the mark'
    pk "AMC24.2 no new-gate-go lift $f" lacks "$f" 'a new gate go'
done
pk AMC24.3 has "$ROOT/README.md" 'you take over by answering yes to the `Release` question'
# AMC25 (docs/specs/blocked-record-lifecycle.md): `--mode` prints `blocked`, Phase 0 step 2 stops on it, the user's
# `--release` is the one lift and `--clear` deletes the ledger, a released record keeps its PR blocks.
AUTO_SPEC="$ROOT/docs/specs/auto-mode.md"
GITHUB_AGENT="$ROOT/.claude/agents/github.md"
p0s2="$(section "$ORCH" '2. Parse the optional profile' '3. **FEATURE READY')"
p0s3="$(section "$ORCH" '3. **FEATURE READY' '4. **Take the entry**')"
pk AMC25 in_order "$p0s2" 'loop-record.py --mode' 'branch on `phase:`'
pk AMC25.2 has_in "$p0s2" '`blocked` → stop before any phase'
pk AMC25.3 has_in "$amc_blocked" 'loop-record.py --release'
pk AMC25.3b has_in "$amc_blocked" 'deletes the record and its ledger'
pk AMC25.4 has_in "$p0s3" 'unless the tree'"'"'s record is blocked'
for f in "$AUTO_SPEC" "$ROOT/README.md" "$GITHUB_AGENT"; do
    pk "AMC25.5 release $f" has "$f" 'loop-record.py --release'
    pk "AMC25.5 ledger $f" has "$f" 'deletes the record and its ledger'
done
pk 'AMC25.5 release ship' has_in "$g_auto_ship" 'loop-record.py --release'
pk 'AMC25.5 ledger ship' has_in "$g_auto_ship" 'deletes the record and its ledger'
for f in "$SHIP" "$G_AUTO"; do pk "AMC25.5b $(basename "$f") clear" lacks "$f" 'only the user'"'"'s `--clear` lifts it'; done
pk AMC25.5b lacks "$AUTO_SPEC" 'only the user'"'"'s `loop-record.py --clear` lifts it'
pk AMC25.5b lacks "$AUTO_SPEC" 'until the user'"'"'s `loop-record.py --clear` lifts it'
pk AMC25.5b lacks "$ROOT/README.md" '`python3 .claude/hooks/loop-record.py --clear`, then the pass resumes in `moi`'
for f in "$ORCH" "$G_AUTO"; do
    pk "AMC25.5b $(basename "$f")" lacks "$f" 'tells the user to run `python3 .claude/hooks/loop-record.py --clear`'
    pk "AMC25.5b $(basename "$f") flat" lacks_in "$(tr -s ' \n' ' ' <"$f")" 'only the user'"'"'s `loop-record.py --clear` lifts it'
done
for f in plan interface review; do
    pk "AMC25.6 $f" has "$ROOT/.claude/commands/loop/$f.md" '`blocked` → stop'
done
pk AMC25.9 has "$GITHUB_AGENT" 'auto mode or a released record'
pk AMC25.10 has_in "$pk_pr" 'in `auto` or on a released record'
pk AMC25.11 has "$AUTO_SPEC" 'except a blocked record'
pk AMC25.11b lacks "$AUTO_SPEC" 'resumes in the recorded mode.'
pk AMC22 has_in "$amc_blocked" 'python3 .claude/hooks/loop-record.py --block'
pk AMC22.2 has_in "$g_auto_ship" 'python3 .claude/hooks/loop-record.py --block'
# AMC26 (docs/specs/contract-go-release.md): the contract go can pre-authorise one V8 release (`Kit release`), a blocked
# stop is lifted by the user's `Release` yes in a fresh session, a planned permission widening is asked once.
amc_gate="$(section "$G_AUTO" '**End of Phase 1 in `auto`' '## Plan gate' || true)"
pk AMC26.1 in_order "$amc_gate" 'Contract (validated by this go)' 'header `Kit release`' 'Kit release — docs/work/<slug>/research.md'
pk AMC26.1b has_in "$amc_gate" '`go` / `no`'
pk AMC26.1c has_in "$amc_gate" 'each widening'
pk AMC26.2 has_in "$amc_blocked" 'released by your contract go'
pk AMC26.2b has_in "$amc_blocked" 'retry the same write'
pk AMC26.2c has_in "$amc_blocked" 'every later gate is the user'"'"'s'
pk AMC26.2d has_in "$amc_blocked" 'only the user lifts it'
pk AMC26.3 has_in "$p0s2" 'header `Release`'
pk AMC26.3b has_in "$p0s2" 'Release — docs/work/<slug>/handoff.md'
pk AMC26.3c has_in "$p0s2" 'before step 0'
for f in "$ORCH" "$G_AUTO"; do pk "AMC26.3d $(basename "$f")" lacks "$f" 'in their own terminal'; done
amc_p4="$(section "$ORCH" '## Phase 4 —' '## Phase 5 —' || true)"
pk AMC26.4 has_in "$amc_p4" 'header `Widening`'
pk AMC26.4b has_in "$amc_p4" 'never a shell command handed back'
amc_ptpl="$(section "$PLAN" '## Template `docs/work/<slug>/plan.md`' '## Test plan (gate' || true)"
pk AMC26.5 in_order "$amc_ptpl" '## Files' 'Permission widening:' '## Contracts'
amc_p7="$(section "$PLAN" '7. **TEST PLAN GATE' '8. **Stop' || true)"
pk AMC26.5b in_order "$amc_p7" 'Frozen cases to amend:' 'Permission widening:'
for n in 'header `Widening`' '`go` / `refuse`' 'widening <entry> → go|refuse'; do
    pk "AMC26.5c $n" has_in "$amc_p7" "$n"
done
pk 'AMC26.5c not listed' has_in "$g_auto_plan" 'not listed there asks the user once in moi after a `Kit release` go, and is a blocked stop without one'
amc_gh_where="$(grep -F '**Where to look**' "$GITHUB_AGENT" | head -1)"
pk AMC26.6 has_in "$amc_gh_where" 'permission widening'
amc_ship2="$(section "$SHIP" '2. The main thread writes `docs/work/<slug>/pr-body.md`' '3. `gh pr create --repo' | tr -s ' \n' ' ' || true)"
pk AMC26.6b has_in "$amc_ship2" 'permission widening'
pk AMC26.6c has "$GITHUB_AGENT" '`Release` yes'
pk AMC26.9 has_in "$amc_gh_where" 'from plan.md'"'"'s `Permission widening:` line under `## Files` in every mode'
pk AMC26.9b has_in "$amc_ship2" 'from `plan.md`'"'"'s `Permission widening:` line under `## Files` in every mode'
amc_p4_auto="$(section "$G_FROZEN" 'In `auto` (check it fresh' '## Declared rewrites' || true)"
pk AMC26.11 has_in "$amc_gh_where" 'except each entry with a `widening <entry> → refuse` line in `## Gate`'
pk AMC26.11b has_in "$amc_ship2" 'except each entry with a `widening <entry> → refuse` line in `## Gate`'
pk AMC26.10 has_in "$amc_p4_auto" 'python3 .claude/hooks/loop-record.py --mode'
pk AMC26.7 lacks "$ROOT/README.md" 'in your own terminal'
pk AMC26.7b has "$ROOT/README.md" 'one yes/no'
pk AMC26.7c has "$AUTO_SPEC" 'released by your contract go'
pk AMC26.7d has "$ROOT/docs/Claude_Workflows.md" 'Kit release'
for f in "$SHIP" "$G_AUTO"; do pk "AMC26.8 $(basename "$f")" lacks "$f" 'only the user'"'"'s `python3 .claude/hooks/loop-record.py --release` lifts it'; done
amc_f8b="$(section "$AUTO_SPEC" 'F8b' '- F15' || true)"
pk AMC26.8b has_in "$amc_f8b" '`Release`'
amc_readme_blocked="$(grep -F 'blocked' "$ROOT/README.md" | tr '\n' ' ')"
pk AMC26.8c has_in "$amc_readme_blocked" './workflow.sh'
for f in "$ROOT/README.md" "$AUTO_SPEC" "$ORCH" "$G_AUTO"; do
    pk "AMC26.8d no refuses-to-launch $f" lacks "$f" 'refuses to launch'
done
for n in 'whole static import declarations' 'top import block' 'side-effect' 'dynamic `import(`' \
         'text after the specifier' 'test global' 'import-first' 'remove no assertion'; do
    pk "AMC21 $n" has "$ARBITER" "$n"
done
pk_ui="$(section "$REVIEW_CMD" 'kit-pr-assets.py ui' 'Barrier: gather the verdicts')"
pk PK46 has_in "$pk_ui" 'exit 2'
pk PK46.2 has_in "$pk_ui" "an app root's \`src/\`"
pk PK46.3 has_in "$pk_ui" 'decide `ui` anyway'
E2E_AGENT="$ROOT/.claude/agents/e2e-tester.md"
pk PK46.4 has "$E2E_AGENT" 'never a fixed review folder'
INIT_CMD="$ROOT/.claude/commands/kit/init.md"
pk PK47 has "$INIT_CMD" 'their own `package.json` plus either a `src/` directory or one root config'
pk PK47.2 has "$INIT_CMD" 'the root itself is never an app root'
for agent in "$TEST_WRITER" "$E2E_AGENT"; do
    pk "PK48 offset $agent" has "$agent" 'Read with `offset`/`limit`, never a `for … sed -n` loop'
    pk "PK48 apply $agent" has "$agent" 'no `cd … && git apply --check` probe'
done
pk PK48.2 has "$E2E_AGENT" 'the project config and `--grep`'
pk PK48.3 has "$E2E_AGENT" 'never `-c`/`--config`'
# CW1-CW6, WT1-WT3, HF1-HF3 (agent-ia-trial-fixes, items 2-4): the session cwd stays at the root, the
# pr-assets image list in auto, the worktree refusal when .claude/ is ignored, the handoff state line.
pk_cwd='the session cwd stays at the project root'
pk CW1 has "$ORCHESTRATE" "$pk_cwd"
pk CW1.2 has "$ORCHESTRATE" 'pnpm --dir'
pk CW2 has "$GITHUB_AGENT" 'the bare exact form from the project root'
pk CW3 has "$E2E_AGENT" 'pnpm --dir'
pk CW3.2 has "$E2E_AGENT" "$pk_cwd"
pk CW4 has "$G_SHOTS" 'In `auto`, the image list is not asked'
pk CW5 has "$SHIP" "$pk_cwd"
pk CW6 has "$GITHUB_AGENT" "$pk_cwd"
pk_probe='git check-ignore -q .claude/hooks/probe'
pk WT1 has "$TRACKS" "$pk_probe"
pk WT2 has "$G_FORK" "$pk_probe"
pk WT2.2 lacks "$WORKTREES" 'if `.claude/` is versioned'
pk WT2.3 has "$WORKTREES" "$pk_probe"
pk WT3 has_in "$g_clean" 'git -C <tree> status --porcelain -- docs/'
pk WT3.2 has_in "$g_clean" 'ignored files under `docs/work/<slug>/`'
# WT4-WT12 (local-kit-tracks): a kit-local project forks and closes through kit-track.py, one closing order.
pk_kl_order() { in_order "$1" 'kit-track.py close <slug> --merged' '`/loop:ship` step 5' 'main-tree handoff → `phase: shipped`' 'git branch -d feat/<slug>'; }
pk_tr4="$(section "$TRACKS" '### 4. Prepare' '### 5. Hand over' || true)"
pk WT4 has_in "$pk_tr4" 'python3 .claude/scripts/kit-track.py fork <track-slug>'
pk WT4.2 lacks_in "$pk_tr4" 'Refuse to fork'
pk_o05="$(cat "$G_FORK")"
pk WT5 has_in "$pk_o05" 'python3 .claude/scripts/kit-track.py fork <slug>'
pk WT5.2 has_in "$pk_o05" 'never `EnterWorktree`'
pk_o0="$pk_close"
pk WT5.3 pk_kl_order "$pk_o0"
pk WT5.4 has_in "$pk_o0" 'no `loop-record.py --clear`'
pk WT6 has_in "$pk_pr" 'kit-track.py close <slug> --merged'
pk WT6.2 has_in "$g_clean" 'python3 .claude/scripts/kit-track.py close <slug>'
pk WT6.3 has_in "$g_clean" 'main-tree session'
pk_wtk="$(section "$WORKTREES" '## Kit-local projects' '## Working remotely' || true)"
for n in 'kit-track.py fork <slug>' 'kit-track.py close <slug>' './workflow.sh' 'never `EnterWorktree`' 'own test database'; do
    pk "WT7 $n" has_in "$pk_wtk" "$n"
done
pk WT7.2 lacks "$WORKTREES" 'so it never forks'
pk WT8 has "$WORKTREES" '**Project slot `local-kit-env`**'
pk WT8.2 has "$ROOT/templates/overlays/guides/10-worktrees.md" '## local-kit-env'
pk WT9 has "$ROOT/.claude/settings.json" 'python3 .claude/scripts/kit-track.py fork *'
pk WT9.2 lacks "$ROOT/.claude/settings.json" 'kit-track.py close'
pk WT9.3 has "$ROOT/install.sh" 'python3 .claude/scripts/kit-track.py fork *'
pk WT10 has "$ROOT/.github/workflows/kit-ci.yml" 'run: .claude/hooks/test-kit-track.sh'
pk WT10.2 has "$ROOT/.github/workflows/kit-ci.yml" 'src: .claude/hooks .claude/scripts'
pk WT11 has "$ROOT/.claude/commands/kit/doctor.md" 'kit-track.py fork'
pk_tr0="$(section "$TRACKS" '### 0. Inputs and state' 'Stories: the directory passed' || true)"
pk WT12 pk_kl_order "$pk_tr0"
pk WT13 has_in "$g_clean" 'phase: awaiting-merge'
pk WT13.2 has_in "$g_clean" 'prints the exact main-tree command'
pk WT14 has_in "$pk_o0" 'merge-base --is-ancestor feat/<slug>'
pk WT14.2 has_in "$pk_tr0" 'merge-base --is-ancestor feat/<slug>'
pk WT15 has_in "$pk_o0" 'main-tree handoff at `awaiting-merge` with `pr: none`'
pk WT15.2 has_in "$pk_tr0" 'main-tree handoff at `awaiting-merge` with `pr: none`'
# WT16-WT24 (kit-track-robustness): kit-local tracks are handed over, never entered, in every
# place that says how a session takes a track; the closing rows match; WT1/WT2/WT13.2 complete.
pk WT16 has "$TRACKS" 'a kit-local track is never entered: see above'
pk_tr5="$(section "$TRACKS" 'Track <track-slug> —' 'Line 1 and line 3 carry' || true)"
pk WT17 has_in "$pk_tr5" 'cd .claude/worktrees/<track-slug> && ./workflow.sh'
pk WT17.2 has_in "$pk_tr5" 'local-kit-env lines fork printed'
pk WT18 has_in "$pk_o05" 'a track that is not kit-local'
pk_o0s4="$(section "$ORCHESTRATE" '4. **Take the entry**' '5. Announce each' || true)"
pk WT19 has_in "$pk_o0s4" 'A kit-local hand-over (Phase 0.5) is not an exit'
pk WT20 has_in "$pk_tr0" 'story `Approved`'
pk WT20.2 has_in "$pk_tr0" '`orphaned:<b>`'
pk WT21 has "$ROOT/docs/Claude_Workflows.md" 'jamais en kit-local'
pk WT22 has "$TRACKS" 'git ls-tree -r --name-only HEAD -- .claude/hooks'
pk WT23 in_order "$pk_o05" 'git ls-tree -r --name-only HEAD --' '.claude/hooks` prints nothing'
pk WT24 has_in "$g_clean" 'pr: none'
for n in "$pk_local" "$g_clean"; do
    pk WT24.2 lacks_in "$n" 'close <slug> --merged'
    pk WT24.3 lacks_in "$n" 'loop-pr-state.sh'
done
pk HF1 has "$ORCHESTRATE" 'rewrite its state line'
for n in 'Contract gate' 'each plan-critic pass' 'the test-plan gate' 'each review round'; do pk "HF1 $n" has "$ORCHESTRATE" "$n"; done
pk HF2 has "$PLAN" 'rewrite the handoff state line'
pk HF3 has "$REVIEW" 'rewrite the handoff state line'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'AMC2.inv, AMC20-AMC21, PK46-PK48, CW/WT/HF: failing, see above' >&2; exit 1; }

# PK49-PK50 (docs/specs/auto-mode-2.5-fixes.md items 9 and 6): a Stage 2.5 shadow item carries one of the five
# dimensions, and review.md's list equals DIMENSIONS; the agents' refused shapes and Phase 0's shell discipline.
pk_dims_py="$(sed -n 's/^DIMENSIONS = (\(.*\))$/\1/p' "$ROOT/.claude/hooks/kit-gate-route.py" | tr -d '" ')"
pk_s25="$(section "$REVIEW" '### Stage 2.5' '### Stage 3 ' | tr -s ' \n' ' ')"
pk_s3bis="$(section "$REVIEW" '3bis. **Route the survivors.**' '4. Report the refuted findings' | tr -s ' \n' ' ')"
pk_dims_md="$({ grep -o 'one of `[a-z, ]*`' <<<"$pk_s25" || true; } | sed 's/^one of `//; s/`$//' | tr -d ' ')"
pk PK49 test -n "$pk_dims_py"
pk PK49.2 test "$pk_dims_md" = "$pk_dims_py"
pk PK49.3 has_in "$pk_s25" 'the `dimension` of the surface the shadowed dependency belongs to'
pk PK49.4 has_in "$pk_s25" 'never creates a sixth permanent review dimension'
pk PK49.5 has_in "$pk_s3bis" "one of \`${pk_dims_py//,/, }\`"
pk_p0="$(section "$ORCHESTRATE" 'Shell discipline for the whole pass:' '0. **Closing check**')"
for agent in "$ROOT/.claude/agents/implementer.md" "$TEST_WRITER"; do
    for n in '`git -C' 'sed -i' 'heredoc' 'python3 -' '`Any`' 'import a frozen test case needs'; do
        pk "PK50 $n $agent" has "$agent" "$n"
    done
done
for n in '`git -C' 'sed -i' 'python3 -'; do pk "PK50 phase 0 $n" has_in "$pk_p0" "$n"; done
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK49-PK50: failing, see above' >&2; exit 1; }

# PK51-PK53 (item 1 and item 8): no prompt pipes into a kit script (kit-cwd refuses it), the prompts that ran
# a pipe use the alone forms, and ship.md prunes the shipped run's older siblings after `gh pr create`.
pk_pipe_re='\|\s*((python3?|bash|sh)(\s+-\S+)*\s+)?\.claude/(hooks|scripts)/'
pk51_scan() {
    grep -rEn -- "$pk_pipe_re" "$ROOT/.claude/commands" "$ROOT/.claude/agents" "$ROOT/.claude/skills" \
        "$ROOT/.claude/guides" "$ROOT/docs/Claude_Workflows.md"
}
pk51_clean() { ! pk51_scan >&2; }
pk PK51 pk51_clean
for pk51_line in '| python3 .claude/hooks/x.py' '| python3 -I .claude/hooks/x.py' '| bash .claude/scripts/x.sh' '| .claude/hooks/x.py'; do
    pk "PK51 self-test [$pk51_line]" grep -Eq -- "$pk_pipe_re" <<<"git diff $pk51_line"
done
pk_clean="$(section "$G_SHOTS" '**Clean up** when the PR is' 'drop` removes the images' || true)"
pk PK52 has "$REVIEW" 'kit-pr-assets.py ui --base'
pk PK52.2 has_in "$pk_clean" 'kit-pr-assets.py drop --branch <B> --body-file'
pk PK52.3 has_in "$pk_clean" 'gh pr view <n> --json body'
pk PK53 in_order "$g_ui_ship" 'gh pr create' 'kit-pr-assets.py prune-local'
pk PK53.2 has_in "$g_ui_ship" 'prune-local --slug <slug> --keep'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK51-PK53: failing, see above' >&2; exit 1; }

# PK54-PK55 (item 7): the review's health probe goes through kit-health.py, and no kit prompt prescribes a shell
# write into the project (`>`, `>>`, `&>`, `tee`, `sed -i`, `perl -i` onto a relative path). Only code (a fence or a
# backtick span) is read, and a line starting with `no `/`never` is a prohibition, not a prescription (`/dev/null`,
# an absolute path and `<scratchpad>` never match: the target must start with a letter, `.`, `_` or `<`).
pk55_re='(^|[[:space:]])(&>|>>?)[[:space:]]*[A-Za-z._<][^[:space:]]*[/.]|(^|[[:space:]|;&])tee[[:space:]]+(-a[[:space:]]+)?[A-Za-z._<][^[:space:]]*[/.]|(^|[[:space:]])(sed|perl)[[:space:]]+(-[A-Za-z]*i[A-Za-z.]*|--in-place[^[:space:]]*)([[:space:]].*)?[[:space:]][A-Za-z._<][^[:space:]]*[/.]'
pk55_code() {
    find "$ROOT/.claude/commands" "$ROOT/.claude/agents" "$ROOT/.claude/skills" "$ROOT/.claude/guides" -name '*.md' | sort | while read -r f; do
        awk -v F="$f" '
            /^[[:space:]]*```/ { fence = !fence; next }
            fence { print F ":" NR ": " $0; next }
            /^[ \t>*-]*([0-9]+\.)?[ \t]*([Nn]o|[Nn]ever) / { next }
            { l = $0; while (match(l, /`[^`]+`/)) { print F ":" NR ": " substr(l, RSTART + 1, RLENGTH - 2); l = substr(l, RSTART + RLENGTH) } }' "$f"
    done
}
pk55_scan() { pk55_code | grep -E -- "$pk55_re" | grep -v -- '<scratchpad>'; }
pk55_clean() { ! pk55_scan >&2; }
pk PK54 has "$REVIEW" 'kit-health.py finding'
pk PK54.2 lacks "$REVIEW" '>> .claude/.kit-health.jsonl'
pk PK55 pk55_clean
for pk55_line in "echo x > docs/work/a/plan.md" "printf x >> docs/notes.md" "cmd &> build.log" "printf x | tee -a docs/x.md" \
    "sed -i 's/a/b/' docs/x.md" "perl -i -pe 's/a/b/' docs/x.md" "sed --in-place 's/a/b/' src/a.md"; do
    pk "PK55 self-test [$pk55_line]" grep -Eq -- "$pk55_re" <<<"$pk55_line"
done
for pk55_line in "cmd > /dev/null 2>&1" "cmd > /tmp/x/out.txt" "sed -i" "perl -i" "cat >> x <<EOF" "Result<T> | null" "a => b.c" \
    "gh pr view 1 > <scratchpad>/body.md"; do
    pk "PK55 self-test clean [$pk55_line]" bash -c 'l="$(grep -E -- "$1" <<<"$2" | grep -v -- "<scratchpad>")"; ! grep -q . <<<"$l"' _ "$pk55_re" "$pk55_line"
done
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK54-PK55: failing, see above' >&2; exit 1; }

# PK56, PK58 (item 5): a plan that rewrites cases of a test-after file lists them in `Frozen cases to amend:` with
# no `.tdd-unfrozen` line, and in `auto` one arbiter per declared rewrite ledgers `kind: declared-rewrite`.
pk_s7="$(section "$PLAN" '7. **TEST PLAN GATE' '**First, clear research' || true)"
pk_p4="$(section "$ORCHESTRATE" 'Once green, adding a case to a frozen file' 'Load what you need from `.claude/skills/patterns/`' || true)"
g_rewrites="$(last_section "$G_FROZEN" '## Declared rewrites' || true)"
pk PK56 has_in "$g_rewrites" 'test-after file'
pk PK56.2 has_in "$pk_s7" 'Frozen cases to amend:'
pk PK56.3 has_in "$g_rewrites" 'writes no `.tdd-unfrozen` line'
pk PK56.4 has_in "$pk_p4" 'test-after file'
pk PK56.5 has_in "$pk_p4" 'writes no `.tdd-unfrozen` line'
pk PK58 has "$ARBITER" 'kind: declared-rewrite'
pk PK58.2 has "$ARBITER" 'verdict: accept | refuse'
pk PK58.3 has "$ARBITER" 'test_[A-Za-z0-9_]+'
pk PK58.4 has_in "$g_auto_plan" 'one fresh `arbiter` per declared rewrite'
pk PK58.5 has_in "$g_auto_plan" 'kind: declared-rewrite'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK56, PK58: failing, see above' >&2; exit 1; }

# PK57 (item 3): the guarded block is printed after the commit and the push are reported, never beside them.
pk_ship2="$(section "$SHIP" '2. The main thread writes `docs/work/<slug>/pr-body.md`' '3. `gh pr create --repo' | tr -s ' \n' ' ' || true)"
pk_gh5="$(section "$GITHUB_AGENT" '5. For a PR, in this order:' '### Rare procedures' | tr -s ' \n' ' ' || true)"
pk PK57 has_in "$pk_ship2" 'only after the `github` agent reported the commit and the push'
pk PK57.2 has_in "$pk_ship2" 'never in parallel'
pk PK57.3 has_in "$pk_ship2" '--guarded-block'
pk PK57.4 has_in "$pk_gh5" '--guarded-block'
pk PK57.5 has_in "$pk_gh5" 'never in parallel'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK57: failing, see above' >&2; exit 1; }

# PK59-PK61 (python-red-import): the read-only agents refuse inline programs; kit-health and the
# kit scripts review.md prescribes are allowed, exactly, in settings.json and in install.sh, with
# no wider kit glob; /kit:init proposes server_roots from project_config.py detect-server-roots.
pk_jq() { jq "$@" >/dev/null; }
for pk_agent in reviewer verifier plan-critic story-critic explorer security-auditor; do
    for pk_needle in 'Never run an inline program' 'python3 -' 'node -e' 'heredoc'; do
        pk "PK59 [$pk_agent: $pk_needle]" has "$ROOT/.claude/agents/$pk_agent.md" "$pk_needle"
    done
done
pk_prompt_allows="$(sed -n "/^PROMPT_ALLOWS='/,/]'\$/p" "$ROOT/install.sh" | sed "s/^PROMPT_ALLOWS='//; s/'\$//")"
for pk_script in kit-health kit-gate-route kit-attempts; do
    pk_allow="Bash(python3 .claude/hooks/$pk_script.py *)"
    pk "PK60 [$pk_script named by review.md]" has "$REVIEW" "$pk_script.py"
    pk "PK60 [$pk_script in settings.json]" pk_jq -e --arg a "$pk_allow" '.permissions.allow | index($a)' "$SETTINGS"
    pk "PK60 [$pk_script in install.sh]" pk_jq -en --arg a "$pk_allow" --argjson l "$pk_prompt_allows" '$l | index($a)'
done
pk "PK60 [no wide kit glob in settings.json]" pk_jq -e '[.permissions.allow[] | select(test("kit-[*]|hooks/[*]"))] | length == 0' "$SETTINGS"
pk "PK60 [no wide kit glob in install.sh]" pk_jq -en --argjson l "$pk_prompt_allows" '[$l[] | select(test("kit-[*]|hooks/[*]"))] | length == 0'
pk_init14="$(section "$KIT_INIT" '14. The project values' 'Probe, once applied:' | tr -s ' \n' ' ' || true)"
pk PK61 has_in "$pk_init14" 'project_config.py detect-server-roots'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK59-PK61: failing, see above' >&2; exit 1; }

# PK61-PK69 (docs/specs/ecocrew-day-fixes.md): the prompts name the id format, the Python import head, the
# status and class values the route accepts, the comment-out format and the route-written fix-base.
pk_arb_flat="$(tr -s ' \n' ' ' <"$ARBITER")"
pk "PK61 [arbiter id in capitals]" has_in "$pk_arb_flat" 'the id is the case id in capitals'
pk "PK61 [arbiter test_b204 example]" has_in "$pk_arb_flat" 'test_b204_… → B204'
pk "PK62 [arbiter python head]" has_in "$pk_arb_flat" 'the Python freeze takes the imports in their own Edit'
pk "PK62 [arbiter python verdict]" has_in "$pk_arb_flat" 'import lines at the head'
pk "PK62 [arbiter unfreeze verdict]" has_in "$pk_arb_flat" 'with an unfreeze verdict'
pk_arb_one_edit="$({ grep -o '[^.]*in one Edit with it[^.]*' <<<"$pk_arb_flat" || true; })"
pk "PK62 [one-Edit sentence is TypeScript]" has_in "$pk_arb_one_edit" 'TypeScript'
pk "PK62 [one-Edit sentence is not Python]" lacks_in "$pk_arb_one_edit" 'Python'
pk_tw_import="$(grep -F 'import a frozen test case needs' "$TEST_WRITER" || true)"
pk "PK63 [test-writer unfreeze verdict]" has_in "$pk_tw_import" 'an unfreeze verdict'
pk "PK63 [test-writer both freezes]" has_in "$pk_tw_import" 'TypeScript and Python'
pk_ship4="$(section "$SHIP" '### 4. Commit' '### 4bis' || true)"
pk "PK64 [ship bare prefix]" has_in "$pk_ship4" 'the bare `# ` prefix'
pk "PK64 [ship one Edit kept]" has_in "$pk_ship4" 'remove the applied `.tdd-unfrozen` entries in one Edit'
pk "PK65 [plan-critic not-fixed]" has "$CRITIC" 'status: new|fixed|not-fixed'
pk "PK65 [plan-critic fixed left out]" has "$CRITIC" 'a fixed finding is left out of the route file'
pk "PK65 [T1 line kept]" has "$CRITIC" 'fixed | not fixed'
pk_o5="$(section "$ORCHESTRATE" '## Phase 5 —' '## Phase 6 —' || true)"
pk "PK66 [orchestrate route writes fix-base]" has_in "$pk_o5" 'writes `fix-base` on `fix-batch`'
pk "PK66 [snapshot kept]" has_in "$pk_o5" 'kit-gate-route.py snapshot'
pk "PK67 [reviewer class on every finding]" has "$RC_REVIEWER" 'route file carries `class` on every finding, Minor included'
pk_rv3bis="$(section "$REVIEW" '3bis. **Route the survivors' '4. Report the refuted' | tr -s ' \n' ' ' || true)"
pk_pl6="$(section "$PLAN" '6. **PLAN CRITIC GATE' '7. **TEST PLAN GATE' | tr -s ' \n' ' ' || true)"
pk "PK68 [review mode]" has_in "$pk_rv3bis" '"mode": "review"'
pk "PK68 [review status]" has_in "$pk_rv3bis" '`status` is `new` or `not-fixed`'
pk "PK68 [review class]" has_in "$pk_rv3bis" 'one of `security, correctness, data-integrity, architecture, test-quality, maintainability, other`'
pk "PK68 [plan mode]" has_in "$pk_pl6" '"mode": "plan"'
pk "PK68 [plan kind]" has_in "$pk_pl6" '`kind` is `demonstrated`, `interpretation` or `vigilance`'
pk "PK68 [plan p1_class]" has_in "$pk_pl6" '`p1_class` is `a` to `d`, or `null` for a vigilance finding'
pk "PK69 [workflows stash ask]" has "$RC_WORKFLOWS" 'des changements suivis'
pk "PK69 [PK50 needle kept]" has "$TEST_WRITER" 'import a frozen test case needs'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK61-PK69: failing, see above' >&2; exit 1; }

# PK70, CW7, HF4 (kit-drift-fixes D6, D10, D11), SA1-SA6: the prompts say what the hooks accept.
pk_dsr='Bash(python3 -I .claude/hooks/project_config.py detect-server-roots .)'
pk PK70 jq -e --arg a "$pk_dsr" '.permissions.allow | index($a) != null' "$SETTINGS"
pk PK70.2 lacks "$SETTINGS" 'project_config.py detect-server-roots *'
pk PK70.3 has "$ROOT/install.sh" "\"$pk_dsr\""
# SA1-SA4 (small-anywhere): the Contract gate offers a fresh session in `auto`, and only there.
sa_gate="$(section "$G_AUTO" '## Contract gate' '## Plan gate' | pr_flat || true)"
for n in '`restart: yes` and `supervised: no`' 'header `Contexte`' '`continuer` and `/clear puis go`' \
    'already holds four questions' 'an unknown size'; do pk "SA1 [$n]" has_in "$sa_gate" "$n"; done
pk SA2 in_order "$sa_gate" 'On `/clear puis go`, in this order' 'the branch' '`kit-attempts.py pass`' 'the record check' 'the handoff on the next phase' 'end the turn'
pk SA3 in_order "$sa_gate" 'On `/clear puis go`' 'Without an `IN LOOP` board line' '`/loop:orchestrate <handoff>`'
pk SA4 has_in "$(section "$ORCHESTRATE" '## Phase boundaries' '## Gate attempt ceiling' | pr_flat || true)" \
    'Not supervised, `auto`: never request, never stop.** One exception: the Contract gate'
# SA5-SA6 (small-anywhere): a kit-local project forks and closes its small tickets with kit-track.py.
sa_small="$(pr_flat <"$SMALL")"
pk SA5 has_in "$sa_small" 'python3 .claude/scripts/kit-track.py fork small-<name> --spec <file>'
pk SA5.2 has_in "$sa_small" '.claude/scripts/small-dispatch-check.sh --status'
pk SA5.3 lacks "$SMALL" 'is not available there'
pk SA5.4 in_order "$sa_small" 'Versioned kit' 'git worktree add .claude/worktrees/small-<name>' 'Kit-local project' 'kit-track.py fork'
sa_guide="$(pr_flat <"$G_SMALL")"
pk SA6 has_in "$sa_guide" 'python3 .claude/scripts/kit-track.py close small-<name> --ejected'
pk SA6.2 in_order "$(last_section "$G_SMALL" '## Ship' | pr_flat || true)" 'versioned kit' \
    'git worktree remove .claude/worktrees/small-<name>' 'kit-local' 'kit-track.py close small-<name>'
sa_local="$(section "$WORKTREES" '## Kit-local projects' '- **Who writes what in a track.**' | pr_flat || true)"
pk SA6.3 has_in "$sa_local" 'kit-track.py fork small-<name> --spec <file>'
pk SA6.4 has_in "$sa_local" 'kit-track.py close small-<name>'
pk CW7 has "$GITHUB_AGENT" 'git -C <absolute tree>'
pk CW7.2 lacks "$GITHUB_AGENT" 'which the hook cannot place'
pk CW7.3 has "$GITHUB_AGENT" 'read-only git and `git fetch`'
pk_hf_tpl="$(section "$ROOT/.claude/commands/handoff/codex.md" '## In progress' '## Remaining' || true)"
pk HF4 has_in "$pk_hf_tpl" '- Next:'
pk HF4.2 has "$REVIEW" 'on the `## In progress` `Next:` line'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK70, CW7, HF4, SA1-SA6: failing, see above' >&2; exit 1; }

# PK71 (plan-control-view): the user's 3-minute view — plan in moi, spec in auto, small spec, PR link.
view_of() { awk '/^## Pour toi \(lecture 3 min\)/ { on = 1; next } on && /^## / { exit } on' <<<"$1"; }
next_line_is() { [[ "$(grep -F -A1 -- "$2" <<<"$1" | sed -n 2p)" == "$3" ]]; }
no_base_line() { ! grep -q '^Base:' <<<"$1"; }
pk_plan_tpl="$(section "$PLAN" '## Template `docs/work/<slug>/plan.md`' '## Rules' || true)"
pk_spec_tpl="$(section "$SPEC_CMD" '## Template `docs/specs/<slug>.md`' '## Rules' || true)"
pk_res_tpl="$(section "$RESEARCH" '## Template `docs/work/<slug>/research.md`' '## Rules' || true)"
pk_small_tpl="$(section "$SMALL_CMD" '## Template' '## Rules' || true)"
pk_plan7="$(section "$PLAN" '7. **TEST PLAN GATE' '8. **Stop.**' || true)"
pk_cg="$amc_gate"
pk_amend="$(section "$ORCH" '**Contract amendment.**' '## Phase 4' || true)"
pk_gh_tpl="$(section "$GITHUB_AGENT" '## PR title and body' 'The test plan is linked by path' || true)"
pk_arb_row="$(grep -F 'Addition outside the view' "$ARBITER" | head -n1 || true)"
pk_small5="$(grep -F '5. Ask exactly one' "$SMALL_CMD" || true)"
pk PK71 in_order "$pk_plan_tpl" 'Base: <sha>' '## Pour toi (lecture 3 min)' '## Skips'
pk PK71.2 has "$PLAN" 'written in `moi` only'
pk PK71.2b has "$PLAN" 'its tree lists exactly the paths of `## Files`'
pk PK71.3 has_in "$pk_plan7" 'prints `## Pour toi` verbatim in the message, before the call'
pk PK71.3b in_order "$pk_plan7" 'prints `## Pour toi` verbatim in the message' 'Contract (validated by this go)'
pk PK71.4 has_in "$pk_spec_tpl" '## Pour toi (lecture 3 min)'
pk PK71.4b has "$SPEC_CMD" 'written on `Validation: auto` only'
pk PK71.4c has_in "$(view_of "$pk_spec_tpl")" 'vérifié'
pk PK71.4d has_in "$(view_of "$pk_spec_tpl")" 'hypothèse'
pk PK71.4e has "$SPEC_CMD" 'not every file'
pk PK71.5 has_in "$pk_res_tpl" '## Écarts avec la vue'
pk PK71.5b has_in "$pk_res_tpl" 'majeur'
pk PK71.5c has_in "$pk_res_tpl" 'mineur'
pk PK71.5d has_in "$pk_res_tpl" 'table/column, route, dependency, destructive migration, rights'
pk PK71.6 in_order "$pk_cg" '`## Pour toi`' 'Contract (validated by this go)' 'Validation: auto'
pk PK71.6b next_line_is "$pk_cg" 'Contract go — docs/work/<slug>/research.md' 'Validation: auto'
pk PK71.15 in_order "$pk_small_tpl" 'Base: <branch> <sha>' '## Pour toi (lecture 3 min)' '### Objectif' '### Ce que ça touche' '### Comment tu testes' '## Objective'
pk PK71.15b lacks_in "$(view_of "$pk_small_tpl")" '### Tables'
pk PK71.7 has "$CRITIC" 'Hors vue :'
pk PK71.7b has "$CRITIC" 'in `auto` only'
pk PK71.7c has "$CRITIC" "the spec's \`## Pour toi\`"
pk PK71.7d has "$CRITIC" "research's \`## Écarts avec la vue\`"
pk PK71.7e has "$CRITIC" 'Critical or Major only for a contract gap, one of four classes:'
pk PK71.7f has "$CRITIC" '- **(d)** a violated architecture rule or product invariant.'
pk PK71.8 has_in "$pk_arb_row" '`kind: decision`'
pk PK71.8b has_in "$pk_arb_row" '`verdict: accept`'
pk PK71.8c has_in "$pk_arb_row" '`verdict: refuse`'
pk PK71.8d has "$ARBITER" 'refuse a `majeur` addition no acceptance criterion requires'
pk PK71.8e has_in "$g_auto_plan" 'one fresh `arbiter` per `Hors vue :` line'
pk PK71.8f has_in "$g_auto_plan" 'rewritten inside the view'
for pk_t in plan spec; do
    pk_v="pk_${pk_t}_tpl"
    pk "PK71.14 $pk_t" in_order "$(view_of "${!pk_v}")" '### Objectif' '### Ce que ça touche' '### Tables' '### Pourquoi chaque ajout' '### Comment tu testes'
done
pk PK71.9 in_order "$pk_gh_tpl" '**Gates**' '**Plan**:'
pk PK71.9b has_in "$pk_pr" 'the `**Plan**:` line'
pr_old='<One line: what this does
**Decided without you**
**Contract contradiction**
**Where to look**
**Pour toi :**
**Uncertain**
- `<sha>`
**Screenshots** —
**Guarded files touched**
**Frozen cases**
**Open questions**
**Review**
**Gates**'
pr_old_refused() { ! in_order "$pr_old" "${pr_order[@]}"; }
pk PK72 pr_old_refused
pk "PK72.2 sha" lacks_in "$pr_template" '- `<sha>`'
pk "PK72.2 uncertain" lacks_in "$pr_template" '**Uncertain**'
pk PK72.3 test -z "$(grep -F -A1 '<details><summary>Review details</summary>' <<<"$pr_template" | sed -n 2p)"
pk PK72.4 has "$SHIP" 'python3 .claude/hooks/kit-pr-body.py --base'
pk "PK72.5 rule" has "$GITHUB_AGENT" '**No commit list.**'
pk "PK72.5 old" eval '! grep -Fqi "one line per commit" "$GITHUB_AGENT"'
pk PK72.6 has "$ROOT/.github/workflows/kit-ci.yml" 'run: .claude/hooks/test-pr-body.sh'
pk "PK72.7 readme" eval '! grep -Fqi "one line per commit" "$ROOT/README.md"'
pk "PK72.7 workflows" eval '! grep -Fqi "une ligne par commit" "$ROOT/docs/Claude_Workflows.md"'
pk "PK72.8 pour toi" lacks "$SHIP" 'the `**Pour toi :**` line'
pk "PK72.8 placement" lacks "$SHIP" '`Contract contradiction` (when any) after the summary'
pk "PK72.8 details" has "$SHIP" 'inside `<details>`'
pk "PK72.9 readme" eval '! grep -Fq Uncertain "$ROOT/README.md"'
pk "PK72.9 workflows" eval '! grep -Fq Uncertain "$ROOT/docs/Claude_Workflows.md"'
pk "PK72.9 github" eval '[[ "$(grep -F Uncertain "$GITHUB_AGENT" | grep -vcF "**Where to look**")" == 0 ]]'
tests_all_executable() {
    local mode path bad=0
    while read -r mode _ _ path; do
        [[ "$mode" == 100755 ]] || { printf 'not executable: %s\n' "$path" >&2; bad=1; }
    done < <(git -C "$ROOT" ls-files -s -- '.claude/hooks/test-*.sh')
    return "$bad"
}
pk PK72.10 tests_all_executable
pk PK71.17 has_in "$pk_gh_tpl" 'docs/work/<slug>/plan.md in `moi`'
pk PK71.17b has_in "$pk_gh_tpl" 'docs/specs/<slug>.md in `auto`'
pk PK71.10 has_in "$pk_amend" '`Pour toi` → Phase 1'
pk PK71.16 has_in "$pk_small5" 'shows the `## Pour toi` section first'
pk PK71.16b has "$SMALL_CMD" 'its tree lists exactly the `## Files` paths'
for pk_t in plan spec small; do
    pk_v="pk_${pk_t}_tpl"
    pk "PK71.11 $pk_t" has_in "$(view_of "${!pk_v}")" 'Légende : (+) nouveau · (~) modifié · (-) supprimé'
    pk "PK71.12 $pk_t" no_base_line "$(view_of "${!pk_v}")"
done
pk_light="$(section "$SPEC_CMD" '> This is the **light entry**' '> **Why this path has no adversarial gate' || true)"
pk PK71.13 has_in "$pk_light" 'the one read this command does, and research'
pk_oov="$(section "$CRITIC" '**Out-of-view additions' 'Every Critical and Major carries' || true)"
pk PK71.7g has_in "$pk_oov" 'reported `kind: vigilance`, Minor'
pk PK71.7h has_in "$pk_oov" 'Never a class (a)-(d) finding'
# RFC1 (tdd-unfrozen-row-fallback): the `.tdd-unfrozen` id-line shape is one string in three readers.
rfc1_same() {
    local rec lib sh
    rec="$(sed -n 's/^UNFROZEN_LINE_RE = re\.compile(r"\(.*\)")$/\1/p' "$ROOT/.claude/hooks/loop-record.py")"
    lib="$(sed -n 's/^UNFROZEN_LINE_RE = re\.compile(r"\(.*\)")$/\1/p' "$ROOT/addons/fastapi/hooks/tdd_py_lib.py")"
    sh="$(sed -n "s/^UNFROZEN_LINE_RE='\(.*\)'\$/\1/p" "$ROOT/.claude/hooks/tdd-freeze-tests.sh")"
    [[ -n "$rec" && "$rec" == "$lib" && "$rec" == "$sh" ]] || return 1
    [[ "$(grep -cF -- "$rec" "$ROOT/.claude/hooks/tdd-freeze-tests.sh")" -eq 1 ]] || return 1
    [[ "$(grep -cF -- "$rec" "$ROOT/addons/fastapi/hooks/tdd_py_lib.py")" -eq 1 ]]
}
pk RFC1 rfc1_same
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK71: failing, see above' >&2; exit 1; }

# PK73-PK74 (kit-paths-from-root): `loop-record.py --mode` is said to run alone on every line that
# names it, and the closing checks show the multi-branch loop-pr-state.sh call.
pk73_alone() {
    local f="$ROOT/.claude/$1" lines rest
    lines="$(grep -F -- 'python3 .claude/hooks/loop-record.py --mode' "$f")" || return 1
    rest="$(grep -vF -- 'alone' <<<"$lines")"
    ! grep -q . <<<"$rest"
}
for f in commands/loop/{plan,review,interface,orchestrate}.md guides/loop/{auto,frozen-cases}.md; do pk "PK73 $f" pk73_alone "$f"; done
for f in "$G_CLOSING" "$TRACKS"; do
    pk "PK74 $(basename "$f")" has "$f" 'loop-pr-state.sh --chain <branch> <branch>…'
done
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK73-PK74: failing, see above' >&2; exit 1; }

# PK75 (kit-attempts-board-unit): the board's key cell names the one kit-attempts.py exception.
pk75_key_cell() { local l; l="$(grep -F -- '| `Feature / story` |' "$PRODUCT")" && grep -qF -- 'kit-attempts.py' <<<"$l"; }
pk "PK75" pk75_key_cell
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK75: failing, see above' >&2; exit 1; }

# PK76-PK78 (auto-asks-leak): the read-only agents state the command shape the hooks pass without an
# ask; orchestrate says the asks the hooks keep are blocked stops in auto.
for pk_agent in explorer plan-critic reviewer arbiter verifier story-critic security-auditor; do
    pk "PK76 [$pk_agent]" has "$ROOT/.claude/agents/$pk_agent.md" 'Command shape: absolute paths, Read/Grep/Glob to read'
    pk "PK77 [$pk_agent]" has "$ROOT/.claude/agents/$pk_agent.md" 'never a leading `cd <dir> &&`'
done
pk PK78 has "$G_AUTO" 'The shell asks the hook keeps are blocked stops in `auto`'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'PK76-PK78: failing, see above' >&2; exit 1; }

# ALC1-ALC7 (arbiter-lean-context): `arbiter` starts without CLAUDE.md, the rules and MEMORY.md, so
# its prompt carries the bans and the testing criteria itself, and names the files for the rest.
alc_agent="$ROOT/.claude/agents/arbiter.md"
alc_front() { awk 'NR == 1 && $0 == "---" { on = 1; next } on && $0 == "---" { exit } on' "$1"; }
alc_ctx="$(section "$alc_agent" '## Project context (load it yourself' '## What you may decide' | tr -s '[:space:]' ' ' || true)"
alc_option() { grep -qx 'omitClaudeMd: true' <<<"$(alc_front "$1")"; }
alc_rules_exist() {
    local rules r
    rules="$(grep -oE '\.claude/rules/[0-9]{2}-[a-z-]+\.md' <<<"$alc_ctx" | sort -u)"
    [[ -n "$rules" ]] || return 1
    while IFS= read -r r; do
        [[ -f "$ROOT/$r" ]] && continue
        [[ "$r" == .claude/rules/07-backend.md && -f "$ROOT/addons/fastapi/rules/07-backend.md" ]] || return 1
    done <<<"$rules"
}
alc_no_floor() { [[ -n "$alc_ctx" ]] && ! grep -qE '(^|[^0-9])(85|90)([^0-9]|$)' <<<"$alc_ctx"; }
# The agents that start without the instruction block, besides `arbiter` (lean-agents-context).
LA_AGENTS=(verifier plan-critic github reviewer e2e-tester story-critic story-writer)
alc_doc() {
    local flat
    flat="$(pr_flat <"$1")"
    has_in "$flat" 'marked `omitClaudeMd` load none of them' || return 1
    ! grep -qE 'except `?arbiter|arbiter`? loads none of them' <<<"$flat"
}
alc_exact_set() {
    local f want got
    want="$(printf '%s\n' arbiter "${LA_AGENTS[@]}" | sort)"
    got="$(for f in "$ROOT"/.claude/agents/*.md; do
        ! grep -q '^omitClaudeMd:' <<<"$(alc_front "$f")" || basename "$f" .md
    done | sort)"
    [[ "$got" == "$want" ]] || { echo "omitClaudeMd on: ${got//$'\n'/ }" >&2; return 1; }
}
pk ALC1 alc_option "$alc_agent"
for alc_needle in 'Never read or search a secret file' '`.env`' '`.env.*`' '`*.pem`' '`*.key`' '`credentials.*`' \
    'any file holding a secret' 'Never write a file from the shell' 'never run an inline program' \
    'Write in English' 'No star, rocket or lightning icon or emoji' 'Write in English in your own output' \
    'the language of user-facing messages is the one `.claude/rules/03-conventions.md` declares' \
    'the language of a user-facing message | `.claude/rules/03-conventions.md`'; do
    pk "ALC2 [$alc_needle]" has_in "$alc_ctx" "$alc_needle"
done
for alc_needle in 'never computed by the module under test' 'It asserts the behaviour' 'not that a mock was called' \
    'A pure function is never mocked' 'has its success and its failure case' 'has its cross-tenant case' \
    'opens with the case that reproduces it' 'go one at a time' 'main behaviour before edge cases' 'hold no snapshot' \
    'Every new or modified piece of business logic has a case in the plan' 'a layer without one is a correction' \
    'unless the rule file exempts it' 'read it when a layer has no case'; do
    pk "ALC3 [$alc_needle]" has_in "$alc_ctx" "$alc_needle"
done
for alc_needle in 01-stack 02-architecture 03-conventions 04-state 05-testing 06-database 07-backend 08-feedback; do
    pk "ALC4 [$alc_needle]" has_in "$alc_ctx" ".claude/rules/$alc_needle.md"
done
pk 'ALC4 [overlay]' has_in "$alc_ctx" '.claude/overlays/agents/arbiter.md'
pk 'ALC4 [paths exist]' alc_rules_exist
pk ALC5 has_in "$alc_ctx" 'are not loaded for you'
pk 'ALC5 [no coverage number]' alc_no_floor
for alc_file in README.md docs/RATIONALE.md .claude/guides/rules-index.md .claude/commands/kit/doctor.md; do
    pk "ALC6 [$alc_file]" alc_doc "$ROOT/$alc_file"
done
pk ALC7 alc_exact_set

# LA1-LA8 (lean-agents-context): the seven others start without the block too, so each prompt carries
# its bans, names its overlays, and names the rule files a claim turns on.
la_file() { printf '%s/.claude/agents/%s.md' "$ROOT" "$1"; }
la_ctx() { awk '/^## Project context \(load it yourself/ { on = 1; print; next } on && /^## / { exit } on' "$(la_file "$1")" | tr -s '[:space:]' ' '; }
la_out() { awk '/^## Output/ { on = 1 } on' "$(la_file "$1")"; }
la_no_floor() { [[ -n "$1" ]] && ! grep -qE '(^|[^0-9])(85|90)([^0-9]|$)' <<<"$1"; }
la_rules_exist() {
    local rules r
    rules="$(grep -oE '`[0-9]{2}-[a-z-]+\.md`' <<<"$1" | tr -d '`' | sort -u)"
    [[ -n "$rules" ]] || return 1
    while IFS= read -r r; do
        [[ -f "$ROOT/.claude/rules/$r" ]] && continue
        [[ "$r" == 07-backend.md && -f "$ROOT/addons/fastapi/rules/$r" ]] || return 1
    done <<<"$rules"
}
la_no_bash() { ! grep -q '^tools:.*Bash' <<<"$(alc_front "$1")"; }
la_out_has() { grep -qF -- "$2" <<<"$(la_out "$1")"; }
la_fields() { local agent="$1" n; shift; for n in "$@"; do pk "LA8 [$agent] $n" la_out_has "$agent" "$n"; done; }

for la_agent in "${LA_AGENTS[@]}"; do
    la_path="$(la_file "$la_agent")"
    la_text="$(la_ctx "$la_agent")"
    pk "LA1 [$la_agent]" alc_option "$la_path"
    for la_needle in 'are not loaded for you (`omitClaudeMd`)' 'Never read or search a secret file' '`.env`' '`.env.*`' \
        '`*.pem`' '`*.key`' '`credentials.*`' 'file holding a secret, API key or credential' \
        'No star, rocket or lightning icon or emoji' '`.claude/overlays/<its path>`' "(\`agents/$la_agent.md\`)" \
        'a checklist, a skill, a guide'; do
        pk "LA2 [$la_agent] $la_needle" has_in "$la_text" "$la_needle"
    done
    pk "LA6 [$la_agent]" la_no_floor "$la_text"
done
for la_agent in verifier plan-critic reviewer story-critic; do
    pk "LA3 [$la_agent] shell write" has_in "$(la_ctx "$la_agent")" 'Never write a file from the shell (redirection, `tee`, `sed -i`)'
    pk "LA3 [$la_agent] inline" has "$(la_file "$la_agent")" 'Never run an inline program: no `python3 -`/`-c`, `node -e` or heredoc program'
    pk "LA3 [$la_agent] English" has_in "$(la_ctx "$la_agent")" 'Write in English'
done
la_text="$(la_ctx github)"
pk 'LA3 [github] shell write' has_in "$la_text" 'Never write a project file from the shell; the one redirection allowed is the scratchpad file of `Clean up`'
pk 'LA3 [github] inline' has_in "$la_text" 'No inline program: no `python3 -`/`-c`, `node -e` or heredoc program'
pk 'LA3 [github] redirection kept' has "$G_SHOTS" '> <scratchpad>/pr-<n>-body.md'
pk 'LA3 [github] redirection located' has_in "$la_text" '`Clean up` (`.claude/guides/github/pr-screenshots.md`)'
pk 'LA3 [github] kit script alone' has_in "$la_text" 'runs first and alone in its Bash call'
pk 'LA3 [e2e-tester]' has "$(la_file e2e-tester)" 'with Write/Edit only, never from the shell (`python3 -`/`-c`, `node -e`,'
pk 'LA3 [story-writer] no Bash' la_no_bash "$(la_file story-writer)"
for la_agent in verifier plan-critic reviewer; do
    la_text="$(la_ctx "$la_agent")"
    for la_needle in 01-stack 02-architecture 03-conventions 04-state 05-testing 06-database 07-backend 08-feedback; do
        pk "LA4 [$la_agent] $la_needle" has_in "$la_text" "\`$la_needle.md\`"
    done
    pk "LA4 [$la_agent] paths exist" la_rules_exist "$la_text"
    pk "LA4 [$la_agent] non-negotiables" has_in "$la_text" '`CLAUDE.md`, section "Non-negotiables"'
done
pk 'LA4 [heading in CLAUDE.md]' grep -qx '## Non-negotiables' "$ROOT/CLAUDE.md"
pk 'LA4 [reviewer] 00-project' has_in "$(la_ctx reviewer)" '| the command to run a suite or a gate, an import alias | `00-project.md` (it wins over a command a checklist gives) |'
pk 'LA4 [plan-critic] brief' has_in "$(la_ctx plan-critic)" '`docs/product/brief.md`'
for la_agent in github e2e-tester story-writer; do
    pk "LA5 [$la_agent]" has_in "$(la_ctx "$la_agent")" '`.claude/rules/03-conventions.md`'
done
pk 'LA5 [e2e-tester] no sleep' has_in "$(la_ctx e2e-tester)" 'Never sleep or poll for a server or a build'
for la_agent in reviewer verifier plan-critic; do
    la_path="$ROOT/.claude/overlays/agents/$la_agent.md"
    pk "LA7 [$la_agent] overlay" grep -qsF -- 'protects against a careless agent, not an adversary' "$la_path"
    pk "LA7 [$la_agent] not shipped" test ! -e "$ROOT/templates/overlays/agents/$la_agent.md"
done
la_fields verifier '## Verification batch' '### <finding, restated in one line>' '- refuted: true | false' '- evidence: path:line' \
    '- failure scenario:' '- confidence: high | medium | low' '- notes:'
la_fields plan-critic 'completeness:' 'quality:' '  score: <0-100>' '  missing:' '  findings:' '- id: F<n>' 'severity: Critical|Major|Minor' \
    'p1_class: a|b|c|d|null' 'kind: demonstrated|interpretation|vigilance' 'claim:' 'evidence:' 'failure_scenario:' 'closure:' \
    'status: new|fixed|not-fixed'
la_fields github '## Git' '- Tree:' '- Committed:' '- Merge:' '- Remote:' '- Local:' '- PR:' '- Notes:'
la_fields reviewer '## Review: <dimension group>' '### Prior findings (re-review only)' '- F<n> — fixed | not fixed' '### Critical' '### Major' \
    '### Minor' 'class: <class> · scenario: <entry, input, wrong result | none> · regression: yes|no' \
    'Closure: <observable closing state>' '### Verdict' 'PASS / FAIL'
la_fields e2e-tester '## E2E: <flow>' '- Spec:' '- Run:' '- Criteria proven:' '- Criteria NOT proven:' '- Findings:' '- Spec health:' '- Screenshots:'
la_fields story-critic '## Story review: <batch ids>' '### Critical' '### Major' '### Minor' '### Coverage matrix' '### Verdict' 'PASS / CONCERNS / FAIL'
la_fields story-writer '## Story batch' '- <id> — <path> — covers <FR/epic> — depends on <ids/nothing> — <n> AC' '- Overlap risks:' '- Flags:'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'ALC1-ALC7, LA1-LA8: failing, see above' >&2; exit 1; }

# NC1-NC5 (nextjs-ci): one bundle-secret pattern for VITE_ and NEXT_PUBLIC_, and the Next CI.
nc_core="$ROOT/templates/github/ci.yml"
nc_next="$ROOT/addons/nextjs/github/ci.yml"
NC_HIT1='const a = process.env.NEXT_PUBLIC_STRIPE_SECRET'
NC_HIT2='const b = process.env.NEXT_PUBLIC_DB_PASSWORD'
NC_HIT3='const e = import.meta.env.VITE_X_SECRET'
NC_CLEAN=$'const c = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY\nconst d = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY'
nc_step_body() {
    awk -v want="$2" '
        found == 0 && $0 ~ ("^[[:space:]]*- name: " want "$") { found = 1; next }
        found == 1 && /^[[:space:]]*- name: / { exit }
        found == 1 && /^[[:space:]]*run: \|[[:space:]]*$/ { found = 2; next }
        found == 2 {
            if ($0 ~ /^[[:space:]]*$/) { print ""; next }
            match($0, /^ */)
            if (ind == "") ind = RLENGTH
            if (RLENGTH < ind) exit
            print substr($0, ind + 1)
        }
    ' "$1"
}
nc_fixture() {
    local d
    d="$(mktemp -d)"
    mkdir -p "$d/src"
    printf '%s\n' "$1" >"$d/src/a.ts"
    printf '%s' "$d"
}
nc_ship_scan="$(sed -n '/^# Bundle secrets/,$p' <<<"$kp_fence")"
nc_run_ship() {
    local d out
    d="$(nc_fixture "$1")"
    out="$(cd "$d" && bash -c "$nc_ship_scan" 2>&1 || true)"
    rm -r "$d"
    printf '%s' "$out"
}
nc_run_ci() {
    local body d out rc
    body="$(nc_step_body "$1" 'Bundle secrets')"
    d="$(nc_fixture "$2")"
    out="$(cd "$d" && bash -eo pipefail -c "$body" 2>&1)" && rc=0 || rc=$?
    rm -r "$d"
    printf 'rc:%s\n%s' "$rc" "$out"
}
nc_ci_case() {
    local id="$1" f="$2" r line
    [[ -f "$f" ]] || { echo "$id: missing $f" >&2; exit 1; }
    [[ -n "$(nc_step_body "$f" 'Bundle secrets')" ]] || { echo "$id: no Bundle secrets run body in $f" >&2; exit 1; }
    for line in "$NC_HIT1" "$NC_HIT2" "$NC_HIT3"; do
        r="$(nc_run_ci "$f" "$line")"
        [[ "$(head -n 1 <<<"$r")" == 'rc:1' ]] && grep -Fq '::error::' <<<"$r" && grep -Fq 'src/a.ts' <<<"$r" \
            || { echo "$id: $f did not fail on: $line ($r)" >&2; exit 1; }
    done
    r="$(nc_run_ci "$f" "$NC_CLEAN")"
    [[ "$r" == 'rc:0' ]] || { echo "$id: $f failed on public keys only: $r" >&2; exit 1; }
}
# NC1 the ship fence reports NEXT_PUBLIC_ secrets (SECRET and PASSWORD) and VITE_ ones, never the public keys.
for nc_line in "$NC_HIT1" "$NC_HIT2" "$NC_HIT3"; do
    grep -Fq 'src/a.ts' <<<"$(nc_run_ship "$nc_line")" || { echo "NC1: ship scan missed: $nc_line" >&2; exit 1; }
done
[[ -z "$(nc_run_ship "$NC_CLEAN")" ]] || { echo 'NC1: ship scan reported a public-by-design key' >&2; exit 1; }
# NC2 the core ci.yml Bundle secrets step, run as `shell: bash` runs it, on the same fixtures.
nc_ci_case NC2 "$nc_core"
# NC3 the addon ci.yml Bundle secrets step, the same fixtures.
nc_ci_case NC3 "$nc_next"
# NC4 one pattern and one exclusion, byte-identical in ship.md and both ci.yml.
nc_pat() { grep -oE "grep -rnE '[^']+'" "$1" | head -n 1; }
nc_excl() { grep -oE "grep -vE '[^']+'" "$1" | head -n 1; }
[[ "$(nc_pat "$kp_ship")" == "grep -rnE '(VITE|NEXT_PUBLIC)_[A-Z0-9_]*(SECRET|PRIVATE|SERVICE_ROLE|PASSWORD|TOKEN|_KEY)'" ]] \
    || { echo "NC4: ship.md pattern is not the shared one: $(nc_pat "$kp_ship")" >&2; exit 1; }
for nc_f in "$nc_core" "$nc_next"; do
    [[ "$(nc_pat "$nc_f")" == "$(nc_pat "$kp_ship")" && "$(nc_excl "$nc_f")" == "$(nc_excl "$kp_ship")" ]] \
        || { echo "NC4: $nc_f scan differs from ship.md" >&2; exit 1; }
done
# NC5 the Next CI: same names, the six gate scripts, no next lint, no upload, names next build and eslint.
grep -Eq '^name: CI$' "$nc_next" && grep -Eq '^    name: Gates$' "$nc_next" \
    || { echo 'NC5: addon ci.yml lacks name: CI or job name: Gates' >&2; exit 1; }
for nc_run in 'pnpm typecheck' 'pnpm lint' 'pnpm test:run' 'pnpm test:coverage' \
    'pnpm audit --prod --audit-level=high' 'pnpm build'; do
    nc_flat="$(sed 's/^[[:space:]]*//' "$nc_next")" && grep -Fxq "run: $nc_run" <<<"$nc_flat" || { echo "NC5: addon ci.yml lacks run: $nc_run" >&2; exit 1; }
done
if grep -Eq '^[[:space:]]*run:.*next lint' "$nc_next"; then echo 'NC5: addon ci.yml runs next lint' >&2; exit 1; fi
if grep -Fq 'upload-artifact' "$nc_next"; then echo 'NC5: addon ci.yml uploads a build artifact' >&2; exit 1; fi
grep -Fq 'next build' "$nc_next" && grep -Fq 'eslint' "$nc_next" \
    || { echo 'NC5: addon ci.yml does not name next build and eslint' >&2; exit 1; }
# NC6 the exclusion is anchored: a secret whose name merely contains PUBLIC_KEYCLOAK is still reported, public keys stay clean.
NC6_HIT='const k = process.env.NEXT_PUBLIC_KEYCLOAK_CLIENT_SECRET'
NC6_CLEAN=$'const a = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY\nconst b = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY\nconst c = import.meta.env.VITE_SUPABASE_ANON_KEY'
grep -Fq 'src/a.ts' <<<"$(nc_run_ship "$NC6_HIT")" || { echo 'NC6: ship scan dropped NEXT_PUBLIC_KEYCLOAK_CLIENT_SECRET' >&2; exit 1; }
[[ -z "$(nc_run_ship "$NC6_CLEAN")" ]] || { echo 'NC6: ship scan reported a public key' >&2; exit 1; }
for nc_f in "$nc_core" "$nc_next"; do
    nc6_r="$(nc_run_ci "$nc_f" "$NC6_HIT")"
    [[ "$(head -n 1 <<<"$nc6_r")" == 'rc:1' ]] && grep -Fq '::error::' <<<"$nc6_r" \
        || { echo "NC6: $nc_f did not fail on NEXT_PUBLIC_KEYCLOAK_CLIENT_SECRET ($nc6_r)" >&2; exit 1; }
    [[ "$(nc_run_ci "$nc_f" "$NC6_CLEAN")" == 'rc:0' ]] || { echo "NC6: $nc_f failed on public keys" >&2; exit 1; }
done
[[ "$(nc_excl "$kp_ship")" == "grep -vE '(ANON|PUBLIC|PUBLISHABLE)_KEY([^A-Z0-9_]|\$)'" ]] \
    || { echo "NC6: ship.md exclusion is not the anchored one: $(nc_excl "$kp_ship")" >&2; exit 1; }

# TS1 test-speed: EXECUTE runs the suites the diff touches; the full set runs once, at ship.
ts_rule='run only the suites the diff touches — the full set runs once, at ship'
for ts_f in "$PLAN" "$ORCHESTRATE"; do
    ts_sec="$(sed -n '/^5\. Tests/,/^6\. /p' "$ts_f" | tr -s ' \n' ' ')" && grep -Fq "$ts_rule" <<<"$ts_sec" \
        || { echo "TS1: $ts_f line 5. Tests lacks: $ts_rule" >&2; exit 1; }
    if ts_sec="$(sed -n '/^5\. Tests/,/^6\. /p' "$ts_f")" && grep -Eiq 'run (the )?(whole|full|entire) (set|suite)' <<<"$ts_sec"; then
        echo "TS1: $ts_f tells EXECUTE to run the full set" >&2; exit 1
    fi
done
# TS2 the kit ship runs the lint gate and every suite; the runner and its suite are kit-only allows.
ts_overlay="$(sed -n '/^## extra-gates$/,/^## [a-z]/p' "$ROOT/.claude/overlays/commands/loop/ship.md")"
for ts_gate in '.claude/scripts/kit-lint.sh' '.claude/scripts/kit-suites.sh'; do
    grep -Fxq "$ts_gate" <<<"$ts_overlay" || { echo "TS2: overlay extra-gates lacks $ts_gate" >&2; exit 1; }
done
ts_retired="$(sed -n "/^RETIRED_ALLOWS='/,/]'\$/p" "$ROOT/install.sh" | sed "s/^RETIRED_ALLOWS='//; s/'\$//")"
for ts_form in 'Bash(.claude/scripts/kit-suites.sh)' 'Bash(.claude/scripts/kit-suites.sh *)' \
    'Bash(bash .claude/hooks/test-kit-suites.sh)' 'Bash(bash .claude/hooks/test-kit-suites.sh *)'; do
    jq -e --arg a "$ts_form" '.permissions.allow | index($a)' "$SETTINGS" >/dev/null \
        || { echo "TS2: settings.json does not allow $ts_form" >&2; exit 1; }
    jq -en --argjson r "$ts_retired" --arg a "$ts_form" '$r | index($a)' >/dev/null \
        || { echo "TS2: install.sh RETIRED_ALLOWS lacks $ts_form" >&2; exit 1; }
    if jq -en --argjson kit "$HP_KIT" --arg a "$ts_form" '$kit | index($a)' >/dev/null; then
        echo "TS2: target prompt allows hold $ts_form" >&2; exit 1
    fi
done
# TS3 ship's vitest decision runs Vitest once: test:coverage only for a run-once coverage script.
ts_block="$(sed -n "/^if jq -e '(.scripts\[\"test:coverage\"\]/,/^fi\$/p" "$SHIP")"
[[ -n "$ts_block" ]] || { echo 'TS3: ship.md has no vitest decision block' >&2; exit 1; }
ts_tmp="$(mktemp -d)"
mkdir -p "$ts_tmp/bin"
printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >>"$TS_LOG"\n' >"$ts_tmp/bin/pnpm"
chmod 755 "$ts_tmp/bin/pnpm"
ts_vitest() {
    local dir="$ts_tmp/$1"
    mkdir -p "$dir"
    [[ -z "$2" ]] || printf '%s\n' "$2" >"$dir/package.json"
    : >"$dir/log"
    (cd "$dir" && TS_LOG="$dir/log" PATH="$ts_tmp/bin:$PATH" bash -c "$ts_block") >/dev/null 2>&1
    cat "$dir/log"
}
[[ "$(ts_vitest a '{"scripts":{"test:run":"vitest run","test:coverage":"vitest run --coverage"}}')" == 'test:coverage' ]] \
    || { echo 'TS3a: a run-once coverage script did not run test:coverage alone' >&2; exit 1; }
[[ "$(ts_vitest b '{"scripts":{"test:run":"vitest run"}}')" == 'test:run' ]] \
    || { echo 'TS3b: no test:coverage script did not run test:run alone' >&2; exit 1; }
[[ "$(ts_vitest c '{"scripts":{"test:run":"vitest run","test:coverage":"vitest --coverage"}}')" == 'test:run' ]] \
    || { echo 'TS3c: a watch-shaped test:coverage did not fall back to test:run' >&2; exit 1; }
[[ "$(ts_vitest d '')" == 'test:run' ]] \
    || { echo 'TS3d: no package.json did not run test:run alone' >&2; exit 1; }
# TS3e-TS3p (trial-false-signals) a root test:coverage that relays to a workspace package runs when its
# target is run-once with coverage. ts_relay <id> <root test:coverage> <target test:coverage> <want> [package
# name] [package folder]: ship.md's sequence in a fixture monorepo that holds the relay script: the script
# alone, and on exit 0 `pnpm test:coverage`, else the block.
ts_relay() {
    local id="$1" dir="$ts_tmp/$1" want="$4" name="${5:-frontend}" folder="${6:-frontend}" got
    mkdir -p "$dir/$folder" "$dir/.claude/scripts"
    [[ ! -f "$ROOT/.claude/scripts/coverage-relay.sh" ]] \
        || cp "$ROOT/.claude/scripts/coverage-relay.sh" "$dir/.claude/scripts/"
    jq -n --arg s "$2" '{scripts: {"test:run": "pnpm --filter frontend test:run", "test:coverage": $s}}' >"$dir/package.json"
    jq -n --arg n "$name" --arg s "$3" '{name: $n, scripts: {"test:run": "vitest run", "test:coverage": $s}}' \
        >"$dir/$folder/package.json"
    [[ -z "${TS_EXTRA:-}" ]] || { mkdir -p "$dir/$TS_EXTRA" && cp "$dir/$folder/package.json" "$dir/$TS_EXTRA/"; }
    : >"$dir/log"
    if (cd "$dir" && .claude/scripts/coverage-relay.sh) >"$dir/out" 2>&1; then
        (cd "$dir" && TS_LOG="$dir/log" PATH="$ts_tmp/bin:$PATH" pnpm test:coverage) >>"$dir/out" 2>&1
    else
        (cd "$dir" && TS_LOG="$dir/log" PATH="$ts_tmp/bin:$PATH" bash -c "$ts_block") >>"$dir/out" 2>&1
    fi
    got="$(<"$dir/log")"
    [[ "$got" == "$want" ]] || { echo "TS3 $id: expected '$want', ran '$got'" >&2; TS3_FAIL=1; }
}
TS3_FAIL=0
ts_cov='vitest run --coverage'
ts_relay e 'pnpm --filter frontend test:coverage' "$ts_cov" test:coverage
grep -Fq 'coverage relay: frontend' "$ts_tmp/e/out" || { echo 'TS3 e: the relay is not named' >&2; TS3_FAIL=1; }
ts_relay f1 'pnpm -F frontend test:coverage' "$ts_cov" test:coverage
ts_relay f2 'pnpm --filter=frontend run test:coverage' "$ts_cov" test:coverage
ts_relay f3 'pnpm --dir apps/web test:coverage' "$ts_cov" test:coverage web apps/web
ts_relay f4 'pnpm -C apps/web run test:coverage' "$ts_cov" test:coverage web apps/web
ts_relay f5 'pnpm --filter ./apps/web test:coverage' "$ts_cov" test:coverage web apps/web
ts_relay f6 'pnpm --filter @acme/web test:coverage' "$ts_cov" test:coverage @acme/web apps/web
ts_relay g 'pnpm --filter frontend test:coverage' 'vitest --coverage' test:run
grep -Fq 'no coverage: ' "$ts_tmp/g/out" || { echo 'TS3 g: the reason of the fallback is not printed' >&2; TS3_FAIL=1; }
ts_relay h 'pnpm --filter frontend test:coverage' 'vitest run' test:run
ts_relay i1 'pnpm --filter other test:coverage' "$ts_cov" test:run
ts_relay i2 'pnpm --filter frontend test:cov' "$ts_cov" test:run
TS_EXTRA=copy ts_relay j 'pnpm --filter frontend test:coverage' "$ts_cov" test:run
ts_relay k1 'pnpm --filter "./packages/*" test:coverage' "$ts_cov" test:run frontend packages/web
ts_relay k2 'pnpm --filter frontend... test:coverage' "$ts_cov" test:run
ts_relay l 'pnpm --filter frontend test:coverage && echo done' "$ts_cov" test:run
ts_relay m 'pnpm --filter frontend test:coverage' 'pnpm --dir ../other test:coverage' test:run
ts_relay n 'pnpm --filter frontend test:coverage' "$ts_cov" test:run frontend node_modules/frontend
mkdir -p "$ts_tmp/other"
printf '%s\n' '{"name":"other","scripts":{"test:coverage":"vitest run --coverage"}}' >"$ts_tmp/other/package.json"
ts_relay o 'pnpm --dir ../other test:coverage' "$ts_cov" test:run
ts_relay p 'pnpm --filter frontend test:coverage' 'vitest run --coverage --watch' test:run
# TS3q every command ship.md prescribes for the vitest step passes the shell guard at the project root; the
# control, the script inside an `if`, is denied.
ts_guard() {
    jq -n --arg c "$1" --arg d "$ROOT" \
        '{hook_event_name: "PreToolUse", tool_name: "Bash", tool_input: {command: $c}, cwd: $d}' \
        | CLAUDE_PROJECT_DIR="$ROOT" CWK_HOOK_TIMING=0 CWK_HEALTH_LOG=0 "$ROOT/.claude/hooks/prevent-destructive-commands.sh" 2>/dev/null \
        | jq -r '.hookSpecificOutput.permissionDecision // empty'
}
ts_script="$(grep -oE '`\.claude/scripts/coverage-relay\.sh[^`]*`' "$SHIP" | tr -d '`' | sort -u || true)"
[[ -n "$ts_script" ]] || { echo 'TS3 q: ship.md writes no command for the relay script' >&2; TS3_FAIL=1; }
[[ "$(ts_guard "$ts_block")" != deny ]] || { echo 'TS3 q: the guard denies the vitest block' >&2; TS3_FAIL=1; }
[[ -z "$ts_script" || "$(ts_guard "$ts_script")" != deny ]] \
    || { echo "TS3 q: the guard denies: $ts_script" >&2; TS3_FAIL=1; }
[[ "$(ts_guard 'if true; then .claude/scripts/coverage-relay.sh; fi')" == deny ]] \
    || { echo 'TS3 q: control, the script inside an if is not denied' >&2; TS3_FAIL=1; }
# TS3r a copy of the package under an open worktree is not a second package.
TS_EXTRA=.claude/worktrees/x/frontend ts_relay r 'pnpm --filter frontend test:coverage' "$ts_cov" test:coverage
# TS3s a root script that runs coverage itself is no relay, and is never reported as having no coverage.
ts_relay s "$ts_cov" "$ts_cov" test:coverage
grep -Fq 'no relay: ' "$ts_tmp/s/out" && ! grep -Fq 'no coverage' "$ts_tmp/s/out" \
    || { echo "TS3 s: a root coverage run is misreported: $(head -n1 "$ts_tmp/s/out")" >&2; TS3_FAIL=1; }
[[ "$TS3_FAIL" -eq 0 ]] || { echo 'TS3e-TS3s: failing, see above' >&2; exit 1; }
rm -r "$ts_tmp"
# TS4 kit-ci.yml: lint, suites, test-hooks.sh in matrix shards, and one aggregate check `kit`.
ts_job() { awk -v j="  $1:" '$0 == j {on=1; next} on && /^  [a-z][a-z0-9_-]*:$/ {exit} on' "$K2_CI"; }
for ts_j in lint suites hooks kit; do
    [[ -n "$(ts_job "$ts_j")" ]] || { echo "TS4: kit-ci.yml has no job $ts_j" >&2; exit 1; }
done
ts_hooks="$(ts_job hooks)"
grep -Eq '^[[:space:]]+fail-fast: false$' <<<"$ts_hooks" || { echo 'TS4: hooks matrix is fail-fast' >&2; exit 1; }
ts_shards="$(sed -nE 's/^[[:space:]]+shard: \[([0-9, ]+)\]$/\1/p' <<<"$ts_hooks")"
ts_n="$(tr ',' '\n' <<<"$ts_shards" | grep -c '[0-9]')"
[[ "$(tr -d ' ' <<<"$ts_shards")" == "$(seq -s, 1 "$ts_n")" && "$ts_n" -ge 2 ]] \
    || { echo "TS4: hooks matrix shard list is not 1..N: [$ts_shards]" >&2; exit 1; }
grep -Fq "run: .claude/hooks/test-hooks.sh --shard \"\${{ matrix.shard }}/$ts_n\"" <<<"$ts_hooks" \
    || { echo "TS4: hooks job does not run test-hooks.sh --shard <shard>/$ts_n" >&2; exit 1; }
ts_kit="$(ts_job kit)"
grep -Eq '^[[:space:]]+needs: \[lint, suites, hooks\]$' <<<"$ts_kit" || { echo 'TS4: kit does not need lint, suites, hooks' >&2; exit 1; }
grep -Eq '^[[:space:]]+if: always\(\)$' <<<"$ts_kit" || { echo 'TS4: kit is not if: always()' >&2; exit 1; }
for ts_need in needs.lint.result needs.suites.result needs.hooks.result; do
    grep -Fq "$ts_need" <<<"$ts_kit" || { echo "TS4: kit does not read $ts_need" >&2; exit 1; }
done
grep -Fq '= success' <<<"$ts_kit" || { echo 'TS4: kit does not compare the results to success' >&2; exit 1; }
for ts_j in lint suites hooks; do
    grep -Fq 'apt-get install -y jq' <<<"$(ts_job "$ts_j")" || { echo "TS4: job $ts_j does not install jq" >&2; exit 1; }
done
# TS5 a new kit suite cannot be forgotten in CI: each test-*.sh but test-hooks.sh has its run step.
for ts_s in "$ROOT"/.claude/hooks/test-*.sh; do
    ts_b="${ts_s##*/}"
    [[ "$ts_b" == test-hooks.sh ]] && continue
    grep -Eq "^[[:space:]]+run: \\.claude/hooks/${ts_b//./\\.}\$" "$K2_CI" \
        || { echo "TS5: kit-ci.yml has no run step for $ts_b" >&2; exit 1; }
done
# TS6 pass B: the full set starts at review, restarts after a fix batch, is reused or run at ship.
ts_flat() { tr -s ' \n' ' ' <"$1"; }
ts_slot='**Project slot `background-full-set`**'
ts_slot="$ts_slot — \`## background-full-set\` in \`.claude/overlays/commands/loop/ship.md\`"
grep -Fq "$ts_slot" "$SHIP" || { echo 'TS6: ship.md has no background-full-set slot line' >&2; exit 1; }
for ts_need in 'holds exactly one command' 'python3 .claude/hooks/kit-fullset.py gate -- <command>' \
    'kit-fullset: reused (<fingerprint>)' 'kit-fullset: ran (<reason>)' \
    "A reused green records \`pass\` on that gate's attempts key"; do
    ts_out="$(ts_flat "$SHIP")" && grep -Fq "$ts_need" <<<"$ts_out" || { echo "TS6: ship.md lacks: $ts_need" >&2; exit 1; }
done
ts_gates="$(grep -E '^- Gates:' "$SHIP")" && grep -Fq 'reused (<fingerprint>) | ran (<reason>)' <<<"$ts_gates" \
    || { echo 'TS6: ship.md Gates: line does not say reused or ran' >&2; exit 1; }
ts_review="$ROOT/.claude/commands/loop/review.md"
ts_pre="$(sed -n '1,/^### Stage 1 /p' "$ts_review" | tr -s ' \n' ' ')"
for ts_need in 'background-full-set' 'python3 .claude/hooks/kit-fullset.py run -- <command>' 'run_in_background'; do
    grep -Fq "$ts_need" <<<"$ts_pre" || { echo "TS6: review.md lacks before stage 1: $ts_need" >&2; exit 1; }
done
ts_p5="$(sed -n '/^## Phase 5/,/^## Phase 6/p' "$ORCHESTRATE" | tr -s ' \n' ' ')"
for ts_need in 'background-full-set' 'python3 .claude/hooks/kit-fullset.py run -- <command>' 'Once the batch has landed'; do
    grep -Fq "$ts_need" <<<"$ts_p5" || { echo "TS6: orchestrate.md Phase 5 lacks: $ts_need" >&2; exit 1; }
done
ts_bg="$(sed -n '/^## background-full-set$/,/^## [a-z]/p' "$ROOT/.claude/overlays/commands/loop/ship.md")"
grep -Fxq '.claude/scripts/kit-suites.sh' <<<"$ts_bg" || { echo 'TS6: kit overlay background-full-set lacks kit-suites.sh' >&2; exit 1; }
ts_tpl="$(sed -n '/^## background-full-set$/,/^## [a-z]/p' "$ROOT/templates/overlays/commands/loop/ship.md" \
    | tr -s ' \n' ' ')" && grep -Fq 'exactly one command' <<<"$ts_tpl" \
    || { echo 'TS6: template overlay background-full-set lacks the exactly one command note' >&2; exit 1; }
# TS7 the background full set's allows are kit-only, and its record is never versioned.
for ts_form in 'Bash(python3 .claude/hooks/kit-fullset.py fingerprint)' \
    'Bash(python3 .claude/hooks/kit-fullset.py run -- .claude/scripts/kit-suites.sh)' \
    'Bash(python3 .claude/hooks/kit-fullset.py gate -- .claude/scripts/kit-suites.sh)' \
    'Bash(bash .claude/hooks/test-fullset.sh)' 'Bash(bash .claude/hooks/test-fullset.sh *)'; do
    jq -e --arg a "$ts_form" '.permissions.allow | index($a)' "$SETTINGS" >/dev/null \
        || { echo "TS7: settings.json does not allow $ts_form" >&2; exit 1; }
    jq -en --argjson r "$ts_retired" --arg a "$ts_form" '$r | index($a)' >/dev/null \
        || { echo "TS7: install.sh RETIRED_ALLOWS lacks $ts_form" >&2; exit 1; }
    if jq -en --argjson kit "$HP_KIT" --arg a "$ts_form" '$kit | index($a)' >/dev/null; then
        echo "TS7: target prompt allows hold $ts_form" >&2; exit 1
    fi
done
if jq -e '.permissions.allow | map(select(startswith("Bash(python3 .claude/hooks/kit-fullset.py") and endswith("*)"))) | length > 0' "$SETTINGS" >/dev/null; then
    echo 'TS7: settings.json holds a kit-fullset.py wildcard allow' >&2; exit 1
fi
if jq -en --argjson r "$ts_retired" '$r | map(select(startswith("Bash(python3 .claude/hooks/kit-fullset.py") and endswith("*)"))) | length > 0' >/dev/null; then
    echo 'TS7: install.sh RETIRED_ALLOWS holds a kit-fullset.py wildcard allow' >&2; exit 1
fi
for ts_ign in .claude/.fullset-record.json .claude/.fullset-record.lock; do
    grep -Fxq "$ts_ign" "$ROOT/.gitignore" || { echo "TS7: .gitignore does not ignore $ts_ign" >&2; exit 1; }
done

# SB1-SB12 (supabase-webhook-security): the Supabase skills refuse unauthenticated calls, lose or
# repeat no event silently, and describe each subject once. Every failing id is reported.
sb_dir="$ROOT/addons/supabase"
sb_hook="$sb_dir/skills/patterns/edge-function-webhooks.md"
sb_cron="$sb_dir/skills/patterns/edge-function-cron.md"
sb_auth="$sb_dir/skills/patterns/edge-function-auth.md"
sb_edge="$sb_dir/skills/patterns/edge-function.md"
sb_tests="$sb_dir/skills/patterns/edge-function-tests.md"
sb_store="$sb_dir/skills/patterns/storage.md"
sb_mig="$sb_dir/skills/templates/migration.md"
sb_absent() { ! grep -rqiE --include='*.md' -- "$1" "$sb_dir"; }
sb_sec() { section "$1" "$2" "$3" || true; }
sb_sql() { tr -s ' \n' '  ' <"$1"; }

sb_fn() { awk -v s="$2" -v e="$3" '!on && index($0, s) { on = 1 } on { print } on && $0 == e { exit }' "$1" | tr -s ' \n' '  '; }
sb_prose_absent() { # <regex>, over each file's prose with its wrapped lines joined
    local f
    while IFS= read -r f; do
        if grep -qiE -- "$1" <<<"$(awk '/^```/ { code = !code; next } !code' "$f" | tr -s ' \n' '  ')"; then return 1; fi
    done < <(find "$sb_dir" -name '*.md')
}

# SB1 a missing secret refuses, with an error log.
pk 'SB1 bootstrap' sb_absent 'bootstrap'
for sb_re in '(not set|unset|missing|absent)[^.]{0,40}ok: ?true' 'ok: ?true[^.]{0,40}(not set|unset|missing|absent)'; do
    pk "SB1 not set accepted $sb_re" sb_absent "$sb_re"
    pk "SB1 not set accepted in prose $sb_re" sb_prose_absent "$sb_re"
done
for sb_h in verifyProviderSignature:PROVIDER_WEBHOOK_SECRET verifyGithubSignature:GITHUB_WEBHOOK_SECRET \
    verifySlackSignature:SLACK_SIGNING_SECRET; do
    sb_body="$(sb_fn "$sb_hook" "export async function ${sb_h%:*}(" '}')"
    pk "SB1 ${sb_h%:*} unset refused" has_in "$sb_body" \
        "readSecret(\"${sb_h#*:}\"); if (!secret) return { ok: false, reason: \"unconfigured\" };"
    pk "SB1 ${sb_h%:*} no accept of its own" lacks_in "$sb_body" 'ok: true'
done
sb_body="$(sb_fn "$sb_hook" 'function readSecret(' '}')"
pk 'SB1 readSecret value only' has_in "$sb_body" 'const value = Deno.env.get(name); if (value) return value; secureLogger.error('
pk 'SB1 readSecret null' has_in "$sb_body" 'return null; }'
sb_body="$(sb_fn "$sb_hook" 'if (!apiKey || !secret) {' '  }')"
sb_one_return() { [[ "$(grep -o 'return' <<<"$1" | wc -l)" -eq 1 ]]; }
pk 'SB1 Stripe secret read' has "$sb_hook" 'const secret = Deno.env.get("STRIPE_WEBHOOK_SECRET");'
pk 'SB1 Stripe unset refused' has_in "$sb_body" 'return signatureFailure("unconfigured", "stripe-webhook"); }'
pk 'SB1 Stripe one way out' sb_one_return "$sb_body"
pk 'SB1 asserted secret' sb_absent '(WEBHOOK|SIGNING)_SECRET"\)!'
sb_generic="$(sb_sec "$sb_hook" '### Signature helpers' '## Claim flow')"
for n in '"unconfigured"' 'secureLogger.error' 'PROVIDER_WEBHOOK_SECRET' \
    'if (reason === "unconfigured") return createErrorResponse("Webhook not configured", 500);'; do
    pk "SB1 $n" has_in "$sb_generic" "$n"
done

# SB2 the scheduler variant takes the token only.
sb_claim_refused() { # <file>: every sentence naming the role claim refuses it
    local s
    while IFS= read -r s || [[ -n "$s" ]]; do
        grep -qE "role[\`\"']? ?(=+|:) ?[\`\"']?service_role" <<<"$s" || continue
        grep -qE 'is \*\*refused\*\*|is not the second format|is \*\*not\*\* proof' <<<"$s" || return 1
    done < <(sb_sql "$1" | sed 's/\. /\n/g')
}
for sb_f in "$sb_cron" "$sb_auth" "$sb_edge" "$sb_hook"; do
    pk "SB2 claim offered ${sb_f##*/}" sb_claim_refused "$sb_f"
done
for sb_claim in 'role = service_role' 'role: service_role'; do
    if sb_claim_refused <(sed "s/(token only, unset = refused)/(token or \`$sb_claim\` claim)/" "$sb_cron"); then echo "SB2: $sb_claim passes in the cron checklist" >&2; PK_FAIL=1; fi
    if sb_claim_refused <(sed "s/(internal)\$/(internal, or \`$sb_claim\` claim)/" "$sb_auth"); then echo "SB2: $sb_claim passes in the auth checklist" >&2; PK_FAIL=1; fi
done
sb_sched="$(sb_sec "$sb_cron" '## Scheduler token variant' '## pg_cron configuration')"
for n in 'authenticateScheduler' 'verify_jwt = false' 'secureLogger.error'; do pk "SB2 section $n" has_in "$sb_sched" "$n"; done
sb_code="$(awk '/^```/ { code = !code; next } code' <<<"$sb_sched")"
pk 'SB2 scheduler code found' has_in "$sb_code" 'export async function authenticateScheduler('
for n in 'service_role' 'trustRoleClaim' 'authenticateServiceRole'; do pk "SB2 scheduler code $n" lacks_in "$sb_code" "$n"; done
sb_check="$(sed -n '/^## Checklist/,$p' "$sb_cron")"
for n in 'authenticateScheduler' 'verify_jwt = false' 'verify_jwt = true'; do pk "SB2 checklist $n" has_in "$sb_check" "$n"; done

# SB3 one atomic claim, a busy event answers 503, a failure is not acked.
sb_claim="$(sb_sec "$sb_hook" '## Claim flow' '## Queue-first flow')"
for n in 'FUNCTION public.claim_webhook_event' 'ON CONFLICT (provider, id) DO UPDATE' 'claimed_at < now() - p_lease' \
    'REVOKE EXECUTE ON FUNCTION public.claim_webhook_event' '503' 'idempotent'; do
    pk "SB3 $n" has_in "$sb_claim" "$n"
done
sb_body="$(sb_fn "$sb_hook" 'export async function handleOnce(' '}')"
pk 'SB3 handleOnce answers 503 while processing' grep -Eq \
    'if \(result\.outcome === "processing"\) \{ return createErrorResponse\("[^"]*", 503\); \}' <<<"$sb_body"
pk 'SB3 validateTimestamp' sb_absent 'validateTimestamp'
pk 'SB3 isEventProcessed' sb_absent 'isEventProcessed'
pk 'SB3 ack 200 on error' sb_absent 'ack 200( even)? on internal error|Ack 200: absorb'

# SB4 the queue is unique, bounded, and mandatory for the providers that stop retrying early.
sb_queue="$(sb_sec "$sb_hook" '## Queue-first flow' '## Secrets and deployment')"
for n in 'UNIQUE (provider, event_id)' 'attempts < q.max_attempts' 'FOR UPDATE SKIP LOCKED' 'onConflict: "provider,event_id"' 'failed_at'; do
    pk "SB4 $n" has_in "$sb_queue" "$n"
done
sb_flow="$(sb_sec "$sb_hook" '## Which flow' '### Signature helpers')"
sb_row() { grep -E "^\| $1 \|" <<<"$sb_flow" | grep -F 'queue first' >/dev/null; }
pk 'SB4 GitHub row' sb_row GitHub
pk 'SB4 Slack row' sb_row Slack

# SB5 Slack signs its timestamp with the body.
pk 'SB5 base string' has_in "$sb_generic" '`v0:${timestamp}:${rawBody}`'
pk 'SB5 plain HMAC row' sb_absent '^\| Slack \| `x-slack-signature` \|[^|]*HMAC[^|]*\|$'
pk 'SB5 plain helper row' sb_absent '^\| Slack \| `x-slack-signature` \| `verifyHmac`'

# SB6 the email batch is bounded and claims before it sends.
sb_batch="$(sb_sec "$sb_cron" '## Batch processing' '## Avoiding parallel executions')"
pk 'SB6 unbounded loop' sb_absent 'while \(true\)'
pk 'SB6 claim before send' in_order "$sb_batch" 'MAX_BATCHES' 'status: "sending"' 'claimed_at' '.eq("status", "pending")' 'await sendEmail('

# SB7 deleting a file needs its policy, and deleting nothing is a failure.
pk 'SB7 policy' grep -Eq 'ON storage\.objects FOR DELETE' "$sb_store"
pk 'SB7 empty result' has_in "$(sb_sec "$sb_store" '## Deleting' '## Checklist')" 'data.length === 0'

# SB8 a table is granted verb by verb; anon gets nothing.
sb_granted() { # <file> <table>
    grep -Eq "GRANT [A-Z, ]+ ON (TABLE )?public\.$2 TO service_role;" <<<"$(sb_sql "$1")"
}
sb_tables=0
while IFS=: read -r sb_f sb_t; do
    sb_tables=$((sb_tables + 1))
    pk "SB8 $sb_t in ${sb_f##*/}" sb_granted "$sb_f" "$sb_t"
done < <(grep -roE --include='*.md' 'CREATE TABLE (IF NOT EXISTS )?public\.[a-z_]+' "$sb_dir/skills" | sed -E 's/:CREATE TABLE.*public\./:/' | sort -u)
pk 'SB8 tables found' test "$sb_tables" -ge 4
pk 'SB8 anon' sb_absent 'GRANT [A-Z, ]+ ON [^;]*TO [^;]*\banon\b'
pk 'SB8 authenticated verbs' grep -Fq 'GRANT SELECT, UPDATE, DELETE ON public.notifications TO authenticated;' "$sb_mig"
sb_one_grant() { [[ "$(grep -cE 'GRANT .* TO authenticated' "$sb_mig")" -eq 1 ]]; }
pk 'SB8 one authenticated grant' sb_one_grant
pk 'SB8 revoke' grep -Fq 'REVOKE ALL ON public.notifications FROM anon, authenticated;' "$sb_mig"

# SB9 the caller is authenticated before the body is read.
sb_dispatch="$(sb_sec "$sb_edge" 'async function dispatch(' '> **Sub-routers**')"
pk SB9 in_order "$sb_dispatch" 'authenticateServiceRole(c.req.raw)' 'c.req.json()' 'safeParse'

# SB10 the test examples can pass, and can fail.
pk 'SB10 import path' has "$sb_tests" 'await import("../app.ts")'
pk 'SB10 wrong import path' sb_absent 'await import\("\./app\.ts"\)'
pk 'SB10 auth stub' has "$sb_tests" 'stub(AuthService, "authenticateRequest"'
pk 'SB10 conditional 429' sb_absent 'if \(res\.status === 429\)'

# SB11 the merged files only point to their new home.
sb_redirect() { [[ "$(wc -l <"$sb_dir/skills/$1")" -le 12 ]] && grep -Fq "$2" "$sb_dir/skills/$1"; }
pk 'SB11 webhook.md' sb_redirect templates/webhook.md 'patterns/edge-function-webhooks.md'
pk 'SB11 api-tests.md' sb_redirect patterns/api-tests.md 'patterns/edge-function-tests.md'

# SB12 every symbol imported from _shared/ is exported there, or listed as not shipped.
sb_not_shipped="$(sed -n '/^## Not shipped/,$p' "$sb_dir/functions/README.md")"
sb_imports() { # <skills dir> -> one "path symbol" line per imported name
    find "$1" -name '*.md' -print0 | xargs -0 awk '
        /^import .*\{/ || /^import \{/ { buf = "" ; on = 1 }
        on { buf = buf " " $0 }
        on && /from "/ {
            on = 0
            if (buf !~ /_shared\//) next
            path = buf; sub(/.*_shared\//, "", path); sub(/".*/, "", path)
            names = buf; sub(/^[^{]*\{/, "", names); sub(/\}.*/, "", names)
            n = split(names, list, ",")
            for (i = 1; i <= n; i++) { gsub(/^ *(type )?| *$/, "", list[i]); if (list[i] != "") print path, list[i] }
        }' | sort -u
}
sb_documented() { # <skills dir> -> "path symbol": exports of a block headed by its path, and path rows of tables
    find "$1" -name '*.md' -print0 | xargs -0 awk '
        FNR == 1 { code = 0; path = "" }
        /^```/ { code = !code; first = code; path = ""; next }
        code && first { first = 0; if ($0 ~ /^\/\/ _shared\/[^ ]+\.ts/) { path = $2; sub(/^_shared\//, "", path) } }
        code && path != "" && /^export (async )?(function|const|class|type|interface) / {
            name = $0; sub(/^export (async )?(function|const|class|type|interface) /, "", name)
            sub(/[^A-Za-z0-9_].*/, "", name); print path, name
        }
        !code && /^\|/ && match($0, /`_shared\/[^`]+\.ts`/) {
            row = substr($0, RSTART + 9, RLENGTH - 10)
            n = split($0, cell, "`")
            for (i = 2; i <= n; i += 2) if (cell[i] ~ /^[A-Za-z_][A-Za-z0-9_]*($|\()/) {
                name = cell[i]; sub(/\(.*/, "", name); print row, name
            }
        }'
}
sb_doc="$(sb_documented "$sb_dir/skills")"
sb_resolves() { # <path> <symbol>
    grep -Eq "^export (async )?(function|const|class|type|interface) $2\b" "$sb_dir/functions/_shared/$1" 2>/dev/null \
        || { grep -Fq "\`$2\`" <<<"$sb_not_shipped" && grep -Fxq -- "$1 $2" <<<"$sb_doc"; }
}
sb_names="$(sb_imports "$sb_dir/skills")"
pk 'SB12 imports found' test "$(wc -l <<<"$sb_names")" -ge 8
while read -r sb_path sb_name; do pk "SB12 $sb_path $sb_name" sb_resolves "$sb_path" "$sb_name"; done <<<"$sb_names"
if sb_resolves utils/auth-helpers.ts timingSafeEqual; then echo 'SB12: a private helper resolves' >&2; PK_FAIL=1; fi
if sb_resolves utils/nowhere.ts inventedHelper; then echo 'SB12: an invented path resolves' >&2; PK_FAIL=1; fi
if sb_resolves utils/nowhere.ts handleOnce; then echo 'SB12: a listed symbol resolves on an invented path' >&2; PK_FAIL=1; fi
[[ "$PK_FAIL" -eq 0 ]] || { echo 'SB1-SB12: failing, see above' >&2; exit 1; }

# FA1-FA12 (fastapi-patterns-security): the FastAPI skills refuse a weak secret and another tenant's
# ids, and leave no document or chat stream without an end state. Every failing id is reported.
fa_dir="$ROOT/addons/fastapi"
fa_pat="$fa_dir/skills/patterns"
fa_ep="$fa_dir/skills/templates/endpoint.md"
fa_text() { tr -s ' \n' '  ' <"$1"; echo; }
fa_raw_block() { # <file> <path>: the code block whose first line is "# <path>"
    awk -v p="# $2" '/^```/ { if (on) exit; code = !code; first = code; next }
        first { first = 0; on = ($0 == p) } on' "$1"
}
fa_block() { fa_raw_block "$@" | tr -s ' \n' '  '; } # the same, on one line
fa_absent() { # <regex>: in no addon text, wrapped lines joined
    local f
    while IFS= read -r f; do
        if grep -qiE -- "$1" <<<"$(fa_text "$f")"; then return 1; fi
    done < <(find "$fa_dir" -name '*.md')
}
fa_count() { grep -oE -- "$2" <<<"$1" | wc -l; }
fa_all() { find "$fa_dir" -name '*.md' -exec cat {} +; }
fa_lacks_re() { ! grep -qE -- "$2" <<<"$1"; }

# FA1 the documented env file cannot become the secret.
fa_env="$(sed -n '/^## `\.env\.example`/,/^## Testing/p' "$fa_pat/config-settings.md")"
fa_conf="$(fa_block "$fa_pat/config-settings.md" app/core/config.py)"
pk 'FA1 key shown' grep -Eq '^JWT_SECRET_KEY=$' <<<"$fa_env"
pk 'FA1 comment beside a key' fa_lacks_re "$fa_env" '^[A-Z_]+=.*#'
for n in '"#" in value' 'isspace()' 'env_ignore_empty=True' 'hide_input_in_errors=True'; do pk "FA1 $n" has_in "$fa_conf" "$n"; done

# FA2 each guard test can only fail on its guard.
fa_tests="$(fa_block "$fa_pat/config-settings.md" tests/core/test_config.py)"
for n in '"JWT_SECRET_KEY"' '"DATABASE_URL"' '"LLM_API_KEY"' 'Settings(_env_file=None)'; do pk "FA2 $n" has_in "$fa_tests" "$n"; done
fa_matched() {
    local n; n="$(fa_count "$fa_tests" 'pytest\.raises\(')"
    [[ "$n" -ge 2 && "$n" -eq "$(fa_count "$fa_tests" 'pytest\.raises\(ValidationError, match=')" ]]
}
pk 'FA2 every refusal matches its message' fa_matched
pk 'FA2 bare Settings() in a test' fa_lacks_re "$(sed -n '/^## Testing/,$p' "$fa_pat/config-settings.md" | sed -n '/^```/,/^```/p')" 'Settings\(\)'

# FA3 one identity dependency, and a real check that every route has it.
fa_deps="$(fa_block "$fa_pat/fastapi-auth.md" app/api/deps.py)"
fa_one_user() { [[ "$(fa_count "$(fa_all)" 'def get_current_user\(')" -eq 1 ]]; }
pk 'FA3 one get_current_user' fa_one_user
pk 'FA3 order and is_active' in_order "$fa_deps" 'DbSession = ' 'async def get_current_user(' 'is_active' 'CurrentUser = ' 'async def get_admin_user('
pk 'FA3 safe without CurrentUser' fa_absent 'no `?CurrentUser`?[^.]{0,60}no (database|db) session'
fa_walk="$(fa_block "$fa_pat/fastapi-auth.md" tests/api/test_auth_coverage.py)"
pk 'FA3 route walk' in_order "$fa_walk" 'PUBLIC_ROUTES' 'iter_route_contexts(app.routes)' 'd.call is get_current_user'
pk 'FA3 walk completeness' has_in "$fa_walk" 'app.openapi()["paths"]'
pk 'FA3 walk keeps every kind of route' fa_lacks_re "$fa_walk" '\bAPIRoute\b'
pk 'FA3 public is method by method' grep -Eq 'methods or \{"ANY"\}\) *<= *PUBLIC_ROUTES' <<<"$fa_walk"
pk 'FA3 get_current_tenant' fa_absent 'get_current_tenant'

# FA4 tokens and passwords.
for n in '\bJWTError' 'decode_jwt' 'settings\.jwt_secret_key,' 'silently truncates'; do pk "FA4 $n" fa_absent "$n"; done
fa_core="$(fa_block "$fa_pat/fastapi-auth.md" app/core/auth.py)"
for n in 'jwt.InvalidTokenError' 'jwt_secret_key.get_secret_value()' 'len(encoded) > MAX_PASSWORD_BYTES' 'DUMMY_HASH = hash_password('; do
    pk "FA4 $n" has_in "$fa_core" "$n"
done
fa_hash="${fa_core#*def hash_password(}"; fa_hash="${fa_hash%%def verify_password(*}"
pk 'FA4 hash_password counts bytes and refuses' in_order "$fa_hash" 'encoded = plain.encode("utf-8")' \
    'if len(encoded) > MAX_PASSWORD_BYTES:' 'raise InvalidInputError(' 'bcrypt.hashpw(encoded,'
fa_login="$(fa_block "$fa_pat/fastapi-auth.md" app/services/auth.py)"
pk 'FA4 login checks the dummy hash' in_order "$fa_login" 'else DUMMY_HASH' 'verify_password, password, hashed' 'raise UnauthorizedError('
fa_one_refusal() { [[ "$(fa_count "$fa_login" 'raise UnauthorizedError\(')" -eq 1 ]]; }
pk 'FA4 login refuses in one place' fa_one_refusal

# FA5 one database module, one Base, one session factory.
fa_arch="$fa_pat/fastapi-architecture.md"
fa_one_db() { [[ "$(fa_count "$(fa_all)" '^# app/core/database\.py$')" -eq 1 ]]; }
pk 'FA5 database.py shown once' fa_one_db
pk 'FA5 expire_on_commit' in_order "$(fa_block "$fa_arch" app/core/database.py)" 'def create_session_factory(' 'expire_on_commit=False' 'async_session = create_session_factory('
pk 'FA5 Base' has_in "$(fa_block "$fa_arch" app/models/base.py)" 'class Base(DeclarativeBase)'
pk 'FA5 Base from core.database' fa_absent 'core\.database import [A-Za-z_, ]*\bBase\b'
fa_conftest="$(fa_block "$fa_pat/pytest-backend.md" tests/conftest.py)"
pk 'FA5 conftest factory' in_order "$fa_conftest" 'os.environ' 'from app.' 'create_session_factory('
pk 'FA5 conftest own options' lacks "$fa_pat/pytest-backend.md" 'async_sessionmaker('
for fa_scope in fixture test; do
    pk "FA5 session $fa_scope loop" grep -Eq "^asyncio_default_${fa_scope}_loop_scope *= *\"session\"" "$fa_pat/pytest-backend.md"
done

# FA6 login attempts are limited, and the refusal is a 429.
pk 'FA6 login route' in_order "$(fa_block "$fa_pat/fastapi-auth.md" app/api/auth.py)" 'login_limiter.check(f"ip:{address_key(client_ip)}")' 'login_limiter.check(f"email:' 'auth_service.login('
fa_limit="$(fa_block "$fa_pat/fastapi-auth.md" app/core/rate_limit.py)"
pk 'FA6 limiter' has_in "$fa_limit" 'class SlidingWindowLimiter'
pk 'FA6 IPv6 keyed by /64' in_order "$fa_limit" 'def address_key(' 'ipv4_mapped' 'IPv6Network((int(address), 64)'
pk 'FA6 status' has "$fa_arch" '"RATE_LIMITED": 429'
pk 'FA6 absent notes' fa_absent 'middleware notes'

# FA7 the parent is read under the caller's tenant before the row is built.
pk 'FA7 parent read' in_order "$(fa_block "$fa_ep" app/services/feature.py)" 'project_service.get_by_id(db, tenant_id, data.project_id)' 'Feature( '
fa_ftest="$(fa_block "$fa_ep" tests/services/test_feature.py)"
pk 'FA7 cross-tenant test' in_order "$fa_ftest" 'other-tenant' 'pytest.raises(NotFoundError)' 'feature_service.create('
pk 'FA7 project read shown' in_order "$(fa_block "$fa_arch" app/services/project.py)" 'async def get_by_id(' 'Project.tenant_id == tenant_id' 'NotFoundError('
fa_turn="$(fa_block "$fa_pat/rag-chat.md" app/services/chat/stream.py)"
pk 'FA7 chat turn reads the project before any write' in_order "${fa_turn#*async def _turn(}" \
    'project_service.get_by_id(db, tenant_id, project_id)' 'create_conversation(' 'db.add('

# FA8 null is refused where the column is required; a route is typed by what it returns.
pk 'FA8 feature null' has_in "$(fa_block "$fa_ep" app/schemas/feature.py)" '@field_validator("name", "status")'
pk 'FA8 project null' has_in "$(fa_block "$fa_arch" app/schemas/project.py)" '@field_validator("name")'
pk 'FA8 schema as return type' fa_absent '\) -> (Feature|Project|Document)(Response|Read):'

# FA9 the isolation keys reach the row, the payload and every delete.
fa_emb="$(fa_block "$fa_pat/rag-ingestion.md" app/services/ingestion/embedding.py)"
fa_pipe="$(fa_block "$fa_pat/rag-ingestion.md" app/services/ingestion/pipeline.py)"
pk 'FA9 row' grep -Eq 'Document\( ?tenant_id=tenant_id' <<<"$(fa_block "$fa_pat/file-upload.md" app/services/document.py)"
pk 'FA9 row without tenant' fa_absent 'Document\( ?project_id='
pk 'FA9 index_chunks' in_order "$fa_pipe" 'await index_chunks(' 'project_id=document.project_id'
pk 'FA9 delete filter' in_order "$fa_emb" 'async def delete_document_vectors(' 'key="tenant_id"' 'key="document_id"'
pk 'FA9 delete call' fa_absent 'delete_document_vectors\(document_id'
for n in '"tenant_id": str(tenant_id)' '"project_id": str(project_id)'; do pk "FA9 payload $n" has_in "$fa_emb" "$n"; done
for n in 'pytest-backend.md tests/services/ingestion/test_pipeline.py document' 'file-upload.md tests/api/test_document.py user'; do
    read -r fa_md fa_path fa_owner <<<"$n"
    pk "FA9 shown test asserts the delete filter ($fa_md)" in_order "$(fa_block "$fa_pat/$fa_md" "$fa_path")" \
        '{c.key: c.match.value for c in must} == {' "\"tenant_id\": $fa_owner.tenant_id" '"document_id": document.id'
done

# FA10 parsing leaves the event loop; a failure is written, then its vectors go, each on its own.
fa_pool="$(fa_block "$fa_pat/rag-ingestion.md" app/services/ingestion/parse_pool.py)"
for n in 'ProcessPoolExecutor(' 'get_context("spawn")' 'BrokenProcessPool'; do pk "FA10 $n" has_in "$fa_pool" "$n"; done
pk 'FA10 slot before the timeout' in_order "$fa_pool" 'async with _slots:' '_submit(func, *args)' 'asyncio.wait_for(' 'except TimeoutError' '_kill(worker)'
pk 'FA10 one process per slot' has_in "$fa_pool" 'max_workers=1,'
pk 'FA10 kill' in_order "$fa_pool" 'def _kill(' 'process.kill()' 'shutdown(wait=False'
pk 'FA10 parse in the pool' has_in "$fa_pipe" 'await run_in_parse_pool('
pk 'FA10 parse on the loop' fa_absent '= (extract|clean_pages|chunk_document)\('
pk 'FA10 pool shutdown' in_order "$(fa_text "$fa_pat/config-settings.md")" 'async def lifespan(' 'yield' 'shutdown_parse_pool()'
pk 'FA10 failure path' in_order "$fa_pipe" 'async def run_ingestion(' 'except Exception' 'try:' 'await mark_failed(' 'except Exception' 'try:' 'await delete_document_vectors('
fa_mark="${fa_pipe#*async def mark_failed(}"; fa_mark="${fa_mark%%async def _ingest(*}"
pk 'FA10 mark_failed' in_order "$fa_mark" 'async with async_session()' 'tenant_id' '"error"' 'await db.commit()'
pk 'FA10 _ingest' in_order "${fa_pipe#*async def _ingest(}" 'document.tenant_id != tenant_id' \
    'document.status, document.chunk_count, document.error_message = "processing", 0, None' \
    'delete(Chunk)' 'await db.commit()' 'await run_in_parse_pool(read_pages, file_path)' \
    'await run_in_parse_pool(chunk_document' 'db.add(Chunk('
pk 'FA10 one transaction' fa_absent 'same transaction boundary'

# FA11 one error, one done, no orphan task.
fa_chat="$(fa_block "$fa_pat/rag-chat.md" app/services/chat/stream.py)"
pk 'FA11 order' in_order "$fa_chat" 'async def chat_stream(' 'aclosing(' 'except Exception' 'yield sse("error"' 'yield sse("done")'
fa_one_done() { [[ "$(fa_count "$fa_chat" 'yield sse\("done"')" -eq 1 && "$(fa_count "$fa_chat" 'yield sse\("error"')" -eq 1 ]]; }
pk 'FA11 one done, one error' fa_one_done
pk 'FA11 side task' in_order "$fa_chat" 'finally:' 'table_task.cancel()'
fa_chat_raw="$(fa_raw_block "$fa_pat/rag-chat.md" app/services/chat/stream.py)"
fa_stream="$(awk '/^async def chat_stream\(/ { on = 1; print; next } on && /^(async def|def|class) / { exit } on' <<<"$fa_chat_raw")"
pk 'FA11 done at the level of the body' grep -Eq '^    yield sse\("done"\)' <<<"$fa_stream"
fa_cleanup="$(awk '{ sub(/#.*/, "") } /finally:/ { tail = ""; on = 1 } on { tail = tail $0 "\n" } END { printf "%s", tail }' <<<"$fa_chat_raw")"
pk 'FA11 yield or await in a finally' fa_lacks_re "$fa_cleanup" '\b(yield|await)\b'
# Stays: green before the change too.
fa_sse="$(awk '/^```/ { code = !code; next } code' "$fa_pat/sse-stream.md")"
pk 'FA11 finally in sse-stream code' lacks_in "$fa_sse" 'finally:'
pk 'FA11 persist from a finally' fa_absent 'persist from a `finally`'

# FA12 the ship audit covers the Python backend.
fa_audit="$(section "$ROOT/.claude/agents/security-auditor.md" '## Backend surfaces' '## Severity' | tr -s ' \n' '  ' || true)"
pk 'FA12 declined' lacks_in "$fa_audit" 'not yours'
pk 'FA12 authz Configuration' grep -Eq '^\| *`authz` *\|.*\bConfiguration\b' "$ROOT/.claude/agents/security-auditor.md"
for n in 'commands/backend/security.md' '07-backend.md' '06-database.md' 'without running'; do pk "FA12 $n" has_in "$fa_audit" "$n"; done
pk 'FA12 audit command' lacks_in "$(tr -s ' \n>' '  ' <"$ROOT/.claude/commands/audit/security.md")" 'owns the Python backend'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'FA1-FA12: failing, see above' >&2; exit 1; }

# LC1-LC9 (docs/work/loop-commands-fixes/plan.md): the loop's own commands give the right result.
lc_cmd="$ROOT/.claude/commands"
lc_flat() { tr -s ' \n' '  ' <"$1"; echo; }
lc_part() { section "$@" | tr -s ' \n' '  ' || true; }

# LC1 a runner that executes the whole file never runs the rollback.
lc_core="$lc_cmd/database/migration.md"
lc_sql="$(awk '/^```sql$/ { on = 1; next } /^```$/ { if (on) exit } on' "$lc_core")"
lc_after="$(awk 'on; /^-- Rollback/ { on = 1 }' <<<"$lc_sql")"
pk 'LC1 rollback shown' test -n "$lc_after"
lc_all_commented() { ! grep -qvE '^(--.*)?$' <<<"$1"; }
pk 'LC1 rollback commented' lc_all_commented "$lc_after"
pk 'LC1 no live down' fa_lacks_re "$lc_sql" '^-- DOWN'
pk 'LC1 runner marker' has_in "$(lc_flat "$lc_core")" 'migrate:down'
pk 'LC1 always' lacks "$lc_core" 'Always include the DOWN section'
pk 'LC1 live runners only' has_in "$(lc_flat "$lc_core")" 'Write it live only when the `migrations` slot names goose or dbmate'
pk 'LC1 up markers' has_in "$(lc_flat "$lc_core")" '(`-- +goose Up` and `-- +goose Down`, or `-- migrate:up` and `-- migrate:down`)'
pk 'LC1 runner transaction' has_in "$(lc_flat "$lc_core")" 'without `BEGIN`/`COMMIT`, since the runner wraps the file'
pk 'LC1 other runners' has_in "$(lc_flat "$lc_core")" 'Any other runner gets the commented form'
lc_files="$(grep -A1 -F -- '- **Files**' "$ROOT/addons/supabase/commands/database/migration.md" | tr -s ' \n' '  ')"
pk 'LC2 declarative files' has_in "$lc_files" '`supabase/schemas/`'

# LC2 the three migration commands run on the same model and never contradict themselves.
for f in "$lc_core" "$ROOT/addons/supabase/commands/database/migration.md" "$ROOT/addons/fastapi/commands/database/migration.md"; do
    pk "LC2 model ${f#"$ROOT"/}" grep -Fxq 'model: opus' "$f"
    pk "LC2 propose ${f#"$ROOT"/}" lacks "$f" 'only propose files'
done

# LC3 a bug keeps its slug, and is resumed after /clear.
pk 'LC3 slug rule' has "$RESEARCH" '- entry `docs/work/<slug>/<file>` → slug = `<slug>`'
pk 'LC3 vigilance' lacks_in "$(lc_flat "$RESEARCH")" 'receives it verbatim'
mkdir -p "$NX/docs/work/login-loop"
printf '| Feature / story | Entry artifact | Pipeline | State | Shipped |\n| --- | --- | --- | --- | --- |\n| c | docs/specs/c.md | light | READY | — |\n| login loop | docs/work/login-loop/debug.md | BUG | IN LOOP | — |\n' > "$NX/docs/product/backlog.md"
printf -- '---\nphase: execute\n---\n' > "$NX/docs/work/login-loop/handoff.md"
pk 'LC3 bug resumed' has_in "$(next_ctx clear)" '/loop:orchestrate docs/work/login-loop/handoff.md'

# LC4 one rule for what may be dirty at the fork, and where the contract and the story's Status go.
lc_orch_fork="$(lc_flat "$G_FORK")"
lc_step3="$(lc_part "$ORCH" '3. **FEATURE READY check**' '4. **Take the entry**')"
lc_step4="$(lc_part "$ORCH" '4. **Take the entry**' '5. Announce each')"
for n in "$lc_orch_fork" "$(lc_flat "$TRACKS")" "$(lc_flat "$WORKTREES")"; do
    pk 'LC4 tolerated paths' has_in "$n" "except the board, this pass's story \`Status\` and this pass's own contract"
done
pk 'LC4 order' in_order "$lc_orch_fork" 'git worktree add' 'git check-ignore -q <contract>' 'git -C <tree> add <contract>' \
    'git -C <tree> commit -m "docs: contract <slug>"' 'git -C <tree> show HEAD:<contract>' 'delete the untracked main copy'
pk 'LC4 hash check' in_order "$lc_orch_fork" 'git -C <tree> commit -m "docs: contract <slug>"' 'git -C <main tree> hash-object <contract>' \
    'git -C <tree> rev-parse HEAD:<contract>' 'Different or unreadable → keep the main copy, stop and show both' \
    'Equal → delete the untracked main copy, `<main tree>/<contract>`, by that absolute path'
pk 'LC4 main tree named' has_in "$lc_orch_fork" '`<main tree>` the absolute path of the main tree (the first line of `git worktree list`)'
pk 'LC4 guide bug stays' has_in "$(lc_flat "$WORKTREES")" 'a bug whose `debug.md` is not in the base does not fork'
pk 'LC4 bug stays' has_in "$lc_orch_fork" 'a bug entry whose `debug.md` is not in `<base>` does not fork and stays in the main tree'
pk 'LC4 bug commit' lacks_in "$lc_orch_fork" 'commits its `debug.md`'
pk 'LC4 bug commit, prompt' lacks_in "$(lc_part "$ORCH" '## Phase 0.5' '## Phase 1')" 'commits its `debug.md`'
pk 'LC4 tracks commits nothing' has_in "$(lc_flat "$TRACKS")" 'does not merge, and it commits nothing'
pk 'LC4 tracks no exception' lacks_in "$(lc_flat "$TRACKS")" 'commits nothing but'
pk 'LC4 tracks missing story' has_in "$(lc_flat "$TRACKS")" 'A story missing from the base always stops the fork'
pk 'LC4 tracks rule count' lacks_in "$(lc_flat "$TRACKS")" 'two-line rule'
for f in "$WORKTREES" "$ROOT/docs/Claude_Workflows.md"; do
    pk "LC4 sibling base $(basename "$f")" lacks "$f" '-b feat/<slug>` |'
done
pk 'LC4 status in the track' has_in "$lc_step4" "in the track's copy"
pk 'LC4 status always' lacks_in "$lc_step4" '`InProgress`, always'
pk 'LC4 board snapshot' has_in "$lc_step3" 'In a worktree the board is a snapshot'
pk 'LC4 tracks in flight' has_in "$(lc_flat "$TRACKS")" 'whose `.claude/worktrees/<track-slug>` is in `git worktree list`'
pk 'LC4 tracks only place' lacks_in "$(lc_flat "$TRACKS")" 'is the only place that fact is written down'
pk 'LC4 tracks commit' lacks_in "$(lc_flat "$TRACKS")" 'does not merge, and does not commit'
pk 'LC4 shared documents' has_in "$(lc_flat "$TRACKS")" '`docs/<feature>` branch'
for f in "$lc_cmd/loop/product.md" "$ROOT/.claude/guides/orchestrate.md"; do
    pk "LC4 status $(basename "$f")" has_in "$(lc_flat "$f")" "a forked story's \`Status\` lives in the track"
done

# LC5 `name` creates another worktree: an existing track is entered with `path`.
lc_scanned=0
while IFS= read -r f; do
    lc_scanned=$((lc_scanned + 1))
    pk "LC5 ${f#"$ROOT"/}" fa_lacks_re "$(lc_flat "$f")" 'EnterWorktree`[^.|]{0,20}`name:'
done < <(find "$ROOT/.claude" "$ROOT/docs/Claude_Workflows.md" -name '*.md' -not -path "$ROOT/.claude/worktrees/*")
pk 'LC5 scanned' test "$lc_scanned" -gt 0

# LC6 a bug fix waits for the critic and the user's go on the completed plan.
lc_fix="$(lc_part "$DEBUG" '## 5.' '## Required close')"
pk 'LC6 order' in_order "$lc_fix" 'root cause' '`/loop:plan` steps 6 and 7' 'No fix is written before that go' '/loop:orchestrate'
pk 'LC6 plain question' has_in "$(lc_part "$DEBUG" '## 2.' '## 3.')" 'not the `Plan gate`'

# LC7 a full mutation run ignores the earlier one.
lc_mut="$lc_cmd/audit/mutation.md"
pk 'LC7 force' grep -Eq '^pnpm exec stryker run --force( |$)' "$lc_mut"
lc_force_mutate() { ! grep -Eq -- 'stryker run.*(--force.*--mutate|--mutate.*--force)' "$1"; }
pk 'LC7 force and mutate' lc_force_mutate "$lc_mut"
pk 'LC7 tsx' has "$lc_mut" '"src/**/*.{utils,mapper,repository,services}.tsx"'
pk 'LC7 bare tsx' has "$lc_mut" '"src/**/{utils,mapper,repository,services}.tsx"'
pk 'LC7 shared' lacks "$lc_mut" '"shared/**/*.{utils,mapper,repository,services}.tsx"'

# LC8 the part audit.
lc_partmd="$lc_cmd/audit/part.md"
pk 'LC8 sweep' lacks_in "$(lc_flat "$lc_partmd")" 'A+B merged into one `verifier`'
pk 'LC8 reviewer' has_in "$(lc_flat "$lc_partmd")" 'B+C merged into one `reviewer`'
pk 'LC8 ledger' lacks_in "$(lc_flat "$lc_partmd")" 'external facts into `01-stack.md`'
pk 'LC8 settled' has_in "$(lc_flat "$lc_partmd")" 'external facts into `docs/research-cache/settled.md`'
pk 'LC8 path' lacks "$lc_partmd" '`commands/ship.md`'

# LC9 a finished pass is not run again.
pk 'LC9 shipped' has_in "$(lc_part "$ORCH" "read its frontmatter" '3. **FEATURE READY check**')" '`shipped` → say the pass is closed and **stop**'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'LC1-LC9: failing, see above' >&2; exit 1; }

# CP1-CP14 (docs/work/core-patterns-fixes/plan.md): the core React patterns and templates give code
# that works when copied. Every failing id is reported. Block checks read code, never its comments.
cp_sk="$ROOT/.claude/skills"
cp_pat="$cp_sk/patterns"
cp_tpl="$cp_sk/templates"
cp_nxa="$ROOT/addons/nextjs"
cp_sba="$ROOT/addons/supabase"
cp_ctx="$cp_pat/context.md"
cp_grd="$cp_pat/guards.md"
cp_feat="$cp_tpl/feature.md"
cp_tool="$cp_tpl/tooling-config.md"
cp_sbc="$cp_sba/skills/patterns/supabase-client.md"
cp_hyd="$cp_nxa/skills/patterns/nextjs-query-hydration.md"
cp_nsc="$cp_nxa/skills/patterns/nextjs-server-components.md"
cp_raw() { # <file> <path>: the code block whose first line is "// <path>"
    awk -v p="$2" '/^```/ { if (on) exit; code = !code; first = code; next }
        first { first = 0; on = ($1 == "//" && $2 == p) } on' "$1"
}
cp_nocomment() { sed -E '/^[[:space:]]*(\/\/|\/\*|\*)/d; s/[[:space:]]\/\/ .*$//'; }
cp_block() { cp_raw "$@" | cp_nocomment; }
cp_fences() { awk '/^[[:space:]]*```/ { code = !code; next } code'; }
cp_code() { cp_fences <"$1" | cp_nocomment; }
cp_sec_code() { section "$@" | cp_fences | cp_nocomment || true; } # <file> <start> <end>
cp_one() { tr -s ' \n' '  ' <<<"$1"; }
cp_fn() { # <code> <name>: from its declaration to the first "}" in column 0
    awk -v n="$2" '!on && $0 ~ ("(function|const) " n "[^A-Za-z0-9_]") { on = 1 } on { print } on && /^}/ { exit }' <<<"$1"
}
cp_re() { grep -qE -- "$2" <<<"$1"; }
cp_no_re() { ! grep -qE -- "$2" <<<"$1"; }
cp_flat_has() { has_in "$(lc_flat "$1")" "$2"; }
cp_flat_lacks() { lacks_in "$(lc_flat "$1")" "$2"; }

# CP1 one session contract: subscribe, two flags, clear then remount, unsubscribe; no other clear.
cp_repo="$(cp_block "$cp_ctx" src/features/auth/services/auth.repository.ts)"
for n in getSession subscribeToAuthState signIn signOut; do
    pk "CP1 repository $n" cp_re "$cp_repo" "export (async )?(function|const) $n([^A-Za-z0-9_]|$)"
done
for n in getSession subscribeToAuthState; do
    pk "CP1 supabase repository $n" cp_re "$(cp_block "$cp_sbc" features/auth/services/auth.repository.ts)" \
        "export (async )?(function|const) $n([^A-Za-z0-9_]|$)"
done
for cp_f in "$cp_ctx" "$cp_sbc"; do
    cp_p="$(cp_block "$cp_f" src/providers/AuthProvider.tsx)"
    cp_pl="$(cp_one "$cp_p")"
    cp_t="CP1 provider ${cp_f##*/}"
    for n in 'getSession(' 'subscribeToAuthState(' 'cancelled = true' 'eventLanded = true' 'cachedUser' 'useRef' \
        'queryClient.clear()' 'unsubscribe()' 'useEffectEvent(' 'onAuthEvent'; do
        pk "$cp_t $n" has_in "$cp_p" "$n"
    done
    pk "$cp_t order" in_order "$cp_p" 'subscribeToAuthState(' 'eventLanded = true' 'queryClient.clear()' 'unsubscribe()'
    pk "$cp_t boot read yields to an event" cp_re "$cp_pl" 'getSession\(\)[^}]{0,120}eventLanded'
    pk "$cp_t one clear" test "$(grep -oF 'queryClient.clear()' <<<"$cp_p" | wc -l)" -eq 1
    pk "$cp_t identity grows" cp_re "$cp_pl" '[Ii]dentity[^;]{0,60}(\+ ?1|\+\+|\+= ?1)'
    pk "$cp_t identity key" cp_re "$cp_pl" 'key=\{[^}]*[Ii]dentity'
    pk "$cp_t notify not keyed on userId" cp_no_re "$cp_pl" '\}, ?\[[^]]*userId[^]]*\]\)'
    pk "$cp_t notify effect" cp_re "$cp_pl" 'useEffect\(\(\) => \{[^}]*notifyAuthEvent\(\);[^}]*\}, ?\[state\.events\]\)'
    pk "$cp_t user change required" cp_re "$cp_pl" 'onUserChange: \(\) => void'
    pk "$cp_t user change is an effect event" has_in "$cp_p" 'useEffectEvent(onUserChange)'
    pk "$cp_t guest reset, else clear" cp_re "$cp_pl" \
        'if \(previous === null\) void queryClient\.resetQueries\(\); else queryClient\.clear\(\);'
    pk "$cp_t user change next to the clear" cp_re "$cp_pl" \
        'if \(userChanged\) \{ cachedUser\.current = userId; if \(previous === null\) void queryClient\.resetQueries\(\); else queryClient\.clear\(\); notifyUserChange\(\); \}'
    pk "$cp_t user unknown at first" cp_re "$cp_pl" 'useRef<string \| null \| undefined>\(undefined\)'
    pk "$cp_t failed read stays unknown" cp_re "$cp_pl" 'if \(result\.success\) cachedUser\.current = userId'
    pk "$cp_t known guest not remounted" cp_re "$cp_pl" 'userChanged && previous !== null \? ?prev\.identity \+ 1'
done
cp_sin="$(cp_fn "$cp_repo" signIn)"
pk 'CP1 signIn notifies' has_in "$cp_sin" 'notify(parsed.data)'
pk 'CP1 signOut notifies' has_in "$(cp_fn "$cp_repo" signOut)" 'notify(null)'
# A failed call and refused credentials are two codes, with two messages.
cp_sbcode="$(cp_code "$cp_sbc")"
cp_sbsin="$(cp_fn "$cp_sbcode" signIn)"
cp_signin() { # <name> <function text>
    pk "CP1 $1 signIn failed call" cp_re "$2" "serviceError\([\"']network_error[\"']"
    pk "CP1 $1 signIn refused credentials" cp_re "$2" "[\"']invalid_credentials[\"'], ?[\"']Sign-in refused"
    pk "CP1 $1 signIn never unauthorized" cp_no_re "$2" 'unauthorized'
}
cp_signin core "$cp_sin"
cp_signin supabase "$cp_sbsin"
pk 'CP1 core refused credentials are no data' cp_re "$cp_sin" 'data === null\) return err\(serviceError\("invalid_credentials"'
pk 'CP1 supabase refused credentials by code' has_in "$cp_sbsin" "error?.code === 'invalid_credentials')"
pk 'CP1 supabase signOut failed call' cp_re "$(cp_fn "$cp_sbcode" signOut)" "serviceError\('network_error'"
# An answered refusal (unconfirmed e-mail, rate limit, ban) is not a connection failure.
cp_sbsin1="$(cp_one "$cp_sbsin")"
pk 'CP1 supabase signIn network_error only with no answer' cp_re "$cp_sbsin1" \
    "if \(error\??\.name === 'AuthRetryableFetchError'\) return err\(serviceError\('network_error'"
pk 'CP1 supabase signIn other refusals are neutral' cp_re "$cp_sbsin1" \
    "if \(error\) return err\(serviceError\('unknown_error'"
pk 'CP1 no sign_out_failed' lacks "$cp_sbc" 'sign_out_failed'
cp_msg() { sed -n "s/^ *$1: *//p" "$cp_pat/feedback.md"; }
pk 'CP1 invalid_credentials message' has_in "$(cp_msg invalid_credentials)" 'Email ou mot de passe incorrect.'
pk 'CP1 network_error message' test -n "$(cp_msg network_error)"
pk 'CP1 the two messages differ' test "$(cp_msg invalid_credentials)" != "$(cp_msg network_error)"
# From a known guest nothing remounts: the prose says why the cache is not cleared there.
pk 'CP1 why the two calls differ' cp_flat_has "$cp_ctx" 'would leave a mounted list on the guest'
pk 'CP1 owner of the clear only' cp_flat_lacks "$cp_ctx" 'one owner of `queryClient.clear()`'
pk 'CP1 supabase rule says emptied' cp_flat_lacks "$cp_sbc" 'The provider clears the React Query cache'
pk 'CP1 react-query names both calls' has "$cp_pat/react-query.md" 'resetQueries()'
pk 'CP1 react-query not clear on every event' lacks "$cp_pat/react-query.md" 'clear()` on every auth event'
# A persisted user-scoped store survives a reload that comes back as another user.
pk 'CP1 never persist a user-scoped store' in_order "$(lc_flat "$cp_pat/zustand.md")" \
    'Every store holding user-scoped state' 'Never `persist` a user-scoped store' 'drops the state when'
pk 'CP1 context persisted store is not normal' cp_flat_lacks "$cp_ctx" 'persisted user-scoped store'
pk 'CP1 supabase persisted store is not normal' cp_flat_lacks "$cp_sbc" 'a persisted one included'
pk 'CP1 another user in another tab' cp_flat_has "$cp_ctx" 'another user signed in from another tab is treated like an event'
pk 'CP1 shared session re-read' cp_flat_has "$cp_ctx" 'when the tab becomes visible'
pk 'CP1 React floor of useEffectEvent' has "$cp_ctx" '19.2'
pk 'CP1 boot read cached claim' cp_flat_lacks "$cp_ctx" 'may end up cached'
cp_zcode="$(cp_code "$cp_pat/zustand.md")"
pk 'CP1 logout does not clear' lacks_in "$cp_zcode" 'queryClient.clear()'
cp_logout="$(cp_fn "$cp_zcode" useLogout)"
pk 'CP1 useLogout signs out' has_in "$cp_logout" 'authRepository.signOut()'
pk 'CP1 useLogout resets nothing' cp_no_re "$cp_logout" '[Rr]eset|onSuccess'
pk 'CP1 resetUserStores resets the stores' has_in \
    "$(cp_block "$cp_pat/zustand.md" src/providers/resetUserStores.ts)" 'useCatalogUIStore.getState().reset()'
pk 'CP1 no clear after navigate' lacks "$cp_pat/zustand.md" 'await navigate('
for cp_f in "$cp_pat/zustand.md" "$cp_pat/react-query.md" "$cp_ctx" "$cp_sbc"; do
    pk "CP1 clear placement ${cp_f##*/}" lacks "$cp_f" 'relative to the redirect'
done
for cp_f in "$cp_pat/zustand.md" "$cp_pat/react-query.md"; do
    pk "CP1 owner named ${cp_f##*/}" has "$cp_f" 'AuthProvider'
done
pk 'CP1 logout must clear' cp_flat_lacks "$cp_pat/react-query.md" 'logout mutation must also empty the cache'
pk 'CP1 false quotation' cp_flat_lacks "$cp_sbc" 'names this exact file as the counter-example'
cp_partrow="$(grep -F '| `react-query` |' "$ROOT/.claude/commands/audit/part.md" || true)"
pk 'CP1 audit part names the owner' cp_re "$cp_partrow" 'AuthProvider|patterns/context\.md'

# CP2 the router exists, gets its context, and re-runs its guards on each auth event.
cp_main="$(cp_one "$(cp_block "$cp_grd" src/main.tsx)")"
pk 'CP2 createRouter' has_in "$cp_main" 'createRouter('
pk 'CP2 context' cp_re "$cp_main" 'context: ?\{[^}]*(auth[^}]*queryClient|queryClient[^}]*auth)'
pk 'CP2 Register' has_in "$cp_main" 'interface Register'
pk 'CP2 invalidate on event' in_order "$cp_main" '<AppProviders' 'onAuthEvent={' 'router.invalidate()' '<RouterProvider' '</AppProviders>'
cp_app="$(cp_one "$(cp_block "$cp_ctx" src/providers/AppProviders.tsx)")"
pk 'CP2 AppProviders forwards' cp_re "$cp_app" '<AuthProvider [^<]*onAuthEvent=\{'
pk 'CP1 AppProviders forwards onUserChange' cp_re "$cp_app" '<AuthProvider [^<]*onUserChange=\{resetUserStores\}'
cp_login_redirect() { ! grep -rqF 'useLoginRedirect' "$cp_sk" "$ROOT/addons"; }
pk 'CP2 no useLoginRedirect' cp_login_redirect

# CP3 what guards.md imports it defines, only beforeLoad redirects, and the claims are true.
cp_ru="$(cp_block "$cp_grd" src/lib/route-utils.ts)"
cp_names="$(lc_flat "$cp_grd" | grep -oE "import (type )?\{[^}]*\} from ['\"]@/lib/route-utils['\"]" \
    | sed -E 's/^[^{]*\{//; s/\}.*//' | tr ',' '\n' | sed -E 's/^ *(type )?//; s/ .*//; /^$/d' | sort -u || true)"
pk 'CP3 imports found' test "$(grep -c . <<<"$cp_names")" -ge 2
while read -r n; do
    [[ -n "$n" ]] || continue
    pk "CP3 $n defined" cp_re "$cp_ru" "^export (async )?(function|const|interface|type) $n([^A-Za-z0-9_]|$)"
done <<<"$cp_names"
cp_har="$(cp_fn "$cp_ru" handleAuthRedirect)"
for n in 'safeRedirectTarget(' 'href' 'replace: true' 'getSession('; do pk "CP3 handleAuthRedirect $n" has_in "$cp_har" "$n"; done
pk 'CP3 handleAuthRedirect full path' lacks_in "$cp_har" 'to:'
pk 'CP3 login route' cp_re "$(cp_one "$(cp_block "$cp_grd" src/routes/auth/login.tsx)")" 'handleAuthRedirect\(context, ?search\)'
for n in hasPasswordResetTokens redirectIfAuthenticated 'auth/email-sent' 'handles token expiration' 'auto refresh' '<Navigate' 'redirectTo'; do
    pk "CP3 gone $n" cp_flat_lacks "$cp_grd" "$n"
done
cp_guard="$(cp_block "$cp_grd" src/components/guards/AuthGuard.tsx)"
for n in 'fallback' 'isLoading' '<State type="loading"'; do pk "CP3 AuthGuard $n" has_in "$cp_guard" "$n"; done
pk 'CP3 AuthGuard does not navigate' cp_no_re "$cp_guard" 'Navigate|useNavigate|redirect'
pk 'CP3 GuestGuard kept' has "$cp_grd" 'GuestGuard'
pk 'CP3 login form not wrapped' cp_no_re "$(cp_code "$cp_grd")" '<GuestGuard[^>]*>[^<]*<LoginPage'
pk 'CP3 supabase bounce' cp_flat_lacks "$cp_sbc" 'would bounce'
pk 'CP3 returnTo keeps the query, said' cp_flat_has "$cp_grd" 'query string included'

# CP4 the Next provider passes the architecture hook, the core one does not as a client file, and
# the Next one has a query client per user.
cp_nx="$WS/cp-next"
mkdir -p "$cp_nx/.claude/skills/patterns"
touch "$cp_nx/.claude/skills/patterns/NEXTJS-ADDON.md"
python3 -I -B "$ROOT/.claude/hooks/project_config.py" defaults >"$cp_nx/.claude/project.json"
cp_write() { # <rel> <content>: the verdict enforce-architecture.py prints on a Write, empty when accepted
    jq -cn --arg f "$cp_nx/$1" --arg c "$2" '{tool_name:"Write",tool_input:{file_path:$f,content:$c}}' \
        | CLAUDE_PROJECT_DIR="$cp_nx" CWK_HOOK_TIMING=0 CWK_HEALTH_LOG=0 python3 "$ROOT/.claude/hooks/enforce-architecture.py"
}
cp_nxraw="$(cp_raw "$cp_hyd" src/app/providers.tsx)"
cp_accepted() { local out; [[ -n "$cp_nxraw" ]] && out="$(cp_write src/app/providers.tsx "$cp_nxraw")" && [[ -z "$out" ]]; }
pk 'CP4 Next provider accepted' cp_accepted
cp_denied() {
    local raw out
    raw="$(cp_raw "$cp_ctx" src/providers/AuthProvider.tsx)" && [[ -n "$raw" ]] \
        && out="$(cp_write src/providers/AuthProvider.tsx "$(printf '"use client";\n%s\n' "$raw")")" \
        && has_in "$out" '"permissionDecision": "deny"' && has_in "$out" 'client-gateway'
}
pk 'CP4 core provider denied as a client file' cp_denied
cp_nxp="$(cp_one "$(cp_block "$cp_hyd" src/app/providers.tsx)")"
pk 'CP4 providers use client' cp_re "$cp_nxp" "[\"']use client[\"']"
for n in 'userId' 'getBrowserQueryClient(userId)' 'isLoading: false'; do pk "CP4 providers $n" has_in "$cp_nxp" "$n"; done
pk 'CP4 keyed by user' cp_re "$cp_nxp" '<QueryClientProvider [^>]*key=\{ ?userId \?\? ["'"'"']guest["'"'"'] ?\}'
pk 'CP4 no state' lacks_in "$cp_nxp" 'useState'
cp_gqc="$(cp_block "$cp_hyd" src/lib/getQueryClient.ts)"
cp_browser="$(cp_one "$(cp_fn "$cp_gqc" getBrowserQueryClient)")"
cp_lets="$(grep -oE '^let [A-Za-z0-9_]+' <<<"$cp_gqc" | awk '{ print $2 }' || true)"
cp_server_first() {
    local n head used=1
    [[ -n "$cp_lets" && "$cp_browser" == *isServer* ]] || return 1
    head="${cp_browser%%isServer*}"
    for n in $cp_lets; do
        if grep -qw -- "$n" <<<"$head"; then return 1; fi
        if grep -qw -- "$n" <<<"${cp_browser#*isServer}"; then used=0; fi
    done
    return "$used"
}
pk 'CP4 server before the browser slot' cp_server_first
pk 'CP4 fresh client on the server' cp_re "$cp_browser" 'isServer\)[ {]*return (makeQueryClient\(\)|new QueryClient\()'
pk 'CP4 new client for a new user' cp_re "$cp_browser" '[!=]== ?userId|userId ?[!=]=='
pk 'CP4 getQueryClient exported' has_in "$cp_gqc" 'export function getQueryClient'
cp_no_slot() {
    local body n
    body="$(cp_fn "$cp_gqc" getQueryClient)" && [[ -n "$body" && -n "$cp_lets" ]] || return 1
    for n in $cp_lets browserClient; do
        if grep -qw -- "$n" <<<"$body"; then return 1; fi
    done
}
pk 'CP4 getQueryClient has no browser branch' cp_no_slot
pk 'CP4 no client file uses getQueryClient' lacks_in "$cp_nxp" 'getQueryClient('
pk 'CP4 session signature' has "$cp_nsc" 'getSessionUser(): Promise<{ id: string } | null>'
pk 'CP4 layout passes userId' has "$cp_nsc" '<Providers userId={'
pk 'CP4 dynamic cost said' grep -qi 'dynamic' "$cp_nsc"
pk 'CP4 context points to Next' has "$cp_ctx" 'nextjs-server-components'
pk 'CP4 providers reset the stores on a new user' cp_re "$cp_nxp" \
    'useLayoutEffect\(\(\) => \{[^}]*resetUserStores\(\);[^}]*\}, ?\[userId\]\)'
# The signed-in layout unmounts on sign-out: a ref is lost with it, a module slot is not.
cp_nxslot="$(cp_block "$cp_hyd" src/app/providers.tsx)"
pk 'CP4 providers last user is a module slot' cp_re "$cp_nxslot" '^let lastUserId: string \| null \| undefined;'
pk 'CP4 providers hold no ref' lacks_in "$cp_nxp" 'useRef'
cp_nxeffect='useLayoutEffect(() => { if (lastUserId !== undefined && lastUserId !== userId) resetUserStores(); lastUserId = userId; }, [userId]);'
pk 'CP4 providers keep the stores on the first mount and for the same user' has_in "$cp_nxp" "$cp_nxeffect"
# A module value is shared between server requests: nothing outside the effect touches it.
cp_nxrest="${cp_nxp/"$cp_nxeffect"/}"
pk 'CP4 providers slot untouched during render' test "$(grep -ow 'lastUserId' <<<"$cp_nxrest" | wc -l)" -eq 1
# A core store copied into Next has no `import.meta.env`; the reset comes after the first render.
cp_nxr_all="$(lc_flat "$cp_nxa/README.md")"
cp_devflag="process.env.NODE_ENV !== 'production'"
pk 'CP4 README store devtools flag' has_in "$cp_nxr_all" "$cp_devflag"
pk 'CP4 README names the Vite-only flag' has_in "$cp_nxr_all" 'import.meta.env.DEV'
pk 'CP4 hydration store devtools flag' cp_flat_has "$cp_hyd" "$cp_devflag"
pk 'CP4 first render may carry the selection' cp_flat_has "$cp_hyd" 'can still carry the previous selection once'
pk 'CP4 the server decides' cp_flat_has "$cp_hyd" "the server's authorization decides"
cp_layouts() { ! grep -rqF '<Providers>{children}' "$cp_nxa"; }
pk 'CP4 no layout without userId' cp_layouts
cp_nxpage="$(cp_one "$(cp_block "$cp_nxa/skills/templates/nextjs-page.md" src/app/layout.tsx)")"
pk 'CP4 page template layout reads the session' cp_re "$cp_nxpage" \
    'async function RootLayout.*await getSessionUser\(\).*<Providers userId=\{'
cp_nxr="$(lc_flat "$cp_nxa/README.md")"
pk 'CP4 README browser client' has_in "$cp_nxr" 'getBrowserQueryClient(userId)'
pk 'CP4 README server client' has_in "$cp_nxr" 'for Server Components only'
pk 'CP4 README no browser singleton' lacks_in "$cp_nxr" 'singleton in the browser'
pk 'CP4 installer names the browser client' has "$ROOT/install.sh" 'getBrowserQueryClient(userId) pour Providers'
pk 'CP4 installer names the server client' cp_flat_has "$ROOT/install.sh" 'getQueryClient pour les Server Components seulement'

# CP5 rows are parsed before they are mapped, and both architecture rules say who owns the row type.
cp_simple="$(cp_sec_code "$cp_feat" '## Simple variant' '## Split variant')"
cp_split="$(cp_sec_code "$cp_feat" '### services/{name}.repository.ts' '## hooks/hooks.ts')"
cp_mapre='(toEntity|toEntities|toItem)([^A-Za-z]|$)'
cp_parsed() { # <function text>: safeParse, then the mapper, and the shared code
    local b="$1" head
    [[ "$b" == *'safeParse('* ]] || return 1
    head="${b%%safeParse(*}"
    cp_no_re "$head" "$cp_mapre" && cp_re "${b#*safeParse(}" "$cp_mapre" && cp_re "$b" "[\"']invalid_response[\"']" \
        && lacks_in "$b" '.filter('
}
for n in getFeatures getFeature createFeature updateFeature; do pk "CP5 simple $n" cp_parsed "$(cp_fn "$cp_simple" "$n")"; done
for n in getAll getById create update; do pk "CP5 split $n" cp_parsed "$(cp_fn "$cp_split" "$n")"; done
cp_featall="$(cp_one "$(cp_code "$cp_feat")")"
pk 'CP5 row schema' has_in "$cp_featall" 'featureRowSchema = z.object('
pk 'CP5 row type from the schema' has_in "$cp_featall" 'type FeatureRow = z.infer<typeof featureRowSchema>'
pk 'CP5 date with offset' cp_re "$cp_featall" 'z\.iso\.datetime\(\{ ?offset: true'
pk 'CP5 no String() cast' lacks "$cp_feat" 'String(row.'
cp_gw="$(cp_sec_code "$cp_feat" '### services/{name}.gateway.ts' '### services/{name}.mapper.ts')"
pk 'CP5 gateway returns unknown' has_in "$cp_gw" 'GatewayResponse<unknown'
pk 'CP5 gateway declares no row' cp_no_re "$cp_gw" '(interface|type) FeatureRow|GatewayResponse<FeatureRow'
cp_map="$(cp_sec_code "$cp_feat" '### services/{name}.mapper.ts' '### services/{name}.repository.ts')"
pk 'CP5 mapper typed' has_in "$cp_map" 'row: FeatureRow'
pk 'CP5 mapper takes the schema type' cp_re "$cp_map" "from [\"']\.\./types/schemas[\"']"
cp_sbrepo="$(cp_block "$cp_sbc" features/items/services/items.repository.ts)"
pk 'CP5 supabase getItems' cp_parsed "$(cp_fn "$cp_sbrepo" getItems)"
cp_sball="$(cp_one "$(cp_code "$cp_sbc")")"
pk 'CP5 supabase schema' has_in "$cp_sball" 'itemRowSchema'
pk 'CP5 supabase missing column' has_in "$cp_sball" 'satisfies z.ZodType<ItemRow>'
pk 'CP5 supabase wider column' has_in "$cp_sball" 'satisfies z.infer<typeof itemRowSchema>[]'
pk 'CP5 supabase no hand-written row' cp_no_re "$cp_sball" 'interface ItemRow'
pk 'CP5 supabase gateway rows' has_in "$cp_sball" 'Promise<ItemRow[]>'
for cp_f in "$ROOT/.claude/rules/02-architecture.md" "$cp_nxa/rules/02-architecture.md"; do
    pk "CP5 row owner ${cp_f#"$ROOT"/}" has_in "$(grep -F '| `*.gateway.ts`' "$cp_f" || true)" 'schemas.ts'
done

# CP6 a failed read is db_error, a missing row is not found.
cp_after() { # <text> <marker> <needle>: the needle is in the statement that follows the marker
    local rest="${1#*"$2"}"
    [[ "$rest" != "$1" ]] && has_in "${rest%%;*}" "$3"
}
cp_get="$(cp_fn "$cp_simple" getFeature)"
pk 'CP6 simple failed read' cp_after "$cp_get" 'if (error)' 'db_error'
pk 'CP6 simple missing row' cp_after "$cp_get" 'if (!data)' 'not_found'
pk 'CP6 simple update of a missing row' cp_after "$(cp_fn "$cp_simple" updateFeature)" 'if (!data)' 'not_found'
cp_byid="$(cp_fn "$cp_split" getById)"
pk 'CP6 split failed read' cp_after "$cp_byid" 'if (error)' 'db_error'
pk 'CP6 split missing row' cp_after "$cp_byid" 'if (!data)' 'not_found'
# A REST client that reports a 404 as an error must not reach `db_error`.
cp_404='404 on a single-row read'
pk 'CP6 simple says where a 404 goes' has_in \
    "$(section "$cp_feat" '## Simple variant' '## Split variant' | tr -s ' \n' '  ' || true)" "$cp_404"
pk 'CP6 split says where a 404 goes' has_in \
    "$(section "$cp_feat" '### services/{name}.gateway.ts' '### services/{name}.mapper.ts' | tr -s ' \n' '  ' || true)" "$cp_404"
pk 'CP6 FastAPI points to it' cp_re "$(lc_flat "$ROOT/addons/fastapi/README.md")" "$cp_404.{0,200}templates/feature\.md"

# CP7 invalid_response is a canonical code, never retried, with its own message.
cp_lib="$cp_tpl/lib-core.md"
pk 'CP7 code union' has_in "$(section "$cp_lib" 'export type ServiceErrorCode' ';' || true)" '| "invalid_response"'
for cp_f in "$cp_lib" "$cp_hyd"; do
    pk "CP7 never retried ${cp_f##*/}" has_in "$(section "$cp_f" 'const NON_RETRYABLE' ']);' || true)" '"invalid_response"'
done
pk 'CP7 message key' grep -Eq '^ *invalid_response:' "$cp_pat/feedback.md"
pk 'CP7 message' has "$cp_pat/feedback.md" 'La réponse du serveur est illisible. Rechargez la page.'
cp_no_seven() { ! grep -qiw 'seven' "$cp_pat/feedback.md"; }
pk 'CP7 count of codes' cp_no_seven

# CP8 the compiler goes through the preset.
cp_toolf="$(lc_flat "$cp_tool")"
pk 'CP8 plugins' cp_re "$cp_toolf" 'react\(\), ?babel\(\{ ?presets: ?\[ ?reactCompilerPreset\(\)'
for n in '@rolldown/plugin-babel' '@babel/core@^7.29.0' 'babel-plugin-react-compiler' '@types/babel__core' 'react/compiler-runtime'; do
    pk "CP8 $n" has_in "$cp_toolf" "$n"
done
cp_old_babel() {
    ! grep -rqE 'react\( *\{ *babel' "$cp_sk" "$ROOT/.claude/rules" "$ROOT/.claude/guides" "$ROOT/.claude/commands" \
        "$ROOT/.claude/agents" "$ROOT/addons" "$ROOT/templates" "$ROOT/docs/ADAPTATION.md"
}
pk 'CP8 no react({ babel' cp_old_babel
# `main.tsx` imports `routeTree.gen`: the router plugin generates it, before the React plugin.
pk 'CP8 router plugin installed' cp_re "$cp_toolf" 'pnpm add -D [^`]*@tanstack/router-plugin'
pk 'CP8 router plugin imported' has_in "$cp_toolf" 'import { tanstackRouter } from "@tanstack/router-plugin/vite"'
pk 'CP8 router plugin before react' cp_re "$cp_toolf" 'plugins: \[ ?tanstackRouter\(\{ ?target: "react" ?\}\), ?react\(\)'

# CP9 Node floor statements say 22.13+; a quoted package range (^, >=) is not a floor.
cp_old_floor() { ! grep -qE '(^|[^0-9.^=>~])(20\.(9|19|x)|22\.12)([^0-9]|$)|Node 20\+' "$1"; }
for n in .claude/rules/01-stack.md .claude/skills/templates/ci.md .claude/skills/templates/tooling-config.md \
    templates/github/ci.yml templates/github/deploy.yml addons/supabase/rules/01-stack.md addons/nextjs/rules/01-stack.md \
    addons/nextjs/github/ci.yml addons/nextjs/skills/templates/ci.md addons/nextjs/skills/templates/tooling-config.md \
    docs/research-cache/impeccable.md; do
    pk "CP9 $n" cp_old_floor "$ROOT/$n"
done
for n in .claude/rules/01-stack.md .claude/skills/templates/ci.md templates/github/ci.yml addons/supabase/rules/01-stack.md \
    addons/nextjs/rules/01-stack.md docs/research-cache/impeccable.md; do
    pk "CP9 22.13 in $n" has "$ROOT/$n" '22.13'
done
pk 'CP9 Next floor reason' has "$cp_nxa/rules/01-stack.md" '22.13+ (ESLint 10)'

# CP10 the lint script fails on a warning; ship and CI keep the bare command.
for cp_f in "$cp_tool" "$ROOT/docs/ADAPTATION.md"; do
    pk "CP10 script ${cp_f##*/}" has "$cp_f" '"lint": "eslint . --max-warnings=0"'
done
pk 'CP10 ship bare' grep -Eq '^pnpm lint( +#.*)?$' "$SHIP"
for cp_f in "$ROOT/templates/github/ci.yml" "$cp_nxa/github/ci.yml"; do
    pk "CP10 CI bare ${cp_f#"$ROOT"/}" grep -Eq '^ +run: pnpm lint$' "$cp_f"
done

# CP11 an icon-only button is owned by the review, not by the lint.
pk 'CP11 not caught' grep -Eiq '^\|[^|]*\|[^|]*icon-only' "$cp_tool"
cp_not_in_caught() { ! grep -Eiq '^\|[^|]*icon-only' "$cp_tool"; }
pk 'CP11 not in Caught' cp_not_in_caught
cp_ui="$ROOT/.claude/guides/review/ui.md"
pk 'CP11 lint claim' cp_flat_lacks "$cp_ui" 'unnamed icon button) are already build'
cp_item="$(awk 'function flush() { if (tolower(item) ~ /icon-only/) print item; item = "" }
    /^- \[/ || /^#/ { flush() } { item = item " " $0 } END { flush() }' "$cp_ui")"
pk 'CP11 review owns it, Major' has_in "$cp_item" 'Major'

# CP12 the filter example can fail: a row that does not match first, then one read of all rows.
cp_spec="$(cp_one "$(section "$cp_sk/e2e-playwright/SKILL.md" 'test("filtering' '```' | cp_nocomment || true)")"
cp_before="${cp_spec%%.fill(*}"
cp_later="${cp_spec#*.fill(}"
pk 'CP12 results region' cp_re "$cp_spec" "getByRole\([\"']region"
pk 'CP12 listitem rows' cp_re "$cp_spec" "getByRole\([\"']listitem[\"']"
pk 'CP12 no table rows' cp_no_re "$cp_spec" "getByRole\([\"']row[\"']"
pk 'CP12 waits for a row that does not match' cp_re "$cp_before" 'hasNot(Text)?:.*toBeVisible\(\)|toBeVisible\(\).*hasNot(Text)?:'
pk 'CP12 polls after the fill' cp_re "$cp_later" 'expect\.poll\(|\.toPass\('
pk 'CP12 one read' test "$(grep -oE '\.all(InnerTexts|TextContents)\(\)' <<<"$cp_later" | wc -l)" -eq 1
pk 'CP12 at least one row' has_in "$cp_later" '.length'
pk 'CP12 every row matches' has_in "$cp_later" '.every('

# CP13 /app is active only on itself.
cp_shell="$(cp_one "$(cp_block "$cp_tpl/page.md" src/components/layouts/AppShell.tsx)")"
cp_home="$(grep -oE '<Link [^>]*to="/app"[^>]*>' <<<"$cp_shell" || true)"
pk 'CP13 exact' has_in "$cp_home" 'exact: true'
pk 'CP13 search ignored' has_in "$cp_home" 'includeSearch: false'
pk 'CP13 only /app is exact' test "$(grep -oF 'exact: true' <<<"$cp_shell" | wc -l)" -eq 1
pk 'CP13 no activeProps' lacks "$cp_tpl/page.md" 'activeProps={{'

# CP14 the Minors. P-01 router rows.
for n in forms.md fixtures.md; do
    pk "CP14 P-01 $n" grep -Eq "^\|.*[\`/]${n//./\\.}\`" "$cp_sk/project-rules/SKILL.md"
done
# P-05, P-13, P-16 the login form and its test.
cp_form="$(cp_one "$(section "$cp_pat/forms.md" '## Basic setup' '## With mutation' || true)")"
for n in 'type="password"' "register('password')" 'Mot de passe</label>' 'Se connecter'; do
    pk "CP14 P-05 forms $n" has_in "$(tr '"' "'" <<<"$cp_form")" "$(tr '"' "'" <<<"$n")"
done
pk 'CP14 P-05 data only' cp_re "$cp_form" 'handleSubmit\(\(([A-Za-z]+)\) => onSubmit\([A-Za-z]+\)\)'
pk 'CP14 P-13 Promise<void>' cp_re "$cp_form" 'onSubmit: \([^)]*\) => Promise<void>'
pk 'CP14 P-16 schema path' cp_re "$cp_form" "from [\"'][^\"']*types/schemas[\"']"
pk 'CP14 P-16 old path' lacks_in "$cp_form" '@/lib/schemas/auth'
pk 'CP14 P-16 slot fallback' lacks "$cp_pat/forms.md" '`src/features/<f>/schemas`'
# A submit before hydration is the browser's own: a GET would put the password in the URL.
pk 'CP14 S5 login form posts' has_in "$cp_form" '<form method="post" onSubmit='
# The wiring catches the refused login: `mutateAsync` rejects, the mutation keeps the error.
pk 'CP14 login wiring catches' has "$cp_pat/forms.md" 'login.mutateAsync(data).catch(() => undefined)'
pk 'CP14 login wiring shows the error' has "$cp_pat/forms.md" '<FormError error={login.error} />'
pk 'CP14 FormError is beside the form' lacks "$cp_pat/forms.md" 'Rendered inside the form'
cp_tform="$(section "$cp_pat/tests.md" '## Form' '## Component' || true)"
pk 'CP14 P-05 test password label' has_in "$cp_tform" '/mot de passe/i'
pk 'CP14 P-05 test button' grep -qi '/se connecter/i' <<<"$cp_tform"
pk 'CP14 P-05 old selectors' cp_no_re "$cp_tform" '/(password|submit)/i'
# P-07, P-09, NEW-2 the URL search.
pk 'CP14 P-07 schema exported' has "$cp_pat/url-state.md" 'export const itemsSearchSchema'
cp_schema="$(cp_one "$(section "$cp_pat/url-state.md" 'const itemsSearchSchema' '});' | cp_nocomment || true)")"
cp_defaults() {
    local c d
    c="$(grep -oF '.catch(' <<<"$cp_schema" | wc -l)"
    d="$(grep -oE '\.default\([^()]*\)[[:space:]]*\.catch\(' <<<"$cp_schema" | wc -l)"
    [[ "$c" -ge 3 && "$c" -eq "$d" ]]
}
pk 'CP14 NEW-2 default before catch' cp_defaults
cp_debounce() { # one code block holds the local value, the timer and its cleanup
    awk '/^```/ { if (code && b ~ /useState/ && b ~ /setTimeout/ && b ~ /clearTimeout/ && b ~ /replace: true/) ok = 1
            code = !code; b = ""; next } code { b = b "\n" $0 } END { exit !ok }' "$cp_pat/url-state.md"
}
pk 'CP14 P-09 debounced block' cp_debounce
# P-08 the automock is reset.
pk 'CP14 P-08 resetAllMocks' has_in "$(section "$cp_pat/tests.md" '## Repository / services' '## Mapper' || true)" 'vi.resetAllMocks()'
# P-10 the reason for typed paths, in both files.
pk 'CP14 P-10 guards' cp_flat_lacks "$cp_grd" 'so a plain `string` does not compile'
pk 'CP14 P-10 react-query' cp_flat_lacks "$cp_pat/react-query.md" 'a built string fails'
# P-11 the redirect check resolves the URL; P-12, N-02, NEW-1 the filters are kept.
cp_valid="$(cp_fn "$cp_ru" isValidInternalRedirect)"
for n in 'URL.canParse(' 'new URL(' '.origin' '.pathname'; do pk "CP14 P-11 $n" has_in "$cp_valid" "$n"; done
for n in / // /auth/; do pk "CP14 P-11 startsWith $n" cp_re "$cp_valid" "startsWith\([\"']${n}[\"']\)"; done
pk 'CP14 P-12 pathname only' cp_flat_lacks "$cp_grd" 'location.pathname'
pk 'CP14 N-02 href' cp_no_re "$(lc_flat "$cp_grd")" 'to: safeRedirectTarget|navigate\(\{ ?to:'
pk 'CP14 NEW-1 typed redirectTo' cp_flat_lacks "$cp_grd" "LinkProps['to']"
pk 'CP14 P-12 router mock href' cp_re "$(lc_flat "$cp_tpl/fixtures.md")" 'useLocation: \(\) => \(\{[^}]*href:'
# P-06, P-18 the scaffolded spine.
cp_doclen() { awk '/\/\*\*/ { s = NR } s && /\*\// { if (NR - s + 1 > 10) bad = 1; s = 0 } END { exit bad }' "$cp_lib"; }
pk 'CP14 P-06 JSDoc within 10 lines' cp_doclen
pk 'CP14 P-06 copy note' grep -qi 'drop the snippet comments' "$cp_lib"
pk 'CP14 P-18 feedback' cp_flat_lacks "$cp_pat/feedback.md" 'an **`unknown`**'
pk 'CP14 P-18 lib-core' lacks "$cp_lib" 'callback receives `unknown`'
# P-14 the test packages are installed.
cp_installs() { # <file> <package regex>: on a `pnpm add -D` line, continuations joined
    local lines
    lines="$(sed -e ':a' -e '/\\$/{N;s/\\\n/ /;ba' -e '}' "$1" | grep -E '^pnpm add -D ' || true)"
    cp_re "$lines" "$2"
}
for cp_f in "$cp_tool" "$ROOT/docs/ADAPTATION.md"; do
    pk "CP14 P-14 user-event ${cp_f##*/}" cp_installs "$cp_f" '@testing-library/user-event'
    pk "CP14 P-14 react ${cp_f##*/}" cp_installs "$cp_f" '@testing-library/react([^-a-z]|$)'
done
# P-15 the login path.
pk 'CP14 P-15 login path' lacks "$cp_pat/zustand.md" "'/login'"
# P-17 names that exist, and a disabled detail.
cp_rq="$(cp_code "$cp_pat/react-query.md")"
pk 'CP14 P-17 useItemName enabled' has_in "$(cp_fn "$cp_rq" useItemName)" 'enabled'
cp_members="$(sed -n '/^export const itemKeys = {/,/^};/s/^ *\([A-Za-z]*\):.*/\1/p' <<<"$cp_rq")"
pk 'CP14 P-17 factory read' test -n "$cp_members"
while read -r n; do
    pk "CP14 P-17 itemKeys.$n" grep -qx -- "$n" <<<"$cp_members"
done < <(grep -oE 'itemKeys\.[A-Za-z]+' "$cp_pat/react-query.md" | sed 's/.*\.//' | sort -u)
# P-20 installed file names.
for n in react-query.md msw.md; do pk "CP14 P-20 $n" lacks "$cp_pat/$n" 'addons/'; done
pk 'CP14 P-20 realtime' has "$cp_pat/react-query.md" 'realtime.md'
pk 'CP14 P-20 msw-supabase' has "$cp_pat/msw.md" 'msw-supabase.md'
# C-04 the review wording holds on Next too.
cp_cr="$(awk '/^- \[/ { on = /filter, sort, page or active tab/ } on' "$ROOT/.claude/guides/review/correctness.md" | tr -s ' \n' '  ')"
cp_neutral() { [[ -n "$cp_cr" ]] && { lacks_in "$cp_cr" 'validateSearch' || cp_re "$cp_cr" 'searchParams|Next'; }; }
pk 'CP14 C-04 neutral wording' cp_neutral
# NEW-3 no text says that lint reports every bail-out, and tests are not said to cover the compiler.
for n in .claude/rules/01-stack.md addons/nextjs/rules/01-stack.md addons/supabase/rules/01-stack.md \
    .claude/guides/00-project.md .claude/guides/01-stack.md .claude/guides/03-conventions.md \
    .claude/skills/templates/ci.md addons/nextjs/skills/templates/tooling-config.md; do
    cp_t="$(sed 's/^>//' "$ROOT/$n" | tr -d '*' | tr -s ' \n' '  ')"
    pk "CP14 NEW-3 $n" grep -qi 'some bail-outs are silent' <<<"$cp_t"
    pk "CP14 NEW-3 old claim $n" cp_no_re "$cp_t" 'bail-outs are red lint findings'
done
pk 'CP14 NEW-3 uncompiled tests' grep -qi 'uncompiled' "$cp_tool"
# NEW-4 no pointer to a note that is not there.
cp_oxc() { cp_no_re "$cp_toolf" 'plugin-react-oxc.{0,160}01-stack' || grep -Fq 'plugin-react-oxc' "$STACK"; }
pk 'CP14 NEW-4 oxc pointer' cp_oxc
# CP15 what the proof app found: a lint block that crashes, a helper and a route that do not compile.
for cp_f in "$cp_tool" "$cp_nxa/skills/templates/tooling-config.md"; do
    cp_lint="$(cp_code "$cp_f")"
    pk "CP15 lint asks for no types ${cp_f#"$ROOT"/}" cp_no_re "$cp_lint" 'typecheck: true'
    pk "CP15 expectTypeOf is an assertion ${cp_f#"$ROOT"/}" cp_re "$(cp_one "$cp_lint")" '"vitest/expect-expect": ?\[ ?"error", ?\{ ?assertFunctionNames: ?\[[^]]*"expect"[^]]*"expectTypeOf"'
done
pk 'CP15 render keeps its type' cp_no_re "$(cp_code "$cp_tpl/fixtures.md")" '\.\.\.render\('
pk 'CP15 route imports its page' cp_re "$(cp_block "$cp_pat/url-state.md" src/routes/app/items.tsx)" 'import \{ ItemsPage \} from'
pk 'CP15 test file ignored by the route generator' has "$cp_pat/url-state.md" 'src/routes/app/-items.test.ts'
pk 'CP15 copy without snippet comments' cp_flat_has "$cp_sk/project-rules/SKILL.md" 'drop the snippet comments'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'CP1-CP15: failing, see above' >&2; exit 1; }

# RP1-RP10 (docs/work/retire-prompts/plan.md): the commands that duplicated the loop are gone, their own rules are not.
rp_flat() { tr -s ' \n' '  ' <"$1"; echo; }
rp_has() { local f="$1" t n; shift; t="$(rp_flat "$f")"; for n in "$@"; do has_in "$t" "$n" || { echo "  missing: $n" >&2; return 1; }; done; }
rp_part() { section "$@" | tr -s ' \n' '  ' || true; }
rp_shipped() { # every file a project or a reader gets; the suites and the installer's list aside
    find "$ROOT/.claude" "$ROOT/addons" "$ROOT/templates" -type f \( -name '*.md' -o -name '*.py' -o -name '*.sh' -o -name '*.json' -o -name '*.yml' \) \
        ! -name 'test-*' ! -name 'test_*' ! -path '*/worktrees/*' ! -path '*/kit-backup/*' ! -path '*/overlays/*' ! -name '.loop-record.json' ! -name 'settings.local.json'
    printf '%s\n' "$ROOT/README.md" "$ROOT/CLAUDE.md" "$ROOT/AGENTS.md" "$ROOT/docs/Claude_Workflows.md" "$ROOT/docs/ADAPTATION.md" "$ROOT/docs/RATIONALE.md"
}
rp_absent() { # <regex>: in no shipped file
    local hits
    hits="$(rp_shipped | tr '\n' '\0' | xargs -0 grep -nE -- "$1" /dev/null || true)"
    [[ -z "$hits" ]] || { printf '%s\n' "$hits" | cut -c1-200 >&2; return 1; }
}
rp_end='([^a-z-]|$)'
for n in audit crud deps-audit endpoint middleware model rag service sse-stream test; do
    pk "RP1 /backend:$n" rp_absent "/backend:$n$rp_end"
    pk "RP1 commands/backend/$n.md" rp_absent "commands/backend/$n\.md"
done
for n in bmad:dev bmad:qa refactor:types; do pk "RP1 /$n" rp_absent "/$n$rp_end"; done
for n in bmad/dev bmad/qa refactor/types; do pk "RP1 $n.md" rp_absent "$n\.md"; done

# RP2 the stream and the middlewares are patterns, reachable, and usable without the rag-* files.
rp_fa_readme="$ROOT/addons/fastapi/README.md"
rp_rule="$ROOT/addons/fastapi/rules/07-backend.md"
for n in sse-stream middleware; do
    rp_f="$fa_pat/$n.md"
    pk "RP2 $n is a pattern" grep -Eq '^# ' "$rp_f"
    pk "RP2 $n has no frontmatter" test "$(head -1 "$rp_f" 2>/dev/null)" != '---'
    pk "RP2 $n takes no argument" lacks "$rp_f" 'ARGUMENTS'
    pk "RP2 $n routed" has "$rp_rule" "patterns/$n.md"
    pk "RP2 $n in the README" has "$rp_fa_readme" "skills/patterns/$n.md"
done
rp_code="$(awk '/^```/ { code = !code; next } code' "$fa_pat/sse-stream.md" 2>/dev/null || true)"
pk 'RP2 error then done' in_order "$rp_code" 'except Exception' "'type': 'error'" "'type': 'done'"
pk 'RP2 no yield in a finally' rp_has "$fa_pat/sse-stream.md" 'Never `yield` from a `finally`' 'GeneratorExit' 'X-Accel-Buffering' "'type': 'progress'"
pk 'RP2 CORS added last' in_order "$(awk '/^```/ { code = !code; next } code' "$fa_pat/middleware.md" 2>/dev/null || true)" \
    'add_middleware(RequestLoggingMiddleware)' 'add_middleware(RateLimitMiddleware' 'add_middleware(CORSMiddleware, ...)'
pk 'RP2 middleware caveats' rp_has "$fa_pat/middleware.md" 'per process' 'client-supplied' 'BaseHTTPMiddleware` also breaks streaming' 'fastapi-auth.md'
rp_norag="$(rp_part "$rp_fa_readme" 'Not a RAG app?' '## Traps')"
pk 'RP2 non-RAG line' in_order "$rp_norag" 'two `rag-*.md` patterns' '/backend:rag-audit'
pk 'RP2 non-RAG line, old wording' lacks_in "$rp_norag" 'two `rag*` commands'

# RP3-RP5 the rules of the deleted commands live in the template and the patterns.
pk 'RP3 write order' in_order "$(rp_part "$fa_ep" '## Write order' '---')" 'models/' '__init__.py' 'schemas/' 'tests/services/' 'seen failing' \
    'services/' 'api/' 'autogenerate' 'downgrade' 'tests/api/'
pk 'RP4 model rules' rp_has "$fa_pat/fastapi-architecture.md" 'empty revision' '`back_populates`, never `backref`' 'never bare `String`' 'does not cover a filtered list'
pk 'RP4 service package' rp_has "$fa_pat/fastapi-architecture.md" 'terminal state on every error path' 'never instantiated inline'
rp_py="$fa_pat/pytest-backend.md"
pk 'RP5 case tables' in_order "$(rp_part "$rp_py" '## What to cover' '## Conventions')" 'Validation | 422' 'Isolation |' 'Pagination |' 'Empty |' \
    'raises `NotFoundError`' 'Edge cases |' 'External calls |'
pk 'RP5 added case' rp_has "$rp_py" 'test_b<n>_{action}_{scenario}' 'next free `B` id' 'without opening the module'
pk 'RP5 package pairing' rp_has "$rp_py" 'tests/services/export/test_pipeline.py' 'app/services/export/pipeline.py'
pk 'RP5 rag index side' rp_has "$fa_pat/rag-ingestion.md" '## Where a change lands' '`chunking.py`' 'half the corpus' '429/503/timeout'
pk 'RP5 rag query side' rp_has "$fa_pat/rag-chat.md" '## Where a change lands' '`services/search.py`' '/backend:rag-audit' 'falls back to the original question'

# RP6 one security command: everything, one route, or the dependencies.
rp_sec="$ROOT/addons/fastapi/commands/backend/security.md"
pk 'RP6 scopes' rp_has "$rp_sec" 'one route or service' '`dependencies`' 'everything'
pk 'RP6 from audit' rp_has "$rp_sec" '### Errors' '### Layering' '### Tests' 'not just GET' 'the same tenant-checked read' '## Not verified'
pk 'RP6 from deps-audit' rp_has "$rp_sec" '`python-jose`' '`pycrypto`' '#### Licences' '#### Ghosts' '#### Maintenance' 'Never upgrade' 'uv tree --outdated'
rp_auditor="$ROOT/.claude/agents/security-auditor.md"
rp_heads="$(section "$rp_auditor" '| Surface | Sections |' 'A Python backend without' \
    | awk -F'|' 'NR > 2 && NF > 3 { print $3 }' | tr ',' '\n' | sed 's/^ *//; s/ *$//' | sed '/^$/d' | sort -u)" || rp_heads=''
pk 'RP6 heading list not empty' test -n "$rp_heads"
while IFS= read -r n; do [[ -z "$n" ]] || pk "RP6 heading $n" grep -Fxq "### $n" "$rp_sec"; done <<<"$rp_heads"
pk 'RP6 data-exposure reads Errors' grep -Eq '^\|[^|]*`data-exposure`[^|]*\|[^|]*Errors' "$rp_auditor"
# The cap covers the body: Claude Code removes the `paths:` header before loading.
rule_body_lines() { awk 'NR == 1 && $0 == "---" { head = 1; next } head && $0 == "---" { head = 0; next } !head' "$1" | wc -l; }
pk 'RP6 rule budget' test "$(rule_body_lines "$rp_rule")" -le 145
pk 'RP6 rule has a body' test "$(rule_body_lines "$rp_rule")" -gt 100

# RP7 a story has no state, and no section, that nothing writes.
pk 'RP7 Dev Agent Record' rp_absent 'Dev Agent Record'
pk 'RP7 QA Results' rp_absent 'QA Results'
pk 'RP7 Review state' rp_absent '(InProgress`?/`?Review|InProgress → Review|`Review` (mean|↔)|and `Review`|Status` to `Review`|Status Review)'
pk 'RP7 states' has "$ROOT/.claude/commands/bmad/sm.md" 'Draft → Approved → InProgress → Done, or Dropped'
pk 'RP7 InProgress writer' has "$ROOT/.claude/commands/loop/orchestrate.md" '`Status` → `InProgress`'
pk 'RP7 Done writer' grep -Eq 'Status.*Done' "$ROOT/.claude/commands/loop/ship.md"
pk 'RP7 Draft writer' rp_has "$ROOT/.claude/commands/bmad/sm.md" 'All stories stay `Draft`'
pk 'RP7 Approved writer' rp_has "$ROOT/.claude/commands/stories/review.md" 'drop at step 4** `Approved`'
pk 'RP7 Dropped writer' rp_has "$ROOT/.claude/commands/stories/review.md" 'becomes `Dropped`'

# RP8 what only /bmad:dev and /bmad:qa checked.
rp_ready="$(rp_part "$ROOT/.claude/commands/loop/orchestrate.md" '3. **FEATURE READY check**' '4. **Take the entry**')"
pk 'RP8 draft story' has_in "$rp_ready" 'A story whose `Status` is `Draft`, `Done` or `Dropped` stops and asks, board or not'
pk 'RP8 untested criterion' rp_has "$ROOT/.claude/guides/review/correctness.md" 'not observable, or observable but untested, is a finding'
pk 'RP8 fixtures reused' rp_has "$ROOT/addons/fastapi/skills/patterns/pytest-backend.md" 'Read `tests/conftest.py` first' 'never clone one'
pk 'RP8 scope' rp_has "$ROOT/.claude/guides/review/correctness.md" '**Nothing beyond the entry:**' 'no acceptance criterion and no plan line asks for'

# RP9 /refactor:split covers Python and the frozen layers.
rp_split="$ROOT/.claude/commands/refactor/split.md"
pk 'RP9 thresholds' rp_has "$rp_split" '02-architecture.md' '07-backend.md'
pk 'RP9 Python' rp_has "$rp_split" '`__init__.py`' 'python -m pytest'
pk 'RP9 frozen' rp_has "$rp_split" 'never edited, moved or renamed' 're-export' '.claude/.tdd-unfrozen' 'stop and report'

# RP10 the counts written in the docs are the number of files.
rp_core="$(find "$ROOT/.claude/commands" -name '*.md' | wc -l)"
rp_back="$(find "$ROOT/addons/fastapi/commands/backend" -name '*.md' | wc -l)"
rp_fork="$(grep -rlE '^context: fork' "$ROOT/addons/fastapi/commands" | wc -l)"
pk 'RP10 README head' has "$ROOT/README.md" "$rp_core commands, 14 subagents"
pk 'RP10 README tree' has "$ROOT/README.md" "$rp_core slash commands"
pk 'RP10 RATIONALE' has "$ROOT/docs/RATIONALE.md" "**Commands** ($rp_core,"
pk 'RP10 RATIONALE tree' has "$ROOT/docs/RATIONALE.md" "# $rp_core slash commands"
pk 'RP10 backend' has "$ROOT/docs/Claude_Workflows.md" "$rp_back commandes \`/backend:*\`"
pk 'RP10 forks' has "$rp_fa_readme" "which all $rp_fork addon commands carry"
[[ "$PK_FAIL" -eq 0 ]] || { echo 'RP1-RP10: failing, see above' >&2; exit 1; }

# SM1-SM12 (docs/work/supabase-stack-minors/plan.md): the Supabase stack rule, and the audit's last defects.
sm_lacks() { local f="$1" t n; shift; t="$(rp_flat "$f")"; for n in "$@"; do lacks_in "$t" "$n" || { echo "  still there: $n" >&2; return 1; }; done; }
sm_sup="$ROOT/addons/supabase"
sm_sp="$sm_sup/skills/patterns"

# SM1 the Supabase stack rule replaces the core one: it says the same thing on everything they share.
sm_rule="$sm_sup/rules/01-stack.md"
sm_rows="$(grep -E '^\| [A-Z]' "$STACK" | grep -vE '^\| (Backend|Question) ' | sed '/^| Where does/,$d')"
pk 'SM1 core rows found' test "$(wc -l <<<"$sm_rows")" -ge 8
while IFS= read -r n; do pk "SM1 row $n" grep -Fxq -- "$n" "$sm_rule"; done <<<"$sm_rows"
sm_shared="$(section "$STACK" 'Motion is the default' '## The data client' || true)"
pk 'SM1 core paragraphs found' has_in "$sm_shared" 'Settled external facts live only in'
pk 'SM1 same paragraphs' test "$sm_shared" = "$(section "$sm_rule" 'Motion is the default' '## The data client' || true)"
pk 'SM1 composition root' grep -Eq '^\| Which files may import it\? \|.*composition root' "$sm_rule"

# SM2 short, routed, and nothing the old rule alone said is lost.
pk 'SM2 length' test "$(wc -l <"$sm_rule")" -le 90
pk 'SM2 no copy claim' sm_lacks "$sm_rule" 'verbatim'
for n in supabase-client rls storage realtime 'edge-function*' msw-supabase; do pk "SM2 route $n" has "$sm_rule" "$n.md"; done
pk 'SM2 secret key row' grep -Eq '^\| Secret .*bypasses RLS' "$sm_rule"
pk 'SM2 markers' test "$(grep -c '<!-- FILL' "$sm_rule")" -eq 2
pk 'SM2 key names' rp_has "$sm_sp/edge-function.md" 'SUPABASE_ANON_KEY' 'SUPABASE_SERVICE_ROLE_KEY' 'SUPABASE_PUBLISHABLE_KEYS' \
    'SUPABASE_SECRET_KEYS' '`SUPABASE_PUBLISHABLE_KEY`' '`SUPABASE_SECRET_KEY`' 'supabase status'
pk 'SM2 no pointer back' sm_lacks "$sm_sp/edge-function.md" 'see `.claude/rules/01-stack.md`'
sm_core="$(sed -nE '1s/.*budget: ([0-9]+) lines.*/\1/p' "$STACK")"
sm_add="$(($(sed -nE '1s/.*addon \+([0-9]+).*/\1/p' "$sm_rule") + $(sed -nE '1s/.*addon \+([0-9]+).*/\1/p' "$sm_sup/rules/06-database.md")))"
pk 'SM2 core budget read' test "$sm_core" -gt 0
pk 'SM2 README figure' rp_has "$ROOT/README.md" "and Supabase $sm_add."
pk 'SM2 dead heading' rp_absent 'Version floors that are not cosmetic'
pk 'SM2 dead heading, wrapped' sm_lacks "$ROOT/.claude/skills/templates/lib-core.md" '(`01-stack.md`, "'

# SM3 the shown sign-in keeps no password, and logs no provider error.
sm_login="$(cp_one "$(cp_fn "$(cp_code "$cp_pat/forms.md")" useLogin)")"
pk 'SM3 login mutation' in_order "$sm_login" 'useMutation({' 'authRepository.signIn(' 'gcTime: 0'
pk 'SM3 why' rp_has "$cp_pat/forms.md" 'the password stays in the mutation cache' '`resetQueries()` never empties it'
sm_sbrepo="$(cp_block "$cp_sbc" features/auth/services/auth.repository.ts)"
for n in getSession signIn signOut; do
    pk "SM3 core $n logs a label" cp_no_re "$(cp_one "$(cp_fn "$cp_repo" "$n")")" '", error\)'
    pk "SM3 supabase $n logs a label" cp_no_re "$(cp_one "$(cp_fn "$sm_sbrepo $cp_sbcode" "$n")")" "', error\)"
done
pk 'SM3 auditor' rp_has "$ROOT/.claude/agents/security-auditor.md" "on the provider's user-change branch" '`gcTime: 0`'
pk 'SM3 auditor, old place' sm_lacks "$ROOT/.claude/agents/security-auditor.md" '(or the equivalent) on the sign-out path'

# SM4 nothing of the previous user comes back: an optimistic snapshot, another tab, a loader, a persisted store.
sm_opt="$(cp_one "$(cp_fn "$(cp_code "$cp_pat/react-query.md")" useUpdateItem)")"
pk 'SM4 optimistic value kept' cp_re "$sm_opt" 'const optimistic = queryClient\.setQueryData'
pk 'SM4 restore checks it' cp_re "$sm_opt" 'getQueryData\(key\) === context\.optimistic'
sm_get="$(cp_one "$(cp_fn "$cp_repo" getSession)")"
pk 'SM4 compares with the announced user' cp_re "$sm_get" 'userId !== null && userId !== announced && events === startedAt'
pk 'SM4 then notifies' in_order "$sm_get" 'announced === undefined' 'userId !== announced' 'notify(parsed.data)'
sm_sub="$(cp_fn "$cp_repo" subscribeToAuthState)"
pk 'SM4 re-read when visible' in_order "$sm_sub" 'visibilityState === "visible"' 'getSession()' 'addEventListener("visibilitychange"' \
    'removeEventListener("visibilitychange"'
pk 'SM4 loaders' rp_has "$cp_pat/react-query.md" 'never from `useLoaderData`'
sm_owner="$(cp_one "$(cp_code "$cp_pat/zustand.md")")"
pk 'SM4 persisted store owner' cp_re "$sm_owner" 'ownerId !== null && s\.ownerId === userId'

# SM5 no body without a limit, no raw error text stored or returned.
sm_wh="$(cp_code "$sb_hook")"
pk 'SM5 no unlimited read' cp_no_re "$sm_wh" 'await req\.(text|json|arrayBuffer|blob|formData)\('
sm_read="$(cp_one "$(cp_fn "$sm_wh" readBody)")"
pk 'SM5 readBody counts' in_order "$sm_read" 'content-length' '> maxBytes' 'return null' 'chunk.byteLength' '> maxBytes' 'return null'
pk 'SM5 too large is 413' has "$sb_hook" 'if (reason === "too-large") return createErrorResponse("Payload too large", 413);'
for n in example stripe github slack; do
    pk "SM5 $n limit" cp_re "$(cp_block "$sb_hook" "$n-webhook/handler.ts")" '^const MAX_BODY_BYTES = '
done
for n in verifyGithubSignature verifySlackSignature; do
    pk "SM5 $n reads last" in_order "$(cp_fn "$sm_wh" "$n")" 'readSecret(' '"missing"' 'readBody(req, maxBytes)' 'check('
done
for sb_f in "$sb_hook" "$sb_cron"; do
    pk "SM5 raw text stored ${sb_f##*/}" cp_no_re "$(cp_code "$sb_f")" '(p_error|last_error|reason|error): ?(String\(|.*instanceof Error \? [a-z]+\.message : String)|const reason = error instanceof'
    pk "SM5 label stored ${sb_f##*/}" has "$sb_f" 'failureLabel('
done
pk 'SM5 label shown once' cp_re "$(cp_block "$sb_hook" _shared/utils/failure-label.ts)" 'export function failureLabel\(error: unknown\): string'
pk 'SM5 where the detail is' rp_has "$sb_hook" 'the full error is in the function log, under the same `eventId`'
pk 'SM5 auth.service returns no provider text' cp_no_re "$(cat "$sb_dir/functions/_shared/services/auth.service.ts")" 'error: error\.message|\? error\.message'
pk 'SM5 auth.service tested' has "$sb_dir/functions/_shared/tests/shared.test.ts" 'authenticateRequest never returns the text of a failure'

# SM6 the queue and its cron say when they fail, and what they keep.
sm_drain="$(cp_one "$(cp_block "$sb_hook" process-webhook-queue/handler.ts)")"
pk 'SM6 refused drain logged' in_order "$sm_drain" 'authenticateServiceRole(req).authorized' 'secureLogger.error(' '"Service role required", 401'
pk 'SM6 purge' in_order "$(lc_flat "$sb_cron")" 'DELETE FROM public.webhook_events' "status = 'done'" 'DELETE FROM public.webhook_retry_queue' \
    'processed_at <' 'DELETE FROM public.email_queue' "status = 'sent'"
pk 'SM6 no DELETE grant' sb_absent 'GRANT [A-Z, ]*DELETE[A-Z, ]* ON public\.(webhook_events|webhook_retry_queue|email_queue)'
pk 'SM6 cron answer' rp_has "$sb_cron" 'net._http_response' '6 hours' 'net.http_request_queue'
pk 'SM6 order and names' rp_has "$sb_hook" 'can arrive out of order' 'another shape'
sm_jwt() { rp_has "$1" 'process-webhook-queue' 'verify_jwt = true'; }
for sb_f in "$sb_hook" "$sb_auth" "$sb_dir/skills/patterns/edge-function-middlewares.md" "$sb_dir/functions/README.md"; do
    pk "SM6 drain exception ${sb_f##*/}" sm_jwt "$sb_f"
done
pk 'SM6 most cron targets' cp_no_re "$(cat "$sb_auth" "$sb_dir/functions/README.md" "$sb_dir/functions/_shared/utils/auth-helpers.ts")" 'most cron targets'
pk 'SM6 db pull' cp_no_re "$(cat "$sb_dir/rules/06-database.md" "$sb_dir/commands/database/migration.md")" 'db pull [^#]*--yes'
pk 'SM6 db pull writes the history' rp_has "$sb_dir/commands/database/migration.md" 'remote migration history'

# SM7 the database texts say what the sources say.
sm_rt="$sb_dir/skills/patterns/realtime.md"
sm_rls="$sb_dir/skills/patterns/rls.md"
sm_msw="$sb_dir/skills/patterns/msw-supabase.md"
pk 'SM7 realtime delete' rp_has "$sm_rt" 'not applied to `DELETE`' 'private: true' 'realtime.messages' 'setAuth()' '`payload.new as Item`'
pk 'SM7 broadcast' sm_lacks "$sm_rt" 'are **not** covered by RLS'
pk 'SM7 with check' rp_has "$sm_rls" 'applies `USING` to the new row too'
pk 'SM7 with check, old reason' sb_prose_absent 'without `WITH CHECK`(, a user can|\*\* lets) '
pk 'SM7 with check, template' sm_lacks "$sb_mig" 'without it a user can reassign'
pk 'SM7 per row' rp_has "$sm_rls" 'runs once per row' 'SELECT private.my_team_ids()'
pk 'SM7 per row, old reason' sm_lacks "$sm_rls" 'the lookup is one indexed call'
pk 'SM7 index lock' rp_has "$sb_mig" 'blocks writes for the whole build, reads go on'
pk 'SM7 index lock name' sb_absent 'ACCESS EXCLUSIVE'
sm_nn="$(tr -s ' \n' '  ' <"$sb_mig")"
pk 'SM7 default first' in_order "$sm_nn" 'ADD COLUMN locale TEXT;' "SET DEFAULT 'en';" '-- Migration 2' '-- Migration 3' 'SET NOT NULL'
for sb_f in "$sb_mig" "$sm_rls" "$sb_dir/rules/06-database.md" "$sb_dir/commands/database/migration.md"; do
    pk "SM7 grants ${sb_f##*/}" rp_has "$sb_f" 'service_role' '42501'
done
pk 'SM7 grants listed' has "$sb_mig" 'role_table_grants'
pk 'SM7 grants pointer' rp_has "$cp_sbc" 'a missing grant'
pk 'SM7 storage way out' rp_has "$sb_store" 'FROM storage.objects' 'already gone'
pk 'SM7 trustRoleClaim' rp_has "$sb_auth" 'No documentation says' 'forged bearer'
pk 'SM7 msw assertion outside' cp_no_re "$(cp_one "$(cp_code "$sm_msw")")" 'expect\([^;]*;[^;]*return HttpResponse'
pk 'SM7 heading of realtime.md' sm_lacks "$cp_sbc" '"What goes wrong"'
pk 'SM7 addon README' rp_has "$sb_dir/README.md" 'skills/patterns/msw-supabase.md'
pk 'SM7 addon README list' sm_lacks "$sb_dir/README.md" 'Patterns list'

# SM8 the Next examples validate the query string, import the layers where they live, have one <main>, and test a server-only module.
sm_npat="$cp_nxa/skills/patterns"
sm_ntpl="$cp_nxa/skills/templates"
pk 'SM8 schema' cp_re "$(cp_one "$(cp_block "$cp_nsc" src/features/projects/types/schemas.ts)")" 'Array\.isArray.*z\.preprocess\(.*\.catch\(""\)'
pk 'SM8 page parses it' in_order "$(cp_one "$(cp_block "$cp_nsc" src/app/projects/page.tsx)")" 'Record<string, string | string[] | undefined>' \
    'projectSearchSchema.parse(await searchParams)' 'listProjects('
pk 'SM8 services folder' cp_no_re "$(cat "$sm_npat"/*.md "$sm_ntpl"/*.md)" 'from "(@/features/projects|\.)/projects\.(repository|gateway|mapper)"'
for sb_f in "$cp_nsc" "$sm_ntpl/nextjs-page.md"; do
    pk "SM8 no second main ${sb_f##*/}" test "$(cp_block "$sb_f" src/app/layout.tsx | grep -cE '<main[ >]')" -eq 1
    pk "SM8 one main ${sb_f##*/}" test "$(cp_block "$sb_f" src/app/layout.tsx | grep -c '<main id="main-content" tabIndex={-1}>')" -eq 1
    pk "SM8 no main in the page ${sb_f##*/}" cp_no_re "$(cp_block "$sb_f" src/app/projects/page.tsx)" '<main'
done
for sb_f in "$sm_npat/nextjs-server-actions.md" "$sm_npat/nextjs-route-handlers.md"; do
    pk "SM8 schema home ${sb_f##*/}" cp_no_re "$(cp_code "$sb_f" | grep -v '^export const')" '^const (input|query) = z\.'
    pk "SM8 schema imported ${sb_f##*/}" cp_re "$(cp_code "$sb_f")" 'from "(@/features/projects|\.)/types/schemas"'
done
pk 'SM8 actions testing' sm_lacks "$sm_npat/nextjs-server-actions.md" 'the validation schema and the outcome mapping in `*.utils.ts`'
pk 'SM8 streaming aside' sm_lacks "$cp_hyd" 'streams the prefetch'
pk 'SM8 server-only alias' in_order "$(cp_one "$(cp_code "$sm_ntpl/tooling-config.md")")" 'resolve: {' '/^server-only$/' 'src/test/server-only.ts'
pk 'SM8 never in tsconfig' rp_has "$sm_ntpl/tooling-config.md" 'Never in `tsconfig.json`'
pk 'SM8 README coverage' sm_lacks "$cp_nxa/README.md" 'adapt it for the new file'
pk 'SM8 README coverage, right' rp_has "$cp_nxa/README.md" '`getQueryClient.ts` stays inside the coverage floor'

# SM9 a chat turn stays in its project, and its answer is saved before anything else can fail.
pk 'SM9 conversation lookup' in_order "$(fa_block "$fa_pat/rag-chat.md" app/services/chat/conversation.py)" 'async def get_conversation(' \
    'Conversation.tenant_id == tenant_id' 'Conversation.project_id == project_id' 'Conversation.id == conversation_id' 'NotFoundError('
pk 'SM9 lookup call' has_in "$fa_turn" 'get_conversation(db, tenant_id, project_id, conversation_id)'
pk 'SM9 answer saved first' in_order "${fa_turn#*async def _turn(}" 'yield sse("token"' 'role="assistant"' 'await db.commit()' 'await table_task' 'yield sse("sources"'
pk 'SM9 side frame built inside the try' in_order "${fa_turn#*async def _turn(}" 'try: table = await table_task' 'sse("structured", content=table.model_dump(mode="json"))' \
    'except Exception'
pk 'SM9 private conversations' rp_has "$fa_pat/rag-chat.md" 'a private one also filters on `user_id`'
pk 'SM9 old sentence' fa_absent 'filters on the tenant only'

# SM10 a failed ingestion leaves nothing readable and no provider text.
pk 'SM10 mark_failed' in_order "$fa_mark" 'delete(Chunk)' 'document.chunk_count = "error", 0' 'document.error_message = type(error).__name__' 'await db.commit()'
pk 'SM10 raw text' fa_absent '\{type\(error\)\.__name__\}: \{error\}|`Type: message`'
pk 'SM10 test' has "$fa_pat/pytest-backend.md" 'assert document.error_message == "RuntimeError"'
pk 'SM10 claim' rp_has "$fa_pat/rag-ingestion.md" '`Document.ingested_at` and `updated_at` are' 'hold every parse slot'

# SM11 FastAPI: login, reset, upload, progress, models and tools.
fa_auth="$fa_pat/fastapi-auth.md"
fa_verify="${fa_core#*def verify_password(}"; fa_verify="${fa_verify%%DUMMY_HASH*}"
pk 'SM11 one encoder rule' in_order "$fa_core" 'def _is_encodable(' 'except UnicodeEncodeError' 'def hash_password(' '_is_encodable(plain)' 'raise InvalidInputError('
sm_one_check() { [[ "$(fa_count "$fa_verify" 'bcrypt\.checkpw\(')" -eq 1 ]]; }
pk 'SM11 verify checks once, never raises' in_order "$fa_verify" 'errors="replace"' '_is_encodable(plain)' 'bcrypt.checkpw('
pk 'SM11 one check' sm_one_check
pk 'SM11 reset route' in_order "$(fa_text "$fa_auth")" '@router.post("/forgot-password"' 'reset_limiter.check(f"ip:' 'reset_limiter.check(f"email:' \
    'auth_service.request_reset(db, background, data.email)'
pk 'SM11 reset mail in the background' has "$fa_auth" 'background.add_task(send_reset_email'
pk 'SM11 mail awaited' fa_absent 'await send_reset_email'
for n in test_login_refuses_an_inactive_user test_login_attempts_are_limited test_login_checks_one_hash_for_an_unknown_email \
    test_login_refuses_a_password_utf8_cannot_carry; do
    pk "SM11 $n" has "$fa_auth" "async def $n("
done
pk 'SM11 walk blind spots' rp_has "$fa_auth" '`app.frontend()`' "a websocket's own dependency"
pk 'SM11 upload limit' rp_has "$fa_pat/file-upload.md" 'max_body_size=' '413' '0.168.5'
pk 'SM11 upload limit, old' fa_absent 'where your FastAPI has it'
pk 'SM11 CORS' fa_absent 'rejected by browsers'
pk 'SM11 CORS, right' rp_has "$fa_pat/middleware.md" "echoes the caller's origin"
sm_prog="$(section "$fa_pat/sse-stream.md" '## Progress variant' '## Rules' | tr -s ' \n' '  ')"
pk 'SM11 progress error' in_order "$sm_prog" 'try:' "'progress'" 'except Exception' "'error'" "'done'"
pk 'SM11 tenant key' in_order "$(fa_block "$fa_arch" app/models/base.py)" 'class TenantMixin' 'String(36)' 'ForeignKey("tenants.id", ondelete="RESTRICT")'
pk 'SM11 key length' fa_absent 'mapped_column\((primary_key|ForeignKey)'
pk 'SM11 project index' has_in "$(fa_block "$fa_ep" app/models/feature.py)" 'Index("ix_features_project", "project_id")'
pk 'SM11 migration keys' rp_has "$fa_dir/commands/database/migration.md" 'sa.ForeignKey("tenants.id", ondelete="RESTRICT")' 'upgrade <current>:head --sql'
pk 'SM11 whole history' fa_absent 'upgrade head --sql'
sm_clean="$(cat "$fa_dir/commands/refactor/clean-python.md")"
pk 'SM11 scan before the exceptions' lacks_in "$(section "$fa_dir/commands/refactor/clean-python.md" '## Tools' '## Process')" 'F841 --fix'
pk 'SM11 fix after them' in_order "$sm_clean" 'Check the exceptions below' 'F841 --fix'
pk 'SM11 no silent skip' fa_absent 'skips the test silently'
pk 'SM11 README guide' rp_has "$fa_dir/README.md" 'cp $KIT/guides/07-backend.md'
pk 'SM11 README language' lacks "$fa_dir/README.md" 'Le rationnel'
pk 'SM11 dev group' fa_absent 'project\.optional-dependencies'
pk 'SM11 pip list' fa_absent 'pip list'
pk 'SM11 missing await' fa_absent '`await` \(`RUF006`\)'
pk 'SM11 missing await, right' rp_has "$fa_dir/rules/07-backend.md" 'unused-coroutine'
pk 'SM11 score' lacks "$rp_sec" '75-125'
pk 'SM11 severity' rp_has "$rp_sec" 'without an account'
pk 'SM11 rule length' test "$(rule_body_lines "$fa_dir/rules/07-backend.md")" -le 145

# SM12 the loop commands: the record, the stories, the ignored files, and what a prompt names exists.
sm_cmd="$ROOT/.claude/commands"
sm_ship="$(sed -n '/\*\*mind who is standing where\*\*/,$p' "$G_CLOSING" | tr -s ' \n' '  ')"
pk 'SM12 record cleared before leaving' in_order "$sm_ship" '**inside** the worktree' 'loop-record.py --clear` there' '`ExitWorktree` with `keep`' 'git worktree remove'
pk 'SM12 another track, its own tree' in_order "$sm_ship" '**another** track' 'git worktree remove' "never clear the main tree's"
sm_rev="$sm_cmd/stories/review.md"
pk 'SM12 only drafts approved' rp_has "$sm_rev" 'mark each `Draft` story **you did not drop at step 4** `Approved`' 'one `READY` line per story you just approved' \
    'already `Approved`, `InProgress`, `Done` or `Dropped`' 'whatever its status was'
pk 'SM12 every survivor' lacks "$sm_rev" 'one `READY` line per surviving story'
pk 'SM12 ignored files, one owner' rp_has "$G_MERGE" '`/loop:ship`, `4bis-local` item 3, owns that check'
for f in "$GITHUB_AGENT" "$G_MERGE"; do pk "SM12 ignored files, second rule $(basename "$f")" lacks "$f" 'status --porcelain --ignored'; done
pk 'SM12 ignored files, listed' has_in "$g_clean" 'ls-files --others --ignored --exclude-standard'
pk 'SM12 audit caller' sm_lacks "$sm_cmd/audit/security.md" 'One caller invokes this command on its own'
pk 'SM12 audit caller, right' rp_has "$sm_cmd/audit/security.md" 'never runs this command' 'the surfaces the diff touches'
pk 'SM12 designer fallback' rp_has "$DESIGNER" 'not shipped with the kit' 'say so in the proposal'
pk 'SM12 stylesheet' sm_lacks "$sm_cmd/loop/design-system.md" 'stylesheet declared in `.claude/rules/01-stack.md`'
pk 'SM12 stylesheet, right' rp_has "$sm_cmd/loop/design-system.md" 'the CSS file that holds `@import "tailwindcss"`'
sm_doctor() {
    local check bad=0
    while IFS= read -r check; do
        grep -Fq "\`$check\`" "$sm_cmd/kit/doctor.md" || { echo "  not described: $check" >&2; bad=1; }
    done < <(grep -oE 'Finding\("[a-z-]+"' "$ROOT/.claude/hooks/kit-doctor.py" | sed 's/.*"\(.*\)"/\1/' | sort -u)
    return "$bad"
}
pk 'SM12 every doctor check described' sm_doctor
pk 'SM12 doctor marker count' lacks "$sm_cmd/kit/doctor.md" 'the three markers'
pk 'SM12 doctor script list' lacks "$sm_cmd/kit/doctor.md" 'The standalone scripts (`hook-lib.sh`'
pk 'SM12 doctor script list, right' rp_has "$sm_cmd/kit/doctor.md" '`NON_HOOKS`'
pk 'SM12 doctor path' lacks "$sm_cmd/kit/doctor.md" 'gates in `commands/ship.md`'
sm_doctor_count() { [[ "$(grep -oE 'Finding\("[a-z-]+"' "$ROOT/.claude/hooks/kit-doctor.py" | sort -u | wc -l)" -ge 25 ]]; }
pk 'SM12 doctor checks found' sm_doctor_count
pk 'SM12 frontend-design declared' rp_has "$ROOT/docs/ADAPTATION.md" '`frontend-design`' 'not shipped'
pk 'SM12 who runs the audit' sm_lacks "$ROOT/docs/RATIONALE.md" 'and automatically on a `critical` profile'
pk 'SM12 who runs the audit, map' sm_lacks "$ROOT/docs/Claude_Workflows.md" 'arme son `/audit:security`'
pk 'SM12 CI comment' lacks "$ROOT/templates/github/ci.yml" 'La lint sur les tests'

# Review round 1: what is stored, purged, granted, limited and reset is checked where it happens.
sm_once="$(cp_fn "$sm_wh" handleOnce)"
pk 'SM5 handleOnce found' test -n "$sm_once"
pk 'SM5 handleOnce stores the label' has_in "$(tr -s ' \n' '  ' <<<"$sm_once")" 'token, failureLabel(error)'
pk 'SM5 drain stores the label' has_in "$(tr -s ' \n' '  ' <<<"$(cp_block "$sb_hook" process-webhook-queue/handler.ts)")" 'last_error: failureLabel(error)'
sm_github_limit() {
    local n
    n="$(cp_block "$sb_hook" github-webhook/handler.ts | sed -nE 's/^(export )?const MAX_BODY_BYTES = ([0-9_]+).*/\2/p' | tr -d _)"
    [[ -n "$n" && "$n" -ge 26214400 ]]
}
pk 'SM5 GitHub limit' sm_github_limit
pk 'SM5 cost of the limit' rp_has "$sb_hook" 'hold up to that size before the signature is checked'
pk 'SM5 what stays in clear' rp_has "$sb_hook" 'first letter and the domain' '`details`'
pk 'SM5 GitHub cap named' rp_has "$sb_hook" '25 MB'
pk 'SM5 what the logger masks' rp_has "$sb_hook" 'JWTs, Supabase keys and e-mail addresses' 'never put a token or a row'
pk 'SM6 grant all' sb_absent 'GRANT ALL[A-Z ]* ON (TABLE )?public\.(webhook_events|webhook_retry_queue|email_queue)'
pk 'SM6 grant table' sb_absent 'GRANT [A-Z, ]*DELETE[A-Z, ]* ON TABLE public\.(webhook_events|webhook_retry_queue|email_queue)'
pk 'SM6 pg_net queue open' rp_has "$sb_cron" 'every database role can read' 'never expose the `net` schema'
pk 'SM6 pg_net queue, old' sm_lacks "$sb_cron" 'Grant nobody that table'
pk 'SM6 false trail' sm_lacks "$sb_cron" 'cannot erase the trail'
pk 'SM6 settled by hand' cp_re "$(lc_flat "$sb_cron")" "status = 'sent' AND coalesce\(sent_at, claimed_at, created_at\)"
sm_ext_first() {
    local before
    has "$sb_cron" 'CREATE EXTENSION IF NOT EXISTS pg_cron' || return 1
    before="$(sed '/CREATE EXTENSION IF NOT EXISTS pg_cron/,$d' "$sb_cron")"
    lacks_in "$before" 'cron.schedule('
}
pk 'SM6 extensions first' sm_ext_first
pk 'SM6 pg_net out of public' has "$sb_cron" 'CREATE EXTENSION IF NOT EXISTS pg_net WITH SCHEMA extensions;'
for n in webhook_events webhook_retry_queue email_queue; do
    pk "SM6 delete revoked, $n" has "$sb_cron" "REVOKE DELETE, TRUNCATE ON public.$n FROM service_role;"
done
pk 'SM7 team index' in_order "$(cat "$sm_rls")" 'FUNCTION private.my_team_ids()' 'ON public.team_members (user_id'
pk 'SM7 public access off' rp_has "$sm_rt" 'the whole project' 'table changes included' "'items-changes'"
pk 'SM7 column grants' has "$sb_mig" 'column_privileges'
pk 'SM3 still mounted' rp_has "$cp_pat/forms.md" 'only once the component is unmounted' '`reset()`'
pk 'SM3 auditor, still mounted' rp_has "$ROOT/.claude/agents/security-auditor.md" 'stays mounted'
pk 'SM8 main landmark target' cp_no_re "$(cat "$sm_npat"/*.md "$sm_ntpl"/*.md)" '<main>'
pk 'SM10 failed claim' in_order "$(fa_text "$fa_pat/rag-ingestion.md")" 'If that delete raises' 'mark_failed(document_id, tenant_id, exc)'
pk 'SM10 test counts chunks' has "$fa_pat/pytest-backend.md" 'assert (document.status, document.chunk_count) == ("error", 0)'
pk 'SM11 key length, several lines' fa_absent 'mapped_column\( ?(primary_key|ForeignKey)'
pk 'SM11 project key' has_in "$(tr -s ' \n' '  ' <<<"$(fa_block "$fa_ep" app/models/feature.py)")" 'String(36), ForeignKey("projects.id", ondelete="CASCADE")'
pk 'SM11 body limit where the app is built' in_order "$(fa_text "$fa_pat/config-settings.md")" 'app = FastAPI(' 'max_body_size=1024 * 1024)'
pk 'SM11 email checked first' has "$fa_auth" 'BeforeValidator(_storable)'
pk 'SM11 email without NUL' has "$fa_auth" 'if "\x00" in value'
pk 'SM11 reset lockout stated' rp_has "$fa_auth" 'three calls an hour'
sm_tests="$(grep -c '^Deno.test(' "$ROOT/addons/supabase/functions/_shared/tests/shared.test.ts")"
pk 'SM12 test count, README' has "$ROOT/addons/supabase/README.md" "**$sm_tests tests**"
pk 'SM12 test count, rationale' has "$ROOT/docs/RATIONALE.md" "\`deno check\` + $sm_tests tests"
pk 'SM11 reset limiter' has "$fa_auth" 'reset_limiter = SlidingWindowLimiter('
pk 'SM11 reset imports' has "$fa_auth" 'from fastapi import APIRouter, BackgroundTasks, Request'
pk 'SM11 unencodable email' has "$fa_auth" 'async def test_login_refuses_an_email_utf8_cannot_carry('
[[ "$PK_FAIL" -eq 0 ]] || { echo 'SM1-SM12: failing, see above' >&2; exit 1; }

# SR5-SR21 (slim-rules): shorter loaded rules, no obligation lost, every moved text named where it is needed.
# SR5-SR6 the token-budget rule keeps its bans; the tier table and the thresholds are in the guide.
sr_tb="$ROOT/.claude/rules/11-token-budget.md"
sr_tbg="$ROOT/.claude/guides/11-token-budget.md"
pk 'SR5 no tier row' cp_no_re "$(cat "$sr_tb")" '^\|'
pk 'SR5 no percent but 95' cp_no_re "$(sed 's/95%//g' "$sr_tb")" '[0-9]+ ?%'
pk 'SR6 never poll' rp_has "$sr_tb" 'Never sleep/poll for agents, builds, servers or migrations' 'ends the turn'
pk 'SR6 95%' rp_has "$sr_tb" 'At 95%' 'start no agent'
pk 'SR6 gate effort' rp_has "$sr_tb" 'never runs below the session model' '`effort: medium`' '`high` on a `critical` profile'
pk 'SR6 critical cases' rp_has "$sr_tb" 'only for payment, authorization, destructive data changes, or explicit user request' 'arms ship security'
# SR12 each cut rule names the file that received its text, and the receiver holds it.
pk 'SR12 11 names its guide' has "$sr_tb" '.claude/guides/11-token-budget.md'
pk 'SR12 11 tiers received' rp_has "$sr_tbg" '| `haiku` | bounded extraction/transcription | default | `explorer` |' 'Opus medium (`./workflow.sh`, `--effort high` for high): `--critical` raises the gates and `security-auditor`, never the session'
pk 'SR12 11 thresholds received' rp_has "$sr_tbg" '`.token-stop-agents` at 95%' '`.token-context` at 200000 tokens' 'unlike `.quota-warning`'
# SR21 no file attributes the moved text to the rule that lost it.
for f in .claude/hooks/token-statusline.py .claude/commands/kit/doctor.md .claude/commands/audit/part.md AGENTS.md .gitignore; do
    pk "SR21 $f" has "$ROOT/$f" 'guides/11-token-budget.md'
done
for f in .claude/hooks/token-statusline.py AGENTS.md .gitignore; do
    pk "SR21 $f, old" lacks "$ROOT/$f" 'rules/11-token-budget.md'
done
# SR7 the icon ban is one loaded line of CLAUDE.md: every enforced name, every scope.
sr_icons="$(sed -n '/^- No star, rocket or lightning/,/^- \|^$/p' "$ROOT/CLAUDE.md" | sed '1!{/^- /d}' | tr -s ' \n' '  ')"
sr_icon_names() {
    local n
    [[ -n "$sr_icons" ]] || return 1
    while IFS= read -r n; do
        has_in "$sr_icons" "\`$n\`" || { echo "  missing: $n" >&2; return 1; }
    done < <(jq -r '.forbidden_icons[]' "$ROOT/.claude/project.json")
}
pk 'SR7 nine names' sr_icon_names
pk 'SR7 list is nine' test "$(jq '.forbidden_icons | length' "$ROOT/.claude/project.json")" -eq 9
for n in 'emoji' 'UI' 'text' 'logs' 'comments' 'commits' 'docs' 'chat' 'forbidden_icons' 'neutral'; do
    pk "SR7 $n" has_in "$sr_icons" "$n"
done
# SR9 nothing names the retired rule but the two RETIRED_RULES lists, their messages and the suites.
sr_retired() {
    local hits
    [[ ! -e "$ROOT/.claude/rules/09-icons.md" ]] || { echo '  the file is still there' >&2; return 1; }
    hits="$({ rp_shipped; find "$ROOT/docs" -type f -name '*.md' ! -path '*/docs/work/*' ! -path '*/docs/specs/*' \
        ! -path '*/docs/measurements/*' ! -path '*/docs/audits/*' ! -name 'refonte-loopkit.md'; } | sort -u | grep -v '/kit-doctor\.py$' \
        | tr '\n' '\0' | xargs -0 grep -lF '09-icons' || true)"
    [[ -z "$hits" ]] || { printf '  still named in: %s\n' $hits >&2; return 1; }
}
pk 'SR9 retired rule' sr_retired
sr_retired_twin() {
    local a b
    a="$(sed -n '/^RETIRED_RULES = {/,/}/p' "$ROOT/.claude/hooks/kit-doctor.py" | grep -oE '[0-9]{2}-[a-z-]+\.md' | sort)"
    b="$(sed -n '/^RETIRED_RULES=(/,/^)/p' "$ROOT/install.sh" | grep -oE '[0-9]{2}-[a-z-]+\.md' | sort)"
    [[ -n "$a" && "$a" == "$b" ]]
}
pk 'SR9 twin lists' sr_retired_twin
# SR10 a section title cited from the cut rules or their guides exists in the cited file (kit/doctor.md also
# quotes the phrase it parses).
sr_titles() {
    rp_shipped | sort -u | python3 -I -c '
import pathlib, re, sys
root = pathlib.Path(sys.argv[1])
cite = re.compile(r"((?:[\w.-]+/)*)(05-testing|06-database|07-backend|11-token-budget)\.md`{0,2}\s*(?:,\s*|\(|\u2192\s*){1,2}(?:\*\*)?[\"\u00ab]\s*([^\"\u00bb]{3,90}?)\s*[\"\u00bb]")
def flat(text):
    text = re.sub(r"(?m)^\s*(?:#|>|//|-- )+ ?", "", text.replace("\\\"", "\""))
    return re.sub(r"\s+", " ", text)
def targets(prefix, name):
    kind = "guides" if "guides/" in prefix else "rules"
    return [p for d in (".claude", "addons/*") for p in root.glob(f"{d}/{kind}/{name}.md")]
bad = seen = 0
for line in sys.stdin:
    path = pathlib.Path(line.strip())
    for prefix, name, title in cite.findall(flat(path.read_text(encoding="utf-8", errors="replace"))):
        seen += 1
        texts = [p.read_text(encoding="utf-8") for p in targets(prefix, name)]
        heads = {h.replace("`", "").strip() for t in texts for h in re.findall(r"(?m)^#+ (.+)$", t)}
        heads |= {h.split(" — ")[0] for h in heads}
        quoted = path.name == "doctor.md" and any(title in flat(t) for t in texts)
        if title.replace("`", "") not in heads and not quoted:
            bad += 1
            print(f"  {path.relative_to(root)}: {name}.md has no section \"{title}\"", file=sys.stderr)
least = int(sys.argv[2])
if seen < least:
    print(f"  only {seen} citation(s) found, the reader is broken", file=sys.stderr)
sys.exit(1 if bad or seen < least else 0)
' "${1:-$ROOT}" "${2:-8}"
}
pk 'SR10 cited titles' sr_titles
# A citation written with an arrow is read too: /refactor:split on a root whose 07 heading is renamed.
sr_arrow() { # <heading of the scratch 07-backend.md>
    local dir rc=0
    dir="$(mktemp -d)"
    mkdir -p "$dir/.claude/commands/refactor" "$dir/.claude/rules"
    cp "$ROOT/.claude/commands/refactor/split.md" "$dir/.claude/commands/refactor/split.md"
    printf '## %s\n' "$1" > "$dir/.claude/rules/07-backend.md"
    printf '%s\n' "$dir/.claude/commands/refactor/split.md" | {
        rp_shipped() { cat; }
        sr_titles "$dir" 1
    } 2>/dev/null || rc=$?
    rm -r "$dir"
    return "$rc"
}
sr_arrow_renamed_fails() { ! sr_arrow 'Renamed'; }
pk 'SR10 arrow citation read' sr_arrow 'File size thresholds'
pk 'SR10 arrow citation checked' sr_arrow_renamed_fails
pk 'SR10 seven sentences' sm_lacks "$ROOT/.claude/guides/05-testing.md" 'lists the seven sentences'
# SR11 the testing rule keeps what no hook says; its matcher and freeze details are in the guide.
sr_t="$ROOT/.claude/rules/05-testing.md"
sr_tg="$ROOT/.claude/guides/05-testing.md"
pk 'SR11 snapshots' rp_has "$sr_t" 'No snapshot in these layers' 'no snapshot update that bypasses Write/Edit'
pk 'SR11 mocks' rp_has "$sr_t" 'Never mock a pure function' 'mock only the layer directly below'
pk 'SR11 bugfix' rp_has "$sr_t" '## A bugfix opens with the test that reproduces the bug' 'At every layer, including UI' 'observe it fail'
pk 'SR11 shell' rp_has "$sr_t" 'never write tests or test-first source from the shell'
pk 'SR11 cycle' rp_has "$sr_t" 'One layer at a time' 'from the user-approved plan without reading the implementation' 'failing run' 'frozen' 'adding a case is allowed'
pk 'SR11 exception list' rp_has "$sr_t" '`.claude/.tdd-unfrozen` is the only exception list' 'plus a reason'
pk 'SR11 gate' rp_has "$sr_t" 'success and failure' 'a gateway needs a test once it builds a query' 'never watch mode'
pk 'SR11 expected value' rp_has "$sr_t" 'Never compute the expected value with the module/helper under test' 'name an implementation defect that would make it fail'
pk 'SR11 floor' rp_has "$sr_t" 'lines 90 / functions 90 / branches 85' 'three wiring files and only three' 'keep layers inside it' 'assertionless/focused/disabled/conditional/duplicate-title'
pk 'SR12 05 names its guide' has "$sr_t" '.claude/guides/05-testing.md'
pk 'SR12 05 matcher moved' rp_has "$sr_tg" '## Matcher and freeze details' '`microservices.ts` does not match' 'Foreign toolchains use their own cycle' 'byte-identical re-save'
pk 'SR12 05 matcher left' sm_lacks "$sr_t" 'microservices.ts' 'byte-identical'
# SR12-SR14, SR21 FastAPI: the receivers hold the text and are named; the rules keep every trap, ban and number.
sr_b="$ROOT/addons/fastapi/rules/07-backend.md"
sr_bg="$ROOT/addons/fastapi/guides/07-backend.md"
sr_d="$ROOT/addons/fastapi/rules/06-database.md"
sr_dc="$ROOT/addons/fastapi/commands/database/migration.md"
pk 'SR12 07 names its receivers' rp_has "$sr_b" 'patterns/fastapi-architecture.md' 'patterns/pytest-backend.md' '.claude/guides/07-backend.md'
pk 'SR12 07 tree' rp_has "$fa_pat/fastapi-architecture.md" '## Layout' 'get_db, get_current_user, get_admin_user' 'One module per external client'
pk 'SR12 07 coverage config' rp_has "$fa_pat/pytest-backend.md" '[tool.coverage.run]' 'omit = ["app/main.py", "*/alembic/*", "*/tests/*"]' '[tool.coverage.report]' 'exclude_also'
pk 'SR12 07 guide' rp_has "$sr_bg" '## Command notes' 'extend-exclude = ["tests/services"]' '## The three Python TDD hooks' '`tdd-freeze-tests-py.py` | Pre' 'mutmut' 'A floor is a floor, not a target'
pk 'SR12 07 cut' sm_lacks "$sr_b" 'pyproject.toml' 'tdd-prove-red-py.py' '├──'
pk 'SR12 06 FastAPI names the command' has "$sr_d" '/database:migration'
pk 'SR12 06 FastAPI received' rp_has "$sr_dc" 'short and imperative' '## Schema conventions: why' 'a cast at every boundary'
pk 'SR13 commands' rp_has "$sr_b" '`python -m pytest`, never bare `pytest`' '`ruff format` on `app/` only' '`--fix`' 'exit 1' 'Never bare `uvx pip-audit`' \
    'Two dependency trees' 'both audited at `/loop:ship`' '`ruff check` belongs to the ship gate' 'uv audit --frozen --no-dev' 'reported, never invented' 'scripts/test-all.sh'
pk 'SR13 non-negotiables' rp_has "$sr_b" 'No `Any`' 'No business logic in `api/`' 'No HTTP in `services/`' '`HTTP_NAMES`' 'only in `core/{client}.py`' 'never in `api/`' \
    '`Depends(get_current_user)`' 'filters by the isolation key' 'Never write SQL by hand' 'parameters **and** return' '`async def` + `await`' 'Pydantic v2'
pk 'SR13 tests' rp_has "$sr_b" '`@pytest.mark.skip` has no lint' '`/audit:mutation` does not cover Python' 'cross-tenant test' 'test-first, then frozen' \
    '`fastapi.test_first_dirs`' 'tests/services/test_project.py' '= FAIL' 'the test file is not frozen' 'the only statement'
pk 'SR13 coverage numbers' rp_has "$sr_b" '| `app/services/`, `app/core/` | 90 | 85 |' '| `app/api/` | 80 | 75 |' '85 % overall'
pk 'SR13 size limits' cp_re "$(tr -s ' ' <"$sr_b" | tr '\n' ' ')" '`api/\{domain\}\.py` \| 200 .*`services/\{name\}\.py` \| 300 .*`models/\{entity\}\.py` \| 150 .*`schemas/\{domain\}\.py` ?\| 200 '
pk 'SR13 flow' rp_has "$sr_b" 'importing `fastapi` is a bug' 'importing a service is a cycle' 'do not copy them'
sr_fill() { [[ "$(grep -c 'FILL' "$1")" -ge "$2" ]] || { echo "  $(grep -c 'FILL' "$1") FILL marker(s), $2 wanted" >&2; return 1; }; }
pk 'SR13 FILL markers' sr_fill "$sr_b" 3
pk 'SR13 stack placeholders' rp_has "$sr_b" '<bcrypt + JWT / OAuth provider — name it>' '<provider + models, or "none">' '<Qdrant / pgvector / none>' '<user language>'
pk 'SR14 forbidden' rp_has "$sr_d" 'Writing a revision file by hand' 'with SQL outside a migration' 'Applying an autogenerated migration without reading it'
pk 'SR14 isolation' rp_has "$sr_d" 'the DB will not do it for you' 'Every vector-store query carries the same filter' 'Cross-tenant access must be tested'
pk 'SR14 conventions' rp_has "$sr_d" '`uuid4_str`' '`Mapped[str]`' '`TenantMixin`' '`TimestampMixin`' '`(tenant_id, <frequently filtered column>)`' '`String(N)`' '`ondelete=`' '`Mapped[T | None]`'
pk 'SR14 inspection' rp_has "$sr_d" 'psql "$DATABASE_URL" -c "\dt"' 'select count(*)' 'alembic current'
pk 'SR14 FILL markers' sr_fill "$sr_d" 3
pk 'SR14 empty revision' grep -Eq '^\| an empty revision \|.*already agree' "$sr_dc"
pk 'SR21 pytest config' cp_no_re "$(rp_flat "$fa_pat/pytest-backend.md")" '`pyproject\.toml` config live in \*\*`\.claude/rules/07-backend\.md`'
pk 'SR21 prover messages' cp_no_re "$(tr -s ' \n' '  ' <"$ROOT/addons/fastapi/hooks/tdd-prove-red-py.py")" 'tool\.pytest\.ini_options\] " "\(`\.claude/rules/07-backend\.md`'
pk 'SR21 README' sm_lacks "$fa_dir/README.md" 'carries the block that says it describes' 'the warning in `07-backend.md` explains'
pk 'SR21 two rules' lacks "$sr_bg" 'Two rules of `05-testing.md`'
# SR15 Supabase: the authorization section byte for byte, the traps with no hook, the commands /loop:research runs.
sr_s="$ROOT/addons/supabase/rules/06-database.md"
sr_sc="$ROOT/addons/supabase/commands/database/migration.md"
sr_auth_hash="$(awk '/^## /{on=($0=="## Authorization")} on' "$sr_s" | python3 -I -c 'import hashlib, sys; print(hashlib.sha256(sys.stdin.buffer.read()).hexdigest())')"
pk 'SR15 authorization unchanged' test "$sr_auth_hash" = 67b81e6ba900bdadabb2439a7c73201e571c31376fcdc981d57422a07f80554f
pk 'SR15 pending first' rp_has "$sr_s" '`supabase db push` applies **every** pending migration' '`supabase migration list` first'
pk 'SR15 forbidden' rp_has "$sr_s" 'Creating a migration filename by hand' 'Hand-writing a migration on a declarative-schema project' 'without capturing it in a migration'
pk 'SR15 inspection' rp_has "$sr_s" 'supabase db dump --schema public' 'supabase migration list' 'supabase db diff --linked' 'supabase inspect db table-stats' \
    'index-stats' 'bloat' 'locks' 'calls' 'outliers' 'supabase db advisors --linked' 'supabase db query --linked' 'SELECT only' 'v2.79.0' '`execute_sql`' '`psql`'
pk 'SR15 deprecated inspect names' sm_lacks "$sr_s" 'table-sizes' 'index-sizes' 'unused-indexes'
pk 'SR15 types' rp_has "$sr_s" 'supabase gen types --linked > src/types/database.types.ts' 'codegen_commands' 'in the same change as the migration'
pk 'SR15 folders' rp_has "$sr_s" '`supabase/migrations/`' '`supabase/schemas/`'
pk 'SR15 skills' rp_has "$sr_s" '`supabase-postgres-best-practices`'
pk 'SR15 FILL markers' sr_fill "$sr_s" 3
pk 'SR15 cut' sm_lacks "$sr_s" 'supabase start' 'functions list' 'YYYYMMDDHHMMSS'
pk 'SR12 06 Supabase names the command' in_order "$(tr -s ' \n' '  ' <"$sr_s")" 'supabase inspect db table-stats' '`/database:migration`, "Supabase CLI"'
pk 'SR12 06 Supabase received' rp_has "$sr_sc" '## Supabase CLI' 'supabase start' 'supabase stop' 'supabase db reset' 'supabase status' 'supabase functions list' \
    'v2.81.3' '`get_advisors`' '--help' 'pnpm supabase'
pk 'SR21 Supabase template' lacks "$sb_mig" 'See `.claude/rules/06-database.md`'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'SR5-SR21: failing, see above' >&2; exit 1; }

# ASM1-ASM4 (docs/work/addon-security-majors/plan.md): a copied pattern lets no user promote themselves, join a team
# uninvited, exhaust the server with an archive, or leak data through a rendered answer. Code is read without comments.
asm_rls="$sb_dir/skills/patterns/rls.md"
asm_ing="$fa_pat/rag-ingestion.md"
asm_sql() { cp_fences | sed 's/--.*$//' | tr -s ' \n' '  '; echo; } # <stdin>: the code blocks, on one line
asm_py() { fa_raw_block "$@" | sed -E 's/(^|[[:space:]])#.*$//' | tr -s ' \n' '  '; echo; }
asm_none() { # <text> <regex>: no match, case aside
    local hit; hit="$(grep -oiE -- "$2" <<<"$1" | head -n 3 || true)"
    [[ -z "$hit" ]] || { printf '  found: %s\n' "$hit" >&2; return 1; }
}
asm_only() { # <text> <regex> <expected>: the matches are exactly this one
    local hit; hit="$(grep -oiE -- "$2" <<<"$1" || true)"
    [[ "$hit" == "$3" ]] || { printf '  found: %s\n' "${hit:-nothing}" >&2; return 1; }
}
asm_rls_sql="$(asm_sql <"$asm_rls")"
asm_all_sql="$(find "$sb_dir" -name '*.md' -exec cat {} + | asm_sql)"
# A table named in a GRANT may stand bare or in a list: what may come before it, and after it.
asm_before='ON (TABLE )?([a-z0-9_."]+ ?, ?)*'
asm_after='( ?, ?[a-z0-9_."]+)* TO'
# The shown Python is run, not read, on stubs: the guard on real zip files, the worker's limit on a fake `resource`,
# the text cap on fake pages. Only constants, classes and plain functions of the pool are loaded: any python3 runs them.
asm_probe="$(cat <<'PY'
import __future__, builtins, logging, re, struct, sys, tempfile, zipfile
from pathlib import Path
from types import SimpleNamespace

mode, guard_src, pool_src = sys.argv[1:]
logging.disable(logging.CRITICAL)


def load(src, **names):
    ns = {"__name__": "shown", "Path": Path, "logging": logging, "logger": logging.getLogger("shown"), **names}
    exec(compile(src, "shown", "exec", __future__.annotations.compiler_flag), ns)
    return ns


def pool(**names):
    kept, inside = [], False
    for line in pool_src.splitlines():
        if line and not line[0].isspace() and line[0] != ")":
            inside = bool(re.match(r"def \w+\(|class \w+", line))
            if re.match(r"[A-Z][A-Z0-9_]*\b[^=(]*=", line):
                kept.append(line)
                continue
        if inside:
            kept.append(line)
    return load("\n".join(kept), **names)


def guard(folder):
    ns = load(guard_src)
    check, refused = ns["assert_archive_size"], ns["ArchiveTooLargeError"]

    def refuses(name, declared=None, entries=1):
        path = Path(folder) / name
        with zipfile.ZipFile(path, "w") as archive:
            for n in range(entries):
                archive.writestr(f"m{n}", b"x")
        data = bytearray(path.read_bytes())
        at = data.find(b"PK\x01\x02") if declared else -1
        while at >= 0:  # the size the sender declares, in the central directory
            data[at + 24:at + 28] = struct.pack("<I", declared)
            at = data.find(b"PK\x01\x02", at + 4)
        path.write_bytes(data)
        try:
            check(path)
        except refused:
            return True
        return False

    for suffix in (".docx", ".xlsx", ".XLSX"):
        assert not refuses(f"ordinary{suffix}"), f"an ordinary {suffix} is refused"
        assert refuses(f"bomb{suffix}", declared=1024**3), f"a {suffix} declaring 1 GiB passes"
        assert refuses(f"many{suffix}", entries=20_001), f"a {suffix} of 20,001 entries passes"
    other = Path(folder) / "plain.pdf"
    other.write_bytes(b"%PDF-1.7")
    check(other)


def limit():
    unlimited = -1

    def calls(platform, hard):
        seen = []
        fake = SimpleNamespace(RLIMIT_AS=9, RLIM_INFINITY=unlimited, getrlimit=lambda _: (unlimited, hard),
                               setrlimit=lambda *args: seen.append(args))
        sys.modules["resource"] = fake
        pool(sys=SimpleNamespace(platform=platform), resource=fake)["_limit_memory"]()
        return seen

    for hard, most in ((unlimited, 8 * 1024**3), (1024**3, 1024**3), (64 * 1024**3, 8 * 1024**3)):
        seen = calls("linux", hard)
        assert len(seen) == 1 and seen[0][0] == 9, f"linux, hard {hard}: calls {seen}"
        soft, kept = seen[0][1]
        assert 512 * 1024**2 <= soft <= most and kept == hard, f"linux, hard {hard}: limit {seen[0][1]}"
    assert calls("win32", unlimited) == [], "a limit is set where `resource` does not exist"


def text():
    page = SimpleNamespace(text="a" * 1_000_000)

    def read(extracted, clean):
        return pool(assert_archive_size=lambda _: None, clean_pages=clean,
                    extract=lambda _: SimpleNamespace(pages=[page] * extracted))["read_pages"](Path("a.xlsx"))

    def refused(extracted, clean):
        try:
            read(extracted, clean)
        except Exception as exc:
            assert type(exc).__name__ not in vars(builtins), f"not its own exception: {exc!r}"
            return True
        return False

    assert len(read(2, lambda pages: pages)) == 2, "2 million characters are not returned"
    assert refused(11, lambda pages: pages), "11 million characters over 11 pages are returned"
    assert refused(1, lambda pages: pages * 11), "the count is not taken after clean_pages"
    assert not refused(11, lambda pages: pages[:1]), "the count is taken before clean_pages"


if mode == "guard":
    with tempfile.TemporaryDirectory() as folder:
        guard(folder)
else:
    {"limit": limit, "text": text}[mode]()
PY
)"
asm_run_py() { python3 -I -c "$asm_probe" "$1" "$asm_guard_raw" "$asm_pool_raw"; }
# ASM1 the role: no example adds a privilege column; grants go column by column, after the table-wide ones are gone.
asm_priv='(role|plan|credits|team_id|is_admin)'
pk 'ASM1 privilege column added' asm_none "$asm_all_sql" \
    "ALTER TABLE (IF EXISTS )?(ONLY )?(public\.)?users [^;]*\bADD (COLUMN )?(IF NOT EXISTS )?$asm_priv "
pk 'ASM1 grant on all tables' asm_none "$asm_all_sql" 'GRANT [^;]* ON ALL TABLES IN SCHEMA [^;]* TO [^;]*(authenticated|anon|public)'
pk 'ASM1 column grants' in_order "$asm_rls_sql" 'REVOKE ALL ON public.users FROM anon, authenticated;' \
    'GRANT SELECT ON public.users TO authenticated;' 'GRANT UPDATE (full_name, avatar_url) ON public.users TO authenticated;' \
    'GRANT SELECT, INSERT, UPDATE, DELETE ON public.users TO service_role;'
pk 'ASM1 table-wide write' asm_none "$asm_all_sql" \
    "GRANT [A-Z, ]*(INSERT|UPDATE|ALL)[A-Z, ]* ${asm_before}(public\.)?users$asm_after [^;]*authenticated"
pk 'ASM1 privilege column granted' asm_none "$asm_all_sql" \
    "GRANT [^;]*\([^)]*\b$asm_priv\b[^)]*\) ${asm_before}(public\.)?users$asm_after [^;]*authenticated"
# The table-wide SELECT shows a column the day it is added: the text may only call it closed to writes.
pk 'ASM1 new column readable' rp_has "$asm_rls" 'closed to writes only' 'readable at once' 'column-level `SELECT` grant'
pk 'ASM1 new column claim' lacks "$asm_rls" 'closed to the user until it is granted'
pk 'ASM1b trap named' rp_has "$asm_rls" '## RLS filters rows, not columns' 'under a table-wide grant does nothing'
pk 'ASM1b column REVOKE shown' asm_none "$asm_all_sql" 'REVOKE [A-Z, ]+\([^)]*\) ON'
pk 'ASM1c signup trigger' rp_has "$asm_rls" 'never copies a privilege column from `raw_user_meta_data`'
pk 'ASM1c confirmed email' rp_has "$asm_rls" '`user.email_confirmed_at`' 'never read `user_metadata`'
# ASM2 the membership: the client reads its own rows, the server writes.
for n in team_members team_invitations; do
    pk "ASM2 $n closed" in_order "$asm_rls_sql" "CREATE TABLE IF NOT EXISTS public.$n (" "ALTER TABLE public.$n ENABLE ROW LEVEL SECURITY;" \
        "REVOKE ALL ON public.$n FROM anon, authenticated;" "GRANT SELECT, INSERT, UPDATE, DELETE ON public.$n TO service_role;"
done
asm_team='(public\.)?team_(members|invitations)'
pk 'ASM2 client grant' asm_only "$asm_all_sql" "GRANT [^;]* ${asm_before}$asm_team$asm_after [^;]*(authenticated|anon|public)[^;]*;" \
    'GRANT SELECT ON public.team_members TO authenticated;'
# The own-row policy filters on user_id: the membership block itself creates the index that serves it.
asm_members="$(section "$asm_rls" '### Who writes `team_members`' '### The grant is not optional' | asm_sql)"
pk 'ASM2 own-row index' has_in "$asm_members" \
    'CREATE INDEX IF NOT EXISTS idx_team_members_user_team ON public.team_members (user_id, team_id);'
# A pending invitation left behind lets a removed member back in.
pk 'ASM2 removal' rp_has "$asm_rls" 'Removing a member also deletes' 'pending invitations to that team' 'in the same transaction' \
    'invitations first'
pk 'ASM2 client policy' asm_only "$asm_all_sql" "CREATE POLICY [^;]* ON $asm_team [^;]*;" \
    'CREATE POLICY "team_members_select_own" ON public.team_members FOR SELECT TO authenticated USING ((select auth.uid()) = user_id);'
pk 'ASM2 client call' asm_none "$asm_all_sql" "from\([\"']team_(members|invitations)[\"']\) ?\.(insert|update|upsert|delete)\("
asm_fn='public.accept_team_invitation(TEXT, UUID, TEXT)'
pk 'ASM2 function' in_order "$asm_rls_sql" 'CREATE OR REPLACE FUNCTION public.accept_team_invitation(' 'SECURITY INVOKER' "SET search_path = ''" \
    'email = lower(p_email)' 'accepted_at IS NULL AND expires_at > now()' 'IF v_team IS NULL THEN RETURN NULL;' 'INSERT INTO public.team_members' \
    "REVOKE EXECUTE ON FUNCTION $asm_fn FROM PUBLIC, anon, authenticated;" "GRANT EXECUTE ON FUNCTION $asm_fn TO service_role;"
pk 'ASM2 function caller' asm_only "$asm_all_sql" 'GRANT +EXECUTE ON FUNCTION public\.accept_team_invitation[^;]*;' \
    "GRANT EXECUTE ON FUNCTION $asm_fn TO service_role;"
pk 'ASM2b checklist' rp_has "$asm_rls" '- [ ] Privilege columns: no table-wide INSERT or UPDATE for `authenticated`, granted column by column' \
    '- [ ] Membership tables: read-only for the client, written by the server after its own check'
pk 'ASM2b not authorization' rp_has "$asm_rls" '| `auth.uid() = user_id` on INSERT into a membership table |' 'not that they were invited'
pk 'ASM2b migration command' rp_has "$sb_dir/commands/database/migration.md" 'Privilege columns' 'Membership tables'
# ASM3 the archive: its declared size is checked before it is read, the worker's memory is bounded, a failure ends the worker.
asm_guard="$(asm_py "$asm_ing" app/services/ingestion/archive_guard.py)"
asm_pool="$(asm_py "$asm_ing" app/services/ingestion/parse_pool.py)"
asm_guard_raw="$(fa_raw_block "$asm_ing" app/services/ingestion/archive_guard.py)"
asm_pool_raw="$(fa_raw_block "$asm_ing" app/services/ingestion/parse_pool.py)"
pk 'ASM3 archive refused' asm_run_py guard
pk 'ASM3 worker limit' asm_run_py limit
pk 'ASM3 text cap' asm_run_py text
asm_errors="$(section "$asm_ing" '`error_message` may hold' '## Chunking' | tr -s ' \n' '  ' || true)"
pk 'ASM3b text error named' has_in "$asm_errors" '`ExtractedTextTooLargeError`'
pk 'ASM3b API process' rp_has "$asm_ing" 'Three guards' 'the API process' 'one pool per server process'
pk 'ASM3b slots not credited' lacks_in "$(rp_flat "$asm_ing")" 'together with the parse slots'
pk 'ASM3b one document' rp_has "$asm_ing" 'counted in the worker, bounds one document' 'slot is free again when the parse returns' 'stays in memory until that ingestion ends'
pk 'ASM3b missing limit' rp_has "$asm_ing" 'nothing shown limits how many ingestions are in that phase'
pk 'ASM3b limit named' rp_has "$asm_ing" 'a per-process limit on whole ingestions, or a cap on all documents in `processing`' 'count its wait in "your longest ingestion"'
pk 'ASM3b host sizing' rp_has "$asm_ing" 'with as many documents in flight as that limit allows'
pk 'ASM3 size check' in_order "$asm_guard" 'def assert_archive_size(' 'archive.infolist()' 'if len(entries) > MAX_ENTRIES or' \
    'sum(e.file_size for e in entries) > MAX_EXPANDED_BYTES:' 'raise ArchiveTooLargeError('
asm_read="${asm_pool#*def read_pages(}"
pk 'ASM3 check before the parse' in_order "${asm_read%%async def *}" 'assert_archive_size(path)' 'extract(path)'
pk 'ASM3 memory limit' in_order "$asm_pool" 'def _limit_memory(' 'resource.setrlimit(resource.RLIMIT_AS, (limit, hard))'
asm_exec="${asm_pool#*worker = ProcessPoolExecutor(}"
pk 'ASM3 limit applied' has_in "${asm_exec%%future = *}" 'initializer=_limit_memory'
asm_run="${asm_pool#*async def run_in_parse_pool}"; asm_run="${asm_run%%def shutdown_parse_pool*}"
pk 'ASM3 any failure ends the worker' in_order "$asm_run" 'except TimeoutError' '_kill(worker)' 'except BaseException: _kill(worker) raise _release(worker) return result'
pk 'ASM3 no release on a failure' test "$(fa_count "$asm_run" '_release\(worker\)')" -eq 1
pk 'ASM3b upload' rp_has "$fa_pat/file-upload.md" 'only say "this is a zip"' 'the expanded size is checked in the parse worker'
pk 'ASM3b audit' rp_has "$rp_sec" '- [ ] Archive formats (docx, xlsx): expanded size capped before parsing, parse worker memory-limited'
pk 'ASM3b notes' rp_has "$asm_ing" 'The memory limit is what bounds a lying archive' 'Not applied on Windows' 'macOS'
# ASM4 the answer: a text-only model can still leak, so the page loads no image and shows no active link.
pk 'ASM4 old sentence' fa_absent 'can only be talked into saying'
pk 'ASM4 leak named' rp_has "$fa_pat/rag-chat.md" '![](https://attacker/' '## Rendering the answer' 'img-src'
pk 'ASM4 component' has_in "$(cp_one "$(cp_block "$fa_pat/rag-chat.md" src/features/chat/components/AnswerMarkdown.tsx)")" \
    "<Markdown disallowedElements={['img', 'a']} unwrapDisallowed>"
pk 'ASM4 audit' rp_has "$rp_sec" '- [ ] Model output rendered as Markdown or HTML: no remote image, no active link, no raw HTML'
pk 'ASM4b raw HTML' asm_none "$(find "$fa_dir" "$cp_nxa" -name '*.md' -exec cat {} + | cp_fences | tr -s ' \n' '  ')" 'rehype-?raw|dangerouslySetInnerHTML'
pk 'ASM4b rule' rp_has "$fa_pat/rag-chat.md" 'never add `rehype-raw`'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'ASM1-ASM4: failing, see above' >&2; exit 1; }

# LL1-LL7, LL11 (docs/work/lean-loop-prompts/plan.md): the rare branches of the four big loop prompts live in
# guides/loop/. Each prompt keeps one pointer line per branch: its condition, its guide and what the guide does.
ll_dir="$ROOT/.claude/guides/loop"
# <id> <slice> <guide> <needle>…: one line of the slice names the guide and holds every needle.
ll_ptr() {
    local id="$1" slice="$2" guide="$3" line n ok
    shift 3
    while IFS= read -r line; do
        ok=1
        for n in "$@"; do [[ "$line" == *"$n"* ]] || ok=0; done
        [[ "$ok" -eq 1 ]] && return 0
    done < <(grep -F -- "\`.claude/guides/loop/$guide.md\`" <<<"$slice" || true)
    echo "$id: no pointer to $guide.md holding: $*" >&2
    PK_FAIL=1
}
ll_part() { section "$@" || true; }
ll_o_mode="$(ll_part "$ORCH" '## Validation mode' '## Automatic checkpoints')"
ll_o_p1="$(ll_part "$ORCH" '## Phase 1 —' '## Phase 2 —')"
ll_o_s0="$(ll_part "$ORCH" '0. **Closing check**' '1. **Small pipeline**')"
ll_o_s1="$(ll_part "$ORCH" '1. **Small pipeline**' '2. Parse the optional')"
ll_o_fork="$(ll_part "$ORCH" '## Phase 0.5 —' '## Phase 1 —')"
ll_o_p4="$(ll_part "$ORCH" '## Phase 4 —' '## Phase 5 —')"
ll_o_p5="$(ll_part "$ORCH" '## Phase 5 —' '## Phase 6 —')"
ll_p7="$(ll_part "$PLAN" '7. **TEST PLAN GATE' '8. **Stop')"
ll_r0="$(ll_part "$REVIEW" '### Stage 0 —' '### Stage 0bis')"
ll_r1="$(ll_part "$REVIEW" '### Stage 1 —' '### Stage 2 —')"
ll_r5="$(ll_part "$REVIEW" '5. Propose the fixes' '## Output')"
ll_s4="$(ll_part "$SHIP" '### 4. Commit' '### 4bis')"
ll_s_pr="$(ll_part "$SHIP" '#### 4bis-PR' '#### 4bis-local')"
ll_s_local="$(ll_part "$SHIP" '#### 4bis-local' '### 5.')"
ll_s_small="$(ll_part "$SHIP" '## Small-ticket integration' '## Output')"
ll_ptr 'LL1 row 1' "$ll_o_mode" auto "\`Validation:\` line" 'Phase 0 answer' "prints \`auto\` or \`blocked\`" 'adds to'
ll_ptr 'LL1 row 2' "$ll_o_p1" auto "\`Validation:\` line" 'Phase 0 answer' '"Contract gate"' 'adds to' 'before Phase 2'
ll_ptr 'LL1 row 3' "$ll_p7" auto "prints \`auto\`" '"Plan gate"' 'replaces this step'
ll_ptr 'LL1 row 4' "$ll_r5" auto "prints \`auto\`" '"Review"' 'replaces this step'
ll_ptr 'LL1 row 5' "$ll_s_pr" auto "prints \`auto\` or \`blocked\`" '"Ship"' 'adds to'
ll_ptr 'LL1 row 6' "$ll_o_s0" closing "\`grep -rls --include=handoff.md --exclude-dir=node_modules '^phase: awaiting-merge' docs/work .claude/worktrees\`" '"Closing check"' 'adds to'
# The condition is run as written: a glob that matches nothing aborts the command under zsh, so it holds none.
ll_row6() {
    local d="$WS/ll6" cmd main='docs/work/x/handoff.md' tree='.claude/worktrees/t/docs/work/y/handoff.md'
    cmd="$(grep -F -- "\`.claude/guides/loop/closing.md\`" <<<"$ll_o_s0" || true)"
    cmd="${cmd#*\`}"
    cmd="${cmd%%\`*}"
    [[ -n "$cmd" && "$cmd" != *[\*\?\[]* ]] || return 1
    mkdir -p "$d/docs/work/x" "$d/docs/work/z"
    echo 'phase: awaiting-merge' >"$d/$main"
    echo 'phase: shipped' >"$d/docs/work/z/handoff.md"
    [[ "$(cd "$d" && bash -c "$cmd" </dev/null)" == "$main" ]] || return 1
    mkdir -p "$d/${tree%/*}"
    echo 'phase: awaiting-merge' >"$d/$tree"
    [[ "$(cd "$d" && bash -c "$cmd" </dev/null | LC_ALL=C sort)" == "$tree"$'\n'"$main" ]]
}
pk 'LL1 row 6 no glob' ll_row6
ll_ptr 'LL1 row 7' "$ll_s_local" closing 'is merged, with a remote or not' 'kit-local track with no remote' 'before the merge' '"Clean-up"' 'replaces this item'
ll_ptr 'LL1 row 8' "$ll_o_s1" small 'which steps are skipped' 'adds to'
ll_ptr 'LL1 row 9' "$ll_s_small" small "\`Pipeline: small\`" '"Ship"' 'adds to'
ll_ptr 'LL1 row 9 before the commit' "$ll_s4" small "\`Pipeline: small\`" '"Ship"' 'adds to'
ll_ptr 'LL1 row 10' "$ll_o_fork" fork "\`git worktree list\`" 'more than one tree' "\`IN LOOP\`" "other than \`shipped\`" 'in the background' 'adds to'
ll_ptr 'LL1 row 11' "$ll_s_local" no-remote "\`git remote get-url origin\` fails" 'holds items 1 and 2' 'item 3' 'still apply'
ll_ptr 'LL1 row 12' "$ll_r0" ui-review "\`.tsx\`, \`.jsx\`, \`.css\` or \`.html\`" 'what a user sees' '"Stage 0"' 'adds to'
ll_ptr 'LL1 row 13' "$ll_r1" ui-review 'crosses screens or depends on a guard' '"E2E"' 'adds to'
ll_ptr 'LL1 row 14' "$ll_r1" ui-review "\`ui\`" 'overruled' '"Screenshots"' 'adds to'
ll_ptr 'LL1 row 15' "$ll_s4" ui-review "\`Screenshots run:\` line" '"Ship"' 'adds to' 'its order replaces the one above'
ll_ptr 'LL1 row 15 after the PR' "$ll_s_pr" ui-review "\`Screenshots run:\` line" '"Ship"' 'item 4 (the prune)' 'adds to'
ll_ptr 'LL1 row 16' "$ll_o_p4" frozen-cases 'frozen case must change' 'no gate row' 'adds to'
ll_ptr 'LL1 row 17' "$ll_p7" frozen-cases 'test-after file' '"Declared rewrites"' 'adds to'
ll_ptr 'LL1 row 18 execute' "$ll_o_p4" codex "\`provider: codex\`" "\`codex --version\` succeeds" "\`--inline-execute\` was not given" 'adds to'
ll_ptr 'LL1 row 18 fixes' "$ll_o_p5" codex "\`provider: codex\`" "\`codex --version\` succeeds" "\`--inline-execute\` was not given" "replaces the \`implementer\` bullet" 'never both'
# LL2 the guides: each exists, says who sends to it, holds the sections the pointers name; none is an orphan.
ll_guide() { # <guide> <prompt>… -- <heading>…
    local f="$ll_dir/$1.md" name="$1" head n
    shift
    pk "LL2 $name" test -s "$f"
    [[ -s "$f" ]] || return 0
    head="$(sed -n 1,6p "$f")"
    while [[ "$1" != -- ]]; do pk "LL2 $name sent by $1" has_in "$head" "loop/$1.md"; shift; done
    shift
    for n in "$@"; do pk "LL2 $name section $n" grep -Fxq -- "## $n" "$f"; done
}
ll_guide auto orchestrate plan review ship -- 'Every gate after the contract' 'Contract gate' 'Plan gate' 'Review' 'Ship'
ll_guide small orchestrate ship -- 'Pipeline' 'Ship'
ll_guide fork orchestrate -- 'Whether and how to fork' 'The contract goes with the track'
ll_guide closing orchestrate ship -- 'Closing check' 'Clean-up'
ll_guide no-remote ship -- 'Before the merge'
ll_guide ui-review review ship -- 'Stage 0' 'E2E' 'Screenshots' 'Ship'
ll_guide frozen-cases orchestrate plan -- 'A frozen case must change' 'Declared rewrites'
ll_guide codex orchestrate -- 'EXECUTE' 'Review fixes'
pk 'LL2 eight guides' test "$(find "$ll_dir" -name '*.md' 2>/dev/null | wc -l)" -eq 8
for ll_f in "$ll_dir"/*.md; do
    [[ -f "$ll_f" ]] || continue
    pk "LL2 named $(basename "$ll_f")" grep -Fq -- "\`.claude/guides/loop/$(basename "$ll_f")\`" "$ORCH" "$PLAN" "$REVIEW" "$SHIP"
done
ll_auto_plan="$(ll_part "$ll_dir/auto.md" '## Plan gate' '## Review' 2>/dev/null)"
pk 'LL2 auto sends to the declared rewrites' has_in "$ll_auto_plan" "\`.claude/guides/loop/frozen-cases.md\`, \"Declared rewrites\""
# LL3 a moved branch left its prompt and reached its guide, one telling sentence per row.
ll_moved() { # <id> <prompt> <guide> <sentence>
    pk "LL3 $1 left" sm_lacks "$2" "$4"
    if [[ -f "$ll_dir/$3.md" ]]; then pk "LL3 $1 arrived" rp_has "$ll_dir/$3.md" "$4"; else pk "LL3 $1 arrived" false; fi
}
ll_moved 'gate table' "$ORCH" auto "| Plan-critic \`interpretation\` findings | the user | the \`arbiter\` |"
ll_moved 'auto asks' "$ORCH" auto 'never resumed, never the agent that asked'
ll_moved 'contradicted contract' "$ORCH" auto 'never rewrite the contract'
ll_moved 'blocked stop' "$ORCH" auto 'the run that blocked never asks'
ll_moved 'contract gate' "$ORCH" auto 'the one stop after the framing'
ll_moved 'closing check' "$ORCH" closing 'say the commits never reached the default branch'
ll_moved 'small pipeline' "$ORCH" small 'never a fresh judgment pass and never a second fix batch'
ll_moved 'small review' "$ORCH" small 'replaced by the review of Phase 0 step 1'
ll_moved 'small conclusion' "$ORCH" small 'no next feature; the ship cleanup commands'
ll_moved 'fork' "$ORCH" fork 'would hold no kit and the git hook denies it'
ll_moved 'contract in the track' "$ORCH" fork 'never the text by eye'
ll_moved 'codex execute' "$ORCH" codex 'a question Codex stopped on goes to the user'
ll_moved 'codex fixes' "$ORCH" codex 'Codex routed for `review-fixes` and running'
ll_moved 'unfreeze queue' "$ORCH" frozen-cases 'stops once for the whole batch'
ll_moved 'plan gate in auto' "$PLAN" auto "takes the whole gate"
ll_moved 'widening in auto' "$PLAN" auto "is never the arbiter's"
ll_moved 'declared rewrites' "$PLAN" frozen-cases 'does not report it as an undeclared rewrite'
ll_moved 'stage 0 why' "$REVIEW" ui-review 'the one place someone actually looks'
ll_moved 'stage 0 steps' "$REVIEW" ui-review 'an artboard edited after the gate'
ll_moved 'stage 0 gaps' "$REVIEW" ui-review 'the review shipped a screen nobody looked at'
ll_moved 'e2e' "$REVIEW" ui-review 'Each tester owns one spec file'
ll_moved 'screenshots' "$REVIEW" ui-review 'Its failing exit is expected and is not a finding'
ll_moved 'review in auto' "$REVIEW" auto 'in the same mechanism → blocked stop'
ll_moved 'publish order' "$SHIP" ui-review 'the agent runs Publish steps 1-5'
ll_moved 'prune' "$SHIP" ui-review 'delete nothing by hand'
ll_moved 'ship in auto' "$SHIP" auto 'a blocked stop pushes nothing and opens no PR'
ll_moved 'local merge' "$SHIP" no-remote 'the code that merges is not the code you tested'
ll_moved 'clean-up' "$SHIP" closing 'mind who is standing where'
ll_moved 'small ship' "$SHIP" small 'Step 5 has no board line to move'
ll_moved 'small last line' "$SHIP" small 'For a small ticket, print its cleanup'
# LL4 what loop-record.py parses, character for character, each in one place.
ll_line() { local f="$1"; [[ -f "$f" ]] && grep -Eq -- "$2" "$f"; }
pk 'LL4 contract go' ll_line "$ll_dir/auto.md" '^Contract go — docs/work/<slug>/research\.md$'
pk 'LL4 contract mode' next_line_is "$(cat "$ll_dir/auto.md" 2>/dev/null)" 'Contract go — docs/work/<slug>/research.md' 'Validation: auto'
for n in "header \`Contract gate\`" "header \`Kit release\`" "\`Kit release — docs/work/<slug>/research.md\`"; do
    if [[ -f "$ll_dir/auto.md" ]]; then pk "LL4 $n" rp_has "$ll_dir/auto.md" "$n"; else pk "LL4 $n" false; fi
done
pk 'LL4 plan go' grep -Eq '^ +Plan go — docs/work/<slug>/plan\.md$' "$PLAN"
pk 'LL4 release' has "$ORCH" "\`Release — docs/work/<slug>/handoff.md\`"
# LL5 the order of Phase 0, LL6 `moi` stands alone, LL7 which source of the mode each place reads.
pk 'LL5 order' in_order "$(ll_part "$ORCH" '0. **Closing check**' '4. **Take the entry**')" "\`.claude/guides/loop/closing.md\`" \
    "\`.claude/guides/loop/small.md\`" '2. Parse the optional' '3. **FEATURE READY check**'
pk 'LL6 moi gates' has_in "$(tr -s ' \n' '  ' <<<"$ll_o_mode")" "In \`moi\`, every gate after the contract is the user's: the mock-up, the contract at the first gate, the plan-critic's \`interpretation\` findings, the open questions and the test plan, a frozen-test correction. In both modes the agent commits, pushes and opens the PR; the user merges."
pk 'LL6 plan gate' in_order "$ll_p7" "\`.claude/guides/loop/auto.md\`" "The rest of" "this step is the \`moi\` gate." 'Plan go —'
for ll_t in "$ll_p7" "$ll_r5" "$ll_s_pr"; do
    pk 'LL7 mode alone' lacks_in "$(grep -F 'guides/loop/auto.md' <<<"$ll_t" || true)" 'Validation:'
    pk 'LL7 names the mode' has_in "$(grep -F 'guides/loop/auto.md' <<<"$ll_t" || true)" 'loop-record.py --mode'
done
# LL11 a merged track with a remote reaches the clean-up too.
pk 'LL11 from the PR' has_in "$ll_s_pr" "\`4bis-local\` item 3"
pk 'LL11 from the closing check' has_in "$(ll_part "$ll_dir/closing.md" '## Closing check' '## Clean-up' 2>/dev/null)" "\`4bis-local\` item 3"
[[ "$PK_FAIL" -eq 0 ]] || { echo 'LL1-LL11: failing, see above' >&2; exit 1; }

# ST18-ST29 (docs/work/small-token-pass/plan.md).
# ST18 the two rare procedures of the `github` agent: one pointer line each, its condition and its guide.
st_ptr() { # <id> <guide> <needle>…: one line of the prompt names the guide and holds every needle
    local id="$1" guide="$2" line n ok
    shift 2
    while IFS= read -r line; do
        ok=1
        for n in "$@"; do [[ "$line" == *"$n"* ]] || ok=0; done
        [[ "$ok" -eq 1 ]] && return 0
    done < <(grep -F -- "→ \`.claude/guides/github/$guide.md\`" "$GITHUB_AGENT" || true)
    echo "$id: no pointer to $guide.md holding: $*" >&2
    PK_FAIL=1
}
st_ptr 'ST18 screenshots' pr-screenshots "\`Screenshots run:\` dir" "whose screenshots were published is \`MERGED\`" 'Read the file in full before acting'
st_ptr 'ST18 merge' merge-back "integrate a \`feat/<slug>\` branch" "\`feat/small-<name>\`" 'Read the file in full before acting'
for st_f in "$G_SHOTS" "$G_MERGE"; do
    pk "ST18 $(basename "$st_f") names its sender" has_in "$(sed -n 1,4p "$st_f" 2>/dev/null)" "\`.claude/agents/github.md\`"
    pk "ST18 $(basename "$st_f") has a body" test "$(wc -l <"$st_f" 2>/dev/null || echo 0)" -gt 20
done
pk 'ST18 publish steps located' test "$(rp_flat "$GITHUB_AGENT" | grep -oE 'ublish \(?steps 1-5 (of|in) `\.claude/guides/github/pr-screenshots\.md`' | wc -l)" -eq 2
pk 'ST18 no dangling below' cp_no_re "$(rp_flat "$GITHUB_AGENT")" 'steps 1-5\)? below'
pk 'ST18 ui-review' rp_has "$G_UI" "Publish steps 1-5 (\`.claude/guides/github/pr-screenshots.md\`)"
# ST19 each sentence and exact command that moved left the prompt and reached its guide.
st_moved() { # <guide file> <text>
    pk "ST19 left: $2" sm_lacks "$GITHUB_AGENT" "$2"
    if [[ -f "$1" ]]; then pk "ST19 arrived: $2" rp_has "$1" "$2"; else pk "ST19 arrived: $2" false; fi
}
for st_t in 'Images never land on the work branch' 'has no settings allow, so each call prompts' \
    'python3 .claude/hooks/kit-pr-assets.py plan --dir <run dir> --branch <B> --sha <sha> --repo <owner/name>' \
    'Show the image list and its URLs. **Ask** (`moi`)' 'images are world-readable: test data only' \
    '`python3 .claude/hooks/kit-pr-assets.py commit` with the same args' '`git push origin refs/heads/pr-assets` in that bare form' \
    '`python3 .claude/hooks/kit-pr-assets.py section` with the same args' 'Exit 2 is a refusal with its reason on stderr: report it, never retry around it' \
    'gh pr view <n> --json body -q .body > <scratchpad>/pr-<n>-body.md' \
    'python3 .claude/hooks/kit-pr-assets.py drop --branch <B> --body-file <scratchpad>/pr-<n>-body.md' \
    'Show the removed folders (`git show --stat refs/heads/pr-assets`). **Ask**' 'Never put any other image host in a PR body'; do
    st_moved "$G_SHOTS" "$st_t"
done
for st_t in 'gh pr create --repo <owner/repo> --base <Base> --head feat/small-<name>' 'git -C <main-tree> merge --ff-only feat/small-<name>' \
    'that **no other merge is in flight**' 'Conflicts → stop and report them' 'the gates must be re-run **before** the merge' \
    '`git diff --stat <base>...<branch>` and the exact merge command. **Ask. Then merge.**' 'Copy nothing yourself' \
    '`git worktree remove .claude/worktrees/<slug>` — never `--force` on a dirty tree' '`git branch -d feat/<slug>`' \
    'worktree still active, main thread must exit it' 'Do not copy `docs/work/` and do not clean up'; do
    st_moved "$G_MERGE" "$st_t"
done
# ST20 the validation gate stays in the prompt: its two exact forms, its bans, what needs a go first.
st_gate="$(section "$GITHUB_AGENT" '## The validation gate (most important)' '## Method' | tr -s ' \n' '  ' || true)"
for st_t in 'Anything **local** (stage, commit, read state) you do directly' 'git push -u origin <branch>' \
    'gh pr create --repo <owner/repo> --base <recorded base> --head <branch> --title "<title>" --body-file docs/work/<slug>/pr-body.md' \
    'read it, never write it' 'never prefixed by a `cd`' 'report it, never retry around it' \
    '`gh pr merge`, `gh pr edit`, a force-push (`--force`, `--force-with-lease`), the `gh issue` commands, `gh … comment`, any other push' \
    '**and every local merge back of a track'"'"'s branch into the base branch** requires the user'"'"'s explicit go-ahead **first**' \
    'never try to bypass or pre-authorize it' 'Never push or open a PR "to be helpful" if the user only asked to commit'; do
    pk "ST20 $st_t" has_in "$st_gate" "$st_t"
done
# ST21 the two sentences PR #76 moved to the `tests` checklist left /loop:review and are there.
for st_t in 'An assertion that migrated toward what the code happens to do is a **Major**, even with the suite green' \
    'A case **added** beyond the plan is the one legitimate divergence'; do
    pk "ST21 left: $st_t" sm_lacks "$REVIEW" "$st_t"
    pk "ST21 arrived: $st_t" rp_has "$TESTS_GUIDE" "$st_t"
done
# ST22 every loop pointer asks whether the guide is still in the context, not whether it was once read.
st_ptrs="$(grep -hF -- "→ \`.claude/guides/loop/" "$ORCH" "$PLAN" "$REVIEW" "$SHIP" || true)"
pk 'ST22 21 pointers' test "$(wc -l <<<"$st_ptrs")" -eq 21
pk 'ST22 still in your context' test "$(grep -cF 'Read the file in full first, unless it is still in your context' <<<"$st_ptrs")" -eq 21
pk 'ST22 old wording' bash -c '! grep -rqF "already read in this session" "$@"' _ "$ROOT/.claude/commands" "$ROOT/.claude/guides" "$ROOT/.claude/agents"
# ST23 the rule table of the three judging agents, row by row.
st_rows=('| where code goes, an import, `Result`, a file'"'"'s size, the backend layout | `02-architecture.md` |'
    '| `any`, an explicit return type, Zod at a boundary, JSDoc, a comment, memoization, accessibility, SOLID, the language of a message | `03-conventions.md` |'
    '| where a state lives; a loading, error or empty state | `04-state.md`; `08-feedback.md` |'
    '| test-first layers, the freeze, mocks, expected values, coverage | `05-testing.md` |'
    '| the data client, a privileged key, authorization, a dependency or version; a schema change | `01-stack.md`; `06-database.md` |'
    '| anything in a Python backend | `07-backend.md`, when it exists |')
for la_agent in reviewer verifier plan-critic; do
    for st_t in "${st_rows[@]}"; do pk "ST23 [$la_agent] $st_t" grep -Fxq -- "$st_t" "$(la_file "$la_agent")"; done
done
la_fields reviewer '- path:line — problem + why it breaks' '- path:line — problem' 'class: <class>'
la_fields story-critic '- [<story id or SET>] <problem> → <concrete fix>' '- [<story id or SET>] <problem> → <fix>' '- <FR/NFR> → <story ids or ORPHAN>'
pk 'ST23 [e2e-tester] redirection' rp_has "$(la_file e2e-tester)" 'never from the shell (`python3 -`/`-c`, `node -e`, `perl -i`, heredocs, redirection)'
# ST26 an overlay adds local rules, it lifts no ban; the two agents that hold Write get the write half too.
for la_agent in "${LA_AGENTS[@]}"; do
    pk "ST26 [$la_agent] overlay limit" has_in "$(la_ctx "$la_agent")" 'An overlay never lifts a ban of this file.'
done
for la_agent in e2e-tester story-writer; do
    pk "ST26 [$la_agent] secret write" has_in "$(la_ctx "$la_agent")" 'Never write one either'
done
for la_agent in reviewer verifier plan-critic; do
    pk "ST26 [$la_agent] overlay text" rp_has "$ROOT/.claude/overlays/agents/$la_agent.md" 'record it as Minor' \
        'A secret read and the loop record are outside this rule'
done
# ST27 a pass with no worktree ends on `phase: shipped`, written before its branch goes.
st_clean="$(tr -s ' \n' '  ' <<<"$g_clean")"
pk ST27 in_order "$st_clean" 'No worktree →' 'after `/loop:ship` step 5' 'loop-record.py --clear' 'phase: shipped' 'when it is not written yet' 'git branch -d feat/<slug>' 'A **kit-local** worktree'
# ST28 the kit-local track hands over before the merge.
pk ST28 in_order "$st_clean" 'The track session' 'before the merge' '`phase: awaiting-merge` with `pr: none`' 'kit-track.py close <slug>` and stops'
pk 'ST28 both main-tree commands, merge first' in_order "$st_clean" 'The track session' 'git -C <main-tree> merge --ff-only feat/<slug>' 'kit-track.py close <slug>` and stops'
st_item2="$(sed -n '/^2\. /,$p' "$G_LOCAL" | tr -s ' \n' '  ')"
pk 'ST28 no-remote item 2' in_order "$st_item2" 'kit-local' 'does not merge' 'item 3'
# ST21 the section of a frozen case is readable on its own.
pk 'ST21 frozen-cases opens alone' rp_has "$G_FROZEN" '## A frozen case must change A correction that no gate row covers is the one step of EXECUTE'
# ST24 the five texts that said a rule with no `@` line never loads say what really happens.
st_false='without one never loads|\*\*never reaches a session|never reaches a session|[Nn]othing walks|no directory is walked|Nothing else walks'
for st_f in CLAUDE.md .claude/guides/rules-index.md .claude/commands/kit/doctor.md docs/RATIONALE.md .claude/hooks/kit-doctor.py; do
    st_t="$(rp_flat "$ROOT/$st_f")"
    pk "ST24 $st_f, false statement" cp_no_re "$st_t" "$st_false"
    pk "ST24 $st_f, no @ line" grep -Eiq 'loads? at (every )?launch' <<<"$st_t"
    pk "ST24 $st_f, paths:" grep -Eq '`paths:`[^.]*(touch|on demand)|(touch|on demand)[^.]*`paths:`' <<<"$st_t"
done
# ST25 the backend rule arrives after the first Python file is touched: whoever creates one reads it before.
st_flat() { tr -s ' \n' '  ' <<<"$1"; }
for st_t in "$(st_flat "$ll_o_p4")" "$(rp_flat "$ROOT/.claude/agents/implementer.md")" "$(rp_flat "$ROOT/AGENTS.md")"; do
    pk "ST25 ${st_t:0:40}" grep -Eiq 'before (creating|the first|your first)[^.]*Python file[^.]*`\.claude/rules/07-backend\.md`|`\.claude/rules/07-backend\.md`[^.]*before (creating|the first|your first)[^.]*Python file' <<<"$st_t"
done
[[ "$PK_FAIL" -eq 0 ]] || { echo 'ST18-ST29: failing, see above' >&2; exit 1; }

# TF1-TF7 (trial-false-signals): the prompts give the right answer in the six cases of the EcoCrew trial.
tf_flat() { tr -s ' \n' '  ' <"$1"; }
tf_text() { tr -s ' \n' '  ' <<<"$1"; }
# TF1 a false `orphaned` is retried once on a fresh default branch, in both closing checks.
for tf_f in "$G_CLOSING" "$TRACKS"; do
    pk "TF1 $(basename "$tf_f")" in_order "$(tf_flat "$tf_f")" '`orphaned:<b>` → run `git fetch origin` once and ask the script again' \
        'Still `orphaned` → say the commits never reached the default branch'
done
# TF2 the background set has a surface, in the prompts that start it and where it is declared.
for tf_f in "$REVIEW" "$ORCHESTRATE"; do
    pk "TF2 $(basename "$tf_f")" has_in "$(tf_flat "$tf_f")" \
        'python3 .claude/hooks/kit-fullset.py run --base <the plan'"'"'s Base> --surface <path> -- <command>'
done
pk 'TF2 ship.md' has_in "$(tf_flat "$SHIP")" '`Surface: <path> [<path>…]`'
pk 'TF2 overlay template' has_in "$(tf_flat "$ROOT/templates/overlays/commands/loop/ship.md")" '`Surface: <path> [<path>…]`'
# TF3, TF4, TF6 the full text goes in the message, a bounded view in the question, the parsed lines first.
tf_budget='the objective in 300 characters at most, the touched areas in 300 at most, the `majeur` gaps in 500 at most'
tf_ui="$(section "$INTERFACE" '5. **INTERFACE GATE' '6. **Write**' || true)"
tf_i=0
for tf_t in "$pk_cg" "$pk_plan7" "$tf_ui"; do
    tf_i=$((tf_i + 1))
    tf_t="$(tf_text "$tf_t")"
    pk "TF3.$tf_i message, then question" in_order "$tf_t" 'in the message, before the call' 'Contract (validated by this go)' 'The question holds only'
    pk "TF4.$tf_i budgets" has_in "$tf_t" "$tf_budget"
    pk "TF4.$tf_i limit" has_in "$tf_t" 'A question never passes 1,800 characters'
done
pk 'TF6 contract gate' next_line_is "$pk_cg" 'Contract go — docs/work/<slug>/research.md' 'Validation: auto'
pk 'TF6 plan gate' next_line_is "$pk_plan7" 'Plan go — docs/work/<slug>/plan.md' '   Frozen cases to amend:'
# TF5 a question filled to its budgets from the longest spec fits; the old form did not. Python counts
# characters whatever the locale.
tf_sizes="$(python3 -I - "$ROOT" <<'PY'
import re, sys
from pathlib import Path

root = Path(sys.argv[1])
specs = {p: p.read_text(encoding="utf-8") for p in (root / "docs/specs").glob("*.md")}
text = max(specs.values(), key=len)
slug = max((p.stem for p in specs), key=len)


def part(title: str) -> str:
    return re.search(rf"^## {title}.*?\n(.*?)(?=^## |\Z)", text, re.M | re.S).group(1).strip()


view = f"{part('Objective')[:300]}\n\n{part('Scope')[:300]}\n\n{part('Acceptance criteria')[:500]}\n+ 99 autres\n\n"
heads = (
    f"Contract go — docs/work/{slug}/research.md\nValidation: auto\n\n",
    f"Plan go — docs/work/{slug}/plan.md\nFrozen cases to amend:\nnone\n\nPermission widening:\nnone\n\n",
)
tail = f"docs/work/{slug}/research.md\ndocs/specs/{slug}.md\n\nPurge automatique : lance ./workflow.sh"
new = max(len(head + view + tail) for head in heads)
old = len(heads[0] + part("Objective") + part("Scope") + part("Acceptance criteria"))
print(new, old)
PY
)"
read -r tf_new tf_old <<<"$tf_sizes"
pk "TF5 bounded question (${tf_new:-none})" test "${tf_new:-9999}" -le 1800
pk "TF5 old form (${tf_old:-none})" test "${tf_old:-0}" -gt 2000
# TF7 one id rule for a rewritten test-after case, and its examples are ids the record hook reads.
for tf_f in "$PLAN" "$G_FROZEN" "$ARBITER"; do
    tf_t="$(tf_flat "$tf_f")"
    for tf_n in '`test_b3_x`' '`test_s27_ac5_a`' 'the next free `U` id'; do pk "TF7 $(basename "$tf_f") $tf_n" has_in "$tf_t" "$tf_n"; done
done
pk 'TF7 tests.md' has_in "$(tf_flat "$ROOT/.claude/skills/patterns/tests.md")" 'Test-after names carry none, except a rewritten case'
tf_ids="$(python3 -I - "$ROOT/.claude/hooks/loop-record.py" <<'PY'
import re, sys
from pathlib import Path

source = Path(sys.argv[1]).read_text(encoding="utf-8")
case = re.compile(re.search(r'^REWRITE_CASE_RE = re\.compile\(r"(.+)"\)$', source, re.M).group(1))
row = re.compile(re.search(r'^ROW_RE = re\.compile\(r"(.+)"\)$', source, re.M).group(1))
for name in ("test_b3_x", "B517", "test_s27_ac5_a", "U7", "S27"):
    print(name, bool(case.match(name)), bool(row.match(f"src/a.test.tsx | {name} | {'0' * 64}")))
PY
)"
pk 'TF7 ids' test "$tf_ids" = $'test_b3_x True True\nB517 True True\ntest_s27_ac5_a True True\nU7 True True\nS27 False False'
[[ "$PK_FAIL" -eq 0 ]] || { echo 'TF1-TF7: failing, see above' >&2; exit 1; }

echo 'workflow contract fixtures: green.'
