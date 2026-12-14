# Spec: backend-parallel-tests
Token profile: economy
Validation: moi

## Objective
The FastAPI addon ships a kit-owned pytest-xdist setup — one test database per worker, wall-clock tests kept out of the workers — so a project's backend suite runs on every core, with the kit's version as the reference that every install refreshes, and EcoCrew's own setup (ecocrew 35f5b21, `backend/tests/xdist_support.py`) left working through the update.

## Scope
- IN :
  - a kit-owned Python module shipped by the FastAPI addon into `.claude/` (exact path decided in research), refreshed by every install like the other kit files: the worker database name derived from a base URL and `PYTEST_XDIST_WORKER` (SQLite file / in-memory and Postgres), the per-worker Postgres database creation, and the `timing` marker handling (deselected inside xdist workers, run with `-m timing -n 0`); generalized from EcoCrew's `xdist_support.py`, nothing EcoCrew-specific (no project name, port, or credentials);
  - the conftest import of that module from a backend that may sit in a subfolder (`backend/`), stated in `patterns/pytest-backend.md`;
  - `patterns/pytest-backend.md` and `rules/07-backend.md`: `pytest-xdist` in the dev dependencies, `addopts = "-n auto …"`, the coverage floor checked on the combined run, the shared temp files / ports caveat;
  - kit tests for the module, run by kit-suites (like the addon's existing `test_*.py`), and an install fixture proving the module lands in a `--fastapi` target and never in a target without the addon;
  - EcoCrew safety: the install writes nothing under a project's backend, and a project carrying its own `tests/xdist_support.py` keeps working after the update (proved on a fixture shaped like EcoCrew's layout).
- OUT : editing EcoCrew (its switch from its own `xdist_support.py` to the kit module is a later EcoCrew pass); any write by install.sh outside `.claude/`; the ship gate or kit-doctor warning on a backend without `-n`; front (Vitest) parallelism; CI matrix changes.

## Data model
none (the module creates and names per-worker test databases at test time; no schema)

## Custom backend
NONE — kit addon files only.

## Front surface
none

## Acceptance criteria
- [ ] An install with `--fastapi` ships the module at its `.claude/` path; an install without the addon does not; a reinstall over an older copy replaces it.
- [ ] The module gives each xdist worker its own database name from the same base URL (`gw0`, `gw1` distinct, no suffix outside xdist), for SQLite and Postgres URLs, proved by kit tests with literal expected names.
- [ ] Inside an xdist worker the `timing`-marked tests are deselected unless asked for explicitly; outside xdist they run (kit test).
- [ ] `patterns/pytest-backend.md` shows the conftest importing the module from a backend in a subfolder, and the `pyproject.toml` lines (`pytest-xdist`, `-n auto`, coverage floor); `rules/07-backend.md` names `-n auto` as the default run.
- [ ] An install over a fixture shaped like EcoCrew (`backend/tests/conftest.py` importing its own `xdist_support.py`) leaves every file under `backend/` byte-identical.
- [ ] `kit-suites.sh` and `kit-lint.sh` green.

## Business logic to cover
- The worker database name: base name + worker id, unchanged outside xdist, for SQLite and Postgres URLs, never colliding between workers.
- The per-worker Postgres database is created when absent (create statement aimed at the right name), never dropped by the module.
- The `timing` selection: deselected in workers, kept when explicitly selected, untouched outside xdist.
