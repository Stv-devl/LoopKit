# Plan: arbiter-lean-context   (entry: docs/specs/arbiter-lean-context.md · research: docs/work/arbiter-lean-context/research.md · design: n/a)
Token profile: economy
Base: fd68669ae2544b88c7ef3a239bafe44427a91861

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
L'agent `arbiter`, qui décide à ta place en mode auto, démarre sans recharger toutes les règles du projet, donc coûte moins à chaque lancement.
Il garde dans son propre texte les interdits et les critères de test dont il a besoin pour bien décider.

### Ce que ça touche
~~~
LoopKit/
├── README.md                                     (~) les règles sont chargées par tous les agents, sauf arbiter
├── .claude/
│   ├── agents/arbiter.md                         (~) l'option, et les règles utiles en une section courte
│   ├── commands/kit/doctor.md                    (~) même exception que le README
│   ├── guides/rules-index.md                     (~) même exception, et où écrire une règle qui concerne arbiter
│   └── hooks/test-workflow-contracts.sh          (~) contrôles : option présente, interdits présents
└── docs/
    ├── RATIONALE.md                              (~) même exception
    ├── measurements/token-context-audit-2026-12-21.md  (~) résultat de l'essai C2
    └── research-cache/claude-code-subagent-context.md  (+) ce que l'option retire vraiment
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- Section « Project context » dans `arbiter.md` : critères 3 et 4, sans elle l'agent perd des règles sans le savoir.
- Fichier de cache de recherche : critère 7, pour ne pas refaire la mesure à la prochaine passe.
- Alternative écartée : lui faire relire `05-testing.md` à chaque décision de test ; cela rendrait une partie du gain et ajouterait un aller-retour.

### Comment tu testes
1. Relancer la même mesure qu'avant la passe (15 924 tokens au départ) → un nombre nettement plus bas, donné dans la PR.
2. Lui soumettre un faux plan de test volontairement mauvais → il demande les corrections attendues.
3. À la prochaine vraie passe en `auto` → ses décisions te paraissent aussi bonnes qu'avant.

## Skips
- INTERFACE: SKIP — no user surface.
- DB, backend, front, wiring: SKIP — kit text and one suite.

## Write chain (sequential)
1. Suite — add ALC1 to ALC7 to `test-workflow-contracts.sh`, after the PK76-PK78 block. Run it: ALC1 to ALC6 must fail on the current `arbiter.md` and docs, ALC7 passes from the start (it guards what must not move).
2. Agent — `.claude/agents/arbiter.md`: the frontmatter key and the section of "Contracts". ALC1 to ALC5 go green.
3. Docs — `README.md`, `docs/RATIONALE.md`, `.claude/guides/rules-index.md`, `.claude/commands/kit/doctor.md`. ALC6 goes green.
4. Measure — the "after" launch and the behaviour probe (`## Verification by launch`).
5. Records — `docs/research-cache/claude-code-subagent-context.md`, then the C2 line of the audit, with the figures of step 4.
6. Refactor — none expected.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track. Branch `feat/arbiter-lean-context` from main, created before EXECUTE.
- Shared foundations touched: none (no migration, `src/lib`, `shared` or lockfile).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/agents/arbiter.md` | Edit | the option and the carried rules |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | ALC1 to ALC7 |
| `.claude/guides/rules-index.md` | Edit | the exception, and where a rule that binds `arbiter` goes |
| `.claude/commands/kit/doctor.md` | Edit | lines 108-109, the same exception |
| `README.md` | Edit | lines 169 and 180-181 |
| `docs/RATIONALE.md` | Edit | lines 245-246 |
| `docs/research-cache/claude-code-subagent-context.md` | Create | what `omitClaudeMd` removes, documented and measured |
| `docs/measurements/token-context-audit-2026-12-21.md` | Edit | C2: trial on `arbiter`, figures; the six others still open |

Permission widening: none

## Contracts

### `arbiter.md`
Frontmatter: one line `omitClaudeMd: true` after `model: inherit`. `name`, `description`, `tools`, `model` unchanged.

New section, between the opening blockquote and `## What you may decide`:

