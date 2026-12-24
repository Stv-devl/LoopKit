# Plan: fastapi-patterns-security   (entry: docs/specs/fastapi-patterns-security.md · research: docs/work/fastapi-patterns-security/research.md · design: n/a)
Token profile: critical
Base: f272b5a1a72abd3e909b7724d451913e2bff940b

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Les skills FastAPI du kit arrêtent d'apprendre à l'agent un secret JWT faible, un accès aux données d'un autre
client, et des documents ou des réponses de chat qui restent bloqués. L'audit de sécurité avant commit couvre enfin
le backend Python.

### Ce que ça touche
~~~
LoopKit/
├── .claude/
│   ├── agents/security-auditor.md                  (~) audite le backend FastAPI au lieu de le décliner
│   ├── commands/audit/security.md                  (~) ne renvoie plus tout le backend ailleurs
│   └── hooks/test-workflow-contracts.sh            (~) cas FA : échouent si un mauvais conseil revient
├── addons/fastapi/
│   ├── README.md                                   (~) table des fichiers et pièges, à jour
│   ├── commands/backend/
│   │   ├── middleware.md                           (~) dit que le login a sa propre limite
│   │   ├── service.md                              (~) une phrase devenue fausse
│   │   └── sse-stream.md                           (~) même format d'événements que le chat, nettoyage
│   ├── rules/07-backend.md                         (~) une ligne : retire une fonction qui n'existe pas
│   └── skills/
│       ├── patterns/
│       │   ├── config-settings.md                  (~) secret refusé s'il est faible, tests qui prouvent
│       │   ├── fastapi-architecture.md             (~) session et modèles de base montrés une fois
│       │   ├── fastapi-auth.md                     (~) tokens, login, limite d'essais, mot de passe long
│       │   ├── file-upload.md                      (~) document rattaché à son client
│       │   ├── pytest-backend.md                   (~) tests sur la même session que l'appli
│       │   ├── rag-chat.md                         (~) erreur puis fin, une seule fois
│       │   └── rag-ingestion.md                    (~) lecture des PDF à part, échec toujours enregistré
│       └── templates/endpoint.md                   (~) projet parent vérifié, champ vide refusé, tests
└── docs/
    ├── product/backlog.md                          (~) ligne de la passe
    ├── research-cache/python-async-data.md         (+) faits vérifiés sur les bibliothèques
    ├── research-cache/python-auth-config.md        (+) idem
    ├── specs/fastapi-patterns-security.md          (+) le contrat
    └── work/fastapi-patterns-security/             (+) recherche, plan, preuve
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune base dans le kit. Dans les exemples donnés aux projets :

