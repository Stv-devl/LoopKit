# Proof: supabase-webhook-security
Token profile: critical
Run: 2026-12-22, one-off, not wired in CI (plan, open question 4).

## How
The TypeScript and SQL blocks are extracted from the skills **as written** (by their `// path.ts` first line) next to
the shipped `functions/_shared`. The harness adds only what a project would supply: business handlers, an `items` router,
a rate-limited route, a mail sender.

- Real `postgres:17`, two databases: `proof_new` without any default grant, `proof_old` with the old ones
  (`ALL` on tables and functions to anon, authenticated, service_role). Roles: anon, authenticated, service_role (BYPASSRLS).
- Real PostgREST v12.2.8 on `proof_new`; supabase-js 2.121.0 reaches it through a small gateway that can answer 500 on demand.
  So the RPC argument names and result shapes are the real ones, not a stub's.
- Deno 2.3.7, stripe 22.6.2, hono 4.13.28, zod 4.6.7. Containers removed after the run.
- Harness: session scratchpad, not kept in the repository.

## Defects the proof found, fixed in the skills
| Found by | Defect | Fix |
| --- | --- | --- |
| V3 | `webhook-events.ts` did not compile (`Claim` union not narrowed: TS2339, TS2345) | one union member per outcome |
| V5 | Stripe event without an id answered 500, not 400 | explicit check, logged; the GitHub and Slack 400 are logged too |
| stub example | `stub(llm, …)` on a module namespace throws `Cannot stub: non-configurable instance method` | the example stubs an exported object, the text says why |
| reading | `cron_locks` deletes unchecked (contract 6) | both checked and logged |
| reading | `//` comments inside functions, refused by the comment hook in a project that copies them | moved to JSDoc |

## Results
| Case | Result |
| --- | --- |
| V1 claim states, 20 concurrent claims on a new, failed and expired row | ok on both databases |
| V2 queue: one row per event, no shared row, limit, lease, late drain, listing and requeue queries as written | ok on both databases |
| V2b roles: 10 statements refused with 42501 to anon and authenticated, accepted for service_role; `notifications` = SELECT, UPDATE, DELETE for authenticated, nothing for anon | ok on both databases |
| V3 `deno check` on every changed snippet that names its file | ok |
| V4 edge test examples against the pattern's `app.ts` and `schema.ts` | 5 + 5 passed |
| V4 red: no 429 returned | fails on `no 429 after 25 requests` |
| V4 red: auth moved after validation | fails, 400 instead of 401 |
| V5 generic and Stripe handlers, Stripe event created 5 hours earlier | 17 passed |
| V6 GitHub, Slack, drain | 7 passed |
| D1 (review round 1): a drain stuck on row A leaves row B at attempts 0; at most 10 rows per call | 2 passed; the first was red before the fix (attempts 1) |
| D2 (review round 1): two events for one contact leave one row; no contact id = 500, nothing written | 2 passed; both red before the fix |
| V7 scheduler token and the three signature helpers, GitHub's documented vector included | 4 passed |
| V8 email batch | 3 passed |
| extra: webhook test example, `stub(llm)` example, `deleteAvatar`, storage DELETE policy, cron lock | passed |

```
V1 V2 V2b    ok | 9 passed | 0 failed
V5 V6 D1 D2  ok | 29 passed | 0 failed
V7           ok | 5 passed | 0 failed
V8           ok | 5 passed | 0 failed
V4           ok | 5 passed | 0 failed   (handlers)
V4           ok | 5 passed | 0 failed   (items, 429)
webhook test ok | 2 passed | 0 failed
stub(llm)    ok | 1 passed | 0 failed
```
The V5 V6 and V8 totals include one closing step each; V1 V2 V2b and V7 include one extra each.

## Not proved
- Storage: the DELETE policy ran on a stand-in `storage.objects`, and `deleteAvatar` on a fake client; the empty list on a
  refused delete comes from the vendor's source (research), not from a run.
- `pg_cron`, `pg_net`, Vault and the gateway's `verify_jwt` were not run: they need a Supabase project.
- The Zod schema example of `edge-function-tests.md` has no `// path.ts` line, so the extraction skips it: not checked.
- `example-worker/index.ts` (unchanged) was not checked: it calls an undefined `doWork`.
