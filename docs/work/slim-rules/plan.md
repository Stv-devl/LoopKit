# Plan: slim-rules   (entry: docs/specs/slim-rules.md · research: docs/work/slim-rules/research.md · design: n/a)
Token profile: economy
Base: cfd9969

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Chaque session et chaque agent charge des règles plus courtes, donc coûte moins. Aucune interdiction ne disparaît : ce qui part est soit déjà
dit par un hook au bon moment, soit déplacé dans un fichier lu quand on en a besoin.

### Ce que ça touche
~~~
LoopKit/
├── CLAUDE.md                                     (~) une ligne pour les icônes, plus de renvoi vers 09
├── AGENTS.md                                     (~) renvoi vers le nouveau lieu du tableau des modèles
├── README.md                                     (~) chiffres de taille
├── .gitignore                                    (~) renvoi
├── install.sh                                    (~) annonce la règle retirée et quoi fusionner
├── .claude/
│   ├── rules/
│   │   ├── 05-testing.md                         (~) raccourcie
│   │   ├── 09-icons.md                           (-) remplacée par la ligne de CLAUDE.md
│   │   └── 11-token-budget.md                    (~) raccourcie
│   ├── guides/
│   │   ├── 05-testing.md                         (~) reçoit le détail du gel des tests
│   │   ├── 11-token-budget.md                    (~) reçoit le tableau des modèles et les seuils
│   │   └── review/ui.md                          (~) renvoi icônes
│   ├── agents/designer.md                        (~) renvoi icônes
│   ├── commands/
│   │   ├── audit/part.md                         (~) renvoi
│   │   ├── kit/doctor.md                         (~) où sont les valeurs comparées
│   │   ├── kit/init.md                           (~) renvoi icônes
│   │   ├── loop/design-system.md                 (~) renvoi icônes
│   │   └── loop/interface.md                     (~) renvoi icônes
│   ├── hooks/
│   │   ├── hook-lib.sh                           (~) titre cité qui n'existe plus
│   │   ├── kit-doctor.py                         (~) lit au nouvel endroit, reconnaît une règle retirée
│   │   ├── no-forbidden-icons.sh                 (~) renvoi dans le message
│   │   ├── tdd-freeze-tests.sh                   (~) titre cité
│   │   ├── tdd-require-red.sh                    (~) titre cité
│   │   ├── token-statusline.py                   (~) renvoi vers le guide
│   │   ├── test-hooks.sh                         (~) tests
│   │   ├── test-install.sh                       (~) tests
│   │   ├── test-kit-doctor.sh                    (~) tests
│   │   ├── test-rules-floor.sh                   (~) nouveau plafond, liste des interdictions
│   │   └── test-workflow-contracts.sh            (~) tests
│   └── skills/templates/lib-core.md              (~) titre cité
├── addons/
│   ├── fastapi/
│   │   ├── README.md                             (~) renvois
│   │   ├── commands/database/migration.md        (~) reçoit les raisons et le cas « révision vide »
│   │   ├── guides/07-backend.md                  (~) reçoit le tableau des hooks et les raisons
│   │   ├── hooks/tdd-prove-red-py.py             (~) renvoi vers le bloc de config pytest
│   │   ├── rules/06-database.md                  (~) raccourcie
│   │   ├── rules/07-backend.md                   (~) raccourcie
│   │   └── skills/patterns/
│   │       ├── fastapi-architecture.md           (~) reçoit l'arbre app/
│   │       └── pytest-backend.md                 (~) reçoit la config de couverture
│   └── supabase/
│       ├── README.md                             (~) description de la règle
│       ├── commands/database/migration.md        (~) reçoit les commandes CLI et les versions
│       ├── rules/06-database.md                  (~) raccourcie
│       └── skills/templates/migration.md         (~) renvoi
└── docs/
    ├── ADAPTATION.md                             (~) section icônes
    └── RATIONALE.md                              (~) chiffres de taille
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- La liste des interdictions vérifiée par `test-rules-floor.sh` : critère 2, une interdiction qui quitte les règles chargées fait échouer un test.
- L'annonce de l'installateur : critère 8, dire quoi fusionner.
- Alternative écartée : charger les règles longues par chemin de fichier (`paths:`). C'est un autre chantier (C5), exclu par la spec.

