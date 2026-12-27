# Backend (FastAPI) — rationale

Read when changing `.claude/rules/07-backend.md` or one of the three Python TDD
hooks. Not loaded at session start.

## Command notes

**`ruff format` is scoped to `app/`, and that is a guardrail, not a habit.** It
REWRITES files from the shell, where no PreToolUse hook can see it: run on `.`, it
rewrites `tests/services/**` — the frozen half — past the freeze, and flips the RED
marker's digest so a cycle in progress loses its proof. Whatever reformats the test
tree must carve it out:

```toml
[tool.ruff]
extend-exclude = ["tests/services"]
```

`ruff check` only reads, so it stays repo-wide. `--fix` writes: scope it too. It is a
ship gate and not only a hook because `ruff-on-save.sh` is deliberately non-blocking:
the gate is the only thing that catches an unused import, a mutable default or a bare
`except`, `pytest` stays green on them. A missing `await` is mypy's to catch
(`unused-coroutine`, on by default).

**The audit role is per-ecosystem, not per-repo.** A repo carrying this addon has two
dependency trees, and `pnpm audit` says nothing about the Python one. Bare
`uvx pip-audit` audits its own throwaway environment and reports green whatever the
project pins.

## The three Python TDD hooks

The TypeScript trio keys on a filename ending in `\.tsx?$`, so a `.py` never matches
it. Python has its own trio, wired by `install.sh --fastapi`:

| Hook | Event | Refuses |
| --- | --- | --- |
| `tdd-prove-red-py.py` | Post | recording a marker for a failure that proves nothing |
| `tdd-require-red-py.py` | Pre | **creating** a service module with no marker for its test |
| `tdd-freeze-tests-py.py` | Pre | editing a proved test file, except a pure insertion or, in auto mode with an arbiter `unfreeze` verdict, import lines at the head of the file in their own Edit |

They share `.claude/.tdd-red/` and `.claude/.tdd-unfrozen` with the TypeScript cycle
and derive marker names the same way, so one exception list covers both and
`/loop:review`'s `tests` dimension works on a backend diff without knowing the language.

**A skip has no lint behind it.** On the front end `@vitest/eslint-plugin` fails the
build on `it.skip`; ruff has no equivalent. Two mechanisms see it, at different
moments: the freeze refuses a skip introduced by an insertion, and the prover refuses
a RED marker for a file that carries one. The second matters most: a skip present at
RED time is the specification switched off inside a file that can no longer be
corrected, and the freeze only inspects what an edit *adds*.

**Nothing checks that the freeze is deserved.** `/audit:mutation` runs Stryker with the
vitest runner, which cannot mutate Python. Until `mutmut` or `cosmic-ray` and a Python
section in the command exist, a frozen `app/services/` test has the authority of a
specification that nothing verifies.

## The three things pytest does differently, all measured

These are why `tdd-prove-red-py.py` does not simply read an exit code.

1. **A green run can exit non-zero.** With the addon's `addopts` in force,
   running one file prints `1 passed` and exits **1**, because coverage of the
   whole package is under the floor. A prover reading "exit ≠ 0" as RED would
   record a marker for a passing test — the apparatus lit up and proving
   nothing. The hook re-runs with the coverage flags stripped via
   `--override-ini`, **not** `--no-cov`: without pytest-cov installed, `--no-cov`
   is an unknown argument and pytest exits 4.
2. **One exit code covers three outcomes.** A missing module under test, a
   missing *other* import, and a syntax error all exit **2**. Only the first is a
   legitimate red, so the discrimination is on the module name inside the
   `ModuleNotFoundError`, matched **exactly** — a project whose `app` package is
   not importable reports `No module named 'app'`, and a prefix match would read
   that packaging failure as every feature's first red.
3. **"No test collected" cannot be trusted.** pytest exits 5 for an empty suite,
   but when the module under test does not exist — precisely the run the hook
   exists to bless — collection dies on the import and nothing is ever counted.
   So the presence of a `def test_…` is checked on the **source**, like the
   assertion check, not on pytest's tally.

## Why the scope is `app/services/` and stops there

`api/` is HTTP wiring — the gateway's twin, test-after. `models/` and `schemas/`
are declarations with no branch to walk. `core/` is majority wiring (config,
database, middleware); the two modules that do carry logic, `auth` and
`security`, would have to be listed file by file, and **a list of files rots
faster than a list of layers** — so they stay mandatory-to-test, test-after.

Both spellings of the layer are covered deliberately: the `app/services/` package
the rules prescribe, and the flat `app/services.py` a small service ends up with.
Keyed on the package alone, the second would have been frozen by no hook while
the rules still called it business logic.

## Why the shell door had to be closed on Python too

The three Python hooks are registered on Write and Edit, so a single shell
redirection into a module under `app/services/` created it with no RED ever
observed — a redirection is neither a Write nor an Edit. Same hole, same fix as
the TypeScript side: `prevent-destructive-commands.sh`, `CWK_TDD_PY_TARGET_RE`.

## Two habits that bind a `tests/services/` file

No rule states them. They matter because the file freezes, whatever its language:

- **Order inside the file: core business behaviour first, edge cases last.**
  Agents invert this spontaneously — edge cases are the easy ones to enumerate —
  and the central rule ends up the least covered thing in a file that can no
  longer be reordered.
- **The test name is the spec.**
  `test_get_by_id_raises_not_found_for_another_tenant`, not `test_get_by_id_2`.
  `patterns/pytest-backend.md`'s `test_{action}_{scenario}` is the shape, not a
  licence to stop at the action.

## Why the coverage table is a review criterion and not a gate

Saying "declared here, enforced below" would be the comfortable version and it
would be false. `--cov-fail-under` is global; coverage.py has no per-path floor.
A floor that nobody applies is worse than no floor, because the number in the
table reads as a promise.

Enforcing the four numbers means a per-package run — `--cov=app/services
--cov-fail-under=90`, then a second pass for `api/` — inside `/loop:ship`. That is a
decision about gate time, taken deliberately, not a config line to slip in.

A floor is a floor, not a target. It makes an unwalked branch impossible to ship
silently, nothing more.

## Test database per worktree

A worktree gets its own test database, `<db>_test_<worktree>`, created by
`conftest`. A rebase that changes the Alembic chain under an unchanged revision id
leaves it stale: tests then run against a schema the code no longer has. After any
rebase that touches `alembic/versions/`, drop that database; `conftest` recreates it
at the next run.
