# Supabase Client & Auth (front end)

> Note: file paths, provider and hook names are placeholders, use this repo's when applying.
> What must not change: the client is created once, only the data layer imports it, and the
> generated DB types are the source of truth for row shapes. Drop the snippet
> comments when you copy a block, keep the JSDoc: the comment hook refuses them.

> The client lives in `src/lib/supabase.ts` and **only `*.gateway.ts` /
> `services.ts` may import it** (`.claude/rules/02-architecture.md`, enforced by
> the `enforce-architecture` hook). Route protection lives in `guards.md`.

> SDK shapes (auth listener cleanup, `removeAllChannels` result type):
> `docs/research-cache/supabase.md`.

## The client — created once

```typescript
// src/lib/supabase.ts
import { createClient } from '@supabase/supabase-js';
import type { Database } from '@/types/database.types';

const url = import.meta.env.VITE_SUPABASE_URL;
const key = import.meta.env.VITE_SUPABASE_PUBLISHABLE_KEY;

if (!url || !key) {
  throw new Error('Missing Supabase environment variables');
}

/** Typed Supabase client. Import only from the data layer. */
export const supabase = createClient<Database>(url, key, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
  global: { fetch: (...args) => fetch(...args) },
});
```

**That `global.fetch` line is not decoration.** Resolved per call, it means
whatever patched the global — MSW in the gateway tests — is the one used. Left
out, `supabase-js` may hold a reference captured at module load, MSW never sees
the request, and every gateway test fails for a reason nobody connects to this
file. `msw-supabase.md` opens with the one test that proves the interception:
write it before the first handler.

The key in the browser bundle is the **publishable** key (legacy name: `anon`).
The secret / `service_role` key **bypasses RLS** — it never appears in anything
Vite builds, whatever the variable is called.

## Generated types are not optional

```bash
supabase gen types --linked > src/types/database.types.ts
```

The redirect needs `["supabase","gen","types"]` in `.claude/project.json` `codegen_commands` (a guarded file; `/kit:init` proposes it), else the shell guard denies it.

Regenerate it **in the same change as the migration**. Without it the gateway
types its rows by hand, drifts from the schema, and `any` comes back in through
the one door `03-conventions.md` closed.

Gateway row types are `Database['public']['Tables']['<t>']['Row' | 'Insert']`, never re-declared by hand.

The **domain entity** (`types/types.ts`) stays pure and framework-agnostic; the
mapper is what bridges `ItemRow` → `Item`.

## Row schema — tied to the generated type

The generated type says what the schema was when you ran the command; the live rows
are parsed at runtime. Tie the two, so a drift is a type error:

```typescript
// features/items/types/schemas.ts
import { z } from 'zod';
import type { Database } from '@/types/database.types';

export type ItemRow = Database['public']['Tables']['items']['Row'];

/** One line per column of `items`. A column added or retyped there does not compile. */
export const itemRowSchema = z.object({
  id: z.string(),
  user_id: z.string(),
  name: z.string(),
  created_at: z.iso.datetime({ offset: true }),
}) satisfies z.ZodType<ItemRow>;
```

This `satisfies` catches a column added to the table or retyped. A column removed,
or that became nullable, is caught by the second one, in the repository below.

## Gateway — raw rows, no mapping, no Result

```typescript
// features/items/services/items.gateway.ts
import { supabase } from '@/lib/supabase';
import type { ItemRow } from '../types/schemas';

/** Fetches the caller's items. RLS scopes the rows — this filter is not the barrier. */
export async function fetchItems(): Promise<ItemRow[]> {
  const { data, error } = await supabase
    .from('items')
    .select('*')
    .order('created_at', { ascending: false });

  if (error) throw error;
  return data;
}
```

> The gateway does not add `.eq('user_id', …)` for security — RLS already
> scopes the rows server-side (`rls.md`). Add it only when you genuinely need a
> narrower set than the policy allows.

## Repository — where the error becomes a `Result`

