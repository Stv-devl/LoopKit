# Plan: small token pass   (entry: docs/specs/small-token-pass.md · research: docs/work/small-token-pass/research.md · design: n/a)
Token profile: economy
Base: 5ba5cbe396f9a10b33fbb3d2e2c4dc985570d4ee

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
La règle backend et les procédures Git rares ne se chargent plus que lorsqu'elles servent, et `--critical` ne rend plus la session plus chère.
Les petits défauts laissés par les PR #76 et #77 sont corrigés ou fermés avec une raison.

### Ce que ça touche
~~~
LoopKit/
├── AGENTS.md                                  (~) Codex lit la règle backend avant d'écrire du Python
├── CLAUDE.md                                  (~) la phrase fausse sur le chargement des règles
├── README.md                                  (~) quels agents chargent les règles
├── install.sh                                 (~) n'ajoute plus la ligne @07-backend.md, dit quoi retirer à une mise à jour
├── workflow.py                                (~) --critical laisse la session en medium et le dit
├── addons/fastapi/
│   ├── README.md                              (~) le nouveau chargement de la règle
│   └── rules/07-backend.md                    (~) un en-tête paths:, texte inchangé
├── .claude/
│   ├── agents/
│   │   ├── github.md                          (~) deux procédures sorties, une ligne de renvoi chacune
│   │   ├── implementer.md                     (~) lire la règle backend avant de créer un fichier Python
│   │   ├── reviewer.md                        (~) table des règles complétée, limite des overlays
│   │   ├── verifier.md                        (~) idem
│   │   ├── plan-critic.md                     (~) idem
│   │   ├── e2e-tester.md                      (~) ne jamais écrire un fichier secret, limite des overlays
│   │   ├── story-writer.md                    (~) idem
│   │   └── story-critic.md                    (~) limite des overlays
│   ├── commands/
│   │   ├── kit/doctor.md                      (~) le contrôle des règles, bien décrit
│   │   └── loop/
│   │       ├── orchestrate.md                 (~) formule « déjà lu », règle backend avant la première écriture
│   │       ├── plan.md                        (~) formule « déjà lu »
│   │       ├── review.md                      (~) formule « déjà lu »
│   │       └── ship.md                        (~) formule « déjà lu », renvois 4bis-local
│   ├── guides/
│   │   ├── 11-token-budget.md                 (~) ce que fait --critical
│   │   ├── rules-index.md                     (~) comment une règle se charge vraiment
│   │   ├── github/
│   │   │   ├── merge-back.md                  (+) fusionner une track, sorti de github.md
│   │   │   └── pr-screenshots.md              (+) captures de PR, sorti de github.md
│   │   └── loop/
│   │       ├── closing.md                     (~) fin de passe sans worktree, track sans remote
│   │       ├── frozen-cases.md                (~) première phrase compréhensible seule
│   │       ├── small.md                       (~) renvois vers les bonnes étapes
│   │       └── ui-review.md                   (~) l'adresse de la procédure captures
│   ├── hooks/
│   │   ├── fixtures/_harness/shell-guard.jsonl (~) cas du retrait forcé d'un worktree
│   │   ├── kit-doctor.py                      (~) accepte une règle à paths:
│   │   ├── prevent-destructive-commands.sh    (~) bloque aussi git -C … worktree remove --force
│   │   ├── test-install.sh                    (~) contrôles
│   │   ├── test-kit-doctor.sh                 (~) contrôles
│   │   ├── test-rules-floor.sh                (~) contrôles
│   │   └── test-workflow-contracts.sh         (~) contrôles
│   └── overlays/agents/
│       ├── plan-critic.md                     (~) noter une contorsion en Minor
│       ├── reviewer.md                        (~) idem
│       └── verifier.md                        (~) idem
└── docs/
    ├── ADAPTATION.md                          (~) le nouveau chargement de la règle
    ├── Claude_Workflows.md                    (~) idem
    ├── RATIONALE.md                           (~) comment une règle se charge vraiment
    ├── measurements/token-context-audit-2026-12-21.md  (~) C5 et L4 faits
    └── research-cache/
        ├── claude-code-path-rules.md          (+) les mesures sur paths:
        ├── claude-code-skill-compaction.md    (+) les mesures sur la compaction
        └── settled.md                         (~) la ligne sur --critical
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- Deux guides `github/` : critère 9, les procédures rares quittent le prompt.
- Deux notes de recherche : critères 3 et 11, pour ne pas refaire ces essais.
- Alternative écartée : une liste de dossiers par projet pour la règle backend ; le motif `**/*.py` couvre `app/` et `backend/app/` sans réglage.

