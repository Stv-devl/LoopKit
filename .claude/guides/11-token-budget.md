# Token budget — tiers, thresholds, rationale

Read when changing `.claude/rules/11-token-budget.md`, an agent's `model:` or
`effort:`, or a context threshold, or when auditing where a session's time and
tokens actually went. Not loaded at session start. `/kit:doctor` compares the
table and the thresholds below with their enforced copies.

## Model tiers

| Tier | For | Effort | Agents |
| --- | --- | --- | --- |
| `inherit` | gates: judgement that can stop the loop | set at the call | `reviewer`, `verifier`, `story-critic`, `plan-critic`, `security-auditor`, `arbiter` |
| `sonnet` | tests from a validated plan | `high` | `test-writer` |
| `sonnet` | bounded production from a validated entry, and external-doc relevance | `medium` | `doc-researcher`, `story-writer`, `e2e-tester`, `designer`, `github`, `implementer` |
| `haiku` | bounded extraction/transcription | default | `explorer` |

**Project slot `agent-tiers`** — `## agent-tiers` in `.claude/overlays/guides/11-token-budget.md`; absent → no project agent has a tier.

Agent `model:`/`effort:` lines are the enforced copy of this table.
`/database:migration` forks on `opus`: destructive data changes are `critical`
work. The session runs Opus medium (`./workflow.sh`, `--effort high` for high): `--critical`
raises the gates and `security-auditor`, never the session.

## Automatic thresholds

`.token-delegate` at 70%, `.token-warning` at 90%, `.token-stop-agents` at 95%,
`.restart-ready` at 97%, `.token-context` at 200000 tokens. `token-statusline.py`
is the enforced copy: change both together. These measure context, unlike
`.quota-warning`.

- At 70, GREEN layers go to `implementer`.
- At 95, start no agent; checkpoint.
- At 97, start no phase; the supervisor restarts Claude on the handoff, twice per feature at most.
- From 200000 tokens, a phase boundary asks for a fresh session, uncounted · `/loop:orchestrate`.

## Dead time is not free, and sleeping is how it gets created

Measured on this kit's reference project: one agent launched five children and
waited for them with `python3 -c "import time; time.sleep(285)"`, sixteen times.
It lived 43 minutes and spent **35 of them asleep**, doing 13 network calls in
the remainder. It was the single longest agent of the session, and it was the
one doing the least.

The failure mode is subtle because the transcript looks busy: the agent narrates
*"Four of five in. Waiting"*, then *"Still actively working"*, and neither line is
a lie from its point of view. Only the timestamps show that nothing happened for
five minutes.

That measurement is the whole reason the rule has no exception. An agent that
polls is not visibly broken — it has to be caught on the clock.

## Measure before optimising the loop

Method, tools and the three wrong hypotheses that motivated it:
**`docs/measuring-the-loop.md`**. Start from `.claude/hooks/hook-timings-report.sh`
and a pass over the session transcript.

It is out of the rules on purpose — it is read once when you audit the loop, not
in the session where you fix one line, and a token-budget rule that costs context
every turn would be a poor advertisement.

## Why the two threshold families are kept apart

The status line's four markers measure **context-window** use. `workflow.py`'s
one threshold (90) is parsed out of the CLI's *subscription* usage and lands in
`.quota-warning`. It shares a number with the context thresholds (90) and means an unrelated
thing — which is exactly how a report ends up claiming the context is full when
the quota is.

The supervisor clears all five markers (the four context ones and `.quota-warning`) and `.token-restart-request` at the
start of every `claude` launch, and reads `.restart-ready` and `.token-restart-request` alone. `.token-warning` and `.token-stop-agents` are
advisory: "start no new subagent at 95%" is a rule you honour, not one a process
enforces.

One hook detail worth keeping out of the rule: `token-statusline.py` clears
`.restart-ready` on a **hysteresis at 90**, not at its own 97, so a `/compact` does
not leave a stale handoff order behind.

## Why a phase boundary restarts at a token count

Every turn re-reads the whole context, so a large one is paid again at each call, and a
compaction drops details in the middle of a phase. A phase boundary loses nothing: the
handoff and the artifacts already hold the state. The threshold is absolute (200000 tokens)
because the cost follows the tokens, not the share of a window whose size changes with the model.
Figures: `docs/measurements/token-context-audit-2026-12-21.md`.

- `token-statusline.py` writes `.token-context` for one session: tokens, `restart`, `supervised`.
- The loop writes `phase_restart: requested` in the handoff and ends the turn.
- `phase-restart.py` (`Stop`) accepts, or refuses and blocks the stop so the session goes on.
  An accepted request counts the running tasks; a missing count is unknown, never zero.
- `workflow.py` ends the session when nothing runs. Past `CLAUDE_WORKFLOW_RESTART_WAIT`
  seconds (900) it stops waiting and prints it. A saturation waits the same way, because
  cutting a running agent loses its whole context for the few minutes it still needed.

These restarts are not counted among the two per feature: a boundary restart is planned, a
saturation says the phase was too big. The same `phase:` twice in a row is refused, so a pass cannot loop.

## Why effort is set per agent, and at the call for gates

The measured spend (`docs/measurements/token-baseline.md`) is mostly the main
session; output is about 5 % of tokens, so effort moves cost less than the model
and far less than context size. It is set anyway, because it is free to set and
the defaults were unchosen. Producers carry a fixed `effort:` in frontmatter:
`test-writer` high (a wrong test freezes), the rest medium. Gates carry none: a
fixed effort in frontmatter would override the call, and the call is where the
profile is known — medium in `economy`/`standard`, high in `critical`. A Claude
Code too old for the parameter runs the gate at its default: nothing breaks, but
`critical` loses its extra effort. `/kit:doctor` `agent-efforts` keeps the
frontmatter and the table in step.