```typescript
// features/items/services/items.repository.ts
import { z } from 'zod';
import { serviceError } from '@/lib/errors';
import { itemRowSchema } from '../types/schemas';
import { fetchItems } from './items.gateway';
import { toItem } from './items.mapper';
// `toItemError`, NOT `toServiceError`: that name is taken by `src/lib/result.ts`,
// where it narrows an `unknown` thrown error. Reusing it for a PostgREST mapper
// gives one name two contracts, and `agents/reviewer.md` scores the second shape
// as a Major. The core template calls this helper `featureError`
// (`templates/feature.md`).
import { toItemError } from './items.errors';
import { ok, err, type Result } from '@/lib/result';
import type { Item } from '../types/types';

/** Returns the caller's items, or a typed error. Never throws. */
export async function getItems(): Promise<Result<Item[]>> {
  try {
    const rows = await fetchItems();
    const parsed = z
      .array(itemRowSchema)
      .safeParse(rows satisfies z.infer<typeof itemRowSchema>[]);
    if (!parsed.success) {
      return err(serviceError('invalid_response', 'Items have an unexpected shape', parsed.error));
    }
    // `ok()` / `err()`, never the object literal: one shape, one place
    // (`templates/lib-core.md`, "Import them, never redefine them locally").
    return ok(parsed.data.map(toItem));
  } catch (error) {
    console.error('[items] fetch failed', error);   // log EN
    return err(toItemError(error));
  }
}
```

Supabase errors carry a `code`. The two worth branching on:

| Code | Means |
| --- | --- |
| `PGRST116` | No row returned where one was expected (`.single()`) |
| `42501` | `insufficient_privilege`: a missing grant (`rls.md`), or an RLS policy refused the write |

An empty array where you expected rows is usually **not** an error: it is RLS
returning nothing, or a missing SELECT policy. Silent by design — check
`pg_policies` before blaming the query.

## Auth session

**The client does not appear in the provider.** It implements the contract of
`patterns/context.md`, which says a provider reads through the feature's repository;
`.claude/hooks/enforce-architecture.py` denies the import at write time outside
`main.tsx` / `routes/__root.tsx`. Auth is a feature like any other: its raw calls
live in its gateway, its `Result` in its repository.

The auth gateway is thin raw I/O, the only layer that sees the client:
`fetchSession()` (`auth.getSession()`), `signInWithPassword(email, password)`,
`subscribeToAuthState(onChange)` (wraps
`auth.onAuthStateChange`, payload untouched, returns an unsubscribe function),
`signOut()` and `removeAllChannels()`. The last one lives here because it is a
client call: anywhere above the data layer `enforce-architecture.py` denies it
(`realtime.md`, "Cleanup").

```typescript
// features/auth/services/auth.repository.ts — validates, maps, hides the transport
import { serviceError } from '@/lib/errors';
import { err, ok, type Result } from '@/lib/result';
import * as gateway from './auth.gateway';
import { toAuthSession } from './auth.mapper';
import { authSessionSchema } from '../types/schemas';
import type { AuthSession } from '../types/types';

/** The stored session, or `null` when nobody is signed in. It verifies nothing. */
export async function getSession(): Promise<Result<AuthSession | null>> {
  const { data, error } = await gateway.fetchSession();
  // `serviceError` logs its third argument: a label, never the provider's object.
  if (error)
    return err(serviceError('network_error', 'Session read failed', error.code ?? error.name));
  if (data.session === null) return ok(null);
  const parsed = authSessionSchema.safeParse(data.session);
  if (!parsed.success) {
    return err(serviceError('invalid_response', 'Session has an unexpected shape', parsed.error));
  }
  return ok(toAuthSession(parsed.data));
}

/**
 * Subscribes to "who is signed in now". The event name (`SIGNED_IN`,
 * `TOKEN_REFRESHED`, `SIGNED_OUT`) is transport vocabulary and stops here — the
 * provider needs the session, not the verb. Collapsing the two arguments into
 * one is the whole reason this layer exists: a consumer that binds a single
 * parameter to a two-argument callback silently receives the EVENT STRING and
 * stores `"SIGNED_IN"` as its session.
 * @returns Unsubscribe function.
 */
export function subscribeToAuthState(
  onChange: (session: AuthSession | null) => void,
): () => void {
  return gateway.subscribeToAuthState((_event, session) => {
    if (session === null) {
      onChange(null);
      return;
    }
    const parsed = authSessionSchema.safeParse(session);
    if (!parsed.success) {
      console.error('[auth] unreadable session', parsed.error.issues.map((issue) => issue.path));
    }
    onChange(parsed.success ? toAuthSession(parsed.data) : null);
  });
}
```

