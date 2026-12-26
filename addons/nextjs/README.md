# Addon — Next.js (App Router)

The core kit and `--react-ts` describe a Vite SPA. This addon carries the parts
that only make sense on Next.js with the App Router: the stack, architecture and
state rules (server first), the Server Component, Server Action, Route Handler and
Query hydration patterns, and a page template.

Pass 1 of three is the rules, patterns and installer. The hooks are pass 2 (done:
the client boundary and the authz surface) and the CI and ship gates are pass 3
(done: the Next CI, the `NEXT_PUBLIC_*` bundle-secret scan, the Next `ci.md` and
`tooling-config.md`).

On a `critical` pass, `/loop:ship` arms the `authz` audit when the diff touches any of these:
- a Server Action file (`actions.*`, `*.actions.*`, a `"use server"` line);
- a Route Handler (`src/app/**/route.*`);
- the session helper `src/lib/session.*`;
- the proxy (`proxy.*` or `middleware.*`, at the project root or in `src/`);
- `next.config.*`;
- an added `'use cache'` directive or `unstable_cache(` call.

The session helper and the proxy also arm `session`. A Server Component read, a
repository or a gateway arms neither: the review's security dimension covers them.

## Install

```bash
./install.sh /path/to/project --nextjs
```

`--nextjs` implies `--react-ts`. It is refused with `--supabase` or `--fastapi`
(exit 1, nothing written): those combinations are a later decision.

**Fresh install only.** On a project that already carries a kit install (core,
`--react-ts`, Supabase), the three overrides come back as `.new` files to merge by
hand, while `project.json` is still wired: the doctor then reports composition-roots
until you merge.

## Wiring

Done by the installer:

- `rules/01-stack.md`, `02-architecture.md`, `04-state.md` copy over the core ones.
- The four `nextjs-*` patterns and `templates/nextjs-page.md` are installed.
- `project.json` `data_client.composition_roots` becomes `["app/layout.tsx"]` when it
  was still the default; a value of your own is kept. The client stays
  `lib/client.ts`; no protected dir is added (`src/` already is).
- `.github/workflows/ci.yml` is the Next CI (`github/ci.yml`: `next build`, the ESLint
  CLI, the `NEXT_PUBLIC_*` scan), unless `--no-ci`. No `deploy.yml`: `--deploy` is
  refused with `--nextjs`.
- `templates/ci.md` and `templates/tooling-config.md` are the Next versions
  (`vitest.config.mts`, `eslint.config.mjs` on `eslint-config-next`).

Manual:

1. Create the app: `npx create-next-app --src-dir` (the checks read `src/app/`).
2. Create `src/lib/client.ts` with `import "server-only"` on its first line.
3. `00-project.md` commands: `next build` and the ESLint CLI (`next lint` is removed);
   the `package.json` scripts are in `templates/tooling-config.md`.
4. Fill the `<...>` rows of `01-stack.md` (data source, auth, migrations). A store copied
   from `patterns/zustand.md` uses `process.env.NODE_ENV !== 'production'` where it says
   `import.meta.env.DEV`, which only Vite defines.
5. Query regions only: `src/lib/getQueryClient.ts` exports `getBrowserQueryClient(userId)`
   for `Providers` (in the browser, one client per signed-in user) and `getQueryClient`
   for Server Components only (a new client per call), built from the lib-core
   `defaultOptions`. It replaces the module singleton of `src/lib/queryClient.ts` and now
   carries those defaults itself: `staleTime`, `gcTime`, the `retry` predicate, `mutations.retry`. `05-testing.md`'s
   coverage exclusion names only `lib/queryClient.ts`: adapt it for the new file.

## Files

| File | Role |
| --- | --- |
| `rules/01-stack.md` | Next 16 stack, data-client row (`src/lib/client.ts`, `server-only`) |
| `rules/02-architecture.md` | `src/app/` vs `src/features/`, composition root, server/client rule |
| `rules/04-state.md` | Server-first ownership table |
| `skills/patterns/nextjs-server-components.md` | RSC reads, the boundary, E2E for async RSC |
| `skills/patterns/nextjs-server-actions.md` | `'use server'`, auth, Zod, `Result<T>` form state |
| `skills/patterns/nextjs-route-handlers.md` | `route.ts`, same layers, auth inside |
| `skills/patterns/nextjs-query-hydration.md` | Providers, prefetch, `HydrationBoundary` |
| `skills/templates/nextjs-page.md` | page, layout, loading, error, not-found |
| `skills/templates/ci.md` | the Next CI guide (replaces the core one) |
| `skills/templates/tooling-config.md` | `next.config.ts`, `vitest.config.mts`, `eslint.config.mjs` |
| `github/ci.yml` | the Next CI workflow (installed as `.github/workflows/ci.yml`) |

The Next 16 facts live in the Next.js rows of `docs/research-cache/settled.md`, not here.

## Not covered yet

- **Sizes.** The kit has no size gate, Vite included: the 02-architecture limits on
  `page.tsx` / `layout.tsx` are stated, never checked.
- **A root `app/` without `--src-dir`.** The hooks read `src/` only: install with
  `create-next-app --src-dir`.
- **CD for Next.** No `deploy.yml` and `--deploy` refused with `--nextjs`: the core CD
  publishes a static `dist/`, a Next build is a server. Deploy outside the kit and
  declare it in `CLAUDE.md`, section Environment.
- **The `00-project.md` commands.** The addon does not override `00-project.md`:
  name `next build` and the ESLint CLI there by hand (manual step 3).

## Traps

- **A Server Action is a public endpoint.** Auth and Zod validation go inside it.
- **`revalidateTag` takes two arguments** and `params`/`searchParams`/`cookies()` are
  Promises: read the settled rows before writing against Next 16.
- **Async Server Components cannot be tested with Vitest**: E2E (Playwright).
- **The data client in a Client Component** is denied by `enforce-architecture.py`:
  a `"use client"` file importing a gateway, a repository, `services.ts`, the data
  client or `server-only` is refused, and so is a `*.client-gateway.ts` importing the
  data client. `server-only` stays the build-time backstop.
- **Overrides drift from core silently.** Diff each against its core twin when editing.
