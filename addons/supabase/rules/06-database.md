<!-- budget: 89 lines · addon +64 · /kit:doctor rules-budget -->
# Database & Migrations

<!-- OVERRIDE of `.claude/rules/06-database.md`: install.sh copies this file OVER the core one.
     The two drift silently — a correction to the core file does NOT reach
     here. When you edit one, diff it against the other in the same pass. -->

## Provider

Supabase (PostgreSQL)

## Schema workflow

<!-- FILL: keep the line that matches this repo, delete the other. -->

- **Imperative migrations** — hand-authored files in `supabase/migrations/`.
- **Declarative schemas** — desired state in `supabase/schemas/`, migrations
  generated from it. Use this if `supabase/schemas/` exists or `config.toml`
  sets `schema_paths`.

## Migration Rules

**Always use `/database:migration`.** Forbidden:

- Creating a migration filename by hand — `supabase migration new <name>` owns
  the timestamp and the history entry
- Hand-writing a migration on a declarative-schema project
- Modifying the DB directly without capturing it in a migration

> `supabase db push` applies **every** pending migration, including ones another
> session wrote. `supabase migration list` first, always.

## Authorization

**The server-side barrier is RLS.** Not the client, not the edge function, not
the `where` clause in the gateway — those run on the caller's side of the trust
boundary. This is the section the `reviewer` agent's `db` and `security`
dimensions read.

- **Every table in an exposed schema (`public` by default) has RLS enabled.** A
  table without it is readable by anyone holding the publishable key. A table
  with RLS on and **zero policies** is invisible to everyone — and neither case
  raises an error.
- **Grants come before policies**, per role and per verb, in the same migration as
  RLS: without them every query answers `42501`, for `service_role` too. Nothing to
  `anon` by default.
- **The secret / `service_role` key bypasses RLS entirely.** It belongs in edge
  functions and server-side jobs only, never in anything the browser loads.
- **Never authorize on `user_metadata`** — it is user-editable. Authorization
  claims live in `app_metadata`.
- Policy shape, roles, `SECURITY DEFINER`, views, and the performance rules:
  `.claude/skills/patterns/rls.md`.

## Inspection commands (read-only)

```bash
supabase db dump --schema public        # Current schema
supabase migration list                 # Migration state (local vs remote)
supabase db diff --linked               # Drift between remote and migrations
supabase db query --linked "select count(*) from <table>;"  # SELECT only, runs any SQL; v2.79.0+, else MCP `execute_sql` or `psql`
supabase inspect db table-stats         # also index-stats, bloat, locks, calls, outliers
supabase db advisors --linked           # Security + performance findings
```

Local stack, CLI versions and fallbacks: `/database:migration`, "Supabase CLI"; drift capture: its "Drift".

## Generated types

`supabase gen types --linked > src/types/database.types.ts`, regenerated **in the same
change as the migration**. The redirect needs `["supabase","gen","types"]` in
`codegen_commands` of `.claude/project.json`, else the shell guard denies it.

<!-- FILL: the exact output path and the script that wraps it, e.g.
     "pnpm db:types" → supabase gen types --linked > src/types/database.types.ts -->

## Supabase features used

<!-- FILL: delete what this project does not use. Each line kept is a surface
     the reviewer will gate against. -->

- Authentication
- Database (PostgreSQL)
- Real-time subscriptions
- Edge Functions
- Storage

## Depth beyond this file

Postgres and Supabase depth: the official `supabase` and `supabase-postgres-best-practices` skills.
