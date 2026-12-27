# Research: shorter always-loaded rules   (entry: docs/specs/slim-rules.md)
Token profile: economy

Line numbers are those of `main` at cfd9969. Marked *(probe)*: reported by the explorer, not re-read by the main thread.

## Pattern to follow
- The exits for a rule line are already written: hook deny text → delete, pattern or template → move, retrospective → guide (`.claude/guides/rules-index.md`, "Three exits"). This pass applies them again, it invents nothing.
- An existing rule/guide pair shows the shape: `.claude/rules/11-token-budget.md` ends on "Measurement and rationale: `.claude/guides/11-token-budget.md`".
- Removing a shipped file: `retire-prompts` (`install.sh`, `RETIRED_PROMPTS` and `retire_prompts`): proof, backup, delete, report.

## Wiring points
- Loader: the `@` lines of `CLAUDE.md:136-140`. `--fastapi` adds `@.claude/rules/07-backend.md` with a perl pattern on `@.claude/rules/06-database.md` + newline (`install.sh:698`), so that line must keep ending on `06-database.md`.
- Budgets: first line of each rule, `<!-- budget: N lines -->`; addon headers carry `addon +N` = own budget minus the core rule's (`test-rules-floor.sh:14-27`). `CORE_CEILING=520` (`:5`). Core loaded today: 518 lines (`CLAUDE.md` 140 + rules 378).
- Installer: core and addon guides are prompts (`copy_tree` → `prompt_source` → `copy_kit`): overwritten on update after a backup. Rules go through `copy_file`: a rule that exists is never touched, the kit's goes to `<rule>.new`.
- `/kit:doctor` readers: `check_coverage_floor`, `check_coverage_holes` (05, kit source only), `check_token_thresholds`, `check_agent_models`, `check_agent_efforts` (11), `check_rules_loaded`, `check_rules_budget`; table of checks in `.claude/commands/kit/doctor.md:58-69`.

## Reusable
- `.claude/guides/11-token-budget.md` (delivered in every profile, overwritten on update) can hold the tier table and the threshold list: the doctor's three parsers only need the file path changed.
- `addons/fastapi/guides/07-backend.md` already holds the pytest exit-code facts, the scope reason, the shell door, the coverage-table reason. Missing there: the hook table, the `/audit:mutation` paragraph, the reasons of the command notes.
- `addons/fastapi/skills/patterns/pytest-backend.md` already holds the pytest config in two blocks (Configuration; Parallel runs: `addopts`, `markers`). Missing there: `[tool.coverage.run]` (`source`, `omit`) and `[tool.coverage.report]` (`exclude_also`).
- `addons/fastapi/commands/database/migration.md`, "What autogenerate gets wrong, every time": holds all five items of the FastAPI `06` list. The empty-revision advice also covers "the models and the DB already agree", which the table lacks.
- `addons/supabase/commands/database/migration.md`: Step 0 (both workflows), `migration new`, `migration list` before `db push`, advisors and their version, drift and `db pull`. `templates/migration.md`: file name, commented rollback.
- `addons/supabase/skills/patterns/rls.md` is already named by the Authorization section.

## Answers to the spec's questions

### Which obligations does a hook enforce?
| Obligation | Enforced by | So the rule |
| --- | --- | --- |
| RED observed before the module (TS, Python) | `tdd-require-red.sh`, `tdd-require-red-py.py`; prover hooks | keeps the order, drops the marker mechanics |
| Frozen test: no rewrite, deletion, insertion inside a case | `tdd-freeze-tests.sh`, `tdd-freeze-tests-py.py`, shell guard | keeps "frozen, the code bends", drops the allowed/denied list |
| Snapshot update on a test-first layer | `prevent-destructive-commands.sh:424-441` *(probe)* | drops it |
| Mocking a module in a pure layer | `tdd-freeze-tests.sh:768-774`, on an inserted block only *(probe)* | **keeps** "never mock a pure function" |
| Forbidden icons | `no-forbidden-icons.sh`, on Write and Edit only *(probe)* | **keeps** the ban: commits, chat and shell output have no hook |
| HTTP in services, ORM or external client in `api/` | `enforce-backend-layers.py` | keeps each in one line |
| Hand-written migration, direct SQL, alembic or supabase apply | nothing | **keeps** all of it |
| Sleep or poll; no agent at 95% | nothing (`orchestrate.md:105` repeats the second) | **keeps** both |
| Size limits, coverage per scope, skip in Python, `ruff format` target | review or nothing | **keeps** each in one line |

### Who relies on the tier table or the thresholds?
- No agent reads them. Readers: `/kit:doctor`, `docs/ADAPTATION.md`, `AGENTS.md:24`, `/audit:part` (`token-budget` row).
- The threshold **actions** are repeated where they happen: 70% `orchestrate.md:458`, 90% `spec.md:93`, 95% and 97% `orchestrate.md:105-107`, 200000 tokens `orchestrate.md:117`.
- **One obligation lives in the rule alone**: a gate is launched with `effort: medium`, `high` on a `critical` profile, never below the session's model. No command says it. It stays loaded, one line.
- The `critical` list is "the only copy" for `research.md:55`, `review.md:106`, `spec.md:30`, `small.md:12`, `bmad/pm.md:27`: it stays in the rule.

