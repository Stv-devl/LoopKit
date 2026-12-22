# Skills audit 2026-12-21 — what to fix, pass by pass

Versioned action list of the `/audit:part skills` run S1 (main 9676a25). The working
register, with verdicts and refuted claims, is `docs/audits/skills.md` (gitignored, one
machine). 7 auditors, 5 verifiers, 4 counter-reviewers: 2 Critical, 37 Major, about 120 Minor.
Most Minors had one refutation and no counter-review. No snippet was compiled or executed:
each pass re-checks its lines in research before editing.

Short paths: CMD = .claude/commands, SK = .claude/skills, SUP = addons/supabase/skills,
FA = addons/fastapi, NX = addons/nextjs/skills.

| Pass | Subject | Spec | State |
| --- | --- | --- | --- |
| 1 | Supabase security, lost events, two merges | docs/specs/supabase-webhook-security.md | framed 2026-12-21 |
| 2 | Core patterns and templates (React) | to write | not framed |
| 3 | Loop commands, ship security audit, PR body | to write | not framed |
| 4 | FastAPI patterns | to write | not framed |
| 5 | Deletions, merges, remaining Minors | to write | not framed, needs decisions |

States here are a note; the board `docs/product/backlog.md` is the authority once a pass is framed.

## Pass 1 — Supabase

| ID | Sev | Where | Defect | Fix |
| --- | --- | --- | --- | --- |
| A-01 | Critical | SUP/patterns/edge-function-webhooks.md:27; SUP/templates/webhook.md:110 | secret unset = unsigned POST accepted | refuse and log an error |
| A-02 | Critical | SUP/patterns/edge-function-cron.md:63-67,243; edge-function-auth.md:111-113 | forgeable `service_role` claim accepted beside the token | token only, constant time |
| A-03 | Major | SUP/templates/webhook.md:75-79,152-167 | marked seen before handling, failure acked 200 | claim state machine |
| A-04 | Major | webhook.md:263-296 | Stripe retry = "duplicate" 400; event.created window | same machine, drop validateTimestamp |
| A-05 | Major | webhook.md:362-442 | retry queue never written, no attempt limit | UNIQUE, failed_at, checked errors |
| A-07 | Major | edge-function-cron.md:133-158 | same email can be resent in a loop | claim per row, bounded loop |
| A-08 | Major | SUP/patterns/storage.md:31-52,107-121 | no DELETE policy, empty result ignored | policy + empty data = failure |
| A-10 | Major | SUP/templates/migration.md:39-75 | no GRANT | grants per verb |
| A-13 | Major | SUP/patterns/api-tests.md | auth not stubbed, 429 test asserts nothing | fix while merging |
| A-06 | Minor | webhook.md:353 | Slack signed over the raw body | `v0:timestamp:body` + 5 min window, or drop Slack |
| A-12 | Minor | SUP/patterns/edge-function-tests.md:93-174; edge-function.md:176-187 | validation before auth, missing env, wrong import path | auth first, set the key, ../app.ts, exported handler |
| A-20 A-21 | Simplify | webhook template + pattern; api-tests + edge-function-tests | duplicated and diverging | merge into the two edge-function-* patterns |

## Pass 2 — Core patterns and templates

