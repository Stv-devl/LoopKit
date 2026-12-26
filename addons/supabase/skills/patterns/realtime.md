# Realtime

> Note: table and channel names are placeholders, use this repo's names when applying. What
> must not change: the subscription lives in the data layer, it is always cleaned up, and
> what a client may receive is decided by policies, except on DELETE.

> `04-state.md` routes real-time to the data layer: the subscription is created
> in `*.gateway.ts` / `services.ts`, never in a component. What it feeds is the
> React Query cache, not a parallel piece of state.

## Enabling it on a table

Realtime reads the WAL through a publication. A table that is not in it emits
nothing — no error, no warning, just silence.

```sql
-- via /database:migration
ALTER PUBLICATION supabase_realtime ADD TABLE public.items;
```

**RLS applies to INSERT and UPDATE events.** A client only receives the rows its
SELECT policy would return; with RLS on and no SELECT policy, it receives none.

**RLS is not applied to `DELETE` events.** The row is gone, Postgres cannot check it:
every subscriber of the table learns the primary key of every deleted row, another
tenant's included. So the key must reveal nothing (a UUID, never an e-mail or a
number that counts), and a table where even that is too much stays out of the
publication: send a private broadcast instead (below).

`payload.old` holds the primary key only. `REPLICA IDENTITY FULL` gives the whole old
row on an UPDATE, at a real cost in WAL volume; with RLS on, a DELETE still carries
the primary key alone.

## The subscription — in the data layer

The chain is the ordinary one, realtime changes nothing about it:
**gateway** opens the channel and emits the payload untouched, **repository**
validates and maps, **hook** wires the result to the cache. The hook never
imports the gateway — the same rule as every other read
(`.claude/rules/02-architecture.md`).

```typescript
// features/items/services/items.gateway.ts — raw I/O, no mapping, no cast
import { supabase } from '@/lib/supabase';
import type { RealtimeChannel } from '@supabase/supabase-js';

/**
 * Subscribes to changes on `items`. Emits the raw payload, exactly as it
 * arrives. Returns the unsubscribe function — the caller MUST call it.
 */
export function subscribeToItemPayloads(
  onPayload: (payload: unknown) => void,
  onReconnect: () => void,
): () => void {
  let hadError = false;
  const channel: RealtimeChannel = supabase
    .channel('items-changes')
    .on(
      'postgres_changes',
      { event: '*', schema: 'public', table: 'items' },
      (payload) => onPayload(payload),
    )
    .subscribe((status) => {
      if (status === 'CHANNEL_ERROR' || status === 'TIMED_OUT') {
        console.error('[items] realtime channel failed', status);   // EN
        hadError = true;
        return;
      }
      // SUBSCRIBED again after a failure: the changes committed while the
      // channel was down were never delivered and Postgres changes are **not**
      // replayed. Logging the drop and stopping there leaves the cache
      // confidently wrong; the caller has to refetch.
      if (status === 'SUBSCRIBED' && hadError) {
        hadError = false;
        onReconnect();
      }
    });

  return () => {
    void supabase.removeChannel(channel);
  };
}
```

> **No `as` here, and that is the point.** `payload.new as Item` is the cast
> the core pattern names explicitly as the one never to write
> (`patterns/react-query.md`): a realtime payload is untrusted input arriving over
> a socket, and `Database['public']['Tables']['items']['Row']` describes what the
> table *should* hold, not what came down the wire. `REPLICA IDENTITY` alone
> makes the cast a lie — on DELETE, `payload.old` carries the primary key and
> nothing else. Validate it one layer up, where the failure has somewhere to go.

Channel names are global per client. Two components subscribing to
`'items-changes'` fight over the same channel — suffix it when the subscription
is scoped (`items-changes:${projectId}`).

```typescript
// features/items/services/items.repository.ts — validates, maps, emits a domain event
import * as gateway from './items.gateway';
import { toItem } from './items.mapper';
import { itemChangeSchema } from '../types/schemas';
import type { Item } from '../types/types';

export type ItemChange =
  | { type: 'upsert'; item: Item }
  | { type: 'delete'; id: string };

/**
 * Subscribes to item changes, already validated and mapped.
 * Payloads that don't match the schema are logged and dropped.
 * @returns Unsubscribe function.
 */
export function subscribeToItems(
  onChange: (change: ItemChange) => void,
  onReconnect: () => void,
): () => void {
  return gateway.subscribeToItemPayloads((payload) => {
    const parsed = itemChangeSchema.safeParse(payload);
    if (!parsed.success) {
      console.error('Dropped malformed realtime payload:', parsed.error);  // EN
      return;
    }
    if (parsed.data.eventType === 'DELETE') {
      onChange({ type: 'delete', id: parsed.data.old.id });
      return;
    }
    onChange({ type: 'upsert', item: toItem(parsed.data.new) });
  }, onReconnect);   // nothing to map about a gap: forwarded untouched
}
```

## Wiring it to React Query

The subscription **invalidates**, it does not become state. Writing rows
straight into the cache means maintaining two orderings, two filters and two
sets of derived data.

```typescript
// features/items/hooks/hooks.ts — wiring only
import { subscribeToItems } from '../services/items.repository';

/** Keeps the items list fresh while the component is mounted. */
export function useItemsRealtime(): void {
  const queryClient = useQueryClient();

  useEffect(() => {
    const unsubscribe = subscribeToItems(
      (change) => {
        void queryClient.invalidateQueries({ queryKey: itemKeys.lists() });
        // The detail entry is exactly as stale as the lists. Without this line
        // a rename by another user updates the row in the list and leaves the
        // detail sheet open beside it showing the old value.
        const id = change.type === 'delete' ? change.id : change.item.id;
        void queryClient.invalidateQueries({ queryKey: itemKeys.detail(id) });
      },
      () => {
        // Reconnected after a gap — the details are as suspect as the lists.
        void queryClient.invalidateQueries({ queryKey: itemKeys.all });
      },
    );
    return unsubscribe;          // cleanup is not optional
  }, [queryClient]);
}
```

