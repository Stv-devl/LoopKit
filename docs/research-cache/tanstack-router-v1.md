---
topic: tanstack-router-v1
checked: 2026-12-24
stability: pinned
sources:
  - https://raw.githubusercontent.com/TanStack/router/main/packages/react-router/src/link.tsx
  - https://raw.githubusercontent.com/TanStack/router/main/packages/router-core/src/router.ts
  - https://raw.githubusercontent.com/TanStack/router/main/packages/router-core/src/redirect.ts
  - https://raw.githubusercontent.com/TanStack/router/main/docs/router/guide/authenticated-routes.md
  - https://raw.githubusercontent.com/TanStack/router/main/docs/router/guide/router-context.md
  - https://raw.githubusercontent.com/TanStack/router/main/docs/router/guide/search-params.md
  - https://raw.githubusercontent.com/TanStack/router/main/examples/react/authenticated-routes/src/routes/login.tsx
  - https://raw.githubusercontent.com/react-hook-form/react-hook-form/master/src/logic/createFormControl.ts
  - https://raw.githubusercontent.com/colinhacks/zod/main/packages/zod/src/v4/core/schemas.ts
  - https://registry.npmjs.org/@tanstack/react-router/latest
---

Versions: `@tanstack/react-router` latest on npm is 1.172.1 (router-core 1.173.1,
Node >=20.19). Sources above were read on `main` / `master`, not at a release tag,
through a summarising fetcher: statements are its reading of the files, with short
excerpts only.

## 1. `Link` `activeOptions` and `aria-current` (link.tsx)

- `exact`: off unless set (the code branches on `if (activeOptions?.exact)`).
  Off = the current path starts with the link path at a segment boundary
  (`/a` matches `/a/b`, not `/ab`).
- `includeSearch`: **on** by default. Without `exact` the search match is partial
  (extra keys in the current URL are allowed).
- `includeHash`: off by default. `explicitUndefined`: off by default.
- An active Link sets `aria-current="page"` and `data-status="active"` by itself.
  External, blocked links are never active.
- So `<Link to="/app">` **is** active on `/app/items`, with `aria-current="page"`.
- Active only on `/app`, whatever the search params:
  `activeOptions={{ exact: true, includeSearch: false }}`.

## 2. `to` versus `href` (router.ts, redirect.ts)

- `href` is the option for a full path with query and hash: `buildLocation` runs
  `parseHref(dest.href)` and sets `to`, `search`, `hash` from it. This covers
  `navigate({ href })`; `redirect({ href })` also sets the `Location` header.
- `to` is a route path: it goes to `resolvePath`, and search comes from the
  `search` option. Nothing read splits a `?` out of `to`. Do not pass a saved
  full path as `to`.
- Docs return the user after login with `router.history.push(search.redirect)`,
  preferred over `router.navigate` because the whole URL is replaced.
- External origin through `href`: allowed for allowlisted protocols, as a full
  document navigation. `navigate`: any `href` with a scheme (even same-origin) or
  `reloadDocument` takes the document path; `documentNavigation` blocks a
  protocol outside `router.protocolAllowlist` (warning outside production).
- `redirect` resolution: throws on a protocol-relative href or a non-allowlisted
  scheme; a same-origin absolute http(s) URL is turned into a path; if a scheme
  remains, `reloadDocument = true`.
- `<Link to="https://…">`: plain anchor, no router click handler, no preload, no
  active state; disallowed scheme gives no `href`, `aria-disabled`.
- No origin check exists: an allowlisted external URL is followed. Validating a
  redirect-back value stays the app's job.

## 3. `location.href` in `beforeLoad`

`parseLocation`: `href = pathname + searchStr + hash`, no origin. `pathname` has
no search or hash; `search` is the parsed object; `hash` has no `#`. The auth
guide puts `location.href` in a `redirect` search param (and warns against
`router.state.resolvedLocation`, which can lag).

## 4. Router context with auth from a hook

- `createRootRouteWithContext<MyRouterContext>()(…)`;
  `createRouter({ routeTree, context: { auth: undefined! } })`; an inner
  component inside the auth provider calls the hook and renders
  `<RouterProvider router={router} context={{ auth }} />`. Hooks cannot be called
  in `beforeLoad` / `loader`.
- Changing context does not re-run guards: `router.update()` neither loads nor
  invalidates on `context`. The router-context guide: call `router.invalidate()`
  to recompute context when auth state changes (its example calls it in an
  auth-state listener, without `await`).
- `invalidate()` returns the `load()` promise.
- The official example's login does `await auth.login()`,
  `await router.invalidate()`, `await sleep(1)` (commented as a hack while the
  React auth state updates), then `await navigate({ to })`. Consequence: right
  after login, the context seen by the router may still be the previous one.
  No documented clean alternative was found; no `useEffect` recipe was read.

## 5. `validateSearch` with Zod v4

- No adapter: pass the schema directly (Standard Schema). `.catch()` keeps type
  inference. `zodValidator` / `fallback()` are for Zod v3.
- Link's `search` follows the schema **input** type. In Zod v4 core,
  `$ZodDefault` has `optin: "defaulted"` (key optional in input), whereas
  `$ZodCatch` has `optin: T["_zod"]["optin"]` (inherits the inner schema).
- Derived from those types, not compiled: `z.number().catch(1)` leaves the key
  **required** on `Link` / `navigate`; `.default(1).catch(1)` or
  `.optional().catch(undefined)` makes it optional.
- `.default()` alone lets a malformed value throw (route `errorComponent`,
  `routerCode: VALIDATE_SEARCH`); `.catch()` silently substitutes.

## 6. React Hook Form v7 `handleSubmit`

`isSubmitting` is set true before validation, `onValid` is awaited, and it is set
false in a `finally` (only for the latest submission). So it stays true until a
returned promise settles; a callback that does not return the promise (e.g.
`mutate()`) does not hold it. `onValid(values, event)`: the second argument is the
submit event. A throw from `onValid` is rethrown.

## Not found

- The API page `docs/router/api/router/ActiveOptionsType.md` returns 404 at that
  path; defaults above come from source.
- Behaviour of a `?` written inside `to` (`resolvePath` in `path.ts` not read).
- Exact content of `DEFAULT_PROTOCOL_ALLOWLIST` (search snippets of the
  RouterOptions docs name `http:` / `https:`; full list not read).
- Whether `router.invalidate()` should be awaited: docs give no rule.
- How `navigate({ href })` treats a protocol-relative `//host` value.
