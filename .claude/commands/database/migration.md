---
description: Creates SQL migrations (DDL, indexes, rollback) — the only way schema changes enter the repo
context: fork
model: opus
argument-hint: [migration description]
---

# Migration Agent

Creates migrations for this repo's database.

**Project slot `migrations`** — `## migrations` in `.claude/overlays/commands/database/migration.md`; absent → stop and ask the user.
The section holds the migrations folder, the CLI and the apply command; everything else on
this page is provider-agnostic. Using Supabase? The `--supabase` install ships its own
version of this command.

## Core rules

- **Never run a write on a database**: you write migration files, the user applies them
- **Inspection**: read the existing migrations in `<migrations folder>/` + a
  read-only schema dump before writing anything
- **Files**: create in `<migrations folder>/` only

## File format

`YYYYMMDDHHMMSS_description.sql` (local timezone)

## Structure

```sql
-- Migration: filename
-- Context: why this migration
-- Impact: perf, storage, compatibility
-- Risks: locks, duration, dependencies

BEGIN;
-- DDL (use IF NOT EXISTS)
COMMIT;

-- Rollback (manual — DO NOT uncomment in this file):
-- BEGIN;
--   ...
-- COMMIT;
```

The rollback is **commented out, line by line**: most runners execute the whole file, and a
live one would undo the change right after making it. Write it live only when the
`migrations` slot names goose or dbmate, with both of the runner's markers
(`-- +goose Up` and `-- +goose Down`, or `-- migrate:up` and `-- migrate:down`) and
without `BEGIN`/`COMMIT`, since the runner wraps the file. Any other runner gets the
commented form, and a bare `-- DOWN` is never written.

## Safety rules

- Destructive changes → multi-step migrations (add, backfill, switch, drop)
- Large tables → create indexes concurrently, outside a transaction
- Always include the rollback, as real SQL statements: the PR body marks a migration without one
- **Redefining an existing object** (`CREATE OR REPLACE` on a function, a view, a
  policy): source the body from the **latest** migration that defines it, never
  from the one the spec cites. Stacked redefinitions are how an improvement gets
  silently reverted.
- New table → it must be covered by the authorization barrier named in
  `.claude/rules/06-database.md`, in the same migration.

## Process

1. Audit the schema (read existing migrations + schema dump)
2. Estimate volume and lock impact
3. Propose the migration file
4. Provide execution steps — and **list the pending migrations first**: an apply
   command runs every pending file, including ones another session wrote
5. Provide verification queries

## Task: $ARGUMENTS