> **Yes, the repository still earns its place when you only invalidate.** The hook
> discards the payload here, so the validation looks like ceremony — until the
> first `setQueryData` optimisation lands and the hook is already importing the
> layer that hands it a typed `Item`. Going gateway → hook directly is what
> `/loop:review`'s `tests` and `correctness` dimensions flag as reaching past a layer;
> it costs one file to not do it.

Chatty table? Debounce the invalidation rather than dropping events — a burst of
20 inserts should cost one refetch, not twenty.

Writing directly into the cache with `setQueryData` is legitimate for a single
high-frequency entity (a cursor, a presence badge) where a refetch per event is
absurd. For a list, invalidate.

## Cleanup

Every failure mode here is a missing unsubscribe:

- A channel per mount, never removed → the client hits its channel limit and new
  subscriptions silently fail.
- A closure capturing a stale `queryClient` or a dead component → updates
  applied to nothing.
- After sign-out, a channel still open with the previous user's JWT.

`supabase.removeChannel(channel)` in the effect's cleanup. Always. On sign-out,
`supabase.removeAllChannels()` — **from the auth gateway, called by
`authRepository.signOut()`** (`supabase-client.md`, "Sign in / sign out"), never
from the hook or the component that happens to trigger the logout: it is a
client call, and `enforce-architecture.py` denies it outside the data layer.

## Presence & broadcast

For ephemeral state that never needs to be a row (who is on this page, who is
typing), use presence/broadcast instead of a table: no row, no WAL.

A channel is **public** by default: anyone holding the publishable key and guessing
its name reads and writes it. Make it private, and turn "Allow public access" off in
the project's Realtime settings, which is what enforces it. Policies on
`realtime.messages` then decide, per topic:

```sql
-- via /database:migration. The topic is `room:<team id>`; my_team_ids: `rls.md`.
CREATE POLICY "room_receive"
  ON realtime.messages FOR SELECT
  TO authenticated
  USING (
    extension IN ('broadcast', 'presence')
    AND realtime.topic() IN (SELECT 'room:' || team_id FROM private.my_team_ids() AS team_id)
  );

CREATE POLICY "room_send"
  ON realtime.messages FOR INSERT
  TO authenticated
  WITH CHECK (
    extension IN ('broadcast', 'presence')
    AND realtime.topic() IN (SELECT 'room:' || team_id FROM private.my_team_ids() AS team_id)
  );
```

Build the allowed topics and compare; never cut the topic to cast a piece of it. A
topic of another feature would make the cast fail, and these policies are read for
every private channel.

```typescript
await supabase.realtime.setAuth();   // the policies read the user's token
const channel = supabase.channel(`room:${teamId}`, {
  config: { private: true, presence: { key: userId } },
});

channel
  .on('presence', { event: 'sync' }, () => {
    onPresence(channel.presenceState());
  })
  .subscribe(async (status) => {
    if (status === 'SUBSCRIBED') {
      await channel.track({ online_at: new Date().toISOString() });
    }
  });
```

**The setting applies to the whole project.** With public access off, the server refuses every channel
without `private: true`, table changes included: the `items-changes` subscription above would never
open. Before turning it off, each channel of the app needs:

- `private: true` in its `config`;
- `await supabase.realtime.setAuth()` before `subscribe()`;
- a `SELECT` policy on `realtime.messages` that admits its topic (a suffixed name is another topic).

```sql
-- via /database:migration. Join only: no INSERT policy, so no client can broadcast on this topic.
CREATE POLICY "items_changes_join"
  ON realtime.messages FOR SELECT
  TO authenticated
  USING (extension = 'broadcast' AND realtime.topic() = 'items-changes');
```

The table's own SELECT policy still decides which rows arrive
(https://supabase.com/docs/guides/realtime/settings).

Until every channel is converted, leave the setting on. Private channels are then not enforced: a
client can still open `room:<team id>` without `private: true`, on the public channel of that name,
which no policy checks.

The policies are read when the client joins and kept for the connection, until a new
token arrives: a member removed from the team keeps receiving until then. They decide
who joins the topic, not what is sent: never put in a message what one of its members
may not read.

## Checklist

- [ ] Table added to the `supabase_realtime` publication, via a migration
- [ ] SELECT policy exists (no policy = no INSERT or UPDATE event)
- [ ] The primary key reveals nothing: every subscriber sees it on a DELETE
- [ ] Presence and broadcast channels are `private: true`, with their two policies
- [ ] "Allow public access" turned off only once **every** channel, table changes included, is private,
      calls `setAuth()` and has its `SELECT` policy; until then private channels are not enforced
- [ ] Subscription created in the data layer, not in a component
- [ ] Gateway emits the payload raw — no `as ItemRow`, no `as eventType`
- [ ] Repository validates it before mapping; the hook imports the repository,
      never the gateway
- [ ] Unsubscribe returned and called in the effect cleanup
- [ ] Channel name unique per scope
- [ ] Events invalidate React Query; they do not become a second source of truth
- [ ] **Reconnection invalidates too**: `CHANNEL_ERROR` / `TIMED_OUT` followed by
      a new `SUBSCRIBED` means a gap with no replay — logging it is not handling it
- [ ] All channels removed on sign-out
