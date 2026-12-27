- [security] workflow.py:159 — PROFILE_RE rejects `Token profile: critical (reason)`, used by 19 specs, so the fallback handoff says unknown (minor)
- [correctness] .claude/hooks/phase-restart.py:127 — the hook accepts folder names the supervisor rejects, so the session ends its turn and nothing continues it (minor)
- [correctness] .claude/hooks/phase-restart.py:137 — an indented phase_restart line is never rewritten, and a failed write to the handoff loses the block (minor)
- [correctness] .claude/hooks/phase-restart.py:141 — with .restart-ready present a refused phase request orders a session at 97% to start the next phase (minor)
- [security] .claude/hooks/phase-restart.py:113 — the draft .token-restart-request.tmp is not git-ignored (minor)
- [correctness] workflow.py:506 — restart_at_boundary reads the handoff as strict UTF-8 after the session was ended (minor)
- [tests] .claude/hooks/test-workflow-contracts.sh:700 — PR33 has a 0.5 s margin, and no case covers .restart-ready in an unsupervised session (minor)
- [correctness] workflow.py:400 — the timeout message says tasks are still running when the count is unknown or no request was written (minor)
- [correctness] .claude/commands/loop/orchestrate.md:117 — the loop text does not say what a missing .token-context means for supervised (minor)
- [correctness] .claude/hooks/next-feature-on-clear.py:117 — a supervised /clear drops the request but leaves .restart-ready, so a saturation wait can go on against the cleared conversation (minor)
- [correctness] .claude/settings.json:285 — /resume inside a supervised session leaves a pending request nobody withdraws, as /clear did (minor)
- [correctness] workflow.py — with `--add-dir`, Claude Code asks about the added folder in each new session, so a restart waits for an answer; say it in the docs (found in the live trial, minor)

Fixed in the review's fix batches and removed from this list: F6 and F7 (round 1), N2, N3 and N4 (round 2).
