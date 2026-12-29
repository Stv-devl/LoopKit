# RLS Policies

> RLS is the **only** server-side authorization barrier on this stack. Every
> other check — the guard component, the `where` clause in the gateway, the `if`
> in the edge function — runs on the caller's side of the trust boundary or can
> be bypassed by calling PostgREST directly.

Migrations that create policies go through `/database:migration`. This file is
the shape they must follow.

## The default: every table, every time

```sql
ALTER TABLE public.items ENABLE ROW LEVEL SECURITY;
```

Two failure modes, neither of which raises an error:

| State | Symptom |
| --- | --- |
| RLS **off** in an exposed schema | Anyone with the publishable key reads the whole table |
| RLS **on**, zero policies | Nobody reads anything — the table looks empty, no error |

Being *exposed* is a separate switch from RLS: depending on the project's Data
API settings a new table may not be reachable until `anon`/`authenticated` are
granted access. Grant and enable RLS in the same migration, never one alone.

**A grant is per role and per verb, and it comes before the policy.** Without it the
query fails with `42501`, whatever the policy says. `authenticated` gets the verbs its
policies cover, `service_role` the ones the backend uses (it bypasses RLS, not
privileges), `anon` nothing unless the page is public. `templates/migration.md` shows
the block, and the query that lists what each role holds.

## Policy shape

```sql
CREATE POLICY "items_select_own"
  ON public.items FOR SELECT
  TO authenticated                          -- 1
  USING ((select auth.uid()) = user_id);    -- 2
```

1. **`TO authenticated`** scopes the policy to a role. Without it the policy is
   also evaluated for `anon`.
2. **`(select auth.uid())`**, not bare `auth.uid()`. Wrapped in a subquery it is
   evaluated once per statement; bare, it is called once **per row** — 5-10x
   slower, and it gets worse as the table grows.

### UPDATE needs both clauses

```sql
CREATE POLICY "items_update_own"
  ON public.items FOR UPDATE
  TO authenticated
  USING ((select auth.uid()) = user_id)         -- which rows I may target
  WITH CHECK ((select auth.uid()) = user_id);   -- what they may look like after
```

With no `WITH CHECK`, Postgres applies `USING` to the new row too, so this very policy
would hold. Write it anyway: the two questions part as soon as `USING` is wider than
ownership. With `USING (user_id = me OR shared)` alone, a user can take over any
shared row by putting their own `user_id` on it.

### INSERT has only `WITH CHECK`

```sql
CREATE POLICY "items_insert_own"
  ON public.items FOR INSERT
  TO authenticated
  WITH CHECK ((select auth.uid()) = user_id);
```

### UPDATE and DELETE need a SELECT policy too

Postgres must read a row before it can modify it. With no SELECT policy, an
UPDATE silently affects **0 rows** — no error, no change, and a client that
reports success.

## RLS filters rows, not columns

An "update own row" policy lets the user change **every column their grant covers**:
with a table-wide `UPDATE`, they set their own `role` to `admin`. Revoke everything,
then grant the columns they may write. A column `REVOKE` under a table-wide grant does
nothing: Postgres keeps the wider one, without a word.

```sql
-- INSERT too: a table-wide INSERT lets a client choose its own role.
REVOKE ALL ON public.users FROM anon, authenticated;
GRANT SELECT ON public.users TO authenticated;
GRANT UPDATE (full_name, avatar_url) ON public.users TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.users TO service_role;
```

- **Never this block alone.** It goes with RLS and the own-row SELECT and UPDATE
  policies, in the same migration: without them it opens every profile to every
  signed-in user.
- It also closes DELETE for the user, and any `anon` read of a public profile. Grant
  those back on purpose if the product needs them.
- **The server creates the profile row**, or a signup trigger, which never copies a
  privilege column from `raw_user_meta_data`: the caller fills that object at sign-up,
  and the trigger does not run as `authenticated`, so no grant stops it.
- A column added later is closed to writes only: the table-wide `SELECT` makes it readable
  at once on the user's own row. One they must not read takes a column-level `SELECT` grant
  in place of that one, or another table.
- Same rule for `plan`, `credits`, `team_id`: any column that decides a right. With many
  of them, or several roles, Supabase advises a separate roles table instead.

## Indexes are part of the policy

A policy predicate on an unindexed column scans the table on every request.

```sql
CREATE INDEX IF NOT EXISTS idx_items_user_id ON public.items(user_id);
```

Same migration as the policy. Not a follow-up.

## Multi-tenant / team access

Do not inline a join in the policy: wrap it in a `SECURITY DEFINER` function, which
reads `team_members` without going through that table's own policies. It takes a
column, so it runs once per row, wrapped in a `select` or not: index
`team_members (team_id, user_id)`. For a table read in bulk, see `my_team_ids` below.