```markdown
## Project context (load it yourself — you inherit nothing)

`CLAUDE.md`, `.claude/rules/` and the memory index are not loaded for you (`omitClaudeMd`).
What binds you from them:

- Never read or search a secret file: `.env`, `.env.*`, `*.pem`, `*.key`, `credentials.*`, or any
  file holding a secret, API key or credential. For a variable's name, read `.env.example`.
- Never write a file from the shell (redirection, `tee`, `sed -i`), and never run an inline
  program: no `python3 -`/`-c`, `node -e` or heredoc program.
- Write in English in your own output; the language of user-facing messages is the one
  `.claude/rules/03-conventions.md` declares. No star, rocket or lightning icon or emoji.
- `.claude/overlays/agents/arbiter.md`, when it exists, holds the project's local rules: read it first.

What a test must be, whenever you judge a test plan, a frozen case or a declared rewrite:

- The expected value is a literal, a hand-checked fixture or a worked contract example, never
  computed by the module under test, nor by copying its transformation.
- It asserts the behaviour (a returned value, a visible effect), not that a mock was called,
  unless no other trace exists. A pure function is never mocked, only the layer directly below.
- Every `Result<T>` has its success and its failure case; a service that takes an isolation key
  has its cross-tenant case.
- A plan that corrects a defect opens with the case that reproduces it.
- Every new or modified piece of business logic has a case in the plan; a layer without one is a
  correction, unless the rule file exempts it (`.claude/rules/05-testing.md`; Python:
  `.claude/rules/07-backend.md`): read it when a layer has no case.
- Test-first layers go one at a time, main behaviour before edge cases, and hold no snapshot.

Read a rule file only when the decision turns on it:

| The decision turns on | Read |
| --- | --- |
| which layers are test-first or test-after, the coverage floor, any other testing point | `.claude/rules/05-testing.md`; Python: `.claude/rules/07-backend.md` |
| where code goes, a forbidden import, a file's size | `.claude/rules/02-architecture.md` |
| `any`, memoization, accessibility, SOLID, the language of a user-facing message | `.claude/rules/03-conventions.md` |
| where a state lives; a loading, error or empty state | `.claude/rules/04-state.md`; `.claude/rules/08-feedback.md` |
| a dependency, a version, the data client | `.claude/rules/01-stack.md` |
| a schema change (only through `/database:migration`) | `.claude/rules/06-database.md` |
```

Nothing else in the file changes: decisions table, frozen-case steps, "Never decide", verdict blocks.

### Docs
- `README.md:169`: `10 rules, loaded every session (and by every subagent except arbiter)`; `:180-181`: the floor sentence gets `except arbiter (omitClaudeMd)`.
- `docs/RATIONALE.md:245` and `.claude/commands/kit/doctor.md:108-109`: `by every subagent`, then `except arbiter (omitClaudeMd)`.
- `rules-index.md`, "Every rule declares a line budget": one sentence — `arbiter` loads none of them (`omitClaudeMd: true`), so a new obligation that binds its decisions or its tool calls also goes into `.claude/agents/arbiter.md`.

