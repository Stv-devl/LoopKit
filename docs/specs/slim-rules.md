# Spec: shorter always-loaded rules
Token profile: economy
Validation: moi

Source: lever C6 of `docs/measurements/token-context-audit-2026-12-21.md`, section 3, plus the Supabase `06-database.md` (user's choice, 2026-12-27).

## Objective
Every session and every subagent loads fewer rule tokens, and no obligation of the rules is lost.

## Scope
- IN  : the six rule files below; the files that receive the moved text; every place that reads or cites the moved text (`/kit:doctor`, the suites, `install.sh`, commands, agents, guides); what an update does to a project already installed.
- OUT : `omitClaudeMd` for some agents (C2); loading `07-backend.md` through `paths:` and the wrong sentence about `@` lines (C5); trimming the `/loop:*` commands (C3/L3); rules `00`, `01`, `02`, `03`, `04`, `08` and the core `06-database.md`; the Next.js addon rules; reinstalling the kit in EcoCrew (after the merge, on the user's go).

### The one test for each line
1. A ban or obligation that no hook enforces **stays in the rule**, in one line.
2. What a hook's deny text already says, or a file read at that moment already holds → deleted from the rule.
3. Explanation, measured fact, example, rare case → moved to the file named below, and the rule or the command that needs it names that file.
4. When the size target and test 1 conflict, test 1 wins and the size is reported.

### Rule by rule (targets are read off the audit, not measured)
| Rule | Now | Target | Stays | Leaves, and where to |
| --- | --- | --- | --- | --- |
| `07-backend` (FastAPI) | 290 lines, ~5,700 tokens | ~2,000 tokens | stack table, commands, layers, all non-negotiables, isolation by `tenant_id`, test-first scope and its mirror mapping, test obligation per layer, coverage floor numbers, size limits, pattern list, FILL markers, and each trap in one line (`python -m pytest`, `ruff format` scoped to `app/`, exit 1 on a green single file, a skip has no lint, mutation audit does not cover Python) | the hook table, the mutation and pytest exit-code explanations, the reasons in the command notes → `addons/fastapi/guides/07-backend.md`; the `pyproject.toml` block → already in `patterns/pytest-backend.md` (merge what differs); the `app/` tree → `patterns/fastapi-architecture.md`, which does not hold it today |
| `06-database` (FastAPI) | 101 lines, ~1,700 tokens | ~700 tokens | provider, the migration command, the forbidden list, schema conventions, isolation, inspection commands, FILL markers | the list of what autogenerate gets wrong → `/database:migration`, which already holds a table of it (merge what differs); the reasons behind the conventions → the same command or the guide |
| `06-database` (Supabase) | 137 lines, 5,501 characters | to be set by research | provider, workflow FILL, the migration command, the forbidden list, the whole Authorization section, `migration list` before `db push`, types regenerated with the migration, the inspection commands `/loop:research` runs, features FILL | the rest of the CLI list, version notes, what the command provides → `/database:migration` or `templates/migration.md` |
| `05-testing` | 68 lines, ~1,300 tokens | ~800 tokens | the gate, the cycle order, a bugfix opens with its reproducing case, assert behaviour, where expected values come from, what may never be mocked, coverage numbers and the three excluded files | what the four hooks print when they refuse → deleted; the matcher and freeze details → `guides/05-testing.md` |
| `11-token-budget` | 42 lines, ~900 tokens | ~150 tokens | the three profiles and when `critical` applies, never sleep or poll, no new agent at 95% | the model-tier table, the threshold list and the measurement notes → one file read by `/kit:doctor` and by the commands that need them |
| `09-icons` | 11 lines, ~200 tokens | 0 | one line in `CLAUDE.md`: the ban covers UI, text, logs, comments, commits, docs and chat, and names the icons | the file itself; `forbidden_icons` in `.claude/project.json` stays the enforced list |

## Data model
none

## Custom backend
NONE — kit text and tooling only.

## Front surface
none

## Acceptance criteria
- [ ] 1. A coverage table in the plan lists every obligation, ban and number of the six files as they are today, with its destination: kept, moved (file), or deleted (the hook or file that already says it, with its path). Nothing is left without a destination.
- [ ] 2. No ban that only a rule states has left the loaded rules.
- [ ] 3. Every moved text is named, by path, by the rule or the command that needs it at that moment.
- [ ] 4. The size of each rule before and after is measured the same way and reported, in lines and characters. The FastAPI, Supabase and core loaded sets each get smaller, and each rule's declared `budget:` line and the floor ceiling go down to match.
- [ ] 5. `/kit:doctor` still compares everything it compares today for these files (coverage floor and exclusions, thresholds in percent and in tokens, agent models and efforts, loaded rules, budgets), against the new location, and still reports a difference.
- [ ] 6. No file of the kit cites a section, a rule file or a line that no longer exists.
- [ ] 7. A fresh install (core, `--react-ts`, `--fastapi`, `--supabase`, `--nextjs`) loads only rules that exist, and holds each moved text.
- [ ] 8. An update of an installed project loses no value the project filled in, leaves no `@` line to a missing rule, and says what the user must merge.
- [ ] 9. All kit suites and kit-lint are green.

## Business logic to cover
- `/kit:doctor` reading thresholds, tiers and coverage numbers from their new location, including a divergence and a missing file.
- The installer: moved files delivered per profile; update of a project that still has `09-icons.md`, an adapted `07-backend.md` or a filled `06-database.md`.
- The rules floor: new budgets, addon allowances, and the ceiling.
- The bans of criterion 2 still present in the loaded files.

## Open questions for research
- Which obligations of the six files are enforced by a hook, and by which one? The audit judged this at reading only.
- Which agents rely on the model-tier table or on the thresholds, and do they read the file or count on it being loaded?
- What does `install.sh` do today with a rule the kit removes, and with a rule the project adapted? `retire-prompts` handled commands only.
- What does the Supabase rule cost in practice, and which of its commands does `/loop:research` run?
