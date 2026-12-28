---
topic: claude-code-subagent-context
checked: 2026-12-28
stability: volatile
sources:
  - https://code.claude.com/docs/en/sub-agents
  - local measurements, Claude Code 2.1.358 (subagent transcripts)
---

## 1. `omitClaudeMd: true` — what the docs promise
Agent frontmatter key, Claude Code 2.1.271 or later. The subagent starts "without the user, project, and local CLAUDE.md files". Managed policy files still load. Ignored when the agent is the main session (`--agent`). A subdirectory's `CLAUDE.md` and path-scoped rules still load when the agent works there (read from a summary, not verbatim).

## 2. What it removes in practice (measured, not promised)
In this repo, where the rules are `@` imports of `CLAUDE.md`: `CLAUDE.md`, every `.claude/rules/` file and the `MEMORY.md` index are gone. The git status snapshot stays.

| Agent | Model | First turn without the key | With it |
| --- | --- | --- | --- |
| throwaway, same prompt | Haiku | 12,233 | 2,449 |
| `arbiter` | Opus | 15,920 | 7,230 (its prompt also gained the carried rules) |

The `MEMORY.md` removal is not documented: measure again after a Claude Code upgrade before relying on it.

## 3. How to measure
`claude -p` launches the agent with "use no tool and answer only ok" (`--strict-mcp-config --allowedTools Agent`). First turn = `input_tokens + cache_creation_input_tokens + cache_read_input_tokens` of the first `assistant` line in `~/.claude/projects/<project>/<session>/subagents/agent-*.jsonl`. Presence: search that transcript for a heading of each source, with a transcript from before the change as the positive control.

## Not found
- What a Claude Code older than 2.1.271 does with the key: not documented, not tested. If it ignores an unknown key, the agent simply loads everything as before; that is a supposition.
