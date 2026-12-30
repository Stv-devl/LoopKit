---
topic: claude-code-path-rules
checked: 2026-12-30
stability: volatile
sources:
  - https://code.claude.com/docs/en/memory
  - live probes on Claude Code 2.1.358 with Sonnet, 2026-12-30
---

## 1. What the documentation says
A rule in `.claude/rules/` without `paths:` loads at launch, with no `@` line needed. One with `paths:` loads when Claude works with a matching file. The header is removed from the context, and `paths` is the only key read.

## 2. What was measured (one run per case unless said)

| Case | Rule in the context |
| --- | --- |
| no matching file touched | no |
| Read, or Bash `cat`, of a matching file | yes |
| Write of a new file, nothing read before | yes, attached **after** the tool result |
| subagent, with and without `omitClaudeMd`, Read or Write | yes |
| `paths:` plus an `@` line in `CLAUDE.md` | yes, at launch: the import wins, in silence |
| neither | yes, at launch (one run said no; two repeats and the transcript say yes) |

The list `**/*.py`, `**/alembic.ini` matched `app/…`, `backend/app/…`, `backend/tests/…`, `alembic/versions/…`, `main.py` and `backend/alembic.ini`. It did not match `src/app/page.tsx` or `README.md`.

## 3. On an installed kit (`--fastapi`, same day)
Absent with no Python file touched; present after a Read; present after a creation. An `implementer` asked to create a Python file read the rule before the Write in 3 runs of 3, because its prompt says so.

## 4. Consequences
- A new file is written before its scoped rule arrives. Whoever creates one must be told to read the rule first.
- An `@` line left in a project cancels the header: the doctor and the installer both say it.

## 5. Limits
Probes under `/tmp` loaded no instruction file at all, controls included; the same cases inside this repository did. Cause not found: run a live check inside a repository. Check again after a Claude Code upgrade.
