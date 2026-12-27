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
import { listProjects } from "@/features/projects/services/projects.repository";
import { projectSearchSchema } from "@/features/projects/types/schemas";
import { ProjectList } from "@/features/projects/components/ProjectList";
import { getSessionUser } from "@/lib/session";

export default async function ProjectsPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | string[] | undefined>>;
}): Promise<React.ReactElement> {
  const user = await getSessionUser();
  if (!user) redirect("/login");
  const { q } = projectSearchSchema.parse(await searchParams);
  const result = await listProjects(user.id, { query: q });
  if (!result.success) throw new Error(result.error.code);
  return <ProjectList projects={result.data} />;
}
```

```ts
// src/features/projects/types/schemas.ts
import { z } from "zod";

const first = (value: unknown): unknown => (Array.isArray(value) ? value[0] : value);

/** The page's query string. A missing or refused value means "no filter". */
export const projectSearchSchema = z.object({
  q: z.preprocess(first, z.string().trim().max(80)).catch(""),
});
```

- The query string is typed by nobody: `?q=a&q=b` gives an array, `?q=` anything of any
  length. Parse it with a schema whose every field has a `.catch`, so that a hand-made
  URL shows the page and never `error.tsx`.

- `params`, `searchParams`, `cookies()` and `headers()` are Promises: `await` them.
- An unexpected failure throws to `error.tsx`; an expected one (not found, empty)
  is rendered or `notFound()`. Never show a raw error: map `ServiceError.code` to
  French copy in the component.
- A page read is subject to the same authorization barrier as an action: get the
  session, pass `user.id` to the repository, `redirect` or `notFound()` without one.
- Dedupe a non-`fetch` read inside one render with `React.cache`.

## The session

This replaces the browser-side `AuthProvider` of `patterns/context.md`: that one reads
a repository, which a `"use client"` file may not import.

`src/lib/session.ts` is the project's own: it reads the cookie and verifies it, and
exports `getSessionUser(): Promise<{ id: string } | null>`. Wrap it in `React.cache` so the
layout and the page share one read. The root layout passes the user down:

```tsx
// src/app/layout.tsx
import { getSessionUser } from "@/lib/session";
import { Providers } from "./providers";

export default async function RootLayout({
  children,
}: {
  children: React.ReactNode;
}): Promise<React.ReactElement> {
  const user = await getSessionUser();
  return (
    <html lang="fr">
      <body>
        <Providers userId={user?.id ?? null}>
          <main id="main-content" tabIndex={-1}>{children}</main>
        </Providers>
      </body>
    </html>
  );
}
```

- `useAuth()` in a Client Component gives `{ userId, isAuthenticated, isLoading }`, as
  everywhere in the kit. `isLoading` is always false: the server already knows.
- **The cost**: reading a cookie in the root layout makes every route dynamic. If some
  pages must stay static, read the session in the layout of the signed-in route group.
- A Server Action that signs in or out ends with `redirect(...)`, so that the layout
  renders again with the new user. Check it in the browser: sign out, then sign in as
  someone else, and look at the name on screen.
- `useAuth()` only decides what to show. Each page, action and handler checks the
  session itself.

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