### Comment tu testes
1. Compare `wc -c .claude/rules/*.md addons/*/rules/*.md` avant et après → chaque règle visée a baissé, le tableau est dans la PR.
2. Lance `/kit:doctor` → aucune divergence, et le plancher affiché a baissé.
3. Lance `./install.sh` sur un projet déjà équipé → tes règles n'ont pas bougé, le message nomme `09-icons.md` et les deux gestes à faire.

## Skips
- DB, backend, front, wiring: SKIP — kit text and tooling only.
- INTERFACE: SKIP — no user surface.

## Coverage table (criterion 1)
Destination: **K** kept in the rule (one line, wording may shorten) · **M** moved · **D** deleted, already said by the file named.
Paths without a prefix are under `.claude/`; `fa/` = `addons/fastapi/`, `sb/` = `addons/supabase/`.

### `fa/rules/07-backend.md`
| Today | Dest. | Where |
| --- | --- | --- |
| FILL: Python version, package manager, module root | K | |
| Stack table (9 rows, both `<…>` FILLs) | K | |
| Commands block: uvicorn, `python -m pytest`, `scripts/test-all.sh`, `--cov`, `-x`, `-n 0 -m timing`, ruff check, `ruff format app/`, mypy FILL, alembic upgrade and revision | K | `-x` dropped as D: standard pytest flag |
| Six gate roles; `uv audit --frozen --no-dev`; never bare `uvx pip-audit`; a role with no command is reported; two dependency trees, both audited at ship | K | one line each; why `uvx pip-audit` lies → D, `fa/README.md` step 3 |
| "pytest is run-once, no watch trap" | D | `fa/skills/patterns/pytest-backend.md`, first line |
| `ruff format` only on `app/`, never on frozen tests; `--fix` scoped too | K | |
| Why it rewrites past the freeze; the `extend-exclude` block | M | `fa/guides/07-backend.md`, "Command notes" |
| `python -m pytest`, never bare `pytest` | K | reason → D, `pytest-backend.md` Configuration |
| `ruff check` belongs to the ship gate, the save hook does not block | K | |
| What each tool catches (unused import, mutable default, bare except; `unused-coroutine`) | M | guide, "Command notes"; the missing-`await` → mypy half stays K (SM11 pins it) |
| Layers block (5 lines) | K | |
| `app/` tree | M | `fa/skills/patterns/fastapi-architecture.md`, "Layout" |
| 11 non-negotiables, isolation FILL, user-language placeholder | K | |
| `UploadFile`, `BackgroundTasks`, `Depends` exception; `HTTP_NAMES` twin moves together | K | |
| "This section is the only statement…", principle is `05-testing.md` | K | one clause |
| `app/services/**` in both spellings is test-first and frozen; `api/`, `models/`, `schemas/`, `core/` test-after | K | |
| Hook table (3 rows), shared `.tdd-red` and `.tdd-unfrozen`, shell writes denied | M | guide, "The three Python TDD hooks"; the refusals themselves D, the three hooks' deny texts |
| Widening the scope = `fastapi.test_first_dirs` in `.claude/project.json` | K | |
| Mirror mapping with its example; break it and the hooks find no test | K | |
| `/audit:mutation` does not cover Python; never say the freeze is mutation-checked | K | why (Stryker, `mutmut`) → M guide |
| A green single-file run exits 1 | K | D for the detail: guide, fact 1 |
| `@pytest.mark.skip` has no lint | K | the two mechanisms → M guide |
| Pointer to the guide before changing a prover | K | |
| Obligation table per layer (5 rows) | K | |
| Logic without tests in the same diff = FAIL | K | broken title "Required (gate)" fixed |
| Cross-tenant test per service with an isolation key; in the plan, not the review | K | |
| Assert the behaviour, not a mock call | D | `rules/05-testing.md`, loaded beside it |
| Outside `services/` the test is not frozen: say so in the review request | K | |
| Coverage table (4 numbers), one enforced at 85 overall, the rest a review criterion | K | reason → D, guide "Why the coverage table…" |
| `pyproject.toml` block: pytest options | D | `pytest-backend.md`, Configuration and Parallel runs |
| `pyproject.toml` block: `[tool.coverage.run]`, `[tool.coverage.report]` | M | `pytest-backend.md`, Configuration |
| "A floor is a floor, not a target" | M | guide, coverage section |
| Size table (4 rows), over = Minor, split with `/refactor:split` | K | |
| Dependency flow, `fastapi` in services is a bug, model → service is a cycle | K | diagram reduced to one line |
| Pattern list (10 paths); do not copy path headers and `#` notes | K | |

