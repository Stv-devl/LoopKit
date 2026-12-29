# RAG — Ingestion pipeline

Turning a user's file into retrievable chunks. One orchestrator, one file per
step, and a status the UI can read at any moment.

```
services/ingestion/
├── pipeline.py        # orchestrates, times, and owns the status machine
├── parse_pool.py      # runs file parsing in separate, memory-limited processes
├── archive_guard.py   # refuses a DOCX / XLSX that expands too far
├── extraction.py      # PDF / DOCX / XLSX → pages of text
├── cleaning.py        # strip headers, footers, table-of-contents pages
├── classification.py  # LLM → {type, category, …} used to pick the strategy
├── chunking.py        # pages → chunks + metadata
└── embedding.py       # chunks → vectors → vector store
```

## Where a change lands

Read the pipeline end to end before touching one step: the payload written at
index time constrains every filter available at query time. Then change the one
step that owns the request.

| Ask | Lands in |
| --- | -------- |
| New file format, OCR, cleaning | `extraction.py` / `cleaning.py` |
| Different splitting for a document type | `chunking.py` |
| Different embedding model, batching, retries | `embedding.py` |
| New metadata to filter or cite on | payload **and** the SQL chunk row **and** the search filters |

A change spanning ingestion and retrieval means the payload changed, and existing
points do not gain a field retroactively: backfill or re-ingest. A search
filtering on a field half the corpus lacks silently returns half the corpus.

Every file here is under `app/services/`, test-first and frozen: a step's test is
seen failing before the step is written (`.claude/rules/07-backend.md`).

## Status machine

The document row is the progress bar. Set it before the work, not after.

| Status       | Meaning                                                        |
| ------------ | -------------------------------------------------------------- |
| `processing` | row created or re-ingestion started: no SQL chunk yet          |
| `ready`      | indexed, `chunk_count > 0`; `0` for a type that is not indexed |
| `empty`      | pipeline succeeded but produced **0 chunks**                   |
| `error`      | nothing indexed; `error_message`: no text, or the exception's type |

`error_message` never holds an exception's text: it can quote SQL, a host or the
document itself. The type tells the UI which sentence to show; the full error is in
the log, next to the document id.

`empty` earns its own state: it is not a failure (nothing crashed) and it is not
success (nothing is searchable). Folded into `ready`, it becomes a silent hole
in retrieval that nobody can explain three weeks later.

## Orchestrator