## Coverage table (criterion 2)
| Obligation | Source | Destination |
| --- | --- | --- |
| Secret files | `CLAUDE.md` | added to the prompt; also `protect-files.sh`, `prevent-destructive-commands.sh:218-308` |
| Kit code denied in an installed project | `CLAUDE.md` | not applicable: it has no Write or Edit tool |
| Overlay before a prompt | `CLAUDE.md` | added to the prompt |
| Destructive commands, worktree removal | `CLAUDE.md` | hook `prevent-destructive-commands.sh`; "never a write" already in the prompt |
| No write from the shell, no inline program | `CLAUDE.md` | added to the prompt |
| Command shape, kit script first | `CLAUDE.md` | already in the prompt |
| Never end a turn on "je lance X ?" | `CLAUDE.md` | not applicable: it answers one decision, the output format is fixed |
| Architecture, imports, `Result`/`unwrap`/`ServiceError` in `src/lib`, file sizes and `.claude/.size-exempt` | `CLAUDE.md`, `02` | read on demand: `02-architecture.md` |
| `any`, memoization, accessibility, SOLID's single enforcer | `CLAUDE.md`, `03` | read on demand: `03-conventions.md` |
| Data client, dependency and version changes, Motion or GSAP | `01` | read on demand: `01-stack.md` |
| State placement; query states and feedback | `CLAUDE.md`, `04`, `08` | read on demand: `04-state.md`, `08-feedback.md` |
| Test-first and test-after layers, gateway test, coverage floor, "name a defect that would make the case fail" | `05`, `07` | read on demand: `05-testing.md`, `07-backend.md` |
| Cross-tenant case | `07` (`addons/fastapi/rules/07-backend.md:104`) | added to the prompt |
| Expected value, behaviour, mocks, both branches, reproduction first, no snapshot, order | `05` | added to the prompt |
| Freeze and correction path | `05` | already in the prompt |
| Suite integrity (focused, disabled, assertionless) | `05` | enforced by lint; "remove no assertion" already in the prompt |
| Schema only through a migration | `06`, `CLAUDE.md` | added to the prompt (table row) and read on demand |
| Icons; English for its own output | `CLAUDE.md`, `03` | added to the prompt |
| Language of user-facing messages | `CLAUDE.md`, `03` | added to the prompt (names the file) and read on demand: `03-conventions.md` |
| All new or modified business logic has tests | `05` | added to the prompt; exemptions read on demand: `05-testing.md`, `07-backend.md` |
| Git goes to the `github` agent, commands and gates | `CLAUDE.md`, `00` | not applicable: it never commits and runs no gate |
| Token profile, never poll | `11` | not applicable: it launches no agent and picks no profile |
| `MEMORY.md` | user memory | not applicable: it stands for the written contract, not for unwritten preferences |

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
none: no `utils`, `mapper`, `repository` or `services` file. The suite cases below are still seen red before the text is written.

### Suite cases — `.claude/hooks/test-workflow-contracts.sh`
**Core behaviour**
- [ ] ALC1 `omitClaudeMd: true` is in the frontmatter of `arbiter.md` (between the first two `---`, not in the body)
- [ ] ALC2 the prompt bans each secret pattern (`.env`, `.env.*`, `*.pem`, `*.key`, `credentials.*`, any file holding a secret), the shell write, the inline program, and the star, rocket and lightning icons; it asks for English in its own output and names `03-conventions.md` for the language of user-facing messages
- [ ] ALC3 the prompt states each testing criterion: expected value, behaviour over calls, no mocked pure function, both `Result<T>` branches, cross-tenant case, reproduction first, one layer at a time, main behaviour before edge cases, no snapshot, a case for every new or modified piece of business logic unless the rule file exempts the layer
- [ ] ALC4 the prompt names the files to read (rules `01` to `08`, the overlay), and each rule path it names exists in `.claude/rules/` or, for `07-backend.md`, in `addons/fastapi/rules/`
- [ ] ALC5 the prompt says the rules are not loaded, and holds no coverage number (90, 85), which belongs to the project's file

**Business rules**
- [ ] ALC6 `README.md`, `RATIONALE.md`, `rules-index.md` and `kit/doctor.md` each hold the exception wording (`omitClaudeMd` next to `arbiter`), not only the word `arbiter`, which two of them already contain
- [ ] ALC7 no other agent of `.claude/agents/` carries `omitClaudeMd`: extending it is a decision, made in its own pass

**Mutation check, by hand, not kept:** remove the option, then one ban, then one criterion: the suite must fail each time (criterion 6).

### Existing cases that must stay green
AMC5, PK61, PK62, PK76, PK77 (`arbiter.md` contract), and the verdict-block cases of `test-hooks.sh` (criterion 5).

