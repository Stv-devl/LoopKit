# Research: fastapi-patterns-security   (entry: docs/specs/fastapi-patterns-security.md)
Token profile: critical

Nothing below was executed. Paths without a root are under `addons/fastapi/`; PAT = `skills/patterns`.
External answers: `[cache 2026-12-22]` = `docs/research-cache/python-auth-config.md` or `python-async-data.md`.

## Pattern to follow
`supabase-webhook-security` (PR #64): snippets rewritten in the skills, extracted as written and run once on real
services (`docs/work/supabase-webhook-security/proof.md`), permanent text cases in
`.claude/hooks/test-workflow-contracts.sh` (SB1-SB12, lines 2396-2576).

## Verdict per finding
| ID | State today | Evidence |
| --- | --- | --- |
| F-01 | true: `settings.jwt_secret_key` (SecretStr) is passed as is to jwt.encode/decode, against the file's own rule | PAT/fastapi-auth.md:44,51; PAT/config-settings.md:90-91 |
| F-02 | true: LLM_API_KEY unset, no `match`, `.env` of the cwd still read; both guard tests pass without their guard | PAT/config-settings.md:170-190 |
| F-03 | true: comment on the key's line; the validator checks length, "change", "secret" only | PAT/config-settings.md:40-46,150 |
| F-04 | true: "the backend is not yours"; ship can hand the auditor `app/` files it then declines | .claude/agents/security-auditor.md:146-150; .claude/commands/loop/ship.md:102-132 |
| F-05 | true: only the search has a try; the model loop has none, no `done` on failure, `table_task` never cancelled | PAT/rag-chat.md:55-65,78-108 |
| F-06 | true: `project_id` in the payload, never passed to `index_chunks` | PAT/rag-ingestion.md:85-89,186 |
| F-07 | true: the Document row is created without `tenant_id`, then ingestion returns silently: `processing` forever | PAT/file-upload.md:45; PAT/rag-ingestion.md:43-44 |
| F-08 | true: `expire_on_commit=False` only in the test session; `async_session`, `engine` defined nowhere | PAT/pytest-backend.md:50; PAT/fastapi-architecture.md:92; PAT/rag-ingestion.md:41 |
| F-09 | true | PAT/fastapi-auth.md:127-129, contradicted by :103 |
| F-10 | true: `Base` comes from `app.models.base` in one file and `app.core.database` in another; neither is shown | skills/templates/endpoint.md:28; PAT/pytest-backend.md:42; rules/07-backend.md:92 |
| F-11 | true: `back_populates="features"` with no Project model | skills/templates/endpoint.md:43 |
| F-12 | true: insert with no parent read | skills/templates/endpoint.md:103-115 |
| F-13 | true: routes annotated `-> FeatureResponse` return `Feature` | skills/templates/endpoint.md:194-232 |
| F-14 | true: the ingestion test uses the test session, `run_ingestion` opens `async_session()` | PAT/pytest-backend.md:354-362 |
| F-15 | true: `extract`, `clean_pages`, `chunk_document` run on the loop | PAT/rag-ingestion.md:51,52,76 |
| F-16 | true: no rollback, no re-read, vectors written before the SQL commit and never removed | PAT/rag-ingestion.md:85-111 |
| F-21 | true | PAT/fastapi-architecture.md:96-104 |
| F-24 | true: text only, points to middleware notes that do not exist; `/backend:middleware` keys on an undefined `_identity` | PAT/fastapi-auth.md:187-193; commands/backend/middleware.md:57-107 |
| F-26 | true: null passes the schema on `name` and `status`, both NOT NULL | skills/templates/endpoint.md:62-67,149-157 |
| F-27 | true: `JWTError` exists in python-jose only, which `commands/backend/deps-audit.md:42` advises against | PAT/fastapi-auth.md:54 |
| F-28 | true and stale: bcrypt 5 raises instead of truncating | PAT/fastapi-auth.md:30-31 |
| F-29 | true: an unknown email skips the hash | PAT/fastapi-auth.md:154-161 |

## Same defects, found next to them
- Row read after a commit with no refresh: `doc` returned at PAT/file-upload.md:68-70, `conv.id` at PAT/rag-chat.md:38-41,
  `document.filename` at PAT/rag-ingestion.md:100-104. Covered by F-08 once the shown session has `expire_on_commit=False`.
- `DbSession` and `CurrentUser` used before their definition: PAT/fastapi-auth.md:86,95 vs :103-105 (NameError on import
  without `from __future__ import annotations`; to run).
- `decode_token` refuses every token that is not `access`; the refresh flow cannot be built on it as shown (:57-58).
- `run_ingestion` says "Never raises" (:35); its `except` can raise (:108, :111).
- `NOT_INDEXED` writes `ready` with 0 chunks, the status table says ready means more than 0 (:23, :65).
- Vector delete filters on `document_id` only, against rules/07-backend.md:116 (:208-216).
- "Same transaction boundary" (PAT/rag-ingestion.md:208) vs "not in one transaction" (PAT/file-upload.md:159).
- `test_delete_removes_file_and_vectors` has no body (PAT/file-upload.md:207-208).
- `mkdir`, `open`, `write` on the loop during the upload (PAT/file-upload.md:52-60).

## Wiring points
- F-04: the auditor receives surfaces from `kit-audit-surface.py select` (`authz` when a path is under `server_roots`;
  `install.sh --fastapi` wires `app`, `alembic`; `session` and `input-output` on added trigger lines, Python included).
  Its checklists are front-end only. `/backend:security` cannot be called by it (`disable-model-invocation`, forked), but
  the file `.claude/commands/backend/security.md` is readable once installed. No addon alters the agent.
  `.claude/commands/audit/security.md:11-13` also sends the backend to `/backend:security`.
- install.sh:945-1002: skills and commands overwrite the installed copy after a backup; `rules/07-backend.md` lands as `.new`.
- New text cases go after `test-workflow-contracts.sh:2580`. Reusable: `section`, `pk`, `has`, `lacks`, `has_in`, `lacks_in`,
  `in_order`, `sb_fn`, `sb_sql`. Bound to Supabase, not reusable: `sb_absent`, `sb_prose_absent`, `sb_imports`, `sb_documented`.

## Reusable
- Tenant-filtered read: `get_by_id`, skills/templates/endpoint.md:117-127. Exceptions: PAT/fastapi-architecture.md:116-151.
- `TenantMixin`: PAT/fastapi-architecture.md:39-40.
- One try over the whole body, `done` after it: commands/backend/sse-stream.md:49-64.

## Blast radius
- Pinned text to keep: `test_b1_` in pytest-backend.md; `test_b<n>_` in commands/backend/service.md and test.md; README
  headings "### 3." to "### 5." and "### 8. The hooks"; security-auditor.md:23-24 (command shape) and `model: inherit`.
- `rules/07-backend.md`: 284 lines, budget 290 with `addon +290`; stay under it. No `FILL` marker may enter a skill.
- Citers to keep true: README.md:128-137, 248-255, 273-311; rules/07-backend.md:85, 92, 96, 274-281;
  rules/06-database.md:67, 81-88; commands/backend/ `endpoint.md`, `crud.md`, `model.md` (Base in `models/base.py`),
  `rag.md`:66, 72, 86, `rag-audit.md`:39, `service.md`:68-70, `sse-stream.md`, `middleware.md`:57-107, `security.md`:28-34.
- `models/base.py` is the home of `Base` for 5 files, `core/database.py` for one import: keep `models/base.py`.

## Live DB state
n/a

## External surface
- python-dotenv before 1.2.4 reads `KEY=   # comment` as the comment; from 1.2.4 (2026-10-01) as `""`. pydantic-settings
  allows 1.2.2 and up. `""` counts as set. `[cache 2026-12-22]`, source read, to confirm by running.
- A `ValueError` in a validator renders `Value error, <msg>`; `match` works on it. `[cache 2026-12-22]`
- bcrypt 5.0 raises `ValueError` above 72 bytes in hashpw and checkpw; 4.x truncates; bytes, not characters. `[cache 2026-12-22]`
- PyJWT: catch `jwt.InvalidTokenError`; `options={"require": [...]}` covers missing claims. `[cache 2026-12-22]`
- FastAPI `HTTPBearer`: 401 on a missing header from 0.122.0, 403 before. `[cache 2026-12-22]`
- slowapi: 0.1.10 (2026-06), self-described alpha, needs `request: Request`; not proved on current FastAPI. `[cache 2026-12-22]`
- SQLAlchemy 2.0: default `expire_on_commit` makes the next read fail under asyncio. With False, a column with `onupdate`
  is still expired after an UPDATE: refresh needed. `rollback()` expires every loaded row whatever the option: keep ids in
  locals and read the row again. `[cache 2026-12-22]`
- PyMuPDF does not support threads, "may cause incorrect behaviour or even crash Python"; processes are the documented way. `[cache 2026-12-22]`
- FastAPI: a `yield` dependency closed before the response in 0.106-0.117, after the stream from 0.118. A generator that
  opens its own session works on all. `[cache 2026-12-22]`
- Client disconnect: Starlette cancels the stream's task group; an `await` in `finally` is cancelled again unless shielded
  (`anyio.CancelScope(shield=True)`); a generator suspended at `yield` is finalised later. `except Exception` does not catch
  `CancelledError`. `[cache 2026-12-22]`
- qdrant-client: `query_points` replaces `search`, removed in 1.16 (one source says deprecated only). Delete by filter:
  `client.delete(collection_name, points_selector=FilterSelector(filter=Filter(must=[...])), wait=True)`. `[cache 2026-12-22]`

## Traps (points of vigilance for the review)
- Two sessions, two rules: `expire_on_commit=False` does not protect after `rollback()` nor for `onupdate` columns.
- The error path of ingestion must not itself leave `processing`: ids in locals, rollback, new read, commit; the vector
  cleanup must not hide or undo the error status.
- An ingestion that returns early on a tenant mismatch must not leave the row in `processing` unseen.
- A process pool needs picklable arguments and results, a start method that is not `fork`, and one shutdown.
- `done` exactly once: not in a `finally` that also runs on disconnect (a `yield` there raises).
- Cancelling the side task: no blanket suppress that swallows the request's own cancellation.
- A guard test proves its guard only if every other cause of ValidationError is excluded.
- The dummy hash is built by `hash_password`, with the same cost as real ones, not a literal.
- A 72-byte cap counts bytes; a `max_length=72` on characters is not enough.
- Null in PATCH: refuse on NOT NULL columns only; `description` may be cleared.
- The auditor must not claim the backend on a project without the addon, nor drop its front-end surfaces.
- `rules/07-backend.md` is at 284 of 290 lines.
- Pass 1's lesson: prose lists of what a snippet does (statuses, vocabulary) must match the code after the change.

## Open questions
1. Login rate limit (F-24): a short documented recipe with no dependency (per process, stated as such), or slowapi?
2. PDF parsing (F-15): a process pool, the only documented way, adds a pool to start and stop in the app lifespan. Accept?
3. A worker killed in the middle of an ingestion still leaves `processing`: no snippet can write a status after a kill.
   Out of this contract: add a sentence on how to find and restart those rows, or leave it out?
