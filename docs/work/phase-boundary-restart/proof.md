# Proof: live trial of the phase restart
Token profile: economy

2026-12-27, Claude Code 2.1.358, a real `claude` (Haiku) in a pseudo-terminal, on a scratch project. It ran the
repository's own `workflow.py`, `phase-restart.py` and `token-statusline.py`; only the threshold was lowered, to 1000 tokens.
`workflow.py` was started directly, not through the one-line `workflow.sh`. A stand-in `/loop:orchestrate` command started
`sleep 15` in the background, requested the restart, then resumed on the next phase.

Final run, on the code after the review's two fix batches, launched with `--disallowedTools WebFetch WebSearch`:

| Time | What happened |
| --- | --- |
| 3.7 s | `.token-context`: 37421 tokens, `restart: yes`, `supervised: yes` |
| 6.7 s | the handoff says `phase: execute`, `phase_restart: requested` |
| 7.3 s | the `Stop` hook writes the request with its session id, `running: 1`; the session stays open |
| 21.2 s | the task ended and woke the session; its next `Stop` writes `running: 0`, same `since` |
| 22.0 s | the session is closed, `phase_restart: none`, `phase_restarted: execute`, `restarts: 0` |
| 25.1 s | a second session, with another session id, resumed at `execute` with nothing typed |

- An idle session ends cleanly on the supervisor's `/exit`: under one second, no SIGTERM needed (its delay is 8 s).
- The same run before the fixes gave the same result.
- **Limit found:** a run launched with `--add-dir <folder>` restarted, then the second session waited on Claude Code's own
  question about the added folder. That answer holds for one session only, so such a restart is not unattended. The kit
  must not answer it. The limit already applied to saturation restarts.
- Not covered here: a real pass above 200000 tokens, `auto` mode, a saturation, a running subagent (the task was a
  background shell). The suite covers the last two with a fake `claude`.
