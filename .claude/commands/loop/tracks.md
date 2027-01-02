---
description: Computes which stories can run in parallel right now (3 max), verifies the story map against the code, then prepares their worktrees
argument-hint: [path docs/stories/<slug>/ — or nothing, inferred from the board]
---

# /loop:tracks — how many stories can run at once, and set them up

Answers one question, against the state of the repo **at the moment you ask**:
which stories can be built in parallel right now, and how many. Then it prepares
the worktrees for them.

The answer is not a property of the backlog, it is a property of today's commit:
it changes after every merge. `.claude/guides/10-worktrees.md` ("How many tracks")
is the authority for the method and the ceiling — this command runs it.

Callable alone at any time. `/bmad:flow` calls it before each story.

## Process

### 0. Inputs and state

**Closing check first**, exactly as `/loop:orchestrate` Phase 0 step 0: for each
`docs/work/*/handoff.md` with `phase: awaiting-merge` (main tree and worktrees), run
`.claude/scripts/loop-pr-state.sh --chain <its branch>` (several handoffs → one call,
`.claude/scripts/loop-pr-state.sh --chain <branch> <branch>…`, one `<branch> <word>` line each); `closable` closes the pass: for the **main tree's** handoff whose HEAD
is the pass's own branch, switch it to the default branch first
(`gh repo view --json defaultBranchRef`) and sync it
(`git switch <default branch>`, `git fetch origin`, `git merge --ff-only origin/<default branch>`;
blocked or diverged → report, stop on this pass); a worktree handoff skips the switch and the sync
(git refuses a branch checked out in the main tree). Then `/loop:ship` step 5: a worktree handoff's `/loop:ship` step 5 runs in the main tree, which must be on the synced default branch (else report and stop).
`git branch -d feat/<slug>` comes last, after `python3 .claude/hooks/loop-record.py --clear` in the pass's tree, the handoff → `phase: shipped`, and the worktree removal;
a **kit-local** worktree (its `.claude/.kit-snapshot` exists) closes in `/loop:orchestrate`'s order instead,
from the main tree: `python3 .claude/scripts/kit-track.py close <slug> --merged`, then `/loop:ship` step 5, then the
main-tree handoff → `phase: shipped`, then `git branch -d feat/<slug>`;
a kit-local worktree handoff at `awaiting-merge` with `pr: none` is closable when
`git merge-base --is-ancestor feat/<slug> HEAD` succeeds in the main tree (no `loop-pr-state.sh`), in the same order with `close <slug>`, no `--merged`;
a main-tree handoff at `awaiting-merge` with `pr: none` and no `.claude/worktrees/<slug>` left (close already ran) is closable without `loop-pr-state.sh` or the default-branch sync when that same `merge-base --is-ancestor` succeeds: `/loop:ship` step 5, the handoff → `phase: shipped`, then `git branch -d feat/<slug>` (no `close`);
the count below is computed **after** it, since a
merged prerequisite unblocks its dependants; `closed` → board `BLOCKED` "PR closed
unmerged", story `Approved`; `orphaned:<b>` → run `git fetch origin` once and ask the script again
(it reads the default branch known locally). Still `orphaned` → say the commits never reached the default
branch, or reached it rewritten by a squash or a rebase, and stop on that track; `open`, `stacked:<b>`, `unknown`, `none` → one line each,
nothing moved. A PR still open is not `Done`.

Stories: the directory passed as argument, else the one named by
`docs/product/backlog.md`. Read each story's **Status** and **Depends on** — those
two fields, not the whole file.

**A candidate is a story whose `Status` is `Approved`, and only that.**
`InProgress` means a session already has it; `Done` is finished;
`Dropped` was decided against and never comes back by a fork; `Draft` never
passed its gate. Drop them before computing anything, and name what
you dropped and why — the whole point of this command is that no two sessions
receive the same story. A story built in the main tree shows `InProgress` there
(`/loop:orchestrate` Phase 0 step 4). A forked one shows it in its
track only: drop as in flight any candidate
whose `.claude/worktrees/<track-slug>` is in `git worktree list`, whatever its `Status` reads here.