```tsx
// src/providers/AuthProvider.tsx — wiring: it may import the feature, not the client
import { createContext, Fragment, use, useEffect, useEffectEvent, useRef, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import * as authRepository from '@/features/auth/services/auth.repository';

export function AuthProvider({
  children,
  onAuthEvent,
  onUserChange,
}: {
  children: React.ReactNode;
  onAuthEvent: () => void;
  onUserChange: () => void;
}): React.ReactElement {
  const queryClient = useQueryClient();
  const [state, setState] = useState<AuthState>({ userId: null, isLoading: true, events: 0, identity: 0 });
  // Identity of the user the cache currently holds, `undefined` while unknown.
  // A ref, not state: nothing renders it (`patterns/local-state.md`).
  const cachedUser = useRef<string | null | undefined>(undefined);
  const notifyAuthEvent = useEffectEvent(onAuthEvent);
  const notifyUserChange = useEffectEvent(onUserChange);

  useEffect(() => {
    // TWO flags, because two different things can go wrong and one flag cannot
    // cover both:
    //  - `cancelled` — the component unmounted; ignore whatever arrives.
    //  - `eventLanded` — an auth event already answered, so the in-flight boot
    //    read is stale. Unmount is NOT the only losing case: an OAuth callback
    //    (`detectSessionInUrl`) delivers another user while we stay mounted, and
    //    if the stale boot result lands last it rewrites the ref, every later
    //    event then compares equal, and the cache is never cleared.
    let cancelled = false;
    let eventLanded = false;

    void authRepository.getSession().then((result) => {
      if (cancelled || eventLanded) return;
      const userId = result.success ? (result.data?.userId ?? null) : null;
      // A failed read says nothing about the user: it stays unknown.
      if (result.success) cachedUser.current = userId;
      setState((prev) => ({ ...prev, userId, isLoading: false }));
    });

    const unsubscribe = authRepository.subscribeToAuthState((session) => {
      if (cancelled) return;
      // An event is the live session: it outranks the boot read, whenever it
      // arrives. Note the repository maps an unparseable payload to `null` too,
      // so a schema drift reads here as a sign-out — see the rules below.
      eventLanded = true;
      const userId = session?.userId ?? null;
      // Empty on sign-out AND on user change. Keyed on identity, never on the
      // event: this layer deliberately drops the verb (see the repository above),
      // and the listener also fires on a token refresh, where clearing would
      // empty the cache for nothing.
      const previous = cachedUser.current;
      const userChanged = userId !== previous;
      if (userChanged) {
        cachedUser.current = userId;
        // From a known guest nothing remounts: `clear()` would leave mounted
        // queries on the guest's rows, `resetQueries()` refetches them.
        if (previous === null) void queryClient.resetQueries();
        else queryClient.clear();
        notifyUserChange(); // the user stores, in the same update as the cache
      }
      setState((prev) => ({
        userId,
        isLoading: false,
        events: prev.events + 1,
        // No remount from a known guest: the login form keeps its fields.
        identity: userChanged && previous !== null ? prev.identity + 1 : prev.identity,
      }));
    });

    return () => {
      cancelled = true;
      unsubscribe();
    };
  }, [queryClient]);

  // After the commit: the router re-runs its guards here (`patterns/guards.md`).
  useEffect(() => {
    if (state.events > 0) notifyAuthEvent();
  }, [state.events]);

  // The CONTRACT, never the feature entity — the shape is declared once in
  // `patterns/context.md` and consumers destructure from it (`patterns/guards.md`).
  // Handing the session straight through would leave `isAuthenticated` undefined
  // in every guard, so `AuthGuard` would hide the page from a signed-in user.
  // The key remounts the tree for another user: `clear()` alone leaves the
  // previous user's rows on screen.
  return (
    <AuthContext
      value={{ userId: state.userId, isAuthenticated: state.userId !== null, isLoading: state.isLoading }}
    >
      <Fragment key={state.identity}>{children}</Fragment>
    </AuthContext>
  );
}
```

> `AuthContext`, `AuthState` and the contract's type live in
> `patterns/context.md`, in this same file: this block is the core provider, with
> the reasons that matter on Supabase. The repository differs: Supabase emits its
> own events, so `signIn` and `signOut` below notify nobody themselves.
>
> Supabase also emits an event right after the subscription. It re-runs the guards
> once at page load. If it lands before the boot read, the previous user is unknown:
> the page mounts twice and the user stores are reset, one that persists with its
> owner included (`patterns/zustand.md`). No wrong data is shown.

