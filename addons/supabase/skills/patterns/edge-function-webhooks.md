# Edge Function Webhooks

> Note: function names, providers and event types are placeholders, use this repo's when
> applying. What must not change: signature first on the raw body, a missing secret refuses,
> one atomic claim or one queue insert per event, flat error shape `{ "error": "..." }`.

> See `edge-function.md` for the main pattern (response helpers, plain and Hono styles). The
> `_shared/` files shown here are **not shipped**: create them in `supabase/functions/_shared/`
> before importing them (`supabase/functions/README.md`, "Not shipped").

A webhook is a **standalone** function: `index.ts` holds `Deno.serve(handler)` and nothing else,
`handler.ts` exports `handler(req)` so a test can call it, `handle-event.ts` holds the business
logic. No Hono, no CORS: a provider is a server, a browser never calls this. No business logic in
`_shared/`.

```
supabase/functions/
├── _shared/utils/
│   ├── provider-webhook-auth.ts   # signature helpers, readBody
│   ├── failure-label.ts           # what a table keeps of an error
│   ├── webhook-events.ts          # handleOnce: claim, run, finish
│   └── webhook-queue.ts           # enqueueEvent
├── example-webhook/               # claim flow
│   ├── index.ts · handler.ts · handle-event.ts
└── process-webhook-queue/         # the drain, called by cron
    ├── index.ts · handler.ts · handle-event.ts   # switches on provider, then type
```

## Which flow

Delivery is **at least once** everywhere: `handleEvent` must be **idempotent**. Upsert on the id
of the object the event is about (the contact, the invoice), not on the event's id, which is new at
each change; never a blind insert or an increment. Nothing below gives exactly-once.

Events can arrive out of order, and a retry makes it likely: an older `contact.updated` handled last
overwrites the newer one. When the object carries a version or an update date, write only if it is
newer than the stored one; otherwise read the object again from the provider's API.

What decides the flow is who retries, and for how long. The claim flow answers 500 on a failure and
relies on the provider to come back **after the claim's lease** (10 minutes). A provider that stops
earlier loses the event if the function dies mid-run.

| Provider | Signature | Event id | Retries of a failed delivery | Flow |
| --- | --- | --- | --- | --- |
| Stripe | `stripe-signature` | `event.id` | up to 3 days, any non-2xx | claim |
| GitHub | `x-hub-signature-256` | `x-github-delivery` header | never by itself | queue first |
| Slack | `x-slack-signature` + timestamp | `event_id` | 3, the last after 5 minutes | queue first |
| Other | shared secret or its own scheme | its documented id | read its documentation | claim only if its retries outlast the lease, else queue first |

Slack wants its 2xx within 3 seconds and GitHub within 10: one more reason to queue. Stripe also
advises a fast 2xx: when its handler is long, use the queue for it too.

## Signature first

With JWT verification off, nothing upstream authenticated the caller. The signature check at the
top of the handler is **the whole defence**, not one layer of it.

- Read the body as **raw text** before parsing whenever the signature covers it.
- Compare in constant time.
- A secret that is unset or empty refuses every request and logs an error. There is no
  "accept until configured" mode: deploy the secret first, then register the webhook.
- 500 when the server is misconfigured, 401 when the signature is missing or wrong.
- Anyone can post here, and the body must be read before its signature can be checked: read it with
  `readBody` only, after the secret and the header, and never past `MAX_BODY_BYTES` (413). The values
  shown are examples: set each one above the largest payload the provider documents. A real event
  over the limit is refused, and lost where the provider does not retry.
