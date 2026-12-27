# Pytest Backend — Patterns

pytest is already run-once: no watch trap, a gate can call it directly. Always
as **`python -m pytest`** — the reason is `sys.path` and it is the first comment
in the block below.

## Configuration

```toml
# pyproject.toml
[tool.pytest.ini_options]
asyncio_mode = "auto"      # no @pytest.mark.asyncio on every test
testpaths = ["tests"]
# One loop for the whole run: a pooled Postgres connection belongs to the loop that opened it
asyncio_default_fixture_loop_scope = "session"
asyncio_default_test_loop_scope = "session"
# The console script `pytest` does NOT put the project root on sys.path; only
# `python -m pytest` does. Measured: without this line, a tree laid out exactly
# as this addon prescribes exits 2 on `No module named 'app'` — and the very
# first import of the conftest below is `from app.api.deps import ...`.
pythonpath = ["."]

[tool.coverage.run]
source = ["app"]
omit = ["app/main.py", "*/alembic/*", "*/tests/*"]

[tool.coverage.report]
exclude_also = ["if TYPE_CHECKING:", "raise NotImplementedError"]
```

`addopts` (the workers, `--cov` and its floor) is in "Parallel runs" below.

With `asyncio_mode = "auto"`, drop the markers. Without it, every async test
file needs `pytestmark = pytest.mark.asyncio` at the top.

**A missing async marker makes the test FAIL** (`async def functions are not
natively supported`), loudly, with or without an async plugin installed
(measured, `docs/research-cache/fastapi.md`).

The consequence for `tests/services/`, which is frozen: not one assertion runs,
so `tdd-prove-red-py.py` refuses the red and records no marker. That is the
intended outcome — a configuration problem must not read as a RED phase.

## `conftest.py`

```python
# tests/conftest.py
import os

# Before any `app` import: the settings object is built at import time
os.environ["DATABASE_URL"] = "sqlite+aiosqlite:///:memory:"
os.environ["JWT_SECRET_KEY"] = "t" * 40
os.environ["LLM_API_KEY"] = "test-key"
os.environ["ENVIRONMENT"] = "local"

from collections.abc import AsyncGenerator

import pytest
import pytest_asyncio
from httpx import ASGITransport, AsyncClient
from sqlalchemy import event
from sqlalchemy.engine.interfaces import DBAPIConnection
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker, create_async_engine

from app.api.deps import get_current_user, get_db
from app.core.auth import hash_password
from app.core.database import create_session_factory
from app.core.rate_limit import login_limiter, reset_limiter
from app.main import app
from app.models.base import Base
from app.models.tenant import Tenant
from app.models.user import User

PASSWORD = "correct horse battery staple"
PASSWORD_HASH = hash_password(PASSWORD)   # a real hash, once: bcrypt is slow on purpose

engine = create_async_engine(os.environ["DATABASE_URL"])
TestSession = create_session_factory(engine)   # the app's own session options


def enforce_foreign_keys(connection: DBAPIConnection, record: object) -> None:
    """SQLite ignores them unless asked, and a missing cascade would pass."""
    cursor = connection.cursor()
    cursor.execute("PRAGMA foreign_keys=ON")
    cursor.close()


if engine.dialect.name == "sqlite":
    event.listen(engine.sync_engine, "connect", enforce_foreign_keys)


@pytest.fixture(autouse=True)
def reset_login_limiter() -> None:
    login_limiter.reset()
    reset_limiter.reset()


@pytest.fixture
def session_factory() -> async_sessionmaker[AsyncSession]:
    """For code that opens its own session: patch its `async_session` with this."""
    return TestSession


@pytest_asyncio.fixture(autouse=True)
async def setup_db() -> AsyncGenerator[None, None]:
    """Create tables before each test, drop them after."""
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.create_all)
    yield
    async with engine.begin() as conn:
        await conn.run_sync(Base.metadata.drop_all)


@pytest_asyncio.fixture
async def db() -> AsyncGenerator[AsyncSession, None]:
    async with TestSession() as session:
        yield session


@pytest_asyncio.fixture
async def tenant(db: AsyncSession) -> Tenant:
    t = Tenant(id="tenant-test", name="Test Corp", plan="pro")
    db.add(t)
    await db.commit()
    await db.refresh(t)
    return t


@pytest_asyncio.fixture
async def user(db: AsyncSession, tenant: Tenant) -> User:
    u = User(
        id="user-test",
        email="test@test.com",
        hashed_password=PASSWORD_HASH,
        tenant_id=tenant.id,
        role="admin",
        is_active=True,
    )
    db.add(u)
    await db.commit()
    await db.refresh(u)
    return u


@pytest_asyncio.fixture
async def client(db: AsyncSession, user: User) -> AsyncGenerator[AsyncClient, None]:
    """Authenticated client, DB and auth overridden."""

    async def override_get_db() -> AsyncGenerator[AsyncSession, None]:
        yield db

    async def override_get_current_user() -> User:
        return user

    app.dependency_overrides[get_db] = override_get_db
    app.dependency_overrides[get_current_user] = override_get_current_user

    try:
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test",
        ) as c:
            yield c
    finally:
        app.dependency_overrides.clear()


@pytest_asyncio.fixture
async def client_no_auth(db: AsyncSession) -> AsyncGenerator[AsyncClient, None]:
    """Unauthenticated client: DB overridden, auth NOT overridden."""

    async def override_get_db() -> AsyncGenerator[AsyncSession, None]:
        yield db

    app.dependency_overrides[get_db] = override_get_db

    try:
        async with AsyncClient(
            transport=ASGITransport(app=app), base_url="http://test",
        ) as c:
            yield c
    finally:
        app.dependency_overrides.clear()
```

