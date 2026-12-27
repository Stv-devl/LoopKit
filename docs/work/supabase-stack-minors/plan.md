# Plan: supabase-stack-minors   (entry: docs/specs/supabase-stack-minors.md · research: docs/work/supabase-stack-minors/research.md · design: n/a)
Token profile: critical
Base: 97f6a41

## Pour toi (lecture 3 min)
Taille : grosse · Migration destructive : aucune migration

### Objectif
Un projet Supabase reçoit une règle de stack courte, d'accord avec celle du cœur. Les exemples du kit ne gardent plus un mot de passe en
mémoire, ne mélangent plus deux projets et ne perdent plus une réponse ou un document.

### Ce que ça touche
~~~
LoopKit/
├── install.sh                                        (~) prévient si un fichier de session e2e est déjà suivi par git
├── README.md                                         (~) nombre de lignes ajoutées par Supabase
├── .claude/
│   ├── agents/
│   │   ├── designer.md                               (~) que faire sans le skill frontend-design
│   │   ├── github.md                                 (~) une seule règle pour les fichiers avant suppression d'un worktree
│   │   └── security-auditor.md                       (~) cherche le vidage du cache au bon endroit
│   ├── commands/
│   │   ├── audit/security.md                         (~) ce que fait vraiment le ship
│   │   ├── kit/doctor.md                             (~) liste des contrôles à jour
│   │   ├── loop/design-system.md                     (~) quelle feuille de style
│   │   ├── loop/ship.md                              (~) efface le bon enregistrement de passe
│   │   ├── loop/small.md                             (~) non disponible sur un projet kit-local
│   │   └── stories/review.md                         (~) ne ressuscite plus une story finie
│   ├── hooks/
│   │   ├── kit-audit-surface.py                      (~) reconnaît le provider de session
│   │   ├── test-audit-surface.sh                     (~) tests
│   │   ├── test-install.sh                           (~) tests
│   │   ├── test-small-lane.sh                        (~) tests
│   │   └── test-workflow-contracts.sh                (~) tests
│   ├── scripts/small-dispatch-check.sh               (~) message de refus
│   └── skills/
│       ├── patterns/
│       │   ├── context.md                            (~) changement d'utilisateur dans un autre onglet, erreur brute non loguée
│       │   ├── forms.md                              (~) mutation de connexion montrée, mot de passe non gardé
│       │   ├── react-query.md                        (~) retour arrière optimiste sûr, données des loaders
│       │   └── zustand.md                            (~) store persisté lié à son propriétaire
│       └── templates/
│           ├── lib-core.md                           (~) renvois morts
│           └── tooling-config.md                     (~) renvoi mort
├── addons/
│   ├── fastapi/
│   │   ├── README.md                                 (~) installation manuelle, texte faux
│   │   ├── commands/backend/security.md              (~) commandes uv, échelle de gravité
│   │   ├── commands/database/migration.md            (~) SQL de la seule migration
│   │   ├── commands/refactor/clean-python.md         (~) scan sans correction automatique
│   │   ├── rules/07-backend.md                       (~) bon outil pour un await oublié
│   │   └── skills/
│   │       ├── patterns/
│   │       │   ├── fastapi-architecture.md           (~) modèles : cascade, longueurs, index
│   │       │   ├── fastapi-auth.md                   (~) mot de passe mal encodé, reset, tests
│   │       │   ├── file-upload.md                    (~) taille limitée dès la réception
│   │       │   ├── middleware.md                     (~) CORS dit juste
│   │       │   ├── pytest-backend.md                 (~) dépendances de dev, attendu d'un test
│   │       │   ├── rag-chat.md                       (~) conversation par projet, réponse sauvée d'abord
│   │       │   ├── rag-ingestion.md                  (~) état final d'un échec
│   │       │   └── sse-stream.md                     (~) erreur envoyée au client
│   │       └── templates/endpoint.md                 (~) index et cascade
│   ├── nextjs/
│   │   ├── README.md                                 (~) couverture
│   │   └── skills/
│   │       ├── patterns/
│   │       │   ├── nextjs-query-hydration.md         (~) chemins, phrase fausse
│   │       │   ├── nextjs-route-handlers.md          (~) chemins, schéma
│   │       │   ├── nextjs-server-actions.md          (~) chemins, schéma
│   │       │   └── nextjs-server-components.md       (~) chemins, paramètres d'URL validés
│   │       └── templates/
│   │           ├── nextjs-page.md                    (~) balise main, chemin
│   │           └── tooling-config.md                 (~) alias de test
│   └── supabase/
│       ├── README.md                                 (~) étapes et table des fichiers
│       ├── commands/database/migration.md            (~) pas de --yes sur la base distante
│       ├── functions/
│       │   ├── README.md                             (~) fonctions à écrire soi-même, exception verify_jwt
│       │   └── _shared/
│       │       ├── services/auth.service.ts          (~) ne renvoie plus l'erreur brute
│       │       ├── tests/shared.test.ts              (~) son test
│       │       └── utils/auth-helpers.ts             (~) un commentaire
│       ├── rules/01-stack.md                         (~) refaite, courte
│       ├── rules/06-database.md                      (~) droits par rôle
│       └── skills/
│           ├── patterns/
│           │   ├── edge-function.md                  (~) noms des variables de clés
│           │   ├── edge-function-auth.md             (~) ce qui n'est pas prouvé est dit
│           │   ├── edge-function-cron.md             (~) erreurs, clé en file d'attente
│           │   ├── edge-function-middlewares.md      (~) exception verify_jwt
│           │   ├── edge-function-webhooks.md         (~) taille du corps, erreurs, purge, refus logué
│           │   ├── msw-supabase.md                   (~) test qui échoue vraiment
│           │   ├── realtime.md                       (~) DELETE et canaux privés
│           │   ├── rls.md                            (~) raison juste, droits
│           │   ├── storage.md                        (~) sortie quand le fichier n'existe plus
│           │   └── supabase-client.md                (~) erreur brute, renvois
│           └── templates/migration.md                (~) défaut, verrou, contrôle des droits
└── docs/
    ├── ADAPTATION.md                                 (~) skill frontend-design déclaré
    ├── product/backlog.md                            (~) état de la passe
    ├── research-cache/fastapi.md                     (~) faits vérifiés
    ├── research-cache/python-async-data.md           (~) faits vérifiés
    ├── research-cache/python-tooling.md              (+) faits vérifiés
    ├── research-cache/settled.md                     (~) deux faits acquis
    ├── research-cache/supabase.md                    (~) faits vérifiés
    ├── research-cache/tanstack-query-v5.md           (~) faits vérifiés
    ├── specs/supabase-stack-minors.md                (+) le contrat
    └── work/supabase-stack-minors/                   (+) recherche, plan, bilan de chaque point, preuves
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification : le dépôt n'a pas de base. Du SQL d'exemple change dans les patterns (droits, purge).

