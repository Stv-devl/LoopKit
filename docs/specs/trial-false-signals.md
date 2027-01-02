# Spec: trial-false-signals — the kit stops giving wrong answers in a real project
Token profile: economy
Validation: moi

## Objective
Six places where the kit gave a wrong, truncated or useless answer during the EcoCrew trial of
2027-01-01 give the right one, without loosening any guard.

## Context
Pass `agent-conversations-accords` in EcoCrew (PR #131) tested the kit installed on 2026-12-30.
This spec takes the defects that touch no guard. The two that do (read-only git and GitHub calls
that ask, an import added to a frozen test) are `docs/specs/git-read-asks.md`, its own PR.

## Scope
- IN :
  1. **False `orphaned`.** `loop-pr-state.sh --chain` compares merge dates only. Commits that did reach
     the default branch by another route (a stack whose hops merged after their own base, then one
     rescue PR from the top branch, EcoCrew #127) read `closable`, not `orphaned`.
  2. **Contract text over the question limit.** The `Contract gate` (`auto`) and the plan gate
     (`/loop:plan` step 7) print the full contract in the message just before the question. The
     question keeps a short view: objective, touched areas, `majeur` gaps, path of the file. The
     lines the record hook parses stay first and unchanged.
  3. **Coverage floor skipped in a monorepo.** `/loop:ship` recognises a root `test:coverage` script
     that relays to a workspace package (`pnpm --filter frontend test:coverage`), and runs it instead of
     falling back to `test:run`. A relay to a script that is not run-once, or has no coverage, still falls back,
     and the report says so.
  4. **Id of a declared rewrite.** In `auto`, a rewritten test-after case can be named in the arbiter's
     `declared-rewrite` verdict although the plan template gives such cases no id. Template,
     prompts and ledger agree on one form.
  5. **Backend full set on a front-end diff.** The background full set of `/loop:review` does not start a
     suite whose surface the diff does not touch. Ship still runs every gate the diff requires.
  6. **Doctor too optimistic.** `/kit:doctor` reports a project that holds code in `<folder>/src` while
     `app_roots` declares no such folder, and names the setting to fill, instead of `0 app root(s)` as `ok`.
- OUT :
  - Any change to what runs without a prompt, to the freeze hooks or to a deny: `git-read-asks`.
  - The 13 Minors of `docs/work/small-anywhere/follow-ups.md`.
  - A parallel CI template for the projects, and the values of EcoCrew's own `project.json`.
  - Reinstalling the kit in the projects: after the merge, on the user's go.

## Data model
none

## Custom backend
NONE — kit tooling only (bash and Python scripts, prompts, guides).

## Front surface
none

## Acceptance criteria
- [ ] On a fixture stack whose hops merged after their own base, `--chain` prints `closable` when the
      PR's head commit is in the default branch, and still `orphaned:<base>` when it is not.
- [ ] When that ancestry cannot be checked (commit unknown locally, no remote ref), the answer is never `closable`.
- [ ] The prompts of both gates put the full contract in the message and a bounded view in the question;
      the text they prescribe fits under the question limit, with the longest existing spec as the example.
- [ ] The record hook still accepts a `Contract go` written in the new form.
- [ ] A fixture monorepo whose root `test:coverage` relays to a run-once coverage script runs the coverage,
      and a relay to a watch or coverage-less script does not.
- [ ] A `declared-rewrite` verdict on a test-after case written as the plan template prescribes is recorded
      by the ledger; a verdict that names no identifiable case is still refused.
- [ ] On a diff limited to the front end, the background set of a project with a backend suite does not start that
      suite; on a diff that touches the backend, it does.
- [ ] `/kit:doctor` warns on a fixture with `frontend/src` and an empty `app_roots`, naming `app_roots`; a
      project with its code in `src/` alone stays `ok`.
- [ ] Every existing suite passes, except cases that assert one of the six wrong answers, each named in the plan.

## Business logic to cover
- The state of a stacked PR: each hop order, a rescue PR, a commit absent locally.
- Recognising a run-once coverage script through a relay, and refusing what is not one.
- Naming and validating a rewritten test-after case.
- Choosing which suites the background set starts from the files of the diff.
- Detecting an app folder that the configuration does not declare.
