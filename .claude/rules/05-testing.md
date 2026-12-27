<!-- budget: 51 lines · /kit:doctor rules-budget -->
# Testing

## Required gate

All new or modified business logic has passing tests; every `Result<T>` asserts
success and failure. `utils.ts`, `mapper.ts`, `repository.ts`/`services.ts` are
test-first; hooks are test-after; a gateway needs a test once it builds a query.
UI tests are optional. Run `pnpm test:run`, never watch mode.

## Test-first cycle

One layer at a time: RED → GREEN → REFACTOR, then the next dependency. `test-writer`
writes one test file from the user-approved plan without reading the implementation.
Observe a real failing run before creating the module. Once validated, the test is
frozen: the implementation bends to it, adding a case is allowed.

No snapshot in these layers, no snapshot update that bypasses Write/Edit. The
scaffolded Result/errors files are outside the ordering, not outside coverage.
The four hooks' deny texts are the specification; never write tests or test-first
source from the shell. `.claude/.tdd-unfrozen` is the only exception list: exact
path containing `/`, plus a reason.

## A bugfix opens with the test that reproduces the bug

At every layer, including UI: write a case that fails because the defect exists,
observe it fail, then fix. A fix with no failing-before/passing-after case is unproved.

## Assert the behaviour, not the call

Assert the returned value or an externally visible effect, not `toHaveBeenCalled*`
unless no other trace exists. Never mock a pure function; mock only the layer
directly below.

## The expected value comes from somewhere the code cannot reach

Use a literal, hand-checked fixture or worked contract example. Never compute the
expected value with the module/helper under test or mirror its transformation.
Before a case, name an implementation defect that would make it fail.

## Suite integrity and coverage

Lint forbids assertionless/focused/disabled/conditional/duplicate-title tests.
Coverage: **lines 90 / functions 90 / branches 85**, over the four layer names under
`src/` and `shared/`, plus `src/lib/**`, excluding three wiring files and only three:
`lib/client.ts`, `lib/queryClient.ts`, `lib/utils/cn.ts`. The freeze matches wider
than this floor: keep layers inside it.

Before writing tests read `.claude/skills/project-rules/SKILL.md`, then only the
pattern it selects. Matcher, freeze details, exceptions, mutation guidance:
`.claude/guides/05-testing.md`.
