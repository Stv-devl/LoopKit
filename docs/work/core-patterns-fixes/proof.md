# Proof: core-patterns-fixes   (plan: docs/work/core-patterns-fixes/plan.md)
Token profile: critical

Throwaway app outside the repo, built on 2026-12-24 by copying the corrected blocks. Versions: react 19.3, router 1.172, query 5.108,
vite 8.4.6, plugin-react 6.4.0, vitest 4.1.12, eslint 10.17.0, typescript 6.0.3, zod 4.6.7, Node 24.11, chromium 1255.
A read-only script compared each copy with its block.

## Results
| Case | Result | Evidence |
| --- | --- | --- |
| V1 typecheck, lint, build, tests | pass | see "Final run" |
| V2 session | pass, 11 cases | histories of 1 to 4 entries. Constant key: only the direct A to B case fails. No `onAuthEvent`: 6 fail |
| V3 redirect | pass | 14 refused values, 5 accepted and kept as written |
| V4 rows, both variants | pass | a marker in the bad row is absent from everything `console.error` received; 1 call on `invalid_response`, 2 on `db_error` |
| V5 compiler | pass | `const $ = import_compiler_runtime.c(15)` in `ItemsPage`; 0 match with the old config, whose build is green too |
| V6 one warning | pass | exit 1 with the script's flag, exit 0 without it |
| V7 filter in a browser, 800 ms data | pass | green with the feature, red when the filter does nothing |
| V7b debounced input in a browser | pass | one write per pause, no character lost, back and forward update the input, sort kept |
| V8 navigation | pass | one `aria-current` on `/app/items`; `/app?x=1` marks the dashboard |
| Login and logout in a browser | pass | no reload, no row of the previous user, filters restored |
| V9 Supabase | pass, 12 tests before review 1 | 4 schema drifts each fail the typecheck; `getItems`; provider; an unreadable session logs field paths only |
| V9 Next | pass, 4 tests before review 1 | new user and new child in one commit; server branch gives two clients; shared client without key: red |

## What the app found, fixed in the kit
- The lint block crashed ESLint (`settings.vitest.typecheck` makes `valid-title` ask for type information). Core, Next, and the ledger.
- `renderWithProviders` did not typecheck; the `/app/items` route used `ItemsPage` without importing it.
- `supabase-client.md` never defined the `getSession` its provider calls. Its `signIn` differed from the core contract.
- The schema test next to the route made the route generator warn: `-items.test.ts`.
- Copied blocks carry comments that the kit's comment hook refuses: one line in `project-rules`.
Cases: CP15, seen red on 8 checks. The Supabase `getSession` check was added after its fix; its red is the typecheck of the app.

## After review 1 (2026-12-25), changed blocks copied again
Each case seen green, then red with the copy mutated, then restored.
| Case | Mutation that turns it red |
| --- | --- |
| expiry then B, A directly to B: no selection and no row of A (core, Supabase) | no `onUserChange`; no `clear()` |
| expiry with no event, then A again: selection and cache kept | the same user treated as another one |
| a list mounted as guest and kept through the sign-in shows B's rows (core, Supabase, real Supabase client on a stubbed `fetch`) | `clear()` instead of `resetQueries()` |
| the login input keeps its node and value while the guard read is held | the key grows from a guest too |
| failed boot read, then an event: cache and stores emptied | the failed read recorded as a guest |
| refused credentials and a failed call: two messages | one code for both |
| a refused login raises no unhandled rejection, in a browser too | the `catch` dropped |
| 404 on a single read: `not_found`, 1 call; 500: `db_error`, 2 calls | no 404 normalisation |
| Next: a new `userId` resets stores and cache, the first mount does not | no reset; one shared client; no early return |
| Next: a store typechecks without `vite/client` | `import.meta.env.DEV`: TS2339 |

The app found five more defects, all fixed (CP1, CP4, CP14): the guest's rows kept after a sign-in, the Vite-only flag under Next, no word on
persisted user stores, the first Next render, the unhandled rejection. Observed and only written down: a full reload that comes back as
another user keeps a persisted selection; no store shown by the kit is both persisted and user-scoped.

