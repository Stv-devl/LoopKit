# Research: retire-prompts   (entry: docs/specs/retire-prompts.md)
Token profile: economy

Short paths: FA = addons/fastapi, WC = .claude/hooks/test-workflow-contracts.sh, TI = .claude/hooks/test-install.sh.
Installer, suites, citers and states come from one `explorer` map; the command and pattern texts were read on the main thread.
No suite was run in this step.

## Pattern to follow
- Backup then replace: `copy_kit`, install.sh:129-144 (`.claude/kit-backup/<UTC second>/<relative path>`, folder created on first need).
- Addon presence in an older install: `addon_marker` + `ADDONS_BEFORE`, install.sh:170-177, 877-881 (read before any copy).
- Symlink handling to copy: `kit-track.py` `symlink_in()` :323-333 and refusal :149-156. install.sh has none.
- Test shape: IN49, TI:901-906 (manifest entry kept or dropped). Next free id: IN106. `test-install.sh` has no case selector.
- No file-retirement mechanism exists. `RETIRED_ALLOWS` (install.sh:411-426) retires permission entries only. The Supabase redirect
  stubs (`Merged into …`, IN103, SB11) are the other precedent; they stay shipped, and the contract asks for removal, not stubs.

## Wiring points
- install.sh main flow: 876 migrate_config → 877-881 ADDONS_BEFORE → 882 copy_tree → 937-1003 addons (prompt_source) → 1005
  resolve_prompt_winners → 1006 flush_prompts → 1007 write_manifest → 1008 seed_overlays → 1023-1056 summary.
- `write_manifest` (213-227) keeps an earlier entry while its file exists: retirement must happen before it.
- FastAPI globs: commands 963-965, patterns 967-969. A new pattern file is shipped without an installer change.
- FastAPI routing: only FA/rules/07-backend.md:274-287. Header budget 290, actual 290: no room for two rows.
- FA/README.md is also the installed `FASTAPI-ADDON.md`: commands table 208-225, patterns table 250-260, non-RAG line 265.

## Reusable — what each command holds that nothing else says
Already covered elsewhere, not to be copied again: autogenerate traps and `ondelete` (FA/rules/06-database.md:42-76), `__init__.py`
export (fastapi-architecture.md:146-148), test mirror (07-backend.md:153), async marker message (pytest-backend.md:28), import site
(pytest-backend.md:550), service first then frozen (07-backend.md "Tests"), CORS validation (config-settings.md:60-62), chat stream
end states (rag-ingestion.md, rag-chat.md:277-322).

| From | Unique content | Natural place |
| --- | --- | --- |
| crud | the write order, service test (3a) before service (3b), API test last | templates/endpoint.md |
| model | an unexported model gives an empty revision; `back_populates`, never `backref`; `tenant_id` alone does not cover a filtered list; `String(N)`; upgrade then downgrade | templates/endpoint.md or fastapi-architecture.md |
| service | package pairing file by file; terminal state on every error path; own session for background work; client never instantiated inline | fastapi-architecture.md, pytest-backend.md |
| test | endpoint and service case tables; `test_b<n>_{action}_{scenario}`; next free `B` id on an appended case, written without opening the module | pytest-backend.md |
| endpoint | nothing beyond templates/endpoint.md and 07-backend.md | — |
| audit | single-target scope; "every verb, not just GET"; update/delete through the tenant-checked read; layering and tests checklists; output shape; "Not verified" | /backend:security |
| deps-audit | tools, known-risky packages table, versions, maintenance, licences, ghosts, count table | /backend:security |
| rag | "where the request lands" table; inspect end to end; payload change = re-index; retries only on 429/503/timeout; JSON parse failure falls back; prompts as constants | rag-ingestion.md (index side), rag-chat.md (query side) |
| sse-stream | whole route + generator, event table, never `yield` in a `finally`, progress variant | new skills/patterns/sse-stream.md |
| middleware | shapes, registration order, body limit caveat, `BaseHTTPMiddleware` and streams | new skills/patterns/middleware.md |

