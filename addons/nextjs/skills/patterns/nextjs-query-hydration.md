# TanStack Query with the App Router

Read this only when a region needs interactive client state: polling, optimistic
updates, infinite scroll. Plain reads stay in Server Components
(`nextjs-server-components.md`). See also `react-query.md` for keys and states.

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

let browserClient: QueryClient | undefined;

export function getQueryClient(): QueryClient {
  if (isServer) return makeQueryClient();
  browserClient ??= makeQueryClient();
  return browserClient;
}
```

```tsx
// src/app/providers.tsx
"use client";
import { QueryClientProvider } from "@tanstack/react-query";
import { getQueryClient } from "@/lib/getQueryClient";

export function Providers({ children }: { children: React.ReactNode }): React.ReactElement {
  return <QueryClientProvider client={getQueryClient()}>{children}</QueryClientProvider>;
}
```

Fresh client per request on the server (never a module singleton shared across
requests), a singleton in the browser. Providers and the page import the one exported
`getQueryClient`. The root `layout.tsx` renders `<Providers>` around `{children}`.

## Prefetch and hydrate

```tsx
// src/app/projects/page.tsx (Server Component)
import { dehydrate, HydrationBoundary } from "@tanstack/react-query";
import { redirect } from "next/navigation";
import { getQueryClient } from "@/lib/getQueryClient";
import { getSessionUser } from "@/lib/session";
import { listProjects } from "@/features/projects/projects.repository";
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
Omitting `await` streams the prefetch; then use `useSuspenseQuery`.

## When not to use Query

- A read that only needs to render once: a Server Component and the repository.
- A mutation: a Server Action (`nextjs-server-actions.md`).
- Never render the same data in a Server Component and a Query region: it drifts.
  Treat the Server Component as the prefetch layer.
