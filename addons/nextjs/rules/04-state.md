<!-- budget: 32 lines · addon +10 · /kit:doctor rules-budget -->
# State Management

<!-- OVERRIDE of `.claude/rules/04-state.md`: install.sh copies this file OVER the core one.
     The two drift silently: when you edit one, diff it against the other in the same pass. -->

| Origin/behaviour | Owner |
| --- | --- |
| Server data | read in a Server Component through the repository |
| Mutation | Server Action returning a mapped `Result<T>` outcome (expected errors as values, `useActionState`), then `revalidatePath`/`updateTag` before `redirect` |
| Polling, optimistic, infinite | TanStack Query for interactive client state only, hydrated with `HydrationBoundary`; `queryFn` via a client gateway, never a Server Action |
| Shareable filter/sort/page/tab | `searchParams` (a Promise) |
| Shared client UI/preferences | feature or app Zustand store |
| Local UI | component `useState`; non-rendered mutable value → `useRef` |
| Session, locale, injected config | one-purpose Context provider |
| Realtime transport | client gateway (or gateway → repository on the server) → Query cache |

Never mirror server data into Zustand, Context or `useState`; never store a
derived value. Providers do not fetch server data except the session. A selection
id/open flag is client UI state, not a copied row. Context carries outside wiring;
Zustand carries client-owned state and persisted preferences.

Read the matching pattern only when creating that mechanism:
`patterns/nextjs-server-components.md`, `nextjs-server-actions.md`,
`nextjs-route-handlers.md`, `nextjs-query-hydration.md`, `react-query.md`,
`zustand.md`, `local-state.md`, or `context.md`. Placement rationale:
`.claude/guides/04-state.md`.
