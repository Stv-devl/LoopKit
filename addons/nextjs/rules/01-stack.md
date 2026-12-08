<!-- budget: 60 lines · addon +15 · /kit:doctor rules-budget -->
# Technical Stack

<!-- OVERRIDE of `.claude/rules/01-stack.md`: install.sh copies this file OVER the core one.
     The two drift silently — a correction to the core file does NOT reach
     here. When you edit one, diff it against the other in the same pass. -->

| Category | Technology |
| --- | --- |
| Frontend | Next.js 16 App Router (Turbopack) · React 19 + TypeScript 6 strict |
| Build/runtime | `next dev` / `next build` · Node 20.9+ (Next floor) |
| Styles | Tailwind CSS v4 |
| Backend | Server Components, Server Actions, Route Handlers: <name the data source> |
| Data/state | Server first (repository) · TanStack Query v5 for interactive client state · Zustand v5 |
| Routing/forms | App Router file routes · React Hook Form v7 |
| Validation/tests | Zod v4 · Vitest 4 + Testing Library (async Server Components → Playwright E2E) |
| Lint/compiler | ESLint CLI flat config on `eslint-config-next` (no `next lint`) · React Compiler 1.0 on |
| Animation | CSS or Motion by default · GSAP only when a spec asks |

Motion is the default; GSAP needs a spec line `Motion: gsap - <reason>` and never
shares a component with Motion. Versions and licences: `docs/research-cache/`
(`motion.md`, `gsap.md`). Guides: `patterns/motion.md`, `patterns/gsap.md`.

Version changes are decisions. Next 16 facts that bite (fetch caching,
`revalidateTag`, async request APIs, `next lint`, Turbopack, Vitest limits) are
the Next.js rows of `docs/research-cache/settled.md`; read them, never copy them
here. React 19 takes `ref` as a prop; no new `forwardRef`. Compiler bail-outs are
red lint findings, never a reason to add manual memoization.
Details: `.claude/guides/01-stack.md`.

Settled external facts live only in `docs/research-cache/settled.md` and are read
by `/loop:research` and `doc-researcher`, never copied into a hot rule.

## The data client

| Question | Answer for this repo |
| --- | --- |
| Where does the client live? | `src/lib/client.ts` (imports `server-only`) |
| Which files may import it? | `*.gateway.ts`, bare `services.ts`, and the composition root |
| Auth mechanism | <session / JWT / cookie> |
| Server-side authorization | every Server Action, Route Handler and Server Component read checks it itself and scopes by `user.id` (each is a public surface); or <RLS / middleware — name it> |
| Migrations | <tool + folder, or n/a> |

The client module imports `server-only`, so a Client Component that reaches it
fails the build. Only `NEXT_PUBLIC_*` variables reach the browser bundle.

The first row must match `data_client.module` and `own_path` in
`.claude/project.json`; the composition roots must match `02-architecture.md`
and `data_client.composition_roots`. Change each pair together. Supabase projects replace
this file with the addon copy.

Scaffolding config: `.claude/skills/templates/tooling-config.md` (the Next version:
`vitest.config.mts`, ESLint CLI on `eslint-config-next`). See `NEXTJS-ADDON.md`.