### Comment tu testes
1. `./workflow.sh --critical` → une ligne annonce que la session reste en medium.
2. Lire le tableau des tailles dans la PR → `github.md` perd environ un cinquième.
3. Plus tard, mise à jour d'EcoCrew → l'installeur te dit quelle ligne `@` retirer.

## Skips
- INTERFACE: SKIP — no user surface.
- DB, backend, front, wiring: SKIP — kit text, one hook, the doctor, the installer, the launcher and suites.

## Write chain (sequential)
Each step writes its suite cases first, sees them fail, then changes the code or text.
1. Branch `feat/small-token-pass` from main.
2. **Hook** — ST1-ST3, then the regex.
3. **Launcher** — ST4-ST7, then `workflow.py`, `11-token-budget.md`, the `settled.md` line.
4. **Doctor and floor** — ST8-ST12, ST17, then `kit-doctor.py` and the two helpers of `test-rules-floor.sh`. Before step 5: the rule's header would turn them red.
5. **Backend rule** — ST13-ST15, then the header of `07-backend.md`, `install.sh`, the 145-line caps, `implementer.md`, the addon and user docs.
6. **The false statement** — ST24, then `CLAUDE.md`, `rules-index.md`, `RATIONALE.md`, `kit/doctor.md`, the docstring of `kit-doctor.py`.
7. **`github` agent** — ST16, ST18-ST20, then the two guides, `github.md`, `ui-review.md`. Existing pins follow the text.
8. **Minors** — ST21-ST23, ST25-ST29, then the loop prompts, guides, agents, `AGENTS.md`, overlays and `README.md`. Existing pins follow the text. The "still in your context" wording first: it frees the bytes the other edits need.
9. **Live check** — see below.
10. **Records** — the two cache files, the audit's C5 and L4 lines, `proof.md` (sizes measured after the last prompt edit, live check, one line per follow-up with its outcome).
11. Whole check — all kit suites (`.claude/scripts/kit-suites.sh`) and kit-lint.

## Parallel lots (inside this track, same tree)
none — fully sequential: most steps edit `test-workflow-contracts.sh`.

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: none.

## Files
Exactly the paths of the tree in `## Pour toi`, plus this pass's own files under `docs/work/small-token-pass/`, `docs/specs/small-token-pass.md` and the board line of `docs/product/backlog.md`.

Permission widening: none

## Contracts

### Header of `addons/fastapi/rules/07-backend.md`
```
---
paths:
  - "**/*.py"
  - "**/alembic.ini"
---
<!-- budget: 145 lines · addon +145 · /kit:doctor rules-budget -->
```
The rest of the file does not change. The budget and the 145-line caps count what follows the header, since Claude Code removes it before loading.

### `kit-doctor.py`
- One helper splits a rule into its header and its body. A rule is **path-scoped** when the file opens with `---`, a closing `---` follows, and a `paths:` key holds at least one pattern. Anything else is unscoped: Claude Code then loads it at launch.
- `rules-loaded`:

| `@` line | `paths:` | Result |
| --- | --- | --- |
| yes | no | ok |
| no | yes | ok, counted as loaded on demand |
| yes | yes | `MISSING`: the `@` import loads it in every session, remove only that import from its line |
| no | no | `MISSING`: it loads at launch without being in the index, add its @ line or a `paths:` header |

- A retired rule keeps its own message, whatever its header.
- `rules-budget`: reads the budget on the first line of the body; a path-scoped rule is checked against its budget but left out of the session floor.

