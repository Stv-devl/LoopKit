---
topic: nextjs
checked: 2026-12-07
stability: volatile
sources:
  - https://registry.npmjs.org/next/latest
  - https://nextjs.org/docs/app/getting-started/server-and-client-components
  - https://nextjs.org/docs/app/getting-started/caching
  - https://nextjs.org/docs/app/getting-started/mutating-data
  - https://tanstack.com/query/latest/docs/framework/react/guides/advanced-ssr
  - https://nextjs.org/docs/app/guides/testing/vitest
  - https://nextjs.org/docs/app/api-reference/config/eslint
  - https://nextjs.org/docs/app/guides/upgrading/version-16
  - https://nextjs.org/docs/app/guides/caching-without-cache-components
  - https://nextjs.org/docs/app/getting-started/error-handling
  - https://nextjs.org/docs/app/guides/migrating/app-router-migration
---

Checked 2026-12-07. Next.js moves on its own schedule (16.x minors change flags),
so re-check after 30 days. Docs pages carried `lastUpdated` 2026-10 to 2026-12.

## 1. Version, App Router, Pages Router, bundler
- Current stable: **Next.js 16.5.1** (npm `latest`). `engines.node >=20.9.0`;
  `peerDependencies.react ^18.2.0 || ^19.0.0` (App Router runs on the React 19.2
  canary bundled with Next; the upgrade guide names React 19.2). Min TypeScript 5.1.
- App Router is the documented default: `create-next-app` defaults enable Cache
  Components and Partial Prefetching; layouts and pages are Server Components by default.
- Pages Router: no page I read labels it deprecated or maintained. The migration
  guide (stale, written for v13) says `app` and `pages` co-exist, and `pages/api`
  "continue to work". See Not found.
- Turbopack is stable and the **default for `next dev` and `next build`** since 16.
  A custom `webpack` config makes `next build` FAIL unless `--webpack` or
  `--turbopack` is passed. Opt out with `--webpack`. `next dev` and `next build`
  use separate output dirs (`.next/dev`).
- Also 16: `middleware` renamed `proxy` (nodejs runtime only); React Compiler is
  stable via `reactCompiler: true` (not default, needs `babel-plugin-react-compiler`).

## 2. Server and client boundary
- `"use client"` declares the boundary between the Server and Client module graphs.
  Everything the file imports, and the components it renders directly, ships in the
  client bundle. Server Components passed as `children`/props are NOT pulled into
  the client graph (rendered on the server).
- Server Component may import and render a Client Component. A Client Component
  cannot import a Server Component, but receives one as a prop (`children` slot).
- Props crossing the boundary must be serializable by React (serialized into the
  RSC payload). Docs advise passing only the fields used.
- `server-only`: import it in server-only modules. A client import produces a
  **build-time error**. Next handles the import internally (the npm package contents
  are not used); installing the package is optional, and only needed to satisfy
  lint "extraneous dependency" rules. `client-only` is the mirror. The exact error
  text is not in the docs I read.
- Env: only `NEXT_PUBLIC_`-prefixed vars are included in the client bundle; any
  other var is replaced by an **empty string** in client code. To read env at runtime
  rather than bundle time, `await connection()` first. `serverRuntimeConfig` and
  `publicRuntimeConfig` were removed in 16.
- Context providers must be Client Components taking `children`; render them as
  deep as possible (wrap `{children}`, not `<html>`).

## 3. Data fetching and caching (16.x)
- Without Cache Components: `fetch` is **not cached by default**; opt in with
  `cache: 'force-cache'` (or `next.revalidate`). The v13-era migration guide says
  the default is `force-cache`: stale, the newer caching guides win.
- With `cacheComponents: true` (on by default for new `create-next-app` apps):
  caching is explicit via the `'use cache'` directive (function, component or file
  level). Recommended to pair with `cacheLife`. Uncached or runtime reads must sit
  behind `<Suspense>` or the dev overlay flags a blocking route. Default render model
  is Partial Prerendering. `cacheComponents` and `partialPrefetching` are config
  flags in `next.config.ts` (both slated to become always-on next major). Docs do
  not use the word "stable" for `'use cache'`; it is the documented primary model.
- Stable (no `unstable_` prefix since 16.0): `cacheLife`, `cacheTag` from
  `next/cache`. `revalidatePath` and `revalidateTag` exist; **`revalidateTag` now
  requires a 2nd argument** (a cacheLife profile, e.g. `revalidateTag('posts','max')`),
  one-arg form is deprecated and a TS error. New: `updateTag(tag)` (Server Actions
  only, read-your-writes) and `refresh()` (refreshes client router, does not
  revalidate tags). `unstable_cache` is the previous-model equivalent.
