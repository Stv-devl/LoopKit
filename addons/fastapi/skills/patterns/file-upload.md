# File upload & storage — Patterns

Accepting a file, putting it somewhere, giving it back, and deleting all of it.
Every step has one trap and they are all cheap to avoid.

## The routes

```python
# app/api/document.py
from fastapi import APIRouter, BackgroundTasks, UploadFile
from fastapi.responses import FileResponse

from app.api.deps import CurrentUser, DbSession
from app.models.document import Document
from app.schemas.document import DocumentRead
from app.services import document as document_service
from app.services.document import MAX_FILE_SIZE
from app.services.ingestion.pipeline import run_ingestion

router = APIRouter(tags=["documents"])


@router.post(
    "/projects/{project_id}/documents", response_model=DocumentRead, status_code=202,
    max_body_size=MAX_FILE_SIZE + 1024 * 1024,   # this route only ("Body limit" below)
)
async def upload_document(
    project_id: str,
    file: UploadFile,
    background: BackgroundTasks,
    db: DbSession,
    user: CurrentUser,
) -> Document:
    doc = await document_service.upload(db, user.tenant_id, project_id, file)
    background.add_task(run_ingestion, doc.id, user.tenant_id)
    return doc


@router.get("/documents/{document_id}/download")
async def download(document_id: str, db: DbSession, user: CurrentUser) -> FileResponse:
    doc = await document_service.get(db, user.tenant_id, document_id)  # ← the check
    return FileResponse(
        path=document_service.storage_path(doc),
        filename=doc.filename,
        media_type="application/octet-stream",
        content_disposition_type="attachment",
    )


@router.delete("/documents/{document_id}", status_code=204)
async def delete_document(document_id: str, db: DbSession, user: CurrentUser) -> None:
    await document_service.delete(db, user.tenant_id, document_id)
```

```python
# app/schemas/document.py
from pydantic import BaseModel, ConfigDict


class DocumentRead(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: str
    project_id: str
    filename: str
    status: str
    size: int | None
```

`202`, not `201`: the row exists, the processing does not. The client polls the
status or listens to a progress stream.

## The service: validation, in this order

```python
# app/services/document.py
import re
from pathlib import Path

from fastapi import UploadFile
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.exceptions import InvalidInputError, NotFoundError
from app.models.document import Document
from app.services import project as project_service
from app.services.ingestion.embedding import delete_document_vectors

MAGIC_BYTES = {".pdf": b"%PDF-", ".docx": b"PK\x03\x04", ".xlsx": b"PK\x03\x04"}
MAX_FILE_SIZE = 50 * 1024 * 1024
CHUNK = 1024 * 1024


def sanitize_filename(raw: str) -> str:
    """Keep a readable name for display — it is never used as a path."""
    return re.sub(r"[^\w\s.\-]", "_", Path(raw).name)[-255:]  # the end holds the extension


def storage_path(document: Document) -> Path:
    """Built from ids you generated, plus the allowlisted extension."""
    ext = Path(document.filename).suffix.lower()
    return settings.upload_dir / document.project_id / f"{document.id}{ext}"


def assert_magic_bytes(path: Path, ext: str) -> None:
    with path.open("rb") as handle:
        if not handle.read(8).startswith(MAGIC_BYTES[ext]):
            raise InvalidInputError(f"File content does not match {ext}")


async def upload(
    db: AsyncSession, tenant_id: str, project_id: str, file: UploadFile,
) -> Document:
    # 1. Parent belongs to the caller — before touching the filesystem
    await project_service.get_by_id(db, tenant_id, project_id)

    # 2. Extension against an allowlist
    display_name = sanitize_filename(file.filename or "unknown")
    ext = Path(display_name).suffix.lower()
    if ext not in MAGIC_BYTES:
        raise InvalidInputError(f"Format not allowed: {ext}")

    # 3. Row first, so the file has an id to be named after. It carries the
    #    tenant: every later read and the ingestion filter on it
    doc = Document(
        tenant_id=tenant_id, project_id=project_id,
        filename=display_name, status="processing",
    )
    db.add(doc)
    await db.commit()
    await db.refresh(doc)

    # 4. Stream to disk under a generated name, counting as we go
    target = storage_path(doc)
    target.parent.mkdir(parents=True, exist_ok=True)
    written = 0
    try:
        with target.open("wb") as out:
            while chunk := await file.read(CHUNK):
                written += len(chunk)
                if written > MAX_FILE_SIZE:
                    raise InvalidInputError(f"File too large (max {MAX_FILE_SIZE} bytes)")
                out.write(chunk)
        assert_magic_bytes(target, ext)      # 5. the header must match the extension
    except Exception:
        target.unlink(missing_ok=True)       # 6. no orphan file, ever
        await db.delete(doc)
        await db.commit()
        raise

    doc.size = written
    await db.commit()
    await db.refresh(doc)
    await db.commit()  # returns the connection: the request's session stays open
    return doc


async def get(db: AsyncSession, tenant_id: str, document_id: str) -> Document:
    stmt = select(Document).where(
        Document.tenant_id == tenant_id, Document.id == document_id,
    )
    doc = (await db.execute(stmt)).scalar_one_or_none()
    if doc is None:
        raise NotFoundError("Document", document_id)
    return doc


async def delete(db: AsyncSession, tenant_id: str, document_id: str) -> None:
    doc = await get(db, tenant_id, document_id)          # tenant-checked read
    await delete_document_vectors(tenant_id, doc.id)     # 1. vector store
    storage_path(doc).unlink(missing_ok=True)            # 2. disk
    await db.delete(doc)                                 # 3. row
    await db.commit()
```

