# Context Patterns — the wiring layer

Context is the narrowest mechanism of `.claude/rules/04-state.md`: what comes
from **outside the client** and is read across the whole tree — the session, the
locale, config injected at the composition root. **Not the theme**: a preference
the user owns and the client persists goes to Zustand (`patterns/zustand.md`).
Context and Zustand split on the origin of the value, not on how widely it is read.

> **A provider is wiring** (`.claude/rules/02-architecture.md`): `src/providers/`
> may import a feature, which is why the auth session lives here rather than in a
> shared hook. It reads through the feature's **repository**, never the data
> client (`enforce-architecture.py` denies it outside the data layer and the
> composition root).

## When Context, and when not

| Need | Mechanism |
| --- | --- |
| Locale, feature flags, injected config — set once, read everywhere | **Context** |
| The auth session, exposed as a feature-agnostic contract | **Context** (`AuthProvider`) |
| Server data | React Query — `patterns/react-query.md` |
| Shared UI state (a modal, a selection), and any persisted preference | Zustand — `patterns/zustand.md` |
| A filter, a sort, a page — anything shareable by link | Search params — `patterns/url-state.md` |
| State used by one subtree only | `useState`, passed as props |

**Context is not a state manager.** It has no selector: every consumer
re-renders on any change. Fine for a locale or session; wrong for anything that
changes on input. Avoiding prop drilling on data that moves is Zustand's job.

## Shape

The context holds a **contract**, not a feature, and the hook **throws** outside
its provider instead of returning a plausible default.

`AuthProvider` sits inside `QueryClientProvider`: it empties that cache, and has the
user stores reset, when the user changes. `useContext` stays valid; React 19 `use` is
the one that also takes a promise. `useEffectEvent` needs React 19.2 or later.

The provider needs four functions from the auth repository. A client that emits its
own auth events (Supabase) is subscribed to directly; for a backend that emits none,
the repository notifies its subscribers once the call succeeded. The auth gateway
follows the kit's "no row" shape: `{ data: null, error: null }` when the credentials
are refused, `error` only when the call itself failed.

```ts
// src/features/auth/services/auth.repository.ts
import { serviceError } from "@/lib/errors";
import { err, ok, type Result } from "@/lib/result";
import { sessionSchema } from "../types/schemas"; // z.object({ userId: z.string() })
import type { Credentials, Session } from "../types/types"; // Session = { userId: string }
import * as authGateway from "./auth.gateway";

type Listener = (session: Session | null) => void;

const listeners = new Set<Listener>();
// The user the subscribers were last given; `undefined` until a first read or event.
let announced: string | null | undefined;
let events = 0;

function notify(session: Session | null): void {
  announced = session?.userId ?? null;
  events += 1;
  for (const listener of listeners) listener(session);
}

/**
 * The current session, or `null` when nobody is signed in. A read that finds another
 * signed-in user than the announced one tells the subscribers, whoever asked for it.
 */
export async function getSession(): Promise<Result<Session | null>> {
  const startedAt = events;
  const { data, error } = await authGateway.fetchSession();
  // `serviceError` logs its third argument: a label, never the provider's object.
  if (error) return err(serviceError("network_error", "Session read failed", error.name));
  const parsed = sessionSchema.nullable().safeParse(data);
  if (!parsed.success) {
    return err(serviceError("invalid_response", "Session has an unexpected shape", parsed.error));
  }
  const userId = parsed.data?.userId ?? null;
  if (announced === undefined) announced = userId;
  // An event sent since this read started is fresher than its answer.
  else if (userId !== null && userId !== announced && events === startedAt) notify(parsed.data);
  return ok(parsed.data);
}

/**
 * Calls `onChange` after each sign-in and sign-out, and when a read finds another user:
 * the session is read again each time the tab becomes visible. Returns the unsubscribe
 * function.
 */
export function subscribeToAuthState(onChange: Listener): () => void {
  const readWhenVisible = (): void => {
    if (document.visibilityState === "visible") void getSession();
  };
  listeners.add(onChange);
  document.addEventListener("visibilitychange", readWhenVisible);
  return () => {
    listeners.delete(onChange);
    document.removeEventListener("visibilitychange", readWhenVisible);
  };
}

/** Signs in, then tells the subscribers who is signed in. */
export async function signIn(credentials: Credentials): Promise<Result<void>> {
  const { data, error } = await authGateway.signIn(credentials);
  if (error) return err(serviceError("network_error", "Sign-in failed", error.name));
  if (data === null) return err(serviceError("invalid_credentials", "Sign-in refused"));
  const parsed = sessionSchema.safeParse(data);
  if (!parsed.success) {
    return err(serviceError("invalid_response", "Session has an unexpected shape", parsed.error));
  }
  notify(parsed.data);
  return ok(undefined);
}

/** Signs out, then tells the subscribers. */
export async function signOut(): Promise<Result<void>> {
  const { error } = await authGateway.signOut();
  if (error) return err(serviceError("network_error", "Sign-out failed", error.name));
  notify(null);
  return ok(undefined);
}
```

