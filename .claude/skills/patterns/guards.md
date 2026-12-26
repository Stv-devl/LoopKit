# Guards Patterns (TanStack Router)

**Project slot `names`** — `## names` in `.claude/overlays/skills/patterns/guards.md`; absent → the names below are an example.
This page describes a concrete implementation (helper names, provider names, route paths):
the section maps them to this repo's, or the shape is implemented as-is. What must not
change: `beforeLoad` protects a route, guard components only hide UI, and the real security
barrier is server-side (see `.claude/rules/01-stack.md`), never the client.

> **Routing = TanStack Router** (file-based routes in `src/routes/`,
> `routeTree.gen.ts`). **No** `react-router-dom`, **no** `createBrowserRouter`.

Two levels of protection: **`beforeLoad`** in the route (canonical, blocks before
rendering) and a **guard component** (render-side, hides a sub-part of the UI,
never protects a whole route).

## 1. `beforeLoad` (recommended for protecting a route)

Helpers live in `@/lib/route-utils`: `requireAuth` and `handleAuthRedirect`.
They `throw redirect(...)`, and **they are the only ones that redirect**.

> **They never touch the data client, and `src/lib/` imports no feature.** The
> auth reader is **injected**: `route-utils` takes it from the router context,
> and `src/main.tsx` (composition root, may import both) wires the auth
> feature's repository in (`.claude/rules/02-architecture.md`).
> `enforce-architecture.py` denies the write otherwise.

```typescript
// src/lib/route-utils.ts — no client import, no feature import
import type { QueryClient } from "@tanstack/react-query";
import { redirect } from "@tanstack/react-router";
import type { Result } from "@/lib/result";

export interface SessionReader {
  getSession: () => Promise<Result<{ userId: string } | null>>;
}

/** Router context, filled in `src/main.tsx`. */
export interface RouterContext {
  auth: SessionReader;
  queryClient: QueryClient;
}

// Reserved, never resolves: only there to parse a path the way a browser does.
const BASE = "https://internal.invalid";

/**
 * `returnTo` is attacker-controlled (it arrives in the URL): following it
 * unchecked is an open redirect. Parsed as a browser would, because string
 * checks miss `/\evil.example` and a tab or newline inside `//`. Pages under
 * `/auth/` are refused too: they would only bounce back.
 */
export function isValidInternalRedirect(value: unknown): value is string {
  if (typeof value !== "string" || !value.startsWith("/")) return false;
  if (!URL.canParse(value, BASE)) return false;
  const url = new URL(value, BASE);
  return (
    url.origin === BASE &&
    !url.pathname.startsWith("//") &&
    !url.pathname.startsWith("/auth/")
  );
}

/** The safe destination for a `returnTo`; callers never read `returnTo` directly. */
export function safeRedirectTarget(
  returnTo: unknown,
  fallback: string,
): string {
  return isValidInternalRedirect(returnTo) ? returnTo : fallback;
}

/** Throws a redirect to the login route unless a valid session exists. */
export async function requireAuth(
  context: RouterContext,
  location: { href: string },
): Promise<void> {
  const result = await context.auth.getSession();
  if (!result.success || !result.data) {
    throw redirect({ to: "/auth/login", search: { returnTo: location.href } });
  }
}

/** Sends a signed-in visitor of a guest page to `returnTo`, or to the app. */
export async function handleAuthRedirect(
  context: RouterContext,
  search: { returnTo?: string },
): Promise<void> {
  const result = await context.auth.getSession();
  if (result.success && result.data) {
    // `href` keeps the query string and the hash of the page that was left.
    throw redirect({ href: safeRedirectTarget(search.returnTo, "/app"), replace: true });
  }
}
```

> **`route-utils.ts` is inside the coverage floor** (`05-testing.md`) and
> `isValidInternalRedirect` is a security decision per branch. Test the
> rejections, not just the happy path: `//evil.example`, `/\evil.example`,
> `/` + tab + `/evil.example`, `/.//evil.example`, `https://evil.example`,
> `/app/../auth/login`, and `/\[`, which does not parse.

### The router

```tsx
// src/routes/__root.tsx
import { createRootRouteWithContext, Outlet } from "@tanstack/react-router";
import type { RouterContext } from "@/lib/route-utils";

export const Route = createRootRouteWithContext<RouterContext>()({
  component: () => <Outlet />,
});
```

```tsx
// src/main.tsx — the composition root: wires the repository into the context
import { StrictMode } from "react";
import { createRoot } from "react-dom/client";
import { createRouter, RouterProvider } from "@tanstack/react-router";
import * as authRepository from "@/features/auth/services/auth.repository";
import { queryClient } from "@/lib/queryClient";
import { AppProviders } from "@/providers/AppProviders";
import { routeTree } from "./routeTree.gen";

const router = createRouter({
  routeTree,
  context: { auth: authRepository, queryClient },
});

declare module "@tanstack/react-router" {
  interface Register {
    router: typeof router;
  }
}

const root = document.getElementById("root");
if (!root) throw new Error("Missing #root element");

createRoot(root).render(
  <StrictMode>
    <AppProviders onAuthEvent={() => void router.invalidate()}>
      <RouterProvider router={router} />
    </AppProviders>
  </StrictMode>,
);
```