| ID | Sev | Where | Defect | Fix |
| --- | --- | --- | --- | --- |
| P-02 | Major | SK/patterns/context.md:66-82; guards.md:189-224 | session read once: login page and app bounce | subscribeToAuthState with `cancelled` + `eventLanded`, emitted by the repository; keep the useAuth contract (zustand.md:223-225) |
| P-03 | Major | guards.md:230-231 | false claim about refresh and unconfirmed email; undefined helpers | delete the claim, define handleAuthRedirect |
| C-03 | Major | context.md on --nextjs | provider denied by enforce-architecture.py | Next variant fed by a server layout |
| C-07 | Major | SK/templates/feature.md:121-128 | API rows not parsed, contradicts the auditor | USER DECISION: safeParse in the repository, or narrow the auditor |
| T-01 | Major | SK/templates/tooling-config.md:16-26 | React Compiler never runs on plugin-react 6 | @rolldown/plugin-babel + reactCompilerPreset; Node floor 22.12+ in the rules too |
| T-02 | Major | tooling-config.md:176; guides/review/ui.md:33-35 | icon-only buttons checked by nobody | "Not caught", owned by review |
| T-05 | Major | feature.md:151 | every error becomes not_found | db_error |
| T-06 | Major | tooling-config.md, ci.md:42, loop/ship.md:37 | --max-warnings=0 never in a script | add it to the lint script + ADAPTATION; leave ship and ci bare |
| T-07 | Major | SK/e2e-playwright/SKILL.md:122-126 | test passes with a broken filter | wait for a data row, poll for a lower count |
| T-08 | Major | same file :62; install.sh:710 and heredoc | session file not ignored | `**/e2e/.auth/`, reports; update the count in install.sh and test-install.sh |
| T-09 | Major | SK/templates/page.md:49-54 | two links with aria-current | activeOptions exact, includeSearch false, on /app only |
| P-04 | Minor | guards.md:23,82-91 | router context never supplied | createRouter in main.tsx |
| P-05 | Minor | tests.md:281-288; forms.md:35-50 | example test cannot pass | align fields and button; `handleSubmit((d) => onSubmit(d))` |
| P-11 P-12 N-02 | Minor | guards.md:42-55,192,219 | redirect check misses a tab; filters lost; href passed as `to` | origin check keeping startsWith("/"), href everywhere + fixtures mock |
| P-13 P-16 | Minor | forms.md:12,29 | button re-enabled at once; wrong schema path | Promise<void>; types/schemas.ts |
| P-01 P-06 C-04 | Minor | project-rules/SKILL.md; lib-core.md:171; review/correctness.md:47 | missing routes; snippet comments refused by a hook; validateSearch on Next | rows, "drop snippet comments" line, neutral wording |
| P-07 P-08 P-09 P-10 P-14 P-15 P-17 P-18 | Minor | url-state.md:39,79; tests.md:5-36,88; guards.md:163; zustand.md:198; react-query.md:110,403; feedback.md:155 + lib-core.md:76 | export, reset, debounce, wrong reason, header, /auth/login, names + enabled, Error not unknown | one line each |
| P-19 P-20 | Minor | gsap.md, motion.md; msw.md:26, react-query.md:229 | pointers dead once installed | ship the two cache files if absent; bare names |
| T-03 T-10 T-11 T-12 T-15 T-16 T-17 T-18 T-13 T-14 | Minor | component.md, page.md, fixtures.md, lib-core.md, ci.md, e2e | snippets that do not compile, dead headings, e2e wording | see each file |

## Pass 3 — Loop commands, ship audit, PR body

| ID | Sev | Where | Defect | Fix |
| --- | --- | --- | --- | --- |
| F-04 | Major | .claude/agents/security-auditor.md:148-150 | critical ship skips the FastAPI backend | audit listed server-root files with 07-backend.md and backend/security.md |
| N-01 + K-01 | Major | .claude/hooks/kit-pr-body.py:179,307; CMD/database/migration.md:36-44 | false "Rollback ✘"; core template runs its own DOWN | recognise a commented rollback (PB4 stays ✘); runner-dependent template; same pass |
| L-01 | Major | CMD/loop/orchestrate.md:246-268; tracks.md:75 | board edits dirty the tree the fork needs clean | READY check, clean check + fork, claim in main, then enter; planning docs committed on a branch; exempt board and Status. Do not simply swap the steps |
| L-02 | Major | next-feature-on-clear.py:44-52; research.md:18-24 | an interrupted bug has slug `debug` | `docs/work/<slug>/<file>` rule in both + a test |
| L-03 | Major | CMD/loop/debug.md:29-33,61-63 | plan completed after the go, never criticised | /loop:plan steps 6-7 on the completed plan |
| K-03 K-10 K-11 | Major | CMD/audit/mutation.md:108-115; audit/part.md:93,120 | no full-run command; wrong ledger; sweep given to the refuter | `--force`; settled.md; `reviewer` for the sweep |
| L-04 to L-13, L-15, L-18 | Minor | tracks, ship, orchestrate, spike/product, research, design-system, handoff/codex, small, spec, github.md | worktree `path`; --clear before removal; shipped state; order line; board writers; Vigilance; stylesheet; hand-off point; 2bis; kit-local; brief first; one handoff rule | L-13 also changes the script and its test; L-14 is refuted |
| K-02 K-06 K-07 K-09 K-12 K-13 K-14 K-15 K-17 K-19 K-20 K-23 | Minor | audit/security, refactor/types, audit/part, audit/mutation, bmad/flow, stories/review, kit/doctor, database/migration (3 copies), designer | stale text | K-12: separate .tsx globs, never a brace; K-15: also limit the board lines; K-20: `model: opus` in both addon copies + test |