```tsx
// src/providers/AuthProvider.tsx
import {
  createContext,
  Fragment,
  use,
  useEffect,
  useEffectEvent,
  useRef,
  useState,
} from "react";
import { useQueryClient } from "@tanstack/react-query";
import * as authRepository from "@/features/auth/services/auth.repository";

interface AuthContextValue {
  userId: string | null;
  isAuthenticated: boolean;
  isLoading: boolean;
}

// No default value. `undefined` lets the hook tell "outside the provider" from
// "inside, not logged in" — a default object makes every un-wrapped component
// look logged out, surfacing as a redirect loop nobody can locate.
const AuthContext = createContext<AuthContextValue | undefined>(undefined);

interface AuthState {
  userId: string | null;
  isLoading: boolean;
  events: number;
  identity: number;
}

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
  const [state, setState] = useState<AuthState>({
    userId: null,
    isLoading: true,
    events: 0,
    identity: 0,
  });
  // The user the cache and the stores belong to; `undefined` while unknown.
  const cachedUser = useRef<string | null | undefined>(undefined);
  const notifyAuthEvent = useEffectEvent(onAuthEvent);
  const notifyUserChange = useEffectEvent(onUserChange);

  useEffect(() => {
    let cancelled = false; // unmounted: ignore whatever arrives
    let eventLanded = false; // an event answered: the boot read is stale

    void authRepository.getSession().then((result) => {
      if (cancelled || eventLanded) return;
      const userId = result.success ? (result.data?.userId ?? null) : null;
      // A failed read says nothing about the user: it stays unknown.
      if (result.success) cachedUser.current = userId;
      setState((prev) => ({ ...prev, userId, isLoading: false }));
    });

    const unsubscribe = authRepository.subscribeToAuthState((session) => {
      if (cancelled) return;
      eventLanded = true;
      const userId = session?.userId ?? null;
      const previous = cachedUser.current;
      const userChanged = userId !== previous;
      if (userChanged) {
        cachedUser.current = userId;
        // From a known guest nothing remounts: reset, so mounted queries refetch.
        if (previous === null) void queryClient.resetQueries();
        else queryClient.clear();
        notifyUserChange();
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

  // After the commit, so a guard that re-runs meets the new session on both sides.
  useEffect(() => {
    if (state.events > 0) notifyAuthEvent();
  }, [state.events]);

  return (
    <AuthContext
      value={{
        userId: state.userId,
        isAuthenticated: state.userId !== null,
        isLoading: state.isLoading,
      }}
    >
      <Fragment key={state.identity}>{children}</Fragment>
    </AuthContext>
  );
}

/**
 * The auth session. Throws outside `<AuthProvider>`: a missing provider is a
 * wiring bug, and failing loudly beats every component behaving as logged out.
 */
export function useAuth(): AuthContextValue {
  const value = use(AuthContext);
  if (value === undefined) {
    throw new Error("useAuth must be used inside <AuthProvider>");
  }
  return value;
}
```

> **React 19**: render `<AuthContext>` directly (`<AuthContext.Provider>` is
> deprecated) and read with `use(AuthContext)`; templates are written against 19
> (`.claude/rules/01-stack.md`).

What the provider guarantees, and what to keep when you adapt it:

- **It is the one place that empties the cache and the stores** (`onUserChange`), on
  every event whose user differs from the cached one. No logout hook clears or
  resets. Both are emptied together on a sign-out, on an expired session followed by
  another user, and on one account straight after another. A session that expired
  with no event, then the same user, keeps both.