## After review 2 (2026-12-26), a second small app
The first app was lost with `/tmp`. Only the blocks changed by this round and what they import were copied again; every other block is unchanged
since "Final run". Versions: react 19.3.1, query 5.108.10, zustand 5.1.1, supabase-js 2.121.0, vitest 4.1.12, typescript 6.0.3. `tsc --noEmit`
clean, `11 passed`; with the old code put back, the three cases marked (red) fail and the others pass.
| Block | Cases |
| --- | --- |
| Next `Providers` | A unmounts, B mounts: no selection of A (red) · A unmounts, A mounts: kept · A to B in place · A to guest in place · first mount under StrictMode keeps the stores · a server render for B changes nothing for A |
| Supabase `signIn`, real client on a stubbed `fetch` | wrong password · unconfirmed e-mail (red) · rate limit (red) · lost connection and 503 stay `network_error` |

Not run: Next itself (that a signed-in group layout unmounts on sign-out is its documented behaviour), and lint on this second app.

## Final run
On the texts after review 1: `tsc --noEmit` clean, `eslint . --max-warnings=0` clean, build clean, also with the template's `vite.config.ts` as
written after deleting `routeTree.gen.ts`. Core `17 files, 103 tests`, Supabase `7 files, 26 tests`, Next `3 files, 8 tests`,
browser flows `9 passed`. Lint probes: a test with only `expectTypeOf` is accepted, one without assertion is refused.
Both guard components tested (loading, fallback, children, no navigation); `GuestGuard` was written from its sentence in `guards.md`.

## Justified differences between copies and blocks
- Implementation comments and path lines dropped (the comment hook refuses them).
- `vite.config.ts`: test block merged in. `eslint.config.js`: `variants/` ignored.
- `hooks.ts`, Supabase `auth.repository.ts`, `schemas.ts`: several blocks of the kit go into one file, imports merged.
- Supabase `AuthProvider.tsx`: the declarations of `context.md` added, as its note says.
- Test excerpts: the import header of `tests.md` added; the hooks test passes a search to `useItems`.
- Next store: the `NODE_ENV` flag, as the addon now says.

## Stubs
`@/lib/client`, auth gateway (in-memory server), item gateway, mapper, repository and list, `State`, `GlobalLoadingBar`,
`PublicLayout`, `LocaleProvider`, `LoginPage`, factories, the generated Supabase types, the Next `lib/session.ts`.

## Not executed
- Next.js itself: server rendering, the redirect of a Server Action and the new layout render that follows, dynamic routes, hydration.
- A real Supabase project: sign-in, token refresh, channel teardown.
- The compiled build in a browser: the browser runs used the dev server.
- Realtime, optimistic mutation, toast, MSW gateway test and PR screenshot blocks: not copied.
- Coverage: 89 % lines in the app, below the 90 floor. The uncovered lines are mostly stubs and blocks that ship without tests.
- IN104: only the "new file" leg was seen red; the suite stops at the first failure, so "existing" and "old block" were seen green only.

## Minors
| Id | State | Fix or reason |
| --- | --- | --- |
| P-01 | taken | rows for `forms.md` and `fixtures.md` in `project-rules` |
| P-04 | taken | `src/main.tsx` block in `guards.md` |
| P-05, P-13, P-16 | taken | password field, "Se connecter", `Promise<void>`, data-only submit, schema in `types/schemas.ts` |
| P-06 | taken | "drop the snippet comments", JSDoc within 10 lines |
| P-07, P-09 | taken | exported schema, debounced input |
| P-08 | taken | `vi.resetAllMocks()` in the repository test |
| P-10 | taken | the wrong reason is gone from `guards.md` and `react-query.md` |
| P-11, P-12 | taken | origin check with `URL`, `href` kept with its filters |
| P-14 | taken | `user-event`, `react` and `dom` in the install lines |
| P-15 | taken | the old logout example is gone |
| P-17 | taken | `itemKeys.remove`, `enabled` in `useItemName` |
| P-18 | taken | `onError` receives an `Error` |
| P-19 | taken | the installer ships the two animation caches |
| P-20 | taken | addon files named as installed |
| C-04 | taken | neutral wording, Next `searchParams` named |
| NEW-1 to NEW-4 | taken | found by research, contracts 3, 7 and 15 |
| N-02 | taken in part | refuted at run time (the query survives `to`); `href` used because it is the documented form |
| T-03 | left out | outside the contract with T-10 to T-18: `component.md` and wording, for pass 5 |