`InvalidInputError` comes from `core/exceptions.py` and the global handler maps
its code to **422** — that is what makes the tests at the bottom of this file
assert 422 rather than 500. A code the map does not know is a 500, silently:
`patterns/fastapi-architecture.md`, "Business exceptions".

### `await file.read()` with no argument is the bug to avoid

It loads the whole upload into memory **before** any size check can run. Ten
concurrent 2 GB uploads is 20 GB of RSS and an OOM kill — the size limit that
comes after is decoration. Read in chunks, count as you go, stop at the ceiling.

### Body limit

`MAX_FILE_SIZE` protects the storage only: the whole body is received, and written to
a temporary file, before the route and its authentication run. The limit on the body
is another one, `max_body_size`. Keep it small on the app (1 MB where it is built,
`patterns/config-settings.md`): an app-wide limit sized for uploads lets every JSON
route buffer that much. The upload route sets its own, and the route's value wins over
the app's.

Past the limit the client gets a 413 while the body is still arriving, chunked or not.
The extra megabyte on the route is for the multipart envelope. Run on FastAPI 0.168.5;
an older version (seen on 0.128) takes the app's parameter and ignores it without a
word: check with an oversized upload, and cap the body at the reverse proxy in any case.

`content-length` is not a substitute either: it is client-supplied, and chunked
encoding omits it. It is a cheap early rejection, not the limit.

### The extension is a claim, and so is the content type

`file.content_type` comes from the client. Check the first bytes against the
format the extension promises:

| Format | Magic bytes |
| ------ | ----------- |
| PDF | `%PDF-` |
| DOCX / XLSX (zip) | `PK\x03\x04` |
| PNG | `\x89PNG\r\n\x1a\n` |
| JPEG | `\xff\xd8\xff` |

A `.pdf` that is really a zip bomb or an HTML page with a script is how a
document viewer becomes stored XSS.

For a DOCX or an XLSX the magic bytes only say "this is a zip", not how far it expands:
the expanded size is checked in the parse worker, `patterns/rag-ingestion.md`,
"A small file can expand to gigabytes".

### The client's filename never becomes a path

`Path(raw).name` strips `../../etc/`, and the disk name is
`{uuid}{ext}` anyway. Two independent barriers, because this one is worth two:
the sanitized name is stored in the database for display, the generated name is
what exists on disk.

## Layout

```
uploads/
└── {project_id}/
    └── {document_id}{ext}
```

Path derived from ids you generated, never from user input. Never a flat
directory: a few hundred thousand entries and every `ls`, every backup and every
`readdir` slows to a crawl.

`UPLOAD_DIR` is configuration, not a constant next to the code — a container
loses it on restart unless it is a mounted volume. Say which one it is in
`.claude/rules/07-backend.md`.

Object storage (S3, MinIO) changes only the write and the read: everything
above — validation order, generated names, the DB row as the source of truth —
stays identical. Prefer it as soon as there is more than one instance, because
the local disk stops being shared.

