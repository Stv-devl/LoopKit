# Edge Function Tests

> Note: `example-*` names are placeholders, use this repo's names when applying. What must
> not change: `deno test` is the runner, the error shape is flat, and business logic in a
> function is covered like any other business logic (`05-testing.md`).

> See `edge-function.md` for the main pattern (helpers, plain/Hono styles).

**Native Deno** runner (`deno test`). Two levels:

1. **Unit** (default) — test the exported pure logic (helpers, mappers,
   Zod schemas) without network or Supabase.
2. **App** — for a Hono function, exercise the routes via `app.request(path, init)`.

Assertions from `jsr:@std/assert` (+ `jsr:@std/testing/bdd` for
`describe`/`it`, `jsr:@std/testing/mock` for `stub`).

> **Actual error shape**: `{ "error": "message" }` (string, flat). The
> assertions test `body.error` directly — never `body.error.code` nor
> `body.error.requestId`.

---

## Structure

Tests are colocated or grouped in a `tests/` folder per function:

```
supabase/functions/
├── _shared/tests/shared.test.ts          # the infra helpers
├── example-api/tests/handlers.test.ts    # grouped
├── example-batch/tests/orchestrator.test.ts
└── example-worker/prompts/greeting.test.ts   # colocated
```

---

## Unit — pure logic (the default)

We test a helper exported from the function; if the logic is not exported, we
pin its contract locally rather than reaching into the handler.

```typescript
import { assertEquals } from "jsr:@std/assert";
import { describe, it } from "jsr:@std/testing/bdd";
import { resolveAssignment } from "../orchestrator.ts";

describe("resolveAssignment", () => {
  it("falls back when the LLM omitted the item", () => {
    const r = resolveAssignment(undefined, new Set(["dest-A"]), "fallback-id");
    assertEquals(r.folder_id, "fallback-id");
    assertEquals(r.confidence, 0);
  });

  it("keeps a valid high-confidence pick", () => {
    const r = resolveAssignment(
      { item_id: "l1", folder_id: "dest-A", confidence: 80, reason: "x" },
      new Set(["dest-A"]),
      "fallback-id",
    );
    assertEquals(r.folder_id, "dest-A");
  });
});
```

---

## Unit — Zod schema

```typescript
import { assertEquals } from "jsr:@std/assert";
import { jobRunnerRequestSchema } from "../schema.ts";

Deno.test("jobRunnerRequestSchema rejects a missing job", () => {
  const result = jobRunnerRequestSchema.safeParse({ bad: "data" });
  assertEquals(result.success, false);
});

Deno.test("jobRunnerRequestSchema accepts valid input", () => {
  const result = jobRunnerRequestSchema.safeParse({ job: "sync" });
  assertEquals(result.success, true);
});
```

---

## App Hono — `app.request()`

For a Hono function (`example-api`, `edge-function.md` Style B). Import the `app`
and send it simulated requests. Set the env before the import if the function
reads it at load time.

```typescript
// example-api/tests/handlers.test.ts
import { assertEquals } from "jsr:@std/assert";

Deno.env.set("SUPABASE_URL", "http://localhost:54321");
Deno.env.set("SUPABASE_ANON_KEY", "test-anon-key");
Deno.env.set("SUPABASE_SERVICE_ROLE_KEY", "service-role-key");

const { app } = await import("../app.ts");

function postJob(body: unknown, headers: Record<string, string> = {}): Promise<Response> {
  return Promise.resolve(app.request("/example-api", {
    method: "POST",
    headers: { "Content-Type": "application/json", ...headers },
    body: JSON.stringify(body),
  }));
}

Deno.test("GET /example-api/health returns ok", async () => {
  const res = await app.request("/example-api/health");
  assertEquals(res.status, 200);
  await res.body?.cancel();
});

// An invalid body on purpose: 401 proves the caller is refused before validation.
Deno.test("POST /example-api without service role returns 401", async () => {
  const res = await postJob({ bad: "data" });
  assertEquals(res.status, 401);
  assertEquals(typeof (await res.json()).error, "string"); // flat shape, no .code
});

Deno.test("POST /example-api with invalid body returns 400", async () => {
  const res = await postJob({ bad: "data" }, { Authorization: "Bearer service-role-key" });
  assertEquals(res.status, 400);
  assertEquals(typeof (await res.json()).error, "string");
});

Deno.test("POST /example-api with a valid body returns 202", async () => {
  const res = await postJob({ job: "sync" }, { Authorization: "Bearer service-role-key" });
  assertEquals(res.status, 202);
  await res.body?.cancel();
});

Deno.test("GET /example-api/nonexistent returns 404", async () => {
  const res = await app.request("/example-api/nonexistent");
  assertEquals(res.status, 404);
  assertEquals(typeof (await res.json()).error, "string");
});
```

> The `basePath('/example-api')` is part of the path: `app.request("/example-api/...")`.
> The root route is `GET /example-api`, without a trailing slash: Hono answers 404 to the other one.

---

## Routes behind a user JWT

`AuthService.authenticateRequest` calls Supabase: a made-up token is refused, so a test that expects
200 must **stub** it. Leave it real in the 401 case, which needs no network without a header.

These cases need **your project's own routes**; `GET /items` stands for one of them.

