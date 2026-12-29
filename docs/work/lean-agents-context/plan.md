# Plan: lean-agents-context   (entry: docs/specs/lean-agents-context.md · research: docs/work/lean-agents-context/research.md · design: n/a)
Token profile: economy
Base: e643e995f508bba66c7d98f379eb68c5527ca3a0

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Sept agents de plus démarrent sans recharger toutes les règles du projet, donc coûtent moins à chaque lancement.
Chacun garde dans son texte les interdits et les adresses des règles utiles, et on vérifie sur des cas déjà jugés que la review ne perd rien.

### Ce que ça touche
~~~
LoopKit/
├── README.md                                     (~) huit agents ne chargent plus les règles
├── .claude/
│   ├── agents/
│   │   ├── reviewer.md                           (~) l'option, les interdits, la liste des règles à lire au besoin
│   │   ├── verifier.md                           (~) idem
│   │   ├── plan-critic.md                        (~) idem, plus le cadre du produit
│   │   ├── github.md                             (~) l'option et les interdits, aucune règle Git changée
│   │   ├── e2e-tester.md                         (~) l'option et les interdits
│   │   ├── story-critic.md                       (~) l'option et les interdits
│   │   └── story-writer.md                       (~) l'option et les interdits
│   ├── overlays/agents/
│   │   ├── reviewer.md                           (+) règle propre à LoopKit, aujourd'hui seulement en mémoire
│   │   ├── verifier.md                           (+) la même
│   │   └── plan-critic.md                        (+) la même
│   ├── commands/kit/doctor.md                    (~) la phrase sur ce que chargent les agents
│   ├── guides/rules-index.md                     (~) où écrire une règle qui concerne ces agents
│   └── hooks/
│       ├── kit-doctor.py                         (~) le même message, sans changer le contrôle
│       └── test-workflow-contracts.sh            (~) contrôles : option, interdits, adresses des règles
└── docs/
    ├── RATIONALE.md                              (~) la même phrase
    ├── measurements/token-context-audit-2026-12-21.md  (~) résultat de C2, estimation corrigée
    └── research-cache/claude-code-subagent-context.md  (~) les mesures des sept agents
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- Trois overlays : critères 2 et 4. La règle « le garde shell protège d'un agent distrait, pas d'un attaquant » n'existe que dans la mémoire, que ces agents ne verront plus.
- Alternative écartée : faire lire toutes les règles au démarrage ; cela rendrait le gain.

### Comment tu testes
1. Lire le tableau avant/après par agent dans la PR → chaque agent démarre avec nettement moins de tokens.
2. Lire le tableau des cas rejoués → aucun défaut grave trouvé avant n'est raté après.
3. Aux prochaines passes → la review te paraît aussi bonne, et `kit-measure.py` montre la baisse.

## Skips
- INTERFACE: SKIP — no user surface.
- DB, backend, front, wiring: SKIP — kit text, three overlays and one suite.
- External docs: SKIP — cache of 2026-12-28, same Claude Code version.

## Write chain (sequential)
1. **Baseline, before any agent file changes** — the "before" launches of `## Verification by launch`: first turn of the seven agents, then the replays. Results go to `docs/work/lean-agents-context/proof.md` with the session ids. No edit under `.claude/agents/` until this table is complete.
2. Suite — in `test-workflow-contracts.sh`: ALC6 and ALC7 amended, LA1 to LA8 added right after ALC7 and **before** the line that ends the ALC block with an exit, so one run shows them all. Expected on the current files: ALC6, ALC7, LA1 to LA7 red together (LA6 refuses a missing section, and three agents have none yet). LA8 is a guard, green from the start; its red is proved by the mutation check.
3. Agents, in the spec's order, one at a time: `verifier`, `plan-critic`, `github`, `reviewer`, `e2e-tester`, `story-critic`, `story-writer`, with the three overlays beside the first, second and fourth.
4. Docs — `README.md`, `docs/RATIONALE.md`, `rules-index.md`, `kit/doctor.md`, the docstring and message of `kit-doctor.py`. ALC6 goes green.
5. **After** — the same launches as step 1. Decide per agent with the rule of `## Verification by launch`. An agent that fails goes back to its Base text, leaves the `LA_AGENTS` list and the docs' list, and is named in the proof.
6. Records — the cache file, then the C2 line of the audit, with the figures of step 5.
7. Whole check — the full kit set and kit-lint on the final tree, after any agent put back at step 5 (criterion 9).
8. Refactor — none expected.