**`router.invalidate()` on each auth event is what makes sign-in and sign-out
move the user.** `beforeLoad` runs on navigation only: without it, a user who
signed out stays on a protected page. No page navigates by hand after either.

### Protected route

```tsx
// src/routes/app.tsx
import { createFileRoute, Outlet } from '@tanstack/react-router';
import { AppShell } from '@/components/layouts/AppShell';
import { requireAuth } from '@/lib/route-utils';

export const Route = createFileRoute('/app')({
  beforeLoad: ({ context, location }) => requireAuth(context, location),
  component: () => (
    <AppShell>
      <Outlet />
    </AppShell>
  ),
});
```

> `AppShell` and `PublicLayout` are the landmark skeleton (skip link, `<header>`/
> `<nav>`, single `<main>`, `<footer>`) and are wired here, once; pages rendered
> through `<Outlet />` return a fragment starting at their `<h1>`. Shape:
> `.claude/skills/templates/page.md`.

### Guest-only route (login / signup)

```tsx
// src/routes/auth/login.tsx
import { createFileRoute } from '@tanstack/react-router';
import { z } from 'zod';
import { PublicLayout } from '@/components/layouts/PublicLayout';
import { LoginPage } from '@/features/auth/pages/LoginPage'; // direct, no barrel
import { handleAuthRedirect } from '@/lib/route-utils';

const loginSearchSchema = z.object({
  returnTo: z.string().optional(),
});

export const Route = createFileRoute('/auth/login')({
  validateSearch: loginSearchSchema,
  beforeLoad: ({ context, search }) => handleAuthRedirect(context, search),
  component: () => (
    <PublicLayout>
      <LoginPage />
    </PublicLayout>
  ),
});
```

> Validating the **shape** (Zod: a string or nothing) and the **destination**
> (`isValidInternalRedirect`: stays on this origin) are two different jobs.
> `z.string().url()` would be actively wrong: it accepts `https://evil.example`
> and rejects `/app/items`.

## 2. Guard component (render fallback)

Based on `useAuth()` from `@/providers/AuthProvider` (shape in
`patterns/context.md`) and `<State>` (`feedback.md`). `AuthProvider` lives in
`src/providers/` (wiring): it may import the `auth` repository, never the data
client. The guards sit in `src/components/` (shared leaf): they may depend on the
provider, never on a feature.

> **A guard component never navigates.** It reads the provider while `beforeLoad`
> reads the repository. The two can disagree for a moment (an expired session, a
> failed read): if both redirected, the user would go back and forth forever.

```tsx
// src/components/guards/AuthGuard.tsx
import { State } from '@/components/states/State';
import { useAuth } from '@/providers/AuthProvider';

interface AuthGuardProps {
  children: React.ReactNode;
  fallback?: React.ReactNode;
}

export function AuthGuard({
  children,
  fallback = null,
}: AuthGuardProps): React.ReactElement {
  const { isAuthenticated, isLoading } = useAuth();

  if (isLoading) {
    return <State type="loading" message="Vérification de l'authentification..." />;
  }
  return <>{isAuthenticated ? children : fallback}</>;
}
```

`GuestGuard` is the mirror: same imports, props and loading branch, then
`isAuthenticated ? fallback : children`. Use it for a part of a page (a "sign up"
banner), never around the login form: a provider that still believes in an
expired session would hide the form.

## Redirect after login (`returnTo`)

1. `requireAuth` sends the visitor to the login page with the page they wanted.
2. They sign in; the auth event re-runs the guards (`onAuthEvent`, above).
3. `handleAuthRedirect`, on the login route, sends them to `returnTo`.

That is the one mechanism: the login page itself never reads `returnTo`. If you
must, pass it through `safeRedirectTarget`, never `returnTo ?? '/app'`: the
fallback has to win when `returnTo` is hostile, not only when it is absent.

After a sign-out, `returnTo` is the page that was left, query string included (the
previous person's search text too), so the next person to sign in lands there. The
server decides what they may see. A project where that text matters cuts
`location.href` at the `?` in `requireAuth`, and then loses the filters on every
return, an expiry included.

## Notes

- **Prefer `beforeLoad`**: the unauthorized user never reaches the component.
- `requireAuth` only checks that a session exists, and a failed read counts as
  none: the user lands on the login page, `returnTo` kept. Token refresh and e-mail
  confirmation belong to the repository and the server.
- **No `RoleGuard`** by default. If roles are added, read them from the
  profile/session; never make a security decision from a client-side claim. The
  real barrier is server-side (`.claude/rules/01-stack.md`).