- **From a known guest it calls `resetQueries()`, otherwise `clear()`.** Leaving a
  user, the remount below mounts new observers, so dropping the cache is enough. From
  a guest nothing remounts, and `clear()` would leave a mounted list on the guest's
  rows: `resetQueries()` empties every query and refetches the mounted ones.
- **It remounts the tree when it leaves a user** (`key={state.identity}`).
  `clear()` does not detach mounted observers: without the key, a list on screen
  keeps the previous user's rows. The price is a loading state, and one request
  refused by the server on the way out. A sign-in from a known guest does not
  remount: the login form keeps its fields until the redirect.
- **An unknown previous user** (boot read not answered yet, or failed) always clears,
  resets and remounts. The cost: a page load where the event lands before the boot
  read empties the stores, one that persists with its owner included
  (`patterns/zustand.md`).
- **`onAuthEvent` fires after every event**, same user or not. The router re-runs
  its guards there (`patterns/guards.md`), so sign-in and sign-out redirect with no
  manual navigation. Never key it on a change of `userId`: a session that expired
  unseen, then the same user signing in again, would change nothing.
- **A same-user event** (a token refresh) re-runs the guards and the active loaders;
  the page stays mounted and the cache is kept.
- **A failed boot read** shows the user as signed out until the next event. It
  redirects nobody: the guards read the repository themselves.
- **Events come from this tab only**, unless the client broadcasts them. So another
  user signed in from another tab is treated like an event as soon as a read finds it:
  a guard's read, or the one the repository makes when the tab becomes visible. The
  cache and the stores are emptied and the tree remounts, as above.
- **A read that finds nobody announces nothing.** A sign-out in another tab, or an
  expired session, shows at the next guard or refused request: the page keeps an
  unsaved form until then.

Next.js replaces this provider: the session is read on the server and passed down
(`patterns/nextjs-server-components.md`, installed with that addon).

## The contract is the point

`useAuth()` returns `{ userId, isAuthenticated, isLoading }` — **not** the
feature's `Session` entity, and not the repository. That lets
`src/components/guards/AuthGuard.tsx` depend on the provider without naming a
feature (`patterns/guards.md`). A provider re-exporting its feature's types has
moved the coupling, not removed it.

## Composition

Providers are wired once, in one file, outermost-first; a provider needing
another one's value goes **inside** it.

```tsx
// src/providers/AppProviders.tsx
import { QueryClientProvider } from "@tanstack/react-query";
import { queryClient } from "@/lib/queryClient"; // templates/lib-core.md
import { AuthProvider } from "./AuthProvider";
import { LocaleProvider } from "./LocaleProvider";
import { resetUserStores } from "./resetUserStores"; // patterns/zustand.md

export function AppProviders({
  children,
  onAuthEvent,
}: {
  children: React.ReactNode;
  onAuthEvent: () => void;
}): React.ReactElement {
  return (
    <QueryClientProvider client={queryClient}>
      <LocaleProvider>
        <AuthProvider onAuthEvent={onAuthEvent} onUserChange={resetUserStores}>
          {children}
        </AuthProvider>
      </LocaleProvider>
    </QueryClientProvider>
  );
}
```

`src/main.tsx` passes `onAuthEvent` (`patterns/guards.md`, "The router").

## Two mistakes

| Anti-pattern | Why it hurts |
| --- | --- |
| **Server data in a Context** | No cache, invalidation, refetch or `isFetching`: React Query reimplemented badly. `04-state.md` names this anti-pattern. |
| **One Context for everything** (`AppContext` with session + locale + UI flags) | Every consumer re-renders on every change; untestable in isolation. One context per concern. |

## Testing

The provider is wiring, so **test-after** and optional
(`.claude/rules/05-testing.md`). What is worth a test is the throw:

```tsx
import { describe, it, expect, vi } from "vitest";
import { renderHook } from "@testing-library/react";
import { useAuth } from "./AuthProvider";

describe("useAuth", () => {
  it("throws when rendered outside the provider", () => {
    vi.spyOn(console, "error").mockImplementation(() => {});

    expect(() => renderHook(() => useAuth())).toThrow(/inside <AuthProvider>/);
  });
});
```

Test a consumer inside the real provider with the repository mocked — never by
mocking `useAuth` itself (`.claude/rules/05-testing.md`, "Assert the behaviour,
not the call").
