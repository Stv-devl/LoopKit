# Plan: supabase-webhook-security   (entry: docs/specs/supabase-webhook-security.md · research: docs/work/supabase-webhook-security/research.md · design: n/a)
Token profile: critical
Base: 9676a2594a98f91b93163776e3dcd8d7fbef7257

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Les skills Supabase du kit arrêtent d'apprendre à l'agent des webhooks et des crons ouverts à n'importe
qui, et des traitements qui perdent ou répètent des événements. Chaque sujet n'est plus décrit que dans un
seul fichier.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/
│   ├── test-workflow-contracts.sh                  (~) cas SB : échouent si un mauvais conseil revient
│   └── test-install.sh                             (~) cas IN103 : la réinstallation remplace les anciens fichiers
├── addons/supabase/
│   ├── README.md                                   (~) table des fichiers, helpers non livrés
│   ├── functions/README.md                         (~) helpers non livrés, à jour
│   └── skills/
│       ├── patterns/
│       │   ├── api-tests.md                        (~) réduit à un renvoi
│       │   ├── edge-function.md                    (~) authentification avant validation
│       │   ├── edge-function-auth.md               (~) plus de rôle forgeable pour le scheduler
│       │   ├── edge-function-cron.md               (~) jeton seul, envoi d'emails sans doublon en boucle, droits
│       │   ├── edge-function-tests.md              (~) reçoit api-tests, exemples qui passent vraiment
│       │   ├── edge-function-webhooks.md           (~) reçoit le modèle webhook, corrigé
│       │   └── storage.md                          (~) règle de suppression, échec si rien n'est supprimé
│       └── templates/
│           ├── migration.md                        (~) droits (GRANT) dans le modèle
│           └── webhook.md                          (~) réduit à un renvoi
└── docs/
    ├── measurements/skills-audit-2026-12-21.md     (+) l'audit, passe par passe
    ├── product/backlog.md                          (~) ligne de cette passe
    ├── research-cache/supabase.md                  (~) règles Supabase relues
    ├── research-cache/webhook-providers.md         (+) règles Stripe, Slack, GitHub
    ├── specs/supabase-webhook-security.md          (+) le contrat
    └── work/supabase-webhook-security/             (+) recherche, plan, preuves
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune base dans le kit. Dans les exemples SQL donnés aux projets :

