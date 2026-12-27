# Endpoint Template — FastAPI

Full CRUD scaffold. Replace `Feature` / `feature` / `features` throughout.
Layer rules: `.claude/rules/07-backend.md`.

## Files generated

```
app/
├── models/{name}.py        # SQLAlchemy model
├── schemas/{name}.py       # Pydantic request/response
├── services/{name}.py      # Business logic
└── api/{name}.py           # FastAPI router
tests/
├── api/test_{name}.py
└── services/test_{name}.py
alembic/versions/…          # generated, then read
```

## Write order

Each step reads the previous one:

1. `models/{name}.py`, and its import in `models/__init__.py`
2. `schemas/{name}.py`
3. `tests/services/test_{name}.py`, seen failing: `app/services/` is test-first,
   then frozen (`.claude/rules/07-backend.md`)
4. `services/{name}.py`, just enough to pass
5. `api/{name}.py`, and its registration in `api/router.py`
6. `alembic revision --autogenerate -m "add {name} table"`, then read the file and
   correct it (`/database:migration`, "What autogenerate gets wrong"); `alembic upgrade head`, then
   `alembic downgrade -1`, both work
7. `tests/api/test_{name}.py`

---

## `models/{name}.py`

```python
# app/models/feature.py
from typing import TYPE_CHECKING

from sqlalchemy import ForeignKey, Index, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, TenantMixin, TimestampMixin, uuid4_str

if TYPE_CHECKING:
    from app.models.project import Project


class Feature(Base, TenantMixin, TimestampMixin):
    __tablename__ = "features"
    __table_args__ = (
        Index("ix_features_tenant_project", "tenant_id", "project_id"),
        Index("ix_features_project", "project_id"),     # deleting a project looks here
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=uuid4_str)
    name: Mapped[str] = mapped_column(String(255))
    description: Mapped[str | None] = mapped_column(String(1000))
    status: Mapped[str] = mapped_column(String(20), default="active")
    project_id: Mapped[str] = mapped_column(
        String(36), ForeignKey("projects.id", ondelete="CASCADE"),
    )

    project: Mapped["Project"] = relationship(back_populates="features")
```

The other side goes in the parent's model, `models/project.py`:

```python
# app/models/project.py
from typing import TYPE_CHECKING

from sqlalchemy import Index, String
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.models.base import Base, TenantMixin, TimestampMixin, uuid4_str

if TYPE_CHECKING:
    from app.models.feature import Feature


class Project(Base, TenantMixin, TimestampMixin):
    __tablename__ = "projects"
    __table_args__ = (
        Index("ix_projects_tenant_status", "tenant_id", "status"),
    )

    id: Mapped[str] = mapped_column(String(36), primary_key=True, default=uuid4_str)
    name: Mapped[str] = mapped_column(String(255))
    phase: Mapped[str | None] = mapped_column(String(10))
    status: Mapped[str] = mapped_column(String(20), default="active")

    features: Mapped[list["Feature"]] = relationship(
        back_populates="project",
        cascade="all, delete-orphan",     # features already loaded are deleted, not nulled
        passive_deletes=True,             # the others are left to the database
    )
```

---

## `schemas/{name}.py`

```python
# app/schemas/feature.py
from datetime import datetime

from pydantic import BaseModel, ConfigDict, Field, field_validator


class FeatureCreate(BaseModel):
    name: str = Field(min_length=1, max_length=255)
    description: str | None = Field(None, max_length=1000)
    project_id: str


class FeatureUpdate(BaseModel):
    """Partial: every field optional, applied with exclude_unset."""

    name: str | None = Field(None, min_length=1, max_length=255)
    description: str | None = Field(None, max_length=1000)
    status: str | None = Field(None, pattern="^(active|archived)$")

    # NOT NULL columns only: `description` may be cleared with a null
    @field_validator("name", "status")
    @classmethod
    def required_column_is_not_null(cls, v: str | None) -> str | None:
        """Omitted is fine; an explicit null would reach a NOT NULL column."""
        if v is None:
            raise ValueError("cannot be null")
        return v


class FeatureResponse(BaseModel):
    id: str
    name: str
    description: str | None
    status: str
    project_id: str
    created_at: datetime
    updated_at: datetime | None

    model_config = ConfigDict(from_attributes=True)


class FeatureListResponse(BaseModel):
    items: list[FeatureResponse]
    total: int
```

---

## `services/{name}.py`

