# Loop branch: a project with no remote

Sent here by `.claude/commands/loop/ship.md` (`4bis-local`). It covers items 1 and 2;
the clean-up after the merge (item 3) and the red-gate paragraph stay in the command.

## Before the merge

Via the `github` agent:

1. Rebase `feat/<slug>` on the current base branch. If the rebase moved anything,
   **re-run the gates** — the code that merges is not the code you tested.
2. Present the branch, the diff summary, every `amended` frozen case of
   `## Gate` (section 2 of `/loop:ship`) — id, old and new case line, reason, and the test hunk
   from the diff, so the user confirms the change itself, not its description —
   the count of lines in `docs/work/<slug>/follow-ups.md` with its path (or
   `follow-ups: none`), no board line written from it,
   and the exact merge command, and **wait for the go-ahead**. Merging is as gated
   as pushing. A refused amendment first re-adds its
   `.tdd-unfrozen` entry (`<path>  # <id>: <reason>`), then goes back to EXECUTE and `/loop:review`.
   A **kit-local** worktree session (its `.claude/.kit-snapshot` exists) does not merge: once the gates
   are green and the above is presented, it goes to item 3 instead.
