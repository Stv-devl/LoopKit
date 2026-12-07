# Server Components (Next.js App Router)

Read this when a page or layout reads data. Next 16 facts (async request APIs,
`fetch` caching, Vitest limits) are the Next.js rows of
`docs/research-cache/settled.md`: read them there, never copy them here.

## The read path

A Server Component is async and calls the feature repository. It never calls the
data client or a gateway.

```tsx
// src/app/projects/page.tsx
import { redirect } from "next/navigation";
import { listProjects } from "@/features/projects/projects.repository";
import { ProjectList } from "@/features/projects/components/ProjectList";
import { getSessionUser } from "@/lib/session";

export default async function ProjectsPage({
  searchParams,
}: {
  searchParams: Promise<{ q?: string }>;
}): Promise<React.ReactElement> {
  const user = await getSessionUser();
  if (!user) redirect("/login");
  const { q } = await searchParams;
  const result = await listProjects(user.id, { query: q ?? "" });
  if (!result.success) throw new Error(result.error.code);
  return <ProjectList projects={result.data} />;
}
```

- `params`, `searchParams`, `cookies()` and `headers()` are Promises: `await` them.
- An unexpected failure throws to `error.tsx`; an expected one (not found, empty)
  is rendered or `notFound()`. Never show a raw error: map `ServiceError.code` to
  French copy in the component.
- A page read is subject to the same authorization barrier as an action: get the
  session, pass `user.id` to the repository, `redirect` or `notFound()` without one.
- Dedupe a non-`fetch` read inside one render with `React.cache`.

## The boundary

- The client module `src/lib/client.ts` starts with `import "server-only"`: a
  Client Component that reaches it fails the build.
- A `"use client"` file never imports a gateway, repository or the data client. It
  receives data as serializable props, or a Server Component as `children`.
- Pass only the fields the client uses, not the whole row.
- Only `NEXT_PUBLIC_*` variables reach the browser bundle.

## Testing

- An async Server Component is not unit-testable with Vitest: cover the flow with
  Playwright E2E.
- Test the repository, mapper and utils with Vitest (test-first as usual); a sync
  Server or Client Component can use Testing Library.

See also `templates/nextjs-page.md` (page skeleton) and `patterns/feedback.md`.