| Table | Colonne | Statut |
| --- | --- | --- |
| documents | tenant_id | ~ modif (avant : jamais rempli à l'upload) |

Aucune donnée existante n'est touchée : tes projets déjà installés gardent leur code.

### Pourquoi chaque ajout
- `core/database.py` montré : critère « montré une fois » ; il était importé partout et décrit nulle part.
- Processus séparé pour lire les PDF : critère « une autre requête est servie pendant la lecture » ; la bibliothèque PDF interdit les threads.
- Petit limiteur d'essais au login, sans dépendance : F-24 ; il compte par processus, et le texte le dit.
- Classe d'erreur 429 : le limiteur en a besoin pour répondre autre chose que 500.
- Test « chaque route demande un utilisateur » : critère sur l'affirmation fausse, il remplace la phrase par un vrai contrôle.
- Alternative écartée : la bibliothèque slowapi. Elle se dit elle-même en version alpha.

### Comment tu testes
1. Remets `JWTError` dans `fastapi-auth.md` et lance `bash .claude/hooks/test-workflow-contracts.sh` → FA4 échoue.
2. Lis `docs/work/fastapi-patterns-security/proof.md` → sorties réelles des exemples sur FastAPI, Postgres et Qdrant.

## Skips
- INTERFACE: SKIP, no screen. DB: SKIP, the kit has no database. Backend: SKIP, kit documentation.
- TS/Python test-first layers: SKIP, no such module. The kit's own cycle applies: suite case first, red observed, then the prompt.
- Codex: SKIP, its sandbox fails on this machine (bwrap); inline.
- Addon hooks: untouched.
- Follow-ups, not here: `vector_client.search` removed from recent qdrant-client (rag-chat, architecture); disk writes on the
  loop during an upload; `history[:-1]`; the two upload routes that differ; 413 vs 422; the stale wording findings (pass 5).

## Write chain (sequential)
1. RED: append the FA block to `test-workflow-contracts.sh` after the SB check, before the final `echo`. Run it; record the ids
   that fail. Every assertion is red on today's text on its own, except those marked "stays".
2. `patterns/config-settings.md` (Contract 1). FA1, FA2.
3. `patterns/fastapi-architecture.md` (Contracts 2, 3, 5). FA3, FA5.
4. `patterns/fastapi-auth.md`, `commands/backend/middleware.md` (Contracts 3, 4). FA3, FA4, FA6.
5. `templates/endpoint.md` (Contract 5). FA7, FA8.
6. `patterns/pytest-backend.md`, `patterns/file-upload.md` (Contracts 2, 6). FA5, FA9.
7. `patterns/rag-ingestion.md` (Contract 6). FA9, FA10.
8. `patterns/rag-chat.md`, `commands/backend/sse-stream.md` (Contract 7). FA11.
9. `security-auditor.md`, `audit/security.md` (Contract 8). FA12.
10. `rules/07-backend.md` (line 85, no line added), `README.md`: whatever 2 to 9 made false.
11. Proof run (V1 to V12) on the snippets as written; fix the files, never the extract. Write `proof.md`.
12. Refactor under green: remove prose left twice.
13. `.claude/scripts/kit-suites.sh` in the background, `kit-lint.sh`, `kit-doctor.py`: green before the review.

## Parallel lots (inside this track, same tree)
none — fully sequential (names and citations cross every file).

## Track isolation
- Worktree: none, single track, on `feat/fastapi-patterns-security`.
- Shared foundations touched: the kit suites, the security-auditor agent, backlog.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/agents/security-auditor.md | Edit | backend surfaces |
| .claude/commands/audit/security.md | Edit | who audits the backend |
| .claude/hooks/test-workflow-contracts.sh | Edit | FA1 to FA12 |
| addons/fastapi/README.md | Edit | file table, pitfalls |
| addons/fastapi/commands/backend/middleware.md | Edit | login exception |
| addons/fastapi/commands/backend/service.md | Edit | one line made false (request session), added during EXECUTE |
| addons/fastapi/commands/backend/sse-stream.md | Edit | shared envelope, cleanup |
| addons/fastapi/rules/07-backend.md | Edit | deps.py line |
| addons/fastapi/skills/patterns/config-settings.md | Edit | Contract 1 |
| addons/fastapi/skills/patterns/fastapi-architecture.md | Edit | Contracts 2, 3, 5 |
| addons/fastapi/skills/patterns/fastapi-auth.md | Edit | Contracts 3, 4 |
| addons/fastapi/skills/patterns/file-upload.md | Edit | Contract 6 |
| addons/fastapi/skills/patterns/pytest-backend.md | Edit | Contract 2, 6 |
| addons/fastapi/skills/patterns/rag-chat.md | Edit | Contract 7 |
| addons/fastapi/skills/patterns/rag-ingestion.md | Edit | Contract 6 |
| addons/fastapi/skills/templates/endpoint.md | Edit | Contract 5 |
| docs/product/backlog.md | Edit | board line (includes the uncommitted supabase-webhook-security SHIPPED edit) |
| docs/research-cache/python-async-data.md | Create | written by research |
| docs/research-cache/python-auth-config.md | Create | written by research |
| docs/specs/fastapi-patterns-security.md | Create | contract |
| docs/work/fastapi-patterns-security/ | Create | research, plan, proof, route files |

`docs/measurements/token-audit-2026-12-21.md` and `context-audit-2026-12-21.md` are untracked and not ours: never staged.

Permission widening: none

## Contracts
What the skills must say. Every changed snippet opens with its path (`# app/core/database.py`), carries its imports, and holds no `Any`.

1. **Config.** `Settings` gains `env_ignore_empty=True` (a blank required variable is missing) and `hide_input_in_errors=True` (a
   refused secret is not printed at startup). The secret validator also refuses `#` and any whitespace; one message:
   `jwt_secret_key must be a real secret: 32+ characters, no space, no '#'`. `.env.example`: no comment on a line that holds a key. Tests: a
   fixture sets every required variable, each test calls `Settings(_env_file=None)`, matches its guard's message, and one test
   accepts the valid configuration. The text says why the comment is on its own line, with no version promise beyond the cache.
2. **Database module, shown once** in `fastapi-architecture.md`. `core/database.py`: `engine`, `create_session_factory(engine)` with
   `expire_on_commit=False`, `async_session`. `models/base.py`: `Base`, `TenantMixin`, `TimestampMixin`, `uuid4_str`; `Base` is
   imported from there everywhere. The text says when a refresh is still needed: a column with `onupdate`, after an UPDATE; and that
   a rollback expires every loaded row. The conftest sets the required environment before importing `app`, builds its sessions
   with `create_session_factory`, and gives the user a real hash computed once. It agrees with the xdist section.
3. **Identity, defined once** in `fastapi-auth.md`: `api/deps.py` in an order that imports (`get_db`, `DbSession`, `get_current_user`,
   `CurrentUser`, `get_admin_user`, `AdminUser`). `fastapi-architecture.md` keeps a pointer, no copy. The "no session either"
   claim goes; in its place, a test walks `app.routes` and fails on any route without `get_current_user` that is not in an explicit
   public list. `rules/07-backend.md:85` stops naming `get_current_tenant`.
4. **Tokens, passwords, login.** PyJWT: `import jwt`, `jwt.InvalidTokenError`, `.get_secret_value()`, required claims `exp`, `type`,
   `user_id`, `tenant_id`; `decode_token(token, expected_type="access")` returns a typed claims object; access and refresh tokens are
   both created by a shown function. `hash_password` refuses more than 72 bytes (`InvalidInputError`, 422), counted on the encoded
   text; `verify_password` returns False on such a value after one real check, on bcrypt 4 and 5. Login: one hash check on
   every path, against a dummy hash built once by `hash_password`, off the event loop; one message. `core/rate_limit.py`: a
   sliding-window limiter with a bounded number of keys, used by the login route per IP and per email, answering 429 through
   `RateLimitedError` (`RATE_LIMITED` in `STATUS_MAP`). The text states: per process, so behind several workers it needs a shared store;
   the client address is the proxy's unless the server is told to trust it. `middleware.md` says login has no identity yet and
   points there.
5. **Endpoint template.** `create` reads the parent through `project_service.get_by_id(db, tenant_id, project_id)`, shown in
   `fastapi-architecture.md`, before the insert: 404 otherwise. The reverse side of the relation is given for `Project`. `name` and
   `status` refuse an explicit null (422); `description` accepts it; same for `ProjectUpdate.name`. Routes return the ORM type with
   `response_model`; lists build their items with `model_validate`. Test section: parent of another tenant (404, no row), own
   parent, another tenant's row, null on `name`, null on `description`.
6. **Upload and ingestion.** The `Document` row carries `tenant_id`; the returned row is refreshed after the size update. Parsing and
   chunking run in a process pool (`spawn`, small fixed size, created on first use, thrown away and rebuilt when broken, shut down by the
   app's `lifespan`); the parsing functions are module-level and import no app settings. `project_id` is passed to `index_chunks`, shown
   whole. `run_ingestion` calls an inner function; on `Exception` the inner session is already closed and rolled back, then two
   steps run one after the other, each with its own `try` and its own log: `mark_failed` opens a new session, re-reads the row by id and
   tenant, writes `error` and the message, commits (row gone = logged, nothing written); then the vectors of that document are
   deleted **whatever `mark_failed` did**: row gone, status write failed, or done. An exception raised at any point
   reaches both steps, the first read included; both filter on the id and the tenant, so they cannot touch another tenant's data. Only a
   row not found or a detected tenant mismatch, which raise nothing, are logged and return without them. `delete_document_vectors(tenant_id, document_id)`
   filters on both keys, is shared with the delete flow, and waits for the result. The status table matches the code (`ready`
   with 0 chunks for a type that is not indexed). One paragraph: a killed worker still leaves `processing`, how to list those rows and
   run them again. "Same transaction boundary" goes. The ingestion test patches the pipeline's session factory, creates its
   document, and covers success and failure; the delete test gets a body.
7. **Chat stream.** `chat_stream` wraps an inner generator with `contextlib.aclosing`: on `Exception`, log and one `error` frame; then one
   `done`, on both normal paths, never in a `finally`. The search keeps no separate error path. The inner generator cancels the
   side task in a `finally` with a plain `cancel()`: no `await`, no `yield`. The text says `CancelledError` and `GeneratorExit` pass through
   `except Exception`; that the request session outlives the stream from FastAPI 0.118 only, else the generator opens its own; and
   replaces "persist from a `finally`" by a task that does not live on the stream. `rag-chat.md` and `sse-stream.md`: same envelope, each lists its
   own events.
8. **Auditor.** "Backend surfaces": when `.claude/commands/backend/security.md` exists, the Python files are in scope. For each
   assigned surface the auditor also reads `07-backend.md`, `06-database.md` and the matching sections of that file, as a checklist, without running
   the command: `authz` → Authorization, Isolation; `session` → Authentication; `input-output` → Input, LLM-specific; `secrets` and
   `data-exposure` → Configuration; `supply-chain` → Dependencies. Front-end checks stay. A Python backend without the addon is audited
   with the generic checklist, and the report says so. `audit/security.md` says the same in one sentence.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — none in the TS/Python sense
No frozen layer. The kit suite below is written and seen red before each prompt changes.

#### .claude/hooks/test-workflow-contracts.sh
**Reproduction** (each fails on today's text)
- [ ] FA1 in `.env.example` no line holding a key also holds a comment, and the validator refuses `#` and whitespace
- [ ] FA2 the config tests set the three required secrets, never call `Settings()` bare, and every refusal has a `match`
- [ ] FA3 one definition of `get_current_user` in the whole addon, it checks `is_active`; no file says a route without `CurrentUser` has no session; the route-walk test is shown
- [ ] FA4 no `JWTError`, `decode_jwt` or bare `settings.jwt_secret_key` in a jwt call; the 72-byte limit is counted on bytes and refused; login checks a dummy hash built by `hash_password`
- [ ] FA5 `core/database.py` is shown once with `expire_on_commit=False`; `Base` is imported from `app.models.base` everywhere; the conftest uses the shared factory
- [ ] FA6 the login route calls the limiter, `RATE_LIMITED` is in the status map, and no text points to middleware notes that do not exist
- [ ] FA7 the endpoint template reads the parent under the tenant before it builds the row, and shows the cross-tenant test
- [ ] FA8 an explicit null on `name` and `status` is refused; no route annotated `-> FeatureResponse` returns a service result
- [ ] FA9 the `Document` row is created with `tenant_id`; `index_chunks` receives `project_id`; every vector delete filters on both keys
- [ ] FA10 parsing runs in the process pool; the failure path re-reads the row and commits the status, then deletes the vectors in a separate `try`
- [ ] FA11 `chat_stream` yields `done` once, outside any `finally`, after an `except Exception` that yields `error`; the side task is cancelled
- [ ] FA12 the auditor no longer declares the backend out of scope and names the three files it reads for it
Each negative check reads whole paragraphs with wrapped lines joined, last segment included.

### Test-after — one-off proof, recorded in docs/work/fastapi-patterns-security/proof.md
Snippets extracted as written, in a uv environment in the scratchpad, on a throwaway `postgres:17` container, a real uvicorn, and
qdrant-client's in-memory store. The harness adds only what a project supplies (Tenant, User, Document, Chunk models, a fake model provider).
Not wired in CI.
- [ ] V1 config: the documented `.env.example` copied as is = refused on the JWT secret, on python-dotenv 1.2.2 and the latest; `#`, a space, short, "change" = refused; valid = accepted; the refused value is not in the error text
- [ ] V2 config tests as written pass, and each fails when its guard is removed
- [ ] V3 every changed snippet imports; `ruff check` and `mypy app` pass; the addon's two write hooks accept each file
- [ ] V4 sessions on Postgres: a row read after commit, after an UPDATE with refresh; the documented failure without `expire_on_commit=False` reproduced
- [ ] V5 tokens: valid, expired, wrong signature, missing claim, refresh used as access, inactive user, no header = 401
- [ ] V6 passwords: 72 and 73 bytes, multi-byte characters, on bcrypt 4 and 5; login with an unknown email, a wrong password and a too long one = one hash check each, same answer
- [ ] V7 limiter: blocked after the limit per email and per IP, open again after the window, key count bounded
- [ ] V8 endpoint tests as written pass; the cross-tenant one fails when the parent check is removed; null on `name` = 422; the route-walk test fails when a route loses its dependency
- [ ] V9 while a slow file is parsed, `/health` answers in under 200 ms; a crashed worker = that document in error, the next one succeeds; clean shutdown
- [ ] V10 ingestion: success; database error on the first read, then the database answers again; database error on the chunks insert; provider error after a first batch of vectors; cleanup failing = `error` with a message each time, and no vector left except when the cleanup itself fails (logged); document deleted while it is ingested = no vector left; status write failing too = logged, no vector left; wrong tenant = nothing changed
- [ ] V11 chat: normal order; failure in the search, before the first token and in the middle = one `error`, then one `done`; a real client that hangs up = side task cancelled within 2 s, no `RuntimeError` in the log
- [ ] V12 upload then ingestion through HTTP, delete removes the row, the file and the vectors; the ingestion and delete tests as written pass

## Vigilance (carried from research)
- `expire_on_commit=False` covers neither a rollback nor an `onupdate` column: the text says both.
- No path of the ingestion error handling leaves `processing` while the database answers.
- The vector cleanup runs after the status attempt, whatever its result, and cannot undo it.
- Null is refused, and run, on `FeatureUpdate.name`, `FeatureUpdate.status` and `ProjectUpdate.name`.
- `RateLimitedError` and `RATE_LIMITED` go in fastapi-architecture.md; the pool shutdown goes in the one `lifespan` of config-settings.md.
- `proof.md` lists every stub the harness supplied.
- The recovery paragraph covers `error` rows whose vectors could not be deleted, and a re-run deletes the old vectors first.
- Each refused secret breaks exactly one sub-check, removed one by one in V2; `match` is a literal prefix, not a raw `32+`.
- V3 runs with only the mypy configuration the addon shows; a plugin it needs is shown in a skill.
- file-upload.md uses `project_service.get_by_id` and the `response_model` shape.
- Pool edges: a rebuild checks it discards the pool that broke, a parse has a timeout; the text says a crash also fails the documents parsed at the same time.
- Page rendering for OCR goes through the pool too.
- The reset token, which has no `tenant_id`, can still be decoded as the text shows it.
- The login limiter is reset between tests.
- The route-walk test looks through nested dependencies: an admin-only route passes.
- Deleting a project that has features cascades (`passive_deletes`); the relation's type names are imported under `TYPE_CHECKING`.
- The text says 401 on a missing header holds from FastAPI 0.122, 403 before.
- The delete flow's text names the window where an ingestion that succeeds during a delete leaves vectors, and what finds them.
- V11 hangs up both while waiting on the model and while suspended at a `yield`.
- A tenant mismatch is logged as an error and changes nothing.
- Pool: `spawn`, picklable arguments and results, rebuilt after a crash, one shutdown; workers do not import the settings or the engine.
- `done` exactly once, never from a `finally`; no `yield` or `await` in the cleanup.
- Nothing swallows `CancelledError`.
- Each guard test excludes every other cause of `ValidationError`.
- The dummy hash comes from `hash_password`, with the real cost.
- The password limit counts bytes; users whose old hash came from a truncated password are mentioned.
- Null refused on NOT NULL columns only.
- The limiter states its limits (per process, proxy address, an attacker can lock an email for one window) and its memory is bounded.
- The auditor claims the backend only when the addon is there, and keeps its front-end checks.
- `rules/07-backend.md` stays at 284 lines, budget line unchanged. No `FILL` marker in a skill.
- Pinned strings kept: `test_b1_`, `test_b<n>_`, README headings 3 to 5 and 8, security-auditor.md command-shape lines.
- Prose lists (statuses, events, file table) match the code after the change.
- Each FA assertion was seen red on its own, or is marked "stays"; the block has its own `PK_FAIL` exit check.
- External claims carry what the cache proves: no promise on a single PDF thread, no slowapi compatibility claim.
- Full suites, kit-lint and doctor ran before review.

## Acceptance criteria (carried from the entry artifact)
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

## Open questions, proposed answers
1. Login rate limit → a short limiter in the pattern, no dependency, its limits stated. slowapi calls itself alpha. Decides FA6, V7.
2. PDF parsing → a process pool, the only way the PDF library documents. Decides FA10, V9.
3. A worker killed during an ingestion → one paragraph on listing and re-running those rows; no new job. Decides nothing in the cases.

## Plan critic
- completeness: 96
- quality: 94
- surviving blockers: none

## Gate
- 2026-12-22 go
- Contract: as written
- Login rate limit → a short limiter in the pattern, no dependency, its limits stated
- PDF parsing → a process pool
- A worker killed during an ingestion → one paragraph on listing and re-running those rows, no new job
- Changed by review round 1, after the go, for the PR reader: Contract 8, `authz` also reads Configuration (the ship never selects
  `secrets` or `data-exposure`); Contract 6, one single-process pool per slot, so a crash or a timeout only fails its own document