**Both fixtures, always.** `client` overrides `get_current_user`, so it can
never prove a route is protected: delete the dependency from a route and every
test stays green. `client_no_auth` is the only one that fails — one test per
protected router is enough (`patterns/fastapi-auth.md`, Testing).

**`app.dependency_overrides.clear()` is not optional, and it belongs in a
`finally`.** It is process-global: a fixture that raises before the cleanup
leaks a fake user into every later test file, and the suite goes green on an app
that never authenticates. Naming that hazard and then writing the teardown after
a bare `yield` was the older shape of this file — on a test failure pytest
resumes the generator and it runs, but if the fixture body itself raises after
setting the overrides, it does not.

**SQLite is not PostgreSQL.** `ARRAY`, `JSONB`, `ILIKE`, partial indexes,
`ON CONFLICT ... DO UPDATE`, server-side defaults and native UUIDs behave
differently or not at all. Test against a real Postgres (docker service or
`pytest-postgresql`) as soon as a query uses any of them — otherwise the suite
proves the ORM works, not the query.

## Parallel runs (pytest-xdist)

The suite runs on every core with `pytest-xdist`. Each worker is a separate
process, so each needs **its own database**: two workers on one database drop
each other's tables mid-test. The helpers live in a kit file, `.claude/hooks/xdist_lib.py`,
which every install refreshes. Load it **by path**: putting `.claude/hooks` on
`sys.path` would let a kit module shadow one of yours.

```python
# tests/conftest.py — top of the file, before anything imports the app settings
import importlib.util
import os
from pathlib import Path

# parents[2] = the repo root when the backend sits in a subfolder (backend/tests/);
# parents[1] when the backend IS the repo root (tests/).
_KIT = Path(__file__).resolve().parents[2] / ".claude" / "hooks" / "xdist_lib.py"
_spec = importlib.util.spec_from_file_location("xdist_lib", _KIT)
xdist_lib = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(xdist_lib)

WORKER = os.environ.get("PYTEST_XDIST_WORKER")  # "gw0", "gw1"… ; unset outside xdist
TEST_DATABASE_URL = xdist_lib.worker_database_url(
    os.environ.get("TEST_DATABASE_URL", "sqlite+aiosqlite:///:memory:"), WORKER,
)
os.environ["DATABASE_URL"] = TEST_DATABASE_URL  # before the settings object is built
```

