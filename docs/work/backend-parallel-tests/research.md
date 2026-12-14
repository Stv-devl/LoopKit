# Research: backend-parallel-tests   (entry: docs/specs/backend-parallel-tests.md)
Token profile: economy

One explorer (kit + EcoCrew 35f5b21, read through `git show`), reconciled on the main thread.

## Pattern to follow
- EcoCrew 35f5b21 `backend/tests/xdist_support.py`:
  - `worker_database_url(base_url, worker)` (L57): base unchanged outside xdist, else `make_url(base).set(database=f"{db}_{worker}")`;
  - `timing_split(nodeids, timing, worker, markexpr, explicit_paths=False)` (L65) → (marked, deselected); deselects only in a worker with no `-m` and no explicit path;
  - `TIMING_TESTS` (L8-55): 39 EcoCrew node ids, the only project data.
- EcoCrew conftest (35f5b21 diff):
  - `_base_database_url` (L7): project-specific (TEST_DATABASE_URL, `ecocrew_test`, worktree suffix, port 5433, creds);
  - `DATABASE_URL` set at import before settings load (L17-18);
  - `pytest_collection_modifyitems` tryfirst (L58) calling `timing_split`, then `pytest_deselected`;
  - `_ensure_test_database` (L102-113): AUTOCOMMIT admin engine on `postgres`, `pg_database` lookup, `CREATE DATABASE "<name>"`, Postgres-only;
  - session fixture runs alembic `upgrade head` (L117-126).
- EcoCrew `pyproject.toml`: `timing` marker, `addopts = "-n auto --cov=app … --cov-fail-under=85"`, dev dep `pytest-xdist>=3.9.0`.
- EcoCrew `scripts/test-all.sh`: pass 1 `-q --cov-fail-under=0` (parallel); pass 2 `-n 0 -m timing --cov-append` (the floor judged on combined data).
- Kit precedent for a shipped shared Python module: `addons/fastapi/hooks/tdd_py_lib.py`, imported by sibling hooks via `sys.path.insert(0, dirname(__file__))` (enforce-backend-layers.py:41-42).

## Wiring points
- install.sh FastAPI block L966-971: every `addons/fastapi/hooks/*.py` except `test_*` → `copy_kit` → `.claude/hooks/<name>`. `copy_kit` (L125-140): absent → cp; identical → no-op; differs → backup in `.claude/kit-backup/<UTC>/` then overwrite. So a new module there is refreshed by every install with no installer change.
- kit-doctor.py `NON_HOOKS` (L975-983) lists `tdd_py_lib.py`; a non-hook `.py` in `.claude/hooks/` missing from it is reported "registered nowhere" by `check_hook_wiring` (L1064-1097).
- test-hooks.sh `run_addon_imported_symbols` (L9072-9078) runs a stdlib `python3` addon test; listed in `UNITS` (~L9110).
- From `backend/tests/conftest.py`, the repo root is `Path(__file__).resolve().parents[2]` (EcoCrew uses the same).

## Reusable
- `copy_kit` refresh/backup; IN32 (test-install.sh L725-736) as the refresh model; `PY_TARGET` block (L62-70) for a `--fastapi` target; IN98 for a kit copy.

## Blast radius
- install.sh never writes under `backend/` (no such path anywhere): EcoCrew's own files are untouched by construction.
- The kit runs no pytest and has no third-party Python (kit-ci.yml has no setup-python): the module's kit tests must be stdlib-only `python3`, so the module itself cannot import sqlalchemy at module level.
- `rules/07-backend.md`: budget header `290 lines · addon +290`, file 278 lines → 12 lines headroom; `test-rules-floor.sh` checks the `addon +N`.
- `test-workflow-contracts.sh:438` greps `test_b1_` in `pytest-backend.md`; L426-429 grep backend/test.md, service.md. No contract reads 07-backend text.
- `english-comments.py` checks comments/docstrings of a non-test `.py` on later Write/Edit (English only); `no-any-type-py.py` forbids `Any`.
- kit-lint ruff covers `.claude/hooks` and `.claude/scripts` only, not `addons/`.

## Live DB state
n/a

## External surface
- pytest-xdist sets `PYTEST_XDIST_WORKER` (`gw0`…) in workers [EcoCrew 35f5b21 conftest L16-20, in use]. pytest-cov combines worker data on the controller [EcoCrew addopts, in use, floor 85 checked].

## Traps (points of vigilance for the review)
- EcoCrew's `worker_database_url` has no SQLite branch: `:memory:` → `:memory:_gw0` (a file), `test.db` → `test.db_gw0`, no database → `None_gw0`. The kit version needs explicit SQLite handling.
- Keep EcoCrew's function names and signatures (`worker_database_url`, `timing_split`) so EcoCrew's later switch is an import change, and its literal Postgres expectations (e.g. `…/ecocrew_test_ship25b_gw3`) hold on the kit module.
- The module stays stdlib at import (URL handled without sqlalchemy); anything needing a DB driver is injected or lazily imported.
- `CREATE DATABASE` takes an identifier, not a parameter: the name must be validated/quoted, never interpolated raw.
- The module is never dropped by the kit on a reinstall without `--fastapi`? (IN52/53/56 cover reinstall without the flag) — check what happens to `.claude/hooks/<module>` then.
- `NON_HOOKS` must list the module or kit-doctor reports it mute.
- 07-backend.md edits within 12 lines.
- `timing_split` deselects only with empty `-m`: a `-m timing -n 0` pass keeps them; explicit paths keep them.

## Open questions
1. Module name and place: `.claude/hooks/xdist_lib.py` beside `tdd_py_lib.py` (the only addon path install copies; no installer change), imported by the project conftest via `sys.path.insert(0, str(ROOT / ".claude" / "hooks"))`? (recommended: yes, `.claude/hooks/xdist_lib.py`)
2. How far the module goes: pure helpers only (`worker_database_url`, `timing_split`, the `CREATE DATABASE` statement builder), or also `ensure_postgres_database(...)` running it with an injected connection? (recommended: include `ensure_postgres_database(execute, name)` taking an `execute(sql, params)` callable, so it is stdlib-testable and the conftest passes a sqlalchemy connection)
3. Timing tests list: kept as a project-owned set passed in (EcoCrew style), or also honour tests already marked `@pytest.mark.timing`? (recommended: the set passed in, as EcoCrew — the marker is applied by the hook)