### `install.sh`
- `wire_fastapi` writes no `@` line for 07 any more, and says that the rule loads on Python files.
- When `CLAUDE.md` holds `@.claude/rules/07-backend.md` after the copy, print one block, in French, that touches no file: take the `paths:` header from `07-backend.md.new` when the project's rule has none, then remove only the text `@.claude/rules/07-backend.md` from `CLAUDE.md`, keeping the rest of its line: the kit wrote 06 on the same one. A rule with neither still loads at launch, so no order loses it.
- The project's rule already has a `paths:` header → only the removal step is printed.
- The project's `AGENTS.md` does not name `07-backend.md` → the block also says to take that line from `AGENTS.md.new`.
- No such text in `CLAUDE.md` → no message.

### `workflow.py`
`session_arguments` drops `--critical` and pins `medium` unless `--effort` is given. `main` prints, when `--critical` is typed without `--effort`:
`[workflow] --critical ne change plus l'effort de la session (medium) : les gates et l'audit de sécurité restent en high. Pour la session : --effort high.`

### `github.md`
- "PR screenshots on `pr-assets`" → `.claude/guides/github/pr-screenshots.md`. Pointer condition: the caller hands you a `Screenshots run:` dir, or a PR whose screenshots were published is `MERGED`.
- "Merging a track back" → `.claude/guides/github/merge-back.md`. Pointer condition: you are asked to integrate a `feat/<slug>` branch or a small-ticket branch.
- Each guide opens with a line naming who sends to it. Text moved as is, except references to "above" or "below".
- Unchanged in the prompt: the validation gate, the PR template, the Method, "Keeping local in sync", the output format. One exception: the two references to publish "steps 1-5 below" (`:117`, `:216`) name the new guide.
- `kit scripts first and alone in their Bash call` is stated once in the prompt's context section.

### The hook
Between `git` and `worktree`, accept any run of Git global options, with or without a value, quoted or not. `-f`, `-ff`, `-f -f` and `--force` all count, before or after the path. No other command changes verdict.

### Follow-ups: outcome
| Line | Outcome |
| --- | --- |
| #76-1 `<base>` not handed over | closed: `github.md` reads the recorded base from `.claude/.loop-record.json`, and 4bis-PR item 3 gives the exact form |
| #76-2 items 1 and 2 | fixed: `ship.md` says the guide **holds** items 1 and 2; `small.md` names "item 1, 2, 3 of `4bis-local`" |
| #76-3 | fixed: the section opens on "A correction that no gate row covers" |
| #76-4 | fixed: "already read in this session" becomes "still in your context" in the 21 pointers |
| #76-5, 6, 7 | fixed in the suite |
| #76-8 no `phase: shipped` | fixed: the no-worktree clean-up writes it when it is not written yet |
| #76-8 `--clear` twice | closed: a second `--clear` finds no record and changes nothing (check it at EXECUTE) |
| #76-8 `--mode` "before step 0" in step 2 | closed: the order is stated and right |
| #76-8 user's view of a story in `auto` | closed here: it needs a product decision, reported to the user |
| #76-8 attempt on a missing `plan.md` | closed: `kit-attempts.py` uses only its folder (`:160`) |
| #76-8 and #77-1 kit-local hand-over | fixed: the pointer of `ship.md` also covers a kit-local track with no remote, before the merge; `closing.md` says so |
| #77-4 | fixed, see `github.md` |
| #77-5 | fixed: the 03 row gains explicit return types, JSDoc, comments, Zod at a boundary; the 01 row a privileged key |
| #77-7 | fixed in the four docs (`README.md`, `rules-index.md`, `RATIONALE.md`, `kit/doctor.md`): "the agents not marked `omitClaudeMd`" |
| #77-8 | fixed in the suite |
| #77-9 | fixed in the hook |
| #77-10 | fixed: the three overlays say to record a contortion as Minor, and that secret reads and the loop record are outside this rule |
| #77-11 | fixed: "An overlay never lifts a ban of this file." in the seven bullets |
| #77-12 | fixed: `e2e-tester`, `story-writer` never write a secret file either |
| #77-2, 3, 6, 13, 14, 15 | closed: archives, corrected before the merge |

