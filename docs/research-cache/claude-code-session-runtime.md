---
topic: claude-code-session-runtime
checked: 2026-12-27
stability: volatile
sources:
  - https://code.claude.com/docs/en/statusline.md
  - https://code.claude.com/docs/en/interactive-mode.md
  - https://code.claude.com/docs/en/settings-reference.md (chars 0-100000 of 502968; the autoCompactWindow entry itself was not reached)
  - https://code.claude.com/docs/en/model-config.md (chars 0-100000 held nothing on the question; answer in 100000-end of 147753)
  - https://code.claude.com/docs/en/hooks.md (chars 180000-280000 of 308565)
  - https://code.claude.com/docs/en/agent-view.md (chars 0-100000 of 141621)
  - web search (2 queries; result summaries only, no third-party page opened)
---

## 1. Status line stdin: context size in absolute tokens, used_percentage denominator, autoCompactWindow [fetched]
statusline.md, fields under `context_window`:
- `total_input_tokens`: "tokens currently in the context window, from the most recent API response"; sum of `input_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens`. `0` before the first API response. This is the context size in absolute tokens.
- `total_output_tokens`: output tokens of the most recent response. `0` before the first response.
- `context_window_size`: "Maximum context window size in tokens" (the model's window).
- `current_usage`: `input_tokens`, `output_tokens`, `cache_creation_input_tokens`, `cache_read_input_tokens` of the last API call. `null` until an API response exists; "`null` or all zeros after `/compact` until the next API call. Treat both as empty."
- `used_percentage`, `remaining_percentage` (= 100 - used): "may be `null` early in the session".
- Denominator, verbatim: "In a local session, `used_percentage` is `total_input_tokens` as a percentage of your auto-compact window, or of `context_window_size` when auto-compact is off. To track usage against the model's full context window, calculate `total_input_tokens * 100 / context_window_size`. Before v2.1.336, `used_percentage` was a percentage of `context_window_size`."
- So autoCompactWindow does change it (local session, auto-compact on).
- Doc also notes `/context` can read higher: the status line excludes messages added since the last response.

## 2. When the status line command runs; staleness [fetched]
Triggers: a new assistant message; `/compact` finishes; permission mode change; vim mode toggle; `statusLine.command` change; `refreshInterval` timer if set; a rate-limit window reaching `resets_at`; a warm prompt cache reaching `expires_at`.
- Debounce 300 ms (skipped for a `command` change): "rapid changes batch together and your script runs once after the changes stop". A new trigger while the script runs cancels the in-flight script.
- `refreshInterval`: optional, seconds, minimum 1; "Leave it unset to run only on events."
- "The event-driven triggers can go quiet when the main session is idle, for example while a coordinator waits on background subagents."
- So without refreshInterval a file written by the script has no age bound while idle; it reflects the last trigger. A cancelled run may never complete its write.

## 3. SubagentStart / SubagentStop for background and SendMessage-resumed agents; pairing id
- [fetched] SubagentStart, verbatim: "Runs when Claude spawns a subagent with the Agent tool, when Claude resumes a subagent, and each time an in-process agent team teammate handles a new message." Input: common fields plus `agent_id` ("unique identifier for the subagent") and `agent_type`.
- [cached, claude-code-hook-input.md section 7] SubagentStop carries `agent_id`, `agent_type`, `agent_transcript_path`, `last_assistant_message`, `stop_hook_active`, `background_tasks`, `session_crons`.
- Pairing: both events carry `agent_id`. No sentence read tells hooks to pair on it. The doc examples are formatted differently ("agent-abc123" on Start, "def456" on Stop).
- [not documented] Whether either fires differently for background agents (no statement restricts Start to foreground). Whether SubagentStop fires at the end of each resumed run. Whether a resumed agent keeps its `agent_id` (not read).
- [cached, unofficial, unopened] an issue report says SubagentStop does not fire when a background subagent is killed by TaskStop or "Exit and stop tasks".

## 4. Does Stop say whether background work is still running? [fetched]
Yes. "Stop hooks receive `stop_hook_active`, `last_assistant_message`, `background_tasks`, and `session_crons`." The arrays let hooks tell "session is done" from "session is paused waiting for background work to wake it back up"; "present when the task registry is reachable and are empty when nothing is in flight or scheduled".
- `background_tasks[]`: `id`, `type` (`shell`, `subagent`, `monitor`, `workflow`, `teammate`, `cloud session`, `MCP task`, or raw discriminant), `status`, `description` (cap 1000), `command` (shell/monitor), `agent_type` (subagent only), `server`/`tool` (monitor, MCP task), `name` (workflow).
- `session_crons[]`: `id`, `schedule`, `recurring`, `prompt`.
- SubagentStop receives the same arrays, scoped to the parent session.
- "Present when the task registry is reachable": treat an absent key as unknown, not as empty. The `status` values are not listed.

## 5. Background agents and shells when an interactive session ends
- [fetched] interactive-mode.md: "Background tasks are automatically cleaned up when Claude Code exits." On macOS/Linux, processes detached from the task's shell (`setsid`, `timeout`) stop too when stopped from `/tasks` or at exit. Backgrounding the session instead keeps them running.
- [fetched] agent-view.md: "If you exit a session while some kinds of background work are running, such as subagents or workflows, a `Background work is running` dialog warns that the work stops. Choose `Move to background and exit`..." (option absent when agent view is off). Moving carries over background shell commands, backgrounded subagents, `/loop` tasks; a dynamic workflow continues only if relaunched; a monitor stops. `CLAUDE_CODE_DISABLE_BG_EXIT_HANDOFF=1` stops started commands instead.
- [fetched] Ctrl+C: interrupts; with nothing running, first press clears input, second exits. Ctrl+D: second press within 800 ms exits. `Ctrl+X Ctrl+K` (twice) stops all background subagents.
- [fetched] In a session attached from agent view, `/exit`, double Ctrl+C, double Ctrl+D only detach; the session keeps running.
- [not documented] SIGTERM to the claude process (effect on agents or shells). Whether Ctrl+C/Ctrl+D exit shows the same dialog. Whether shell commands alone trigger the dialog.
- [unofficial, search summary only, unopened] reports of Bash children orphaned after SIGTERM, and of the `/exit` warning appearing with no agent running.

## 6. autoCompactWindow precedence and "auto" [fetched]
- `modelSettings.<model>.autoCompactWindow`: token count >= 100000, or `"auto"`; needs v2.1.288+. "For that model, the value takes precedence over a top-level `autoCompactWindow` in the same settings file."
- Across scopes: a higher-priority scope that sets a window "for that model or for every model" wins over a lower one (stated for `/autocompact` saving into user settings).
- `--autocompact <size>` overrides any settings scope, including managed.
- `CLAUDE_CODE_AUTO_COMPACT_WINDOW` takes precedence over `/autocompact`, the flag and the setting, unless Claude Code ignores its value. A bare number there is tokens (`200` = 200 tokens, clamped to the 100k minimum).
- The window is capped at the model's context window. `/autocompact` (no value) shows the session's window.
- `"auto"`: "an auto-compact window that Anthropic tunes per model", the default. On current native-1M models it is 400K and compaction runs at about 367K. It can be raised: >~180K of system prompt/tools/instructions per request; resume of a conversation past 400K (1M until compaction); scheduled tasks or self-hosted (1M); versions before v2.1.334 (1M). `/autocompact 1M` compacts at about 967K. Anthropic may set a different value per model.
- With no window set, other models compact at the context limit (200K for Sonnet 4.6 / Opus 4.6 without 1M, or with `CLAUDE_CODE_DISABLE_1M_CONTEXT=1`).

## Not found
- Any periodic status line refresh without `refreshInterval`.
- SubagentStop behaviour on resumed or background agents; an explicit Start/Stop pairing statement.
- SIGTERM behaviour of an interactive session.
- The other button label(s) of the `Background work is running` dialog.
- The `autoCompactWindow` entry of settings-reference (truncated; model-config answered).