### `fa/rules/06-database.md`
| Today | Dest. | Where |
| --- | --- | --- |
| OVERRIDE note; provider FILL; ORM line (async, `AsyncSession`, asyncpg) | K | |
| `/database:migration` always; read the revision before applying | K | what it wraps → D, the command |
| Five `alembic` commands | K | `history` and `downgrade` → D, the command, Process 1 and 5 |
| Forbidden: hand-written revision; SQL outside a migration; applying unread | K | |
| Five autogenerate mistakes | D | `fa/commands/database/migration.md`, "What autogenerate gets wrong" |
| Empty revision can mean "models and DB already agree" | M | same table |
| File naming, short imperative message | M | same command, Process 2 |
| UUID keys, `uuid4_str` / `Mapped[str]`, one choice made here for the repo | K | the cost of mixing → M, same command, "Schema conventions: why" |
| `TenantMixin` with FK and index; `TimestampMixin`; composite `(tenant_id, …)` index; `String(N)`; `ondelete=` decided; `Mapped[T]` / `Mapped[T \| None]` | K | |
| Isolation FILL and three lines | K | |
| Inspection block (4 commands) and its FILL | K | |

### `sb/rules/06-database.md`
| Today | Dest. | Where |
| --- | --- | --- |
| OVERRIDE note; provider; workflow FILL with both lines | K | |
| `/database:migration` always; three forbidden lines | K | |
| File name format | D | `sb/skills/templates/migration.md`, "Creating the file"; the folder `supabase/migrations/` stays K (`/loop:tracks` reads it) |
| "The command provides" (4 lines) | D | `sb/commands/database/migration.md`, Structure and Process |
| `db push` applies every pending migration, `migration list` first | K | |
| Authorization section, whole | K | word for word |
| Inspection used by `/loop:research`: `db dump --schema public`, `migration list`, `db diff --linked`, `inspect db table-sizes` and siblings, `db advisors` | K | one line for the seven `inspect db` names |
| `start`, `stop`, `db reset`, `status`, `functions list` | M | `sb/commands/database/migration.md`, "Supabase CLI" |
| `db pull` writes the remote history, the user confirms | D | same command, "Drift" (SM6 pins it) |
| `gen types --linked` with its output; needs `codegen_commands` or the guard denies it | K | |
| `db query` to count rows (v2.79.0+), else MCP `execute_sql` or `psql` | K | one line of the inspection block: `/loop:research` and `explorer` read only this rule |
| `db advisors` floor (v2.81.3) and its fallback; `--help` before guessing a flag; `pnpm`/`npx` prefix | M | same command, "Supabase CLI", named beside the inspection block |
| Types regenerated in the same change as the migration; output FILL | K | |
| Features FILL list | K | |
| "Depth beyond this file": the two official skills | K | one line |

### `rules/05-testing.md`
| Today | Dest. | Where |
| --- | --- | --- |
| Gate: logic has passing tests, `Result<T>` both branches, which layers test-first, hooks after, gateway once it builds a query, UI optional, never watch mode | K | |
| One layer at a time, RED → GREEN → REFACTOR; `test-writer` from the approved plan without reading the implementation; real failing run first; then frozen, code bends | K | |
| Filename matcher (`microservices.ts` does not match), foreign toolchains | M | `guides/05-testing.md`, "Matcher and freeze details" |
| No snapshot in these layers, no snapshot update from the shell; scaffolded Result and errors files outside the ordering, not the coverage | K | the hook says the rule forbids snapshots, the rule never said it: added |
| Bugfix opens with its reproducing case, any layer, seen failing | K | |
| The four deny texts are the specification; never write tests or test-first source from the shell | K | the list of what they refuse → D, `hooks/tdd-*.sh`, `hooks/prevent-destructive-commands.sh` |
| `.claude/.tdd-unfrozen` is the only exception list, path plus reason | K | |
| Allowed and denied edits of a frozen file | D | `hooks/tdd-freeze-tests.sh`, both deny texts; summary in the guide; "adding a case is allowed" stays K |
| Assert value or visible effect; no `toHaveBeenCalled*` unless no other trace; never mock a pure function; mock only the layer directly below | K | |
| Expected value from a literal, a fixture or a contract example; never computed by the code under test; name the defect that would fail it | K | |
| Lint forbids five test shapes | K | |
| 90 / 90 / 85, scope, three excluded files, freeze scope inside the floor | K | the two strings the doctor parses, unchanged |
| Router: `project-rules`, then the pattern; guide | K | |