```typescript
// example-api/tests/items.test.ts
import { assertEquals, assertExists } from "jsr:@std/assert";
import { stub } from "jsr:@std/testing/mock";
import type { User } from "supabase";
import { AuthService } from "../../_shared/services/auth.service.ts";

const { app } = await import("../app.ts");

const user = { id: "user-1" } as User;

function signedIn(): Disposable {
  return stub(AuthService, "authenticateRequest", () =>
    Promise.resolve({ success: true as const, user, userId: user.id }));
}

function postItem(body: unknown): Promise<Response> {
  return Promise.resolve(app.request("/example-api/items", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  }));
}

Deno.test("GET /items returns the items of the signed-in user", async () => {
  using _auth = signedIn();
  const res = await app.request("/example-api/items");
  assertEquals(res.status, 200);
  assertEquals(Array.isArray((await res.json()).items), true);
});

Deno.test("POST /items creates an item", async () => {
  using _auth = signedIn();
  const res = await postItem({ name: "Test Item" });
  assertEquals(res.status, 201);
  assertExists((await res.json()).id);
});

Deno.test("POST /items with an invalid body returns 400", async () => {
  using _auth = signedIn();
  const res = await postItem({ invalid: "data" });
  assertEquals(res.status, 400);
  assertEquals(typeof (await res.json()).error, "string");
});

Deno.test("POST /items without auth returns 401, even with an invalid body", async () => {
  const res = await postItem({ invalid: "data" });
  assertEquals(res.status, 401);
  assertEquals(typeof (await res.json()).error, "string");
});
```

`using` restores the stub at the end of the test, failure included.

---

## Rate limiting

Rate limiting is **not** a global `app.use()`: a handler calls `checkRateLimit` itself
(`edge-function-middlewares.md`), which returns a **429** with `X-RateLimit-*` + `Retry-After`. Test
it only on a route that calls it. Send more requests than the quota and assert the 429 **exists**
before reading it: an assertion under an `if` passes when the limiter is gone.

```typescript
// Same file: `app`, `signedIn` and the imports above.
Deno.test("GET /limited returns 429 with its headers past the quota", async () => {
  using _auth = signedIn();
  const responses: Response[] = [];
  for (let i = 0; i < 25; i++) responses.push(await app.request("/example-api/limited"));

  const refused = responses.find((r) => r.status === 429);
  assertExists(refused, "no 429 after 25 requests");
  assertExists(refused.headers.get("X-RateLimit-Limit"));
  assertExists(refused.headers.get("Retry-After"));
  await Promise.all(responses.map((r) => r.body?.cancel()));
});
```

> Quotas live in `RATE_LIMITS[endpoint]` (`_shared/config/rate-limits.ts`): keep the number of
> requests above the one under test. Without a Supabase client, `checkRateLimit` counts in memory.

---

## Stubbing an existing module (`jsr:@std/testing/mock`)

When a handler calls a real module (e.g. `llm.ts`, a service), we `stub` it
instead of touching the network. `stub` replaces a method of an **object**: on a module namespace
(`import * as llm`) it throws `Cannot stub: non-configurable instance method`. Export an object
(`export const llm = { callJson }`) or a class like `AuthService`, and call through it.

```typescript
import { assertEquals } from "jsr:@std/assert";
import { stub } from "jsr:@std/testing/mock";
import { llm } from "../llm.ts";

Deno.test("handler uses LLM output", async () => {
  using _llm = stub(llm, "callJson", () => Promise.resolve({ messages: ["accroche A"] }));
  const out = await buildOpportunity(/* … */);
  assertEquals(out.messages.length, 1);
});
```

---

## Webhook — assertions on the flat shape

A webhook exports `handler(req)` (`edge-function-webhooks.md`): call it directly.

```typescript
// example-webhook/tests/handler.test.ts
import { assertEquals } from "jsr:@std/assert";
import { handler } from "../handler.ts";

function delivery(): Request {
  return new Request("http://localhost/example-webhook", { method: "POST", body: "{}" });
}

Deno.test("webhook without signature returns 401", async () => {
  Deno.env.set("PROVIDER_WEBHOOK_SECRET", "test-secret");
  const res = await handler(delivery());
  assertEquals(res.status, 401);
  assertEquals(typeof (await res.json()).error, "string"); // flat, no .code
});

Deno.test("webhook refuses every request while its secret is unset", async () => {
  Deno.env.delete("PROVIDER_WEBHOOK_SECRET");
  const res = await handler(delivery());
  assertEquals(res.status, 500);
  await res.body?.cancel();
});
```

---

## Commands

> Note: the task names below are placeholders, use this repo's real ones (`deno task` with
> no argument lists them). A gate cannot call a task that does not exist.

Declare one task per function in `supabase/functions/deno.json`, so a gate has a
name to call rather than a path to guess:

```jsonc
// supabase/functions/deno.json
{
  "tasks": {
    "test": "deno test --allow-env --allow-net",
    "test:shared": "deno test --allow-env --allow-net _shared/tests/",
    "test:example-api": "deno test --allow-env --allow-net example-api/tests/"
  }
}
```

```bash
# From supabase/functions
deno task test:example-api

# A specific file
deno test --allow-env --allow-net example-batch/tests/orchestrator.test.ts

# Everything
deno task test
```

> A test that only runs when a key is present (an integration block gated on
> `OPENAI_API_KEY`, say) is **skipped silently** without it. A green run proves
> nothing about the blocks that never executed — log which ones were skipped.

---

## Available assertions (`jsr:@std/assert`)

```typescript
import {
  assertEquals, assertNotEquals, assertExists, assertStrictEquals,
  assertThrows, assertRejects, assertMatch, assertArrayIncludes,
} from "jsr:@std/assert";
```