These lines replace the `DATABASE_URL` line of the conftest above, which keeps
reading `os.environ["DATABASE_URL"]`. The imports that follow them then need
`# noqa: E402`.

`worker_database_url` adds `_<worker>` to the database name: `…/app_test` →
`…/app_test_gw0` on Postgres, `./test.db` → `./test_gw0.db` on SQLite. An
in-memory SQLite database is already one per process and stays as it is.

**Postgres: create the worker's database once per session**, before the
migrations, on an AUTOCOMMIT connection to the server's `postgres` database.
`ensure_postgres_database` takes the two calls it needs and never drops anything:

```python
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

def _ensure_test_database() -> None:
    url = make_url(TEST_DATABASE_URL)
    admin = create_engine(
        url.set(drivername="postgresql+psycopg", database="postgres"),
        isolation_level="AUTOCOMMIT",
    )
    with admin.connect() as conn:
        xdist_lib.ensure_postgres_database(
            lambda sql: conn.execute(text(sql)),
            lambda name: conn.execute(
                text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": name},
            ).first() is not None,
            url.database,
        )
    admin.dispose()
```

The admin engine is **sync** on purpose, so it uses `psycopg` rather than the
stack's asyncpg: a sync engine on an async driver raises `MissingGreenlet`.

Call it from a session-scoped autouse fixture, then run the migrations on that
database. The name must be a plain identifier (`[A-Za-z_][A-Za-z0-9_]*`, 63
characters at most): anything else raises instead of reaching `CREATE DATABASE`.

**Wall-clock tests stay out of the workers.** A test that asserts a duration
fails when every core is busy. List them in the project (their node ids) and let
`timing_split` mark them `timing` and deselect them inside a worker; a run with
`-m` or a named file, directory or node id keeps them:

```python
import pytest

TIMING_TESTS = frozenset({"tests/services/test_report.py::test_render_under_2s"})

@pytest.hookimpl(tryfirst=True)
def pytest_collection_modifyitems(config, items):
    marked, deselected = xdist_lib.timing_split(
        [item.nodeid for item in items], TIMING_TESTS, WORKER,
        config.getoption("markexpr"), bool(config.option.file_or_dir),
    )
    for item in items:
        if item.nodeid in marked:
            item.add_marker(pytest.mark.timing)
    if deselected:
        dropped = set(deselected)
        config.hook.pytest_deselected(items=[i for i in items if i.nodeid in dropped])
        items[:] = [i for i in items if i.nodeid not in dropped]
```

```toml
# pyproject.toml
[dependency-groups]   # a group, not an extra: `uv audit --no-dev` leaves out the first only
dev = ["pytest-xdist>=3.9", "psycopg[binary]>=3.2"]   # psycopg: Postgres admin connection only

[tool.pytest.ini_options]
markers = ["timing: asserts a wall-clock bound; run alone with -m timing -n 0"]
addopts = "-n auto --cov=app --cov-report=term-missing --cov-fail-under=85"
```

**The coverage floor is judged on both passes together, and pass 1 alone is
never the gate.** The parallel pass leaves the timing tests out, so it runs
without the floor (`--cov-fail-under` in addopts is the floor pass 2 inherits);
the timing pass runs alone, appends its coverage, and the floor applies to the
total. The gate is this script, `scripts/test-all.sh`; `pytest-cov` merges the
workers' data on its own:

```bash
#!/usr/bin/env bash
# Pass 1: parallel, timing tests deselected. Pass 2: timing tests alone, coverage appended.
set -u
cd "$(dirname "$0")/.." || exit 2

python -m pytest -q --cov-fail-under=0 "$@"
parallel=$?

python -m pytest -q -n 0 -m timing --cov-append "$@"
timing=$?

failed=0
[ "$parallel" -ne 0 ] && { echo "test-all: pass 1 failed with exit $parallel" >&2; failed=1; }
if [ "$timing" -eq 5 ]; then
    # exit 5 = no test marked timing: enforce the floor on pass 1's coverage data
    python -m coverage report --fail-under=85 || failed=1
elif [ "$timing" -ne 0 ]; then
    echo "test-all: pass 2 failed with exit $timing" >&2
    failed=1
fi
exit "$failed"
```

**Anything shared between workers collides**: a fixed file path (use `tmp_path`),
a fixed port (bind port 0), a global cache directory, a server started once per
run. Each worker must own its copy, or name it with `WORKER`.

## Endpoint test

```python
async def test_create_project(client: AsyncClient) -> None:
    response = await client.post("/api/projects", json={"name": "Test", "phase": "active"})

    assert response.status_code == 201
    body = response.json()
    assert body["name"] == "Test"
    assert "id" in body


async def test_create_project_invalid_phase(client: AsyncClient) -> None:
    response = await client.post("/api/projects", json={"name": "Test", "phase": "NOPE"})

    assert response.status_code == 422


async def test_get_project_not_found(client: AsyncClient) -> None:
    response = await client.get("/api/projects/does-not-exist")

    assert response.status_code == 404
```

## Service test

```python
async def test_b1_create_project(db: AsyncSession, tenant: Tenant) -> None:
    result = await project_service.create(db, tenant.id, ProjectCreate(name="Test"))

    assert result.name == "Test"
    assert result.tenant_id == tenant.id
```

## Isolation test — the one that must exist

```python
async def test_b2_get_by_id_rejects_other_tenant(db: AsyncSession, tenant: Tenant) -> None:
    """Tenant B must not reach tenant A's row."""
    project = await project_service.create(db, tenant.id, ProjectCreate(name="Secret"))

    with pytest.raises(NotFoundError):
        await project_service.get_by_id(db, "other-tenant", project.id)


async def test_b3_list_filters_by_tenant(db: AsyncSession, tenant: Tenant) -> None:
    await project_service.create(db, tenant.id, ProjectCreate(name="Mine"))

    rows, total = await project_service.list_all(db, "other-tenant")

    assert rows == []
    assert total == 0
```

Isolation is enforced by a WHERE clause in Python, not by the database. Nothing
warns you when it is missing — only this test does.

## Mocking external services

Assert the **behaviour** — what the function returned, or what the database and
the vector store hold afterwards. `05-testing.md` applies here in full: a test
that only asserts a mock was called survives every refactor of the logic and
fails on every refactor of the plumbing, which is exactly backwards.

`run_ingestion` opens its own session, so the test patches the factory the
pipeline reads, or it writes to another database than the one it asserts on.
`tests/fixtures/report.pdf` is a small real file.