```python
# app/services/ingestion/pipeline.py
import logging
import time
from datetime import UTC, datetime

from sqlalchemy import delete, select

from app.core.database import async_session
from app.models.chunk import Chunk
from app.models.document import Document
from app.services.document import storage_path
from app.services.ingestion.chunking import chunk_document
from app.services.ingestion.classification import NOT_INDEXED_TYPES, classify_document
from app.services.ingestion.embedding import delete_document_vectors, index_chunks
from app.services.ingestion.ocr import ocr_sparse_pages
from app.services.ingestion.parse_pool import read_pages, run_in_parse_pool

logger = logging.getLogger(__name__)


async def run_ingestion(document_id: str, tenant_id: str) -> None:
    """Ingest one document. A failure is recorded, then its vectors are removed.

    Takes **ids, not objects**: a BackgroundTasks callback runs after the
    response, so it must not share the request's `AsyncSession` or hold its
    connection, and a row loaded there may be stale by now.
    """
    try:
        await _ingest(document_id, tenant_id)
    except Exception as exc:
        logger.exception("Ingestion failed for document %s", document_id)
        # Two separate steps: neither one failing stops or undoes the other
        try:
            await mark_failed(document_id, tenant_id, exc)
        except Exception:
            logger.exception("Could not record the failure of document %s", document_id)
        try:
            await delete_document_vectors(tenant_id, document_id)
        except Exception:
            logger.exception("Could not delete the vectors of document %s", document_id)


async def mark_failed(document_id: str, tenant_id: str, error: Exception) -> None:
    """A new session and a new read: the one that failed cannot be trusted."""
    async with async_session() as db:
        stmt = select(Document).where(
            Document.tenant_id == tenant_id, Document.id == document_id,
        )
        document = (await db.execute(stmt)).scalar_one_or_none()
        if document is None:
            logger.warning("Document %s is gone: no status to write", document_id)
            return
        # The vectors go next: SQL chunks of an earlier run would point at nothing
        await db.execute(delete(Chunk).where(Chunk.document_id == document.id))
        document.status, document.chunk_count = "error", 0
        document.error_message = type(error).__name__
        await db.commit()


async def _ingest(document_id: str, tenant_id: str) -> None:
    """Extract → classify → chunk → embed → persist, in its own session."""
    async with async_session() as db:
        document = await db.get(Document, document_id)
        if document is None:
            logger.warning("Document %s not found: nothing to ingest", document_id)
            return
        if document.tenant_id != tenant_id:
            logger.error("Tenant mismatch on document %s: not ingested", document_id)
            return

        started = time.perf_counter()
        file_path = storage_path(document)
        # A re-run killed from here on leaves `processing`, never the last run's `ready`
        document.status, document.chunk_count, document.error_message = "processing", 0, None
        document.updated_at = datetime.now(UTC)  # even if nothing else changed: this run is alive
        await db.execute(delete(Chunk).where(Chunk.document_id == document.id))
        await db.commit()  # returns the connection to the pool while the file is parsed

        # 1. Extract and clean in another process, then OCR only what came out empty
        pages = await run_in_parse_pool(read_pages, file_path)
        if file_path.suffix.lower() == ".pdf":
            pages = await ocr_sparse_pages(file_path, pages)
        full_text = "\n\n".join(p.text for p in pages)

        # 2. Classify — decides the chunking strategy and the routing
        classification = await classify_document(
            full_text, file_path=file_path, nb_pages=len(pages) or 1,
        )
        doc_type = classification["type"]
        document.type = doc_type

        # 2b. Some types are stored but not indexed (pure images, plans…)
        if doc_type in NOT_INDEXED_TYPES:
            document.status = "ready"
            await db.commit()
            return

        if not full_text.strip():
            document.status = "error"
            document.error_message = "No text could be extracted from file"
            await db.commit()
            return

        # 3. Chunk — strategy driven by the classified type
        chunks = await run_in_parse_pool(chunk_document, pages, doc_type)
        if not chunks:
            document.status = "empty"
            document.error_message = "Chunking produced 0 chunks from extracted text"
            await db.commit()
            return

        # 4. Embed + index — returns one point id per chunk, in order
        ingested_at = datetime.now(UTC)
        point_ids = await index_chunks(
            chunks, tenant_id=tenant_id, project_id=document.project_id,
            document_id=document.id, doc_type=doc_type, filename=document.filename,
            ingested_at=ingested_at,
        )

        # 5. Mirror the chunks in SQL, paired with their vector ids
        for chunk, point_id in zip(chunks, point_ids, strict=True):
            db.add(Chunk(document_id=document.id, vector_point_id=point_id,
                         text=chunk.text, page=chunk.page, position=chunk.position))

        document.status = "ready"
        document.chunk_count = len(point_ids)
        document.ingested_at = ingested_at
        await db.commit()

        logger.info(
            "[PIPELINE] %s | %d chunks | total=%.1fs",
            document.filename, len(point_ids), time.perf_counter() - started,
        )
```

Non-negotiables in those functions:

- **Ids in, own session inside.** The caller is
  `background.add_task(run_ingestion, doc.id, tenant_id)` — the same two
  arguments in `patterns/file-upload.md` and `patterns/fastapi-architecture.md`.
  Passing the `Document` object instead ties the task to the request's session
  (still open while the task runs from FastAPI 0.118, closed before it on older
  versions) and hands it a row that may be stale.
- **No connection held while parsing.** The commit after the load returns it to
  the pool; `upload` does the same before the route returns. Otherwise a few
  large files leave no connection for any request, or for `mark_failed`.
- **`Chunk.document_id` is `ForeignKey("documents.id", ondelete="CASCADE")`,
  indexed.** `Chunk` has no `tenant_id`: it is reached through its document.
- **`Document.ingested_at` and `updated_at` are `DateTime(timezone=True)`.** The
  pipeline writes aware dates in both, which Postgres refuses in a naive column.