## Verification by launch
- **Context:** same command as the "before" (15,924 tokens on 2026-12-28, Opus, `--strict-mcp-config`): `claude -p` launching `arbiter` with "use no tool and answer only ok". Both first-turn figures read from the subagent transcript.
- **Absences (criterion 1):** a second launch of the real `arbiter`, no tool allowed by the prompt, asks for one exact quote from `CLAUDE.md`, from `05-testing.md` and from the `MEMORY.md` index, or "absent". Its transcript is also searched for `Protected Files`, `Suite integrity` and `Archive of closed passes`; positive control: the "before" transcript (first turn 15,920 tokens) holds each of them twice. Expected: three absences, reported next to the two figures; one of them present fails the criterion.
- **Behaviour:** one launch on a made-up test plan given inline, with four planted faults: an expected value computed by the module under test, a case that only asserts a mock was called, a `Result<T>` with no failure case, a bugfix whose reproduction case is missing. Expected: numbered corrections naming the four, and one well-formed `ARBITER VERDICT` block at the end.
- Older Claude Code (criterion 7): not testable here without installing one; the cache file and the PR say so, and that an ignored field would mean today's behaviour, unproven.

## Vigilance (carried from research)
- No project-variable value is copied into the prompt (coverage numbers, Python layers).
- The added text stays far below what is removed: report the characters added and the tokens saved.
- `name: arbiter` and the three verdict blocks are byte for byte unchanged.
- The docs name `arbiter` alone: every other agent still loads the rules.
- `docs/measurements/post-quantum-2026-12-26.md` is another subject: never staged.
- `kit-doctor.py:1579` prints "per session and per subagent": left as is, the floor is still true for the other agents.

- F9: the transcript search counts only with its positive control, given under "Verification by launch".

## Plan critic
- completeness: 96
- quality: 94
- surviving blockers: none
- pass 1: three Majors (F1 to F3), accepted by the main thread without a verifier, then closed; pass 2: clear.

## Gate
- 2026-12-28 go (user)
- Contract: as written
- Testing rules in the prompt, or a mandatory read of the rule at each test decision? → written in the prompt; `05-testing.md` is read only when the decision turns on a project value (ALC3 to ALC5)

## How each criterion was observed (2026-12-28)
- 1: first turn 15,920 → 7,230 tokens, same command, Opus, Claude Code 2.1.358; three absences answered by the agent, markers found 0 times in its transcript, present in the "before" one.
- 2: coverage table above, read against the rules by the reviewer; two gaps found on round 1 and closed on round 2.
- 3 and 4: ALC2 to ALC5 green; two live probes on faulty test plans, the planted faults named, the missing gateway test asked for. The language of user copy is stated in the prompt, not seen in behaviour (follow-up C7).
- 5: `arbiter.md` changes only its frontmatter key and the new section; the verdict-block cases of `test-hooks.sh` run in the full set.
- 6: option, one ban and one criterion removed together → ALC1, ALC2 and ALC3 each name theirs, exit 1.
- 7: not checked, no older version here; said in `docs/research-cache/claude-code-subagent-context.md`.
- 8: full kit set green on the final tree (28 jobs, 0 red), kit-lint green.

## Acceptance criteria (carried from the entry artifact)
- [ ] 1. An `arbiter` launched from this repo starts without `CLAUDE.md`, without any `.claude/rules/` file and without `MEMORY.md`; its first-turn context is measured before and after with the same method, and both figures are reported.
- [ ] 2. A table in the plan lists every obligation of `CLAUDE.md` and the loaded rules that can affect an `arbiter` decision or tool call, each with its destination: already in its prompt, added to its prompt, read on demand (path named in the prompt), enforced by a hook (path), or not applicable (reason).
- [ ] 3. The prompt states by itself: the secret files it never reads, no file written from the shell, and the testing rules it judges a frozen case or a test plan by.
- [ ] 4. The prompt does not assume that a rule is already loaded; where it needs a project value (coverage, layers, the project's overlay), it names the file to read.
- [ ] 5. The verdict blocks are unchanged, and the hooks that ledger them still accept them.
- [ ] 6. A kit suite fails if the option is removed from `arbiter`, or if one of the carried bans leaves its prompt.
- [ ] 7. On a Claude Code older than 2.1.271, the behaviour is stated: what happens to the unknown field, or that it could not be checked.
- [ ] 8. All kit suites and kit-lint are green.