### Pourquoi chaque ajout
- `python-tooling.md` : chaque affirmation sur un outil doit avoir sa source.
- Alternative écartée : ajouter un module partagé à l'addon Supabase pour limiter la taille d'un corps. L'exemple suffit, comme en passe 1.

### Comment tu testes
1. Installer le kit avec `--supabase` dans un dossier vide → `01-stack.md` tient en moins de 90 lignes, avec Motion et les patterns.
2. Ouvrir `docs/work/supabase-stack-minors/coverage.md` → chaque point de l'audit a son état : corrigé, déjà réglé ou laissé.

## Skips
- INTERFACE: SKIP, no screen. DB: SKIP, no database. Next.js and a real Supabase project: not run, as in the earlier passes; named in proof.md.
- F-20, F-25, F-32: gone. F-38: refuted. The CP3 query string after a sign-out: stated product choice. All four go in `coverage.md`.

## Write chain (sequential)
Every group: its suite cases first, seen red on today's text, then the text, then the group's cases green.
1. **Stack rule** (C1): SM1-SM2, IN120, then the rule, README figure, dead citations.
2. **Core session and cache** (C2): SM3-SM4 and the amended CP1 text case, A100, IN119, then the patterns, the auditor, the script, the installer.
3. **Supabase** (C3): SM5-SM7, then the texts.
4. **Next** (C4): SM8, then the texts.
5. **FastAPI** (C5): SM9-SM11, then the texts.
6. **Loop commands** (C6): SM12, D23 and WT25 amended, then the texts.
7. **Proof** (C7): throwaway apps; a snippet that fails is corrected in its text and its group rerun.
8. `coverage.md`, `proof.md`, then contracts suite, rules floor, doctor, lint. The full set runs once, from the review on.

