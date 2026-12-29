# Loop branch: work handed to Codex

Sent here by `.claude/commands/loop/orchestrate.md` (Phase 4 and Phase 5). Reasons and
measures: `.claude/guides/orchestrate.md`, "Codex in EXECUTE and review fixes".

## EXECUTE

`provider: codex` and Codex runs → you still do the
test-first layers, then at the first step that is not test-first (right after
`repository` or `services` goes green) write the handoff
(`phase: execute`, `execute_status: in-progress`, `codex_safe`), and **once the
Write has returned, in a later message**, run in the background, without polling:

```bash
./codex-handoff.sh docs/work/<slug>/handoff.md execute-green --auto
```

`codex_safe: yes` only when every remaining gate runs offline; a database test or
e2e step stays inline (the launcher refuses it, and a handoff older than the plan
or the last commit). Read `docs/work/<slug>/codex-last-message.txt` when it lands;
a question Codex stopped on goes to the user. Migrations never move:
`/database:migration` is yours whatever the provider.

## Review fixes

- Codex routed for `review-fixes` and running → the handoff (`phase: review`,
  `review_status: fixes-handed-to-codex`, `codex_safe`), same guards,
  `./codex-handoff.sh docs/work/<slug>/handoff.md review-fixes --auto`;
