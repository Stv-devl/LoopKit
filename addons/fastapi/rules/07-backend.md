---
paths:
  - "**/*.py"
  - "**/alembic.ini"
---
<!-- budget: 145 lines · addon +145 · /kit:doctor rules-budget -->
# Backend — FastAPI + Python

<!-- FILL: Python version, package manager (pip / uv / poetry), and the real
     module root if it is not `app/`. Everything else is layer discipline. -->

## Stack

| Category | Technology |
| --- | --- |
| Framework | FastAPI (Python 3.12+) |
| ORM | SQLAlchemy 2.0 (async) |
| Migrations | Alembic |
| Validation | Pydantic v2 |
| Auth | <bcrypt + JWT / OAuth provider — name it> |
| LLM | <provider + models, or "none"> |
| Vector DB | <Qdrant / pgvector / none> |
| Tests | pytest + pytest-asyncio + pytest-xdist |
| Lint / format | Ruff |

## Commands

```bash
uvicorn app.main:app --reload          # Dev server
python -m pytest                       # Tests, run once — the gate while addopts has no -n
scripts/test-all.sh                    # The gate once -n auto is in addopts (two passes)
python -m pytest --cov=app             # With coverage
python -m pytest -n 0 -m timing        # Wall-clock tests alone
ruff check .                           # Lint — reads only
ruff format app/                       # Format — never wider
mypy app                               # Typecheck — ship gate <!-- FILL: keep or drop -->
uv audit --frozen --no-dev             # Dependency audit — ship gate
alembic upgrade head                   # Apply migrations
alembic revision --autogenerate -m ""  # Generate a migration
```

- The six gate roles of `00-project.md` apply: tests, typecheck, lint, dependency
  audit, build, dev server. A role with no command is reported, never invented.
- Two dependency trees, Python and `pnpm`, both audited at `/loop:ship`. Never bare
  `uvx pip-audit`.
- `python -m pytest`, never bare `pytest`. A green run of one file can exit 1 (coverage
  floor): read the output before calling it a failure.
- `ruff format` on `app/` only, never on the frozen tests; scope `--fix` the same way.
- `ruff check` belongs to the ship gate: the save hook does not block. A missing
  `await` is mypy's to catch (`unused-coroutine`).

## Layers

```
api/        → HTTP only (routing, validation, status codes, dependencies)
services/   → Business logic — the only layer that touches models/ and external clients
models/     → SQLAlchemy ORM
schemas/    → Pydantic request/response (shared between api/ and services/)
core/       → Config, auth, DB session, external clients, exceptions, middleware
```

Flow: `api/` → `services/` → `models/` and `core/{client}`; `schemas/` depends on nothing.
A service importing `fastapi` is a bug; a model importing a service is a cycle.

## Non-negotiables

- No `Any` in type hints → proper types, generics, `Protocol`, `TypeVar`
- Every function signature typed: parameters **and** return
- `async def` + `await` for every I/O operation — a sync call in an async path
  blocks the whole event loop
- **No business logic in `api/`** — no SQLAlchemy query, no external client call
- **No HTTP in `services/`** — no `HTTPException`, `Request`/`Response` or status code.
  Business exceptions from `core/exceptions.py`, converted by the global handler.
  **Exception: a transport value received as a parameter** (`UploadFile`,
  `BackgroundTasks`, `Depends`). Enforced copy: `HTTP_NAMES` in
  `enforce-backend-layers.py`, which omits those three. Both move together.
- External clients (LLM, vector DB, storage) only in `core/{client}.py` and the
  services declared as their owners — never in `api/`
- Every endpoint carries its auth dependency: `Depends(get_current_user)`
- Every DB query and every vector query filters by the isolation key
  (`tenant_id` / `user_id`) <!-- FILL: single-tenant app? delete this line and
  the multi-tenant checks in the backend commands. -->
- User-facing messages in <user language>, logs and errors in English
- Pydantic v2 for every request/response body; SQLAlchemy 2.0 style
  (`mapped_column`, `DeclarativeBase`)
- Never write SQL by hand outside a migration → `/database:migration`

## Tests — order, freeze, floor

This section is the only statement of what differs on Python; the principle is `05-testing.md`.

- **`app/services/**` (the package or a flat `app/services.py`) is test-first, then
  frozen.** `api/`, `models/`, `schemas/`, `core/` are test-after. The scope is
  `fastapi.test_first_dirs` in `.claude/project.json`.
- `tests/` mirrors `app/`: `app/services/project.py` ↔
  `tests/services/test_project.py`. Break the mirror and the hooks find no test.
- `/audit:mutation` does not cover Python: never say the backend freeze is mutation-checked.
- `@pytest.mark.skip` has no lint behind it: look for it in review.

| Layer | Tests |
| --- | --- |
| `services/` (business logic) | **Required** |
| `api/` (routes) | **Required** |
| `core/` (auth, config, exceptions) | **Required** |
| `models/` | optional |
| Alembic revisions | none |

- New or modified business logic without its tests in the same diff = FAIL.
- Every service taking an isolation key gets its **cross-tenant test**: nothing else
  enforces isolation. It goes in the `/loop:plan` test plan, not in the review.
- Outside `services/`, the test file is not frozen and can be bent to a bug: say so in
  the review request.

| Scope | Lines | Branches |
| --- | --- | --- |
| `app/services/`, `app/core/` | 90 | 85 |
| `app/api/` | 80 | 75 |

One number is enforced: `--cov-fail-under`, 85 % overall. The table is a review
criterion, read off the `term-missing` report by the `tests` dimension.

## File size thresholds

Over-threshold in review = **Minor**. Split with `/refactor:split`.

| Type | Max lines |
| --- | --- |
| `api/{domain}.py` | 200 |
| `services/{name}.py` | 300 (else a `{name}/` package, one file per step) |
| `models/{entity}.py` | 150 |
| `schemas/{domain}.py` | 200 |

## Patterns (read IF creating)

Under `.claude/skills/`. The path header and `#` notes in their snippets are for the
reader: do not copy them, the comment hook refuses them.

- `app/` tree, endpoint/service/model/schema shapes → `patterns/fastapi-architecture.md`
- Tests, pytest and coverage config, parallel runs → `patterns/pytest-backend.md`
- Full CRUD scaffold → `templates/endpoint.md`
- Auth, tokens, reset flows → `patterns/fastapi-auth.md`
- Settings, secrets, flags → `patterns/config-settings.md`
- File upload, storage, download, deletion → `patterns/file-upload.md`
- CORS, rate limit, logging, their order → `patterns/middleware.md`
- SSE streaming, job progress → `patterns/sse-stream.md`
- Document ingestion pipeline → `patterns/rag-ingestion.md`
- Retrieval + generation over documents → `patterns/rag-chat.md`

Command notes, the three TDD hooks (read before changing a prover), rationale:
`.claude/guides/07-backend.md`.
