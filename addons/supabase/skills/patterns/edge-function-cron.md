# Edge Function Cron

> Note: `example-*` names are placeholders, use this repo's names when applying. The
> `_shared/` helpers named here must exist in this repo before an agent imports them: delete
> any section whose helper you did not implement (see addons/supabase/functions/).

> See `edge-function.md` for the main pattern (helpers, plain/Hono styles).

An Edge Function triggered by **pg_cron** via `net.http_post(...)`. Style
**plain `Deno.serve`**. One of two authentications, never both on one function:

| Caller sends | Check | `verify_jwt` |
| --- | --- | --- |
| `Authorization: Bearer <service_role key>` | `authenticateServiceRole` | `true` |
| `x-scheduler-token: <secret>`, both read from Vault | `authenticateScheduler` (below) | `false` |

---

## Skeleton (based on `example-scheduler/index.ts`)

```typescript
// daily-cleanup/index.ts
import { createClient } from "supabase";
import { buildCorsHeaders, handleCorsPreflight } from "../_shared/utils/cors.ts";
import { createErrorResponse, createJsonResponse } from "../_shared/utils/http.ts";
import { authenticateServiceRole } from "../_shared/utils/auth-helpers.ts";
import { secureLogger } from "../_shared/utils/secure-logger.ts";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
  { auth: { persistSession: false, autoRefreshToken: false } },
);

Deno.serve(async (req: Request): Promise<Response> => {
  const corsHeaders = buildCorsHeaders(req);
  const preflight = handleCorsPreflight(req);
  if (preflight) return preflight;

  if (!authenticateServiceRole(req).authorized) {
    return createErrorResponse("Service role required", 401, corsHeaders);
  }

  try {
    const [sessions, notifications] = await Promise.all([
      cleanupExpiredSessions(supabase),
      cleanupOldNotifications(supabase),
    ]);
    secureLogger.info("cron cleanup completed", {
      operation: "daily-cleanup",
      sessions,
      notifications,
    });
    return createJsonResponse({ success: true, sessions, notifications }, 200, corsHeaders);
  } catch (error) {
    secureLogger.error("cron cleanup failed", {
      operation: "daily-cleanup",
      error: error instanceof Error ? error.message : "Unknown",
    });
    return createErrorResponse("Internal error", 500, corsHeaders);
  }
});
```

> Supabase now documents the `apikey` header for its new `sb_secret_` keys. The shipped
> `authenticateServiceRole` reads the bearer only: with those keys, use the scheduler token.

---

## Scheduler token variant

For a caller that cannot send the service-role key. The gateway checks nothing here
(`verify_jwt = false`), so the token is **the only thing accepted**: a role read from a JWT nobody
verified is forgeable by anyone. A token that is unset or empty refuses every call.

```typescript
// example-scheduler/authenticate-scheduler.ts
import { secureLogger } from "../_shared/utils/secure-logger.ts";

/** Compares digests, so neither the content nor the length leaks through timing. */
async function sameValue(a: string, b: string): Promise<boolean> {
  const [left, right] = await Promise.all(
    [a, b].map((v) => crypto.subtle.digest("SHA-256", new TextEncoder().encode(v))),
  );
  const x = new Uint8Array(left);
  const y = new Uint8Array(right);
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

/** True only for the exact token held in `SCHEDULER_TOKEN`. */
export async function authenticateScheduler(req: Request): Promise<boolean> {
  const expected = Deno.env.get("SCHEDULER_TOKEN");
  if (!expected) {
    secureLogger.error("Scheduler token is not configured, every call is refused", {
      operation: "scheduler-auth",
    });
    return false;
  }
  const provided = req.headers.get("x-scheduler-token");
  return provided ? await sameValue(expected, provided) : false;
}
```

In the skeleton above, replace the service-role check:

```typescript
if (!(await authenticateScheduler(req))) {
  return createErrorResponse("Scheduler token required", 401, corsHeaders);
}
```

```toml
# supabase/config.toml
[functions.example-scheduler]
verify_jwt = false
```

The same value goes in two places: `supabase secrets set SCHEDULER_TOKEN=...` for the function, and
Vault for pg_cron.

---

## pg_cron configuration (SQL migration)

> Do not write SQL by hand → `/database:migration`. Reference schema:

