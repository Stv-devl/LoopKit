# FastAPI Clean Architecture — Patterns

Layer rules live in `.claude/rules/07-backend.md`. This file is the shapes.

## Layout

```
app/
├── main.py               # FastAPI app, middlewares, exception handlers
├── api/
│   ├── deps.py           # get_db, get_current_user, get_admin_user
│   ├── router.py         # Root APIRouter — every sub-router registers here
│   └── {domain}.py       # One file per domain
├── services/
│   ├── {domain}.py       # Simple service
│   └── {pipeline}/       # pipeline.py + one file per step (ingestion/parse_pool.py)
├── models/
│   ├── base.py           # DeclarativeBase, TenantMixin, TimestampMixin, uuid4_str
│   └── {entity}.py
├── schemas/{domain}.py
└── core/
    ├── config.py, database.py, auth.py, exceptions.py, middleware.py, rate_limit.py
    └── {client}.py       # One module per external client (LLM, vector DB, storage)
```

## Endpoint (`api/`)

```python
# app/api/project.py
from fastapi import APIRouter

from app.api.deps import CurrentUser, DbSession
from app.models.project import Project
from app.schemas.project import ProjectCreate, ProjectResponse
from app.services import project as project_service

router = APIRouter(prefix="/projects", tags=["projects"])


@router.post("", response_model=ProjectResponse, status_code=201)
async def create_project(data: ProjectCreate, db: DbSession, current_user: CurrentUser) -> Project:
    return await project_service.create(db, current_user.tenant_id, data)
```

One line of body. If an endpoint needs a second one that is not `return`, the
logic belongs in the service. The return type is what the function returns, the
ORM row; `response_model` is what leaves the API.

## Service (`services/`)

```python
# app/services/project.py
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import NotFoundError
from app.models.project import Project
from app.schemas.project import ProjectCreate, ProjectUpdate


async def create(db: AsyncSession, tenant_id: str, data: ProjectCreate) -> Project:
    project = Project(tenant_id=tenant_id, name=data.name, phase=data.phase)
    db.add(project)
    await db.commit()
    await db.refresh(project)
    return project


async def get_by_id(db: AsyncSession, tenant_id: str, project_id: str) -> Project:
    stmt = select(Project).where(Project.tenant_id == tenant_id, Project.id == project_id)
    project = (await db.execute(stmt)).scalar_one_or_none()
    if project is None:
        raise NotFoundError("Project", project_id)
    return project


async def list_all(
    db: AsyncSession, tenant_id: str, offset: int = 0, limit: int = 50,
) -> tuple[list[Project], int]:
    base = select(Project).where(Project.tenant_id == tenant_id)
    total = (await db.execute(
        select(func.count()).select_from(base.subquery())
    )).scalar() or 0
    stmt = base.order_by(Project.created_at.desc()).offset(offset).limit(limit)
    rows = (await db.execute(stmt)).scalars().all()
    return list(rows), total


async def update(
    db: AsyncSession, tenant_id: str, project_id: str, data: ProjectUpdate,
) -> Project:
    project = await get_by_id(db, tenant_id, project_id)
    for field, value in data.model_dump(exclude_unset=True).items():
        setattr(project, field, value)
    await db.commit()
    await db.refresh(project)   # updated_at has an onupdate: expired by the UPDATE
    return project
```

A module of functions: callers write
`from app.services import project as project_service`. No `fastapi` import. No
status code. `tenant_id` is a parameter, never read from a global or a context
var. An external client is reached through `core/{client}.py`, never instantiated
inline: otherwise no test can isolate it.

A process with several steps (a pipeline, a worker, an export) is a package:

```
services/{name}/
├── __init__.py
├── pipeline.py      # orchestrates, times each step, owns the status machine
├── step_one.py
└── step_two.py
```

The orchestrator owns error handling: it writes a terminal state on every error
path, and never lets an exception escape without one. A job that dies leaving
`processing` forever is the classic failure of this shape.

## Database (`core/database.py`, `models/base.py`)

```python
# app/core/database.py
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)

from app.core.config import settings


def create_session_factory(engine: AsyncEngine) -> async_sessionmaker[AsyncSession]:
    """The one way a session is built, in the app and in the tests."""
    return async_sessionmaker(engine, expire_on_commit=False)


engine = create_async_engine(settings.database_url.get_secret_value())
async_session = create_session_factory(engine)
```

