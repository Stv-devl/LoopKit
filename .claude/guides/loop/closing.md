# Loop branch: closing a pass whose PR moved

Sent here by `.claude/commands/loop/orchestrate.md` (Phase 0 step 0) and
`.claude/commands/loop/ship.md` (`4bis-local` item 3).

## Closing check

For each `docs/work/*/handoff.md` with
`phase: awaiting-merge` (main tree and every `.claude/worktrees/*`), run
`.claude/scripts/loop-pr-state.sh --chain <its branch>` (several handoffs → one call,
`.claude/scripts/loop-pr-state.sh --chain <branch> <branch>…`, one `<branch> <word>` line each):
- `closable` → first, only for the **main tree's** handoff whose HEAD is the pass's own branch
  `feat/<slug>` (a main-tree pass is still standing on its merged branch), switch it to the
  default branch (`gh repo view --json defaultBranchRef`, as `loop-pr-state.sh` reads it) and
  sync it as the `github` agent's "Keeping local in sync" does: `git switch <default branch>`,
  `git fetch origin`, `git merge --ff-only origin/<default branch>`; blocked or diverged →
  report it and stop on this pass; a worktree handoff skips the switch and the sync (git
  refuses a branch checked out in the main tree) and goes straight to the next sentence. Then
  `/loop:ship` step 5 (story `Done`, board `SHIPPED`, brief) on the default branch;
  a worktree handoff's `/loop:ship` step 5 runs in the main tree, which must be on the synced default branch
  (else report and stop: never write the board or the story into a pass branch's checkout).
  Then `python3 .claude/hooks/loop-record.py --clear` in the pass's tree and the
  handoff → `phase: shipped`, and only then `4bis-local` item 3's clean-up (the worktree removal,
  then `git branch -d feat/<slug>`), so neither targets a removed tree. Say so.
  A **kit-local** worktree (its `.claude/.kit-snapshot` exists) closes in another order, from
  the main tree: `python3 .claude/scripts/kit-track.py close <slug> --merged` first (copies the
  track's docs back, reports kit drift, removes the tree; no `loop-record.py --clear`, the
  record is an ignored file that goes with the tree), then `/loop:ship` step 5, then the
  main-tree handoff → `phase: shipped`, then `git branch -d feat/<slug>`.
  A kit-local worktree handoff at `awaiting-merge` with `pr: none` (no remote) is closable, without
  `loop-pr-state.sh`, when `git merge-base --is-ancestor feat/<slug> HEAD` succeeds in the main tree:
  the same order with `close <slug>` and no `--merged`.
  A main-tree handoff at `awaiting-merge` with `pr: none` and no `.claude/worktrees/<slug>` left
  (`kit-track close` already ran) is closable without `loop-pr-state.sh` or the default-branch
  switch/sync when `git merge-base --is-ancestor feat/<slug> HEAD` succeeds: `/loop:ship` step 5,
  the handoff → `phase: shipped`, then `git branch -d feat/<slug>` (no `close`).
- `closed` → board `BLOCKED` "PR closed unmerged", story `Approved`.
- `orphaned:<b>` → run `git fetch origin` once and ask the script again (it reads the default branch known
  locally). Still `orphaned` → say the commits never reached the default branch, or reached it rewritten
  by a squash or a rebase, and stop on it.
- `open`, `stacked:<b>`, `unknown`, `none` → one line each, nothing moved.
Then, if HEAD is the branch of a pass still `open` or `stacked`, say in one line that the
new pass will stack on that branch (its PR targets it): stay on it, switch nothing.

## Clean-up

3. After the merge, clean up. No worktree → after `/loop:ship` step 5,
   `python3 .claude/hooks/loop-record.py --clear`, then the handoff → `phase: shipped` when it is not written yet, then `git branch -d feat/<slug>`, done.
   A **kit-local** worktree (its `.claude/.kit-snapshot` exists) → from a main-tree session, never the
   track's own: `python3 .claude/scripts/kit-track.py close <slug>` copies the track's docs back, reports kit
   drift and removes the tree, before step 5; then the main-tree handoff → `phase: shipped` and
   `git branch -d feat/<slug>`. The track session (it stands in the worktree), with no remote and before the merge, writes its handoff
   `phase: awaiting-merge` with `pr: none`, prints the exact main-tree commands in order,
   `git -C <main-tree> merge --ff-only feat/<slug>` first, then
   `python3 .claude/scripts/kit-track.py close <slug>` and stops: the closing check picks it up
   once `feat/<slug>` is an ancestor of the main tree's HEAD. It replaces everything below; never a bare `git worktree remove`.
   Otherwise, before any removal, check the track's `docs/`: `git -C <tree> status --porcelain -- docs/`
   must print nothing (an untracked or modified file there never reached the merge: name each one,
   stop, and route it through a commit on the branch); then list the
   ignored files under `docs/work/<slug>/` (`git -C <tree> ls-files --others --ignored --exclude-standard -- docs/work/<slug>/`)
   that the removal deletes — the handoff and `pr-body.md` are the pass's trace, the PR already
   carries the body — so the user sees them before they go. Tracked `docs/` reach the main tree
   only through the merge and the `--ff-only` sync, whose conflicts stop rather than overwrite.
   Then **mind who is standing where**:
   - the session is **inside** the worktree → `python3 .claude/hooks/loop-record.py --clear` there
     first, then `ExitWorktree` with `keep`, then
     `git worktree remove .claude/worktrees/<slug>`, then `git branch -d feat/<slug>`.
     Git cannot delete the tree you are standing in, and the `github` agent has no
     such tool: leaving it is the main thread's job.
   - the worktree belongs to **another** track → `git worktree remove
     .claude/worktrees/<slug>` then `git branch -d feat/<slug>`. Its record is an ignored
     file and goes with the tree: never clear the main tree's in its place.

   The record authorised this pass only, and `--clear` deletes the record of the tree it runs
   in: once outside, it would delete another pass's. Never `--force`, never `rm -rf` (the Bash
   hook denies or asks on both). A refusal means uncommitted work: report it, don't override it.