```sql
-- Service-role Bearer via Vault (preferred: the secret never appears in the migration)
SELECT cron.schedule(
  'daily-cleanup',
  '0 3 * * *', -- every day at 3am
  $$
    SELECT net.http_post(
      url     := 'https://<project-ref>.supabase.co/functions/v1/daily-cleanup',
      body    := '{}'::jsonb,
      headers := jsonb_build_object(
        'Content-Type', 'application/json',
        'Authorization', 'Bearer ' || (
          SELECT decrypted_secret FROM vault.decrypted_secrets
          WHERE name = 'service_role_key'
        )
      )
    );
  $$
);
```

Scheduler token variant:

```sql
headers := jsonb_build_object(
  'Content-Type', 'application/json',
  'x-scheduler-token', (
    SELECT decrypted_secret FROM vault.decrypted_secrets
    WHERE name = 'SCHEDULER_TOKEN'
  )
)
```

The secret (`service_role_key`, `SCHEDULER_TOKEN`…) lives in
**Supabase Vault**, never in plaintext in the migration.

---

## Common schedules

| Schedule | Cron | Usage |
| --- | --- | --- |
| Every minute | `* * * * *` | dispatch queue, example-scheduler |
| Every 5 min | `*/5 * * * *` | due reminders, light sync |
| Every hour | `0 * * * *` | aggregations, reports |
| Every day at 3am | `0 3 * * *` | cleanup, maintenance |
| Monday 6am | `0 6 * * 1` | weekly reports |
| 1st of the month | `0 0 1 * *` | archiving |

---

## Batch processing

Process in batches to avoid timeouts (the cron run must stay short): a bounded number of batches, the
next run takes the rest. Each row is **claimed before the send**, so a failed status update cannot
send the same email again.

```sql
-- via /database:migration
CREATE TABLE public.email_queue (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient TEXT NOT NULL,
  subject TEXT NOT NULL,
  body TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'pending'
    CHECK (status IN ('pending', 'sending', 'sent', 'failed')),
  claimed_at TIMESTAMPTZ,
  sent_at TIMESTAMPTZ,
  error TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_email_queue_pending ON public.email_queue (created_at) WHERE status = 'pending';

-- Holds addresses and message bodies: service role only (`patterns/rls.md`).
ALTER TABLE public.email_queue ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.email_queue FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.email_queue TO service_role;
```

```typescript
// daily-emails/process-pending-emails.ts
import type { SupabaseClient } from "supabase";
import { secureLogger } from "../_shared/utils/secure-logger.ts";
import { type QueuedEmail, sendEmail } from "./send-email.ts";

const BATCH_SIZE = 50;
const MAX_BATCHES = 4;

export async function processPendingEmails(supabase: SupabaseClient): Promise<number> {
  let sent = 0;
  for (let batch = 0; batch < MAX_BATCHES; batch++) {
    const { data, error } = await supabase
      .from("email_queue")
      .select("id, recipient, subject, body")
      .eq("status", "pending")
      .order("created_at")
      .limit(BATCH_SIZE);
    if (error) throw new Error(`email queue not read: ${error.message}`);
    if (data.length === 0) break;

    for (const email of data) {
      if (await sendOne(supabase, email)) sent++;
    }
  }
  return sent;
}

/**
 * True when the email left. A row another run claimed is skipped. If the last update fails, the
 * row stays `sending`: never back to `pending`, never `failed`.
 */
async function sendOne(supabase: SupabaseClient, email: QueuedEmail): Promise<boolean> {
  const context = { operation: "daily-emails", emailId: email.id };

  const { data: claimed, error: claimError } = await supabase
    .from("email_queue")
    .update({ status: "sending", claimed_at: new Date().toISOString() })
    .eq("id", email.id)
    .eq("status", "pending")
    .select("id");
  if (claimError) throw new Error(`email not claimed: ${claimError.message}`);
  if (claimed.length === 0) return false;

  try {
    await sendEmail(email);
  } catch (sendError) {
    secureLogger.error("Email not sent", { ...context, error: sendError });
    const { error } = await supabase
      .from("email_queue")
      .update({ status: "failed", error: String(sendError) })
      .eq("id", email.id);
    if (error) secureLogger.error("Email failure not recorded", { ...context, error });
    return false;
  }

  const { error } = await supabase
    .from("email_queue")
    .update({ status: "sent", sent_at: new Date().toISOString() })
    .eq("id", email.id);
  if (error) secureLogger.error("Email sent but not recorded", { ...context, error });
  return true;
}
```