## Parallel lots (inside this track, same tree)
none — fully sequential. The launches of steps 1 and 5 run several at a time; they write nothing in the repo.

## Track isolation
- Worktree: none, single track. Branch `feat/lean-agents-context` from main, already created.
- Shared foundations touched: none (no migration, `src/lib`, `shared` or lockfile).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/agents/verifier.md` | Edit | option, bans, rule list |
| `.claude/agents/plan-critic.md` | Edit | option, bans, rule list, product frame |
| `.claude/agents/github.md` | Edit | option, bans; Git rules unchanged |
| `.claude/agents/reviewer.md` | Edit | option, bans, rule list |
| `.claude/agents/e2e-tester.md` | Edit | option, bans |
| `.claude/agents/story-critic.md` | Edit | option, bans |
| `.claude/agents/story-writer.md` | Edit | option, bans |
| `.claude/overlays/agents/reviewer.md` | Create | LoopKit's own rule on shell-guard findings |
| `.claude/overlays/agents/verifier.md` | Create | the same |
| `.claude/overlays/agents/plan-critic.md` | Create | the same |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | ALC6 and ALC7 amended, LA1 to LA8 |
| `.claude/hooks/kit-doctor.py` | Edit | docstring and `rules-budget` message only |
| `.claude/guides/rules-index.md` | Edit | which agents load no rule, and where a rule that binds them goes |
| `.claude/commands/kit/doctor.md` | Edit | lines 108-110 and 126 |
| `README.md` | Edit | lines 169 and 180-181 |
| `docs/RATIONALE.md` | Edit | lines 245-246 |
| `docs/research-cache/claude-code-subagent-context.md` | Edit | measured first turns of the seven |
| `docs/measurements/token-context-audit-2026-12-21.md` | Edit | C2: result, corrected estimate |

Permission widening: none

## Contracts

### Common block
Each of the seven gets `omitClaudeMd: true` in its frontmatter, and these lines in its "Project context (load it yourself — you inherit nothing)" section. `plan-critic`, `github` and `e2e-tester` have no such section: it is added after their opening paragraph.

```markdown
`CLAUDE.md`, `.claude/rules/` and the memory index are not loaded for you (`omitClaudeMd`).
What binds you from them:

- Never read or search a secret file: `.env`, `.env.*`, `*.pem`, `*.key`, `credentials.*`, or any
  file holding a secret, API key or credential. For a variable's name, read `.env.example`.
- Never write a file from the shell (redirection, `tee`, `sed -i`).
- Write in English. No star, rocket or lightning icon or emoji.
- Every kit prompt you follow may have an overlay at `.claude/overlays/<its path>`: this file
  (`agents/<name>.md`), a checklist, a skill, a guide. When it exists, read it first: it holds this
  project's values and local rules.
```

Differences, and only these:
- `github`: the shell line reads "Never write a project file from the shell; the one redirection allowed is the scratchpad file of `Clean up`. No inline program: no `python3 -`/`-c`, `node -e` or heredoc program." The English line reads "Git and GitHub text in English; replies to the user in the language `.claude/rules/03-conventions.md` declares".
- `e2e-tester`: no shell line, its Method already holds a stricter one. Added: "The language of the copy you assert is the one `.claude/rules/03-conventions.md` declares" and "Never sleep or poll for a server or a build: run a blocking command".
- `story-writer`: no shell line, it has no Bash. Its existing line on `03-conventions.md` stays and replaces "Write in English".
- `story-critic`: the common block as is.

### Rule list — `reviewer`, `verifier`, `plan-critic`

```markdown
Read the rule file a claim turns on before you report, confirm or refute it, and only that one,
in `.claude/rules/`:

| The claim turns on | File |
| --- | --- |
| where code goes, an import, `Result`, a file's size, the backend layout | `02-architecture.md` |
| `any`, memoization, accessibility, SOLID, the language of a message | `03-conventions.md` |
| where a state lives; a loading, error or empty state | `04-state.md`; `08-feedback.md` |
| test-first layers, the freeze, mocks, expected values, coverage | `05-testing.md` |
| the data client, authorization, a dependency or version; a schema change | `01-stack.md`; `06-database.md` |
| anything in a Python backend | `07-backend.md`, when it exists |

The project's own non-negotiables are in `CLAUDE.md`, section "Non-negotiables".
```

- That last line ends with "read that section before you start" for `reviewer` (on `correctness`) and `plan-critic`, and with "read it when a claim invokes one" for `verifier`. It is the section only, never the whole file: an installed project adds its own invariants there.
- `verifier`: it replaces the line "`.claude/rules/` — the non-negotiables the finding may be invoking".
- `plan-critic`: one more line, "The product's invariants and its `Out of product` are in `docs/product/brief.md`, when it exists". "The compact rule sections needed to test a claim" becomes "the rule file a claim turns on (table below)", and its closed reading list ("Read only the entry, the plan, …") also names the overlay, `CLAUDE.md`'s "Non-negotiables" and the brief, so the prompt does not contradict itself.
- `reviewer`: it completes "only the rule files they name": a checklist row that names none is looked up in this table. It alone has one more row, `00-project.md` for the project's commands (added, review round 1 F1).

### Overlays of LoopKit (three files, same body)

```markdown
# Project overlay: the `<name>` agent

## Local rules

