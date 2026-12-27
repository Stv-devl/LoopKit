<!-- budget: 42 lines · /kit:doctor rules-budget -->
# Token budget

Persist one profile in every work artifact:

- `economy` default: grouped reads, main-thread synthesis, bounded optional fan-out.
- `standard`: split genuinely independent surfaces.
- `critical`: maximum independent challenge, only for payment, authorization,
  destructive data changes, or explicit user request; it also arms ship security.

Parallelise independent context, never merely separate outputs. Deterministic
gates always run: compute is not model context.

## Model tiers

| Tier | For | Effort | Agents |
| --- | --- | --- | --- |
| `inherit` | gates: judgement that can stop the loop | set at the call | `reviewer`, `verifier`, `story-critic`, `plan-critic`, `security-auditor`, `arbiter` |
| `sonnet` | tests from a validated plan | `high` | `test-writer` |
| `sonnet` | bounded production from a validated entry, and external-doc relevance | `medium` | `doc-researcher`, `story-writer`, `e2e-tester`, `designer`, `github`, `implementer` |
| `haiku` | bounded extraction/transcription | default | `explorer` |

`/database:migration` forks on `opus`: destructive data changes are `critical`
work. A gate never runs below the session model. Launch a gate with `effort: medium`,
`high` on a `critical` profile; a Claude Code without the call parameter runs it
at its default. The session runs Opus medium (`./workflow.sh`, `--critical` for
high). Agent `model:`/`effort:` lines are the enforced copy of this table.

## Never sleep to wait

Never sleep/poll for agents, builds, servers or migrations. Run a blocking
command and use its exit. Waiting on a human or external system ends the turn.

## Automatic thresholds

`.token-delegate` at 70%, `.token-warning` at 90%, `.token-stop-agents` at 95%,
`.restart-ready` at 97%, `.token-context` at 200000 tokens. At 70 hand GREEN layers to `implementer`.
At 95 start no agent; checkpoint. At 97 start no phase; the supervisor restarts Claude on the handoff (twice
per feature at most). From 200000 tokens a phase boundary asks for a fresh session, uncounted · `/loop:orchestrate`.
These measure context, unlike `.quota-warning`. Keep them synchronized with `token-statusline.py`.

Measurement and rationale: `.claude/guides/11-token-budget.md`.
