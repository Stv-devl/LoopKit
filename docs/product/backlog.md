# Backlog

| Feature / story | Entry artifact | Pipeline | State | Shipped |
| --- | --- | --- | --- | --- |
| suites-sigpipe-flake — no `producer \| grep -q` under pipefail in kit suites + a check refusing new ones (docs/work/install-runtime-leak/follow-ups.md line 1) | docs/specs/suites-sigpipe-flake.md | light | SHIPPED | 2026-12-14 |
| docs-refresh-minors — the 7 Minor follow-ups of the docs audit (docs/work/docs-refresh/follow-ups.md) | docs/specs/docs-refresh-minors.md | light | SHIPPED | 2026-12-14 |
| install-glob-path — copy_tree anchored `-path` exclusions miss when the kit path holds `[`, `*` or `?` (docs/work/install-runtime-leak/follow-ups.md line 2) | docs/specs/install-glob-path.md | light | SHIPPED | 2026-12-14 |
| whole-tree-staging — find what stages the whole tree before each ship commit (untracked files like docs/work/nextjs-ci/pr-body-main.md get staged) | docs/specs/whole-tree-staging.md | light | SHIPPED | 2026-12-14 |
| backend-parallel-tests — the FastAPI addon's backend suite runs on one pytest process (EcoCrew: ~24 min 30 at ship); ship a pytest-xdist-ready setup (`-n auto`, one test DB per worker via `worker_id`, coverage floor checked after the merge, shared temp files/ports audited). Owned by the kit: no EcoCrew ticket (user, 2026-12-14); EcoCrew gets it by reinstall | docs/specs/backend-parallel-tests.md | light | SHIPPED | 2026-12-14 |
| auto-asks-leak — in auto, every kit hook ask left becomes a blocked stop (shell guard leaked 2 asks in EcoCrew 1.3); before the go, read-only git after a cd inside the project stops asking (23 explorer asks in 1.4/1.7); read-only agents state the command shape | docs/specs/auto-asks-leak.md | light | SHIPPED | 2026-12-19 |
| python-hook-input-robustness — a Python guard hook never ends without a decision on odd input: a lone surrogate in the tool-input path (enforce-architecture open() → exit 1) and a non-UTF-8 stdin encoding (stdin read → silent pass, 4 hooks); review R24/R25 of auto-asks-leak (docs/work/auto-asks-leak/follow-ups.md) | docs/specs/python-hook-input-robustness.md | light | SHIPPED | 2026-12-19 |
| guard-holes — four guard prompts that protect nothing (hook audit 2026-12-20): `git add` on quoted/bracketed/`:(literal)` paths, cfg/flag-r into the session scratchpad, a real reason for `git worktree add`/`git remote add`, the git word test on non-git commands | docs/specs/guard-holes.md | light | SHIPPED | 2026-12-21 |
| supabase-webhook-security — the Supabase skills stop teaching an unsigned webhook, a forgeable cron role and lost or repeated events; two duplicate files merged (pass 1 of 5, docs/measurements/skills-audit-2026-12-21.md) | docs/specs/supabase-webhook-security.md | light | SHIPPED | 2026-12-22 |
| fastapi-patterns-security — the FastAPI skills stop teaching a weak JWT secret, another tenant's project_id, and documents or chat streams with no end state; the ship audit covers that backend (pass 4 of 5, docs/measurements/skills-audit-2026-12-21.md) | docs/specs/fastapi-patterns-security.md | light | SHIPPED | 2026-12-24 |
| loop-commands-fixes — the kit's commands stop giving wrong results: false "Rollback ✘", migration template running its own DOWN, fork blocked by the loop's own edits, bug lost after /clear, bug fix never reviewed, audit instructions (pass 3 of 5, docs/measurements/skills-audit-2026-12-21.md) | docs/specs/loop-commands-fixes.md | light | SHIPPED | 2026-12-24 |
| core-patterns-fixes — the core React patterns work when copied: session that follows login and logout, honest guards, API rows checked, React Compiler really on (Node 22.13+), tests that fail on a broken feature (pass 2 of 5, docs/measurements/skills-audit-2026-12-21.md) | docs/specs/core-patterns-fixes.md | light | SHIPPED | 2026-12-26 |
| retire-prompts — an update removes the commands the kit dropped, with a backup; the duplicate /backend, /bmad:dev, /bmad:qa and /refactor:types commands go, their unique rules kept (pass 5a, docs/measurements/skills-audit-2026-12-21.md) | docs/specs/retire-prompts.md | light | IN LOOP | — |

States: DRAFT → READY → IN LOOP → SHIPPED, plus BLOCKED and DROPPED.
The state machine in `.claude/commands/loop/product.md` is the only description of them.
`Shipped`: the date `/loop:ship` moved the line, `YYYY-MM-DD`. `—` until then.
Order matters: among the `READY` lines, the topmost is the next one to build.