### Reading the rule before the first write
- `implementer.md`: before creating a Python file, read `.claude/rules/07-backend.md` when it exists, since it loads only after the first Python file is touched.
- `orchestrate.md` Phase 4, in the Python sentence: the same, for the main thread.
- `AGENTS.md`, one line: the same, for Codex. `paths:` means nothing to it, and the `@` line was the only explicit mention of the rule in the files it always reads.

## Test plan (gate — validated by the user before EXECUTE)
The kit's suites are shell scripts outside the freeze. Each case is written before its change and seen failing, except the guards marked (guard), whose red is proved by a temporary mutation.

### `fixtures/_harness/shell-guard.jsonl`
**Reproduction**
- [ ] ST1 `git -C <root> worktree remove --force <path>` is denied, with the force before or after the path, `-f` and `-ff` included
- [ ] ST2 the same with a quoted `-C` path, with `--git-dir=…`, and with two global options
**Guards**
- [ ] ST3 (guard) `git worktree remove --force` is still denied; `git -C <root> worktree remove <path>` without force, and `git -C <root> worktree list`, still pass

### `test-workflow-contracts.sh`, launcher
- [ ] ST4 `--critical` alone gives `--model opus --effort medium`
- [ ] ST5 `--critical --effort high` gives high, and `--critical` never reaches `claude`
- [ ] ST6 the launcher prints the one line with `--critical`, and nothing without it or with an explicit `--effort`
- [ ] ST7 a restart after `--critical` keeps medium

### `test-kit-doctor.sh`
- [ ] ST8 a rule with `paths:` and no `@` line gives no finding
- [ ] ST9 a rule with both is reported; with 06 and 07 on one line, the message says to remove only the 07 import
- [ ] ST10 a rule with neither is reported with "add its @ line", and no message says "never loaded"
- [ ] ST11 the budget is read after the header, an over-budget body is still reported, and a path-scoped rule adds nothing to the session floor
- [ ] ST12 a header that is not closed, or a `paths:` with no pattern, counts as unscoped

### `test-install.sh`
- [ ] ST13 a fresh `--fastapi` install has no `@` line for 07, the rule carries both patterns, and the doctor has no `rules-loaded` finding; for every profile, the `@` list equals the unscoped rules on disk
- [ ] ST14 an update of the old form (SR17, with the `@` line and no header) changes no project file and names the two steps; with 06 and 07 on one line, the message says to keep the rest of that line; it names `AGENTS.md.new` when the project's `AGENTS.md` does not name the rule
- [ ] ST15 an update of the new form prints nothing about it; with the header present and the `@` text still there, only the removal step is printed
- [ ] ST16 a fresh install and an update deliver both `github/` guides, list them in the manifest, and keep a project's `overlays/agents/github.md`

### `test-rules-floor.sh`
- [ ] ST17 an addon rule with a header passes the allowance check; in a project, a path-scoped rule counts in neither the total nor the ceiling

### `test-workflow-contracts.sh`, texts
- [ ] ST18 each `github` pointer holds its condition and its guide; each guide exists, is not empty and names its sender
- [ ] ST19 for each moved procedure, a telling sentence and every exact command left the prompt and reached the guide; PK52, CW4, PK37, LA3 and the small-ticket pins follow
- [ ] ST20 (guard) the validation gate keeps its bans, its two exact forms and its "go-ahead first" list
- [ ] ST21 LL1 rows 6, 9 and 15 pin what the pointer changes; the two sentences moved to `guides/review/tests.md` have their case; the labels of PK33 and PK35 are readable
- [ ] ST22 no loop pointer says "already read in this session"; each says "still in your context"
- [ ] ST23 the rule tables are pinned by whole row; LA8 covers the finding lines of `reviewer` and `story-critic` and the matrix line; LA3 covers the redirection ban of `e2e-tester`
- [ ] ST24 none of the five texts says a rule without an `@` line never loads; each says what `paths:` does
- [ ] ST25 `implementer.md`, Phase 4 and `AGENTS.md` say to read the backend rule before the first Python write
- [ ] ST27 the no-worktree branch of "Clean-up" writes `phase: shipped`, before the branch is deleted
- [ ] ST28 LL1 row 7 pins the kit-local track with no remote, before the merge, and "Clean-up" says that this session writes `awaiting-merge` and `pr: none` before the merge
- [ ] ST29 `small.md` names items 1, 2 and 3 of `4bis-local` and no "4bis.1" to "4bis.3" (the pin at `:1081` follows); LL1 row 11 pins that the guide holds items 1 and 2
- [ ] ST26 the overlay limit is in the seven prompts, the write half in `e2e-tester` and `story-writer`, the two additions in the three overlays