```python
# app/services/feature.py
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import NotFoundError
from app.models.feature import Feature
from app.schemas.feature import FeatureCreate, FeatureUpdate
from app.services import project as project_service


class FeatureService:
    """Feature business logic. No HTTP concepts."""

    async def create(
        self, db: AsyncSession, tenant_id: str, data: FeatureCreate,
    ) -> Feature:
        # The parent must be the caller's: 404 before anything is written
        await project_service.get_by_id(db, tenant_id, data.project_id)
        feature = Feature(
            tenant_id=tenant_id,
            name=data.name,
            description=data.description,
            project_id=data.project_id,
        )
        db.add(feature)
        await db.commit()
        await db.refresh(feature)
        return feature

    async def get_by_id(
        self, db: AsyncSession, tenant_id: str, feature_id: str,
    ) -> Feature:
        stmt = select(Feature).where(
            Feature.tenant_id == tenant_id,
            Feature.id == feature_id,
        )
        feature = (await db.execute(stmt)).scalar_one_or_none()
        if feature is None:
            raise NotFoundError("Feature", feature_id)
        return feature

    async def list_all(
        self,
        db: AsyncSession,
        tenant_id: str,
        project_id: str | None = None,
        offset: int = 0,
        limit: int = 50,
    ) -> tuple[list[Feature], int]:
        base = select(Feature).where(Feature.tenant_id == tenant_id)
        if project_id:
            base = base.where(Feature.project_id == project_id)

        total = (await db.execute(
            select(func.count()).select_from(base.subquery())
        )).scalar() or 0

        stmt = base.order_by(Feature.created_at.desc()).offset(offset).limit(limit)
        rows = (await db.execute(stmt)).scalars().all()
        return list(rows), total

    async def update(
        self, db: AsyncSession, tenant_id: str, feature_id: str, data: FeatureUpdate,
    ) -> Feature:
        feature = await self.get_by_id(db, tenant_id, feature_id)
        for field, value in data.model_dump(exclude_unset=True).items():
            setattr(feature, field, value)
        await db.commit()
        await db.refresh(feature)   # updated_at has an onupdate: expired by the UPDATE
        return feature

    async def delete(
        self, db: AsyncSession, tenant_id: str, feature_id: str,
    ) -> None:
        feature = await self.get_by_id(db, tenant_id, feature_id)
        await db.delete(feature)
        await db.commit()


feature_service = FeatureService()
```

`update` and `delete` go through `get_by_id`, so the tenant check happens once
and cannot be forgotten in a branch. `create` checks the parent the same way: a
`project_id` from the body is a claim, not a permission
(`patterns/fastapi-architecture.md` shows `project_service.get_by_id`).

---

## `api/{name}.py`

```python
# app/api/feature.py
from fastapi import APIRouter, Query

from app.api.deps import CurrentUser, DbSession
from app.models.feature import Feature
from app.schemas.feature import (
    FeatureCreate,
    FeatureListResponse,
    FeatureResponse,
    FeatureUpdate,
)
from app.services.feature import feature_service

router = APIRouter(prefix="/features", tags=["features"])


@router.post("", response_model=FeatureResponse, status_code=201)
async def create_feature(
    data: FeatureCreate, db: DbSession, current_user: CurrentUser,
) -> Feature:
    return await feature_service.create(db, current_user.tenant_id, data)


@router.get("", response_model=FeatureListResponse)
async def list_features(
    db: DbSession,
    current_user: CurrentUser,
    project_id: str | None = Query(None),
    offset: int = Query(0, ge=0),
    limit: int = Query(50, ge=1, le=100),
) -> FeatureListResponse:
    items, total = await feature_service.list_all(
        db, current_user.tenant_id, project_id, offset, limit,
    )
    return FeatureListResponse(
        items=[FeatureResponse.model_validate(item) for item in items], total=total,
    )


@router.get("/{feature_id}", response_model=FeatureResponse)
async def get_feature(
    feature_id: str, db: DbSession, current_user: CurrentUser,
) -> Feature:
    return await feature_service.get_by_id(db, current_user.tenant_id, feature_id)


@router.patch("/{feature_id}", response_model=FeatureResponse)
async def update_feature(
    feature_id: str,
    data: FeatureUpdate,
    db: DbSession,
    current_user: CurrentUser,
) -> Feature:
    return await feature_service.update(db, current_user.tenant_id, feature_id, data)


@router.delete("/{feature_id}", status_code=204)
async def delete_feature(
    feature_id: str, db: DbSession, current_user: CurrentUser,
) -> None:
    await feature_service.delete(db, current_user.tenant_id, feature_id)
```

