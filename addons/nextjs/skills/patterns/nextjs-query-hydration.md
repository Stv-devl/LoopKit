# TanStack Query with the App Router

Read this only when a region needs interactive client state: polling, optimistic
updates, infinite scroll. Plain reads stay in Server Components
(`nextjs-server-components.md`). See also `react-query.md` for keys and states.
Drop the path comment when you copy a block: the comment hook refuses it.

## The client and the providers file

```ts
// src/lib/getQueryClient.ts (replaces the module singleton of src/lib/queryClient.ts)
import { QueryClient, isServer } from "@tanstack/react-query";
import { toServiceError } from "./result";

const NON_RETRYABLE: ReadonlySet<string> = new Set([
  "unauthorized",
  "not_found",
  "validation_failed",
  "conflict",
  "invalid_response",
]);

function isNonRetryable(code: string): boolean {
  return NON_RETRYABLE.has(code) || code.endsWith("_not_found");
}

function makeQueryClient(): QueryClient {
  return new QueryClient({
    defaultOptions: {
      queries: {
        staleTime: 30_000,
        gcTime: 5 * 60_000,
        retry: (failureCount, error) =>
          failureCount < 1 && !isNonRetryable(toServiceError(error).code),
      },
      mutations: { retry: false },
    },
  });
}

let browserSlot: { userId: string | null; client: QueryClient } | undefined;

/** For `Providers` only: in the browser, one client per signed-in user. */
export function getBrowserQueryClient(userId: string | null): QueryClient {
  if (isServer) return makeQueryClient();
  if (browserSlot === undefined || browserSlot.userId !== userId) {
    browserSlot = { userId, client: makeQueryClient() };
  }
  return browserSlot.client;
}

/** For Server Components only: a new client per call. */
export function getQueryClient(): QueryClient {
  return makeQueryClient();
}
```

```tsx
// src/providers/AuthProvider.tsx
"use client";
import { createContext, use } from "react";

export interface AuthContextValue {
  userId: string | null;
  isAuthenticated: boolean;
  isLoading: boolean;
}

export const AuthContext = createContext<AuthContextValue | undefined>(undefined);

/** Who is signed in. Throws outside `<Providers>`: a missing provider is a wiring bug. */
export function useAuth(): AuthContextValue {
  const value = use(AuthContext);
  if (value === undefined) throw new Error("useAuth must be used inside <Providers>");
  return value;
}
```

```tsx
// src/app/providers.tsx
"use client";
import { useLayoutEffect } from "react";
import { QueryClientProvider } from "@tanstack/react-query";
import { getBrowserQueryClient } from "@/lib/getQueryClient";
import { AuthContext } from "@/providers/AuthProvider";
import { resetUserStores } from "@/providers/resetUserStores"; // patterns/zustand.md

let lastUserId: string | null | undefined;

export function Providers({
  userId,
  children,
}: {
  userId: string | null;
  children: React.ReactNode;
}): React.ReactElement {
  useLayoutEffect(() => {
    if (lastUserId !== undefined && lastUserId !== userId) resetUserStores();
    lastUserId = userId;
  }, [userId]);

  return (
    <AuthContext value={{ userId, isAuthenticated: userId !== null, isLoading: false }}>
      <QueryClientProvider key={userId ?? "guest"} client={getBrowserQueryClient(userId)}>
        {children}
      </QueryClientProvider>
    </AuthContext>
  );
}
```

- **On the server, a new client per call**, never one shared across requests.
- **In the browser, one client per user.** Another `userId` gets an empty client, and
  the `key` remounts the tree on it: no row of the previous user is left, and there
  is nothing to clear. Never call `queryClient.clear()` in an effect instead: it runs
  after the new page has started its own queries, and wipes them.
- **The stores live in modules**, so a new client does not empty them: the same
  `resetUserStores` runs when `userId` changes, before the new user's first paint.
  Paint only: the first render, and a query keyed on a store value, can still carry
  the previous selection once, so the server's authorization decides.
- **The last user seen sits in a module variable, not a ref**: the layout of the
  signed-in group unmounts on sign-out, and a ref is lost with it. Only the effect
  touches it: a render also runs on the server, where requests share the module.
- A store copied from `patterns/zustand.md` gates `devtools` on
  `import.meta.env.DEV`, which only Vite defines: write
  `process.env.NODE_ENV !== 'production'` instead.
- A client component takes its client from `useQueryClient()`, never from
  `getQueryClient()`: that one is not the client the provider holds.
- The root `layout.tsx` reads the session and renders `<Providers userId={…}>`
  (`nextjs-server-components.md`, "The session").

## Prefetch and hydrate

```tsx
// src/app/projects/page.tsx (Server Component)
import { dehydrate, HydrationBoundary } from "@tanstack/react-query";
import { redirect } from "next/navigation";
import { getQueryClient } from "@/lib/getQueryClient";
import { getSessionUser } from "@/lib/session";
import { listProjects } from "@/features/projects/services/projects.repository";
import { projectsKey } from "@/features/projects/projects.keys";
import { ProjectsLive } from "@/features/projects/components/ProjectsLive";

export default async function Page(): Promise<React.ReactElement> {
  const user = await getSessionUser();
  if (!user) redirect("/login");
  const queryClient = getQueryClient();
  await queryClient.prefetchQuery({
    queryKey: projectsKey(""),
    queryFn: async () => {
      const result = await listProjects(user.id, { query: "" });
      if (!result.success) throw result.error;
      return result.data;
    },
  });
  return (
    <HydrationBoundary state={dehydrate(queryClient)}>
      <ProjectsLive />
    </HydrationBoundary>
  );
}
```

`ProjectsLive` is a `"use client"` component whose hook runs `useQuery` with the same
`projectsKey("")` and a `queryFn` from the feature's `projects.client-gateway.ts`: it
`fetch`es the Route Handler (`nextjs-route-handlers.md`) and never imports
`src/lib/client.ts`, a repository, or a Server Action. The server prefetch uses the
repository; the client `queryFn` uses the client gateway; the key is shared.
Keep the `await`: a query still pending is not dehydrated by default, and the client
would fetch it a second time.

## When not to use Query

- A read that only needs to render once: a Server Component and the repository.
- A mutation: a Server Action (`nextjs-server-actions.md`).
- Never render the same data in a Server Component and a Query region: it drifts.
  Treat the Server Component as the prefetch layer.
