# Research: restart on a fresh context at phase boundaries   (entry: docs/specs/phase-boundary-restart.md)
Token profile: economy

## Pattern to follow
- The saturation restart: `token-statusline.py:91-99` writes `.claude/.restart-ready`, `workflow.py:310-315` ends the session, `restart_after_saturation()` (`workflow.py:388-408`) counts it, `restart_arguments()` (`workflow.py:372-385`) opens `/loop:orchestrate <handoff>`.
- Turn-end hooks are already registered: `Stop` (`.claude/settings.json:248-258`) and `SubagentStop` (`:259-279`).

## Wiring points
- Markers: `token-statusline.py:53-99` (write), `workflow.py:19-23` and `:212-216` (constants, cleared at every launch).
- Marker lists to keep in step: `.gitignore:52-61`; `install.sh:477-488` (copy exclusions), `:814-817` (older installs), `:838-850` (fresh install); `kit-track.py:35-42`; `kit-doctor.py:964-969`. The prefix `.token-` is already excluded by glob in `install.sh` and `kit-track.py`.
- Thresholds: rule `11-token-budget.md:36-37`, check `kit-doctor.py:419-440`. Its pattern reads percentages only, so a token threshold would be ignored silently.
- Child environment: `workflow.py:221` sets `CLAUDE_PROJECT_DIR` only. Nothing tells a session it is supervised.
- Loop text: `orchestrate.md:93-109` (checkpoints), `:216-239` (resume), `:314-335` (Contract gate).
- Without the supervisor: `next-feature-on-clear.py:88-94` already resumes an `IN LOOP` line that has a handoff after `/clear`, when the work folder has the loop slug (`:44-62`).

## Reusable
- `update_frontmatter`, `read_frontmatter`, `restart_arguments`, `blocked_record` in `workflow.py`.
- The fake `claude` and supervisor harness: `test-workflow-contracts.sh:125-160`.
- The loop record needs no change: `auto` depends on the record's mode, the contract go and the branch (`loop-record.py:166-177`), not on the session. A new session on the same branch keeps `auto`, and no restart path clears it.

## Blast radius
- Kit code in the V8 `denied` class (`hook-guarded.sh:40-68`, `:212-214`): `workflow.py`, `.claude/hooks/*`, `.claude/scripts/*`, `install.sh` and the kit prompts. The first such write in `auto` needs the `Kit release` go, then the pass continues in `moi`.
- Docs that describe the restart: `docs/Claude_Workflows.md:254-262`, `README.md:124-133`, `docs/RATIONALE.md:144-148`, `11-token-budget.md` and its guide.
- Suites: `test-workflow-contracts.sh`, `test-kit-track.sh:83-84,187-189`, `test-install.sh:100-103`, `test-kit-doctor.sh` (no token-thresholds case today).

## Live DB state
n/a

## External surface
Details: `docs/research-cache/claude-code-session-runtime.md`.
- Context size in tokens: `context_window.total_input_tokens` in the status line payload, `0` before the first response [fetched].
- `used_percentage` is relative to the auto-compact window, about 400K on current 1M models, with compaction near 367K, about 92% [fetched].
- The status line has no refresh while the main session is idle, unless `refreshInterval` is set [fetched].
- The `Stop` hook input carries `background_tasks[]`, with id, type, status and `agent_type`. It is present only when the task registry is reachable, so an absent key means unknown [fetched].
- `/exit` with subagents running opens a `Background work is running` dialog [fetched].
- SIGTERM with work running, and whether `SubagentStop` fires after each resume: not documented [fetched].

## Écarts avec la vue
- mineur — « script qui demande le redémarrage » → a `Stop` hook can do it: it runs at each turn end and receives the running tasks. A script run from Bash would need a new allow-list entry (`.claude/settings.json:46-90`). `.claude/settings.json` gets a hook registration, no permission.
- mineur — « install.sh, kit-doctor.py, .gitignore » confirmed, plus `kit-track.py`, `docs/Claude_Workflows.md`, `README.md` and the suites above.

## Traps (points of vigilance for the review)
- `docs/Claude_Workflows.md:258-260` says the supervisor waits for an atomic boundary; `workflow.py:310-315` interrupts at once.
- A resume in phase `research` asks the Contract gate again (`orchestrate.md:225`, `:314-316`): the handoff must name the next phase before any restart after the contract go.
- `/exit` can open a dialog when work is running, so the supervisor must not send it before the running tasks are over. Today SIGTERM follows after 8 s.
- In `auto` the loop chains phases inside one turn: a turn-end hook never sees a boundary unless the loop text ends the turn there. Ending the turn without a restart would strand an `auto` pass: it must end only when the restart is certain.
- An absent `background_tasks` means unknown, never "nothing running".
- Background work can cross a boundary: `codex-handoff.sh --auto` and `kit-fullset.py run` (`orchestrate.md:385-390`, `:499-501`, `ship.md:80-84`).
- The status line value can be stale, and it drops after a compaction: the marker must be cleared below the threshold.
- `restarts` counts saturations only; a phase restart needs its own record, so that two in a row on one phase are refused.
- A blocked record and a usage limit keep priority over any restart (`workflow.py:484-502`).
- The profile has three spellings: `Token profile:` in the artifacts, `Token profile:` in the handoff body, `token_profile` in its frontmatter, which nothing reads. Ship reads the artifact (`ship.md:104`).
- `restart_arguments` drops `--critical`, but the pinned `--effort high` survives (`workflow.py:346-385`).
- `workflow.py` resolves paths from its own folder, `loop-record.py --mode` from the shell cwd.
- A review resume has no rule for `review_status: fixes-done` outside the small pipeline (`orchestrate.md:233-235`).

## Open questions
- Does a real supervised session end cleanly from an idle prompt after a `Stop` hook wrote the marker? Settled by one live trial of `./workflow.sh`; the fake `claude` cannot prove it.
- Is `background_tasks` present in the installed Claude Code version? Settled by logging one `Stop` payload during that trial.
- What does the restart do when the key is absent: wait for the bound then restart, or skip this boundary?