## Parallel lots (inside this track, same tree)
none — fully sequential: every group edits `test-workflow-contracts.sh`.

## Track isolation
- Worktree: none, single track, on `feat/supabase-stack-minors` from main.
- Shared foundations touched: the installer, kit suites, loop commands, backlog.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| install.sh | Edit | C2 tracked session file |
| README.md | Edit | C1 floor figure |
| .claude/agents/designer.md | Edit | K-23 |
| .claude/agents/github.md | Edit | L-18 |
| .claude/agents/security-auditor.md | Edit | C2 |
| .claude/commands/audit/security.md | Edit | K-02 |
| .claude/commands/kit/doctor.md | Edit | K-17 |
| .claude/commands/loop/design-system.md | Edit | L-10 |
| .claude/commands/loop/ship.md | Edit | L-05, L-18 |
| .claude/commands/loop/small.md | Edit | L-13 |
| .claude/commands/stories/review.md | Edit | K-15 |
| .claude/hooks/kit-audit-surface.py | Edit | C2 session triggers |
| .claude/hooks/test-audit-surface.sh | Edit | A100 |
| .claude/hooks/test-install.sh | Edit | IN119, IN120 |
| .claude/hooks/test-small-lane.sh | Edit | D23 |
| .claude/hooks/test-workflow-contracts.sh | Edit | SM1-SM12, CP1, WT25 |
| .claude/scripts/small-dispatch-check.sh | Edit | L-13 message |
| .claude/skills/patterns/context.md | Edit | C2 |
| .claude/skills/patterns/forms.md | Edit | C2 |
| .claude/skills/patterns/react-query.md | Edit | C2 |
| .claude/skills/patterns/zustand.md | Edit | C2 |
| .claude/skills/templates/lib-core.md | Edit | C1 dead citations |
| .claude/skills/templates/tooling-config.md | Edit | C1 dead citation |
| addons/fastapi/README.md | Edit | F-23, F-33 |
| addons/fastapi/commands/backend/security.md | Edit | F-35, F-37 |
| addons/fastapi/commands/database/migration.md | Edit | F-18 |
| addons/fastapi/commands/refactor/clean-python.md | Edit | F-17 |
| addons/fastapi/rules/07-backend.md | Edit | F-36, within 290 lines |
| addons/fastapi/skills/patterns/fastapi-architecture.md | Edit | C5 models |
| addons/fastapi/skills/patterns/fastapi-auth.md | Edit | C5 |
| addons/fastapi/skills/patterns/file-upload.md | Edit | C5 |
| addons/fastapi/skills/patterns/middleware.md | Edit | F-22 |
| addons/fastapi/skills/patterns/pytest-backend.md | Edit | F-34, expected label |
| addons/fastapi/skills/patterns/rag-chat.md | Edit | C5 |
| addons/fastapi/skills/patterns/rag-ingestion.md | Edit | C5 |
| addons/fastapi/skills/patterns/sse-stream.md | Edit | F-31 |
| addons/fastapi/skills/templates/endpoint.md | Edit | C5 models |
| addons/nextjs/README.md | Edit | A-26 |
| addons/nextjs/skills/patterns/nextjs-query-hydration.md | Edit | A-14, A-27 |
| addons/nextjs/skills/patterns/nextjs-route-handlers.md | Edit | A-27, A-28 |
| addons/nextjs/skills/patterns/nextjs-server-actions.md | Edit | A-27, A-28 |
| addons/nextjs/skills/patterns/nextjs-server-components.md | Edit | A-27, A-29 |
| addons/nextjs/skills/templates/nextjs-page.md | Edit | A-27, A-30 |
| addons/nextjs/skills/templates/tooling-config.md | Edit | A-15 |
| addons/supabase/README.md | Edit | A-18, C-14, step 4 |
| addons/supabase/commands/database/migration.md | Edit | db pull, grants |
| addons/supabase/functions/README.md | Edit | "Not shipped" table (SB12), `verify_jwt` sentence |
| addons/supabase/functions/_shared/services/auth.service.ts | Edit | fixed text instead of the provider's message |
| addons/supabase/functions/_shared/tests/shared.test.ts | Edit | the case of that fixed text |
| addons/supabase/functions/_shared/utils/auth-helpers.ts | Edit | comment only |
| addons/supabase/skills/patterns/edge-function.md | Edit | home of the key variable names |
| addons/supabase/rules/01-stack.md | Edit | A-16, A-33, C-13 |
| addons/supabase/rules/06-database.md | Edit | grants, within its budget |
| addons/supabase/skills/patterns/edge-function-auth.md | Edit | C3 |
| addons/supabase/skills/patterns/edge-function-cron.md | Edit | C3 |
| addons/supabase/skills/patterns/edge-function-middlewares.md | Edit | C3 |
| addons/supabase/skills/patterns/edge-function-webhooks.md | Edit | C3 |
| addons/supabase/skills/patterns/msw-supabase.md | Edit | A-32 |
| addons/supabase/skills/patterns/realtime.md | Edit | A-09, A-23 |
| addons/supabase/skills/patterns/rls.md | Edit | A-18, A-31, grants |
| addons/supabase/skills/patterns/storage.md | Edit | C3 |
| addons/supabase/skills/patterns/supabase-client.md | Edit | A-23, C2 |
| addons/supabase/skills/templates/migration.md | Edit | A-11, A-18, A-19, grants check |
| docs/ADAPTATION.md | Edit | K-23 |
| docs/product/backlog.md | Edit | board |
| docs/research-cache/fastapi.md | Edit | sources |
| docs/research-cache/python-async-data.md | Edit | sources |
| docs/research-cache/python-tooling.md | Create | sources |
| docs/research-cache/settled.md | Edit | two rows |
| docs/research-cache/supabase.md | Edit | sources |
| docs/research-cache/tanstack-query-v5.md | Edit | sources |
| docs/specs/supabase-stack-minors.md | Create | contract |
| docs/work/supabase-stack-minors/ | Create | research, plan, coverage, proof, handoff |

