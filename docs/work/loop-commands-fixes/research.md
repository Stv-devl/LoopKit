# Research: loop-commands-fixes   (entry: docs/specs/loop-commands-fixes.md)
Token profile: economy

Every Major of the contract is confirmed on today's text (2026-12-24, main 0694416). Nothing was executed.

## Pattern to follow
- Kit cycle: suite case first, red observed, then the prompt or the hook (as `docs/work/fastapi-patterns-security/plan.md`).
- L-01 follows `/loop:small`: fork with `-b feat/<slug> <base>`, write the contract in the new tree, then `git -C <tree> add` and
  `git -C <tree> commit -m` (`.claude/commands/loop/small.md` step 7). A narrower clean check exists: `small-dispatch-check.sh:97-101`.

## Findings on today's text
- **N-01** `.claude/hooks/kit-pr-body.py:176-181`: only a line equal to `-- down` splits the file. `:141-173` drops comments, `:307` needs
  live SQL after the split. Every migration from the Supabase templates (`-- Rollback (manual — DO NOT uncomment in this file):` then
  `-- BEGIN;`, `--   ...`, `-- COMMIT;`) shows ✘.
- **K-01** `.claude/commands/database/migration.md:41-44`: live `-- DOWN` / `BEGIN;` / `COMMIT;`; `:51` "Always include the DOWN section".
  The page never says how the runner reads the file.
- **New: Alembic.** `is_migration` (`kit-pr-body.py:136-138`) wants `.sql` under `migrations/`. The FastAPI template writes
  `alembic/versions/<rev>_x.py` with `def downgrade()` (`addons/fastapi/commands/database/migration.md:20,90-110`): no Database row.
- **L-01** `orchestrate.md:240-251` edits the board and the story, `:263-268` then wants a clean tree. `kit-track.py:211-214` refuses on
  any `git status` line. The fork starts at the branch tip, so an uncommitted contract is not in it. Nobody commits it before ship.
  Copies of the rule: `tracks.md:75,228`, `10-worktrees.md:31,151-157`.
- **L-02** `next-feature-on-clear.py:44-52` returns the stem, so `docs/work/x/debug.md` gives `debug`. `research.md:16-31` has no rule for
  `docs/work/<slug>/<file>`. Every other script uses the folder.
- **L-03** `debug.md:59-65` completes the plan, then enters Phase 4: no critic, no go. `debug.md:29-33` asks a go without naming the
  `Plan gate` question, so `loop-record.py:343-375` records nothing.
- **K-03** `audit/mutation.md:48` incremental, `:108-109` asks a full run in prose, `:114` runs without `--force`.
- **K-10** `audit/part.md:120` promotes facts into `01-stack.md`, against that rule and the `settled-ledger` doctor check.
- **K-11** `audit/part.md:93` gives the merged A+B lanes, fresh sweep included, to one `verifier`.

## Minors: taken because a Major changes their file
- K-07 `audit/part.md:38`: dead path `commands/ship.md`, real one `commands/loop/ship.md`.
- K-12 `audit/mutation.md:42-47`: no `.tsx` glob, while the freeze covers `.tsx?`. Separate lines, never a brace.
- K-19 `database/migration.md:19`: "never execute writes, only propose files", then "create in the folder".
- K-20 both addon `migration.md`: no `model: opus`, the core has it.
- L-04 `tracks.md` ("`name: "<track-slug>"`") and the first row of the table in `10-worktrees.md`: `name` creates a new worktree from
  `origin/<default>` on another branch; `path` enters an existing one (tool description, read 2026-12-24).
- L-06 `orchestrate.md:228-239`: a resumed handoff at `phase: shipped` has no branch.
- L-09 `research.md`, Rules: says `/loop:review` receives `Traps` verbatim; it receives the plan's `Vigilance`.

## Minors: left out
- File not changed by a Major: K-02, K-15, K-17, K-23, L-05, L-10, L-18 → pass 5.
- No defect located on today's text: K-06, K-09, K-13, K-14, L-07, L-08, L-11, L-12, L-15 → pass 5 re-checks or drops them.
- L-13: `small.md` sends kit-local small tickets to `kit-track.py fork`; script and test to change together → pass 5.

## Blast radius
- `loop-record.py:216-239` reads the base from the reflog `Created from`; `ship.md` gives that base to `gh pr create`. Forking from a
  separate planning branch would make the PR target it: rejected. The contract goes on `feat/<slug>` itself.
- After the merge, main is synced by `git merge --ff-only`: an untracked contract left in the main tree would make it refuse.
- The git hook already allows what is needed: `git -C <tree> add <paths>` in strict form, `git -C <tree> commit -m "<line>"` in a worktree of
  the project. `git worktree add` asks once. No guard changes.
- Suites that pin these files: `test-pr-body.sh` (PB1-PB16), `test-small-lane.sh:638-660` (`loop_slug`), `test-workflow-contracts.sh`
  (:20-23, :310-356, :365, :436, :454, :497-507, :516-517, :1509-1514, :2405), `test-kit-track.sh` (KT3, KT9, KT21), `test-hooks.sh`
  (LP cases, about :5027-5400).
- Twins: `addons/supabase/README.md:199`, `addons/supabase/skills/templates/migration.md`, `orchestrate.md:274-275` and `tracks.md:183-184`
  (slug rule).

## Live DB state
n/a

## External surface
- `stryker run --force` re-runs every mutant in scope whatever the incremental file says, and rewrites that file. [fetched, cache
  `docs/research-cache/stryker.md`]
- With `--mutate <files>` only those are re-run and the report keeps old results for the rest: a full run is `--force` alone. [fetched]
- In `mutate`, the last matching pattern wins: exclusions after inclusions. [fetched, source only]

## Traps (points of vigilance for the review)
- PB4 stays ✘: a rollback comment counts only when a commented line starts with an SQL verb; `BEGIN`, `COMMIT`, `...` and prose do not.
- A commented rollback must not swallow the live SQL that follows it, nor hide it from the table.
- K-01 without N-01 would turn every core rollback ✘: same commit.
- `/database:migration`'s "Always include the DOWN section" agrees with the new template; so do the Supabase twins.
- An Alembic `downgrade()` holding only `pass` or a docstring is ✘; the script never executes or imports the revision.
- The clean-tree tolerance names exact paths: the board, the story, this pass's contract. KT9 (`src/a.txt`) stays refused.
- The main-tree copy of the contract is removed only once the track's commit holds the same bytes.
- `git worktree add -b feat/<slug> <base>` keeps its explicit start point (pinned, and the record reads it).
- No commit on a protected branch, no guard widened, no new allow.
- L-02 keeps the values of the three existing kinds and the pinned bullets.
- L-03 uses `/loop:plan`'s gate text as is; `plan.md` steps 6-7 are not edited, "with its case id" stays in `debug.md`.
- The debug reproduction written before the cause stays frozen through the second gate.
- `--force` is never paired with `--mutate` for a full run.
- Adding `.tsx` to `mutate` stays aligned with the coverage scope the page cites (`mutation.md:75-80`).

## Open questions
1. Several parallel stories share planning documents (PRD, stories, architecture) that no single track can own. Who commits them?
   Proposed: `/loop:tracks` stops and asks for a `docs/<feature>` branch and its PR, merged before the fork.
2. Alembic migrations have no Database row today. The contract asks for a right mark on every template shipped. Proposed: one row per
   revision (file, `Alembic revision`, Rollback ✔ or ✘), no table detail.
