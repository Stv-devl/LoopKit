# Spec: loop-commands-fixes
Token profile: economy
Validation: moi

## Objective
The kit's own commands stop giving wrong results: a PR body that reports a missing rollback that exists, a migration template that
undoes itself, a parallel pass that cannot fork, a bug that is not resumed after `/clear`, a bug fix nobody reviewed, and three audit
instructions that contradict the kit.

Pass 3 of 5 of `docs/measurements/skills-audit-2026-12-21.md`; ids below are that file's. No defect was executed by the audit: research
re-checks each one on today's text before anything is edited.

## Scope
- IN, Majors:
  - N-01 + K-01, together: the PR body recognises a commented rollback; the core migration template no longer runs its own DOWN when a
    runner executes the whole file.
  - L-01: a pass can fork although the loop has just edited the board and written the contract (user decision 2026-12-24).
  - L-02: `docs/work/<slug>/<file>` gives the slug `<slug>`, in the hook and in `/loop:research`.
  - L-03: in `/loop:debug`, the plan completed after the root cause goes through `plan-critic`, then the user's go, before any fix
    (user decision 2026-12-24).
  - K-03: `/audit:mutation` prints a command that forces a full run.
  - K-10: `/audit:part` promotes facts to `docs/research-cache/settled.md`, not to `01-stack.md`.
  - K-11: in `/audit:part`, economy gives the fresh sweep to a `reviewer`; a `verifier` only gets register entries.
- IN, Minors of the audit's Pass 3 table, only when their fix sits in a file a Major already changes. Known today: L-04 (`tracks.md`),
  K-12 (`audit/mutation.md`), K-19 and K-20 (the migration command and its addon copies). Research settles the exact list and names
  every Minor left out.
- OUT:
  - F-04, shipped by PR #65. L-14, refuted.
  - The Minors whose file no Major touches: they go to pass 5.
  - Passes 2 and 5, the 17 Minors left by `fastapi-patterns-security`, the token and context audits.
  - Any change to what a guard allows, denies or asks. The git hook keeps refusing a commit on a protected branch.

## Data model
none

## Custom backend
NONE — kit prompts, two Python hooks and the kit suites.

## Front surface
none

## Acceptance criteria
- [ ] The PR body shows Rollback ✔ for a migration written from each migration template the kit ships (core, Supabase, FastAPI when
      it has one), and ✘ for a migration with no rollback, or whose rollback comment holds no SQL (case PB4 stays ✘).
- [ ] A migration written from the core template leaves its change in place when a runner executes the whole file.
- [ ] With only the board, the story's `Status` and this pass's own contract modified or untracked, the clean-tree check lets the fork
      go on; any other modified file still stops it.
- [ ] The contract is the first commit of the track's own branch `feat/<slug>`, the main tree keeps no second copy that would block the
      later sync, the pass's PR still targets the base branch, and no commit lands on a protected branch.
- [ ] After `/clear`, a bug `IN LOOP` whose artifact is `docs/work/<slug>/debug.md` and which holds a handoff is the one proposed.
- [ ] The hook and `/loop:research` give the same slug for a spec, a small spec, a story and a `docs/work/<slug>/` artifact.
- [ ] `/loop:debug` writes no fix before `plan-critic` cleared the completed plan and the user gave a go on it; that go leaves the loop
      record the ship reads.
- [ ] The mutation audit's full-run command ignores the incremental result of an earlier run.
- [ ] No kit prompt asks to write an external fact into `01-stack.md`, and no fresh audit sweep is given to a `verifier`.
- [ ] Each Minor taken is listed with its fix; each Minor left out is named.
- [ ] A suite case fails on the old behaviour of each hook change and each Major prompt change. Full kit suites, kit-lint and
      `/kit:doctor` are green.

## Business logic to cover
- Detecting a rollback in a migration: live section, commented SQL, prose comment, nothing.
- Deriving the loop slug from each kind of entry artifact.
- The clean-tree check before a fork: what is tolerated, what stops it.
- The order of the debug steps: cause proved, plan completed, critic, go, fix.