Permission widening: none

## Contracts

### C1. The stack rule
`addons/supabase/rules/01-stack.md`, 90 lines at most, header `budget: <n> lines · addon +<n - 45>` with `<n>` the real ceiling:
the Next rule's shape. Shared rows word for word from the core table; the Backend row and `deno test` are Supabase's. The core's Motion,
version, "Some bail-outs are silent" and settled-facts paragraphs, word for word. The data-client table: `src/lib/supabase.ts`;
`*.gateway.ts`, bare `services.ts`, **and the composition root**; the FILL marker of the generated types. Then "API keys": the two-row table, the "which key
system" marker, one pointer to `edge-function.md` for the variable names. That pattern becomes their home: legacy pair and plural JSON
objects injected in deployed functions, singular names injected locally by the CLI, `supabase status`; it no longer points back to the
rule for them. Then "Patterns (read IF creating)": `supabase-client`, `rls`,
`storage`, `realtime`, `edge-function*`, `msw-supabase`.
The dropped facts and their homes are listed in `coverage.md`. "Vite 8 is ESM-only" and the per-rule lint rationale go to
`tooling-config.md` if they are not there. The three dead citations point to `.claude/guides/01-stack.md`, `05-testing.md` and
`docs/research-cache/settled.md`. `README.md` says what Supabase adds: the new allowance plus 115.

### C2. Session and cache
- **Password.** `forms.md` shows the login mutation: `useMutation({ mutationFn, gcTime: 0 })` with why: default 5 minutes after the page
  leaves, and `resetQueries()` never empties mutations. The previous error does not stay beside a new validation error: not in scope.
- **Raw error.** `signIn`, `signOut` and `getSession` (core and Supabase) hand `serviceError` a label, never the provider's object: Supabase
  `error.code ?? error.name`, core `error.name`. Same for the channel teardown log. The CP1 codes do not change.
- **Optimistic restore.** `onMutate` keeps what `setQueryData` returned, the optimistic value as stored; `onError` restores only if the
  cache still holds that very object. After a `clear()`, a `resetQueries()`, or once other values arrived, it does not, so nothing is
  written and `onSettled` refetches. The text claims no more than that: a refetch bringing equal values keeps the same object.
