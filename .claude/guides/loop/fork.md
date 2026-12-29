# Loop branch: does this pass get its own worktree?

Sent here by `.claude/commands/loop/orchestrate.md` (Phase 0.5).

## Whether and how to fork

When
`git check-ignore -q .claude/hooks/probe` succeeds and `git ls-tree -r --name-only HEAD --
.claude/hooks` prints nothing, the project is **kit-local** (it git-ignores `.claude/`): a bare
`worktree add` would hold no kit and the git hook denies it. Fork such a track with
`python3 .claude/scripts/kit-track.py fork <slug>` (alone, from the project root) and hand it
over as `cd .claude/worktrees/<slug> && ./workflow.sh "/loop:orchestrate <entry>"`, never `EnterWorktree`:
the session must run the worktree's own kit (`10-worktrees.md`, "Kit-local projects"). Fork only if all hold
(`.claude/guides/10-worktrees.md` is the authority — read it before forking):
another pass is in flight or the user asked for this one in the background; the
file sets are disjoint; neither touches a shared foundation (migrations & DB,
`src/lib/*`, `shared/*`, router, providers, composition root, design system,
backlog, lockfile); known base branch, clean tree: nothing modified or untracked
except the board, this pass's story `Status` and this pass's own contract. And a bug entry whose
`debug.md` is not in `<base>` does not fork and stays in the main tree. How many fork is computed,
three at most: `/loop:tracks` in a story pipeline, otherwise the four steps of
`10-worktrees.md`, "How many tracks", announced with the named set. Shared
foundations are not a reason to fork finer: they are done first in the main
tree, committed, and the tracks fork from that commit.

`<slug>` is this pass's loop slug (`docs/stories/inbox/1.2.md` → `inbox-1.2`,
never `inbox`). The fork always names its start point, the main tree's current
branch, so git records `Created from <base>` for the loop record:
`git worktree add .claude/worktrees/<slug> -b feat/<slug> <base>`. For a track that is not kit-local:
this session drives it → `EnterWorktree` with that worktree's `path`; another session will → hand over
the path. A kit-local track is always handed over, as above. Then every phase runs inside it, said in the opening
line. **A loop pass is never an `isolation: "worktree"` subagent**: the loop has
human gates and a subagent cannot hold them. One session drives one worktree; N
tracks means N sessions. Announce the empty
`node_modules` and ask the user for the env file (`.env*` is not copyable by an
agent).

## The contract goes with the track

**The contract goes with the track.** The fork starts from `<base>`, so a contract that is not committed there
is not in it. Right after the fork, before anything else runs in it, `<tree>` being the worktree and
`<contract>` the entry's path, `<main tree>` the absolute path of the main tree (the first line of `git worktree list`):
- `git check-ignore -q <contract>` succeeds → `kit-track.py` already copied it; when the worktree lacks it, Write it
  there. Nothing to commit or delete.
- `<base>` already holds it unchanged → nothing to do.
- otherwise, each alone in its own call: Write the same content in the worktree, `git -C <tree> add <contract>`,
  `git -C <tree> commit -m "docs: contract <slug>"`. Then compare the two blob ids, never the text by eye:
  `git -C <main tree> hash-object <contract>` and `git -C <tree> rev-parse HEAD:<contract>` (the session may already
  stand in the worktree, where a bare command would compare the copy with itself).
  Different or unreadable → keep the main copy, stop and show both (the main file, and
  `git -C <tree> show HEAD:<contract>`). Equal → delete the untracked main copy, `<main tree>/<contract>`, by that
  absolute path (left there, it would block the `--ff-only` sync after the merge). A contract the main tree tracks
  and has modified is shown to the user, never reverted.

The commit is on `feat/<slug>`, whose start point stays `<base>`: the record and the PR's base do not change.
