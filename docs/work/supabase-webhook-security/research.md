# Research: supabase-webhook-security   (entry: docs/specs/supabase-webhook-security.md)
Token profile: critical
Validation: moi

Paths: P = addons/supabase/skills/patterns, T = addons/supabase/skills/templates,
FN = addons/supabase/functions, H = .claude/hooks. Nothing was executed; code claims are read.

## Pattern to follow
- Prompt contract cases: `H/test-workflow-contracts.sh`, helpers `pk` (:1476), `has`/`lacks`/
  `has_in`/`lacks_in` (:1477-1480), `in_order` (:1481), `section` (:379, fails on a missing end
  anchor). It already reads addon prompts of FastAPI and Next (:383, :426, :2171), none of Supabase.
  Free case prefix: `SB`. Bare `grep -Fq` lines at the top fail silently under `set -e`: use `pk`.
- Reinstall over an old prompt: `H/test-install.sh` IN52/IN53 (addon migration.md replaced with a
  backup, then not on the second run) and IN51 (backup named).

## Wiring points
- Suites are discovered by glob (`.claude/scripts/kit-suites.sh:50-51`); CI runs the contracts in
  `.github/workflows/kit-ci.yml:95-96`. A new `test-*.sh` would need its CI line; extending the two
  existing suites needs none.
- `install.sh:933-939` registers addon skills and commands as prompts; `copy_kit` (:129-144)
  backs up a differing file under `.claude/kit-backup/<UTC>/` and overwrites it.
- `install.sh:941` copies `FN` with `copy_tree`: an existing, differing file is NOT overwritten,
  the new one lands as `<file>.new`.
- No suite and no CI job runs deno; `FN/deno.json:9-15` has check, lint, fmt, test, gate.

## Reusable
- Fail-closed comparison: `authenticateServiceRole` (`FN/_shared/utils/auth-helpers.ts:58-80`).
  `timingSafeEqual` (:9, used :70) is private.
- Style A of `P/edge-function.md:104-111` already puts auth first.
- `P/rls.md:142-148`: revoke/grant shape for SQL functions.
- `P/edge-function-cron.md:193-194`: "fail closed" wording for a lock error.

## Blast radius
- Citers to update: `addons/supabase/README.md:164-168` and :123-128; `FN/README.md:65-66`;
  `T/webhook.md:302-303`; `P/api-tests.md:7`; `P/edge-function-auth.md:107-113`;
  `P/edge-function-middlewares.md:61` (example-scheduler). No citer in `.claude/`, `install.sh`,
  `templates/` or `docs/` outside work, audits and measurements.
- Deleting a source file changes nothing in installed projects; a redirect replaces the old text at
  the next `--supabase` install, old text kept in `.claude/kit-backup/`.
- `kit-doctor.py`: a redirect naming a `.claude/` path must name one `--supabase` installs
  (:1167-1203); no FILL marker (:1349-1363). `test-rules-floor.sh` is not concerned while
  `addons/supabase/rules/*.md` stay untouched.

### Duplicates
- `P/edge-function-webhooks.md` (176 lines) vs `T/webhook.md` (510): signature check, Stripe flow,
  `verifyHmac` and the provider table exist twice and disagree: 401/403 (:41-43) vs 401 always
  (:113-118); CORS vs none (:18-20); handler error uncaught vs 500 (:269-290). Unique to the
  pattern: helper table (:14-18), rules (:170-176). Unique to the template: dedup SQL, full scaffold,
  retry queue, secrets, deployment with verify_jwt, checklist.
- `P/api-tests.md` (140) vs `P/edge-function-tests.md` (221): unique to the first: CRUD (:31-56),
  404 (:85-90), rate limit (:95-132). The rest is duplicated.

### Defects confirmed in the text
| ID | Lines |
| --- | --- |
| A-01 | P/edge-function-webhooks.md:27-28; T/webhook.md:110-111 |
| A-02 | P/edge-function-cron.md:10-12, 63-67, 96-106 (no verify_jwt), 243; P/edge-function-auth.md:111-113 |
| A-03 | T/webhook.md:75-79 (any other error = not seen), 143-152 (mark before handling), 85, 165-167, 507 (ack 200) |
| A-04 | T/webhook.md:253-267, 294-296; P/edge-function-webhooks.md:99-109 |
| A-05 | T/webhook.md:363-364 vs 413 (no UNIQUE), 395-414 and 435-448 unchecked, drain ignores the limit the index at 375-376 has |
| A-06 | P/edge-function-webhooks.md:166; T/webhook.md:353 |
| A-07 | P/edge-function-cron.md:133-158 |
| A-08 | P/storage.md:31-51, 113-116 |
| A-10 | no table GRANT in any addon file: notifications (T/migration.md:39-75), webhook_events (T/webhook.md:45-61), webhook_retry_queue (:360-381), cron_locks (P/edge-function-cron.md:210-219) |
| A-12 | P/edge-function.md:176-187; P/edge-function-tests.md:72, 95-129, 161-174 |
| A-13 | P/api-tests.md:34-41, 117-129 (unstubbed bearer), 121-124 (conditional assertion) |

