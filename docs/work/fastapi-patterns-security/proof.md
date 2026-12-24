# Proof: fastapi-patterns-security
Token profile: critical
Run: 2026-12-22, one-off, not wired in CI. Snippets executed by an agent that did not write them.

## How
Every code block whose first line is a path (`# app/...`, `# tests/...`) is extracted from the skills **as written**. Real
`postgres:17` (throwaway container, removed), real uvicorn (h11 and httptools), `AsyncQdrantClient(":memory:")`, real PyMuPDF.

| Environment | Versions |
| --- | --- |
| main | Python 3.12, FastAPI 0.168.4, Starlette 1.11.2, SQLAlchemy 2.1.10, pydantic 2.14.4, python-dotenv 1.2.4, bcrypt 5.1.0, qdrant-client 1.21.0 |
| old | FastAPI 0.128.0, SQLAlchemy 2.0, python-dotenv 1.2.2, bcrypt 4.3.0 |
| sa20 | SQLAlchemy 2.0.59 |
| fa117, fa121 | FastAPI 0.117.1, 0.121.3, for the version claims only |

## Kit suite, red then green
FA1 to FA12 in `test-workflow-contracts.sh`: 65 assertions seen red on the text of `f272b5a`, all green after the change. One more, FA11
"yield or await in a finally", was green before and is marked "stays".

## Defects the first run found, fixed in the skills
| Case | Defect | Fix |
| --- | --- | --- |
| V10, V12 | upload and ingestion held two database connections during the whole parse; under load a row could stay `processing` | commit before the parse, in both sessions |
| V9 | a pool broken while idle was never rebuilt: every later document failed | the submit is inside the `try` |
| V8 | the route-walk test found no route on FastAPI 0.168 | `iter_route_contexts`; the text covers older versions |
| V8 | the conftest failed on Postgres: one engine across per-test event loops | session-scoped loops |
| V8 | the refresh-token test failed on a correct app; the wrong-password test compared two unknown emails | right client, real email |
| V10 | re-ingesting a ready document doubled its SQL chunks | old chunks deleted first |
| V4 | deleting a project whose features are loaded raised | ORM cascade beside `passive_deletes` |
| V11 | the chat held a connection for the whole answer | commit once the history is read |
| V9 | a parse timeout was recorded with no reason | explicit message |
| V12 | the traversal test started a real ingestion | stubbed |
| V3, V10 | missing `__init__.py`, unregistered models, naive `ingested_at` broke a copied project | said in the text |

Prose corrected by a run: the request session is still open when a background task runs (from FastAPI 0.118); parse
workers can outlive a server killed with SIGKILL; successful logins count in the limit.

## Added after review round 1
- One process per slot: six healthy parses with a timeout shorter than their total wait all succeed; four stuck files never exceed
  2 workers and leave none; a neighbour survives a timeout and a crash; a worker killed while idle loses no document; a busy worker
  is killed at shutdown. A call still waiting for a slot at that moment starts one more worker, and the process still exits.
- A re-ingest killed midway is `processing`, found by the documented query, recovered to `ready`; one ending empty, error or not
  indexed leaves chunks = `chunk_count` = points = 0. This run found two defects in the recovery query, both fixed: `updated_at` is
  null before the first UPDATE, and a recovered row still looked stuck.
- Route walk: red on an open websocket, a mounted app, a static folder and a GET on the login path; green on an admin-only route.
- Two addresses of one IPv6 /64 share a counter through the real login route.
- Chat on another tenant's project writes no row; a failing table extraction keeps the answer and its sources.
- The shown delete tests fail with swapped ids, a removed key, or no cascade.

## Results after the fixes: 454 passed, 2 failed (first run: 338 and 32)
| Case | What was run | Result |
| --- | --- | --- |
| V1 | `.env.example` as is refused on the JWT secret, on both dotenv versions; `#`, space, short, "change" refused; valid accepted; value never printed | passed |
| V2 | config tests as written; each fails when its own guard is removed | passed |
| V3 | imports, `ruff check`, `mypy app` with the configuration shown, the addon's two write hooks | passed |
| V4 | rows read after commit and after UPDATE; the old failure reproduced; project delete | passed, SQLAlchemy 2.0 and 2.1 |
| V5 | valid, expired, wrong signature, missing claim, refresh as access, inactive user, no header | passed |
| V6 | 72 and 73 bytes, multi-byte, bcrypt 4 and 5; one hash check on every login path | passed |
| V7 | limit per email and per address, window, full table | passed |
| V8 | endpoint and auth tests as written, and red without their guard; xdist on Postgres | passed on main; the route walk as written fails on FastAPI 0.128, and passes there once adapted as the text says |
| V9 | server answers during a parse; crash, idle crash, timeout, two tasks on a broken pool, shutdown | passed |
| V10 | failure on the first read, the chunks insert, the provider, the cleanup, the status write; document deleted during ingestion; wrong tenant | passed |
| V11 | order; failure in the search, before and during the answer; hang-up while waiting on the model, on uvicorn: side task cancelled within 0.05 s, connection returned, clean log; hang-up at a `yield`, in process only: 0.01 s | passed |
| V12 | upload, ingestion, download, delete over HTTP; 12 and 40 documents at once; a file name over 255 characters | passed |

The 2 failures: the route walk as written on FastAPI 0.128, where `iter_route_contexts` does not exist and the text says to walk
`app.routes`; one harness line that re-applies a fix the skills now carry.

## Supplied by the harness, not by the kit
- Models `tenant`, `user`, `document`, `chunk`, `message`, `conversation`, and every `__init__.py`.
- `core/llm` (fake provider), `core/vector` (in-memory store).
- Ingestion `extraction`, `cleaning`, `chunking`, `classification`, `ocr`; `services/search`; chat `conversation`, `extraction`, `prompts`, `query_rewrite`.
- `api/router.py`, the chat route, project and document read routes, an admin route; the merged `app/main.py`; `tests/fixtures/report.pdf`;
  headers around the test fragments that have no path.

## Not proved
- Edits made after the last run, read by review round 2 and never executed: `coalesce(updated_at, created_at)` in the recovery query,
  `updated_at` set in the first commit of `_ingest`, the file name cut to `[-255:]`, three sentences.
- `search_merged` and `test_b5_`: they call `vector_client.search`, gone from qdrant-client 1.21 (follow-up, untouched here).
- The password reset fragment, `scripts/test-all.sh`, the timing split, DOCX and XLSX, a real model provider, a real Qdrant
  server, several uvicorn workers.
- A hang-up at a `yield` on a real uvicorn: every attempt landed while the generator waited on the model. In process, a cancel
  inside a blocked send left the side task running until garbage collection (V11c.1, 2 s).
- That `aclosing` is required: no difference seen on uvicorn without it, for the same reason.
- A crash in a worker that has just started can be noticed late (8 s seen once), bounded by the 120 s timeout.
- `.claude/hooks/english-comments.py` refuses 25 of the 32 extracted files for their comments; the snippets already held comments.