| Table | Colonne | Statut |
| --- | --- | --- |
| webhook_events | provider + id (PK), status, claim_token, claimed_at, last_error | ~ modif (avant : id seul, « vu » dès l'arrivée) |
| webhook_retry_queue | provider + event_id UNIQUE, failed_at | + ajout |
| email_queue | status « sending », claimed_at | + ajout, table enfin montrée |

Aucune donnée existante n'est touchée : tes projets déjà installés gardent leur code.

### Pourquoi chaque ajout
- Fonction SQL de réservation : critère « deux livraisons en même temps » ; un simple insert puis traitement perd l'événement si le traitement échoue.
- File d'attente avant toute réponse pour GitHub et Slack : GitHub ne renvoie jamais un webhook échoué et Slack arrête après 5 minutes. L'événement est rangé, puis une tâche planifiée (obligatoire pour ces deux-là) le traite.
- `failed_at` : critère « un événement à bout de tentatives n'est plus repris ».
- Cas SB et IN103 : critère « une suite du kit devient rouge si le texte revient ».
- Alternative écartée : livrer ces helpers comme vrai code dans l'addon. Plus sûr, mais hors périmètre.

### Comment tu testes
1. Remets « bootstrap mode » dans `edge-function-webhooks.md` et lance `bash .claude/hooks/test-workflow-contracts.sh` → SB1 échoue.
2. Lis `docs/work/supabase-webhook-security/proof.md` → sorties réelles de Postgres et de Deno sur les exemples du skill.

## Skips
- INTERFACE: SKIP, no screen. DB: SKIP, the kit has no database. Backend: SKIP, kit documentation.
- TS/Python test-first layers: SKIP, no `utils`/`mapper`/`repository`/`services`. The kit's own cycle applies: suite case
  first, red observed on a targeted run, then the prompt.
- Codex: SKIP, its sandbox fails on this machine (bwrap); inline.
- `functions/_shared/**`: untouched, so no code file to merge in installed projects (only `functions/README.md` arrives as `.new`).
- Follow-ups, not here: `apikey` header for cron, A-09, A-11, A-16, A-18, A-19, A-22, A-23, N-01.

## Write chain (sequential)
1. Branch: `git switch -c feat/supabase-webhook-security main`, alone in its Bash call.
2. RED: append the SB cases to `test-workflow-contracts.sh` before its final `echo`, IN103 to `test-install.sh`
   after the last IN case. Run both; record which ids fail. Every SB case must fail on today's text
   except the guards named "stays" below.
3. `patterns/edge-function-webhooks.md`: rewrite as the single webhook file (Contracts 1 to 4). SB1, SB3, SB4, SB5.
4. `templates/webhook.md` → redirect. SB11.
5. `patterns/edge-function-cron.md` then `edge-function-auth.md` (Contracts 5, 6). SB2, SB6, SB8.
6. `patterns/storage.md`, `templates/migration.md` (Contracts 7, 8). SB7, SB8.
7. `patterns/edge-function.md` dispatch, then `edge-function-tests.md`, then `api-tests.md` → redirect
   (Contract 9). SB9, SB10, SB11.
8. `addons/supabase/README.md`, `functions/README.md`. SB12.
9. Proof run (V1 to V8) on the snippets as written in the files; fix the files, never the extract. Write `proof.md`.
10. Refactor under green: remove prose left twice between the merged sections.
11. `.claude/scripts/kit-suites.sh` in the background, `kit-lint.sh`, `kit-doctor.py`: all green before the review.

## Parallel lots (inside this track, same tree)
none — fully sequential (the citations cross every file).

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: the kit suites, backlog.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/test-workflow-contracts.sh | Edit | SB1 to SB12 |
| .claude/hooks/test-install.sh | Edit | IN103 |
| addons/supabase/README.md | Edit | file table, not-shipped list |
| addons/supabase/functions/README.md | Edit | not-shipped table |
| addons/supabase/skills/patterns/api-tests.md | Edit | redirect |
| addons/supabase/skills/patterns/edge-function.md | Edit | dispatch order |
| addons/supabase/skills/patterns/edge-function-auth.md | Edit | scheduler token |
| addons/supabase/skills/patterns/edge-function-cron.md | Edit | token, batch, grants |
| addons/supabase/skills/patterns/edge-function-tests.md | Edit | merged tests |
| addons/supabase/skills/patterns/edge-function-webhooks.md | Edit | merged webhook file |
| addons/supabase/skills/patterns/storage.md | Edit | DELETE policy |
| addons/supabase/skills/templates/migration.md | Edit | grants |
| addons/supabase/skills/templates/webhook.md | Edit | redirect |
| docs/measurements/skills-audit-2026-12-21.md | Create | audit action list (written) |
| docs/product/backlog.md | Edit | board line (includes the earlier uncommitted guard-holes SHIPPED edit) |
| docs/research-cache/supabase.md | Edit | written by research |
| docs/research-cache/webhook-providers.md | Create | written by research |
| docs/specs/supabase-webhook-security.md | Create | contract |
| docs/work/supabase-webhook-security/ | Create | research, plan, proof, route files |

`docs/measurements/token-audit-2026-12-21.md` is untracked and not ours: never staged.

Permission widening: none

## Contracts
What the skills must say. Names are the ones the suite and the proof use.

1. **Secret unset refuses.** `verifyProviderSignature(req)` returns `{ ok: false, reason: "unconfigured" | "missing" |
   "invalid" }`. `unconfigured` = secret absent or empty: `secureLogger.error`, answer 500. `missing` and `invalid`:
   `secureLogger.warn`, 401. Same rule for `STRIPE_WEBHOOK_SECRET`, `GITHUB_WEBHOOK_SECRET`, `SLACK_SIGNING_SECRET`: read once,
   checked before any comparison, never `!`. An empty provided value never matches.
2. **Event claim.** Table `webhook_events(provider, id, type, status processing|done|failed, claim_token uuid, claimed_at,
   processed_at, last_error, primary key (provider, id))`. Function `claim_webhook_event(p_provider, p_id, p_type,
   p_lease interval default '10 minutes')` returns one row `(outcome text, token uuid)`:
   `INSERT … ON CONFLICT (provider, id) DO UPDATE … WHERE status = 'failed' OR (status = 'processing' AND claimed_at < now() -
   p_lease) RETURNING claim_token` (the update sets a new token, `claimed_at = now()` and status processing) gives `claimed`; no row returned → `done` when the status is done, else `processing`.
   Function `finish_webhook_event(p_provider, p_id, p_token, p_error text default null)` returns boolean: `done` when
   `p_error` is null, else `failed`; matches the token and status processing; false = the claim was lost. Both: `SECURITY INVOKER`, empty
   `search_path`, EXECUTE revoked from PUBLIC, anon, authenticated, granted to service_role. Lease above the 400 s wall clock.
   Answers: `done` 200 duplicate · `processing` 503 · rpc error 500 · handler ok + finish true 200 ·
   handler ok + finish error or false 500 · handler failure → finish(error) then 500. An event without id = 400, logged.
   The text says: at-least-once, so `handleEvent` is idempotent.
3. **Queue first, for providers whose retries end before the lease (GitHub never redelivers, Slack stops after 5 min).**
   Verify the signature, enqueue, answer 200; enqueue error = 500. No `claim_webhook_event`, no inline handling: only the
   drain calls `handleEvent`. A redelivery while queued or done = 200 and still one row, so processed rows are kept. The
   drain cron is mandatory for them and the text says so. Contract 2 is for providers whose retries outlast the lease
   (Stripe, 3 days; a generic provider only when its documentation says so). The provider table has three columns more: who retries
   and for how long, where the event id is (`event.id` Stripe, `event_id` Slack, `X-GitHub-Delivery` header GitHub), which flow
   to use. Slack `url_verification` is answered before the id is read.
4. **Retry queue.** `webhook_retry_queue(…, UNIQUE (provider, event_id), attempts, max_attempts, next_retry_at, last_error,
   processed_at, failed_at)`. Enqueue = upsert on `provider,event_id` with `ignoreDuplicates`, error thrown. Drain through
   `claim_webhook_retries(p_limit int, p_lease interval default '10 minutes')`: a `MATERIALIZED` CTE selects the rows
   (`processed_at IS NULL AND failed_at IS NULL AND attempts < max_attempts AND next_retry_at <= now() ORDER BY next_retry_at
   LIMIT p_limit FOR UPDATE SKIP LOCKED`), then `UPDATE … SET attempts = attempts + 1, next_retry_at = now() + p_lease … RETURNING`.
   Success sets `processed_at`; failure sets the backoff, or `failed_at` when `attempts >= max_attempts`; both match the claimed
   `attempts` value, so a late run cannot overwrite a newer one. Every update's error is checked and logged. The text gives
   the query listing rows at their limit without `failed_at` (crash on the last attempt), and the update that requeues a
   set-aside event (a redelivery of it is ignored). Same SQL function rules as Contract 2.
   Stripe: `constructEventAsync` only; `WebhookValidator`, `validateTimestamp`, `stripe_events` disappear.
   Slack: base string `v0:${timestamp}:${rawBody}`, refuse a non-numeric timestamp or one more than 300 s away, then HMAC.
5. **Scheduler token.** A complete snippet `authenticateScheduler(req)`: reads `SCHEDULER_TOKEN`, unset or empty = log + refuse,
   compares SHA-256 digests of both values in constant time (local function; nothing imported from the addon). No claim.
   `config.toml` `verify_jwt = false` for this variant; the bearer variant keeps `authenticateServiceRole` and `verify_jwt = true`.
   A one-line note says the vendor now documents `apikey` for the new keys, and that the shipped helper reads the bearer.
   The `## Checklist` line reads: `authenticateServiceRole` with `verify_jwt = true`, or `authenticateScheduler` with
   `verify_jwt = false`. An absent header is refused before any digest.
6. **Email batch.** `email_queue` shown with status `pending|sending|sent|failed`, `claimed_at`, grants. At most `MAX_BATCHES`
   batches; each row claimed by an update to `sending` with `claimed_at`, filtered on the id and `status = 'pending'`, with
   `.select("id")`, skipped when empty; every error checked; the `sent` update is outside the `try` of `sendEmail`: when it
   fails it is logged and leaves the row `sending`, never `pending` nor `failed`. Text: a
   stale `sending` row is requeued only when the provider takes an idempotency key, else reviewed by hand.
   `cron_locks` gets its grants and checked deletes.
7. **Storage.** `avatars_delete_own` FOR DELETE TO authenticated, same predicate; the text says SELECT and DELETE are both
   needed. `deleteAvatar` throws when `data` is empty.
8. **Grants.** `templates/migration.md`: `REVOKE ALL … FROM anon, authenticated`; `GRANT SELECT, UPDATE, DELETE … TO
   authenticated`; `GRANT SELECT, INSERT, UPDATE, DELETE … TO service_role`; the comment says why (no default grants since
   2026-10-30). Server-only tables: `REVOKE ALL … FROM anon, authenticated`, then to service_role only, the verbs used.
9. **Edge tests.** `dispatch` calls `authenticateServiceRole` before reading the body. Test file sets `SUPABASE_SERVICE_ROLE_KEY` before the
   import, imports `../app.ts`, stubs `AuthService.authenticateRequest` for user routes and restores it, filters the 429
   responses and asserts at least one before reading its headers. The webhook example exports
   `handler(req)` and calls it directly. CRUD and 404 cases from `api-tests.md` kept.
   The pattern shows `schema.ts` (one required field). It does not show an items API or a rate-limited route: the text says
   those cases need the project's own routes. The proof harness supplies them in its own files (an `items` router calling
   the real `AuthService`, one route calling a stubbed `checkRateLimit`, a stubbed Supabase client); adding harness files is not
   editing the extract. Paths match what Hono really serves (trailing slash of `basePath` checked in V4).