```sql
CREATE SCHEMA IF NOT EXISTS private;   -- not exposed by the Data API

CREATE OR REPLACE FUNCTION private.is_team_member(team_id uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''                -- mandatory: an empty search_path blocks
AS $$                               -- schema-shadowing attacks
  SELECT EXISTS (
    SELECT 1 FROM public.team_members
    WHERE team_members.team_id = $1
      AND team_members.user_id = (select auth.uid())   -- always re-check the caller
  );
$$;

-- Postgres grants EXECUTE to PUBLIC on every new function. Close that, then
-- open exactly one door — see "The grant is not optional" below.
REVOKE EXECUTE ON FUNCTION private.is_team_member(uuid) FROM PUBLIC, anon;
GRANT  EXECUTE ON FUNCTION private.is_team_member(uuid) TO authenticated;

CREATE POLICY "items_select_team"
  ON public.items FOR SELECT
  TO authenticated
  USING (private.is_team_member(team_id));
```

On a table read in bulk, return the caller's teams instead. This subquery takes no
column of `items`, so it runs once per statement:

```sql
CREATE OR REPLACE FUNCTION private.my_team_ids()
RETURNS SETOF uuid
LANGUAGE sql
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT team_id FROM public.team_members WHERE user_id = (select auth.uid());
$$;
REVOKE EXECUTE ON FUNCTION private.my_team_ids() FROM PUBLIC, anon;
GRANT  EXECUTE ON FUNCTION private.my_team_ids() TO authenticated;

-- It searches by user_id: the (team_id, user_id) index does not serve this function.
CREATE INDEX IF NOT EXISTS idx_team_members_user_team ON public.team_members (user_id, team_id);

-- in the policy, instead of is_team_member
--   USING (team_id IN (SELECT private.my_team_ids()))
```

### Who writes `team_members`

Every policy above trusts this table, so a client that can write it chooses its teams.
**The client reads, the server writes.**

```sql
CREATE TABLE IF NOT EXISTS public.team_members (
  team_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  role TEXT NOT NULL DEFAULT 'member',
  PRIMARY KEY (team_id, user_id)
);
-- The policy below filters on user_id, which the primary key does not serve.
CREATE INDEX IF NOT EXISTS idx_team_members_user_team ON public.team_members (user_id, team_id);
ALTER TABLE public.team_members ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.team_members FROM anon, authenticated;
GRANT SELECT ON public.team_members TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.team_members TO service_role;
CREATE POLICY "team_members_select_own"
  ON public.team_members FOR SELECT
  TO authenticated
  USING ((select auth.uid()) = user_id);

-- Server only: RLS on, no policy, nothing for the client.
CREATE TABLE IF NOT EXISTS public.team_invitations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  team_id UUID NOT NULL REFERENCES public.teams(id) ON DELETE CASCADE,
  email TEXT NOT NULL,                 -- lowercased
  token_hash TEXT NOT NULL UNIQUE,     -- never the token itself
  expires_at TIMESTAMPTZ NOT NULL,
  accepted_at TIMESTAMPTZ
);
ALTER TABLE public.team_invitations ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.team_invitations FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.team_invitations TO service_role;

CREATE OR REPLACE FUNCTION public.accept_team_invitation(p_token_hash TEXT, p_user_id UUID, p_email TEXT)
RETURNS UUID
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE v_team UUID;
BEGIN
  UPDATE public.team_invitations SET accepted_at = now()
  WHERE token_hash = p_token_hash AND email = lower(p_email)
    AND accepted_at IS NULL AND expires_at > now()
  RETURNING team_id INTO v_team;
  IF v_team IS NULL THEN RETURN NULL; END IF;    -- unknown, used, expired, or another address
  INSERT INTO public.team_members (team_id, user_id) VALUES (v_team, p_user_id)
  ON CONFLICT DO NOTHING;                         -- an existing member keeps their role
  RETURN v_team;
END;
$$;
REVOKE EXECUTE ON FUNCTION public.accept_team_invitation(TEXT, UUID, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.accept_team_invitation(TEXT, UUID, TEXT) TO service_role;
```

- **The edge function decides who is joining.** It authenticates the user
  (`patterns/edge-function-auth.md`), takes the id and the email from the verified user,
  never from the body, and refuses when `user.email_confirmed_at` is empty (never read
  `user_metadata` for this: the user can edit it). Then it calls the function.
- **Creating an invitation, changing a role, removing a member** go the same way, after
  the server has read that the caller is an admin of **that** team. `service_role`
  bypasses RLS: this check is the only one.
- **Removing a member also deletes that person's pending invitations to that team**, in
  the same transaction: the invitations first, then the member. One left behind lets
  them join again.
- The primary key also serves `is_team_member`.
- **On a table that already exists, the CREATE does nothing.** Check that
  `(team_id, user_id)` is unique there, or add it in its own migration, before relying
  on `ON CONFLICT`. The REVOKE and the grants apply either way; so do policies already
  there: drop the ones that let a client write.