## Pass 4 — FastAPI

| ID | Sev | Where (FA/skills) | Defect | Fix |
| --- | --- | --- | --- | --- |
| F-03 | Major | patterns/config-settings.md:150 | with python-dotenv 1.2.3 or older the comment becomes the JWT secret | comment on its own line, reject `#` and spaces |
| F-12 | Major | templates/endpoint.md:103-115 | another tenant's project_id accepted | tenant-checked parent read + test |
| F-09 | Major | patterns/fastapi-auth.md:127-129 | false safety claim | delete it |
| F-21 | Major | patterns/fastapi-architecture.md:96-104 | wrong token key, no is_active | delete the copy |
| F-08 | Major | patterns/pytest-backend.md:50 | expire_on_commit only in tests | ship core/database.py, refresh after UPDATE |
| F-16 F-15 | Major | patterns/rag-ingestion.md:51,107-111 | row stuck in processing; blocked event loop | rollback, re-get by id, then vectors; process pool or one worker |
| F-05 | Major | patterns/rag-chat.md:83-108 | stream dies without error/done | one try, one done, cancel in finally |
| F-02 | Major | patterns/config-settings.md:170-190 | guard tests prove nothing | every var set, _env_file=None, match |
| F-01 F-06 F-07 F-10 F-11 F-13 F-14 | Minor | auth, rag-ingestion, file-upload, conftest, endpoint | fail loudly at first run | get_secret_value, project_id, tenant_id, models.base, reverse relation, response_model, patched session |
| F-26 F-27 F-28 F-29 F-24 | Minor | endpoint, fastapi-auth | null PATCH, JWTError, 72 bytes, login timing, auth limiter | dummy hash built by hash_password, never a literal |
| F-17 F-18 F-22 F-23 F-31 F-32 F-33 F-34 F-35 F-36 F-37 F-38 | Minor | commands, README, rule 07 | stale or misleading text | see the register |

## Pass 5 — Deletions, merges, leftovers (needs user decisions)

First: `install.sh` never removes a retired file, so installed projects keep it. Add a tested
retirement step before any deletion.

| ID | Proposal | Keep first |
| --- | --- | --- |
| S-01 | delete /backend:crud, endpoint, model, service, test | write order 3a before 3b, `models/__init__.py` export, back_populates, package test pairing, terminal state on errors, `test_b<n>` rule, case tables; retarget test-workflow-contracts.sh:426-429 |
| S-01 | merge audit + deps-audit into security; rag into rag-ingestion and rag-chat; sse-stream and middleware become patterns (not inside rag-*, which non-RAG projects delete) | their tables |
| K-05 | bmad/dev + bmad/qa: delete? | the stop between code and commit; about 10 citers |
| K-08 | refactor/types: delete? refactor/split: KEEP, add Python and frozen layers (C-05, C-06) | - |
| K-21 K-22 | personal skills skill-creator, find-skills | one agent only: re-check first; keep frontend-design |
| A-16 | rebuild addons/supabase/rules/01-stack.md (Major) with the Motion/GSAP row, composition root, pattern routes (A-33, C-13) | exact `addon +N` budget header |
| A-09 A-11 A-14 A-15 A-18 A-19 A-22 A-23 A-26 to A-32 C-14 | remaining Supabase and Next Minors | A-15: alias in Vitest only, never in tsconfig |
| K-18 L-20 L-21 L-22 P-21 P-22 P-23 T-19 T-20b S-02 S-03 | trims of duplicated prose | strings pinned by the suites |

## Not settled

EnterWorktree `name` on an existing tree; Stryker pool and JSON comments; jsx-a11y 6.10.2 peer
stops at ESLint 9 while the stack pins 10; `tseslint.config()` deprecated for `defineConfig`;
qdrant `search` vs `query_points`; when a FastAPI `yield` dependency closes under streaming.