- **The tenant is re-checked after the load.** `db.get` bypasses every WHERE
  clause by construction; the id arrives from a task queue, so this check is the
  only thing between a mis-queued id and another tenant's file.
- **`strict=True` on the zip.** Chunks and point ids must be the same length; if
  they ever diverge, you want a crash, not chunk N carrying chunk N+1's vector.
- **A failure is written in a new session.** After a failed commit the first one
  is unusable until rolled back, and its rows are expired. A pipeline that dies
  leaving `processing` forever is the single most common RAG bug in production.
- **The vectors go after the status, whatever happened to it.** They are written
  before the SQL commit, so a failed ingestion would otherwise stay searchable.
- **Time every step and log the total.** Ingestion latency is the number that
  gets asked about, and it can only be reconstructed from logs.

### What no `except` can cover

A server killed in the middle of an ingestion writes nothing more: the row stays
`processing`. List them: `status = 'processing'` and
`coalesce(updated_at, created_at)` older than your longest ingestion (`Document`
has `TimestampMixin`; `updated_at` is null until the first UPDATE). Add the
`error` rows whose vector cleanup was logged as failed. A row with a null `size`
is an upload cut before its file was complete: delete it, do not re-run it. For
each other one, call `delete_document_vectors(tenant_id, document_id)` first,
then `run_ingestion(document_id, tenant_id)`.

A server killed outright (`SIGKILL`, out of memory) can also leave its parse
workers running: stop the whole process group or container, not the server alone.

## Parsing runs in separate processes

Parsing and chunking are CPU work: called in the pipeline, they stop every other
request until the file is read. A thread is not an option, PyMuPDF does not
support them.

```python
# app/services/ingestion/parse_pool.py
import asyncio
import logging
import multiprocessing
import sys
from collections.abc import Callable
from concurrent.futures import ProcessPoolExecutor
from concurrent.futures.process import BrokenProcessPool
from pathlib import Path

from app.services.ingestion.archive_guard import assert_archive_size
from app.services.ingestion.cleaning import clean_pages
from app.services.ingestion.extraction import Page, extract

logger = logging.getLogger(__name__)

POOL_WORKERS = 2
PARSE_TIMEOUT_SECONDS = 120.0
WORKER_MEMORY_BYTES = 2 * 1024**3
MAX_EXTRACTED_CHARS = 10_000_000

_slots = asyncio.Semaphore(POOL_WORKERS)
_idle: list[ProcessPoolExecutor] = []
_live: set[ProcessPoolExecutor] = set()     # idle and busy: what a shutdown kills


class ExtractedTextTooLargeError(Exception):
    """The document holds more text than the API process may receive."""


def read_pages(path: Path) -> list[Page]:
    """Check, extract and clean in one trip to the pool."""
    assert_archive_size(path)
    return _within_text_limit(clean_pages(extract(path).pages))


def _within_text_limit(pages: list[Page]) -> list[Page]:
    """Counted in the worker: refused text never reaches the API process."""
    if sum(len(page.text) for page in pages) > MAX_EXTRACTED_CHARS:
        raise ExtractedTextTooLargeError("Extracted text past the limit")
    return pages


def _limit_memory() -> None:
    """Runs in the worker. Linux only: elsewhere the container's limit is the guard."""
    if sys.platform != "linux":
        logger.warning("Parse worker started without a memory limit on %s", sys.platform)
        return
    import resource

    _, hard = resource.getrlimit(resource.RLIMIT_AS)
    limit = WORKER_MEMORY_BYTES
    if hard != resource.RLIM_INFINITY:
        limit = min(limit, hard)
    resource.setrlimit(resource.RLIMIT_AS, (limit, hard))


async def run_in_parse_pool[*Ts, R](func: Callable[[*Ts], R], *args: *Ts) -> R:
    """Run a module-level function in a worker; arguments and result are pickled."""
    async with _slots:  # the wait for a free worker stays outside the timeout
        worker, future = _submit(func, *args)
        try:
            result = await asyncio.wait_for(future, PARSE_TIMEOUT_SECONDS)
        except TimeoutError as exc:
            _kill(worker)
            raise TimeoutError(f"Parsing took more than {PARSE_TIMEOUT_SECONDS:.0f} s") from exc
        except BaseException:   # whatever it is: a library out of memory raises its own type
            _kill(worker)
            raise
        _release(worker)
        return result


def shutdown_parse_pool() -> None:
    for worker in list(_live):
        _kill(worker)
    _idle.clear()


def _submit[*Ts, R](
    func: Callable[[*Ts], R], *args: *Ts,
) -> tuple[ProcessPoolExecutor, asyncio.Future[R]]:
    loop = asyncio.get_running_loop()
    while _idle:
        worker = _idle.pop()
        try:
            return worker, loop.run_in_executor(worker, func, *args)
        except BrokenProcessPool:   # it died while idle: try the next one
            _kill(worker)
    worker = ProcessPoolExecutor(
        max_workers=1, mp_context=multiprocessing.get_context("spawn"),
        initializer=_limit_memory,
    )
    future = loop.run_in_executor(worker, func, *args)
    _live.add(worker)
    return worker, future


def _release(worker: ProcessPoolExecutor) -> None:
    if worker in _live:     # a shutdown may have killed it meanwhile
        _idle.append(worker)


def _kill(worker: ProcessPoolExecutor) -> None:
    """`shutdown` alone never stops a parse that is running."""
    _live.discard(worker)
    for process in list((worker._processes or {}).values()):
        process.kill()
    worker.shutdown(wait=False, cancel_futures=True)
```