---

## Registration — `api/router.py`

```python
from app.api.feature import router as feature_router

api_router.include_router(feature_router)
```

---

## Tests

```python
# tests/services/test_feature.py
import pytest
from sqlalchemy import func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.exceptions import NotFoundError
from app.models.feature import Feature
from app.models.tenant import Tenant
from app.schemas.feature import FeatureCreate
from app.schemas.project import ProjectCreate
from app.services import project as project_service
from app.services.feature import feature_service


async def test_b1_create_under_own_project(db: AsyncSession, tenant: Tenant) -> None:
    project = await project_service.create(db, tenant.id, ProjectCreate(name="Mine"))

    feature = await feature_service.create(
        db, tenant.id, FeatureCreate(name="F", project_id=project.id),
    )

    assert feature.project_id == project.id


async def test_b2_create_refuses_another_tenants_project(
    db: AsyncSession, tenant: Tenant,
) -> None:
    project = await project_service.create(db, tenant.id, ProjectCreate(name="Theirs"))
    caller = "other-tenant"

    with pytest.raises(NotFoundError):
        await feature_service.create(db, caller, FeatureCreate(name="F", project_id=project.id))

    assert await db.scalar(select(func.count()).select_from(Feature)) == 0


async def test_b3_get_by_id_rejects_other_tenant(db: AsyncSession, tenant: Tenant) -> None:
    project = await project_service.create(db, tenant.id, ProjectCreate(name="Mine"))
    feature = await feature_service.create(
        db, tenant.id, FeatureCreate(name="F", project_id=project.id),
    )

    with pytest.raises(NotFoundError):
        await feature_service.get_by_id(db, "other-tenant", feature.id)
```

```python
# tests/api/test_feature.py
from httpx import AsyncClient
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.tenant import Tenant
from app.models.user import User
from app.schemas.project import ProjectCreate
from app.services import project as project_service


async def _new_feature(client: AsyncClient, db: AsyncSession, tenant_id: str) -> str:
    project = await project_service.create(db, tenant_id, ProjectCreate(name="P"))
    response = await client.post(
        "/api/features", json={"name": "F", "description": "d", "project_id": project.id},
    )
    assert response.status_code == 201
    return str(response.json()["id"])


async def test_create_under_another_tenants_project_is_404(
    client: AsyncClient, db: AsyncSession,
) -> None:
    db.add(Tenant(id="other-tenant", name="Other", plan="pro"))
    await db.commit()
    project = await project_service.create(db, "other-tenant", ProjectCreate(name="Theirs"))

    response = await client.post("/api/features", json={"name": "F", "project_id": project.id})

    assert response.status_code == 404


async def test_patch_null_name_is_422(
    client: AsyncClient, db: AsyncSession, user: User,
) -> None:
    feature_id = await _new_feature(client, db, user.tenant_id)

    response = await client.patch(f"/api/features/{feature_id}", json={"name": None})

    assert response.status_code == 422


async def test_patch_null_description_clears_it(
    client: AsyncClient, db: AsyncSession, user: User,
) -> None:
    feature_id = await _new_feature(client, db, user.tenant_id)

    response = await client.patch(f"/api/features/{feature_id}", json={"description": None})

    assert response.status_code == 200
    assert response.json()["description"] is None
```

---

## Verbs

| Action | Method | Route            | Status |
| ------ | ------ | ---------------- | ------ |
| Create | POST   | `/features`      | 201    |
| List   | GET    | `/features`      | 200    |
| Get    | GET    | `/features/{id}` | 200    |
| Update | PATCH  | `/features/{id}` | 200    |
| Delete | DELETE | `/features/{id}` | 204    |

---

## Checklist

- [ ] Model: `TenantMixin` + `TimestampMixin`, composite index, explicit `String(N)`
- [ ] Schemas: Create, Update (partial), Response (`from_attributes`), ListResponse
- [ ] Service: every query filtered by `tenant_id`, `NotFoundError` not `HTTPException`
- [ ] Service: the parent id from the body is read under the tenant before the insert
- [ ] Update schema: an explicit null refused on every NOT NULL column
- [ ] Endpoints: `CurrentUser` (`Depends(get_current_user)`) on all five, no logic in the body
- [ ] Router registered in `api/router.py`
- [ ] Migration generated **and read** before applying
- [ ] Tests: happy path, 422, 404, cross-tenant isolation
- [ ] `python -m pytest` green, `ruff check .` clean