## Blast radius
- Suites that fail as soon as the files go: WC:426-429 (test.md, service.md), WC:2730-2731 FA11 (sse-stream.md as a command).
- /backend citers: FA/README.md:83, 208-237, 265; FA/skills/patterns/rag-chat.md:288,322,338; file-upload.md:261 (rag-audit, kept);
  FA/commands/backend/security.md:11,92,105; rag.md (merged); docs/Claude_Workflows.md:561,591-592; docs/ADAPTATION.md:344;
  docs/RATIONALE.md:370,373,406; README.md:190.
- /bmad:dev, /bmad:qa citers: bmad/sm.md:94-101,114; loop/product.md:223,278,294,323-326; loop/tracks.md:49,54;
  guides/orchestrate.md:29-30; docs/Claude_Workflows.md:84-85,222,234-241; docs/RATIONALE.md:77-78,375.
- /refactor:types citers: docs/Claude_Workflows.md:533; docs/RATIONALE.md:379.
- Counts in prose: README.md:3 and 170, docs/RATIONALE.md:373 (31 → 28 core commands); docs/Claude_Workflows.md:561 (13 → 3
  /backend commands); FA/README.md "all fifteen" and "five audit commands".
- Story states: `Review` loses its only writer (dev.md) and reader (qa.md); it is still named in sm.md:69, tracks.md:49, product.md:323,
  Claude_Workflows.md:84,222. `Dev Agent Record`, `QA Results` and the `Gate:` block lose their only writer. `Draft`, `Approved`,
  `InProgress`, `Done`, `Dropped`, `## Plan`, `## Change Log` and every board transition keep a writer. No code reads `Status`.
- Changed since the audit (8c9992f, 2026-12-24): service.md, sse-stream.md, middleware.md, rag-*.md, templates/endpoint.md. Their
  text today is the source, not the audit's quotes.

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- A project may own a file at a retired path: written after the retirement, or a `/backend:test` in a project that never had FastAPI.
  Path alone does not prove the kit shipped it.
- install.sh follows symlinks everywhere today. A link at the file or at any parent folder must not lead to a deletion outside.
- Backup stamps have one-second precision (install.sh:139): two runs in one second share a folder and the second overwrites.
- `KIT_BACKUP` is empty until the first backup: a run that only retires must still create it and print it.
- `hook-guarded.sh:83-99` trusts the manifest without checking the file exists: a stale entry blocks a project's own new file.
- `/kit:doctor` reports a dead `/backend:*` mention as SKIP, not MISSING (kit-doctor.py:1231-1237, 1300-1303): green proves nothing here,
  a suite case must grep for the names.
- `endpoint.md` exists as a template too: a dead path to the command is also SKIP (kit-doctor.py:1057-1061).
- `07-backend.md` reaches an existing project as `.new` only (`copy_file`, install.sh:959): the new patterns must also be reachable from
  a file that is replaced, such as FASTAPI-ADDON.md or a sibling pattern.
- The manual `cp` routes in FA/README.md:16-24 never remove anything.
- The new pattern names must not start with `rag`: the non-RAG line deletes `rag-*`.
- The 2026-12-24 security fixes must survive the merge: terminal state on both normal paths, no `yield` in a `finally`, login limiter keyed
  per address and per email, cross-tenant parent read.
- `audit.md` has no table, only checklists; the contract's "tables of audit" means those lists.
- Empty bash arrays under `set -u` use the `${a[@]:-}` form in this file.

## Open questions
- Which proof that the kit shipped a file allows its removal? Candidate: the manifest lists it; with no manifest, the core paths always
  and the `/backend` paths only when the FastAPI marker was there before the run.
- Does the story keep a place for the build record once `Dev Agent Record`, `QA Results` and `Review` go? Candidate: remove all three;
  the plan, the PR body and the `Change Log` already hold it.
