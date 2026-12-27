---
description: Prepare a compact disk handoff so Codex can resume without replaying Claude's conversation
argument-hint: [entry/story/research/design/plan artifact path]
---

# /handoff:codex — persist the current state for Codex

Use this before the Claude allowance is exhausted, or whenever the user asks to
continue the active track with Codex. Do **not** launch Codex inside Claude Code:
write the handoff, stop, and give the user the external command.

`/loop:orchestrate` also writes this file itself, using the same template, at
two deliberate hand-off points when `.claude/workflow-routing.yml` names
`codex` for the role and Codex is on the `PATH`: the PLAN→EXECUTE boundary
(role `execute-green`) and after the REVIEW judgment pass (role
`review-fixes`). Same file, same frontmatter, same resume rules — this command
is not only a manual saturation fallback any more.

## Process

1. Resolve the artifact and its `docs/work/<slug>/` directory. Read only the
   entry, latest workflow artifacts, current story record, `git status --short`,
   `git diff --stat`, and deterministic results already recorded on disk.
2. Write `docs/work/<slug>/handoff.md` using the template below. Never
   paste source code, full diffs, conversation, secrets, or complete rule files.
3. Set `codex_safe: yes` only if every gate of the current step runs without
   network (front layers, unit tests); a backend test on a database or an e2e
   run makes it `no`. Codex's sandbox has no sockets, and `./codex-handoff.sh`
   refuses anything but `yes`.
4. Once the Write has returned, never in the same message, stop and print:
   `./codex-handoff.sh docs/work/<slug>/handoff.md`

## Template

```markdown
---
phase: execute        # research | interface | plan | execute | review | ship | awaiting-merge
pr: none              # <url> — only meaningful when phase: awaiting-merge
execute_status: in-progress   # in-progress | done — only meaningful when phase: execute
review_status: judgment       # judgment | fixes-handed-to-codex | fixes-done — only meaningful when phase: review
token_profile: economy
codex_safe: no                # yes only when every gate of this step runs offline
phase_restart: none           # none | requested | refused — requested only at a phase boundary (/loop:orchestrate)
phase_restarted:              # the phase of the last boundary restart, written by workflow.py
---

# Handoff: <feature>
Token profile: economy | standard | critical
Entry: <path>
Current phase: research | interface | plan | execute | review | ship | awaiting-merge
Worktree/branch: <path + branch, or main tree>

## Objective and acceptance criteria
<compact list; link to the source instead of duplicating long prose>

## Completed
- <durable result + artifact/file path>

## In progress
- <exact current task; RED/GREEN state if relevant>
- Next: <the next action; after a review round, the round and its verdict>

## Remaining
1. <next concrete action>
2. <following actions through ship>

## Changed files
- <path — purpose>

## Decisions and traps
- <decision/trap — source artifact section>

## Verification
- <command — last known result, or NOT RUN>

## Resume rules
- Read `AGENTS.md`, `CLAUDE.md`, this handoff, then only relevant rules.
- Preserve the token profile and existing artifacts.
- Never read `.env*`, credentials, keys, or secrets.
- Do not redo completed phases. Update this handoff when the phase changes —
  the frontmatter (`phase`/`execute_status`/`review_status`), not only the
  prose below it: that block is what a resuming session parses, the prose is
  for a human or Codex reading it directly.
```

If no work directory exists, create it using the slug rules from `/loop:research`.
The handoff is a checkpoint, not a second plan.

## Task: $ARGUMENTS
