# Worktrees — isolating parallel tracks

**This file is the only copy of the fork rule.** `/loop:plan`, `/loop:orchestrate`,
`/bmad:flow`, `/loop:ship` and the `github` agent read it here.

## The unit of isolation is a *track*, not a file

A **track** = one full loop pass on one artifact (one `/loop:spec`, one story). It
owns a branch and a worktree. Inside a track nothing changes: EXECUTE stays
sequential on the main thread, and `/loop:plan`'s parallel lots stay agents forking in
the *same* tree on disjoint files.

```
several features / different work  → several tracks → one worktree each
one feature, several lots          → one worktree, lots fork inside it
```

Forking per lot is the failure mode this rule prevents: the lots of one feature
share types, contracts and a test suite, and merging them costs more than the
wait.

## When to fork

Fork **only if all four hold**:

| # | Condition |
| --- | --- |
| 1 | **≥ 2 tracks** are being advanced in the same session (or the user asks for one in the background) |
| 2 | Their file sets are **disjoint** — declared by `/bmad:architect`'s story map, or by `/loop:plan`'s `Files` table |
| 3 | Neither touches a **shared foundation** (list below) |
| 4 | The repo is a git repo, the base branch is known, and the current tree is **clean**: nothing modified or untracked except the board, this pass's story `Status` and this pass's own contract, which becomes the track's first commit (`/loop:orchestrate` Phase 0.5); a bug whose `debug.md` is not in the base does not fork |

Any condition missing → **stay in the main tree**, sequential. One track alone
never gets a worktree: the setup cost buys nothing.

## How many tracks — count them, don't assume two

`/loop:tracks` runs everything in this section and prepares the worktrees; what
follows is the method it applies, and the authority when it is done by hand.

The four conditions answer *whether* to fork. They do not answer **how many**,
and the answer is never "two by default": it is computed from the state of the
repo at the moment you ask, and it changes after every merge.

Four steps, in this order. The first three are subtractions:

1. **Unblocked by dependency.** Every candidate whose prerequisites are all
   `Done`. A prerequisite that is `Approved`, in flight, or finished-but-not-
   merged does **not** count — a track forks from a commit, not from a working
   tree.
2. **One migration in flight, ever.** Of the survivors, at most **one** may carry
   a schema change. A worktree isolates files, not the database. This is usually
   the filter that fixes the number.
3. **One writer per shared file.** Two survivors naming the same file — the same
   feature folder, the same registry, the same route tree — collapse into one.
   Ask the *file*, not the story title: `features/x` written by two stories is
   one track, even where the story map calls them parallel.
4. **Then cost.** A track earns a worktree when its work outweighs an empty
   checkout: an install, no `.env` (the user copies it), and one session to drive
   it. A two-file story does not amortize that — it goes back into a sibling's
   queue, sequentially. Say so rather than fork it.

**Three tracks is the ceiling**, whatever survives the four steps. Not an
arithmetic limit — a driving one: one session drives one worktree, so N tracks
means N sessions the user holds open at once, N installs, N `.env` copied by
hand, and an integration barrier that stays strictly one at a time. Past three,
the merge queue is longer than the work saved and no one can follow what is in
flight. A fourth survivor is not dropped, it is **queued**: named as next in line
behind whichever track merges first.

Announce **the number and the named set**, plus the reason each excluded
candidate was excluded. An exclusion nobody wrote down comes back as a merge
conflict.

**Verify the map against the code — never trust it alone.** The `Parallel with`
and `Shared foundations` columns of `/bmad:architect`'s story map are written
once, before any of that code exists, and they drift: a helper attributed to the
story that needs it *second*, a contact point named as the file expected to hold
it rather than the one that does. Before forking, open the files those columns
name. Where the code disagrees, **the code wins**, and the story map is corrected
in the same pass.

## What never forks