## Serving it back

- The tenant check happens on the **database row**, before any path is built
- No endpoint ever takes a path or a filename as a parameter — only an id
- `attachment` + `application/octet-stream` for anything not rendered inline; an
  inline `text/html` served from your domain runs with your cookies
- For object storage, hand out a short-lived presigned URL instead of proxying
  the bytes through the API

## Deleting

Deleting a document is three deletions, and they are not in one transaction.
Order matters: derived data first, the row last. If step 1 or 2 fails, the row
is still there and the delete can be retried. Delete the row first and the file
becomes an orphan nobody can name.

The SQL chunks go with the row, through the cascade of `Chunk.document_id`
(`patterns/rag-ingestion.md`).

An ingestion that succeeds while its document is being deleted can write vectors
after step 1: the reconciliation script below finds them, as points with no row.

Orphans accumulate anyway — a crash between two steps, a failed upload, a
restored backup. Ship a reconciliation script (`scripts/`) that lists files with
no row, rows with no file, and points with no row, and run it on a schedule.
`/backend:rag-audit` looks at exactly those three numbers.

## Quotas

Per-tenant storage is not enforced by anything unless you write it: sum `size`
for the tenant, compare to the plan's ceiling, reject with `413` before writing.
Without it, one account fills the disk for everyone.

## Testing

```python
async def test_upload_rejects_bad_extension(client: AsyncClient) -> None:
    response = await client.post(url, files={"file": ("x.exe", b"MZ", "application/exe")})
    assert response.status_code == 422


async def test_upload_rejects_oversized_file(client: AsyncClient) -> None:
    payload = b"%PDF-" + b"0" * (MAX_FILE_SIZE + 1)
    assert (await client.post(url, files={"file": ("big.pdf", payload)})).status_code == 422


async def test_upload_rejects_content_type_mismatch(client: AsyncClient) -> None:
    assert (await client.post(url, files={"file": ("x.pdf", b"<html>")})).status_code == 422


async def test_traversal_filename_is_not_a_path(
    client: AsyncClient, tmp_path, monkeypatch: pytest.MonkeyPatch,
) -> None:
    async def skip_ingestion(document_id: str, tenant_id: str) -> None:
        """An accepted upload starts an ingestion: not what this test is about."""

    monkeypatch.setattr("app.api.document.run_ingestion", skip_ingestion)

    await client.post(url, files={"file": ("../../evil.pdf", b"%PDF-")})
    assert not (tmp_path.parent / "evil.pdf").exists()
```

```python
# tests/api/test_document.py
from pathlib import Path
from unittest.mock import AsyncMock

import pytest
from httpx import AsyncClient
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.models.chunk import Chunk
from app.models.document import Document
from app.models.user import User
from app.schemas.project import ProjectCreate
from app.services import project as project_service
from app.services.document import storage_path


async def test_delete_removes_file_and_vectors(
    client: AsyncClient,
    db: AsyncSession,
    user: User,
    tmp_path: Path,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    store = AsyncMock()
    monkeypatch.setattr("app.services.ingestion.embedding.vector_client", store)
    monkeypatch.setattr(settings, "upload_dir", tmp_path)
    project = await project_service.create(db, user.tenant_id, ProjectCreate(name="P"))
    document = Document(
        tenant_id=user.tenant_id, project_id=project.id,
        filename="a.pdf", status="ready",
    )
    db.add(document)
    await db.commit()
    db.add(Chunk(
        document_id=document.id, vector_point_id="point-1", text="t", page=1, position=0,
    ))
    await db.commit()
    file = storage_path(document)
    file.parent.mkdir(parents=True)
    file.write_bytes(b"%PDF-")

    response = await client.delete(f"/api/documents/{document.id}")

    assert response.status_code == 204
    assert not file.exists()
    assert (await db.execute(select(Document))).first() is None
    assert (await db.execute(select(Chunk))).first() is None
    store.delete.assert_awaited_once()     # the store is not run here: no other trace
    must = store.delete.await_args.kwargs["points_selector"].filter.must
    assert {c.key: c.match.value for c in must} == {
        "tenant_id": user.tenant_id, "document_id": document.id,
    }
```

Point `UPLOAD_DIR` at `tmp_path` in the fixture — a test suite that writes into
the real upload directory leaves you cleaning up by hand.