- **Another tab.** The core repository keeps `announced`, the user its subscribers were last given: `undefined` until the first
  successful read or the first `notify`, then moved by `notify` alone. A later `getSession`, whoever calls it (a guard included), that
  finds **another signed-in user** calls `notify` with it, unless an event was sent since that read started. A read that finds nobody
  notifies nothing: an expired session keeps the page, the cache and an unsaved form until the next guard, as today. The text keeps "signed out until the next event" for a failed boot read. `subscribeToAuthState` calls
  `getSession` on `visibilitychange` once visible, and removes that listener on unsubscribe. A failed read changes nothing. The provider
  block, pinned by CP1, does not change. The sentence "is not detected" is replaced and keeps CP1's needle "when the tab becomes
  visible". Supabase's client sends its own events; the text says they reach other tabs only if a source is found.
- **Loaders.** `react-query.md`: a loader warms the query cache; a page reads user rows from the query, never from `useLoaderData`, which
  the router keeps across a user change.
- **Persisted store.** `zustand.md` shows the block: a write saves the value with its `ownerId`, and the one hook that reads it returns
  the value only when `ownerId` is the `userId` of `useAuth()`. The owner is checked at each read, so no event and no caller is needed
  after a full reload. The sentence keeps CP1's needle "drops the state when" and says the old value stays in storage until the next write.
- **Auditor.** `security-auditor.md` looks in the provider's user-change branch, and at the mutation's `gcTime`.
- **Surface script.** `SESSION_TRIGGERS` gains `getBrowserQueryClient`, `<QueryClientProvider`, `onUserChange`, `resetUserStores`,
  `subscribeToAuthState`.
- **Installer.** After the ignore step, a target that is a git repository and tracks a file under an `e2e/.auth/` folder gets one warning
  naming each file and saying it stays tracked, with its session, until it is untracked and the session revoked. Nothing is changed.

### C3. Supabase
- **Webhook body.** The shown `provider-webhook-auth.ts` gains `readBody(req, maxBytes)`: refuses on `Content-Length`, then counts the
  bytes while reading and stops past the limit; `null` means too large and the handler answers 413. Stripe, GitHub, Slack and the generic
  handler use it. GitHub and Slack check that their secret is set and their signature header present before reading.
  The limit is a named constant per handler; no provider figure is stated without a source.
- **Raw error text.** A `failureLabel(error)` (the `code`, else the `name`), shown once in `_shared/utils/failure-label.ts`, is what
  `p_error`, `last_error` and `email_queue.error` store. The log line above each keeps the full error through `secureLogger`, and the
  "Events set aside" text says to read it by event id. `readBody` and `failureLabel` are added to the "Not shipped" table of
  `functions/README.md` (SB12). The shipped `auth.service.ts` returns a fixed text beside its `code`, never the provider's message.
- **Retention.** One SQL block purges done rows of `webhook_events`, `webhook_retry_queue` and `email_queue`, run by pg_cron as the role
  that owns the tables: `service_role` keeps no DELETE. Failed and `sending` rows are kept.
- **Statements added:** table names reused with another shape; events can arrive out of order; the refused drain is logged, and a cron
  run says "succeeded" whatever the answer, read in `net._http_response`; `net.http_request_queue` holds the key until sent; the drain
  is the `verify_jwt = true` exception in the checklist, middlewares, auth pattern, `functions/README.md` and helper comment.
- **`trustRoleClaim`.** The text says the option relies on the gateway having checked that very token, that no documentation says what it
  does when a valid key is sent on `apikey` beside a forged bearer, and to prefer the key or the scheduler token. No code change.
- **Grants.** `06-database.md`, `rls.md`, `supabase-client.md` (pointer), the migration command and the template's post-deploy checks:
  grants per role and per verb, `service_role` included, nothing to `anon` by default; one query lists them.
- **Storage.** "Already gone" is told apart by looking the object up with a role the policies do not limit; absent there, the row may go.
- **Realtime, RLS, migration, msw, client, README:** the fixes of research's table. Private channel shown with its two policies and
  `setAuth()`. `CREATE INDEX` "blocks writes, reads go on", no lock name.
- **`db pull`:** `--yes` goes; the text says the command also writes the remote migration history and the user confirms it.