Without `expire_on_commit=False`, a commit expires every loaded row, and the
next attribute read raises `MissingGreenlet` under asyncio. Two cases it does
not cover:

- a column with an `onupdate` SQL expression is expired after an UPDATE:
  `await db.refresh(row)` before reading it
- `rollback()` expires every loaded row whatever the option: keep the ids you
  need in local variables and read the row again

```python
# app/models/base.py
import uuid
from datetime import datetime

from sqlalchemy import DateTime, ForeignKey, String, func
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class Base(DeclarativeBase):
    pass


def uuid4_str() -> str:
    return str(uuid.uuid4())


class TenantMixin:
    tenant_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("tenants.id", ondelete="RESTRICT"), index=True,
    )


class TimestampMixin:
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), default=func.now())
    updated_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), onupdate=func.now(),
    )
```

`Base` is imported from `app.models.base`, everywhere.

Every package under `app/` and `tests/` has an `__init__.py`: without them mypy
and pytest fail on two modules of the same name. `app/models/__init__.py` imports
every model, or the first insert raises `NoReferencedTableError`, and Alembic,
which only sees imported models, generates an empty revision.

## Model (`models/`)

```python
# app/models/project.py
from sqlalchemy import Index, String
from sqlalchemy.orm import Mapped, mapped_column

from app.models.base import Base, TenantMixin, TimestampMixin, uuid4_str


class Project(Base, TenantMixin, TimestampMixin):
    __tablename__ = "projects"
    __table_args__ = (
        Index("ix_projects_tenant_status", "tenant_id", "status"),
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=uuid4_str)
    name: Mapped[str] = mapped_column(String(255))
    phase: Mapped[str | None] = mapped_column(String(10))
    status: Mapped[str] = mapped_column(String(20), default="active")
```

- Both mixins on every business entity. The index `TenantMixin` puts on
  `tenant_id` does not cover a filtered list: add the composite index
  `(tenant_id, <filtered column>)`.
- `String(N)` with a length, never bare `String`, keys included: `String(36)` for a UUID.
- `ondelete` on every foreign key. `RESTRICT` on the tenant: its files and vectors are
  not in the database, so a service deletes them first and the row last. `CASCADE` from
  a parent to the rows that mean nothing without it, whose key then leads an index: the
  delete looks them up by that key alone, and `(tenant_id, project_id)` does not serve it.
- A cascade removes rows only. A parent of rows whose files or vectors live outside the
  database (a project and its documents) needs a delete service that removes those first,
  document by document (`patterns/file-upload.md`, "Deleting"), then the parent.
  Through the cascade alone, they stay, with no row left to find them by.
- `back_populates`, never `backref`: both sides are declared and typed.

## Schema (`schemas/`)

```python
# app/schemas/project.py
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field, field_validator


class ProjectCreate(BaseModel):
    name: str = Field(min_length=1, max_length=255)
    phase: str | None = Field(None, pattern="^(draft|active|archived)$")


class ProjectUpdate(BaseModel):
    """Partial update — every field optional, `exclude_unset` on apply."""
    name: str | None = Field(None, min_length=1, max_length=255)
    phase: str | None = Field(None, pattern="^(draft|active|archived)$")

    @field_validator("name")
    @classmethod
    def required_column_is_not_null(cls, v: str | None) -> str | None:
        """Omitted is fine; an explicit null would reach a NOT NULL column."""
        if v is None:
            raise ValueError("cannot be null")
        return v


class ProjectResponse(BaseModel):
    id: str
    name: str
    phase: str | None
    status: str
    created_at: datetime

    model_config = ConfigDict(from_attributes=True)
```

`from_attributes=True` is what lets a route return an ORM object directly.
Without it FastAPI raises at serialization time, not at import time — so it is a
runtime bug, not a typecheck one.

## Dependencies (`api/deps.py`)

`get_db`, `DbSession`, `get_current_user`, `CurrentUser`, `get_admin_user` and
`AdminUser` are defined once, in `patterns/fastapi-auth.md`. Dependencies *are*
the HTTP layer.

`get_current_user` returns the **`User` ORM row**, everywhere, and routes read
`current_user.tenant_id` off it. One extra query per request buys a role and an
`is_active` read from the database rather than from a claim frozen at login.

## Business exceptions (`core/exceptions.py`)