**And drop the `BLOCKED` ones.** A story handed back mid-loop returns to
`Approved` — no session holds it any more, which is what that field means — while
its board line goes to `BLOCKED` with the reason. So `Status` alone reads it as
available: when `docs/product/backlog.md` exists, read the `State` column too and
drop every candidate whose line is `BLOCKED` **or `DROPPED`**, naming it and its
reason among what you dropped. `DROPPED` is there as a belt: the story's `Status`
should already say `Dropped`, and a candidate where the two disagree is a
bookkeeping miss upstream — report it in one line rather than forking it. It comes back by a decision, not by a fork. States and transitions:
`/loop:product`, "The board's state machine" — the only copy.

Architecture: `docs/architecture/<feature>.md` — the **PRD's** slug, which is the
directory name of `docs/stories/<feature>/`, never a story's loop slug. The story
map columns `Layers touched`, `Depends on`, `Parallel with`, `Shared foundations`.

Repo state — ONE message, they are independent and write nothing:

```bash
git status --short        # condition 4: a dirty tree forks nothing (exceptions: Rules, below)
git worktree list         # what is already in flight
git log --oneline -1      # the commit the tracks would fork from
```

Plus the migrations already applied (the folder named by `06-database.md`). You
need them for step 1.2 — a story does **not** carry a migration if the schema it
needs already exists.

### 1. Compute

The four steps of `10-worktrees.md`, in order. The first three are subtractions:

1. **Unblocked by dependency** — every prerequisite is `Done`. `Approved`, in
   flight, or finished-but-not-merged is **not** `Done`: a track forks from a
   commit. Name the unmet prerequisite for each story you drop here.
2. **One migration in flight** — at most one survivor may carry a schema change.
   Decide it against the applied migrations, not against the story map: a table,
   a column or an enum value that already exists is not a migration. This is the
   step the map gets wrong most often, and it is usually the step that fixes the
   number.
3. **One writer per shared file** — two survivors naming the same file collapse
   into one. Ask the file, not the story title.
4. **Cost** — a story too small to amortize an empty checkout (an install, an
   `.env` the user copies by hand, a session to drive it) goes back into a
   sibling's queue rather than forking.

**Ceiling: 3.** A fourth survivor is not dropped, it is **queued** — named as
next in line behind whichever track merges first.

### 2. Verify against the code — never skipped

The story map was written before any of that code existed and it drifts. For
each survivor, open the files its row names.

- **economy / standard**: inline, on the main thread.
- **more than three survivors, or an unfamiliar codebase**: one `explorer` per
  survivor, ONE message. Each returns: which named files exist, which do not,
  the real contact points it found, and any helper the map attributes to the
  wrong story. Nothing else — no code dump.

Three drifts, by name, because they are the recurring ones:

| Drift | Shape |
| --- | --- |
| Helper attributed to the story that needs it **second** | the map gives a shared guard/util to story B; story A, earlier, needs the same containment and will either duplicate it or force B to refactor A's files |
| Contact point named by **module** instead of file | the map says "the registry"; the line actually added lives in a composition file — possibly one that does not exist yet |
| Migration **assumed** | the map lists a schema change the applied migrations already cover, and the story is excluded from parallelism for nothing |

Where the code disagrees, **the code wins**. Correct the story map in the same
pass, and say which row changed.

### 3. Report — before touching anything

```
Runnable now : N tracks — <ids + one-line surface each>
Queued       : <id> (behind <track>)
Blocked      : <id> ← <unmet prerequisite, with its current Status>
Excluded     : <id> — <which of the four steps excluded it>
Map vs code  : <the row corrected, or "no drift">
Preconditions: <clean tree | dirty: what> · base <sha> <branch>
```

**N < 2 → stop here.** One line: "single track, main tree, no worktree", name the
story, and prepare nothing. The setup buys nothing and the rule forbids it.

### 4. Prepare — user-gated

Creating worktrees and branches mutates the repo. Present the exact commands and
**wait for an explicit go**.

A track starts from a commit, so the documents its story shares with others (PRD, stories,
architecture), the story itself included, must be in it. Not committed on the base, and not
git-ignored → stop before the fork: no single track owns them. Propose a `docs/<feature>` branch
holding them and its PR, merged first, then recompute.

Before the first fork ever: `.claude/worktrees/` must be in `.gitignore` —
`.claude/` is versioned, its worktrees are not. Check it, add the line if it is
missing, and say so.

Then `git check-ignore -q .claude/hooks/probe`: when it succeeds and
`git ls-tree -r --name-only HEAD -- .claude/hooks` prints nothing, the project
git-ignores `.claude/` itself without tracking it (a tracked kit is carried whatever
ignore rule also matches): the project is **kit-local**, and a bare `git worktree add`
would check out with no hooks, no scripts and no rules — the git hook denies it. Fork
each track with the kit script instead, which creates the same worktree and branch and
copies the kit into it (`10-worktrees.md`, "Kit-local projects"):