- **`spawn`, not `fork`.** A worker imports the module of the function it runs,
  from scratch. `parse_pool.py`, `archive_guard.py`, `extraction.py`, `cleaning.py`
  and `chunking.py` import no settings, no engine and no client.
- **One process per slot.** Any failure kills only its own, so it fails only its
  document; the slot starts a new one on its next call. Any failure, not only a crash or
  a timeout: a C library that ran out of memory raises its own error, so the type does
  not tell whether the process is still sound. A refused document costs one process start.
- **The timeout covers the parse, not the wait for a free slot.** Count that wait
  in "your longest ingestion" above.
- **One user can hold every parse slot** with a few slow files, and everybody else
  waits. Cap the documents a tenant may have in `processing` if that matters.
- **`shutdown_parse_pool()` kills busy workers too.** uvicorn first waits for the
  running background tasks; past `--timeout-graceful-shutdown` it cancels them,
  and their rows stay `processing`.
- **`_processes` is private.** Python 3.12 has no public way to kill the workers:
  check this function when you upgrade Python.
- **OCR page rendering is parsing too**: `ocr_sparse_pages` awaits the model
  itself and renders through `run_in_parse_pool`, with a function that lives in
  `extraction.py`, so the worker never imports the model client.
- The app's `lifespan` calls `shutdown_parse_pool()`
  (`patterns/config-settings.md`). The generic signature is Python 3.12 syntax.

### A small file can expand to gigabytes

A DOCX or an XLSX is a zip: 1 MB on disk can hold 1 GB. The size cap of the upload does
not see it. The check runs in the worker, so its own memory and time are bounded too:

```python
# app/services/ingestion/archive_guard.py
from pathlib import Path
from zipfile import ZipFile

ARCHIVE_SUFFIXES = {".docx", ".xlsx"}
MAX_EXPANDED_BYTES = 200 * 1024 * 1024
MAX_ENTRIES = 10_000


class ArchiveTooLargeError(Exception):
    """The document expands past what a worker may read."""


def assert_archive_size(path: Path) -> None:
    """Read the declared sizes only: nothing is expanded."""
    if path.suffix.lower() not in ARCHIVE_SUFFIXES:
        return
    with ZipFile(path) as archive:
        entries = archive.infolist()
    if len(entries) > MAX_ENTRIES or sum(e.file_size for e in entries) > MAX_EXPANDED_BYTES:
        raise ArchiveTooLargeError("Archive expands past the limit")
```

- **Three guards, three roles.** The archive check reads the declared sizes, the memory
  limit bounds the worker, and `MAX_EXTRACTED_CHARS` bounds what comes back from it.
  The declared size is written by the sender: the archive check stops an honest bomb
  cheaply, not a lying one. `zipfile` cuts what it returns to the declared
  size, but expands up to 1 GiB per read before that, and accepts the member if its CRC
  was forged. The memory limit is what bounds a lying archive, a PDF, or XML that costs
  far more in memory than on disk.