### `rules/11-token-budget.md`
| Today | Dest. | Where |
| --- | --- | --- |
| Three profiles, `critical` cases, arms ship security, persisted in every artifact | K | |
| Parallelise contexts, not outputs; deterministic gates always run | K | |
| Tier table with efforts and agents | M | `guides/11-token-budget.md`, "Model tiers" |
| A gate never runs below the session model; launched with `effort: medium`, `high` on `critical` | K | no other file says it |
| `/database:migration` forks on `opus` | D | `model:` line of the three migration commands |
| Session launched on Opus medium by `./workflow.sh`, `--critical` for high | M | same guide section |
| Agent lines are the enforced copy | M | same guide section |
| Never sleep or poll; blocking command; waiting on a human ends the turn | K | |
| 70: GREEN to `implementer`; 90; 97: no phase, two restarts; 200000: fresh session | M | guide, "Automatic thresholds"; each action already in `commands/loop/orchestrate.md` and `spec.md` |
| 95: start no agent, checkpoint | K | |
| Thresholds measure context, not `.quota-warning`; keep them in step with `token-statusline.py` | M | guide, same section |
| Last line, the path of the guide | K | reworded: tiers, thresholds, measurement and rationale are there |

### `rules/09-icons.md`
| Today | Dest. | Where |
| --- | --- | --- |
| Ban on star, rocket, lightning anywhere: UI, imports, text, labels, toasts, logs, comments, commits, docs, chat; the nine names; `forbidden_icons` twin | M | `CLAUDE.md`, Non-negotiables (loaded) |
| Pick a neutral icon; emphasis in words | M | same line |

## Write chain (sequential)
Suites and hooks are bash and Python kit code: no test-first hook covers them. Each group still opens with its cases, seen red.
SR12 and SR21 grow with each group: a group adds its own rows before its cut.
1. **G1 — token budget**: SR1-SR6 red → `guides/11-token-budget.md` receives the table and thresholds → `kit-doctor.py` reads them there →
   rule cut → `kit/doctor.md`, `audit/part.md`, `AGENTS.md`, `.gitignore`, `token-statusline.py` comment.
2. **G2 — icons**: SR7-SR9 red → `CLAUDE.md` line, `@` line gone, rule deleted → its ten citations → `kit-doctor.py` names a retired rule.
3. **G3 — testing rule**: SR10-SR11 red → rule cut, guide section, the broken titles.
4. **G4 — FastAPI**: SR12-SR14 red → patterns, command and guide receive first, then the two rules are cut → hook message, README.
5. **G5 — Supabase**: SR15 red → command receives, rule cut, template pointer, README.
6. **G6 — installer**: SR16-SR18 red → `install.sh` message, `docs/ADAPTATION.md`.
7. **G7 — sizes**: budgets, `addon +N`, `CORE_CEILING`, README and `docs/RATIONALE.md` figures, from the measured files; SR19-SR20.

A text is always written at its destination before it leaves the rule.

## Parallel lots (inside this track, same tree)
none — fully sequential (`test-workflow-contracts.sh` and `README.md` are shared by most groups).