```python
# app/core/exceptions.py
class AppException(Exception):
    def __init__(self, message: str, code: str) -> None:
        self.message = message
        self.code = code


class NotFoundError(AppException):
    def __init__(self, entity: str, entity_id: str) -> None:
        super().__init__(f"{entity} {entity_id} not found", "NOT_FOUND")


class ForbiddenError(AppException):
    def __init__(self, message: str = "Access denied") -> None:
        super().__init__(message, "FORBIDDEN")


class UnauthorizedError(AppException):
    def __init__(self, message: str = "Not authenticated") -> None:
        super().__init__(message, "UNAUTHORIZED")


class ConflictError(AppException):
    def __init__(self, message: str) -> None:
        super().__init__(message, "CONFLICT")


class InvalidInputError(AppException):
    """Input a schema cannot reject on its own: a magic-byte mismatch, a size
    counted while streaming, a business rule on an otherwise valid payload."""

    def __init__(self, message: str) -> None:
        super().__init__(message, "INVALID_INPUT")


class RateLimitedError(AppException):
    def __init__(self, message: str = "Too many attempts, retry later") -> None:
        super().__init__(message, "RATE_LIMITED")
```

**Not named `ValidationError`, deliberately.** Pydantic exports that name, every
settings and schema test imports it (`patterns/config-settings.md`), and two
classes sharing one name in one codebase means the `except` that catches the
wrong one is invisible in review.

**The map is the contract, and every code in it needs a class — and every class
a code.** A raise whose code the map does not know falls to `.get(code, 500)`:
the service raised a 422 in spirit and the client got a 500, with no error
anywhere to explain it.

```python
# app/main.py
# One global handler, one error shape for the whole API
from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse

from app.core.exceptions import AppException

STATUS_MAP = {
    "NOT_FOUND": 404,
    "FORBIDDEN": 403,
    "UNAUTHORIZED": 401,
    "CONFLICT": 409,
    "INVALID_INPUT": 422,
    "RATE_LIMITED": 429,
}

app = FastAPI()   # the one built with `lifespan=`, patterns/config-settings.md


@app.exception_handler(AppException)
async def app_exception_handler(request: Request, exc: AppException) -> JSONResponse:
    return JSONResponse(
        status_code=STATUS_MAP.get(exc.code, 500),
        content={"error": {"code": exc.code, "message": exc.message}},
    )
```

The frontend parses **one** error shape. Adding a second one in a single route
is how a client ends up with two error branches forever.

## Isolation — the golden rule

```python
# ✅ Always filter by the isolation key
stmt = select(Project).where(
    Project.tenant_id == tenant_id,
    Project.id == project_id,
)

# ✅ Same filter in the vector store payload
hits = await vector_client.search(
    collection_name=COLLECTION,
    query_vector=vector,
    query_filter=Filter(must=[
        FieldCondition(key="tenant_id", match=MatchValue(value=str(tenant_id))),
    ]),
)

# ❌ Cross-tenant leak — reads fine, returns another customer's row
stmt = select(Project).where(Project.id == project_id)
```

`db.get(Model, id)` bypasses the WHERE clause by construction. In a multi-tenant
service, treat every `db.get` on a business entity as a finding unless the
tenant is re-checked right after.

## Pagination

`list_all` in the service above is the shape: count the filtered query, then
order, offset and limit it. A `list_*` without `.limit()` is an outage waiting
for the table to grow.

## Background work

```python
doc = await document_service.upload(db, current_user.tenant_id, project_id, file)
background.add_task(run_ingestion, doc.id, current_user.tenant_id)
```

The whole route is in `patterns/file-upload.md`.

`BackgroundTasks` runs **in the same process, after the response**. It dies with
the worker and it does not retry. Fine for a best-effort job; not fine for
anything a user pays for — that wants a real queue. Say which one you chose in
the plan, not in a comment.

The task must open **its own** session: it must not share the request's or hold
its connection. (From FastAPI 0.118 that session is still open while the task
runs; before, it was closed.) Which is why it takes **ids, not objects** —
`run_ingestion(document_id, tenant_id)`, never `run_ingestion(db, document, …)`.
A `Document` handed across that boundary may be stale;
`patterns/rag-ingestion.md` shows the orchestrator opening its own session and
re-loading the row.

## Registration

```python
# api/router.py
api_router = APIRouter(prefix="/api")
api_router.include_router(project_router)

# main.py
app.include_router(api_router)
```

A route file nobody includes is dead code that typechecks, passes lint, and
returns 404 in production.