- **The API process receives the extracted text**, which the worker's limit does not
  cover: a few kilobytes of XLSX repeat one long string in every cell. The character cap,
  counted in the worker, bounds one document. Its parse slot is free again when the parse
  returns, but the text stays in memory until that ingestion ends, and nothing shown
  limits how many ingestions are in that phase. Add that limit: a per-process limit on
  whole ingestions, or a cap on all documents in `processing`. With a limit around whole
  ingestions, count its wait in "your longest ingestion" above. Raise the character cap
  knowing that the pipeline then copies that text into chunks and embeddings.
- **The limit counts address space, not used memory.** Measure your parsers' imports
  before lowering it. Size the host for `POOL_WORKERS` times `WORKER_MEMORY_BYTES` plus
  the API process with as many documents in flight as that limit allows, and again for
  each server process: there is one pool per server process.
- **Linux only.** Not applied on Windows, which has no `resource` module; not verified on
  macOS, where the code does not set it. The worker still starts there and logs a warning.
- Open an XLSX with `read_only=True`. `openpyxl` needs `defusedxml` installed against
  entity expansion.
- `error_message` may hold `ArchiveTooLargeError`, `ExtractedTextTooLargeError`,
  `MemoryError`, `BrokenProcessPool` or a library's own type (PyMuPDF out of memory arrives
  as `TypeError`: its exception cannot be pickled). The UI has a sentence for the first two
  and a default one for the rest.

## Chunking

Chunk boundaries decide retrieval quality more than the embedding model does.

- Split on **document structure** (headings, sections, table rows), then pack to
  a target size — never a blind `text[i:i+1000]`
- Carry the heading path with the chunk (`parent_sections`, `section_title`) and
  **prepend it to the embedded text**, not just to the payload: the vector must
  contain the context the reader would have had
- Tag a `content_type` (`prose`, `table`, `heading`, `admin`) — retrieval later
  needs to down-weight boilerplate
- Keep `page` and `position`: citations without a page are not citations
- Target 500–1500 characters. Log the size distribution of every run; a spike of
  `< 100` char chunks means the splitter found structure that is not there

## Embedding + indexing

```python
# app/services/ingestion/embedding.py
import asyncio
import uuid
from datetime import datetime

from qdrant_client.models import (
    FieldCondition,
    Filter,
    FilterSelector,
    MatchValue,
    PointStruct,
)

from app.core.llm import EMBEDDING_MODEL, llm_client
from app.core.vector import COLLECTION, ensure_collection, vector_client
from app.services.ingestion.chunking import TextChunk

# `vector_client` is an AsyncQdrantClient
BATCH_SIZE = 10          # chunks per embedding call
_MAX_RETRIES = 3
_RETRY_BASE_DELAY = 1.0  # seconds, doubled each attempt


async def embed_texts(texts: list[str]) -> list[list[float]]:
    """Embed a batch, retrying only transient provider errors."""
    for attempt in range(_MAX_RETRIES):
        try:
            response = await llm_client.embeddings.create_async(
                model=EMBEDDING_MODEL, inputs=texts,
            )
            return [item.embedding for item in response.data]
        except Exception as exc:
            message = str(exc)
            transient = "503" in message or "429" in message or "timeout" in message.lower()
            if not transient or attempt == _MAX_RETRIES - 1:
                raise
            await asyncio.sleep(_RETRY_BASE_DELAY * (2**attempt))
    raise AssertionError("unreachable")


async def index_chunks(
    chunks: list[TextChunk],
    *,
    tenant_id: str,
    project_id: str,
    document_id: str,
    doc_type: str,
    filename: str,
    ingested_at: datetime,
) -> list[str]:
    """Embed and upsert in batches; one point id per chunk, in order."""
    await ensure_collection()
    point_ids: list[str] = []
    for start in range(0, len(chunks), BATCH_SIZE):
        batch = chunks[start : start + BATCH_SIZE]
        vectors = await embed_texts([
            f"{c.heading_prefix}\n\n{c.text}" if c.heading_prefix else c.text
            for c in batch
        ])
        points: list[PointStruct] = []
        for chunk, vector in zip(batch, vectors, strict=True):
            payload = {
                "tenant_id": str(tenant_id),      # ← the isolation key, always first
                "project_id": str(project_id),
                "document_id": str(document_id),
                "type": doc_type,
                "filename": filename,
                "page": chunk.page,
                "position": chunk.position,
                "text": chunk.text,               # store the text: retrieval must not re-query SQL
                "section_title": chunk.section_title,
                "parent_sections": chunk.parent_sections,
                "content_type": chunk.content_type,
                "keywords": chunk.keywords,
                "char_count": chunk.char_count,
                "ingested_at": ingested_at.isoformat(),   # ← prefer the latest version
            }
            point_id = str(uuid.uuid4())
            points.append(PointStruct(id=point_id, vector=vector, payload=payload))
            point_ids.append(point_id)
        await vector_client.upsert(collection_name=COLLECTION, points=points, wait=True)
    return point_ids


async def delete_document_vectors(tenant_id: str, document_id: str) -> None:
    """Shared by the failure path and the delete flow. Both keys, always."""
    await vector_client.delete(
        collection_name=COLLECTION,
        points_selector=FilterSelector(filter=Filter(must=[
            FieldCondition(key="tenant_id", match=MatchValue(value=str(tenant_id))),
            FieldCondition(key="document_id", match=MatchValue(value=str(document_id))),
        ])),
        wait=True,
    )
```