```python
# tests/services/ingestion/test_pipeline.py
import shutil
from collections.abc import Callable
from pathlib import Path
from unittest.mock import AsyncMock

import pytest
import pytest_asyncio
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.core.config import settings
from app.models.chunk import Chunk
from app.models.document import Document
from app.models.tenant import Tenant
from app.schemas.project import ProjectCreate
from app.services import project as project_service
from app.services.document import storage_path
from app.services.ingestion.pipeline import mark_failed, run_ingestion


async def inline_parse[*Ts, R](func: Callable[[*Ts], R], *args: *Ts) -> R:
    """Stands in for the process pool: same contract, no process."""
    return func(*args)


@pytest.fixture
def vectors(
    monkeypatch: pytest.MonkeyPatch,
    session_factory: async_sessionmaker[AsyncSession],
    tmp_path: Path,
) -> AsyncMock:
    store = AsyncMock()
    pipeline = "app.services.ingestion.pipeline"
    embedding = "app.services.ingestion.embedding"
    embed = AsyncMock(side_effect=lambda texts: [[0.1] * 1024 for _ in texts])
    classify = AsyncMock(return_value={"type": "report"})
    monkeypatch.setattr(f"{pipeline}.async_session", session_factory)
    monkeypatch.setattr(f"{pipeline}.run_in_parse_pool", inline_parse)
    monkeypatch.setattr(f"{pipeline}.classify_document", classify)
    monkeypatch.setattr(f"{embedding}.embed_texts", embed)
    monkeypatch.setattr(f"{embedding}.vector_client", store)
    monkeypatch.setattr(f"{embedding}.ensure_collection", AsyncMock())
    monkeypatch.setattr(settings, "upload_dir", tmp_path)
    return store


@pytest_asyncio.fixture
async def document(db: AsyncSession, tenant: Tenant, vectors: AsyncMock) -> Document:
    project = await project_service.create(db, tenant.id, ProjectCreate(name="P"))
    row = Document(
        tenant_id=tenant.id, project_id=project.id,
        filename="report.pdf", status="processing",
    )
    db.add(row)
    await db.commit()
    storage_path(row).parent.mkdir(parents=True)
    shutil.copy(Path(__file__).parents[2] / "fixtures" / "report.pdf", storage_path(row))
    return row


async def test_b4_ingestion_indexes_every_chunk(
    db: AsyncSession, document: Document, vectors: AsyncMock,
) -> None:
    await run_ingestion(document.id, document.tenant_id)

    await db.refresh(document)
    rows = await db.scalar(select(func.count()).select_from(Chunk))
    assert document.status == "ready"          # ← the observable outcome
    assert document.chunk_count == rows
    points = [p for call in vectors.upsert.call_args_list for p in call.kwargs["points"]]
    assert {p.payload["tenant_id"] for p in points} == {document.tenant_id}


async def test_b7_ingestion_records_a_provider_failure(
    db: AsyncSession,
    document: Document,
    vectors: AsyncMock,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(
        "app.services.ingestion.embedding.embed_texts",
        AsyncMock(side_effect=RuntimeError("provider down")),
    )

    await run_ingestion(document.id, document.tenant_id)

    await db.refresh(document)
    assert document.status == "error"
    assert document.chunk_count == 0
    assert document.error_message == "RuntimeError"      # the text stays in the log
    vectors.delete.assert_awaited_once()       # the store is not run here: no other trace
    must = vectors.delete.await_args.kwargs["points_selector"].filter.must
    assert {c.key: c.match.value for c in must} == {
        "tenant_id": document.tenant_id, "document_id": document.id,
    }


async def test_b8_a_failed_document_keeps_no_chunk(
    db: AsyncSession, document: Document, vectors: AsyncMock,
) -> None:
    # An earlier run left a chunk. `_ingest` deletes chunks itself: only a direct call proves this
    db.add(Chunk(document_id=document.id, vector_point_id="p", text="old", page=1, position=0))
    document.chunk_count = 1
    await db.commit()

    await mark_failed(document.id, document.tenant_id, RuntimeError("store down"))

    await db.refresh(document)
    assert (document.status, document.chunk_count) == ("error", 0)
    assert await db.scalar(select(func.count()).select_from(Chunk)) == 0
```

The exception `05-testing.md` allows — an effect with no return value and no
other observable trace — is real here, and the isolation filter is the case:

```python
async def test_b5_search_scopes_query_to_the_calling_tenant(
    db: AsyncSession, tenant: Tenant
) -> None:
    """The document belongs to another tenant; the filter must carry the caller's."""
    db.add(Tenant(id="other-tenant", name="Other", plan="pro"))
    await db.commit()
    await document_service.create(db, "other-tenant", DocumentCreate(name="Theirs"))
    search = AsyncMock(return_value=[])

    with patch("app.services.search.vector_client.search", search):
        await search_documents(tenant_id=tenant.id, project_id=..., query="x", filters=...)

    conditions = search.call_args.kwargs["query_filter"].must
    scoped = [c for c in conditions if c.key == "tenant_id"]
    assert len(scoped) == 1
    assert scoped[0].match.value == tenant.id       # ← the VALUE, not the key
    assert scoped[0].match.value != "other-tenant"
```

