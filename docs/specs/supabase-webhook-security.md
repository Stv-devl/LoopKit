# Spec: supabase-webhook-security — the Supabase skills stop teaching holes and lost events
Token profile: critical
Validation: moi

## Objective
An agent that follows the Supabase addon's webhook, cron, storage, migration and edge-test
skills writes code that refuses unauthenticated calls and loses or repeats no event silently,
and each subject is described in one file only.

Source: skills audit of 2026-12-21, `docs/measurements/skills-audit-2026-12-21.md`, pass 1
(IDs below). The audit read the files and vendor pages; it executed no snippet, so research
re-checks every line and every platform claim marked (vendor).

## Scope
Paths under `addons/supabase/`.

- IN:
  - **Unset webhook secret (A-01).** `verifyProviderSignature` is described as refusing and
    logging an error when its secret is missing. "Bootstrap mode" disappears everywhere.
  - **Cron token (A-02).** The scheduler variant accepts only `x-scheduler-token`, compared in
    constant time; an unset token refuses. The `role = service_role` claim is no longer an
    alternative, in the text or the checklist. The `verify_jwt` setting each variant needs is
    stated. The comparison helper the snippet imports is one the addon really exports.
  - **Event claim (A-03, A-04).** One state machine for the generic and Stripe scaffolds:
    atomic claim with a lease and a token; already done = 200; in progress = 503; failure =
    released for retry and 500; database error = 500, never "not seen". `validateTimestamp` on
    `event.created` is removed. The "ack 200 on internal error" advice is removed.
  - **Retry queue (A-05).** Unique event id, checked errors, exhausted events set aside and no
    longer drained, 200 only once the enqueue succeeded.
  - **Email batch (A-07).** Rows claimed before sending, errors checked, loop bounded, and the
    double-send risk of requeuing a stale row stated.
  - **Storage delete (A-08).** A DELETE policy, and an empty result treated as a failure.
  - **Grants (A-10).** The migration template and the server-only tables grant per verb what
    their policies and writers need; nothing to `anon`.
  - **Slack (A-06).** Correct base string with a timestamp window, or Slack removed.
  - **Edge tests (A-12, A-13).** Auth before validation in the Hono `dispatch`; the test examples
    set the environment they need, import the documented path, stub user auth, and assert the
    429 instead of skipping when it does not come.
  - **Merges (A-20, A-21).** `templates/webhook.md` merges into
    `patterns/edge-function-webhooks.md`; `patterns/api-tests.md` into
    `patterns/edge-function-tests.md`. Unique content is kept. The old paths keep a short
    redirect, because `install.sh` never removes a file and an installed project would otherwise
    keep the vulnerable text.
  - Citers updated: the addon README, `functions/README.md`, the `edge-function*.md` cross-links.
  - Contract cases in a kit suite that fail if the removed advice returns.
- OUT:
  - The other audit passes, including the PR-body rollback bug (N-01), `rules/01-stack.md`
    (A-16) and the remaining Supabase Minors (A-09, A-11, A-18, A-19, A-22, A-23).
  - A general retirement step in `install.sh` (pass 5).
  - Shipping `verifyProviderSignature`, `WebhookValidator` or a claim helper as real code in
    `functions/_shared`: the addon keeps them project-side.
  - Fixing or reinstalling projects already using the addon.

## Data model
None in the kit. The SQL shown to projects changes: claim columns on the event table, a unique
event id and a set-aside marker on the retry queue, an email "sending" status, grants, one
storage policy.

## Custom backend
NONE — kit documentation. Exporting an existing comparison helper from
`functions/_shared/utils/auth-helpers.ts` is allowed if research shows the cron snippet needs it.

## Front surface
none

## Acceptance criteria
- [ ] No file under `addons/supabase/` says a missing webhook or scheduler secret lets a request through; the merged webhook pattern shows the refusal and its error log.
- [ ] No file presents the `service_role` claim as accepted by a function whose gateway JWT check is off; the cron checklist names the token check and the `verify_jwt` value.
- [ ] Every import in the changed snippets from `_shared/` resolves to a shipped export, or to a helper listed in "Not shipped" of `functions/README.md`.
- [ ] In the generic and Stripe scaffolds: a handler failure answers 500 and the next delivery is handled; a delivery of a finished event answers 200; a delivery during processing answers 503; a crash during processing is recoverable after the lease; a database error is never treated as "not seen".
- [ ] A Stripe retry sent hours after the event was created is not rejected for its age.
- [ ] The retry queue SQL carries the unique constraint its upsert targets, and an event at its attempt limit is no longer selected.
- [ ] In the email example, a failed status update cannot make the loop send the same email again in that run.
- [ ] The storage pattern has a policy for each operation it shows, and `deleteAvatar` fails when nothing was deleted.
- [ ] The migration template grants exactly the verbs its policies cover to `authenticated`, the writer's verbs to `service_role`, nothing to `anon`.
- [ ] The test examples agree with the scaffold: unauthenticated invalid body = 401, authenticated invalid body = 400, and the 429 case fails when no 429 is returned.
- [ ] `templates/webhook.md` and `patterns/api-tests.md` are redirects of a few lines; reinstalling over a project that had the old files replaces their content.
- [ ] A kit suite goes red when the "unset secret accepted" or "claim accepted" wording is put back. The full kit suites, `kit-lint` and `/kit:doctor` are green; the addon's `deno task gate` too if a shipped `.ts` file changed.

## Business logic to cover
- The contract cases on the removed advice, proved red on today's text first.
- The reinstall over old files: the redirect replaces the vulnerable content.
- The claim state machine: each outcome above, including two concurrent deliveries and a crash.
  How it is proved (extracted snippet, database, or reasoning only) is decided in the plan.
- If a helper export changes in `auth-helpers.ts`: equal, different, and missing secret.
