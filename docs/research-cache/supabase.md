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
  - https://supabase.com/docs/guides/realtime/postgres-changes.md
  - https://supabase.com/docs/guides/realtime/authorization.md
  - https://supabase.com/docs/guides/realtime/broadcast.md
  - https://www.postgresql.org/docs/current/sql-createpolicy.html
  - https://www.postgresql.org/docs/current/sql-createindex.html
  - https://supabase.com/docs/guides/functions/auth-headers.md
  - https://supabase.com/docs/reference/cli/supabase-db-pull (first 100000 characters)
  - https://supabase.com/docs/guides/database/extensions/pg_net.md
  - https://supabase.com/docs/guides/realtime/settings
  - https://raw.githubusercontent.com/supabase/realtime/main/lib/realtime_web/channels/realtime_channel.ex
  - https://supabase.com/docs/guides/database/postgres/column-level-security.md
  - https://www.postgresql.org/docs/current/sql-revoke.html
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

## Realtime postgres_changes: RLS and DELETE (checked 2026-12-26)

- RLS policies are **not** applied to `DELETE` events: Postgres cannot check
  access to a row that no longer exists (postgres-changes).
- RLS on: `old` on a `DELETE` holds only the primary key, **even with**
  `replica identity full` (postgres-changes).
- Default replica identity: `old` on `UPDATE`/`DELETE` holds only the primary
  key. `full` gives the whole previous row, subject to the RLS rule above.
- `DELETE` events can be filtered only with `replica identity full`; without it
  a `DELETE` filtered on a non-primary-key column never arrives.

## Realtime private channels: Broadcast and Presence (checked 2026-12-26)

- Client: `supabase.channel('room-1', { config: { private: true } })`. The
  dashboard setting "Allow public access" must be disabled to enforce private
  channels (authorization).
- Policies on `realtime.messages`, filtering on `extension` (`broadcast` or
  `presence`) and `realtime.topic()`: `SELECT` to join and receive, `INSERT` to
  send (authorization; same shape for Presence).
- Token: the broadcast guide calls `await supabase.realtime.setAuth()` before
  subscribing, commented "Needed for Realtime Authorization" (broadcast).
- Policies are cached for the duration of the connection, refreshed when a new
  JWT arrives in an `access_token` message. With no new JWT the client is
  disconnected when the JWT expires (authorization).
- A public database broadcast reaches only public channels, a private one only
  private channels; `realtime.send()` defaults to private (broadcast).

## PostgreSQL: CREATE POLICY without WITH CHECK, plain CREATE INDEX (checked 2026-12-26)

- `UPDATE` and `ALL` policies with no `WITH CHECK`: the `USING` expression
  applies both to visible rows and to new rows; a failing new row aborts the
  command (sql-createpolicy).
- `CREATE INDEX` without `CONCURRENTLY` locks the table against writes: reads
  continue, insert/update/delete block until the build ends. Schema changes to
  the table are not allowed during a build (sql-createindex).

## Edge Functions: verify_jwt with apikey and Bearer together (checked 2026-12-26)

- **NOT SETTLED** for the combination "valid publishable key on `apikey` AND a
  forged JWT on `Authorization: Bearer`".
- Documented: the platform inspects the `Authorization` header of every request
  and expects a valid user JWT; missing, malformed or signed with another key
  gives 401. Also: publishable/secret keys are accepted on either header, so a
  key on `apikey` passes the check, which does not authenticate the caller
  (auth-headers). Nothing says which wins when both are present.
- Settling it: call a deployed `verify_jwt = true` function with that pair, or
  read the gateway source.

## CLI db pull and the remote migration history (checked 2026-12-26)

- `db pull` records the pulled migration in the remote
  `supabase_migrations.schema_migrations`. Against a hosted database it asks one
  confirmation, **default No**, after the diff and before any file is written
  (CLI reference; no CLI version stated).
