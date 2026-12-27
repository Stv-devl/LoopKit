# Coverage: supabase-stack-minors
Token profile: critical

SUP = addons/supabase, NX = addons/nextjs, FA = addons/fastapi, SK = .claude/skills, CMD = .claude/commands.

## Every item listed IN, and where it ended

| Item | End state | Where, evidence or reason |
| --- | --- | --- |
| A-16, A-33, C-13 | fixed | SUP `rules/01-stack.md`; facts of the old file in the second table |
| A-09 | fixed | SUP `patterns/realtime.md` (DELETE and RLS, private channels) |
| A-11 | fixed | SUP `templates/migration.md` (default set first) |
| A-14 | fixed | NX `patterns/nextjs-query-hydration.md` (aside deleted) |
| A-15 | fixed | NX `templates/tooling-config.md` (`server-only` alias, Vitest only) |
| A-18 | fixed | SUP `patterns/rls.md`, `templates/migration.md`, `README.md` (reason for `WITH CHECK`) |
| A-19 | fixed | SUP `templates/migration.md` (the lock blocks writes, not reads) |
| A-23 | fixed | SUP `patterns/supabase-client.md`, `patterns/realtime.md` (citations) |
| A-26 | fixed | NX `README.md` (`getQueryClient.ts` stays under coverage) |
| A-27 | fixed | the five NX files import from `services/` |
| A-28 | fixed | NX `nextjs-server-actions.md`, `nextjs-route-handlers.md` (`types/schemas.ts`) |
| A-29 | fixed | NX `nextjs-server-components.md` (`searchParams` validated) |
| A-30 | fixed | NX `templates/nextjs-page.md`, `nextjs-server-components.md` (one `<main>`) |
| A-31 | fixed | SUP `patterns/rls.md` (cost per row, `my_team_ids`) |
| A-32 | fixed | SUP `patterns/msw-supabase.md` (assert after the call) |
| C-14 | fixed | SUP `README.md` |
| A-22 | left | the spec puts it OUT: prose trim, pass 5c |
| F-17 | fixed | FA `commands/refactor/clean-python.md` |
| F-18 | fixed | FA `commands/database/migration.md` |
| F-20, F-25 | already gone | their commands were deleted by pass 5a (`2b91c3c`) |
| F-22 | fixed | FA `patterns/middleware.md` |
| F-23, F-33 | fixed | FA `README.md` |
| F-31 | fixed | FA `patterns/sse-stream.md` |
| F-32 | already gone | FA `patterns/rag-ingestion.md`, status table: `ready` with 0 chunks is allowed for a type that is not indexed |
| F-34 | fixed | FA `patterns/pytest-backend.md` (dependency group) |
| F-35, F-37 | fixed | FA `commands/backend/security.md` |
| F-36 | fixed | FA `rules/07-backend.md` |
| F-38 | left | refuted by the audit's own second review: the backend rule is the router and is loaded each session |
| K-02 | fixed | CMD `audit/security.md` |
| K-15 | fixed | CMD `stories/review.md` |
| K-17 | fixed | CMD `kit/doctor.md` |
| K-23 | fixed | `.claude/agents/designer.md` (fallback), `docs/ADAPTATION.md` (declared) |
| L-05 | fixed | CMD `loop/ship.md` |
| L-10 | fixed | CMD `loop/design-system.md` |
| L-13 | fixed | CMD `loop/small.md`, `.claude/scripts/small-dispatch-check.sh` |
| L-18 | fixed | `.claude/agents/github.md` points to CMD `loop/ship.md` |
| core: password kept in the mutation cache | fixed | SK `patterns/forms.md` |
| core: raw sign-in error logged | fixed | SK `patterns/context.md`, SUP `patterns/supabase-client.md` |
| core: optimistic write after a user change | fixed | SK `patterns/react-query.md` |
| core: user changed in another tab | fixed | SK `patterns/context.md` |
| core: loader data across a user change | fixed | SK `patterns/context.md`, `patterns/react-query.md` (rule stated) |
| core: persisted store's owner check | fixed | SK `patterns/zustand.md` |
| core: session file already tracked by git | fixed | `install.sh` warns and changes nothing |
| core: auditor and surface script | fixed | `.claude/agents/security-auditor.md`, `.claude/hooks/kit-audit-surface.py` |
| core: query string kept after sign-out (CP3) | left | a stated product choice, pinned by case CP3 |
| fastapi: conversation not filtered on `project_id` | fixed | FA `patterns/rag-chat.md` |
| fastapi: unread `project_id`, sharing inside the tenant, unstated cascade, concurrent ingestion | already gone | fixed or stated by pass 4; the sharing sentence is updated in FA `patterns/rag-chat.md` |
| fastapi: finished answer lost | fixed | FA `patterns/rag-chat.md` |
| fastapi: failed re-ingestion, raw exception stored | fixed | FA `patterns/rag-ingestion.md` |
| fastapi: upload size checked after the body | fixed | FA `patterns/file-upload.md` |
| fastapi: login and reset (delay, unencodable text, missing tests) | fixed | FA `patterns/fastapi-auth.md` |
| fastapi: what the route walk misses | fixed | FA `patterns/fastapi-auth.md` (both blind spots stated) |
| fastapi: one user holds every parse slot | fixed | FA `patterns/rag-ingestion.md` (stated, with the cap to add) |
| fastapi: model keys without `ondelete`, length or index | fixed | FA `patterns/fastapi-architecture.md`, `templates/endpoint.md` |
| supabase: body read without a limit | fixed | SUP `patterns/edge-function-webhooks.md` |
| supabase: raw error text stored or returned | fixed | the same, `edge-function-cron.md`, `functions/_shared/services/auth.service.ts` |
| supabase: retention without a DELETE right | fixed | SUP `patterns/edge-function-cron.md` |
| supabase: reused table names, out-of-order events, silent refused drain | fixed | SUP `patterns/edge-function-webhooks.md` |
| supabase: key readable in the pg_net queue | fixed | SUP `patterns/edge-function-cron.md` (stated: it cannot be closed from the project) |
| supabase: `verify_jwt` exceptions | fixed | the four patterns that state the rule, SUP `functions/README.md`, `auth-helpers.ts` |
| supabase: grants not carried to the other texts | fixed | SUP `rules/06-database.md`, `rls.md`, `supabase-client.md`, `migration.md`, `templates/migration.md` |
| supabase: storage row that can never be deleted | fixed | SUP `patterns/storage.md` |
| supabase: `trustRoleClaim` | left | stated as unproved in three texts: no page says what the gateway does |
| loop: `supabase db pull --yes` | fixed | SUP `commands/database/migration.md`, `rules/06-database.md` |