## Track isolation
- Worktree: none, single track. Branch `feat/slim-rules` from `main` cfd9969, created on the go.
- Shared foundations touched: `CLAUDE.md`, `install.sh`, `kit-doctor.py`. No other pass in flight.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| CLAUDE.md | Edit | icon line, `@` line removed |
| AGENTS.md | Edit | tier pointer |
| README.md | Edit | figures |
| .gitignore | Edit | pointer |
| install.sh | Edit | retired-rule notice |
| .claude/rules/05-testing.md | Edit | cut |
| .claude/rules/09-icons.md | Delete | replaced |
| .claude/rules/11-token-budget.md | Edit | cut |
| .claude/guides/05-testing.md | Edit | matcher and freeze details, stale sentence |
| .claude/guides/11-token-budget.md | Edit | tier table, thresholds |
| .claude/guides/review/ui.md | Edit | pointer |
| .claude/agents/designer.md | Edit | pointer |
| .claude/commands/audit/part.md | Edit | pointer |
| .claude/commands/kit/doctor.md | Edit | sources of the checks |
| .claude/commands/kit/init.md | Edit | pointer |
| .claude/commands/loop/design-system.md | Edit | pointer |
| .claude/commands/loop/interface.md | Edit | pointer |
| .claude/hooks/hook-lib.sh | Edit | cited title |
| .claude/hooks/kit-doctor.py | Edit | new location, retired rule |
| .claude/hooks/no-forbidden-icons.sh | Edit | pointer in the deny texts |
| .claude/hooks/token-statusline.py | Edit | comment lines 62-64 name the guide |
| .claude/hooks/tdd-freeze-tests.sh | Edit | cited title |
| .claude/hooks/tdd-require-red.sh | Edit | cited title |
| .claude/hooks/test-hooks.sh | Edit | icon names read from `CLAUDE.md` |
| .claude/hooks/test-install.sh | Edit | SR16-SR18 |
| .claude/hooks/test-kit-doctor.sh | Edit | SR1-SR4, SR8 |
| .claude/hooks/test-rules-floor.sh | Edit | SR19-SR20, ceiling |
| .claude/hooks/test-workflow-contracts.sh | Edit | SR5-SR7, SR9-SR15, SR21, AMC6, FA5 |
| .claude/skills/templates/lib-core.md | Edit | cited title |
| addons/fastapi/README.md | Edit | pointers |
| addons/fastapi/commands/database/migration.md | Edit | receives |
| addons/fastapi/guides/07-backend.md | Edit | receives |
| addons/fastapi/hooks/tdd-prove-red-py.py | Edit | two messages point at the pattern |
| addons/fastapi/rules/06-database.md | Edit | cut |
| addons/fastapi/rules/07-backend.md | Edit | cut |
| addons/fastapi/skills/patterns/fastapi-architecture.md | Edit | "Layout" |
| addons/fastapi/skills/patterns/pytest-backend.md | Edit | coverage config; lines 600-602 no longer say the rule holds it |
| addons/supabase/README.md | Edit | description |
| addons/supabase/commands/database/migration.md | Edit | "Supabase CLI" |
| addons/supabase/rules/06-database.md | Edit | cut |
| addons/supabase/skills/templates/migration.md | Edit | pointer |
| docs/ADAPTATION.md | Edit | section 11 |
| docs/RATIONALE.md | Edit | floor figures |

Permission widening: none

## Contracts
- **Doctor**: `check_token_thresholds`, `check_agent_models`, `check_agent_efforts` read `.claude/guides/11-token-budget.md`. Same regexes, same
  finding names, the new path in every message. Guide missing → the same `skip` finding as today, naming the guide. Table or thresholds
  unparsable in a present guide → `MISSING`, as today.
- **Retired rule**: a constant `RETIRED_RULES = {"09-icons.md": "CLAUDE.md, Non-negotiables"}`. In `check_rules_loaded`, such a file on disk with no
  `@` line gives `MISSING` with "retired by the kit, its line is now in <where>: delete it", never "add its @ line". With its `@` line it is
  an ordinary loaded rule: no finding.
- **Installer**: `RETIRED_RULES` with the same entry. After the copies, when `<project>/.claude/rules/09-icons.md` exists, one block is printed: the rule
  is retired, the file was left untouched, and the two edits (take the icon line of `CLAUDE.md.new`, drop `@.claude/rules/09-icons.md`, then
  delete the file; a changed ban is carried into the line). Nothing is deleted or rewritten. No file, no message.
- **Existing updates**: `copy_file` is unchanged: an adapted `05`, `06`, `07`, `11` stays as is, the kit's version in `.new`.
- **Titles kept**, because prompts cite them: in `05` "A bugfix opens with the test that reproduces the bug", "Assert the behaviour, not the call",
  "The expected value comes from somewhere the code cannot reach", "Suite integrity and coverage"; in `07` "Tests — order, freeze, floor",
  "File size thresholds".