10. **Redirects.** At most 12 lines: title, "merged into `patterns/<file>` on 2026-12-21", nothing else. No path under `addons/`.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — none in the TS/Python sense
No frozen layer. The kit suites below are written and seen red before each prompt changes.

#### .claude/hooks/test-workflow-contracts.sh
**Reproduction** (each fails on today's text)
- [ ] SB1 no Supabase skill or README says "bootstrap" or pairs a secret "not set" with `ok: true`; the generic webhook section handles `unconfigured` with an error log; no `_WEBHOOK_SECRET")!` or `SIGNING_SECRET")!` anywhere
- [ ] SB2 the cron and auth patterns never offer the `service_role` claim beside the scheduler token; the scheduler section and the cron `## Checklist` both state the token check and `verify_jwt = false`
- [ ] SB3 the webhook pattern claims through `claim_webhook_event`, answers 503 while processing, revokes EXECUTE; no Supabase skill holds `validateTimestamp`, `isEventProcessed` or an "Ack 200 on internal error" advice
- [ ] SB4 the retry queue is unique on provider and event, its claim filters `attempts < max_attempts`, and the provider table routes GitHub and Slack to the queue
- [ ] SB5 Slack is signed over `v0:` + timestamp + body, never listed as plain HMAC over the body
- [ ] SB6 the email batch has no `while (true)` and claims a row as `sending` before `sendEmail`
- [ ] SB7 the storage pattern has a FOR DELETE policy and `deleteAvatar` checks for an empty result
- [ ] SB8 every file with a CREATE TABLE in the Supabase skills grants on that table to service_role, and none grants to anon; in `templates/migration.md` the grant to `authenticated` is exactly SELECT, UPDATE, DELETE (red with ALL, with INSERT, or without the grant) and `REVOKE ALL … FROM anon, authenticated` is present
- [ ] SB9 in `dispatch`, the service-role check comes before `c.req.json()`
- [ ] SB10 the edge tests pattern imports `../app.ts` and stubs `authenticateRequest`; no Supabase skill has an assertion inside `if (res.status === 429)`
- [ ] SB11 `templates/webhook.md` and `patterns/api-tests.md` are at most 12 lines and name their target
**Edge cases**
- [ ] SB12 (stays) every symbol imported from `_shared/` in the Supabase skills is exported by the shipped file, or is in the "Not shipped" table; an invented path or a private helper makes it fail

#### .claude/hooks/test-install.sh
- [ ] IN103 `--supabase` over a project holding the old `webhook.md` and `api-tests.md`: both become the redirects, the old text is in the kit backup, no `.new`

### Test-after — one-off proof, recorded in docs/work/supabase-webhook-security/proof.md
Snippets extracted from the files as written, run in a throwaway `postgres:17` container (own name, own port, removed after)
and with Deno in the scratchpad. Not wired in CI.
- [ ] V1 claim: first delivery claimed; second during processing = processing; after finish = done; after failure = claimed again; after an expired lease = claimed with a new token, and the old token can no longer finish; 20 concurrent claims = exactly one claimed, on a new, a failed and an expired row; finish(error) after done changes nothing
- [ ] V2 retry queue: enqueue twice = one row, queued or done; two concurrent drains share no row and none exceeds `p_limit`; a drain killed after its claim = row returned after the lease; a late drain cannot overwrite the newer one; a row at its limit is never returned, and the listing query finds it; the requeue update works
- [ ] V2b roles: `anon`, `authenticated`, `service_role` (BYPASSRLS) created; with the old default grants and without any: anon and authenticated are refused on tables and functions, service_role passes, and the `notifications` template gives authenticated its three verbs only
- [ ] V3 `deno check` passes on the changed TypeScript snippets, with the not-shipped helpers stubbed
- [ ] V4 the merged edge test example runs green against the pattern's `app.ts` + `schema.ts` and the harness routes; red when auth moves after validation; red when no 429 is returned
- [ ] V5 handlers as written, generic and Stripe (validly signed test header, event created hours ago): done 200, processing 503, rpc error 500, ok + finish true 200, finish error or false 500, handler failure = finish(error) + 500 then the next delivery handled, no id 400, secret unset 500 + error log. The rpc stub returns an array as the real one and checks argument names against the SQL
- [ ] V6 queue-first handler (GitHub, Slack): enqueued 200 without calling `handleEvent`, enqueue error 500, redelivery while queued 200; signed Slack `url_verification` = 200 with the challenge and nothing queued, unsigned = refused; drain: success, failure = backoff, last failure = `failed_at`
- [ ] V7 `authenticateScheduler`: token unset, token empty, header absent, wrong token = refused; right token = accepted. Signature helpers: unset secret, empty value, wrong and valid signature, Slack timestamp too old and non-numeric
- [ ] V8 email batch: the `sent` update fails = the email is sent once, the row stays `sending`; the loop stops at `MAX_BATCHES`

## Vigilance (carried from research)
- The claim is one SQL statement; no read-then-write decides who handles.
- A delivery during processing never gets 200.
- Finish updates match the claim token; a lost claim is reported, not hidden.
- The text says at-least-once and idempotent handlers, never exactly-once.
- SQL functions: EXECUTE revoked from PUBLIC, anon, authenticated, granted to service_role.
- A provider that never redelivers does not lose an event on a handler failure.
- Slack 3 s and GitHub 10 s limits are stated beside the queue-first rule, as its reason; no inline variant for them.
- The generic scaffold says, at its top, that it is only for a provider whose documented retries outlast the lease; else queue first.
- Every variant refuses on a missing secret: provider, Stripe, GitHub, Slack, scheduler.
- Two undefined or empty secrets never match.
- Redirects hold no FILL marker and no old wording.
- `functions/_shared/**` is unchanged; no snippet imports a private helper.
- SB cases were seen red on the old text and read bounded sections.
- No table grant to anon; grants follow the policies verb by verb.
- No unique content of the two merged files is lost (research, "Duplicates").
- External claims carry what the cache really proves: no Stripe timeout figure, no invented error code.
- The queue lease is above 400 s and completion updates match the claimed attempt.
- The text says how to requeue a set-aside event.
- `functions/README.md` reaches installed projects as `supabase/functions/README.md.new`: said in the PR; IN103 checks `.new` on the two redirects only.
- The proof runs with the Supabase roles, with and without the old default grants.
- Each provider's event id source is stated; Slack `url_verification` answers without an id.
- The SB block has its own `PK_FAIL` exit check; red is judged on the exit code.
- Each SB assertion was seen red on its own, or is marked "stays".
- The email claim writes `claimed_at`; a delivered email is never marked `failed`.
- The claim resets `claimed_at`; finish needs status processing.
- The queue claim never returns more than `p_limit` rows.
- Full suites, kit-lint and doctor ran before review.

## Acceptance criteria (carried from the entry artifact)
- [ ] No file under `addons/supabase/` says a missing webhook or scheduler secret lets a request through; the merged webhook pattern shows the refusal and its error log.
- [ ] No file presents the `service_role` claim as accepted by a function whose gateway JWT check is off; the cron checklist names the token check and the `verify_jwt` value.
- [ ] Every import in the changed snippets from `_shared/` resolves to a shipped export, or to a helper listed in "Not shipped" of `functions/README.md`.
- [ ] In the generic and Stripe scaffolds: a handler failure answers 500 and the next delivery is handled; a delivery of a finished event answers 200; a delivery during processing answers 503; a crash during processing is recoverable after the lease; a database error is never treated as "not seen".
- [ ] A Stripe retry sent hours after the event was created is not rejected for its age.
- [ ] The retry queue SQL carries the unique constraint its upsert targets, and an event at its attempt limit is no longer selected.
- [ ] In the email example, a failed status update cannot make the loop send the same email again in that run.
- [ ] The storage pattern has a policy for each operation it shows, and `deleteAvatar` fails when nothing was deleted.
- [ ] The migration template grants exactly the verbs its policies cover to `authenticated`, the writer's verbs to `service_role`, nothing to `anon`.
- [ ] The test examples agree with the scaffold: unauthenticated invalid body = 401, authenticated invalid body = 400, and the 429 case fails when no 429 is returned.
- [ ] `templates/webhook.md` and `patterns/api-tests.md` are redirects of a few lines; reinstalling over a project that had the old files replaces their content.
- [ ] A kit suite goes red when the "unset secret accepted" or "claim accepted" wording is put back. The full kit suites, `kit-lint` and `/kit:doctor` are green; the addon's `deno task gate` too if a shipped `.ts` file changed.

## Open questions, proposed answers
1. Cron authentication → keep the bearer example, which works with the shipped helper; one-line note on `apikey`; moving is
   a follow-up, since it changes shipped code. Decides SB2.
2. Providers whose retries stop early (GitHub, Slack) → queue first, 200 once queued, a scheduled drain does the work and
   is mandatory for them. Decides SB4, V2, V6.
3. Token comparison → a local function in the pattern; `auth-helpers.ts` untouched. Decides SB2, SB12.
4. Proof → one-off container run recorded in `proof.md`, plus permanent text cases. Decides V1 to V8.

## Plan critic
- completeness: 94
- quality: 91
- surviving blockers: none

## Gate
- 2026-12-21 go
- Contract: as written
- Cron authentication → bearer example kept, one-line note on `apikey`
- Providers whose retries stop early → queue first, mandatory scheduled drain
- Token comparison → local function in the pattern, `auth-helpers.ts` untouched
- Proof → one-off run recorded in `proof.md`, plus the permanent text cases