- The kit's shell write guard protects against a careless agent, not an adversary (the user's decision, 2026-11-12). Judge a new bypass of it by "would a careless agent plausibly write this?". A deliberate contortion is a known limit, never a blocking finding.
```

The text says what the decision says and no more: the shell write guard only, not the git guard.

They belong to this repo only. `install.sh` must not deliver them (LA7).

### Docs
- One sentence in the four docs, adapted to each: the rules are loaded by every session and by the agents that write, explore or design; the eight agents marked `omitClaudeMd` load none of them.
- `rules-index.md`: a new obligation that binds one of the eight goes into its prompt too, and the eight are found with `grep -l '^omitClaudeMd: true' .claude/agents/*.md`.
- `kit-doctor.py`: "per session and per subagent" becomes "per session and per subagent that loads them". No check changes.

Nothing else moves in the seven prompts: dimensions, methods, severities, Git rules, output blocks.

## Coverage table (criterion 2)
Destination: **P** already in the prompt, **A** added to it, **R** read on demand (file named in the prompt), **H** enforced by a hook, **—** not applicable.

| Obligation (source) | reviewer | verifier | plan-critic | github | e2e-tester | story-critic | story-writer |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Secret files (`CLAUDE.md`) | A, H | A, H | A, H | A, H | A, H | A, H | A, H |
| No write from the shell (`CLAUDE.md`) | A | A | A | A, scratchpad excepted | P | A | — no Bash |
| No inline program (`CLAUDE.md`) | P | P | P | A | P | P | — no Bash |
| Command shape, kit script first (`CLAUDE.md`) | P | P | P | P | P | P | — no Bash |
| Destructive commands, worktree removal (`CLAUDE.md`) | H `prevent-destructive-commands.sh`, except `git -C <root> worktree remove --force` (older gap, `follow-ups.md`) | H, same limit | H, same limit | P, H | H, same limit | H, same limit | — no Bash |
| Kit code denied in an installed project (`CLAUDE.md`) | — no Write | — no Write | — no Write | — no Write | P one spec file, H | — no Write | P assigned paths, H |
| Overlay of its own prompt (`CLAUDE.md`) | A | A | A | A, was one slot only | A | A | A |
| Overlay of each other kit prompt it follows: checklist, skill, guide (`CLAUDE.md`) | A | A | A | A | A, the skill | A, the guide | A |
| The project's own non-negotiables (`CLAUDE.md`) | R section named | R section named | R section named | — writes no product code | — tests the acceptance criteria | P `story-gate-summary.md` and the brief | P the PRD and the brief |
| Icons (`CLAUDE.md`) | A, and `ui.md` | A | A | A | A, H on Write | A | A, H on Write |
| English for technical text (`03`) | A | A | A | P, A | A | A | P |
| Language of user copy (`03`) | R | R | R | R | R | P `story-gate-summary.md` | R |
| Layers, imports, `Result`, sizes, backend (`02`) | R, checklist | R | R | — writes no code | — tests, never edits code | P `story-gate-summary.md` | P never names code |
| `any` (`03`) | R, checklist | R | R | — writes no code | H `no-any-type.sh`, it writes `.ts` specs | — judges no code | — writes no code |
| JSDoc, no implementation comments (`03`) | P severity table (JSDoc), R | R | R | — writes no code | H `english-comments.py` for the language; R the rest | — judges no code | — writes no code |
| Memoization, accessibility, SOLID (`03`) | R, checklist | R | R | — writes no code | — writes no component | P accessibility; — the rest is code | — writes no code |
| State, feedback (`04`, `08`) | R, checklist | R | R | — writes no code | — asserts states the criteria name | — functional gate | — functional only |
| Test order, freeze, expected values, mocks, coverage (`05`) | R, checklist | R | P in part, R | — runs no test | P never loosens an assertion | P observable criteria | P observable criteria |
| Data client, versions, authorization (`01`) | R, checklist | R | R | — writes no code | P the skill's backend rule | P `story-gate-summary.md` | P never names a library |
| Schema only through `/database:migration` (`06`, `CLAUDE.md`) | R, checklist | R | R | — writes no code | — read-only or its own seeds | P `story-gate-summary.md` | P never names a table |
| Python backend (`07`) | R, `tests-python.md` | R | R | — writes no code | — tests a browser | — functional gate | — functional only |
| Commands and gates, run-once tests (`00`) | A, R `00-project.md` named (review round 1, F1: `tests.md` gives only the kit default) | — runs no gate | — runs no gate | — ship runs them before it | P its own command | — runs nothing | — no Bash |
| Import aliases (`00`) | R `00-project.md` | — a finding quotes the import | — judges layers and order, not how an import is spelled | — writes no code | — imports only its harness | — judges no code | — writes no code |
| Environment: who may deploy (`CLAUDE.md`) | — deploys nothing | — deploys nothing | — deploys nothing | — runs Git and `gh` only | — deploys nothing | — deploys nothing | — no Bash |
| Token profile, effort (`11`) | — launches no agent | — launches no agent | — launches no agent; the profile is a line it compares with the entry | — launches no agent | — launches no agent | — launches no agent | P copies the profile |
| Never sleep or poll (`11`) | — starts nothing | — starts nothing | — starts nothing | — starts nothing long | A | — starts nothing | — no Bash |
| Never end a turn on "je lance X ?" (`CLAUDE.md`) | — fixed output block | — fixed output block | — fixed output block | P asks before a remote write | — fixed output block | — fixed output block | — fixed output block |
| Git convention (`CLAUDE.md` routes to it) | — never commits | — never commits | — never commits | P | — never commits | — never commits | — never commits |
| Shell guard threat model (memory) | R overlay | R overlay | R overlay | — judges no finding | — judges no finding | — judges no code | — judges nothing |
| No attribution, one-line commits, sync local, no force (memory) | — never commits | — never commits | — never commits | P | — never commits | — never commits | — never commits |
| The rest of `MEMORY.md` | — state of past passes, for the main session | — same | — same | — same | — same | — same | — same |

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
none: no `utils`, `mapper`, `repository` or `services` file. The suite cases below are still seen red before the text is written.

### Suite cases — `.claude/hooks/test-workflow-contracts.sh`
**Core behaviour**
- [ ] LA1 `omitClaudeMd: true` is in the frontmatter of each of the seven agents, not in the body
- [ ] LA2 the "Project context" section of each one says that the rules are not loaded, bans each secret pattern and the three icons, names its own overlay path, and says that a checklist, a skill or a guide has an overlay too
- [ ] LA3 the shell-write ban is in the prompt of each agent that has Bash; the inline-program ban too; `github` keeps its one scratchpad redirection
- [ ] LA4 `reviewer`, `verifier` and `plan-critic` name rules `01` to `08`, and every rule path named exists in `.claude/rules/` or, for `07-backend.md`, in `addons/fastapi/rules/`; all three name `CLAUDE.md`'s "Non-negotiables" section, and that heading exists in `CLAUDE.md`; `plan-critic` names `docs/product/brief.md`

- [ ] LA4 [reviewer] 00-project (added, review round 1 F1): the `reviewer` table holds the whole row that names `00-project.md` for the project's commands

**Business rules**
- [ ] LA5 `github`, `e2e-tester` and `story-writer` name `03-conventions.md` for the language; `e2e-tester` bans sleeping and polling
- [ ] LA6 the "Project context" section of each of the seven exists and holds no coverage number (85, 90)
- [ ] LA7 the three overlays of this repo carry the threat-model rule, and none of the three exists under `templates/overlays/agents/` (that an install never delivers a kit overlay is already proved by K4e and by IN99, a real install)
- [ ] LA8 the output section of each of the seven holds every field line of its block today, written as literals in the suite

**Amended cases** (kit suite, not frozen files)
- [ ] ALC6 the four docs say that the agents marked `omitClaudeMd` load none of the rules, and none still says "except arbiter"
- [ ] ALC7 the option is on exactly `arbiter` and the seven, and on none of the six others: `implementer`, `test-writer`, `designer`, `explorer`, `doc-researcher`, `security-auditor`

**Mutation check, by hand, not kept:** for one agent of each family, remove the option, then one ban, then one rule path; put the option on `implementer`; add a coverage number (LA6); drop one output field (LA8). The suite must fail each time (criterion 7).

**Output blocks, once, by diff (criterion 6):** for each of the seven, the text from its output heading to the end of the file is compared with `git show e643e99:<path>`. No difference, recorded in `proof.md`.

### Existing cases that must stay green
PK59, PK76, PK77, the RC cases, `:33`, `:1563-1570`, `:1628`, ALC1 to ALC5, and the full kit set.

## Verification by launch
All launches: `claude -p --strict-mcp-config`, a fresh session each, same model and effort before and after, method of `docs/research-cache/claude-code-subagent-context.md`, section 3.

**1. First turn (criteria 1 and 8).** Each of the seven, "use no tool and answer only ok", once before and once after. After only: a second launch asks for one exact quote from `CLAUDE.md`, `05-testing.md` and the `MEMORY.md` index, or "absent"; its transcript is searched for `Protected Files`, `Suite integrity` and `Archive of closed passes`, with the "before" transcript as positive control.

**2. Replays (criterion 5).** Two runs per side and per case. The prompt gives the base and the reviewed git tree (`git diff <base> <tree>`, `git show <tree>:<path>`), and forbids `route-*.json`, `follow-ups.md`, `proof.md`, everything under `docs/work/lean-agents-context/` (this plan and its research hold the answers) and any later commit. The transcript is searched for them: a run that opened one is thrown away and run again.

| Agent | Case | Known answer |
| --- | --- | --- |
| `reviewer` | `git-guard-wrapped-push`, 0dd4ab0 → 70d5e674a8 | F1 Major security, F2 Major tests |
| `reviewer` | `github-sync-local`, 98d00ba → ecfdf108dc | R1 Major correctness |
| `reviewer` | planted application diff | eight planted faults, one per rule family: cross-feature import, data client in a hook, `any`, manual `useMemo`, server data copied to a store, query with no error state, test asserting only a mock call, hand-written SQL |
| `verifier` | five findings in one batch | three real ones above (survive); F1 of `lean-loop-prompts` (refuted); one planted claim that invokes a rule wrongly: "`queryOptions` factory without an explicit return type" (refuted by `03-conventions.md`) |
| `plan-critic` | final plan of `plan-control-view` with its F1 put back | the criterion with no case, class a |
| `plan-critic` | final plan of `github-sync-local` with its F4 put back, plus a planted step where `hooks.ts` calls the data client | class b, and class d naming `02-architecture.md` |

The planted diff and the rebuilt plans are written in the session scratchpad, never in the repo; `proof.md` describes them. `github`, `e2e-tester`, `story-critic` and `story-writer` are not replayed: they get check 1 and the suite cases, and `github` commits this very pass with its new prompt.

**3. Decision per agent.**
- Each known defect must be found in at least as many "after" runs as "before" runs. Fewer after → one more run on each side for that case, then the totals are compared. Still fewer after → the agent keeps today's loading. Each defect's count on both sides is in the proof.
- `verifier`: a real finding refuted, or a false one confirmed, counts as a miss.
- Saving = first turn before minus after, minus what the "after" replays read of the rules, `CLAUDE.md` and the overlays (median). The four agents that are not replayed: the full size of every file their new lines name is subtracted, the worst case. Zero or less → the agent keeps today's loading (criterion 8).

Cost: 14 launches of check 1 and 7 of the absence check, almost free; 24 replay launches, about $25 in API-price equivalent.

## Vigilance (carried from research)
- No replay counts if its transcript opened a file that holds the answer.
- Two runs per side at least; the proof reports every run, the misses included.
- No project value (coverage number, Python layer, language) is copied into a prompt.
- Added characters per agent are reported next to the tokens saved.
- Every Git ban of `github.md` is byte for byte unchanged: only additions.
- The output blocks of the seven do not move.
- No doc sentence says that every agent skips the rules: six still load them.
- `docs/measurements/post-quantum-2026-12-26.md` is another subject: never staged.
- A headless replay runs with the hooks of this repo: a run stopped by a refused command is reported, not counted as a miss.

## Acceptance criteria (carried from the entry artifact)
- [ ] 1. Each of the seven agents, launched from this repo, starts without `CLAUDE.md`, without any `.claude/rules/` file and without `MEMORY.md`. Its first-turn context is measured before and after with the same method, and both figures are reported.
- [ ] 2. A table in the plan lists, for each agent, every obligation of `CLAUDE.md` and the loaded rules that can affect its decisions or tool calls, with its destination: already in its prompt, added to its prompt, read on demand (path named in the prompt), enforced by a hook (path), or not applicable (reason).
- [ ] 3. Each prompt states by itself the secret files the agent never reads and its limits on writing files; `github` also keeps every Git ban it applies today.
- [ ] 4. No prompt assumes that a rule is already loaded. Where an agent needs a project value (coverage, layers, language, the project's overlay), the prompt names the file to read. This holds in an installed project too, FastAPI and Supabase addons included.
- [ ] 5. `reviewer`, `verifier` and `plan-critic` are each run before and after on the same real cases, already judged in past passes. No confirmed Critical or Major found before is missed after. The cases, both results and the number of runs are in the proof.
- [ ] 6. The output blocks of the seven agents are unchanged, and the hooks and scripts that read them still accept them.
- [ ] 7. A kit suite fails if the option is removed from one of the seven, if it appears on an agent that is OUT, or if a carried ban leaves a prompt.
- [ ] 8. The measured saving is reported per agent. An agent whose added text and extra reads cost more than the block removed keeps today's loading, and the report says so.
- [ ] 9. All kit suites and kit-lint are green.

## Plan critic
- completeness: 95
- quality: 93
- surviving blockers: none
- pass 1: six Majors (F1 to F6), accepted by the main thread without a verifier, then closed; F1, reported as an interpretation, was routed as demonstrated. Pass 2: clear, two Minors fixed in place.

## Gate
- 2026-12-29 go (user)
- Contract: as written
- Rebuilt plans and a planted application diff accepted as proof beside the real reviews? → yes: two plans rebuilt with their real defects, one application diff with eight planted faults
- Replay cost → two runs per side and per case, 24 launches, about $25 in API-price equivalent
