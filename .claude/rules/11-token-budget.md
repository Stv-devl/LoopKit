<!-- budget: 21 lines · /kit:doctor rules-budget -->
# Token budget

Persist one profile in every work artifact:

- `economy` default: grouped reads, main-thread synthesis, bounded optional fan-out.
- `standard`: split genuinely independent surfaces.
- `critical`: maximum independent challenge, only for payment, authorization,
  destructive data changes, or explicit user request; it also arms ship security.

Parallelise independent context, never merely separate outputs. Deterministic
gates always run: compute is not model context.

A gate never runs below the session model. Launch it with `effort: medium`,
`high` on a `critical` profile; without the call parameter it runs at its default.

Never sleep/poll for agents, builds, servers or migrations: run a blocking command
and use its exit. Waiting on a human or external system ends the turn.
At 95% of the context (`.claude/.token-stop-agents`) start no agent; checkpoint.

Model tiers, other thresholds, rationale: `.claude/guides/11-token-budget.md`.