Retry **only** on 429/503/timeout. Retrying a 400 three times is three times the
same rejection, plus three times the latency.

`ingested_at` in the payload is what makes "keep only the newest version of this
document type" possible at query time. Add it on day one; backfilling a vector
store is a migration nobody wants to write.

## Lifecycle

- **Delete a document** → `delete_document_vectors`, then the file, then the row
  (`patterns/file-upload.md`). Orphan vectors keep answering questions about a
  file the user deleted. That is a data-protection problem, not a tidiness one.
- **Re-ingest** = `delete_document_vectors`, then `run_ingestion`, which replaces
  the SQL chunks. Without the first call both versions compete in every future
  search.
- **One ingestion per document at a time.** A re-ingest route claims the row
  before it deletes the vectors, and refuses when no row changed:
  `update(Document).where(Document.id == document_id, Document.tenant_id == tenant_id,
  Document.status != "processing").values(status="processing")`, then commit, then
  delete the vectors. If that delete raises, log it with the document id and call
  `mark_failed(document_id, tenant_id, exc)`: the claim is taken, no ingestion runs,
  and the row would stay `processing` for ever. It ends as the status table says
  `error`, and on the list of "What no `except` can cover".
- **`ensure_collection()`** at index time, idempotent — creating the collection
  with the wrong vector size fails at the first upsert, which is the good case;
  the bad case is a silent dimension mismatch on a second embedding model.

## Testing this pipeline

Mock the embedding call and the vector client, and patch the pipeline's
`async_session` with the test factory: `patterns/pytest-backend.md` shows the
success and the failure test. Assert on:

- status transitions, including `empty` and `error`
- `chunk_count` matching the number of SQL rows
- **`tenant_id` equal to the CALLER's tenant in every written payload** — never
  merely "present". The vector store has no row-level security: the payload
  filter is the entire barrier, and a pipeline writing `payload["tenant_id"] = document.uploader_tenant` — the
  wrong variable — satisfies a presence check completely. The only
  implementation change a presence check can fail is deleting or renaming the
  key: the change detector `guides/05-testing.md` defines, on the one assertion the
  isolation rests on. Ingest for a **second** tenant in the same test, or the
  equality has nothing to disagree with:

  ```python
  await run_ingestion(other_document.id, "other-tenant")
  await run_ingestion(document.id, tenant.id)

  written = vectors.upsert.call_args_list[-1].kwargs["points"]
  assert {p.payload["tenant_id"] for p in written} == {tenant.id}
  ```

- one test per real fixture file per format (a 3-page PDF, a DOCX with tables)

Fixture files belong in `tests/fixtures/` and stay small — a 40 MB sample in git
is a repo everyone clones slowly, forever.
