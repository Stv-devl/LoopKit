# Research: addon-security-majors   (entry: docs/specs/addon-security-majors.md)
Token profile: critical

Paths without a prefix are under `addons/`. Main at 451693e.

## Pattern to follow
- Server-only writes: `supabase/skills/patterns/edge-function-webhooks.md:243-247` (RLS on, `REVOKE ALL … FROM anon, authenticated`, grant to `service_role`) and `:251-318` (`SECURITY INVOKER` functions, `SET search_path = ''`, EXECUTE revoked then granted to `service_role`). Caller side: `edge-function-auth.md:74-95`, `edge-function.md:62-65`.
- Functions exposed to clients: `supabase/skills/patterns/rls.md:169-180` (private schema, `auth.uid()` checked in the body, EXECUTE revoked then granted).
- Proof by execution: code blocks extracted verbatim by their first path line, run outside the repo (`docs/work/supabase-stack-minors/proof.md:4-14`, `docs/work/fastapi-patterns-security/proof.md:4-14`).

## Wiring points
- Role: `supabase/skills/templates/migration.md:127-145`, the only privilege column shown on a table a user may update. No grant on `users` is shown anywhere. Grants block of the template: `:55-60`; verification queries `:187-199`, column grants already listed there.
- Membership: `supabase/skills/patterns/rls.md:89-143` (`is_team_member`, `my_team_ids`), `realtime.md:207-222` builds room policies on it. No CREATE TABLE, no write policy and no invitation text for `team_members` anywhere. Checklist: `rls.md:236-248`.
- Upload: `fastapi/skills/patterns/file-upload.md` — extension `:90,121`, 50 MB stream cap `:91,139-144`, magic bytes `:106-109,145`. Any zip passes as `.docx` or `.xlsx` (`PK\x03\x04`).
- Parse: `fastapi/skills/patterns/rag-ingestion.md` — pool `:254-321`, no initializer; `read_pages` called at `:138`, `extraction.py` named in the tree (`:10`) and never shown. A failure stores only `type(error).__name__` (`:101-115`).
- Chat: `fastapi/skills/patterns/rag-chat.md:383-385`, the only sentence of its kind. No Markdown renderer and no Content-Security-Policy for an app page anywhere in the kit.
- Audit: `fastapi/commands/backend/security.md:97-104` (LLM-specific), uploads at `:78-79`.

## Reusable
- `rls.md` definer block and grant rules; the server-only table shape of `edge-function-webhooks.md`.
- `parse_pool.py` as shown: one process per slot, so a failure stays on one document.
- Suite helpers: `pk`, `has_in`, `in_order`, `section`, `sb_sec`, `sb_sql`, `fa_block`, `rp_has`.

## Blast radius
Suite pins that an edit meets (`.claude/hooks/test-workflow-contracts.sh`):
- SM7 `:4163-4181`: the `role` example's text and order (`ADD COLUMN role TEXT;`, `SET DEFAULT 'user';`, …). Renaming the example changes this pin.
- SB8 `:3129-3142`: exactly one `GRANT … TO authenticated` line in `migration.md`; every `CREATE TABLE public.X` in a skill needs a `GRANT … ON public.X TO service_role;` in the same file; no `GRANT … TO anon` anywhere, case-insensitive.
- SR15 `:4505-4524`: sha256 of the `## Authorization` section of `supabase/rules/06-database.md`. That file is also at 89 lines of 89.
- FA10 `:3321-3336`: pool needles (`ProcessPoolExecutor(`, `max_workers=1,`, the failure order). `fa_absent` scans every addon Markdown file.
- RP6 `:4019-4031`: headings of `/backend:security`; `fastapi/rules/07-backend.md` is at 145 of 145 lines.
Patterns and commands have no line budget.

## Live DB state
n/a, the kit has no database. Tools on this machine: official Supabase Postgres images (17.6.1.158 the most recent), which carry the real roles and `auth` schema, PostgREST images, `uv`, Python 3.12, deno, psql. Port 5432 is taken by `prescripto-postgres`: use another port and never touch that container.

## External surface
- A `REVOKE UPDATE (role)` under a table-wide grant has no effect: revoke the table-wide UPDATE, then grant the allowed columns. [fetched, postgresql.org]
- Supabase documents that shape, but does not recommend column privileges "for most users": it suggests RLS plus a dedicated roles table. [fetched]
- A table-wide INSERT grant lets a client set `role` at insert. [inferred: to prove by execution]
- `ZipInfo.file_size` is the declared size. An archive that understates it is stopped by `zipfile` itself. [fetched, and run here: `BadZipFile`, Bad CRC-32, Python 3.14]
- `resource` does not exist on Windows; on macOS the effect of `RLIMIT_AS` was not found. [fetched]
- Over the limit, a pure Python allocation raises `MemoryError` and the same worker still answers; an initializer that raises gives `BrokenProcessPool`. [run here, Linux, `spawn`] A C library (lxml, PyMuPDF) may kill the worker instead. [inferred]
- openpyxl does not guard against entity expansion by default and asks for `defusedxml`. python-docx sets `resolve_entities=False`; no stated protection found. [fetched]
- react-markdown 10 loads remote images by default; `disallowedElements={['img']}` or an `img` component stops it; raw HTML is not rendered unless `rehype-raw` is added. [fetched]
- `img-src 'self'` blocks remote images; it does not stop a clicked link, nor a same-origin image proxy. [fetched for the first part, inferred for the rest]
Cache: `docs/research-cache/{supabase,python-archive-limits,react-markdown,csp}.md`.

## Traps (points of vigilance for the review)
- A column REVOKE shown under a table-wide grant would look right and do nothing.
- Protecting UPDATE and forgetting INSERT (and upsert) leaves the role open.
- The write rule on `team_members` must also cover UPDATE (moving one's row to another team) and DELETE.
- A server function that adds a member must check the caller's right itself: `service_role` and definer functions bypass RLS.
- The declared size is the attacker's: the cap and the memory limit are two guards, and each text must say what it covers.
- The memory limit must not make the worker fail to start where it is not supported, nor be skipped in silence.
- A 50 MB PDF is not an archive: the memory limit is its only guard.
- "No image" must hold for reference-style images and raw HTML, and in the CSP as a second barrier; a link stays a leak on click.
- Every changed suite pin is replaced by one at least as strict; SR15's hash moves only if that section really has to change.
- New wording must not trip the case-insensitive `sb_absent` and `fa_absent` scans.

## Open questions
1. Role: column grants on the profile table (short, works with the existing template), or a separate roles table the client cannot write (Supabase's own advice)?
2. Contract: the behaviour "an archive that lies about its size is still stopped by the memory limit" is wrong as written, `zipfile` stops it first. Reword to "is still stopped, and never expands past the declared size"?
3. Links in a chat answer: left clickable with their real address visible, or shown as plain text?
