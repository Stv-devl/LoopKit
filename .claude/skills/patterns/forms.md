# Forms Patterns

> **Zod v4** (`zod ^4`). Use the v4 idioms: `z.email()` (top-level, **not**
> `z.string().email()`); a required checkbox is `z.boolean().refine(v => v === true,
> { message })` (no `errorMap`).
>
> **Version trap**: `zodResolver` must come from a `@hookform/resolvers` release
> that supports Zod v4. An older resolver typechecks against the v3 schema type
> and fails on a v4 schema — the error surfaces as an unrelated resolver type
> mismatch. Check the installed version before debugging the schema.
>
> **Project slot `field-schemas`** — `## field-schemas` in `.claude/overlays/skills/patterns/forms.md`; absent → `src/features/<f>/types/schemas.ts`.
> The section names where this repo keeps its reusable field schemas, e.g.
> `src/lib/schemas/auth.ts` exposing `emailField`, `strongPasswordField`.

Where that section names shared fields, reuse them rather than redeclaring them.
Zod v4: `z.email()` top-level, messages via `{ message }` or a shorthand string.
A confirmation field is a `.refine(…, { path: ['confirmPassword'] })` on the
object, so the error lands on that field.

## Basic setup

The schema lives in the feature's `types/schemas.ts`:

```typescript
// src/features/auth/types/schemas.ts
import { z } from 'zod';

export const loginSchema = z.object({
  email: z.email({ message: 'Email invalide' }),
  password: z.string().min(1, 'Mot de passe requis'),
});

export type LoginFormData = z.infer<typeof loginSchema>;
```

`onSubmit` returns a promise, so `isSubmitting` stays true until the login
settles. It receives the data only, not the submit event. `method="post"` is for a
server-rendered stack: a submit before hydration is the browser's own, and a GET
would put the password in the URL.

```tsx
// src/features/auth/components/LoginForm.tsx
import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { loginSchema, type LoginFormData } from '../types/schemas';

export function LoginForm({
  onSubmit,
}: {
  onSubmit: (data: LoginFormData) => Promise<void>;
}): React.ReactElement {
  const { register, handleSubmit, formState: { errors, isSubmitting } } = useForm<LoginFormData>({
    resolver: zodResolver(loginSchema),
  });

  return (
    <form method="post" onSubmit={handleSubmit((data) => onSubmit(data))} noValidate>
      <div>
        <label htmlFor="email">Email</label>
        <input
          id="email"
          type="email"
          aria-invalid={!!errors.email}
          aria-describedby={errors.email ? 'email-error' : undefined}
          {...register('email')}
        />
        {errors.email && <p id="email-error" role="alert">{errors.email.message}</p>}
      </div>
      <div>
        <label htmlFor="password">Mot de passe</label>
        <input
          id="password"
          type="password"
          autoComplete="current-password"
          aria-invalid={!!errors.password}
          aria-describedby={errors.password ? 'password-error' : undefined}
          {...register('password')}
        />
        {errors.password && <p id="password-error" role="alert">{errors.password.message}</p>}
      </div>
      <button type="submit" disabled={isSubmitting}>
        {isSubmitting ? 'Connexion...' : 'Se connecter'}
      </button>
    </form>
  );
}
```

The field wrapper is a `<div>` on purpose (one labelled field is not a group);
when `<fieldset>` + `<legend>` is right: `templates/component.md` ("Why a `<div>`
here").

## With mutation

The server error is surfaced via **toast** (`feedback.md`); the mutation hook
already handles it in `onError`. The form only disables repeat submission and
resets on success.

```tsx
function CreateForm(): React.ReactElement {
  const { mutate, isPending } = useCreateItem();
  const form = useForm<CreateItemInput>({ resolver: zodResolver(createItemSchema) });

  return (
    <form onSubmit={form.handleSubmit((data) => mutate(data, { onSuccess: () => form.reset() }))}>
      {/* fields */}
      <button type="submit" disabled={isPending}>
        {isPending ? 'Enregistrement...' : 'Enregistrer'}
      </button>
    </form>
  );
}
```

## Backend errors displayed inline (not as a toast)

Same mechanism, different placement. The string still comes from
`userMessageFor(code)` — there is **exactly one** table mapping a code to user
copy (`patterns/feedback.md`); inline display is not a reason to open a second.

```tsx
import { toServiceError } from '@/lib/result';
import { userMessageFor } from '@/lib/userMessages';

/** Rendered next to the form, with the `error` of the login mutation. */
export function FormError({ error }: { error: Error | null }): React.ReactElement | null {
  if (!error) return null;
  return <p role="alert">{userMessageFor(toServiceError(error).code)}</p>;
}
```

`LoginForm` has no slot for it, so the page renders both. `mutateAsync` rejects on a
refused login: catch it, or the rejection is unhandled. The mutation keeps the error.

```tsx
// src/features/auth/hooks/hooks.ts
/** Signs in. `AuthProvider` hears the event and the guards redirect. */
export function useLogin(): UseMutationResult<void, Error, Credentials> {
  return useMutation({
    mutationFn: async (credentials: Credentials) =>
      unwrap(await authRepository.signIn(credentials)),
    gcTime: 0,
  });
}
```

> **`gcTime: 0` is there for the password.** A mutation keeps its variables: without it
> the password stays in the mutation cache for 5 minutes after the login page is gone,
> readable by any code that holds the client, and by the devtools. A sign-in from a
> guest calls `resetQueries()`, and `resetQueries()` never empties it. Same line on
> every mutation that carries a secret: sign-up, password change, reset.
>
> The line acts only once the component is unmounted or the mutation is reset. On a form
> that stays on screen (a password change), call the mutation's `reset()` and
> `form.reset()` on success, never on error: there it would clear the error shown.

```tsx
// in the login page: `const login = useLogin();`
<LoginForm onSubmit={(data) => login.mutateAsync(data).catch(() => undefined)} />
<FormError error={login.error} />
```

> **Never match on the backend's message text.**
> `error.message.includes('invalid login credentials')` couples the UI to an
> English string the backend may reword, breaks silently when it does, and is a
> second mapping mechanism competing with `userMessageFor`. If the distinction
> matters to the user (bad credentials vs. rate limited), the **repository**
> turns it into a `code` (`{name}.errors.ts`) and that code gets a line in
> `src/lib/userMessages.ts`. The mapping happens once, where the transport is
> still visible.
