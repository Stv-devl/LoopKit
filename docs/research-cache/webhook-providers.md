---
topic: webhook-providers
checked: 2026-12-21
stability: volatile
sources:
  - https://docs.stripe.com/webhooks
  - https://raw.githubusercontent.com/stripe/stripe-node/master/src/Webhooks.ts
  - https://support.stripe.com/questions/webhooks-how-to-investigate-and-fix-timed-out
  - https://docs.slack.dev/authentication/verifying-requests-from-slack
  - https://docs.slack.dev/apis/events-api/
  - https://docs.github.com/en/webhooks/using-webhooks/validating-webhook-deliveries
  - https://docs.github.com/en/webhooks/using-webhooks/best-practices-for-using-webhooks
  - https://docs.github.com/en/webhooks/using-webhooks/handling-failed-webhook-deliveries
  - https://docs.github.com/en/webhooks/webhook-events-and-payloads
---

The Stripe docs page was served in French; Stripe statements below are translations, not English quotes.

## Stripe: retry schedule and duration, retried codes, delivery timeout, signature timestamp on retries
- Live mode: up to 3 days with exponential backoff. Test environment (sandbox): 3 attempts over a few hours. (docs/webhooks, "automatic retries")
- Disabled or deleted destination at retry time: further retries of that event are cancelled.
- Failure = not 2xx. The docs table treats 3xx (redirects are failures), 4xx, 5xx, TLS errors, connection failures and timeouts as failed deliveries; the signature section says a retry happens e.g. when the endpoint answered a non-2xx status. No status code is documented as exempt from retry. 503 is not named; it falls under 5xx (reading of the two statements, not a sentence about 503).
- Each delivery attempt, retries included, gets a new timestamp and a new signature.
- Manual resend: Dashboard up to 15 days after event creation, CLI `stripe events resend` up to 30 days. A manual resend does not cancel automatic retries.

## Stripe: does constructEventAsync check the timestamp by default; deduplication; event.created
- Yes. `stripe-node` master `src/Webhooks.ts`: `DEFAULT_TOLERANCE: 300` (seconds); `constructEvent` and `constructEventAsync` pass `tolerance ?? Webhook.DEFAULT_TOLERANCE`. The check is `if (tolerance > 0 && timestampAge > tolerance)`, so `0` or a negative value disables it. Docs: libraries default to 5 minutes; never use tolerance `0`.
- Source read on `master`, not on a tagged release.
- Dedup: log processed event IDs (`event.id`) and skip those already logged. Sometimes two distinct Event objects are generated: identify those by `data.object` id + `event.type`.
- `created`: docs say NOT to use it to order events or to know whether an event was already processed (second granularity, distinct events can share it). Order of delivery is not guaranteed.
- `t` in `Stripe-Signature` is the signing time, not the event generation time; use it only for verification.

## Stripe: 2xx before processing, asynchronous handling
- Yes: return 2xx quickly, before any complex logic that could time out (example given: answer 200 before marking an invoice paid).
- Recommended: process events through an asynchronous queue.
- Some event types expect a meaningful response (e.g. `issuing_authorization.request`, `checkout.session.completed` redirect, `invoice.created` auto-finalisation).

## Slack: signing base string, headers, timestamp window, retries, 3-second limit
- Headers: `X-Slack-Signature`, `X-Slack-Request-Timestamp` (case-insensitive).
- Base string: `v0:<timestamp>:<raw request body>`; HMAC-SHA256 keyed with the app Signing Secret, hex digest, prefixed `v0=`. Use the raw body before any deserialization; compare with an HMAC compare function.
- Reject when the timestamp differs from local time by more than 5 minutes (`60 * 5`).
- Events API: answer HTTP 2xx within 3 seconds, else the attempt failed. Up to 2 redirects followed; non-2xx, slow response, SSL failure, more than 2 redirects are failures.
- Retries: 3 (nearly immediately, after 1 minute, after 5 minutes). With Delayed Events enabled, then hourly for 24 hours.
- Retry headers: `x-slack-retry-num`, `x-slack-retry-reason`. `x-slack-no-retry: 1` on a non-200 response stops redelivery of that event.
- Docs advise a queue, not processing in the request. `event_id` is described as globally unique; no dedup recommendation on that page.
- Subscriptions temporarily disabled when more than 95% of attempts fail within 60 minutes (not applied under 1,000 events per hour).

## GitHub: signature header, automatic retries, delivery id
- `X-Hub-Signature-256`: `sha256=` + HMAC hex digest of the payload contents keyed with the webhook secret. Handle payload as UTF-8; constant-time comparison. `X-Hub-Signature` (SHA-1) is legacy.
- "GitHub does not automatically redeliver failed deliveries." Redeliver manually or by script via the REST API.
- Respond 2XX within 10 seconds, otherwise the delivery is a failure; queue the processing.
- `X-GitHub-Delivery`: unique delivery id, recommended against replay; a redelivery keeps the same value.

## GitHub: payload size cap (checked 2026-12-26)
- "Payloads are capped at 25 MB. If an event generates a larger payload, GitHub will not deliver a payload for that webhook event." (webhook-events-and-payloads)

## Not found
- Stripe: no numeric delivery timeout for ordinary webhooks on the webhooks page or the "Timed out" support article (the 2 s / 3 s Issuing and 10 s Checkout redirect figures seen in search snippets are specific flows, not read in a fetched page).
- Stripe: no published retry intervals or attempt count for live mode, only the 3-day window and exponential backoff.
- Slack: no dedup recommendation on the Events API page.
- GitHub: the pages read say the signature covers "the payload contents"; the words "raw body" were not found in the extract. Also no timestamp in the signature was mentioned.