### Live check (criterion 3), results in `proof.md`
In a fresh `--fastapi` install placed inside this repository for the test (an install under `/tmp` loads no instruction file), then moved out: a session that touches no Python file, one that reads one, one that creates a model file, and an `implementer` asked to create one. Expected: absent, present, present, and the rule read **before** the write. Three runs of the last one.

## Vigilance (carried from research)
- A new Python file outside the loop is still written before the rule arrives: accepted, the layer and TDD hooks act on the write itself.
- The `@` line cancels `paths:` in silence: the doctor and the installer must both say it.
- The header must not loosen a cap: the body stays at 145 lines or less.
- The four loop prompts must stay at or under 80,378 bytes in total.
- No obligation of `github.md` is lost: compare the old text with prompt plus guides, line by line.
- No suite case is dropped; a changed pin is listed in the PR with its reason.
- The hook only adds refusals.

## Acceptance criteria (carried from the entry artifact)
- [ ] 1. Every open line of the two follow-up files ends as fixed (with the file) or closed (with the reason). None is silently dropped.
- [ ] 2. The four `/loop:*` prompts of PR #76 still total at least 25 % less for a usual pass than before that PR, measured the same way.
- [ ] 3. With the FastAPI addon, `07-backend.md` is absent from a session that touches no backend file, and present once Claude works on one, including when the first action is to create a new backend file. This is observed in a real session, not deduced. If creation alone does not load it, something the agent always reads by then names it.
- [ ] 4. The paths that trigger the rule match the project's real backend root (`app/` and `backend/app/` are both cases), tests and migrations included.
- [ ] 5. Agents that rely on `07-backend.md` today still get it or read it before they judge or write backend code.
- [ ] 6. A fresh install wires the new form. An update of a project that has the old `@` line ends with the rule loaded on demand, or tells the user the one line to remove; a customised rule is never overwritten.
- [ ] 7. `/kit:doctor` accepts a rule that declares `paths:` and has no `@` line, reports one that has both, and no longer says that a rule without either never loads.
- [ ] 8. `./workflow.sh --critical` starts the session at medium effort and prints one line saying so; `--critical --effort high` gives high; `--critical` never reaches `claude`.
- [ ] 9. The `github` agent prompt keeps, for each moved procedure, one line with its condition and the guide to read before acting. Every ban, ask and exact command of `github.md` is still in the prompt or in the named guide. Its size before and after is reported.
- [ ] 10. The validation gate of the `github` agent (what runs alone, what needs the user's go) stays in the prompt, unchanged.
- [ ] 11. The compaction note gives the documented rule, the observation, the versions, the method and its limits, and is marked to be checked again after a Claude Code upgrade.
- [ ] 12. No existing suite case is dropped or weakened: a pin whose text moved follows it. A new case fails when a pointer line or the guide it names is missing.
- [ ] 13. A fresh install and an update both deliver the new guides, and a project's overlays still apply.
- [ ] 14. All kit suites and kit-lint are green.

## Plan critic
- completeness: 95
- quality: 94
- surviving blockers: none

## Gate
- 2026-12-30 go
- Contract: as written
- Does the doctor accept a rule with neither `@` nor `paths:`? → it still reports it, with an exact message: it loads at launch without being in the index (ST10)
- Where do the two new guides live? → `.claude/guides/github/` (ST16, ST18)