### C4. Next
Research's table. The `server-only` alias is in `vitest.config.mts` only, exact match, onto an empty module of the test folder; the text
says why never in tsconfig. A-14: the aside is deleted. A-28: `types/schemas.ts` in both files. A-29: a Zod schema that takes the first
value of an array. A-30: one `<main>`, in the root layout.

### C5. FastAPI
- **Chat.** `get_conversation(db, tenant_id, project_id, conversation_id)`, shown, raising `NotFoundError`; the text says a private
  conversation also filters on `user_id`. The assistant message is saved and committed right after the last token, before the side
  extraction is awaited; `model_dump(mode="json")` and `sse(...)` run inside the protected block. FA7 and FA11 stay as they are.
- **Ingestion.** `error_message` holds the exception's type; `mark_failed` also deletes the chunks and sets `chunk_count` to 0. The
  claim paragraph says a vector delete that raises puts the row in `error` and commits. `updated_at` is named beside `ingested_at`. One
  sentence says a user can hold every parse slot, and to cap per tenant if that matters.
- **Upload.** `max_body_size` on the app or the route, refused with 413 while the body arrives; versions run: FastAPI 0.168.5.
- **Auth.** Both password helpers go through one encoder that refuses text UTF-8 cannot carry: `InvalidInputError` when hashing, one
  real check then `False` when verifying. The reset route is shown: limiter per IP and per email, the mail in a `BackgroundTasks`. Tests
  added: inactive user, 429, one hash check for an unknown email, unencodable password. The route-walk text names its two blind spots:
  `app.frontend()` and a websocket's own dependency.
- **Models.** `ondelete` on the tenant and project keys, a length on every string key, an index led by `project_id`, per `06-database.md`.
- **F rows** of research's table. `07-backend.md` stays at 290 lines or fewer.

### C6. Loop commands
Research's table. K-15: only `Draft` stories become `Approved`, and only they get a `READY` line; a story dropped in the run gets its
`DROPPED` line whatever its earlier status. RP7's needle stays. L-05: `--clear` runs in the pass's tree
before it is left. L-13: refusal and prompt say `/loop:small` is not available on a kit-local project and name `/loop:spec`.
L-18: `ship.md` owns the rule (list the ignored files, then remove), `github.md` points to it.

### C7. Proof
Two throwaway apps outside the repository, blocks copied as written. React (Vitest, `tsc`): login mutation; restore after `clear()`, after
`resetQueries()` and for the same user; other tab: a guard's `getSession` returns B while the provider holds A, the visibility check, a
sign-in landing during the read, a failed read, a read that finds nobody while the provider holds A; persisted store after a boot read with no event. FastAPI (a `postgres` container): chat,
`mark_failed`, auth and its tests, upload limit, progress stream. Deno: `readBody`, `failureLabel`, the handlers, and the addon's own
`deno test`. The SQL of the purge and of the grants query runs on the same container. Each case seen green, then red with the old text. What was not run is named in `proof.md`.

## Test plan (gate — validated by the user before EXECUTE)
No test-first layer: the repository ships no `utils`, `mapper`, `repository` or `services` module. The cases are kit suite cases.