| Never in a worktree | Why |
| --- | --- |
| Migrations & the live database | A worktree isolates **files, not the DB**. Two tracks migrating in parallel = two timelines on one schema. |
| `src/lib/*`, `shared/schemas/*` | Everything imports them; a change here is not disjoint by definition. |
| Router, `src/providers/*`, composition root | Every feature wires into the same files. |
| `docs/design-system.md`, `docs/product/backlog.md`, `docs/product/brief.md` | Single product-level files, written by every track. The brief joins the list because `/loop:ship` step 5 refreshes its `Current surface` after the merge. |
| `package.json` / lockfile | Two tracks adding deps = a lockfile conflict, every time. |

**Project slot `foundations`** — `## foundations` in `.claude/overlays/guides/10-worktrees.md`; absent → the list above.
The section adds this project's own shared foundations to that list.

**Shared foundations are done first, in the main tree, and committed — then the
tracks fork from that commit.** A track that needs a foundation change mid-flight
stops, hands it back to the main tree, and rebases.

## Layout

- Path: `.claude/worktrees/<slug>` — the harness's own convention, so both
  mechanisms below land in the same place.
- `<slug>` is the **track** slug — one per loop pass, derived from the entry
  artifact's path by `/loop:research`'s rule (the only copy), so `docs/work/<slug>/`,
  the worktree and the branch all match. On a story that is
  `<feature>-<epic>.<story>` (`inbox-1.2`), **not** the feature folder's name:
  forking several stories of one feature under `inbox` is three tracks in one
  worktree, which the Rules below forbid outright. The fork happens before
  `/loop:research` runs, so the rule is applied there rather than waited for.
- Branch: `feat/<slug>` (`fix/`, `chore/` follow the commit type).
- `.claude/worktrees/` **must be in `.gitignore`** before the first fork —
  `.claude/` itself is versioned, its worktrees are not.

## Which mechanism

| You want | Use | Why |
| --- | --- | --- |
| **This session** to work in the track | `git worktree add .claude/worktrees/<slug> -b feat/<slug> <base>`, then `EnterWorktree` with its `path` | the branch and its start point are the ones the loop record reads. Given a `name` instead, the tool creates another worktree on a branch of its own |
| To **pre-create** a sibling track without leaving this one | `git worktree add .claude/worktrees/<slug> -b feat/<slug> <base>` | a session can only *be* in one worktree; this creates the others without moving you |
| To enter a worktree that already exists | `EnterWorktree` (`path: …`) | it must appear in `git worktree list` |
| To leave | `ExitWorktree` (`keep` \| `remove`) | `remove` refuses a dirty tree unless told to discard — let it refuse |
| A **mechanical, gate-free** job (wide codemod, dependency bump) | `Agent` with `isolation: "worktree"` | throwaway isolation, auto-cleaned if unchanged |

**A loop pass is never an `isolation: "worktree"` subagent.** The loop has human
gates (design judged, review findings fixed, ship validated) and a subagent
cannot hold them — a track that must be driven runs in a session.

> **Several tracks at once = several sessions.** One session is in one worktree
> at a time. This session pre-creates the sibling worktree, names it, and says
> so; it does not pretend to drive both.

```bash
git worktree list                                      # what exists right now
git worktree remove .claude/worktrees/<slug>           # after the merge, never --force
git branch -d feat/<slug>
```

### Three things to know before the first fork

- **The guardrails follow because `.claude/` is versioned.** A worktree checkout
  carries its own hooks, rules and commands. A project that gitignores `.claude/`
  would get an empty one from a bare `git worktree add`: `git check-ignore -q .claude/hooks/probe`
  succeeding while HEAD tracks nothing under `.claude/hooks` makes the git hook deny that
  `worktree add` and `/kit:doctor` report it; `/loop:tracks` and `/loop:orchestrate` fork it
  with the kit script instead ("Kit-local projects" below). `git worktree remove` deletes ignored
  files (an ignored `docs/work/` included): `/kit:doctor`'s `ignored-loop-paths` says so.