- **`CLAUDE.md`**: `@.claude/rules/06-database.md` stays last on its line (`install.sh:698`). The file does not grow past its 140-line budget.
- **Sizes**: budget = measured lines rounded up by 2 at most; `CORE_CEILING` = the measured core total + 2.

## Test plan (gate — validated by the user before EXECUTE)
All kit suites, test-after files: no freeze. Existing cases changed because the text they pin moved: AMC6 (guide instead of rule), AMC6.2 (42 → the
new budget), FA5 (pattern only), RP6 and SM11 (290 → the new budget), PR36, PR37, KD27 and the unnamed agent-effort block (fixture written in
the guide), PC21 (icon names from `CLAUDE.md`). Each keeps its assertion.

#### .claude/hooks/test-kit-doctor.sh
- [ ] SR1 a tier in the guide that differs from an agent's `model:` is reported, naming the guide
- [ ] SR2 an effort in the guide that differs from an agent's `effort:` is reported, naming the guide
- [ ] SR3 a percent threshold and a token threshold in the guide that differ from `token-statusline.py` are each reported
- [ ] SR4 the guide absent, with agents and the status line present: the three checks say so and name the guide, none is `ok`
- [ ] SR8 `09-icons.md` on disk without its `@` line: "retired", never "add its @ line"; with its `@` line: no finding

#### .claude/hooks/test-workflow-contracts.sh
- [ ] SR5 the rule `11` holds no tier row and no percent threshold but 95
- [ ] SR6 the rule `11` still says: never sleep or poll, no new agent at 95%, gate effort `medium` / `high` on `critical`, never below the session model, the `critical` cases
- [ ] SR7 the icon line of `CLAUDE.md` names the nine icons of `forbidden_icons` and the scopes UI, text, logs, comments, commits, docs, chat
- [ ] SR9 no file of the kit names `09-icons.md`, except the two `RETIRED_RULES` lists, their messages and their suites (docs/work, specs, measurements and refonte-loopkit.md left out)
- [ ] SR10 every section title that a prompt, hook or template cites from `05`, `06`, `07` or `11` exists in the cited file
- [ ] SR11 the rule `05` says: no snapshot in the test-first layers, never mock a pure function, a bugfix opens with its reproducing case, never from the shell
- [ ] SR12 each cut rule names, by path or by its command, every file that received its text, and the receiver holds a phrase of it: `07` → `fastapi-architecture.md` (the tree), `pytest-backend.md` (`[tool.coverage.run]`), `guides/07-backend.md` (hook table, command notes); FastAPI `06` and Supabase `06` → `/database:migration`, the Supabase one beside its inspection commands; `05` → `guides/05-testing.md` (matcher); `11` → `guides/11-token-budget.md` (tier table, thresholds)
- [ ] SR21 no kit file attributes moved text to the rule that lost it: `token-statusline.py`, `kit/doctor.md`, `audit/part.md`, `AGENTS.md`, `.gitignore` name the guide for the thresholds or the tiers; `pytest-backend.md` and `tdd-prove-red-py.py` no longer send the reader to `07-backend.md` for the pytest config
- [ ] SR13 `07-backend.md` keeps each trap and ban: `python -m pytest`, `ruff format app/`, exit 1 on a green file, no lint on a skip, mutation audit, no `Any`, no HTTP in services, no logic in `api/`, isolation key, cross-tenant test, four coverage numbers, four size limits
- [ ] SR14 FastAPI `06-database.md` keeps its three forbidden lines, the isolation lines and the FILL markers; the command's table holds the empty revision that means "already agree"
- [ ] SR15 Supabase `06-database.md` keeps the Authorization section byte for byte, `migration list` before `db push`, the `/loop:research` commands with `db query` and its fallback, and three FILL markers or more; the command holds the `db advisors` floor and the local stack commands

#### .claude/hooks/test-install.sh
- [ ] SR16 fresh install, core, `--react-ts`, `--fastapi`, `--supabase`, `--nextjs`: every `@` rule exists, every rule on disk has its `@` line, no `09-icons.md`, and each receiver of the profile holds its moved text
- [ ] SR17 update of a project with `09-icons.md`, an adapted `07-backend.md` and a filled `06-database.md`: the three files and `CLAUDE.md` are byte-identical after, every `@` line resolves, the output names `09-icons.md` and the edits to make, and lists the `.new` files
- [ ] SR18 update of a project without `09-icons.md`: no retired-rule message