## Edited outside the plan's list

| File | Why |
| --- | --- |
| SUP `patterns/edge-function-tests.md` | `/items` alone read as a slash command to the doctor |
| FA `patterns/config-settings.md` | the 1 MB body limit goes where the app is built (review round 1) |
| `docs/Claude_Workflows.md`, `docs/RATIONALE.md` | they said ship runs `/audit:security`; it launches one auditor (review round 1) |
| `docs/research-cache/webhook-providers.md` | the source of GitHub's 25 MB cap (review round 1) |
| `templates/github/ci.yml` | its comment cited a section this pass removed (review round 1) |

## Added by the review fixes, beyond the Majors

Each closes a Minor of round 1 or round 2.

| Change | Why |
| --- | --- |
| FA separate `reset_limiter`, 3 an hour | at login's rate one address could receive thousands of mails a day |
| FA e-mail refused when it holds a lone surrogate or a NUL | both answered 500 on a public route |
| FA `server_default` and `ix_lots_tenant_id` in the migration examples | old code still inserts during the deploy; the model declares that index |
| FA delete service for a parent of documents | a cascade leaves their files and vectors behind |
| SUP `CREATE EXTENSION`, one `REVOKE DELETE` per table | the jobs need them; tables made under the old default grants kept `DELETE` |
| Next `id` and `tabIndex` on `main` | the target of the skip link in `patterns/a11y.md` |
| Audit triggers for sign-up, password change and reset | they carry a password, the reason of the `gcTime: 0` rule |

## The old Supabase stack rule, fact by fact

`addons/supabase/rules/01-stack.md` went from 148 to 70 lines. Checked with a search of the exact term on 2026-12-26.

| Fact in the old rule | Home now |
| --- | --- |
| Stack rows, versions | the rule itself, on the core's rows |
| TypeScript below 6.1 because of `typescript-eslint` | `guides/01-stack.md`, `templates/tooling-config.md`, `settled.md` |
| Node 22.13 floor | the rule |
| Vite 8 is ESM-only | `templates/tooling-config.md` (added by this pass: it was nowhere else) |
| React 19: `ref` is a prop | the rule |
| React Compiler on, silent bail-outs, no manual memoization | the rule, `03-conventions.md`, `guides/01-stack.md` |
| `unsupported-syntax`, `--max-warnings`, the dead compiler plugin | `templates/tooling-config.md` |
| The five test lint rules | `templates/tooling-config.md`, `settled.md` |
| `it.todo` is not caught by the lint | `guides/review/tests.md`, `settled.md` |
| `@hookform/resolvers` | `patterns/forms.md` |
| File-based routes | `patterns/guards.md` |
| The ledger is cold, no dated table in a rule | the rule |
| Data client table, twin in `project.json` | the rule |
| Key table, the secret key bypasses RLS | the rule |
| Two key systems, their prefixes, both working today | SUP `README.md` ("API keys"); the rule keeps the marker asking which one the project uses |
| Names injected in edge functions, plural forms are JSON | `patterns/edge-function.md`, SUP `README.md` |
| Edge function layout | `02-architecture.md` (Backend), `patterns/edge-function*.md`, routed from the rule |

Dropped on purpose: "(Rolldown)" beside Vite 8, and the paragraphs explaining how the file used to copy the core.

Added, absent before: Motion and GSAP rule, composition root, the route to every Supabase pattern.