- **Runtime files follow the session.** The ignored files follow
  `$CLAUDE_PROJECT_DIR`, so a `./workflow.sh` session started in the worktree
  keeps them there. `attempts.json` is versioned and travels with the branch.
- **Small tickets fork on their own terms.** A `/loop:small` small-ticket
  worktree forks even when it is the only track and with a main tree dirty
  outside the source roots (`src/`, the `app_roots` and `server_roots` of `project.json`,
  the Python tests): condition 1 and the cost step are waived, and condition 4 is
  narrowed to `small-dispatch-check.sh`'s first check (on a branch, those roots and the
  ticket's `Files` clean). A kit-local project keeps the whole condition: everything
  clean but the board, as `kit-track.py fork` requires. The board, the brief and new specs stay uncommitted in
  the main tree on purpose, and the fork starts from `HEAD`, not the working tree.
  The dispatch announces the install, and the user copies the env file per
  ticket: `.worktreeinclude` does not apply to `git worktree add`. An unmerged
  `small-*` worktree counts against the three-track ceiling, and `/loop:tracks`
  counts it as a track in flight. Merged, it counts for nothing, even with its
  directory still on disk.
- **Format the diff, not the folder.** `format-on-save.sh` formats each file as
  it is written. A `prettier --write .` on a track rewrites files nobody touched
  and turns into rebase conflicts; `prevent-destructive-commands.sh` asks first.
  To format by hand: the files of `git diff --name-only`.
- **The base ref is a setting.** `worktree.baseRef` in `settings.json` decides
  what `EnterWorktree` branches from: `head` (current local HEAD) or `fresh`
  (`origin/<default>`). This kit ships `head` — a local-only repo has no origin
  to branch from. On a team repo with a remote, flip it to `fresh`.
- **The setup cost is real — announce it.** A new worktree is an empty checkout:
  **no `node_modules`** (install before any gate runs) and **no env file**. The
  env file is not copyable by an agent — `.env*` is blocked by `protect-files`
  (`CLAUDE.md`, Security); ask the user to copy it, never work around it. Two
  tracks that would each pay this for ten minutes of work are not worth forking:
  say so instead.

## Kit-local projects

A project may keep the kit out of git on purpose: `.claude/`, the root kit files
(`CLAUDE.md`, `AGENTS.md`, `workflow.*`, `codex-handoff.sh`) and the loop `docs/`
folders all ignored. A bare `git worktree add` then checks out no kit, and the git
hook denies it. Such a project forks and closes each track with one script, run alone
from the main tree's root:

```bash
python3 .claude/scripts/kit-track.py fork <slug>            # worktree + branch + kit copy
python3 .claude/scripts/kit-track.py close <slug> [--merged | --ejected] # docs back, drift report, remove
```

- **`fork`** creates `.claude/worktrees/<slug>` on `feat/<slug>` from the current
  branch, then copies every git-ignored kit file into it as regular files: `.claude/`
  without its worktrees, runtime and session files, the root kit files, and the loop
  `docs/` folders. It never copies an env file, a key or a credential, and refuses a
  symlink. It writes `.claude/.kit-snapshot` (a hash per copied file) and prints the
  hand-over, this project's `local-kit-env` lines included.
- **A small ticket** uses the same two commands. `kit-track.py fork small-<name> --spec <file>`
  takes the draft spec, writes it in the worktree only, and seals it: its hash joins the
  snapshot, so an edit after the go is seen without a commit. Where `docs/` is versioned it
  is not sealed, and the output says to commit it first. `kit-track.py close small-<name>`
  brings the spec and `docs/work/small-<name>/` back; an ejected ticket closes with
  `--ejected`, which needs its marker and keeps the branch. Never a bare
  `git worktree remove` there. `/loop:small --status` gives the exact command.
- **The track's session is the worktree's own**:
  `cd .claude/worktrees/<slug> && ./workflow.sh "/loop:orchestrate <entry>"`, so hooks,
  markers and the loop record resolve in the worktree. The main tree's session never
  drives a kit-local track, and never `EnterWorktree` into it: that session keeps the
  main tree's `$CLAUDE_PROJECT_DIR`, hooks and state.
