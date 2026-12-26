# Research: supabase-stack-minors   (entry: docs/specs/supabase-stack-minors.md)
Token profile: critical

Three explorers on today's text, two doc researchers, one local run. The register only kept grouped subjects; the full wording of each
finding, with its two counter-reviews, was recovered from the audit session's own transcript (S1, 2026-12-21).
Short paths: SUP = addons/supabase, NX = addons/nextjs, FA = addons/fastapi, SK = .claude/skills, CMD = .claude/commands,
WC = .claude/hooks/test-workflow-contracts.sh.

## Pattern to follow
- The stack rule: `.claude/rules/01-stack.md` (45 lines) and `NX/rules/01-stack.md` (60, addon +15).
- Text cases: the `pk` / `rp_has` / `in_order` helpers of WC, block RP1-RP10 (`docs/specs/retire-prompts.md`).
- Proof of snippets: throwaway apps outside the repo, blocks copied as written, each case seen green then red on a mutated copy
  (`docs/work/core-patterns-fixes/proof.md`, `docs/work/fastapi-patterns-security/proof.md`). No harness was kept: rebuild it.

## State of every item

### Stack rule
| Id | State | Evidence |
| --- | --- | --- |
| A-16 | present | SUP/rules/01-stack.md:24-92 "verbatim from the core": those sections left the core; no Motion/GSAP; data client row omits the composition root (:107); 148 lines |
| A-33, C-13 | present | no loaded file routes to `supabase-client`, `storage`, `realtime`, `msw-supabase`; only `edge-function*.md` (:148) and `rls.md` (:110) |

What only the old rule says: the "where a key may appear" table and its "which key system" marker (README step 4 refers to it), "Vite 8 is
ESM-only", the per-rule rationale of the test lint (partly in `tooling-config.md:160-190`). Everything else lives in the core rule, the guide
`.claude/guides/01-stack.md`, `05-testing.md`, `03-conventions.md`, `06-database.md`, `supabase-client.md` or `edge-function.md`.
Three citations already point at headings no rule has: `SK/templates/tooling-config.md:197`, `SK/templates/lib-core.md:214` and `:278`.

### Supabase and Next Minors
| Id | State | Where today and defect |
| --- | --- | --- |
| A-09 | present | realtime.md:39 RLS said to apply to every change; false for DELETE. :204 Broadcast "not covered by RLS": private channels exist |
| A-11 | present | templates/migration.md:133-141 default set only in migration 3: a NULL inserted in between makes SET NOT NULL fail |
| A-14 | present | nextjs-query-hydration.md:169 streaming aside without the `dehydrate` options it needs |
| A-15 | present | NX tooling-config.md:76 no `server-only` alias: gateway tests import a module Vitest cannot resolve |
| A-18 | present | rls.md:53, templates/migration.md:65, README.md:194: false reason for WITH CHECK |
| A-19 | present | templates/migration.md:105 wrong lock: writes blocked, reads go on |
| A-23 | present | supabase-client.md:178 and :389 cite a heading of realtime.md that is now "Cleanup"; realtime.md:78-80 misquotes the core |
| A-26 | present | NX README.md:66-67 against NX tooling-config.md:221 on `getQueryClient.ts` coverage: the template is right |
| A-27 | present | five Next files import `projects.repository` without `services/` |
| A-28 | present | nextjs-server-actions.md:23 inlines the schema, :93 sends it to `*.utils.ts`; the rule says `types/schemas.ts` (route-handlers:18 too) |
| A-29 | present | nextjs-server-components.md:22-27 `searchParams` typed, not validated: `?q=a&q=b` gives an array |
| A-30 | present | nextjs-page.md:33 no `<main>` in the layout nor the page |
| A-31 | present | rls.md:83-84 "one indexed call": it runs per row, `team_id` is a column |
| A-32 | present | msw-supabase.md:66-69 `expect` inside the handler |
| C-14 | present | SUP README.md:37 names a list that does not exist; the files table omits `msw-supabase.md` |