- GitHub caps a payload at 25 MB
  (https://docs.github.com/en/webhooks/webhook-events-and-payloads) and never redelivers by itself:
  its handler takes `26_214_400`. The cost: anyone can make the function hold up to that size before
  the signature is checked. Lower it if the project subscribes only to events that stay small.

### Signature helpers

```typescript
// _shared/utils/provider-webhook-auth.ts
import { createErrorResponse } from "./http.ts";
import { secureLogger } from "./secure-logger.ts";

export type SignatureFailure = "unconfigured" | "missing" | "invalid" | "too-large";
type Refused = { ok: false; reason: SignatureFailure };
export type SignatureResult = { ok: true } | Refused;
export type SignedBody = { ok: true; rawBody: string } | Refused;

const SLACK_WINDOW_SECONDS = 300;
const encoder = new TextEncoder();

function readSecret(name: string): string | null {
  const value = Deno.env.get(name);
  if (value) return value;
  secureLogger.error("Webhook secret is not configured, every request is refused", {
    operation: "webhook-auth",
    variable: name,
  });
  return null;
}

/** Compares digests, so neither the content nor the length leaks through timing. */
async function sameValue(a: string, b: string): Promise<boolean> {
  const [left, right] = await Promise.all(
    [a, b].map((v) => crypto.subtle.digest("SHA-256", encoder.encode(v))),
  );
  const x = new Uint8Array(left);
  const y = new Uint8Array(right);
  let diff = 0;
  for (let i = 0; i < x.length; i++) diff |= x[i] ^ y[i];
  return diff === 0;
}

async function hmacHex(secret: string, message: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    encoder.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const mac = await crypto.subtle.sign("HMAC", key, encoder.encode(message));
  return Array.from(new Uint8Array(mac), (b) => b.toString(16).padStart(2, "0")).join("");
}

async function check(expected: string, provided: string | null): Promise<SignatureResult> {
  if (!provided) return { ok: false, reason: "missing" };
  return (await sameValue(expected, provided)) ? { ok: true } : { ok: false, reason: "invalid" };
}

/** The body as text, or `null` past `maxBytes`: the declared length is only a first filter. */
export async function readBody(req: Request, maxBytes: number): Promise<string | null> {
  if (Number(req.headers.get("content-length") ?? 0) > maxBytes) return null;
  const decoder = new TextDecoder();
  let size = 0;
  let text = "";
  for await (const chunk of req.body ?? []) {
    size += chunk.byteLength;
    if (size > maxBytes) return null;
    text += decoder.decode(chunk, { stream: true });
  }
  return text + decoder.decode();
}

/** Shared secret sent as is. Prefer a header: a `?token=` ends up in access logs. */
export async function verifyProviderSignature(req: Request): Promise<SignatureResult> {
  const secret = readSecret("PROVIDER_WEBHOOK_SECRET");
  if (!secret) return { ok: false, reason: "unconfigured" };
  const provided = req.headers.get("x-provider-signature") ??
    new URL(req.url).searchParams.get("token");
  return await check(secret, provided);
}

/** GitHub: `sha256=<hex>` over the raw body. */
export async function verifyGithubSignature(req: Request, maxBytes: number): Promise<SignedBody> {
  const secret = readSecret("GITHUB_WEBHOOK_SECRET");
  if (!secret) return { ok: false, reason: "unconfigured" };
  const provided = req.headers.get("x-hub-signature-256");
  if (!provided) return { ok: false, reason: "missing" };
  const rawBody = await readBody(req, maxBytes);
  if (rawBody === null) return { ok: false, reason: "too-large" };
  const signature = await check(`sha256=${await hmacHex(secret, rawBody)}`, provided);
  return signature.ok ? { ...signature, rawBody } : signature;
}

/** Slack: `v0=<hex>` over version, timestamp and raw body, refused outside five minutes. */
export async function verifySlackSignature(req: Request, maxBytes: number): Promise<SignedBody> {
  const secret = readSecret("SLACK_SIGNING_SECRET");
  if (!secret) return { ok: false, reason: "unconfigured" };
  const timestamp = req.headers.get("x-slack-request-timestamp");
  const provided = req.headers.get("x-slack-signature");
  if (!timestamp || !provided) return { ok: false, reason: "missing" };
  const age = Math.abs(Date.now() / 1000 - Number(timestamp));
  if (!/^\d+$/.test(timestamp) || age > SLACK_WINDOW_SECONDS) {
    return { ok: false, reason: "invalid" };
  }
  const rawBody = await readBody(req, maxBytes);
  if (rawBody === null) return { ok: false, reason: "too-large" };
  const expected = `v0=${await hmacHex(secret, `v0:${timestamp}:${rawBody}`)}`;
  const signature = await check(expected, provided);
  return signature.ok ? { ...signature, rawBody } : signature;
}

/** 500 when the server is misconfigured, 413 for a body over the limit, 401 for the rest. */
export function signatureFailure(reason: SignatureFailure, operation: string): Response {
  if (reason === "unconfigured") return createErrorResponse("Webhook not configured", 500);
  secureLogger.warn("Webhook refused", { operation, reason });
  if (reason === "too-large") return createErrorResponse("Payload too large", 413);
  return createErrorResponse("Invalid signature", 401);
}
```

Another HMAC provider is one more function of the same shape: read its secret, build **its** base
string, `check()`. Read the provider's page for the base string; signing the body alone is right for
GitHub and wrong for Slack.

### What a table keeps of an error

An error message can quote a row, an address or a token. The tables below store its label only; the
full error is in the function log, under the same `eventId`. There `secureLogger` masks JWTs, Supabase
keys and e-mail addresses (the first letter and the domain stay), and the values under a sensitive key
name. Anything else is logged in clear: never put a token or a row's content in an error a handler
throws. A database error logged whole can still quote the row, in its `details`.

```typescript
// _shared/utils/failure-label.ts

/** The `code` of an error, else its `name`. Never its message. */
export function failureLabel(error: unknown): string {
  if (typeof error !== "object" || error === null) return "unknown";
  const { code, name } = error as { code?: unknown; name?: unknown };
  if (typeof code === "string" && code !== "") return code;
  return typeof name === "string" && name !== "" ? name : "unknown";
}
```

## Claim flow

For a provider whose documented retries outlast the lease. The state of an event lives in one row:

| Delivery finds | Answer | Then |
| --- | --- | --- |
| nothing, a failed run, or a run older than the lease | runs the handler | 200, or 500 and the provider retries |
| a finished event | 200 | nothing |
| a run in progress | 503 | the provider retries; a 200 here loses the event if that run fails |
| a database error | 500 | the provider retries; an error is never "not seen" |

### Table and functions

A project may already hold a `webhook_events` or a `webhook_retry_queue` with another shape: earlier
versions of this page used the same names. Look before creating, and migrate or rename the old one;
`IF NOT EXISTS` would keep it silently, and the functions below would fail on its columns.

```sql
-- To create via /database:migration (never manual SQL).
CREATE TABLE public.webhook_events (
  provider TEXT NOT NULL,
  id TEXT NOT NULL,
  type TEXT NOT NULL,
  status TEXT NOT NULL CHECK (status IN ('processing', 'done', 'failed')),
  claim_token UUID NOT NULL,
  claimed_at TIMESTAMPTZ NOT NULL,
  processed_at TIMESTAMPTZ,
  last_error TEXT,
  PRIMARY KEY (provider, id)
);

-- Server-side only: RLS on with zero policies, and grants to service_role alone. Bypassing RLS
-- is not a table privilege, and new tables no longer get any by default.
ALTER TABLE public.webhook_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.webhook_events FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.webhook_events TO service_role;

-- One statement decides who runs the handler. The lease must exceed the longest run an edge
-- function can have (400 s on a paid plan).
CREATE FUNCTION public.claim_webhook_event(
  p_provider TEXT,
  p_id TEXT,
  p_type TEXT,
  p_lease INTERVAL DEFAULT '10 minutes'
) RETURNS TABLE (outcome TEXT, token UUID)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
DECLARE
  v_token UUID;
  v_status TEXT;
BEGIN
  INSERT INTO public.webhook_events AS e (provider, id, type, status, claim_token, claimed_at)
  VALUES (p_provider, p_id, p_type, 'processing', gen_random_uuid(), now())
  ON CONFLICT (provider, id) DO UPDATE
    SET status = 'processing',
        claim_token = excluded.claim_token,
        claimed_at = excluded.claimed_at
    WHERE e.status = 'failed'
       OR (e.status = 'processing' AND e.claimed_at < now() - p_lease)
  RETURNING e.claim_token INTO v_token;

  IF v_token IS NOT NULL THEN
    RETURN QUERY SELECT 'claimed'::TEXT, v_token;
    RETURN;
  END IF;

  SELECT e.status INTO v_status
  FROM public.webhook_events AS e
  WHERE e.provider = p_provider AND e.id = p_id;
  RETURN QUERY
    SELECT CASE WHEN v_status = 'done' THEN 'done' ELSE 'processing' END::TEXT, NULL::UUID;
END;
$$;

-- False: this run lost its claim (lease expired, another run took over).
CREATE FUNCTION public.finish_webhook_event(
  p_provider TEXT,
  p_id TEXT,
  p_token UUID,
  p_error TEXT DEFAULT NULL
) RETURNS BOOLEAN
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = ''
AS $$
BEGIN
  UPDATE public.webhook_events
  SET status = CASE WHEN p_error IS NULL THEN 'done' ELSE 'failed' END,
      processed_at = CASE WHEN p_error IS NULL THEN now() END,
      last_error = p_error
  WHERE provider = p_provider
    AND id = p_id
    AND claim_token = p_token
    AND status = 'processing';
  RETURN FOUND;
END;
$$;

-- A function in `public` is callable by everyone through the API until this runs.
REVOKE EXECUTE ON FUNCTION public.claim_webhook_event(TEXT, TEXT, TEXT, INTERVAL)
  FROM PUBLIC, anon, authenticated;
REVOKE EXECUTE ON FUNCTION public.finish_webhook_event(TEXT, TEXT, UUID, TEXT)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_webhook_event(TEXT, TEXT, TEXT, INTERVAL) TO service_role;
GRANT EXECUTE ON FUNCTION public.finish_webhook_event(TEXT, TEXT, UUID, TEXT) TO service_role;
```

`upsert()` cannot express that conditional update, and an insert followed by a check lets a failed
run look finished: keep the SQL function.

### `handleOnce`

```typescript
// _shared/utils/webhook-events.ts
import type { SupabaseClient } from "supabase";
import { failureLabel } from "./failure-label.ts";
import { createErrorResponse, createJsonResponse } from "./http.ts";
import { secureLogger } from "./secure-logger.ts";

export interface WebhookEvent {
  provider: string;
  id: string;
  type: string;
  payload: unknown;
}

export type EventHandler = (supabase: SupabaseClient, event: WebhookEvent) => Promise<void>;

type Claim =
  | { outcome: "claimed"; token: string }
  | { outcome: "done" }
  | { outcome: "processing" };

async function claim(supabase: SupabaseClient, event: WebhookEvent): Promise<Claim> {
  const { data, error } = await supabase.rpc("claim_webhook_event", {
    p_provider: event.provider,
    p_id: event.id,
    p_type: event.type,
  });
  if (error) throw new Error(`claim_webhook_event failed: ${error.message}`);
  const row = data?.[0];
  if (!row) throw new Error("claim_webhook_event returned no row");
  return row;
}

async function finish(
  supabase: SupabaseClient,
  event: WebhookEvent,
  token: string,
  failure: string | null,
): Promise<void> {
  const { data, error } = await supabase.rpc("finish_webhook_event", {
    p_provider: event.provider,
    p_id: event.id,
    p_token: token,
    p_error: failure,
  });
  if (error) throw new Error(`finish_webhook_event failed: ${error.message}`);
  if (data !== true) throw new Error("the claim was lost to another run");
}

/**
 * Runs `handle` once per event while its claim holds, and answers what the provider must do.
 * A claim that cannot be released stays `processing`, claimable again after the lease. A run that
 * is handled but not recorded answers 500: the retry runs it again, hence idempotent handlers.
 */
export async function handleOnce(
  supabase: SupabaseClient,
  event: WebhookEvent,
  handle: EventHandler,
): Promise<Response> {
  const context = { operation: "webhook", provider: event.provider, eventId: event.id };
  let token: string | null = null;
  try {
    const result = await claim(supabase, event);
    if (result.outcome === "done") {
      return createJsonResponse({ received: true, duplicate: true }, 200);
    }
    if (result.outcome === "processing") {
      return createErrorResponse("Event already being processed", 503);
    }
    token = result.token;
    await handle(supabase, event);
  } catch (error) {
    secureLogger.error("Webhook event failed", { ...context, error });
    if (token) {
      await finish(supabase, event, token, failureLabel(error)).catch((releaseError) =>
        secureLogger.error("Webhook claim not released", { ...context, error: releaseError })
      );
    }
    return createErrorResponse("Internal error", 500);
  }

  try {
    await finish(supabase, event, token, null);
  } catch (error) {
    secureLogger.error("Webhook event not marked done", { ...context, error });
    return createErrorResponse("Internal error", 500);
  }
  return createJsonResponse({ received: true }, 200);
}
```

### Handler, generic provider

> Only for a provider whose **documented** retries outlast the lease. Otherwise use the
> queue: a failure here answers 500, and an event nobody sends again is lost.

```typescript
// example-webhook/handler.ts
import { createClient } from "supabase";
import { createErrorResponse } from "../_shared/utils/http.ts";
import {
  readBody,
  signatureFailure,
  verifyProviderSignature,
} from "../_shared/utils/provider-webhook-auth.ts";
import { secureLogger } from "../_shared/utils/secure-logger.ts";
import { handleOnce } from "../_shared/utils/webhook-events.ts";
import { handleEvent } from "./handle-event.ts";

const MAX_BODY_BYTES = 1_000_000;

export async function handler(req: Request): Promise<Response> {
  if (req.method !== "POST") return createErrorResponse("Method not allowed", 405);

  const signature = await verifyProviderSignature(req);
  if (!signature.ok) return signatureFailure(signature.reason, "example-webhook");

  const rawBody = await readBody(req, MAX_BODY_BYTES);
  if (rawBody === null) return signatureFailure("too-large", "example-webhook");
  const body = parseJson(rawBody);
  if (typeof body?.id !== "string" || body.id === "") {
    secureLogger.warn("Webhook without an event id", { operation: "example-webhook" });
    return createErrorResponse("Missing event id", 400);
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
  const type = typeof body.type === "string" ? body.type : "unknown";
  return await handleOnce(
    supabase,
    { provider: "example", id: body.id, type, payload: body },
    handleEvent,
  );
}

function parseJson(text: string): { id?: unknown; type?: unknown } | null {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}
```

```typescript
// example-webhook/index.ts
import { handler } from "./handler.ts";

Deno.serve(handler);
```

```typescript
// example-webhook/handle-event.ts
import type { SupabaseClient } from "supabase";
import { secureLogger } from "../_shared/utils/secure-logger.ts";
import type { WebhookEvent } from "../_shared/utils/webhook-events.ts";

/** Idempotent: the same event can arrive twice. Throws when the work is not done. */
export async function handleEvent(supabase: SupabaseClient, event: WebhookEvent): Promise<void> {
  switch (event.type) {
    case "contact.updated": {
      const contact = (event.payload as { data?: { id?: unknown } } | null)?.data;
      if (typeof contact?.id !== "string" || contact.id === "") {
        throw new Error("contact.updated without a contact id");
      }
      const { error } = await supabase
        .from("contacts")
        .upsert({ external_id: contact.id, data: contact }, { onConflict: "external_id" });
      // The code, not the message: a database message can quote a value of the row.
      if (error) throw new Error(`contact upsert failed: ${error.code}`);
      return;
    }
    default:
      secureLogger.warn("Unhandled event type", { operation: "webhook", type: event.type });
  }
}
```

`contacts.external_id` needs a unique constraint, the upsert fails without one. `data.id` stands
for wherever your provider puts the id of the object.

supabase-js returns its errors, it does not throw them: a handler that ignores `error` reports a
failed write as done.

### Handler, Stripe

> `constructEvent` (synchronous) throws in Deno: it reaches for Node's crypto
> (`SubtleCryptoProvider cannot be used in a synchronous context`). Always the async variant
> with an explicit Web Crypto provider.

```typescript
// stripe-webhook/handler.ts
import { createClient } from "supabase";
import Stripe from "npm:stripe@22";
import { createErrorResponse } from "../_shared/utils/http.ts";
import { readBody, signatureFailure } from "../_shared/utils/provider-webhook-auth.ts";
import { secureLogger } from "../_shared/utils/secure-logger.ts";
import { handleOnce } from "../_shared/utils/webhook-events.ts";
import { handleEvent } from "./handle-event.ts";

const MAX_BODY_BYTES = 1_000_000;
const cryptoProvider = Stripe.createSubtleCryptoProvider();

export async function handler(req: Request): Promise<Response> {
  if (req.method !== "POST") return createErrorResponse("Method not allowed", 405);

  const apiKey = Deno.env.get("STRIPE_SECRET_KEY");
  const secret = Deno.env.get("STRIPE_WEBHOOK_SECRET");
  if (!apiKey || !secret) {
    secureLogger.error("Stripe webhook is not configured, every request is refused", {
      operation: "stripe-webhook",
    });
    return signatureFailure("unconfigured", "stripe-webhook");
  }
  const header = req.headers.get("stripe-signature");
  if (!header) return signatureFailure("missing", "stripe-webhook");

  const rawBody = await readBody(req, MAX_BODY_BYTES);
  if (rawBody === null) return signatureFailure("too-large", "stripe-webhook");
  let event: Stripe.Event;
  try {
    event = await new Stripe(apiKey).webhooks.constructEventAsync(
      rawBody,
      header,
      secret,
      undefined,
      cryptoProvider,
    );
  } catch {
    return signatureFailure("invalid", "stripe-webhook");
  }
  if (!event.id) {
    secureLogger.warn("Webhook without an event id", { operation: "stripe-webhook" });
    return createErrorResponse("Missing event id", 400);
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
  return await handleOnce(
    supabase,
    { provider: "stripe", id: event.id, type: event.type, payload: event.data.object },
    handleEvent,
  );
}
```

`constructEventAsync` already refuses a signature older than 5 minutes, and each retry is signed
again. Never add a check on `event.created`: a retry can come three days after the event was
created, and Stripe says not to use that date to detect duplicates or order events.

## Queue-first flow

For GitHub, Slack, and any provider that stops retrying before the lease. The handler verifies,
stores the event, answers 200. Only the drain runs `handleEvent`.

**The drain cron is part of the webhook, not an option**: without it, events are acknowledged and
never handled. Ship both in the same change.

### Table and claim

```sql
-- To create via /database:migration.
CREATE TABLE public.webhook_retry_queue (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  provider TEXT NOT NULL,
  event_id TEXT NOT NULL,
  event_type TEXT NOT NULL,
  payload JSONB NOT NULL,
  attempts INT NOT NULL DEFAULT 0,
  max_attempts INT NOT NULL DEFAULT 5,
  next_retry_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  last_error TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  processed_at TIMESTAMPTZ,
  failed_at TIMESTAMPTZ,
  UNIQUE (provider, event_id)
);

CREATE INDEX idx_webhook_retry_queue_due ON public.webhook_retry_queue (next_retry_at)
  WHERE processed_at IS NULL AND failed_at IS NULL;

-- `payload` holds the provider's event verbatim: names, emails, amounts. Service role only.
ALTER TABLE public.webhook_retry_queue ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.webhook_retry_queue FROM anon, authenticated;
GRANT SELECT, INSERT, UPDATE ON public.webhook_retry_queue TO service_role;

-- Takes up to p_limit due rows and counts an attempt for each at once, run or not. The drain
-- asks for one row and settles it before the next: a drain that dies spends that row's attempt
-- only, and the row comes back after the lease.
CREATE FUNCTION public.claim_webhook_retries(
  p_limit INT DEFAULT 10,
  p_lease INTERVAL DEFAULT '10 minutes'
) RETURNS SETOF public.webhook_retry_queue
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$
  WITH due AS MATERIALIZED (
    SELECT q.id
    FROM public.webhook_retry_queue AS q
    WHERE q.processed_at IS NULL
      AND q.failed_at IS NULL
      AND q.attempts < q.max_attempts
      AND q.next_retry_at <= now()
    ORDER BY q.next_retry_at
    LIMIT p_limit
    FOR UPDATE SKIP LOCKED
  )
  UPDATE public.webhook_retry_queue AS q
  SET attempts = q.attempts + 1,
      next_retry_at = now() + p_lease
  FROM due
  WHERE q.id = due.id
  RETURNING q.*;
$$;

REVOKE EXECUTE ON FUNCTION public.claim_webhook_retries(INT, INTERVAL)
  FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.claim_webhook_retries(INT, INTERVAL) TO service_role;
```

### Enqueue

```typescript
// _shared/utils/webhook-queue.ts
import type { SupabaseClient } from "supabase";
import { createErrorResponse, createJsonResponse } from "./http.ts";
import { secureLogger } from "./secure-logger.ts";
import type { WebhookEvent } from "./webhook-events.ts";

/** Stores the event once. 200 only when it is stored: a redelivery is ignored, not an error. */
export async function enqueueEvent(
  supabase: SupabaseClient,
  event: WebhookEvent,
): Promise<Response> {
  const { error } = await supabase.from("webhook_retry_queue").upsert(
    {
      provider: event.provider,
      event_id: event.id,
      event_type: event.type,
      payload: event.payload,
    },
    { onConflict: "provider,event_id", ignoreDuplicates: true },
  );
  if (error) {
    secureLogger.error("Webhook event not queued", {
      operation: "webhook",
      provider: event.provider,
      eventId: event.id,
      error,
    });
    return createErrorResponse("Internal error", 500);
  }
  return createJsonResponse({ received: true }, 200);
}
```

### Handler, GitHub

```typescript
// github-webhook/handler.ts
import { createClient } from "supabase";
import { createErrorResponse } from "../_shared/utils/http.ts";
import { signatureFailure, verifyGithubSignature } from "../_shared/utils/provider-webhook-auth.ts";
import { secureLogger } from "../_shared/utils/secure-logger.ts";
import { enqueueEvent } from "../_shared/utils/webhook-queue.ts";

const MAX_BODY_BYTES = 26_214_400; // GitHub's 25 MB cap ("Signature first")

export async function handler(req: Request): Promise<Response> {
  if (req.method !== "POST") return createErrorResponse("Method not allowed", 405);

  const signed = await verifyGithubSignature(req, MAX_BODY_BYTES);
  if (!signed.ok) return signatureFailure(signed.reason, "github-webhook");

  const id = req.headers.get("x-github-delivery");
  const payload = parseJson(signed.rawBody);
  if (!id || payload === null) {
    secureLogger.warn("Webhook without an id or a JSON body", { operation: "github-webhook" });
    return createErrorResponse("Invalid payload", 400);
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
  const type = req.headers.get("x-github-event") ?? "unknown";
  return await enqueueEvent(supabase, { provider: "github", id, type, payload });
}

function parseJson(text: string): unknown {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}
```

### Handler, Slack

Slack checks the URL once with a signed `url_verification` request, which has no event id: answer
its challenge before looking for one.

```typescript
// slack-webhook/handler.ts
import { createClient } from "supabase";
import { createErrorResponse, createJsonResponse } from "../_shared/utils/http.ts";
import { signatureFailure, verifySlackSignature } from "../_shared/utils/provider-webhook-auth.ts";
import { secureLogger } from "../_shared/utils/secure-logger.ts";
import { enqueueEvent } from "../_shared/utils/webhook-queue.ts";

const MAX_BODY_BYTES = 1_000_000;

interface SlackEnvelope {
  type?: string;
  challenge?: string;
  event_id?: string;
  event?: { type?: string };
}

export async function handler(req: Request): Promise<Response> {
  if (req.method !== "POST") return createErrorResponse("Method not allowed", 405);

  const signed = await verifySlackSignature(req, MAX_BODY_BYTES);
  if (!signed.ok) return signatureFailure(signed.reason, "slack-webhook");

  const payload = parseEnvelope(signed.rawBody);
  if (payload?.type === "url_verification") {
    return createJsonResponse({ challenge: payload.challenge }, 200);
  }
  if (!payload?.event_id) {
    secureLogger.warn("Webhook without an id or a JSON body", { operation: "slack-webhook" });
    return createErrorResponse("Invalid payload", 400);
  }

  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
  return await enqueueEvent(supabase, {
    provider: "slack",
    id: payload.event_id,
    type: payload.event?.type ?? "unknown",
    payload,
  });
}

function parseEnvelope(text: string): SlackEnvelope | null {
  try {
    return JSON.parse(text) as SlackEnvelope;
  } catch {
    return null;
  }
}
```

### Drain

Called by `pg_cron` every minute (`edge-function-cron.md`), service role only, `verify_jwt = true`.
It claims one row, runs and settles it, then claims the next, at most `MAX_ROWS_PER_RUN` per
call: a claim counts an attempt, so never claim a row before it can run.

A call the handler refuses is logged as an error. A call with a missing, malformed or wrongly signed
token never gets there: the gateway refuses it first (`verify_jwt = true`) and the function logs
nothing, so it shows only in `net._http_response`. Either way the cron run that made it still reads
"succeeded" (`edge-function-cron.md`, "Monitoring"), and until somebody looks, every event waits.

```typescript
// process-webhook-queue/handler.ts
import { createClient, type SupabaseClient } from "supabase";
import { authenticateServiceRole } from "../_shared/utils/auth-helpers.ts";
import { failureLabel } from "../_shared/utils/failure-label.ts";
import { createErrorResponse, createJsonResponse } from "../_shared/utils/http.ts";
import { secureLogger } from "../_shared/utils/secure-logger.ts";
import { handleEvent } from "./handle-event.ts";

interface QueueRow {
  id: string;
  provider: string;
  event_id: string;
  event_type: string;
  payload: unknown;
  attempts: number;
  max_attempts: number;
}

const BACKOFF_MINUTES = [1, 5, 30, 120, 720];
const MAX_ROWS_PER_RUN = 10;

export async function handler(req: Request): Promise<Response> {
  if (!authenticateServiceRole(req).authorized) {
    secureLogger.error("Webhook queue drain refused", { operation: "webhook-queue" });
    return createErrorResponse("Service role required", 401);
  }
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );

  let claimed = 0;
  let processed = 0;
  while (claimed < MAX_ROWS_PER_RUN) {
    const { data, error } = await supabase.rpc("claim_webhook_retries", { p_limit: 1 });
    if (error) {
      secureLogger.error("Webhook queue not read", { operation: "webhook-queue", error });
      return createErrorResponse("Internal error", 500);
    }
    const row = (data as QueueRow[] | null)?.[0];
    if (!row) break;
    claimed++;
    if (await runRow(supabase, row)) processed++;
  }
  return createJsonResponse({ claimed, processed }, 200);
}

async function runRow(supabase: SupabaseClient, row: QueueRow): Promise<boolean> {
  const now = Date.now();
  try {
    await handleEvent(supabase, {
      provider: row.provider,
      id: row.event_id,
      type: row.event_type,
      payload: row.payload,
    });
  } catch (error) {
    const exhausted = row.attempts >= row.max_attempts;
    const minutes = BACKOFF_MINUTES[Math.min(row.attempts, BACKOFF_MINUTES.length) - 1];
    secureLogger.error("Queued webhook event failed", {
      operation: "webhook-queue",
      eventId: row.event_id,
      attempts: row.attempts,
      exhausted,
      error,
    });
    await settle(supabase, row, {
      last_error: failureLabel(error),
      ...(exhausted
        ? { failed_at: new Date(now).toISOString() }
        : { next_retry_at: new Date(now + minutes * 60_000).toISOString() }),
    });
    return false;
  }
  return await settle(supabase, row, { processed_at: new Date().toISOString() });
}

/** Matches the claimed attempt: a run that outlived its lease cannot overwrite the next one. */
async function settle(
  supabase: SupabaseClient,
  row: QueueRow,
  patch: Record<string, string>,
): Promise<boolean> {
  const { data, error } = await supabase
    .from("webhook_retry_queue")
    .update(patch)
    .eq("id", row.id)
    .eq("attempts", row.attempts)
    .select("id");
  if (!error && data.length > 0) return true;
  secureLogger.error("Webhook queue row not updated", {
    operation: "webhook-queue",
    eventId: row.event_id,
    error: error ?? "claimed by another run",
  });
  return false;
}
```

### Events set aside

A row that used its attempts is never drained again. A redelivery of the same event is ignored, so
fixing the handler is not enough: requeue the row. `last_error` is a label, often just `Error`: look
its `event_id` up in the function log to know what happened.

```sql
-- What needs a human: given up, or died during its last attempt.
SELECT provider, event_id, attempts, last_error, failed_at
FROM public.webhook_retry_queue
WHERE processed_at IS NULL
  AND (failed_at IS NOT NULL OR (attempts >= max_attempts AND next_retry_at < now()));

-- Requeue one, after the fix.
UPDATE public.webhook_retry_queue
SET attempts = 0, failed_at = NULL, next_retry_at = now()
WHERE provider = 'github' AND event_id = '<delivery id>';
```

Keep processed rows as long as the provider, or a person, can send an event again: they are what
makes a redelivery a no-op. Purge older ones, payloads hold personal data: `edge-function-cron.md`,
"Retention", also covers `webhook_events`.

## Secrets and deployment

```bash
supabase secrets set PROVIDER_WEBHOOK_SECRET=...
supabase secrets set GITHUB_WEBHOOK_SECRET=...
supabase secrets set SLACK_SIGNING_SECRET=...
supabase secrets set STRIPE_SECRET_KEY=sk_... STRIPE_WEBHOOK_SECRET=whsec_...
```

Providers send no Supabase JWT, so the gateway must not require one. Declare it in `config.toml`:
the setting then survives a redeploy instead of living in whoever's shell ran the last command.

```toml
# supabase/config.toml
[functions.example-webhook]
verify_jwt = false

[functions.process-webhook-queue]
verify_jwt = true
```

```bash
supabase functions deploy example-webhook --no-verify-jwt
```

> Deploy **one function at a time**. A bulk deploy has been known to reset per-function flags and
> orphan `config.toml` entries; verify in the dashboard after deploying, and re-check whenever
> the CLI is upgraded.

## Checklist

- [ ] The flow matches how long the provider retries ("Which flow")
- [ ] Signature verified first, on the raw body, in constant time
- [ ] The secret is set **before** the webhook is registered; unset, the function answers 500
- [ ] Claim flow: `handleOnce`, 503 while a run is in progress, 500 on any failure
- [ ] Queue-first flow: the drain function **and** its cron ship in the same change
- [ ] `handleEvent` is idempotent, checks every supabase-js `error`, throws when the work is not done
- [ ] Tables: RLS on, grants to `service_role` only; functions: EXECUTE revoked, then granted
- [ ] Logs via `secureLogger` with `operation`, errors in flat shape
- [ ] Every body read with `readBody`, under a limit; tables store `failureLabel(error)` only
- [ ] The receiving function: `verify_jwt = false` in `config.toml` **and** deployed with
      `--no-verify-jwt`. The drain (`process-webhook-queue`) is the exception: `verify_jwt = true`
- [ ] The three tables have their purge job
- [ ] Deployed alone, then verified in the dashboard