A row left in `sending` means "sent or not, nobody knows": the function died, or the last update
failed. No job requeues it blindly. List them, check with the mail provider, then set `sent` or
`pending` by hand:

```sql
SELECT id, recipient, claimed_at FROM public.email_queue
WHERE status = 'sending' AND claimed_at < now() - INTERVAL '10 minutes';
```

If the mail provider takes an idempotency key, send `email.id` as that key: a retry is then safe.

---

## Avoiding parallel executions

Two options depending on context:

**a) The infra lock `concurrent-lock.ts`** (per-user, already wired on the
quota-bound third-party endpoints — cf. `edge-function-middlewares.md`).

**b) A simple DB lock** for a singleton cron job:

```typescript
const LOCK_ALREADY_HELD = "23505";

/** True only when this run holds the lock. An expired lock is cleared first; any doubt refuses. */
async function acquireLock(
  supabase: SupabaseClient,
  lockName: string,
  ttlMinutes = 30,
): Promise<boolean> {
  const context = { operation: "daily-cleanup", lockName };
  const expiresAt = new Date(Date.now() + ttlMinutes * 60_000).toISOString();

  const { error: clearError } = await supabase.from("cron_locks").delete()
    .eq("name", lockName)
    .lt("expires_at", new Date().toISOString());
  if (clearError) {
    secureLogger.error("expired lock not cleared", { ...context, error: clearError });
    return false;
  }

  const { error } = await supabase
    .from("cron_locks")
    .insert({ name: lockName, expires_at: expiresAt });
  if (!error) return true;
  if (error.code !== LOCK_ALREADY_HELD) {
    secureLogger.error("lock acquisition failed", { ...context, error });
  }
  return false;
}

/** A lock that cannot be deleted is logged: the job stays blocked until it expires. */
async function releaseLock(supabase: SupabaseClient, lockName: string): Promise<void> {
  const { error } = await supabase.from("cron_locks").delete().eq("name", lockName);
  if (error) {
    secureLogger.error("lock not released", { operation: "daily-cleanup", lockName, error });
  }
}
```

Without the first delete, the TTL column is decoration: a handler that dies before `releaseLock`
blocks the job forever. An insert error other than `23505` (network, grants, schema) means nobody
knows whether the lock is held, so it is refused too.

```sql
-- via /database:migration
CREATE TABLE public.cron_locks (
  name TEXT PRIMARY KEY,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);
CREATE INDEX idx_cron_locks_expires ON public.cron_locks(expires_at);

-- Held and released by the function with the secret key, which bypasses RLS.
-- No client has any business here: RLS on, zero policies (`patterns/rls.md`).
-- Bypassing RLS is not a table privilege: the grant is still needed.
ALTER TABLE public.cron_locks ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.cron_locks FROM anon, authenticated;
GRANT SELECT, INSERT, DELETE ON public.cron_locks TO service_role;
```

Usage: `if (!await acquireLock(...)) return createJsonResponse({ skipped: true }, 200, corsHeaders);`
then `releaseLock` in a `finally`.

---

## Monitoring

```sql
-- pg_cron run history
SELECT start_time, status, return_message
FROM cron.job_run_details
ORDER BY start_time DESC LIMIT 20;
```

For an application-level history, a `cron_runs` table (started_at, completed_at,
status, result jsonb) logged at the start/end of the handler stays useful.

---

## Checklist

- [ ] Plain `Deno.serve`, and one check: `authenticateServiceRole` with `verify_jwt = true`, or
      `authenticateScheduler` (token only, unset = refused) with `verify_jwt = false`
- [ ] Service-role Supabase client created in module scope
- [ ] pg_cron migration (`/database:migration`), secret in Vault
- [ ] Atomic / retry-safe handler; bounded batches, each row claimed before its side effect
- [ ] Lock (infra or DB) if exclusive execution required, release in `finally`
- [ ] `secureLogger` logs with `operation`
- [ ] Deployment: `supabase functions deploy <function-name>`