### FastAPI Minors
| Id | State | Where today and defect |
| --- | --- | --- |
| F-17 | present | clean-python.md:16 the scan block already runs `--fix`, before the exceptions check |
| F-18 | present | FA migration.md:52,157,167 `upgrade head --sql` prints the whole history, not the new migration |
| F-20, F-25 | gone | their commands were deleted by pass 5a |
| F-22 | present | middleware.md:21 "rejected by browsers": false, Starlette echoes the caller's origin |
| F-23 | present | FA README.md:289 "skips the test silently": it fails loudly |
| F-31 | present | sse-stream.md:78-84 the progress variant has no error frame, against its own rule |
| F-32 | gone | rag-ingestion.md:44 now allows `ready` with 0 chunks for a type that is not indexed |
| F-33 | present | FA README.md:16-25 the manual install omits `guides/07-backend.md`; :241 is a French row in an English file |
| F-34 | present | pytest-backend.md:289 dev tools as extras: `uv audit --no-dev` still audits them |
| F-35 | present | security.md:123 `pip list` in a uv project |
| F-36 | present | 07-backend.md:69 credits RUF006 with the missing `await`; it is the dangling task rule, off by default |
| F-37 | present | security.md:173,185 a score with no method |
| F-38 | refuted by the audit's own review | the backend rule is the router and is loaded each session |

### Loop commands
| Id | State | Where today and defect |
| --- | --- | --- |
| K-02 | present | audit/security.md:15-23 says ship runs this command on one surface, whole repository |
| K-15 | present | stories/review.md:88-93 a second run moves `InProgress`, `Done` or `Dropped` stories to `Approved` and their lines to `READY` |
| K-17 | present | kit/doctor.md:60,131-133,206 and its table: stale marker count, script list, path and checks |
| K-23 | present | designer.md:39 needs the personal skill `frontend-design`, declared nowhere, no fallback |
| L-05 | present | ship.md:283-293 clears the loop record after leaving the worktree: it deletes the main tree's record |
| L-10 | present | design-system.md:156-157 a stylesheet "declared in 01-stack.md": none is |
| L-13 | present | small.md:13 and `small-dispatch-check.sh` name a fork that cannot unblock `/loop:small` on a kit-local project |
| L-18 | present | ship.md:277-280 lists the ignored handoff before removal, github.md:268-273 copies it first |

### Follow-ups with a security or data effect
| Source | Subject | State |
| --- | --- | --- |
| core | password in the mutation cache | present: no login mutation is shown (forms.md:137) and a sign-in from a guest calls `resetQueries()`, which leaves mutations |
| core | raw sign-in error logged | present: context.md:83,96; supabase-client.md:374-380,400-403, through `serviceError` |
| core | optimistic write after a user change | present: react-query.md:196-199 |
| core | user changed in another tab | present: stated, no code (context.md:258-262) |
| core | loader data kept across a user change | present: no text on `useLoaderData` |
| core | persisted store's owner check | present: prose only (zustand.md:197-200) |
| core | session file already tracked by git | present: install.sh:808-826 only adds ignore lines |
| core | auditor and surface script | present: security-auditor.md:104-107; kit-audit-surface.py:30-39 |
| core | query string kept after sign-out | stated product choice, pinned by CP3: leave |
| fastapi | conversation not filtered on `project_id` | present: rag-chat.md:105 and :296 |
| fastapi | unread `project_id`; tenant sharing; unstated cascade; concurrent ingestion | gone (fixed or stated in pass 4) |
| fastapi | finished answer lost | present: rag-chat.md:169 serialises in the unprotected `else`; the answer is saved after the extraction |
| fastapi | failed re-ingestion | present: `mark_failed` keeps the old chunks and count; a vector delete that raises after the claim leaves `processing` |
| fastapi | upload size after the body | stated, now with a sourced and executed setting (`max_body_size`) |
| fastapi | raw exception stored | present: rag-ingestion.md:111 |
| fastapi | reset answers slower when the account exists; surrogate password gives 500; three missing login tests | present: fastapi-auth.md:341, :39-47, :441-470 |
| fastapi | route walk | present: `app.frontend()` is invisible to it (executed); a websocket's own dependency reads as public |
| fastapi | one user holds both parse slots; aware `updated_at`; canonical models without `ondelete`, lengths, `project_id` index | present: rag-ingestion.md:254,204; fastapi-architecture.md:149 |
| supabase | body read without a limit; raw error stored; retention; reused names; silent refused drain; order; `verify_jwt` exceptions; pg_net key; grants; storage row; `trustRoleClaim` | all present (edge-function-webhooks.md:343,472,627,679,752,787,867,879; edge-function-cron.md:130,258; edge-function-auth.md:96-99; 06-database.md:63; storage.md:126) |
| loop | `supabase db pull --yes` | present: SUP migration.md:101, against its own :26 |

