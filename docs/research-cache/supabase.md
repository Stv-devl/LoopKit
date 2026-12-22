---
topic: supabase
checked: 2026-12-21
stability: volatile
sources:
  - addons/supabase/skills/patterns/supabase-client.md (shapes kept from the pattern before 2026-10, not re-fetched)
  - https://supabase.com/docs/guides/api/api-keys
  - https://supabase.com/docs/guides/functions/schedule-functions
  - https://supabase.com/docs/guides/functions/limits
  - https://supabase.com/docs/guides/functions/background-tasks
  - https://supabase.com/changelog/45329-breaking-change-tables-not-exposed-to-data-and-graphql-api-automatically.md
  - https://raw.githubusercontent.com/supabase/storage/master/src/storage/object.ts
  - https://supabase.com/docs/guides/storage/security/permissions.md
  - https://supabase.com/docs/guides/database/functions
  - https://raw.githubusercontent.com/supabase/supabase-js/master/packages/core/postgrest-js/src/PostgrestQueryBuilder.ts
  - https://www.postgresql.org/docs/current/sql-insert.html
  - https://docs.postgrest.org/en/stable/references/errors.html
---

## SDK shapes (behind `addons/supabase/skills/patterns/`)

Not re-checked on 2026-12-21. Re-check against supabase-js when its major
version changes.

- `supabase.auth.onAuthStateChange((event, session) => …)` returns
  `{ data: { subscription } }`; the cleanup is
  `return () => data.subscription.unsubscribe();`.
- The gateway wraps it as `onChange: (event: string, session: unknown) => void`;
  the repository reads `(_event, session)`.
- `supabase.removeAllChannels()` returns
  `Promise<('ok' | 'timed out' | 'error')[]>` — one result per channel, so a
  partial failure is visible.

## Edge Functions: verify_jwt, sb_secret_ keys, pg_cron/pg_net

- `verify_jwt` accepts publishable/secret API keys on either the `apikey` or
  `Authorization` header for migration compatibility, but passing it does not
  authenticate the caller (api-keys).
- The new keys are not JWTs; send them on `apikey`, not `Authorization: Bearer`
  (api-keys).
- A function called with a secret key: `verify_jwt = false` in
  `supabase/config.toml` and authorize in code, with `@supabase/server`
  `withSupabase({ auth: 'secret' }, …)` (api-keys).
- pg_cron/pg_net: `net.http_post` with headers `Content-type` and `apikey` =
  secret key read from `vault.decrypted_secrets`; `verify_jwt` off,
  `auth: 'secret'`. The pending request, key included, sits in
  `net.http_request_queue` until sent (schedule-functions).

## Edge Functions: duration and background work

- Wall clock: Free 150 s, Pro and above 400 s. CPU 2 s. Request idle timeout
  150 s (504 if no response). Memory 256 MB (limits).
- `EdgeRuntime.waitUntil(promise)` keeps the instance running after the response
  until the promise completes, still capped by wall-clock, CPU and memory.
  `beforeunload` (`ev.detail?.reason`) announces shutdown. Local dev needs
  `[edge_runtime] policy = "per_worker"` (background-tasks).

## Storage remove() and policies

- `remove()` needs `SELECT` and `DELETE` policies on `storage.objects`
  (permissions).
- Bulk delete (`deleteObjects`, storage `master`): rows the caller may not delete
  are filtered out silently; the result lists only deleted rows, no error, so a
  fully denied call returns an empty list. The single-object `deleteObject`
  throws `AccessDenied` instead (object.ts).

## "Automatically expose new tables" off

- 2026-04-28 opt-in at project creation; 2026-05-30 default for new projects
  (gradual); 2026-10-30 applies to all existing projects (changelog 45329).
- `service_role` loses the default grants too, like `anon` and `authenticated`
  (tables: select, insert, update, delete; sequences: usage, select). It needs
  explicit GRANTs on new tables. Existing tables keep their grants.
- A missing grant gives `42501` "permission denied for table …".

## Conditional upsert and function EXECUTE grants

- `upsert()` options are `onConflict`, `ignoreDuplicates`, `count`,
  `defaultToNull`; none expresses a `DO UPDATE … WHERE` condition
  (PostgrestQueryBuilder.ts). A conditional claim therefore goes in an SQL
  function called with `rpc`.
- In PostgreSQL, a conflicting row failing the `WHERE` is locked, not updated,
  and not returned by `RETURNING` (sql-insert).
- By default any role can run a function (`PUBLIC`). Docs:
  `revoke execute on function f from public;` and from `anon` (and
  `authenticated`), then `grant execute` to the calling roles. For future
  functions: `alter default privileges revoke execute on functions from public;`
  (without `in schema`) plus `alter default privileges in schema public revoke
  execute on functions from anon, authenticated;`. `security definer` requires a
  set `search_path` (database/functions).

## upsert onConflict without a unique constraint

- PostgreSQL raises an error when no arbiter index can be inferred from the
  conflict target (sql-insert). `onConflict` is sent as the `on_conflict` query
  parameter (PostgrestQueryBuilder.ts).
- PostgREST error body: `{ code, details, hint, message }`; a code with no
  explicit mapping is HTTP 400 (errors).

## Not found

- Exact gateway response to a request with no credentials, on a page opened.
  Search results only: 401, code `UNAUTHORIZED_NO_AUTH_HEADER`, message
  "Missing authorization header" (body shape seen on a third-party mirror).
- Behaviour of `remove()` with a `DELETE` policy but no `SELECT` policy.
- Whether filters chained on `upsert()` affect the `DO UPDATE` branch.
- The `42P10` code and message "there is no unique or exclusion constraint
  matching the ON CONFLICT specification" were seen in search results only.
- Any guarantee or retry for background work cut off by a limit.
