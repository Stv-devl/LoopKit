# Addon — Next.js (App Router)

The core kit and `--react-ts` describe a Vite SPA. This addon carries the parts
that only make sense on Next.js with the App Router: the stack, architecture and
state rules (server first), the Server Component, Server Action, Route Handler and
Query hydration patterns, and a page template.

Pass 1 of three is the rules, patterns and installer. The hooks are pass 2 (done:
the client boundary and the authz surface) and the CI and ship gates are pass 3
(see "Not covered yet").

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

Manual:

1. Create the app: `npx create-next-app --src-dir` (the checks read `src/app/`).
2. Create `src/lib/client.ts` with `import "server-only"` on its first line.
3. `00-project.md` commands: `next build` and the ESLint CLI (`next lint` is removed).
4. `templates/ci.md` and `templates/tooling-config.md` still describe Vite
   (`vite.config`, `VITE_`): adapt them by hand.
5. Fill the `<...>` rows of `01-stack.md` (data source, auth, migrations).
6. Query regions only: `src/lib/getQueryClient.ts` exports `getQueryClient` (fresh per
   server request, a singleton in the browser, built from the lib-core `defaultOptions`).
   It replaces the module singleton of `src/lib/queryClient.ts` and now carries those
   defaults itself: `staleTime`, `gcTime`, the `retry` predicate, `mutations.retry`. `05-testing.md`'s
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

The Next 16 facts live in the Next.js rows of `docs/research-cache/settled.md`, not here.

## Not covered yet

- **Sizes.** The kit has no size gate, Vite included: the 02-architecture limits on
  `page.tsx` / `layout.tsx` are stated, never checked.
- **A root `app/` without `--src-dir`.** The hooks read `src/` only: install with
  `create-next-app --src-dir`.
- **CI and ship gates (pass 3).** `next build`, `next lint` replacement and the
  `NEXT_PUBLIC_*` bundle-secret scan do not run.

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