## Wiring points
- `kit-doctor.py:224-239` reads the "Where does the client live?" row; `:1450` refuses dated tables in a rule; `:1497` reads the budget.
- `test-rules-floor.sh:8-28`: `addon +N` must equal the addon budget minus the core's 45.
- WC CP9 (`22.13`, no older floor) and CP14 ("some bail-outs are silent") read the Supabase rule.
- `README.md:181-183` says Supabase may add 220 lines (105 + 115): stale once the rule shrinks.
- `SUP/functions/_shared/utils/auth-helpers.ts:47` repeats "most cron targets" in a comment.

## Reusable
- `secureLogger` already receives the full error: the stored value can be a short label.
- The pinned provider block (CP1) needs no edit if the other-tab check lives in the auth repository, which already has `notify`.

## Blast radius
Suites pinning edited texts: WC FA3-FA11, RP2, RP5-RP8, CP1, CP3, CP9, CP14, WT25, LC2, SB1-SB12; `test-small-lane.sh` D23;
`test-audit-surface.sh`; `test-install.sh` IN104. Free ids: IN119, A100, FA13, SB13, CP16, LC10.

## Live DB state
n/a

## External surface
- Realtime: RLS is not applied to DELETE; `old` then holds the primary key only. Private channels: `config: { private: true }`, policies on
  `realtime.messages`, `setAuth()` before subscribing [fetched, supabase.md].
- UPDATE and ALL policies without WITH CHECK use USING for the new row; a plain CREATE INDEX blocks writes, not reads [fetched].
- `verify_jwt` with a valid key on `apikey` and a forged bearer: **not settled** by any page [fetched].
- `db pull` records the migration in the remote history; `--yes` confirms that write [fetched].
- A cron run only queues `net.http_post`; the answer is in `net._http_response`, kept 6 hours [fetched].
- Mutations: `clear()` empties their cache, `resetQueries()` does not; a mounted `useMutation` keeps its entry whatever `gcTime`
  [fetched, promoted to settled.md].
- FastAPI `max_body_size`, `app.frontend()`, CORS echo, surrogate password: executed on 0.168.5 [fastapi.md].
- RUF006, `unused-coroutine`, `uv tree --outdated`, `uv audit` groups: [python-tooling.md]. Alembic ranges: [python-async-data.md].

## Traps (points of vigilance for the review)
- The Supabase rule must keep `22.13` and "some bail-outs are silent", and its budget header must match the core's exactly.
- Fixing A-15 in tsconfig `paths` would disable Next's own build guard: alias in Vitest only.
- Changing `WITH CHECK`'s reason must not drop the clause.
- Nothing may state what the gateway does with a forged bearer beside a valid key.
- A stored error label must not lose the detail from the logs.
- The other-tab check must not undo a sign-in that lands while it reads.
- The restore of an optimistic write must still work for the same user.
- Saving the answer earlier must keep one `done`, and no `yield` in a `finally`.
- 07-backend.md is at its 290-line budget: no line may be added.

## Open questions
none
