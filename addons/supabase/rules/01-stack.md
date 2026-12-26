<!-- budget: 75 lines · addon +30 · /kit:doctor rules-budget -->
# Technical Stack

<!-- OVERRIDE of `.claude/rules/01-stack.md`: install.sh copies this file OVER the core one.
     The two drift silently — a correction to the core file does NOT reach
     here. When you edit one, diff it against the other in the same pass. -->

| Category | Technology |
| --- | --- |
| Frontend | React 19 + TypeScript 6 strict |
| Build/runtime | Vite 8 · Node 22.13+ |
| Styles | Tailwind CSS v4 |
| Backend | **Supabase**: Postgres + Auth + Storage + Edge Functions (Deno, `deno test`) |
| Data/state | TanStack Query v5 · Zustand v5 |
| Routing/forms | TanStack Router v1 · React Hook Form v7 |
| Validation/tests | Zod v4 · Vitest 4 + Testing Library |
| Lint/compiler | ESLint 10 · React Compiler 1.0 on |
| Animation | CSS or Motion by default · GSAP only when a spec asks |

Motion is the default; GSAP needs a spec line `Motion: gsap - <reason>` and never
shares a component with Motion. Versions and licences: `docs/research-cache/`
(`motion.md`, `gsap.md`). Guides: `patterns/motion.md`, `patterns/gsap.md`.

Version changes are decisions. Preserve the Node floor (ESLint 10) and verify
TypeScript against `typescript-eslint` before upgrading. React 19 takes `ref` as
a prop; no new `forwardRef`. Some bail-outs are silent (lint misses them);
never answer one with manual memoization. Details: `.claude/guides/01-stack.md`.

Settled external facts live only in `docs/research-cache/settled.md` and are read
by `/loop:research` and `doc-researcher`, never copied into a hot rule.

## The data client

| Question | Answer for this repo |
| --- | --- |
| Where does the client live? | `src/lib/supabase.ts` |
| Which files may import it? | `*.gateway.ts`, bare `services.ts`, and the composition root |
| Auth mechanism | Supabase Auth: a JWT session, refreshed by `supabase-js` |
| Server-side authorization | **RLS**: `06-database.md`, `patterns/rls.md` |
| Migrations | `supabase/migrations/`, via `/database:migration` |
| Generated DB types | `supabase gen types --linked` <!-- FILL: output path + script --> |

The first row must match `data_client.module` and `own_path` in
`.claude/project.json`; the composition roots must match `02-architecture.md`
and `data_client.composition_roots`. Change each pair together: a hook that
guards a module nobody imports guards nothing, silently.

## API keys

<!-- FILL: which key system this project is on (publishable/secret, or legacy anon/service_role), and the env var names. -->

| Key | Where it may appear | Never |
| --- | --- | --- |
| Publishable (or legacy `anon`) | Browser bundle, `src/lib/supabase.ts` | — |
| Secret (or legacy `service_role`) | Edge functions, server jobs | Anywhere the browser can load. **It bypasses RLS.** |

Names injected in edge functions, deployed and local: `patterns/edge-function.md`.

## Patterns (read IF creating)

In `.claude/skills/patterns/`:

- client, session, sign-in and sign-out, generated types → `supabase-client.md`
- policy, grant, `SECURITY DEFINER` function → `rls.md`
- upload, signed URL, object deletion → `storage.md`
- channel, presence, broadcast → `realtime.md`
- edge function, its auth, cron, webhook or tests → `edge-function*.md`
- test of a gateway or of a component that reads Supabase → `msw-supabase.md`

Scaffolding config: `.claude/skills/templates/tooling-config.md`.
