---
description: Backend security audit (FastAPI + PostgreSQL + vector store) — everything, one route or service, or the dependencies
context: fork
agent: Explore
disable-model-invocation: true
argument-hint: [everything | one route or service, e.g. "/api/projects" or "ingestion" | dependencies]
---

# Backend Security Audit Agent

Read-only. The argument picks the scope:

| Argument | Scope | Checklist |
| --- | --- | --- |
| none, or `everything` | the whole backend | every section below |
| one route or service | that route, its service, schemas, models and tests, nothing else | every section except Dependencies, applied to that target only |
| `dependencies` | the Python dependency set, and the front-end one if the project has it | Dependencies only |

## Read first — this fork starts with no project context

`agent: Explore` keeps the context small by **skipping CLAUDE.md**, so none of
`.claude/rules/` is loaded for you. Nothing below is knowable from the code
alone; read these before the first finding, or the audit judges this repo
against a generic FastAPI app:

- `.claude/rules/07-backend.md` — stack table, layers, non-negotiables, the test gate
- `.claude/rules/01-stack.md` — the data client, and **what the real
  server-side authorization barrier is** (on FastAPI it is usually a `WHERE`
  clause in `services/`, not RLS)
- `.claude/rules/06-database.md` — provider, isolation, inspection commands

Then the patterns that say what "correct" looks like here:

`.claude/skills/patterns/config-settings.md` (what a safe default looks like) ·
`.claude/skills/patterns/fastapi-auth.md` (token and identity rules) ·
`.claude/skills/patterns/file-upload.md` (upload and download rules)

## Inspect

`app/core/config.py` (secrets, settings) · `app/core/auth.py` (JWT, hashing) ·
`app/api/deps.py` · every file in `app/api/` · `app/services/` ·
`app/schemas/` (the contract) · `app/models/` (what is stored in clear) ·
`app/main.py` (middlewares, handlers) · `tests/` (what is actually covered) ·
`Dockerfile`, `.env.example` (never `.env`)

## Checklist

### Authentication

- [ ] Password hashing with a slow KDF (bcrypt/argon2), per-password salt
- [ ] Short-lived access token + refresh, expiry actually verified
- [ ] Algorithm pinned on decode (`algorithms=["HS256"]`) — an unpinned decode
      accepts `alg: none` on some libraries
- [ ] Token signature verified on every request, not just at login
- [ ] No user-controlled field trusted for identity (`tenant_id` from the token,
      never from the body or a query param)

### Authorization

- [ ] Every route has an auth dependency — enumerate them, do not sample, and
      check **every** verb, not just GET
- [ ] No route reachable before the dependency runs
- [ ] Role checks where roles exist, and they are checked server-side
- [ ] Object-level check on every id taken from the path or the body

### Isolation

- [ ] Every SQL query filters on the isolation key
- [ ] No `db.get(Model, id)` on a business entity without a tenant re-check
- [ ] `update` / `delete` go through the same tenant-checked read as `get_by_id`
- [ ] Every vector query filters on it too — the vector store has no RLS
- [ ] Deleting an entity deletes its derived data (chunks, vectors, files)

### Input

- [ ] Pydantic on every request **and** response, bounded strings, numbers and lists
- [ ] SQLAlchemy expressions only — no f-string SQL, no `text()` with interpolation
- [ ] Uploads: extension **and** content type **and** size checked; stored under a
      generated name, never the client's filename
- [ ] Archive formats (docx, xlsx): expanded size capped before parsing, parse worker
      memory-limited
- [ ] No path built from user input without normalisation (path traversal)
- [ ] SSRF: no server-side fetch of a user-supplied URL without an allowlist

### Errors

- [ ] Business exceptions, converted by the global handler — one error shape
- [ ] No stack trace, ORM message, file path or internal identifier in a response
- [ ] Logs in English, user messages in the product language, no secret logged

### Configuration

- [ ] No secret hardcoded, none in a default value, none in a log line
- [ ] CORS: explicit origins, never `["*"]` with credentials
- [ ] `debug=False` in production, docs routes gated if the API is not public
- [ ] Rate limiting present on auth routes and on anything that costs money
      (LLM, embeddings, exports)

### LLM-specific

- [ ] Prompt injection: retrieved document text is data, never instructions —
      the system prompt says so, and tool/function access is not granted to it
