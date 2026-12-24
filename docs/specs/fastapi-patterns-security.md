# Spec: fastapi-patterns-security — the FastAPI skills stop teaching tenant leaks, weak secrets and stuck work
Token profile: critical
Validation: moi

## Objective
An agent that follows the FastAPI addon's config, auth, endpoint, test and RAG skills writes code
that refuses a weak secret and another tenant's ids, and that never leaves a document or a chat
stream without an end state; and the ship audit covers that backend.

Source: skills audit of 2026-12-21, `docs/measurements/skills-audit-2026-12-21.md`, pass 4 (IDs
below), plus F-04 from pass 3. The audit read the files and executed no snippet, so research
re-checks every line and every library claim marked (vendor).

## Scope
Paths under `addons/fastapi/` unless stated.

- IN, Major:
  - **Env comment read as the JWT secret (F-03).** `skills/patterns/config-settings.md`: in
    `.env.example` the comment sits on its own line, and the secret check refuses a value holding
    `#` or a space. (vendor: python-dotenv behaviour and version)
  - **Config guard tests that prove nothing (F-02).** Same file: every required variable is set,
    `_env_file=None`, and each test matches the message of the guard it covers.
  - **Another tenant's `project_id` (F-12).** `skills/templates/endpoint.md`: the parent is read
    under the caller's tenant before the insert, answers 404 otherwise, and a test covers it.
  - **False safety claim (F-09).** `skills/patterns/fastapi-auth.md` no longer says a route without
    `CurrentUser` has no database session; the text names the check that really guards it.
  - **Second, wrong `get_current_user` (F-21).** `skills/patterns/fastapi-architecture.md` drops its
    copy (wrong token key, no `is_active`) and points to `fastapi-auth.md`.
  - **Session options only in tests (F-08).** `core/database.py` is shown once, with the engine,
    `Base` and `expire_on_commit=False`, used by the app and the tests alike; an UPDATE is followed
    by a refresh where the row is returned. (vendor)
  - **Ingestion (F-15, F-16).** `skills/patterns/rag-ingestion.md`: parsing does not block the event
    loop (vendor: PyMuPDF and threads); a failure rolls back, re-reads the row by id, writes the
    error status and commits; no vectors are left behind for a failed document.
  - **Chat stream (F-05).** `skills/patterns/rag-chat.md`: any failure during the stream sends an
    error frame, then exactly one `done`; the side task is cancelled when the stream ends early.
  - **Ship audit skips the backend (F-04).** `.claude/agents/security-auditor.md`: when the addon is
    installed, the auditor covers the server files it is given, with the addon's backend rule and
    security command as its references.
- IN, linked Minors, in the same snippets: F-01, F-06, F-07, F-10, F-11, F-13, F-14 (snippets that
  fail on first run: secret value read, `project_id`, `tenant_id`, `models.base`, reverse relation,
  `response_model`, patched session), F-24 (rate limit on login), F-26 (null in a PATCH), F-27
  (`JWTError`), F-28 (72-byte password limit), F-29 (login timing, the dummy hash built by
  `hash_password`, never a literal).
- Citers of the changed sections, when the change makes them false: README, `rules/07-backend.md`,
  the `backend/*` commands.
- Permanent text cases in a kit suite that fail if the removed advice returns.
- OUT:
  - F-17, F-18, F-20, F-22, F-23, F-25, F-31 to F-38 (stale text and wording): pass 5.
  - Merging, moving or deleting `backend/*` commands (S-01): pass 5.
  - The other pass 3 findings, `/audit:security` included beyond what F-04 needs.
  - The addon's hooks (`hooks/*.py`, `ruff-on-save.sh`).
  - Fixing or reinstalling projects already using the addon (EcoCrew).

## Data model
None in the kit. Models shown to projects may gain the columns their own snippets already use.

## Custom backend
NONE — kit documentation. No application file is shipped by the addon: `core/database.py` is a
snippet, like the other modules.

## Front surface
none

## Acceptance criteria
- [ ] With the documented `.env.example` copied as is, the app refuses to start on the JWT secret; a secret holding `#` or a space is refused; a valid one is accepted.
- [ ] Each config guard test fails when its guard is removed from `Settings`, and no other cause makes it pass.
- [ ] Creating a feature with a project of another tenant answers 404 and writes nothing; the shown test fails when the check is removed.
- [ ] No file under `addons/fastapi/` says a route without `CurrentUser` is safe by construction; `get_current_user` is defined in one file, and it refuses an inactive user.
- [ ] `core/database.py` is shown once; reading a returned row after a commit raises no `MissingGreenlet` with the documented session, in the app and in the tests.
- [ ] While a document is parsed, another request is answered.
- [ ] A database error during ingestion leaves the document in the error status with a message, never `processing`, and no vector for that document stays searchable.
- [ ] A model error in the middle of a chat stream yields one error frame then one `done`; a client disconnect leaves no side task running.
- [ ] A PATCH that sends null on a required column answers 422, not 500.
- [ ] Login with an unknown email and with a wrong password both run one hash check; a password over the bcrypt limit is refused with a clear message or handled as documented.
- [ ] Every changed Python snippet that names its file imports, passes the addon's `ruff` and `mypy` commands, and runs in the proof; what was not run is listed in `proof.md`.
- [ ] `security-auditor` no longer declares the FastAPI backend out of its scope, and names the files it reads for it.
- [ ] A kit suite goes red when the removed advice is put back. The full kit suites, `kit-lint` and `/kit:doctor` are green.

## Business logic to cover
- The text cases on the removed advice, proved red on today's text first.
- The one-off run, recorded in `proof.md`: secret refusal, guard tests with their guard removed,
  tenant refusal, session after commit, event loop free during parsing, ingestion failure, stream
  failure and disconnect, null PATCH, login paths.
- The auditor's contract on the backend, checked in the kit suite that already covers the agents.
