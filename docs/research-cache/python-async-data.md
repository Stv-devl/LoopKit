---
topic: python-async-data
checked: 2026-12-22
stability: pinned
sources:
  - https://docs.sqlalchemy.org/en/20/orm/extensions/asyncio.html (first 100k characters only)
  - https://docs.sqlalchemy.org/en/20/orm/persistence_techniques.html
  - https://docs.sqlalchemy.org/en/20/orm/session_basics.html
  - https://raw.githubusercontent.com/sqlalchemy/sqlalchemy/rel_2_0/lib/sqlalchemy/orm/persistence.py
  - https://pymupdf.readthedocs.io/en/latest/recipes-multiprocessing.html
  - https://fastapi.tiangolo.com/advanced/advanced-dependencies/
  - https://raw.githubusercontent.com/Kludex/starlette/main/starlette/responses.py
  - https://raw.githubusercontent.com/Kludex/uvicorn/main/uvicorn/protocols/http/h11_impl.py
  - https://anyio.readthedocs.io/en/stable/cancellation.html
  - https://docs.python.org/3/library/asyncio-task.html
  - https://raw.githubusercontent.com/qdrant/qdrant-client/master/qdrant_client/async_qdrant_client.py (first 100k characters only)
  - https://api.github.com/repos/qdrant/qdrant-client/releases?per_page=12
  - https://alembic.sqlalchemy.org/en/latest/offline.html
---

Versions are stated per section. Lines marked "inferred" are deductions from what
was read, not statements found in a source. Version numbers marked "search result"
were not opened and should be re-checked after 30 days.

## 1. SQLAlchemy asyncio: expiry after commit and after UPDATE (2.0.59 docs, rel_2_0 source; 2.0 is labelled legacy, 2.1 is current and was not read)

- `Session.commit()` expires all instances unless `expire_on_commit=False`. The
  asyncio docs say it "should normally be set to False when using asyncio".
- Reading an expired attribute triggers a lazy load from synchronous code, which
  raises `sqlalchemy.exc.MissingGreenlet` under asyncio (the term is not in the
  portion of the docs read; third-party GitHub issues in search results report it).
- `eager_defaults="auto"` (default): RETURNING on INSERT only, when the backend
  supports RETURNING and insertmanyvalues (PostgreSQL; SQLite 3.35+). UPDATE uses
  RETURNING only with `eager_defaults=True`. No PostgreSQL/SQLite difference here
  (SQLite has RETURNING limits with triggers).
- `_postfetch` (persistence.py): values from RETURNING and client-side prefetched
  values are written into the instance; the `postfetch` columns are expired.
- So with `expire_on_commit=False`, after an UPDATE flush, a column with
  `onupdate=func.now()` (SQL expression) or `server_onupdate=FetchedValue()` is
  still expired under `"auto"`: `await db.refresh(obj)` (or
  `attribute_names=["updated_at"]`) is needed before reading it.
- Docs: a SQL-expression `onupdate` is not fetched with RETURNING unless the column
  also carries `server_onupdate=FetchedValue()` (and `eager_defaults=True` for UPDATE).
- Inferred: a `server_default` column with no onupdate is fetched at INSERT under
  `"auto"` and is not expired by an UPDATE; a Python-side `default`/`onupdate`
  value is never expired. Neither needs `refresh`.
- `refresh` also loads a relationship when named in `attribute_names` (2.0.4+).

## 2. State after a failed flush or commit, and after rollback (2.0.59 docs)

- After a failed flush an explicit `rollback()` is required before the session can
  be used again; the database transaction is already rolled back.
- `rollback()`: objects added in the transaction are expunged and keep their
  attribute values; deleted ones return to persistent; "All objects not expunged
  are fully expired", regardless of `expire_on_commit`.
- Inferred: reading an attribute of a previously loaded instance after
  `await session.rollback()` needs a load, so under asyncio it raises
  `MissingGreenlet`. Copy needed values (ids) to locals before the risky flush, or
  `await session.refresh(obj)` afterwards.

## 3. PyMuPDF threading (docs covering versions up to 2.3)

- Official: "PyMuPDF does not support running on multiple threads - doing so may
  cause incorrect behaviour or even crash Python itself."
- Documented parallel approach: `multiprocessing`; each process opens the document
  itself and handles its own page range.
