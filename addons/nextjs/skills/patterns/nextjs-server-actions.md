# Server Actions (Next.js App Router)

Read this when a form or button mutates data. A Server Action is a public POST
endpoint: it checks auth and validates its input itself, every time.

## Shape

`'use server'` at the top of `src/features/<x>/actions.ts`. The action calls the
repository, maps the `Result<T>` to a form state, then revalidates.

```ts
// src/features/projects/actions.ts
"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { createProject } from "./services/projects.repository";
import { createProjectSchema } from "./types/schemas"; // z.object({ name: z.string().min(1).max(80) })
import { getSessionUser } from "@/lib/session";

export type FormState = { message: string; fieldErrors?: Record<string, string[]> };

export async function createProjectAction(
  _prev: FormState,
  formData: FormData,
): Promise<FormState> {
  const user = await getSessionUser();
  if (!user) return { message: "unauthorized" };
  const parsed = createProjectSchema.safeParse({ name: formData.get("name") });
  if (!parsed.success) {
    return { message: "invalid", fieldErrors: parsed.error.flatten().fieldErrors };
  }
  const result = await createProject(user.id, parsed.data);
  if (!result.success) return { message: result.error.code };
  revalidatePath("/projects");
  redirect("/projects");
}
```

- Auth first, then Zod on the `FormData` (it is untrusted), then the repository.
- Expected errors are returned values, never thrown. The UI maps `message` (a
  `ServiceError.code`) to French copy.
- Revalidate before `redirect()`: `redirect` throws, later code never runs. Use
  `revalidatePath`, `updateTag(tag)` (read-your-writes) or `revalidateTag(tag, profile)`
  (the 2nd argument is required, see the Next.js rows of `docs/research-cache/settled.md`).
- An uncaught exception goes to the nearest `error.tsx`; a thrown error is for the
  unexpected only. Errors in event handlers are not caught by `error.tsx`.

## Client side

```tsx
"use client";
import { useActionState } from "react";
import { createProjectAction, type FormState } from "../actions";

const initial: FormState = { message: "" };

const COPY: Record<string, string> = {
  unauthorized: "Connectez-vous pour continuer.",
  invalid: "Le formulaire contient des erreurs.",
};
const FALLBACK = "Impossible de créer le projet.";

export function NewProjectForm(): React.ReactElement {
  const [state, formAction, pending] = useActionState(createProjectAction, initial);
  const nameError = state.fieldErrors?.name?.[0];
  return (
    <form action={formAction}>
      <label htmlFor="project-name">Nom</label>
      <input
        id="project-name"
        name="name"
        required
        aria-invalid={nameError ? true : undefined}
        aria-describedby={nameError ? "project-name-error" : undefined}
      />
      {nameError ? <p id="project-name-error" role="alert">Nom invalide.</p> : null}
      <button type="submit" disabled={pending}>Créer</button>
      {state.message ? <p role="alert">{COPY[state.message] ?? FALLBACK}</p> : null}
    </form>
  );
}
```

`pending` disables repeat submission. The Server Action is imported from a
`'use server'` file; it cannot be defined inside a Client Component. Never use a
Server Action as a TanStack Query `queryFn`.

## Testing

- The input schema lives in `types/schemas.ts`, like every schema of the feature. An
  outcome mapping with logic goes in `*.utils.ts`: Vitest, test-first.
- Test the repository with its `Result<T>` success and failure.
- The whole flow (form, redirect, revalidated list) is covered by Playwright E2E.