- Non-interactive, JSON and agent runs need `--yes` or `SUPABASE_YES` set in the
  shell (not in `supabase/.env`). `--yes` therefore confirms the remote history
  write (CLI reference).
- Older CLI releases showed "Update remote migration history table? [Y/n]"
  (default yes): seen in search results only, no page or source opened.

## pg_cron plus pg_net: HTTP status of a scheduled net.http_post (checked 2026-12-26)

- `net.http_post` is asynchronous and returns a request id; the request starts
  only after the transaction commits (pg_net).
- Deduced from the line above, not stated on an opened page: the cron run status
  cannot reflect the HTTP status, so a 4xx/5xx still shows a succeeded run.
- The response (status code, headers, body, timeout flag, error message) is in
  `net._http_response`, kept 6 hours by default (`pg_net.ttl`); the tables are
  unlogged and are lost on a crash (pg_net).

## Realtime "Allow public access" (checked 2026-12-26)

- The setting "Determines whether Realtime allows public channels, or restricts
  your project to private channels with Realtime Authorization". Default:
  enabled (realtime/settings). It is per project.
- Server source (`main`, not a tagged release): with private-only on, a join
  without `private: true` is refused whatever it subscribes to; a private join
  needs a broadcast or presence `SELECT` on `realtime.messages` for the topic
  (realtime_channel.ex).

## pg_net table rights (run 2026-12-26, not a documentation page)

- Supabase Postgres 17.6, pg_net 0.20.4: the extension grants all rights on its
  `net` tables to `PUBLIC`, and `postgres` cannot revoke them.

## Column grants: does REVOKE UPDATE (col) work under a table-wide grant? (checked 2026-12-28)

- **No effect.** "If a role has been granted privileges on a table, then revoking
  the same privileges from individual columns will have no effect" (sql-revoke).
  Revoking at table level also revokes the matching column privileges.
- Shape to use (column-level-security page):

```sql
revoke update on table public.posts from authenticated;
grant update (title, content) on table public.posts to authenticated;
```

- The same page's full example then revokes `update (title)`, a column-level
  revoke of a column-level grant.
- Supabase's position: "We do not recommend using column-level privileges for
  most users"; it suggests RLS plus a dedicated table for user roles.
- Stated limits: a restricted role cannot use `*` on the affected table; insert,
  update, delete and `select *` fail when column privileges block them. Upsert is
  not mentioned.
- Upsert: `DO UPDATE` needs `UPDATE` only on the columns it assigns, plus
  `SELECT` on the columns it reads, conflict target included (search summary of
  sql-insert).
- Inferred: an `UPDATE`-only restriction leaves `select *` working; a table-wide
  `INSERT` grant still lets the client set the column at insert time, so a client
  insert path needs `revoke insert` then `grant insert (cols)` too; a column
  added later is not updatable until granted; a PostgREST upsert whose payload
  includes a non-granted column should be refused.

## Not found

- Exact gateway response to a request with no credentials, on a page opened.
  Search results only: 401, code `UNAUTHORIZED_NO_AUTH_HEADER`, message
  "Missing authorization header" (body shape seen on a third-party mirror).
- Behaviour of `remove()` with a `DELETE` policy but no `SELECT` policy.
- Whether filters chained on `upsert()` affect the `DO UPDATE` branch.
- The `42P10` code and message "there is no unique or exclusion constraint
  matching the ON CONFLICT specification" were seen in search results only.
- Any guarantee or retry for background work cut off by a limit.
- Whether supabase-js sends the Realtime token by itself after a login or token
  refresh (the authorization page does not mention `setAuth`).
- The lock mode name of a plain `CREATE INDEX` (not named on sql-createindex).
- Gateway source for `verify_jwt` (the CLI `functions/serve/templates/main.ts`
  path tried returned 404).
- pg_cron's own definition of `succeeded` (README path tried returned 404).
- Anything from Supabase on upsert under column grants.