- Import: `import pymupdf`.
- Release 2.3, dated 2026-12-18 (search result, a dependency-bot pull request;
  not confirmed on PyPI).
- The page says nothing about a single dedicated worker thread.

## 4. FastAPI `yield` dependency vs StreamingResponse (fastapi.tiangolo.com)

- Before 0.106.0: exit code ran after the response was sent.
- 0.106.0 to 0.117.x: exit code ran after the path operation returned, before the
  response was sent; a `StreamingResponse` could not use the dependency's session.
  (The page words the 0.106.0 entry as "after the response was sent" for the older
  behaviour and the 0.118.0 entry as describing this one.)
- 0.118.0+: reverted; exit code runs after the response is sent.
- 0.121.0+: `Depends(scope="function")` closes before the response is sent;
  `scope="request"` (default) closes after.
- A session held by a dependency stays checked out for the whole stream. The docs
  show calling `session.close()` in the dependency when the stream does not need it.

## 5. Client disconnect with StreamingResponse (Starlette `main`, uvicorn `main` h11, anyio stable)

- Starlette latest 1.11.2, 2026-12-19 (search result).
- ASGI `spec_version >= 2.4`: no disconnect listener; an `OSError` from `send`
  becomes `ClientDisconnect`; background task is skipped.
- Below 2.4: a task group runs the stream beside `listen_for_disconnect`; on
  disconnect its cancel scope is cancelled.
- uvicorn h11 advertises `"2.3"`, so the second path applies. After disconnect its
  `send` returns silently; uvicorn does not cancel the app task itself.
- anyio uses level cancellation: every `await` inside a cancelled scope is
  cancelled again, so an `await` in `finally` needs
  `with anyio.CancelScope(shield=True):`.
- Inferred: cancellation reaches the generator as `CancelledError` (and runs its
  `finally` at once) only if it is suspended at an `await` inside it. Starlette's
  code never calls `aclose()`, so a generator suspended at `yield` (cancel landed in
  `send`, or the 2.4+ path) is closed later by finalization, not deterministically.

## 6. asyncio task cancellation (Python 3 docs, 3.15.3 shown)

- `asyncio.CancelledError` subclasses `BaseException`: `except Exception` does not
  catch it.
- `Task.cancel()` only requests cancellation. Documented stop pattern:

```python
task.cancel()
try:
    await task
except asyncio.CancelledError:
    if asyncio.current_task().cancelling() > 0:
        raise
```

  (`cancelling()` exists from Python 3.11.)
- Inferred: inside a `finally` under an anyio cancelled scope, that `await task`
  needs the shield from section 5.

## 6b. qdrant-client (releases up to 1.21.0, 2026-12-21)

- Release 1.16.0 (2025-11-17): "remove deprecated methods: `search`, `recommend`,
  `discovery`, `upload_records`, `search_batch`, `recommend_batch`".
- The `master` `AsyncQdrantClient` shows `query_points` and no `search` in the
  portion read.
- `await client.delete(collection_name=..., points_selector=..., wait=...)`; also
  takes `ordering`, `shard_key_selector`, `timeout`; returns `UpdateResult`.

## 7. Alembic offline mode: `upgrade <from>:<to> --sql` vs `upgrade head --sql` (latest docs, 2026-12-26)

- The script goes to stdout, logging to stderr.
- Without a start revision, offline mode starts from base (no database to read
  `alembic_version` from), so the script creates `alembic_version` itself and
  holds every migration up to the target, wrapped in `BEGIN;` / `COMMIT;`.
- `<from>:<to>` supplies the starting revision; the syntax is allowed only in
  offline mode. Also works with `downgrade`.
- Migrations used offline must not rely on reading the database.

## Not found
- No PyMuPDF statement on confining all calls to one dedicated thread, nor on
  `ProcessPoolExecutor` or the `spawn` start method.
- `PendingRollbackError` is not named on the session basics page.
- No official Starlette statement on disconnect or generator closing; read from source.
- uvicorn's `httptools` protocol was not read.
- The fetched summary of qdrant release 1.19.0 (2026-08-04) says `search` and
  related methods are deprecated there, which conflicts with their removal in
  1.16.0; not reconciled.
- The `points_selector` type `models.FilterSelector` was not verified in source.
- The Alembic offline page does not describe the exact statements a `<from>:<to>`
  script emits for `alembic_version`.
