---
topic: claude-code-subagent-context
checked: 2026-12-29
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
| `verifier` | Opus | 15,394 | 6,255 |
| `plan-critic` | Opus | 15,999 | 6,965 |
| `reviewer` | Opus | 16,093 | 7,000 |
| `story-critic` | Opus | 15,809 | 6,383 |
| `github` | Sonnet | 20,823 | 11,485 |
| `e2e-tester` | Sonnet | 25,366 | 15,991 |
| `story-writer` | Sonnet | 15,263 | 5,804 |

The seven last rows: 2026-12-29, same version, effort `medium`, each prompt with its carried bans. An agent then reads back the rule files its claims turn on: a median of 1,000 to 2,100 tokens for the three that judge code or plans. Runs and method: `docs/work/lean-agents-context/proof.md`.

The `MEMORY.md` removal is not documented: measure again after a Claude Code upgrade before relying on it.

## 3. How to measure
`claude -p` launches the agent with "use no tool and answer only ok" (`--strict-mcp-config --allowedTools Agent`). First turn = `input_tokens + cache_creation_input_tokens + cache_read_input_tokens` of the first `assistant` line in `~/.claude/projects/<project>/<session>/subagents/agent-*.jsonl`. Presence: search that transcript for a heading of each source, with a transcript from before the change as the positive control.

## Not found
- What a Claude Code older than 2.1.271 does with the key: not documented, not tested. If it ignores an unknown key, the agent simply loads everything as before; that is a supposition.
