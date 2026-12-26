---
topic: fastapi
checked: 2026-12-26
stability: volatile
sources:
  - addons/fastapi/skills/patterns/pytest-backend.md (measured locally on pytest 9.1.1 and pytest-asyncio 1.4.0, twice; no URL)
  - https://starlette.dev/requests/
  - https://fastapi.tiangolo.com/tutorial/frontend/
  - https://raw.githubusercontent.com/fastapi/fastapi/master/fastapi/routing.py (first 100k characters only)
  - https://raw.githubusercontent.com/Kludex/starlette/main/starlette/middleware/cors.py
---

Version-specific facts behind `addons/fastapi/skills/patterns/`. FastAPI and
Starlette are not pinned in `01-stack.md`, hence volatile. "(search result)"
marks a fact read in a search summary, page not opened.

## Test setup (measured 2026-08-22)

- A missing `pytest.mark.asyncio` (with `asyncio_mode` unset) makes an
  `async def` test fail with `async def functions are not natively supported`.
  Measured on pytest 9.1.1, with pytest-asyncio 1.4.0 in strict mode and with no
  async plugin at all: same message, same exit code. An older claim that the test
  "silently skips" was never measured and could not be checked.
- The console script `pytest` does not put the project root on `sys.path`; only
  `python -m pytest` does. Without `pythonpath = ["."]`, a tree laid out as the
  addon prescribes exits 2 on `No module named 'app'`. Measured.
- Collection-time import errors and their exit code: see `testing-tooling.md`.

## Is there a documented request body size limit, since which version, enforced while receiving multipart? (2026-12-26)

- Yes: `max_body_size` on the Starlette application, router, mount or route, or
  `RequestBodyLimitMiddleware`; it caps the full body including uploads and
  multipart overhead (starlette.dev/requests).
- Default `None` = no limit; oversized gets 413; the count is of bytes actually
  received, `Content-Length` only serves early rejection (search result:
  starlette.dev/routing and /middleware).
- `request.form(max_files=1000, max_fields=1000, max_part_size=1024*1024)`:
  `max_part_size` covers non-file fields only; uploaded files are not bounded by
  it (starlette.dev/requests).
- FastAPI master: `APIRoute` takes `max_body_size: int | None = None`.
- Versions, **third-party pull requests only, not confirmed**: Starlette 1.6.0
  (2026-08-08); FastAPI exposes it around 0.164 (absent in 0.138).

## Does `app.frontend()` exist, since which version, what does it mount, is it in `app.routes`? (2026-12-26)

- Yes: `app.frontend("/", directory="dist")` and `router.frontend(...)`. Serves
  the static output of a frontend build. `fallback`: `"auto"` (default),
  `"index.html"`, `"404.html"`, `None`; HTML fallback only for GET/HEAD with an
  HTML `Accept`. `check_dir`: `"auto"` (default), `True`, `False`.
- Path operations always win over frontend files; HTTP middleware and
  app/router dependencies apply to frontend responses (tutorial page).
- Added in 0.138.0, June 2026 (search result: FastAPI release notes; dependencies
  0.139.0, `check_dir="auto"` 0.141.0).
- `routing.py` has internal `_FrontendRouteGroup` / `_FrontendRoute` classes; the
  group keeps its own `routes` list.

## CORSMiddleware with `allow_origins=["*"]` and `allow_credentials=True` (2026-12-26, Starlette `main`)

- A request carrying `Origin` gets that origin echoed in
  `Access-Control-Allow-Origin` (simple and preflight), with or without a
  `Cookie` header. So any site is allowed to make credentialed requests.
- No `Origin` header: no `Access-Control-Allow-Origin`, only `Vary: Origin`.
- Read on `main`; the release that introduced this behaviour was not checked.

## Executed locally 2026-12-26 (FastAPI 0.168.5, Starlette 1.11.2, Python 3.13)

- `app.frontend("/", directory=…)` answers 200 but adds nothing to `app.routes`,
  and `iter_route_contexts(app.routes)` does not list it either.
- `FastAPI(max_body_size=1000)`: a 5000-byte upload gets 413, a 10-byte one 200.
- CORS with `["*"]` and credentials echoes the caller's origin, with and without a cookie.
- A JSON password holding a lone surrogate (`"\ud800"`) reaches the route;
  `.encode("utf-8")` on it raises, so the caller gets a 500.

## Not found

- starlette.dev/requests does not state the 413 status, the default, or when the
  limit is enforced; `starlette.dev/release-notes/` redirects to GitHub releases,
  not opened.
