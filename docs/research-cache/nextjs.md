---
topic: nextjs
checked: 2026-12-08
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
  - https://nextjs.org/docs/app/api-reference/file-conventions/proxy
  - https://nextjs.org/docs/app/getting-started/proxy
  - https://nextjs.org/docs/app/api-reference/directives/use-cache
  - https://nextjs.org/docs/app/api-reference/config/next-config-js
  - https://nextjs.org/docs/app/api-reference/config/next-config-js/serverActions
  - https://nextjs.org/docs/app/api-reference/functions/unstable_cache
---

Sections 1-6 checked 2026-12-07; sections 7-11 checked 2026-12-08. Next.js moves on
its own schedule (16.x minors change flags), so re-check after 30 days. Docs pages
carried `lastUpdated` 2026-10 to 2026-12.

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
  not use the word "stable" for `'use cache'`; it is the documented primary model
  (but see section 8: its version history says "stabilized" in v16.0.0).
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

## 7. `proxy` file location, extensions, `middleware` alias (fetched 2026-12-08)
- Location: "Create a `proxy.ts` (or `.js`) file in the project root, or inside
  `src` if applicable, so that it is located at the same level as `pages` or
  `app`." So with `--src-dir`, `src/proxy.ts` (beside `src/app`); NOT repo root.
  Root `proxy.ts` is for non-src layouts. One proxy file per project.
- Extensions: `.ts` and `.js` named. With a custom `pageExtensions` (e.g. `.page.ts`)
  the file is `proxy.page.ts`. `.mjs`/`.cjs` for proxy: not stated.
- Export: a single function, default export or named `proxy`; optional
  `export const config = { matcher }`. Runtime is Node.js by default; a `runtime`
  config in proxy THROWS.
- `middleware`: docs say "The `middleware` file convention is deprecated and has
  been renamed to `proxy`" (v16.0.0 version history: "Middleware is deprecated and
  renamed to Proxy"). Codemod `npx @next/codemod@canary middleware-to-proxy .`
  renames file and function. The docs do NOT say whether `middleware.ts` is still
  loaded or ignored in 16.x: "deprecated" implies still honoured, unverified.
- Proxy does not apply directive transforms: `'use cache'` and `'use server'` have
  no effect there, and `fetch` cache options do not cache. Server Function calls are
  POSTs to the route's own path, so a matcher excluding a path also skips Proxy for
  Server Actions on it; docs: verify auth in each Server Function, not Proxy alone.

## 8. `'use cache'` variants and placement (fetched 2026-12-08)
- Exact spellings that exist: `'use cache'`, `'use cache: private'`,
  `'use cache: remote'` (each has its own docs page under
  `/docs/app/api-reference/directives/`: `use-cache-private`, `use-cache-remote`).
  Roles per the `use cache` page: `remote` = platform-provided dedicated cache
  handler (Redis/KV), network roundtrip, platform fees; `private` = "very rarely,
  for compliance requirements or when you can't refactor to pass runtime data as
  arguments" (it is the variant that may read runtime request APIs). Details of the
  two sub-pages were NOT opened.
- Placement: top of a file (every export becomes cached and MUST be async) or
  inline as the first statement of an async function or component. Cached functions
  and components must be async. Needs `cacheComponents: true`.
- Version history: v15.0.0 introduced experimental; v16.0.0 "stabilized and enabled
  with the Cache Components feature".
- Constraints: no `cookies()`/`headers()`/`searchParams` inside (error
  `next-request-in-use-cache`); args and return values must be serializable;
  thrown errors lose custom class/props across the boundary (return `{ ok:false,
  code }` instead).

## 9. `next.config` file names (fetched 2026-12-08)
- Documented: `next.config.js` (CJS or ESM per package type), `next.config.mjs`,
  `next.config.ts`. Doc text: "`next.config` with the `.cjs` or `.cts` extensions are
  currently **not** supported." `.mts`: not mentioned. Config may export a function
  `(phase, { defaultConfig })`, sync or async. The page's own `lastUpdated` is
  2025-11-04, older than the others.

## 10. `serverActions.allowedOrigins` (fetched 2026-12-08)
- Exists, still **experimental**: `experimental.serverActions.allowedOrigins`
  (also `experimental.serverActions.bodySizeLimit`, default 1MB). Doc: "remain
  experimental and must be configured under `experimental.serverActions`". Not top-level.
- Controls the Server Action CSRF check: Next.js compares the host of the request's
  `Origin` header with `x-forwarded-host` (or `host` when absent); a mismatch is
  rejected unless the origin host matches an `allowedOrigins` entry. **Requests with
  no `Origin` header bypass the comparison.** Runs in production as well as dev.
- Matching: only the `host` (hostname plus `:port` if present) is compared; `*` =
  exactly one label, `**` = one or more labels (only at pattern start); no partial
  wildcards; ports cannot be wildcarded. `*.x.com` does not match bare `x.com`.
- Separate from top-level `allowedDevOrigins` (dev-server assets/endpoints only).

## 11. `unstable_cache` (fetched 2026-12-08)
- Still exported from `next/cache` and documented in 16.x (page `lastUpdated`
  2026-12-03). Not marked deprecated; the note says `use cache` "replaces this API
  in Next.js 16" for most uses and recommends migrating. Keep it for non-`fetch`
  data that must persist across deployments when `use cache` entries are not reused
  (e.g. webpack builds), since `use cache` keys include build ID / `deploymentId`.
  Version history lists only v14.0.0 introduction. Cannot read `cookies()`/`headers()`,
  call `connection()`, or call `revalidateTag`/`updateTag`/`revalidatePath` inside.

## Not found
- No page read states the Pages Router is deprecated or "maintained". Only
  co-existence is documented.
- Exact `server-only` client-import error message text: docs say "build-time error".
- Server Actions input-validation guidance beyond "verify auth in every function":
  the Data Security guide was not opened.
- Whether `middleware.ts` is still loaded (deprecated alias) or ignored in 16.x:
  the proxy pages say only "deprecated and renamed". Would need the source or a
  16.x release note / upgrade guide section.
- Whether `proxy.mjs`/`proxy.cjs` or `next.config.mts` are accepted: not stated.
- Contents of the `use cache: private` and `use cache: remote` pages: not opened.