Three rules:

- **The repository maps an unparseable payload to `null`, exactly like a
  sign-out.** That is the safe default — never render a session you could not
  validate — but it means a Supabase payload change reads to the whole app as
  "signed out", and the user simply lands on the login screen. The log line in
  `subscribeToAuthState` is what tells the two apart: keep it, or the day the
  schema drifts you will be debugging the guard. It prints field paths only.
- **`getSession()` reads local storage. It does not verify anything.** It is
  fine for "is there a session in this tab", and worthless as proof of identity.
  When you need a verified user, `getUser()` (or `getClaims()`) — it asks the
  server.
- **The provider empties the React Query cache and resets the user stores on sign-out
  and on user change, and nothing else does.** Otherwise the next user reads the
  previous one's cached rows, and RLS never gets a say because no request is made.
  Leaving a user it calls `clear()`; from a known guest `resetQueries()`, because
  nothing remounts there.

Route-level protection: `guards.md`. The guard is UX — the barrier is RLS.

## Sign in / sign out

```typescript
// features/auth/services/auth.repository.ts — the client call is one layer down
import { serviceError } from '@/lib/errors';
import { ok, err, type Result } from '@/lib/result';
import * as gateway from './auth.gateway';
import { authError } from './auth.errors';
import type { Credentials } from '../types/types';

/** Signs the user in with email + password. */
export async function signIn({ email, password }: Credentials): Promise<Result<void>> {
  const { error } = await gateway.signInWithPassword(email, password);
  // `authError` is this feature's error builder — the twin of `featureError` in
  // `templates/feature.md`. It logs in EN inside `serviceError`, so there is no
  // `console.error` here, and it returns a code; the French string is picked
  // from that code at the UI layer (`patterns/feedback.md`).
  if (error?.code === 'invalid_credentials')
    return err(authError('invalid_credentials', 'Sign-in refused', error.code));
  // No usable answer: auth-js raises this on a lost connection or a gateway status.
  if (error?.name === 'AuthRetryableFetchError')
    return err(serviceError('network_error', 'Sign-in failed', error.name));
  // Any other answer (unconfirmed e-mail, rate limit, ban): do not blame the connection.
  if (error) return err(serviceError('unknown_error', 'Sign-in failed', error.code ?? error.name));
  return ok(undefined);
}

/**
 * Signs the user out, and tears down every realtime channel with them.
 *
 * The channel teardown lives HERE and nowhere else: `removeAllChannels()` is a
 * client call, so `enforce-architecture.py` denies it in a hook or a component
 * (`realtime.md`, "Cleanup"). Sign-out is the one moment the whole set
 * has to go — a channel left open keeps the previous user's JWT.
 */
export async function signOut(): Promise<Result<void>> {
  // Awaited, but never allowed to decide the sign-out. `removeAllChannels()` is
  // a `Promise.all` of unsubscribes: it REJECTS rather than returning an
  // `{ error }`, and an uncaught rejection here would (a) throw out of a
  // repository, which `02-architecture.md` forbids, and (b) skip
  // `gateway.signOut()` entirely — the user believes they are out while the
  // token stays valid. A dead socket also stalls it until the realtime timeout.
  await gateway.removeAllChannels().catch((error: unknown) => {
    console.error('[auth] channel teardown failed', error instanceof Error ? error.name : 'unknown');
  });
  const { error } = await gateway.signOut();
  if (error)
    return err(serviceError('network_error', 'Sign-out failed', error.code ?? error.name));
  return ok(undefined);
}
```

Never surface the raw Supabase message: it distinguishes "wrong password" from
"unknown account" and hands an enumeration oracle to whoever is asking.

## Checklist

- [ ] Client created once in `src/lib/supabase.ts`, publishable key only
- [ ] `Database` generated types imported, regenerated with every migration
- [ ] Only `*.gateway.ts` / `services.ts` import the client
- [ ] Gateway returns raw rows and throws; repository parses them, then returns `Result<T>`
- [ ] Cache emptied and user stores reset on a user change, by `AuthProvider` only; tree remounted when a user is left
- [ ] `getUser()` — not `getSession()` — wherever identity must be trusted
- [ ] Auth errors logged in English, shown to the user in French, never verbatim
