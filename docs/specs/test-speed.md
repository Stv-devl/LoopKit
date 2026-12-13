# Spec: test-speed — less waiting on full test suites, same proof
Token profile: critical
Validation: moi

## Objective

Cut the local wait on full test suites in a pass from ~60 min to ~0-10 min (for a
30-min suite), and the CI wait per PR from ~30 to ~10 min, without any commit
leaving on a tree that has not passed 100% of the cases.

## Scope

Two passes, one spec. Pass B is planned only after pass A ships, from A's measured
numbers.

- IN — **Pass A: measure, drop the duplicate, parallelize**
  - Measure (research, read-only): wall time of each kit suite
    (`.claude/hooks/test-*.sh`, `.claude/scripts/kit-lint.sh`, `kit-doctor.py`) and of
    the main blocks of `test-hooks.sh` (its existing filters: `--lp-only`,
    `--sg-only`, …). The table lands in `research.md` and decides the shard split.
  - End of EXECUTE runs only the suites the diff touches, never the full set
    (`.claude/commands/loop/orchestrate.md`, the `Tests` line of the plan template in
    `.claude/commands/loop/plan.md`). The full set stays at ship.
  - Ship runs the kit suites in parallel, and `test-hooks.sh` split into shards
    whose union is the whole suite — one kit script called from the LoopKit
    `extra-gates` overlay. A shard failing fails the gate; exit codes and the
    failing case ids are reported, never swallowed.
  - Generic ship (installed projects): `pnpm test:run` and `pnpm test:coverage` no
    longer both run the vitest suite; when a coverage config exists, coverage alone
    is the test gate (it runs every test); without one, `test:run` stays.
  - CI: `kit-ci.yml` runs the suites as a parallel matrix (same suites, same
    shards), and one final job is the required check that is green only if every
    leg is green.
- IN — **Pass B: run the full set during review, reuse at ship**
  - At review start the full set starts in the background on the tree under
    review; its result is recorded with a fingerprint of that exact tree (index
    tree + working-tree changes + untracked non-ignored files).
  - Ship reuses the result only if it is green AND the fingerprint equals the
    current tree's; any other case (different fingerprint, red, missing, still
    running, unreadable record) runs the full set as today.
- OUT
  - Selecting a subset of suites at ship and leaving the rest to CI (ship never
    relies on CI).
  - Speeding up individual test cases (rewriting fixtures, batching interpreters):
    a later pass if the measurement points there.
  - Any change to what a suite asserts; no frozen case is edited.
  - E2E / Playwright timing.

## Data model

none

## Custom backend

NONE — kit tooling only (prompts, shell/python kit scripts, CI workflow).

## Front surface

None (no app UI). Touched kit surfaces:
- `.claude/commands/loop/orchestrate.md`, `.claude/commands/loop/plan.md` (EXECUTE
  runs touched suites only)
- `.claude/commands/loop/ship.md` (test/coverage duplicate; pass B reuse rule)
- `.claude/overlays/commands/loop/ship.md` (`extra-gates` → the parallel runner)
- a new kit runner under `.claude/scripts/` (parallel suites + shards)
- `.github/workflows/kit-ci.yml` (matrix + aggregate check), and the target CI
  template if it carries the same duplicate (`.claude/skills/templates/ci.md`)
- `.claude/commands/loop/review.md` (pass B: background start + record)
- `test-workflow-contracts.sh` / `test-kit-lint.sh` / a new suite for the runner

## Acceptance criteria

Pass A
- [ ] `research.md` holds a measured table: suite (and `test-hooks.sh` block) →
      seconds, on this machine, with the commit measured.
- [ ] A pass's EXECUTE no longer prescribes a full-set run; ship still runs the
      full set, enforced by a contract case.
- [ ] The parallel runner runs every case of every kit suite: the union of shards
      equals the unsharded case list (checked by a case, not by eye), and a red
      case in any shard makes the runner exit non-zero and name it.
- [ ] Local ship wall time for the kit suites drops to ≤ the longest shard + a
      small overhead, measured and written in the handoff.
- [ ] In an installed project with a coverage config, ship runs vitest once; with
      no coverage config, `test:run` still runs.
- [ ] `kit-ci.yml` runs the suites as matrix legs; a red leg makes the aggregate
      check red; actionlint passes; CI wall time per PR measured on the PR.

Pass B
- [ ] Ship reuses a background result only when green and fingerprint-equal; a
      case each proves a rerun for: a tracked edit, a staged-only edit, a new
      untracked file, a red result, a missing / partial / malformed record, a run
      still in progress.
- [ ] An ignored file (e.g. under `node_modules/`) does not change the
      fingerprint; a non-ignored untracked file does.
- [ ] The ship summary says which it did: `reused (<fingerprint>)` or `ran`.

## Business logic to cover

- Shard planning: every case belongs to exactly one shard; no shard is empty;
  the split is deterministic.
- Parallel run aggregation: overall exit is red iff any suite/shard is red;
  failing ids are surfaced; a crashed or killed shard counts as red.
- Fingerprint: identical trees give identical fingerprints; any tracked, staged or
  untracked non-ignored change gives a different one; ignored files do not count.
- Reuse decision: reuse iff record readable, complete, green, fingerprint equal;
  every other state means run.
- Coverage/test dedup decision: coverage config present → one run; absent →
  `test:run`.