```bash
python3 .claude/scripts/kit-track.py fork <track-slug>
```

Alone in its own Bash call, from the project root. A kit-local track is never entered
with `EnterWorktree`: every track, this session's included, is handed over as
`cd .claude/worktrees/<track-slug> && ./workflow.sh "/loop:orchestrate <entry>"`, so the
session runs the worktree's own kit. The script prints the `local-kit-env` lines the
hand-over block carries.

Otherwise, on go, per track:

```bash
git worktree add .claude/worktrees/<track-slug> -b feat/<track-slug> <base>
```

**`<track-slug>` is not the slug in this command's argument.** Two different
values are in play, and writing both `<slug>` is how every story of one feature
ends up forking onto one branch:

| | value | example |
| --- | --- | --- |
| the argument, the story folder, the architecture file | the **feature** slug | `docs/stories/inbox/` → `inbox` |
| the worktree, the branch, `docs/work/` | the **track** slug, one per story | `docs/stories/inbox/1.2.md` → `inbox-1.2` |

The derivation is `/loop:research`'s slug rule (the only copy) and it is a pure
function of the story's path, so you apply it here even though `/loop:research` has
not run yet — it is what records the slug, not what invents it. The branch is
always `feat/<track-slug>`: the loop record and the closing check read that name.

Forking under the feature slug is a **loud** failure and that is the good case:
the second `git worktree add` refuses with "already exists". The bad case is
succeeding — two tracks in one worktree, the first thing `10-worktrees.md`
forbids.

On a project that is not kit-local, this session enters **at most one** — `EnterWorktree`
with that worktree's `path` (a `name` would create another worktree, on another branch). The others are created and handed over: a session is in
one worktree at a time, and this one does not pretend to drive them all. Every
track of a kit-local project is handed over, this session's included: a kit-local track is never entered: see above.

### 5. Hand over

One pasteable block per track the user will drive elsewhere:

```
Track <track-slug> — .claude/worktrees/<track-slug> on feat/<track-slug>, from <sha>
  1. copy your env file into it — an agent cannot (`protect-files`)
  2. install: <the install command; a fresh checkout has no node_modules>
  3. /loop:orchestrate docs/stories/<feature-slug>/<n>.md
     kit-local: instead, apply the local-kit-env lines fork printed, then
     cd .claude/worktrees/<track-slug> && ./workflow.sh "/loop:orchestrate docs/stories/<feature-slug>/<n>.md"
```

Line 1 and line 3 carry **different** slugs — `inbox-1.2` and `inbox`. Writing
the same placeholder in both is what this command's readers get wrong, so spell
both out in the block you actually hand over.

Close with the fork announcement required by `10-worktrees.md`: one line per
track (slug, branch, path), and the integration order — **one merge at a time**,
rebase, gates re-run in the worktree, go-ahead, merge, remove, then the next.

## Rules

- **Three is the ceiling.** Never prepare a fourth; queue it and name it.
- **Recompute, never remember.** A count is valid until the next merge. Ending a
  turn with "we said three" is how a merged prerequisite goes unnoticed.
- A **foundation** never forks — migrations and the live DB, `src/lib/*`,
  `shared/*`, router, providers, composition root, design system, backlog,
  lockfile. It is done first, in the main tree, and the tracks fork from that
  commit.
- **Never fork a dirty tree**: nothing modified or untracked
  except the board, this pass's story `Status` and this pass's own contract (`/loop:orchestrate`
  Phase 0.5 commits its own spec in the track). A story missing from the base always stops the fork
  here (step 4). Report anything else as a precondition
  failure, do not stash it away yourself. The small-ticket dirty-tree exception: `/loop:small`
  forks with a main tree dirty outside the source roots (`small-dispatch-check.sh` checks
  those roots and the ticket's `Files` only; on a kit-local project, everything but the board;
  `10-worktrees.md`). Step 1 counts
  unmerged `small-*` worktrees as tracks in flight.
- Never drive more than one track from this session.
- This command **reads and prepares**. It does not run a loop pass and does not
  merge, and it commits nothing —
  `/loop:orchestrate` and `/loop:ship` own the rest, inside each worktree.

## Task: $ARGUMENTS
