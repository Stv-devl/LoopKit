<!-- budget: 85 lines · addon +13 · /kit:doctor rules-budget -->
# Clean Architecture

<!-- OVERRIDE of `.claude/rules/02-architecture.md`: install.sh copies this file OVER the core one.
     The two drift silently: when you edit one, diff it against the other in the same pass. -->

## Project Structure

`src/app/` holds routing and composition only: layout, page, loading, error,
not-found, `route.ts`. `src/features/<name>/` owns domain types/schemas,
`services/`, hooks, UI state, components, and its `actions.ts` (Server Actions).
Shared leaf roots are `src/components`, `hooks`, `lib`, `types`, `stores`,
`config`; `src/app` and `providers` are wiring. Cross-runtime schemas live in
`shared/schemas` when present.

## Services — Role of each file

| File | Responsibility |
| --- | --- |
| `*.gateway.ts` | raw DB/API calls (server only); row schemas live in `types/schemas.ts` |
| `*.client-gateway.ts` | `fetch` to Route Handlers for client hooks; never imports `src/lib/client.ts` |
| `*.mapper.ts` | typed raw row ↔ domain, pure, no casts |
| `*.repository.ts` | gateway + mapper, returns `Result<T>` |
| `*.errors.ts` | feature codes extending shared `ServiceError` |
| `*.utils.ts` | pure logic, no external dependency |
| bare `services.ts` | unsplit data layer |

The unsplit name is exactly `services.ts`, never `<name>.services.ts`: the TDD
matcher and data-client allowlist otherwise disagree. `types.ts` contains no
transport shape. `hooks.ts` calls the repository, or the client gateway when it is
a `"use client"` file, never the data client.

## Result Type

`Result<T>`, `ok`, `err`, `unwrap`, `ServiceError` and `formatServiceError` come
once from `.claude/skills/templates/lib-core.md`; never redefine or throw across
the repository boundary.

## The data client and the composition root

May import the client: its own module, `*.gateway.ts`, bare `services.ts`, and
the composition root: `src/app/layout.tsx`. Providers, guards,
route helpers, hooks and UI use repositories. Keep this line synchronized with
`data_client.composition_roots` in `.claude/project.json`.

## Server and Client

A `"use client"` file never imports a gateway, a repository or the data client; its
hooks call a client gateway. Server Components and Server Actions call the repository.
Props that cross the boundary are serializable. Server Actions, Route Handlers and
Server Component reads are public surfaces: each checks auth, scopes by user, validates.

## File size thresholds

| Type | Max lines |
| --- | --- |
| Component, `page.tsx`, `layout.tsx` | 150 |
| Hook | 100 |
| `hooks.ts` | 300 |
| `services.ts` | 150, or split at 3 domains |

Exemptions: `.claude/.size-exempt` — exact path plus reason, read before reporting.

## Dependency Flow and Import Rules

Pages → components → hooks/stores → repository → gateway → client; a client hook ends
at its client gateway; mapper stays pure below the repository.

**Forbidden:** `features/A` → `features/B`; and shared leaf code
(`src/components/*`, `src/hooks/*`, `src/lib/*`, `src/types/*`, `src/stores/*`,
`src/config/*`) → `features/*`. Shared code takes behaviour as a parameter;
routes/providers inject it. If two features share logic, move it down once.

No business logic in pages/components. Use `index.ts` only for 20+ exports.

## Backend (fill or delete)

Server Actions and Route Handlers are the backend: authorize inside each.
Server roots: none.

## Router

Before creating a surface, read `.claude/skills/project-rules/SKILL.md`; it routes to
the one template/pattern needed (Next.js: `patterns/nextjs-*.md`, `templates/nextjs-page.md`).
Rationale and seam exceptions: `.claude/guides/02-architecture.md`.