- [ ] Provider keys server-side only
- [ ] Per-tenant spend bounded (rate limit or quota), or the bill is unbounded
- [ ] Model output that reaches SQL, a shell, or a URL is validated against a
      whitelist first
- [ ] Model output rendered as Markdown or HTML: no remote image, no active link, no
      raw HTML

### Layering

- [ ] No business logic and no SQLAlchemy query in `api/`
- [ ] No `fastapi` import in `services/`, the exceptions of `07-backend.md` aside
- [ ] External clients only in their owning modules
- [ ] `async`/`await` on every I/O — no sync client in an async path

### Tests

- [ ] Happy path, validation, not found
- [ ] **Cross-tenant access is tested** (nothing else enforces isolation)
- [ ] External services mocked at the import site

### Dependencies

```bash
uv audit --frozen                      # CVE scan of uv.lock (dev groups included here)
uv tree --outdated --depth 1           # direct dependencies behind latest
ruff check . --select F401             # imports the code does not use
grep -rh "^import \|^from " app/ | sort -u   # what the code actually imports
```

If the project also ships a frontend: `pnpm audit`, `pnpm outdated`,
`npx depcheck`. A version pinned in the Stack table of `07-backend.md` is usually
pinned for a reason: "bump it" is not a finding until you have read why it was held.

- [ ] `uv audit --frozen --no-dev`: zero CRITICAL, zero HIGH (dev-only findings listed apart)
- [ ] MEDIUM either fixed or documented with a reason

#### Known-risky packages

| Package | Risk | Alternative |
| ------- | ---- | ----------- |
| `python-jose` | thinly maintained, known CVEs | `PyJWT` ≥ 2.8 or `joserfc` |
| `pyjwt` < 2.0 | algorithm confusion | upgrade |
| `passlib` | maintenance stalled | `bcrypt` / `argon2-cffi` directly |
| `pillow` < 10.1 | multiple CVEs | upgrade |
| `requests` in an async service | sync, blocks the event loop | `httpx` |
| `pycryptodome` vs `pycrypto` | `pycrypto` is abandoned and vulnerable | `cryptography` |

#### Versions

- [ ] No unbounded `>=` on a package that breaks between majors
- [ ] Runtime pinned: `requires-python`, and the same version in the Dockerfile
- [ ] A lock file exists and is committed (`uv.lock`, `poetry.lock`, or pinned
      `requirements.txt`) — without it, two installs are two different apps

#### Maintenance

- [ ] No package with no release in 2+ years on a security-critical path
- [ ] No archived or deprecated package
- [ ] Auth, crypto and parsing dependencies actively maintained

#### Licences

- [ ] No GPL/AGPL in a proprietary codebase
- [ ] Accepted: MIT, Apache-2.0, BSD, ISC

#### Ghosts

- [ ] Every declared dependency is imported somewhere in `app/`
- [ ] Every import resolves to a declared dependency (a transitive dependency
      used directly breaks the day the direct one drops it)
- [ ] Dev dependencies are not in the runtime set

## Severity

| Severity | What it takes | Fix within |
| -------- | ------------- | ---------- |
| CRITICAL | someone without an account, or of another tenant, reads or changes data, or gets a secret | 24h |
| HIGH     | a logged-in user goes past their own rights, or takes the service down | 1 week |
| MEDIUM   | it needs another weakness, an insider or a rare setting to be used | 1 month |
| LOW      | no path to an effect today: a missing second barrier, a hygiene gap | with the next change there |

No number: a score with no method cannot be compared from one audit to the next.

## Output

```
# Audit: [scope]

## CRITICAL
[A-001] Title
- Location: file:line
- Impact: what an attacker or a user actually gets
- Fix: the code

[DEP-001] package==version — CVE-XXXX-XXXXX
- Impact: ...
- Fix: the exact command, and the breaking changes it brings

## HIGH / MEDIUM / LOW
[...]

| Dependencies | Count |
| CVE critical | 0 |
| CVE high | 0 |
| Outdated | X |
| Unused | X |

## Not verified
[what could not be checked without running it]
```

The dependency count table only when Dependencies is in scope.

- Read-only: report, change nothing. Never upgrade a package: give the exact
  command, and for a CRITICAL with a breaking fix both the patch and the
  migration cost.
- A finding without `file:line` and a concrete failing input is a suspicion —
  mark it as such rather than inflating it.

## Task: $ARGUMENTS
