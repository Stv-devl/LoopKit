# Next.js Page Template (App Router)

`templates/page.md` fixes the landmark contract (one `main` element, one `<h1>`, the layout
owns header/nav/footer); it still applies. This file adds the App Router files and
maps the four feedback states onto them (`.claude/rules/08-feedback.md`).

## Files under `src/app/<route>/`

| File | Role |
| --- | --- |
| `layout.tsx` | landmarks and providers; the root one is the composition root |
| `page.tsx` | async Server Component: awaits `params`/`searchParams`, calls the repository |
| `loading.tsx` | pending: the full loading state of the segment |
| `error.tsx` | unexpected failure; a Client Component with `error` and `retry` props |
| `not-found.tsx` | `notFound()` target |

## Root layout (composition root)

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

The root layout holds the one `main` element: no page and no nested layout renders another. An
app whose header or navigation differs by section moves it, once, into each route group's
layout, and out of here. Its `id` and `tabIndex={-1}` make it the target of the skip link in
`patterns/a11y.md`.

`userId` comes from the session, never a constant: it picks the query client. Why, and
what reading it here costs: `nextjs-server-components.md`, "The session".

## Page

```tsx
// src/app/projects/page.tsx
import { redirect } from "next/navigation";
import { listProjects } from "@/features/projects/services/projects.repository";
import { ProjectList } from "@/features/projects/components/ProjectList";
import { getSessionUser } from "@/lib/session";

export default async function ProjectsPage(): Promise<React.ReactElement> {
  const user = await getSessionUser();
  if (!user) redirect("/login");
  const result = await listProjects(user.id, { query: "" });
  if (!result.success) throw new Error(result.error.code);
  return (
    <section aria-labelledby="projects-title">
      <h1 id="projects-title">Projets</h1>
      {result.data.length === 0 ? <p>Aucun projet.</p> : <ProjectList projects={result.data} />}
    </section>
  );
}
```

## Feedback states

| State | Where |
| --- | --- |
| Pending | `loading.tsx` (a Suspense boundary around the page) |
| Error | `error.tsx` for unexpected failures; returned values for expected ones |
| Empty | rendered by the page when the repository returns no rows |
| Data | the page; client refetch keeps data visible (`patterns/feedback.md`) |

```tsx
// src/app/projects/error.tsx
"use client";

export default function ProjectsError({ retry }: { retry: () => void }): React.ReactElement {
  return (
    <div role="alert">
      <p>Impossible de charger les projets.</p>
      <button type="button" onClick={retry}>Réessayer</button>
    </div>
  );
}
```

The copy is French and never shows the raw error; log the technical detail in English.
Business logic stays in the feature, never in these files.