### Reproduction, and behaviour kept — `.claude/hooks/test-workflow-contracts.sh`
- [ ] SM1 the Supabase stack rule carries the Motion/GSAP rule, the composition root and the settled-facts pointer, and shares the core's rows
- [ ] SM2 the Supabase stack rule routes to every Supabase pattern, claims nothing "verbatim from the core", fits 90 lines, and `edge-function.md` holds every key variable name
- [ ] SM3 the shown login mutation keeps no password after the page, no shown sign-in, sign-out or session read logs the provider's error object, and the security auditor looks at the provider and at `gcTime`
- [ ] SM4 the optimistic restore checks the value in the cache, the repository compares a session read with the user its subscribers were last given, loaders and persisted stores have their rule
- [ ] SM5 no shown webhook handler reads a body without a limit, no shown or shipped Supabase code stores or returns a raw error text
- [ ] SM6 the drain logs a refusal, the purge needs no DELETE grant, `verify_jwt` names its exception in the five texts, `db pull` has no `--yes`, and the webhook text warns about event order, reused table names and the key kept by pg_net
- [ ] SM7 the realtime, RLS, lock and grant texts say what the sources say, the storage row has a way out, `trustRoleClaim` is said to be unproved, and the old sentences are gone
- [ ] SM8 the Next examples validate `searchParams`, import from `services/`, have one main landmark, and alias `server-only` in Vitest only
- [ ] SM9 the shown chat looks its conversation up by tenant and project, and saves the answer before the side extraction
- [ ] SM10 a failed ingestion leaves no chunk and no raw exception text
- [ ] SM11 the login, reset, upload, progress and tooling texts are the corrected ones, the shown models have `ondelete`, lengths and the `project_id` index, and the old sentences are gone
- [ ] SM12 the loop commands: ship clears the record before leaving the tree, a stories review promotes drafts only, one rule for ignored files
### `.claude/hooks/test-audit-surface.sh`
- [ ] A100 a change to the provider key, `getBrowserQueryClient` or `resetUserStores` selects the session surface; an unrelated provider does not
### `.claude/hooks/test-install.sh`
- [ ] IN119 a target that tracks an e2e session file is warned with its path and left unchanged; one that does not is told nothing
- [ ] IN120 a `--supabase` install has the new stack rule, and the doctor finds nothing wrong with it beyond the markers to fill

### Existing cases rewritten
- CP1 (text part): "another user signed in from another tab is not detected" becomes the new behaviour's sentence.
- D23 and WT25: the refusal names `/loop:spec` instead of the fork command.
- RP6 (from deps-audit): the needle `pip list --outdated` becomes `uv tree --outdated`.
- The expected message in `pytest-backend.md`'s shown test: `RuntimeError`, without the text.

## Vigilance (carried from research)
- The Supabase rule keeps `22.13` and "some bail-outs are silent"; its header matches the core's arithmetic.
- The `server-only` alias never reaches tsconfig.
- The `WITH CHECK` clause stays; only its reason changes.
- No text states what the gateway does with a forged bearer beside a valid key.
- A stored label never costs the log its detail.
- The other-tab check never undoes a sign-in that lands while it reads.
- The optimistic restore still works for the same user.
- The chat still sends one `done`, with no `yield` in a `finally`.
- `07-backend.md` does not grow.
- A session read that differs from the announced user notifies once: no loop with the guards that `onAuthEvent` re-runs.
- A `failureLabel` of `Error` is useless alone: the text sends the reader to the log by event id.
- `github.md`, `ship.md`: no file is lost that the user was not shown.

## Acceptance criteria (carried from the entry artifact)
- [ ] The Supabase stack rule and the core one agree on every shared row and rule; what differs is Supabase's own. A suite case fails if
      the Motion/GSAP rule, the composition root or the settled-facts pointer disappears from it.
- [ ] The rule loads fewer lines than today's 148, its budget header matches, and `/kit:doctor` is green on a project installed with
      `--supabase`.
- [ ] Nothing the old rule alone said is lost: each removed fact is either in the core rule, in a guide or pattern the new rule names,
      or listed as dropped with its reason.
- [ ] Every id and follow-up listed IN ends in one of three states, in one table: fixed (where), already gone (evidence), or left with a
      reason. None is silently missing.
- [ ] After the shown sign-in, no password stays readable in the mutation cache, and the shown code logs no raw provider error.
- [ ] The shown chat never reads or creates a conversation under a project the caller's tenant does not own, and a conversation of
      another project is not found.
- [ ] A finished chat answer is saved even when a side extraction fails, and a failed or concurrent re-ingestion has a stated end state.
- [ ] No shown code stores or returns a raw exception text, or reads an unbounded webhook body before it can refuse it.
- [ ] Every library or platform claim changed here is backed by a settled fact, a cache file or a documented source read in this pass.
- [ ] Changed executable examples were run or type-checked, and the ones that were not are named.
- [ ] Each security or data fix has a suite case that fails if the old advice returns.
- [ ] Full kit suites, kit-lint and `/kit:doctor` are green.

## Plan critic
- pass 1: completeness 80, quality 74; 5 Majors, 6 Minors, all accepted and rewritten (route-plan-1.json)
- pass 2: completeness 96, quality 91; 11 of 11 fixed, 4 Minors folded into C2
- surviving blockers: none

## Gate
- 2026-12-26 go
- Contract: as written