### What does install.sh do with a rule?
- Update, rule present: kept as is, adapted or not; the kit's version in `<rule>.new`, listed under "Déjà présents". No value is lost, and an identical file gets a `.new` too.
- Rule the kit no longer ships: never read, never deleted, never mentioned. `retire_prompts` cannot take it: the manifest admits only `agents|commands|skills|guides` (`install.sh:323`), so there is no proof the kit wrote it.
- `CLAUDE.md` of an updated project keeps its `@09-icons.md` line and its file: consistent. After merging `CLAUDE.md.new` the file is an orphan, and `/kit:doctor` `rules-loaded` says "never loaded — add its @ line", which is the wrong advice here.
- `--supabase` patches `` `lib/client.ts` `` in `05-testing.md` (`install.sh:775`): the three excluded files must stay there, spelled the same.

### What does the Supabase rule cost, and what does /loop:research run?
- 137 lines, 5,501 characters. The CLI block alone is about a quarter.
- `/loop:research` takes "the read-only inspection command declared in `06-database.md`" (`research.md:112`): `db dump`, `migration list`, `db diff --linked`, `inspect db …`, `db advisors`. `/loop:tracks` takes the migrations folder (`tracks.md:80`): it must stay named.

## Blast radius
Every place that cites text about to move, or the removed file:
- **`09-icons.md`**: `CLAUDE.md:139`, `kit/init.md:106`, `loop/interface.md:173,267`, `loop/design-system.md:243,264`, `agents/designer.md:51,169`, `guides/review/ui.md:54`, `no-forbidden-icons.sh:64,74,78`, `test-hooks.sh:1790` (reads the icon names from the rule), `docs/ADAPTATION.md` section 11, `docs/Claude_Workflows.md`.
- **Tier table, thresholds**: `kit-doctor.py` (three checks), `kit/doctor.md:60,68,69,92`, `audit/part.md:43`, `AGENTS.md:24`, `test-workflow-contracts.sh:2194-2195` (AMC6), `test-kit-doctor.sh` fixtures, `docs/ADAPTATION.md`, `docs/Claude_Workflows.md`, `.gitignore:63`.
- **`07-backend.md` sections cited by title**: "Tests — order, freeze, floor" (`pytest-backend.md:601`, `guides/review/tests-python.md:7`), "File size thresholds" (`refactor/split.md:18`), "Tests" (`agents/test-writer.md:74`). Titles kept.
- **`05-testing.md` sections cited by title**: "Assert the behaviour, not the call", "The expected value comes from somewhere the code cannot reach", "A bugfix opens with the test that reproduces the bug", "Suite integrity and coverage". Titles kept.
- **`06-database.md`**: Supabase `templates/migration.md:20` sends the reader back to the rule for the declarative workflow; it must point at the command once the text moves.
- **Suites with a pinned phrase**: FA5 (`asyncio_default_*` in both `07-backend.md` and the pattern), RP2 (`sse-stream.md`, `middleware.md` routed by `07`), RP6 and SM11 (`07` ≤ 290 lines, `unused-coroutine` in `07`), SM2 (sum of the Supabase `addon +N`, README "Supabase 145"), SM6 (`remote migration history`), KD21, IN54.
- **Figures**: `README.md:181-185`.

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- An obligation with no hook that leaves the loaded rules is a loss, even when a guide holds it.
- Citations already broken today, to fix since criterion 6 covers the whole kit: `hook-lib.sh:295`, `tdd-freeze-tests.sh:9`, `tdd-require-red.sh:10` cite "Test-first" titles that are gone, `lib-core.md:229` "Floor scope", `addons/fastapi/rules/07-backend.md:194` "Required (gate)", and `guides/05-testing.md:71` "lists the seven sentences" (the rule lists none).
- A doctor pointed at a guide that is missing must say so, never pass in silence.
- A core file must not name a guide that only the FastAPI addon ships: `shipped-paths` would report it in a core install.
- Lowering the core `05`, `11` budgets moves no addon allowance; lowering an addon `06` or `07` budget moves `addon +N`, the README figures and SM2 together.
- The `Never authorize on user_metadata`, grants-before-policies and service key lines have no hook: they stay word for word.
- FILL markers must survive in the rules: `/kit:init` and `fill-markers` read them there.
- An updated project still holds the old rules while its prompts are new: the new prompts must work with both.

## Open questions
1. `09-icons.md` in a project being updated: only announced (kept, with the exact two edits to make), or backed up and deleted? The kit has no proof it wrote the file, and deleting it would break the project's `@` line. Proposal: announced only, and `/kit:doctor` names it as retired instead of asking for an `@` line.
2. The `11-token-budget` target of ~150 tokens drops the gate effort line, which only the rule states. Proposal: keep it, and report about 250 tokens.