The filter is sent to a store this suite does not run, so there is no state to
read back and no return value that carries it. Asserting the call **is** the
only observation available — and the thing being asserted is a security barrier,
not a plumbing detail. Everywhere else, read the outcome.

**Assert the VALUE, and bring a second tenant in to prove it.** Asserting only
that a `tenant_id` key exists passes when the service scopes to the wrong
variable (the document's tenant instead of the caller's); only the value check
fails it. Seeding a second tenant first is what lets the last line disagree with
something.

Patch **where the name is looked up**, not where it is defined:
`app.services.search.vector_client`, not `qdrant_client.QdrantClient`. A
`from x import y` in the service binds a local name, and patching the origin
module leaves the service holding the real client — the test passes, the network
call happens.

Never let a test reach a real LLM or vector endpoint: it is slow, non-
deterministic, and billed.

## What to cover

An endpoint, `tests/api/`:

| Case | Expectation |
| ---- | ----------- |
| Happy path | 201 / 200 with the right body |
| Validation | 422 on an invalid payload |
| Not found | 404 on an unknown id |
| Isolation | another tenant sees nothing |
| Pagination | `offset` / `limit` actually apply |
| Empty | list returns `[]`, not `null` |

A service, `tests/services/`:

| Case | Expectation |
| ---- | ----------- |
| Happy path | returns the entity |
| Not found | raises `NotFoundError` |
| Isolation | cross-tenant read raises / returns `None` |
| Edge cases | optional fields, boundary values |
| External calls | mocked — assert the **outcome** they produced (state, returned value), not that the mock was called |

## Conventions

| Aspect     | Rule                                                                 |
| ---------- | -------------------------------------------------------------------- |
| File       | `tests/api/test_{domain}.py`, `tests/services/test_{name}.py`        |
| Mirroring  | `tests/` mirrors `app/`, a package file by file: `tests/services/export/test_pipeline.py` ↔ `app/services/export/pipeline.py` |
| Pattern    | Arrange → Act → Assert, one logical assertion per test               |
| Naming     | `test_{action}_{scenario}`; in `tests/services/`, `test_b<n>_{action}_{scenario}`, the plan's case id first |
| Fixtures   | in `conftest.py`, composed rather than inherited. Read `tests/conftest.py` first and reuse its fixtures, never clone one |
| Mocks      | `AsyncMock` + `patch` on the import site                             |
| DB         | one isolated session per test, no shared state                       |
| Isolation  | every service that takes a tenant key gets a cross-tenant test       |
| Types      | no `Any` in tests either                                             |

## Test gate

Business logic added or changed = tests added, and `python -m pytest` green. Missing tests
on new logic = **FAIL**, not a Minor.

Which layers are mandatory and the coverage numbers live in
**`.claude/rules/07-backend.md`, "Tests — order, freeze, floor"** — the only
copy; the `pyproject.toml` config is in this file, "Configuration" and "Parallel
runs". Read the thing that changes how you write the file before you write
it: **`tests/services/` is test-first and then frozen**, `tests/api/`,
`tests/core/` and the rest are test-after. The kit's core TDD hooks key on
TypeScript filenames and never see a `.py`; this addon ships a Python trio that
does.

Two consequences for the shapes below. A `tests/services/` file is written
**before** its module, so it cannot be derived from the code — it comes from
`docs/work/<slug>/plan.md`'s `Test plan`. And once proved red it stops moving:
appending a case is allowed, rewriting an assertion is not.

An appended case takes the next free `B` id, and its line is added to the plan's
`Test plan`. Write it without opening the module, from the plan's `Contracts` or
from the bug report: the freeze stops a test being edited into agreeing with the
code, this stops it being written that way. If you cannot state the expected
value without reading the implementation, the case is not specified yet: say so
and stop.
