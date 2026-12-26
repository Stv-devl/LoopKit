# Route Handlers (Next.js App Router)

Read this when a client, a webhook or another service needs an HTTP endpoint. For a
page read use a Server Component; for a mutation from a form use a Server Action.

## Shape

`route.ts` under `src/app/` stays thin: auth, validation, repository, typed response.
The layers are the same as everywhere: handler → repository → gateway.

```ts
// src/app/api/projects/route.ts
import { NextResponse } from "next/server";
import { listProjects } from "@/features/projects/services/projects.repository";
import { projectQuerySchema } from "@/features/projects/types/schemas"; // z.object({ q: z.string().max(80).default("") })
import { getSessionUser } from "@/lib/session";

export async function GET(request: Request): Promise<NextResponse> {
  const user = await getSessionUser();
  if (!user) return NextResponse.json({ error: "unauthorized" }, { status: 401 });
  const url = new URL(request.url);
  const parsed = projectQuerySchema.safeParse({ q: url.searchParams.get("q") ?? undefined });
  if (!parsed.success) return NextResponse.json({ error: "invalid" }, { status: 400 });
  const result = await listProjects(user.id, { query: parsed.data.q });
  if (!result.success) return NextResponse.json({ error: result.error.code }, { status: 500 });
  return NextResponse.json({ projects: result.data });
}
```

- A Route Handler is a public endpoint: check auth and validate input inside it.
- Responses are mapped DTOs, never raw rows; errors carry a technical English code.
- In a dynamic segment `params` is a Promise: `await` it.
- `fetch` is not cached by default and `GET` handlers are dynamic unless opted in:
  see the Next.js rows of `docs/research-cache/settled.md`.
- This is the right source for a TanStack Query `queryFn` that needs client fetching,
  called through the feature's `*.client-gateway.ts` (see `nextjs-query-hydration.md`);
  a Server Action is not.

## Testing

Export the logic as pure functions in `*.utils.ts` and test them with Vitest. Call the
handler directly with a `Request` in a test when it only composes the repository, and
cover the deployed route with E2E.
