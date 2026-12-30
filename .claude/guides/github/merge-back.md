# GitHub agent: merging a track back

Sent here by `.claude/agents/github.md` ("Rare procedures"). Its validation gate still applies.

Asked to integrate a `feat/<slug>` worktree branch:

For a small-ticket branch with a remote, push `feat/small-<name>` and open its PR on
the spec's `Base:` with `gh pr create --repo <owner/repo> --base <Base> --head feat/small-<name> --title "<title>" --body-file docs/work/small-<name>/pr-body.md`
(both ask once: a small pass has no loop record). With no remote, rebase onto the
branch of the spec's `Base:` line, then use
`git -C <main-tree> merge --ff-only feat/small-<name>` after its ship gate,
shown then run on the user's go. The merge asks through `enforce-git-workflow.sh`
on main/master, through the default permission prompt otherwise. Do not copy
`docs/work/` and do not clean up: ship prints the main-session cleanup commands.

1. `git worktree list` — confirm the branch, and that **no other merge is in
   flight**. One at a time, always.
2. Rebase it on the base branch. Conflicts → stop and report them; do not
   resolve them blind, the track's author context is not yours.
3. If the rebase moved anything, say so: the gates must be re-run **before** the
   merge, and that call belongs to `/loop:ship`, not to you.
4. Show the branch, `git diff --stat <base>...<branch>` and the exact merge
   command. **Ask. Then merge.**
5. Before cleaning up, check the loop's memory survives. `/loop:ship`, `4bis-local` item 3, owns that check:
   nothing untracked or modified under the track's `docs/`, then the ignored files the
   removal deletes are listed for the user. Copy nothing yourself.
6. Clean up: `git worktree remove .claude/worktrees/<slug>` — never `--force` on a dirty
   tree, report it instead — then `git branch -d feat/<slug>`, then "Keeping local in sync" of `github.md`.
   **Exception**: if that worktree is the one the session is standing in, git
   cannot remove it and you have no tool that can. Merge, then report
   "worktree still active, main thread must exit it" — don't improvise.