Also seen: `T/webhook.md:510` stray unclosed fence; :133-135 an event without id is acked without
being handled; `stripe_events` and `email_queue` are used but their tables are never shown;
`P/edge-function-cron.md:182-205` lock deletes unchecked.

## Live DB state
n/a (the kit has no database). Tools on this machine: deno, docker, psql, supabase CLI.

## External surface
Caches: `docs/research-cache/supabase.md`, `docs/research-cache/webhook-providers.md`.
- Stripe retries any non-2xx for up to 3 days (3 attempts in test mode); each attempt has a new
  signature and timestamp; `created` must not be used to tell whether an event was processed;
  `constructEventAsync` checks the timestamp, 300 s by default; record `event.id`; answer 2xx quickly
  and process through a queue. No delivery timeout figure is documented [fetched]
- Slack signs `v0:<X-Slack-Request-Timestamp>:<raw body>`, 5 minute window, 2xx within 3 s,
  3 retries [fetched]
- GitHub never redelivers a failed delivery by itself; `X-GitHub-Delivery` is the unique id; 2xx
  within 10 s [fetched]
- Edge Functions wall clock: 150 s Free, 400 s Pro and above; `waitUntil` has the same cap: a lease
  must exceed 400 s [fetched]
- New `sb_secret_` keys are not JWTs and belong on `apikey`, not `Authorization`. For pg_cron the
  docs now show `apikey` + `verify_jwt = false` + authorization in code; the key sent by pg_net is
  readable in `net.http_request_queue` [fetched]
- New tables are no longer exposed by default: new projects since 2026-05-30, all projects since
  2026-10-30. `service_role` loses its default table privileges too: explicit GRANT needed, else
  42501 [fetched]
- `remove()` on objects the user may not delete: no error, empty list (storage server source; that
  the client uses that route is not proved). Docs require SELECT and DELETE policies [fetched]
- `upsert()` cannot express a conditional DO UPDATE: an SQL function through `rpc` is needed; a row
  failing the WHERE is not returned. PUBLIC can execute a new function by default [fetched]
- ON CONFLICT without a matching constraint is a Postgres error; code 42P10 from search only [fetched in part]

## Traps (points of vigilance for the review)
- The claim must be one SQL statement: a read then a write lets two deliveries through.
- A delivery received during processing must not get 200: if the first then fails, nobody retries.
- Finish and fail updates must match the claim token, or a late run overwrites the new owner.
- At-least-once delivery: the text must say handlers are idempotent, never promise exactly-once.
- The claim function in `public` is callable by everyone unless EXECUTE is revoked from PUBLIC, anon
  and authenticated, then granted to service_role.
- A provider that never retries (GitHub) loses an event on a plain 500.
- Slack and GitHub want an answer within 3 s and 10 s: long handlers must be queued.
- A missing secret must refuse in every variant: provider, Slack, GitHub, Stripe, scheduler.
- Comparing two undefined or empty secrets must not count as a match.
- Redirect files: no FILL marker, no vulnerable wording kept "for history".
- Changing `auth-helpers.ts` reaches installed projects as `.new`: a snippet importing a new export
  breaks there until the merge.
- Contract cases must be red on today's text, and must read a bounded section, not the whole file.
- No table grant to `anon`; grants follow the policies, verb by verb.

## Open questions
1. Cron authentication: keep `Authorization: Bearer <service role key>` as the main example, or move it
   to the `apikey` header with `verify_jwt = false`, as the vendor now documents? `authenticateServiceRole`
   reads the bearer only, so moving changes shipped code.
2. Providers that never redeliver (GitHub): is the retry queue the required path for them, with 200
   only once the event is queued?
3. Constant-time comparison for the scheduler token: export `timingSafeEqual` (installed projects get a
   `.new` file), or show a small local comparison in the pattern?
4. Proof of the claim state machine: a one-off run against a throwaway local Postgres, recorded in
   docs/work, or a permanent kit suite that needs a database?