- **Who writes what in a track.** The track owns `docs/work/<slug>/` (handoff included)
  and its own story file; `docs/research-cache/` is shared, append-only; the board, the
  brief, the design system and every other story are a read-only snapshot there.
- **`close`**, from a main-tree session once the branch is merged (`--merged` after the
  closing check read `closable`), copies the owned files and the new research-cache
  files back, never over a main-tree file changed since the fork (the track's copy lands
  beside it as `<file>.from-<slug>`), reports kit drift both ways, verifies each copy,
  and only then runs `git worktree remove` without `--force`. A dirty worktree, an
  unmerged branch or a failed copy stops it with nothing removed. The closing order is
  `orchestrate.md` Phase 0 step 0's: `close`, then `/loop:ship` step 5, then the
  main-tree handoff → `shipped`, then `git branch -d`. With no remote, the track session
  writes `phase: awaiting-merge`, `pr: none`, prints the `close <slug>` command and stops;
  the closing check closes it, no `--merged`, once `feat/<slug>` is an ancestor of the main tree's HEAD.
- **Limits.** A worktree isolates files, not the database: a track carrying a
  migration needs its own test database (or does not run in parallel), and an unmerged
  migration breaks the other tracks' tests on a shared one. Kit changes made in a
  track are reported by `close`, not merged; a newer main-tree kit does not reach a
  live track.

**Project slot `local-kit-env`** — `## local-kit-env` in `.claude/overlays/guides/10-worktrees.md`; absent → `fork` prints none.
The section holds the env lines a kit-local track needs (tool paths, a per-track
`COMPOSE_PROJECT_NAME`, its own test database); `fork` prints it verbatim, the user applies it.

## Working remotely (Remote Control)

One feature per session, even from the phone. A session that chains features
rereads the previous ones at every turn: measured on EcoCrew, 277k tokens per
turn during the first feature, 456k from the fourth on. `/loop:ship` ends by
asking for `/clear`, which Remote Control accepts from mobile and web; the
`SessionStart` hook on `clear` then names the next feature, and `go` starts it.

For several features in parallel from the phone, run the server mode on the
machine: `claude remote-control --spawn worktree` gives each session started
remotely its own worktree. The rules of this guide still apply to each track
(how many, what never forks). Rejected: chaining the next feature into a
background `claude -p` — invisible from the phone, and nobody there to hold the
interface and plan gates.

## Merge protocol (gated)

1. The track runs its whole loop **inside its worktree**: EXECUTE, REVIEW, and
   the gates of `/loop:ship` step 1 — all green **there**.
   Gates run in the main tree prove nothing about a worktree's code.
2. `/loop:ship` commits **in the worktree**, via the `github` agent.
3. **Barrier** — integration is one at a time, never two merges in flight, and
   it follows `/loop:ship` step 4bis: `4bis-PR` with a remote, `4bis-local`
   otherwise. With no remote (`4bis-local`), rebase the track on the current base
   branch and re-run the gates if the rebase moved anything.
4. With no remote (`4bis-local`) the merge back is a **user-gated action**, like a
   push: present the branch, the diff summary and the exact command, then wait.
   With a remote, `4bis-PR` pushes and opens the PR; the server merges.
5. After the merge: the clean-up is `4bis-local` item 3 of `/loop:ship`
   (worktree, branch), and only then let the next track integrate.

A track whose review fails does **not** merge. It loops on the fix in its own
worktree.

## Rules

- One track = one worktree = one branch. Never two tracks in one worktree.
- Never edit files of worktree A from worktree B — that is the whole point.
- Never `git worktree remove --force` a dirty tree: it destroys uncommitted work.
- Announce every fork in one line (slug, branch, path) and every merge, in the
  loop's conclusion. An isolated track nobody named is a branch nobody merges.