#### .claude/hooks/test-rules-floor.sh
- [ ] SR19 the core total holds under the lowered ceiling, and each addon's `addon +N` still equals its budget minus the core's
- [ ] SR20 the list of hook-less bans (phrase, file) is present in the loaded files of each profile; the suite fails when one phrase is removed from a copy

## Vigilance (carried from research)
- No obligation without a hook has left the loaded rules, except the moves the spec itself asks for (threshold actions other than 95%, repeated in `orchestrate.md`; Supabase CLI notes): check each K line of the coverage table against the new text.
- `docs/RATIONALE.md:247` states the floor figures too: same numbers as the README.
- `addons/fastapi/README.md:156-161` and the FastAPI guide's "Two rules of `05-testing.md`" attribute to `05` statements it does not hold: corrected in G4.
- The snapshot ask (`prevent-destructive-commands.sh:1224`) cites `05` for "no snapshot update that bypasses Write/Edit": `05` still says it.
- `CLAUDE.md` is at its 140-line budget: the icon line takes two lines, paid by merging the last two `@` lines and dropping the blank line above them (`06-database.md` still ends its line); nothing else is cut there.
- The icon hook and the prompts name `forbidden_icons` in `.claude/project.json`, true in every project, merged or not; never a `CLAUDE.md` line an updated project may lack.
- SR13 and SR20 also hold: never bare `uvx pip-audit`, two dependency trees audited at ship, external clients only in `core/{client}.py`, the auth dependency on every endpoint, no SQL by hand, `ruff check` in the ship gate.
- The broken citations of today are fixed: `hook-lib.sh`, `tdd-freeze-tests.sh`, `tdd-require-red.sh`, `lib-core.md`, `07-backend.md` "Required (gate)", `guides/05-testing.md` "seven sentences".
- A missing guide is said by the doctor, never silent.
- No core file names a guide only FastAPI ships.
- `addon +N`, the README figures and SM2 move together.
- The Supabase Authorization section stays word for word.
- FILL markers survive in the rules.
- New prompts work in an updated project that still has the old rules.

## Acceptance criteria (carried from the entry artifact)
- [ ] 1. A coverage table in the plan lists every obligation, ban and number of the six files as they are today, with its destination: kept, moved (file), or deleted (the hook or file that already says it, with its path). Nothing is left without a destination.
- [ ] 2. No ban that only a rule states has left the loaded rules.
- [ ] 3. Every moved text is named, by path, by the rule or the command that needs it at that moment.
- [ ] 4. The size of each rule before and after is measured the same way and reported, in lines and characters. The FastAPI, Supabase and core loaded sets each get smaller, and each rule's declared `budget:` line and the floor ceiling go down to match.
- [ ] 5. `/kit:doctor` still compares everything it compares today for these files (coverage floor and exclusions, thresholds in percent and in tokens, agent models and efforts, loaded rules, budgets), against the new location, and still reports a difference.
- [ ] 6. No file of the kit cites a section, a rule file or a line that no longer exists.
- [ ] 7. A fresh install (core, `--react-ts`, `--fastapi`, `--supabase`, `--nextjs`) loads only rules that exist, and holds each moved text.
- [ ] 8. An update of an installed project loses no value the project filled in, leaves no `@` line to a missing rule, and says what the user must merge.
- [ ] 9. All kit suites and kit-lint are green.

## Open questions, proposed answers
1. `09-icons.md` in an updated project: announced or deleted? → Announced only, the file stays; the doctor calls it retired once its `@` line is gone. Decides SR8, SR17, SR18.
2. The gate effort line, which only the rule states, takes `11-token-budget` past ~150 tokens → kept; the real size is reported, about 250 tokens. Decides SR6.

## Plan critic
- completeness: 95
- quality: 91
- surviving blockers: none

## Gate
- 2026-12-27 go
- Contract: as written
- `09-icons.md` in an updated project: announced or deleted? → announced only, the file stays; the doctor calls it retired once its `@` line is gone
- The gate effort line takes `11-token-budget` past ~150 tokens → kept, about 250 tokens, the real size is reported