- `cookies()`, `headers()`, `draftMode()`, `params`, `searchParams` are **async
  (Promises)**: sync access fully removed in 16. Use `await`. `npx next typegen`
  generates `PageProps<'/route'>`, `LayoutProps`, `RouteContext` helpers.
- `React.cache` dedupes non-fetch reads within one render pass.

## 4. Server Actions
- Declare with `'use server'` at top of an async function (inline, Server Components
  only) or at top of a file (all exports). Cannot be defined inside Client
  Components; import them from a `'use server'` file. POST only.
- Public endpoints: docs warn they are reachable by direct POST, so "always verify
  authentication and authorization inside every Server Function" (Data Security
  guide). Doc examples check `auth()` and throw `Unauthorized`. Validating input
  (FormData is untrusted) is implied; the page shows no schema example.
- Form state: `useActionState(action, initialState)` returns `[state, formAction,
  pending]`; the action signature is `(prevState, formData)`. Expected errors
  (validation, failed request) are **returned values** (`{ message: '...' }`); docs
  say avoid try/catch-and-throw for them. Uncaught exceptions are thrown and caught
  by `error.js` boundaries (Client Components; errors in event handlers are NOT
  caught by them). In this 16.x doc the `error.tsx` props are `{ error, retry }`
  (older versions used `reset`).
- Revalidate after mutation: `revalidatePath('/posts')`, `revalidateTag(tag,
  profile)`, `updateTag(tag)`, or `refresh()`. Call before `redirect()` (redirect
  throws, later code does not run). Setting a cookie re-renders the current page.
- Client dispatches Server Functions sequentially, not in parallel.

## 5. TanStack Query v5 with the App Router (official advanced-ssr guide)
- `app/providers.tsx` is `'use client'`, wraps `QueryClientProvider`; root layout
  (Server Component) renders `<Providers>`. `getQueryClient()` returns a **new
  client per request on the server** and a **singleton in the browser**.
- Prefetch in a Server Component: client from `getQueryClient()`, prefetch, pass
  `dehydrate(queryClient)` to `<HydrationBoundary state=...>`. Awaiting the prefetch
  blocks render; omitting `await` streams. Client reads it with `useQuery`, or
  `useSuspenseQuery` to suspend.
- Streaming pending queries (v5.40.0+): add `status === 'pending'` to
  `dehydrate.shouldDehydrateQuery`; set `shouldRedactErrors` to return `false` so
  Next can detect dynamic pages.
- Traps: do not `useState` the client without a Suspense boundary above (React can
  discard it on the first suspended render); `useQuery` does not suspend, so use
  `useSuspenseQuery` when streaming; persisters must use `defaultShouldDehydrateQuery`
  (no promises in storage); data drifts if a Server Component renders query results
  and the client later refetches, so treat Server Components as a prefetch layer;
  do NOT use Server Actions as a `queryFn` (mutations only; use route handlers/tRPC
  for client fetching).
- The page as fetched writes the prefetch as `queryClient.query(...)`; I did not
  verify against source whether that is the v5 API vs `prefetchQuery`.

## 6. Testing and lint
- Vitest guide: packages `vitest @vitejs/plugin-react jsdom @testing-library/react
  @testing-library/dom vite-tsconfig-paths`; config `environment: 'jsdom'`.
  Guide currently targets Vitest 5 / jsdom 31 (Node 24.15+; else pick compatible
  versions yourself). Vitest has no App Router navigation runtime.
- **Async Server Components are not supported by Vitest**; docs recommend **E2E
  tests (Playwright)** for async components. Sync Server and Client Components
  can be unit-tested.
- **`next lint` was removed in 16.0** (and `next build` no longer lints). Use the
  ESLint CLI with flat config: `eslint-config-next` (+ `/core-web-vitals`,
  `/typescript`), `defineConfig` from `eslint/config`. `eslint-config-next`
  supports ESLint 9 and 10 (10 from 16.4.0, needs Node ^20.19 / ^22.13 / >=24).
  Codemod: `@next/codemod next-lint-to-eslint-cli`. With TypeScript 7,
  `eslint-config-next` still needs the TS 6 compiler API (alias setup in docs).

## Not found
- No page read states the Pages Router is deprecated or "maintained". Only
  co-existence is documented.
- Exact `server-only` client-import error message text: docs say "build-time error".
- Whether `'use cache'` is labelled "stable": not stated; only `cacheLife`/`cacheTag`
  are explicitly stable.
- Server Actions input-validation guidance beyond "verify auth in every function":
  the Data Security guide was not opened.