### The grant is not optional

**A policy expression runs with the privileges of the caller, not the table
owner.** Revoke `EXECUTE` from `authenticated` and every read of `items` by a
logged-in user dies on the spot:

```
ERROR:  permission denied for function is_team_member
```

Not "0 rows" — an error, on the very first `select`. Which is why the shape
above revokes from `PUBLIC` and `anon` (who must never call it) and grants to
`authenticated` (who cannot read the table without it).

**Do not grant `USAGE` on the schema.** It is not needed for the policy path —
Postgres checks `EXECUTE` there, not schema access — and withholding it is what
keeps the client from calling the function directly:

```
-- as authenticated, EXECUTE granted, USAGE withheld
select count(*) from public.items;                  -- works, the policy calls it
select private.is_team_member('…');                 -- ERROR: permission denied for schema private
```

## `SECURITY DEFINER` — the two traps

- **It bypasses RLS.** That is the point, and the danger. Never add
  `SECURITY DEFINER` to make a permission error go away: it removes the check
  instead of fixing the cause. Default to `SECURITY INVOKER`.
- **In `public`, it is a public API endpoint.** Postgres grants `EXECUTE` to
  `PUBLIC` on every new function, and `anon`/`authenticated` inherit from it. A
  `SECURITY DEFINER` function in `public` is callable by anyone, with no extra
  grant. Keep them in a private schema, always check `auth.uid()` inside the
  body, `REVOKE EXECUTE FROM PUBLIC, anon` — then grant it back to the one role
  that needs it, because a policy calling a function it may not execute is an
  error, not a filter.

## Views bypass RLS

A view runs with its owner's privileges by default — it hands out exactly what
the underlying policies were meant to withhold.

```sql
CREATE VIEW public.item_summary
  WITH (security_invoker = true) AS      -- Postgres 15+
  SELECT id, title FROM public.items;
```

On older Postgres: revoke `anon`/`authenticated` access, or put the view in an
unexposed schema.

## Things that are not authorization

| Looks like a check | Why it is not |
| --- | --- |
| `auth.role() = 'authenticated'` | Deprecated, and it **passes for anonymous sign-ins** — they carry the `authenticated` role. Use the `TO` clause. |
| `TO authenticated` alone | Authentication without authorization. Every logged-in user reads every row (BOLA/IDOR). It needs an ownership predicate in `USING`. |
| A claim read from `user_metadata` | User-editable. Authorization claims live in `app_metadata`. |
| A `.eq('user_id', userId)` in the gateway | Runs client-side. Useful for correctness, worthless as a barrier. |
| `auth.uid() = user_id` on INSERT into a membership table | It proves who joins, not that they were invited. See "Who writes `team_members`". |
| Deleting the user | Does **not** invalidate their existing access tokens. Revoke sessions. |

## Testing policies

RLS is the one thing unit tests cannot cover from the front end: the front-end
client is always the authenticated caller. Test at the SQL level, in a migration
test or a seeded script run against the local stack.

```sql
-- Run against the local stack (supabase db reset first).
BEGIN;
  SET LOCAL role = authenticated;
  SET LOCAL request.jwt.claims = '{"sub":"11111111-1111-1111-1111-111111111111"}';

  -- Sees only its own rows
  SELECT count(*) = 1 AS only_own_rows FROM public.items;

  -- Cannot hand a row to someone else (must raise or affect 0 rows)
  UPDATE public.items
    SET user_id = '22222222-2222-2222-2222-222222222222'
    WHERE user_id = '11111111-1111-1111-1111-111111111111';
ROLLBACK;
```

And run the advisors, which catch the whole class at once:

```bash
supabase db advisors            # CLI v2.81.3+, else MCP get_advisors
```

## Checklist

- [ ] RLS enabled on every table in an exposed schema
- [ ] Grants per role and per verb, `service_role` included, nothing to `anon` by default
- [ ] Privilege columns: no table-wide INSERT or UPDATE for `authenticated`, granted column by column
- [ ] Membership tables: read-only for the client, written by the server after its own check
- [ ] At least one policy per operation the client actually performs
- [ ] `TO authenticated` (or the right role) on every policy
- [ ] `auth.uid()` wrapped in `(select …)`
- [ ] `WITH CHECK` on every UPDATE and INSERT policy
- [ ] SELECT policy present if the client updates or deletes
- [ ] Index on every column a predicate touches, same migration
- [ ] `SECURITY DEFINER` functions: private schema, `SET search_path = ''`,
      internal `auth.uid()` check, `REVOKE EXECUTE FROM PUBLIC, anon` — and
      `GRANT EXECUTE` to the role whose policy calls it, or every read errors
- [ ] Views created `WITH (security_invoker = true)`
- [ ] `supabase db advisors` clean
