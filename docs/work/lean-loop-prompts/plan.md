# Plan: lean-loop-prompts   (entry: docs/specs/lean-loop-prompts.md · research: docs/work/lean-loop-prompts/research.md · design: n/a)
Token profile: economy
Base: 768357c656b157cb597db62a9251ce16aeb169ab

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Une passe normale lit moins de texte dans les quatre gros prompts de la boucle : environ 29 % de moins, estimation à confirmer par la mesure. Les cas rares sont dans des fichiers à part, lus seulement quand le cas se présente.
Rien n'est réécrit en chemin : ce qui part est déplacé mot pour mot, et chaque phrase supprimée est listée avec l'endroit qui la dit déjà.

### Ce que ça touche
~~~
LoopKit/
├── .claude/
│   ├── commands/
│   │   └── loop/
│   │       ├── orchestrate.md                 (~) garde la passe normale, renvoie aux cas rares
│   │       ├── plan.md                        (~) idem
│   │       ├── review.md                      (~) idem
│   │       └── ship.md                        (~) idem
│   ├── guides/
│   │   ├── loop/
│   │   │   ├── auto.md                        (+) mode auto, arrêt bloqué
│   │   │   ├── small.md                       (+) petits tickets
│   │   │   ├── fork.md                        (+) passe dans un worktree
│   │   │   ├── closing.md                     (+) clôture et nettoyage après une fusion
│   │   │   ├── no-remote.md                   (+) projet sans dépôt distant
│   │   │   ├── ui-review.md                   (+) regard sur l'écran, tests navigateur, captures
│   │   │   ├── frozen-cases.md                (+) correction d'un test gelé
│   │   │   └── codex.md                       (+) relais à Codex
│   │   └── review/
│   │       └── tests.md                       (~) reçoit deux phrases
│   └── hooks/
│       ├── test-workflow-contracts.sh         (~) les contrôles suivent le texte, plus les renvois
│       ├── test-install.sh                    (~) les nouveaux fichiers arrivent bien partout
│       └── test-kit-doctor.sh                 (~) un fichier manquant est signalé
└── docs/
    ├── Claude_Workflows.md                    (~) dit où sont les cas rares
    ├── measurements/
    │   └── token-context-audit-2026-12-21.md  (~) levier L3 mis à jour
    └── work/
        └── lean-loop-prompts/
            └── proof.md                       (+) mesures et essai avec un lecteur neuf
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune.

### Pourquoi chaque ajout
- Huit fichiers dans `guides/loop/` : critère 2, un cas rare = un fichier lu en entier. Ce dossier est déjà copié par l'installeur et surveillé par `/kit:doctor`.
- Alternative écartée : réécrire les prompts en plus court. Plus de gain, mais aucun moyen de prouver qu'aucune règle n'est perdue.

### Comment tu testes
1. Lire `docs/work/lean-loop-prompts/proof.md` → tailles avant et après, et mêmes bonnes réponses d'un lecteur neuf avec les anciens et les nouveaux textes.
2. Lancer une passe normale → elle ne lit aucun fichier de `guides/loop/`, sauf celui du cas rencontré.

## Skips
- INTERFACE: SKIP — no screen.
- DB, backend, front: SKIP — kit text and suites only. Migrations: none.

## Coverage (criterion 1)
O, P, R, S = `orchestrate.md`, `plan.md`, `review.md`, `ship.md`; every line number is the Base's. G = `.claude/guides/loop/`.

A line of the four Base prompts is in exactly one state:
- **K** kept, character for character, in the same prompt: every line that no row below names. No reason, example or duplicate outside these rows is touched.
- **M** moved, character for character, to the file named. Allowed change: list numbering, indentation, and a cross-reference that the move makes wrong.
- **D** deleted: the path that already says it is given.
- **E** edited in place: the new sentence is given in "Edited sentences".

V1 checks this table by script, file by file. An obligation cannot disappear without a line here.

| Base lines | First words … last words | State | Where |
| --- | --- | --- | --- |
| O 49-57 | the whole gate table, both columns | M + E1 | `G/auto.md`; E1 takes its place |
| O 59-91 | "In `auto`, every gate" … "to type a command." | M | `G/auto.md` |
| O 171-204 | "0. **Closing check**" … "switch nothing." | M | `G/closing.md`; the numbered heading "0. **Closing check**, before anything else." stays, with the pointer |
| O 206-237 | "1. **Small pipeline**" … "never continued)." | M | `G/small.md`; the numbered heading and its selection sentence (206-209, to "naming a small spec") stay, with the pointer |
| O 291-320 | "When `git check-ignore`" … "by an agent)." | M | `G/fork.md`; "Decide **once**, … mid-loop." and "Otherwise: "single track, no worktree"." stay |
| O 322-337 | "**The contract goes with the track.**" … "do not change." | M | `G/fork.md` |
| O 344-373 | "**End of Phase 1 in `auto`" … "asking one click. Only the user's `go` counts." | M | `G/auto.md`; the bold opening stays as the pointer's heading |
| O 413-427 | "`provider: codex` and Codex runs" … "whatever the provider." | M | `G/codex.md` |
| O 478-495 | "Any other correction is" … "by the arbiter says so." | M | `G/frozen-cases.md`, `moi` and `auto` halves |
| O 514 | "(Small: replaced by the review of Phase 0 step 1.)" | M | `G/small.md` |
| O 524-526 | "Codex routed for `review-fixes`" … "review-fixes --auto`;" | M | `G/codex.md` |
| O 552-553 | "(Small: no next feature" … "main session.)" | M | `G/small.md` |
| P 155-171 | "**In `auto`**" … "it never unfreezes anything)." | M + E2 | `G/auto.md`; "The rest of this step is the `moi` gate." stays |
| P 193-195 | "In `auto`, a widening" … "a blocked stop without one." | M | `G/auto.md` "Plan gate" (of pin AMC26.5c, only the needle on an unlisted widening follows; its three others stay on P) |
| P 203-208 | "A plan that rewrites existing cases" … "the file is not frozen." | M | `G/frozen-cases.md` |
| R 23-25, 32-58 | "The reviewers read code." … "when data lands." | M | `G/ui-review.md`; "**You** do this" and "**Skip first.**" (27-30) stay |
| R 61-80 | "Findings from this stage" … "never as met." | M | `G/ui-review.md`; "Skip only when … its reason." stays |
| R 111-114 | the note "While they run, do not poll" | D | `rules/11-token-budget.md`, "Never sleep/poll for agents", always loaded |
| R 123-133 | "**`tests` carries one extra check.**" … "review/tests.md`." | D | `guides/review/tests.md`, "Frozen cases against the plan, by id", read by the `tests` reviewer (`agents/reviewer.md`). Its half-sentence "an assertion that migrated toward what the code happens to do is a Major, even with the suite green" is M to that file, which does not say it |
| R 135-138 | "A case **added** beyond the plan" … "named as such." | M | `guides/review/tests.md` |
| R 140-144 | "The dimension also checks" … "not about the diff." | D | `guides/review/tests.md`, ".claude/.tdd-red/" item |
| R 146-151, 155-160 | "**In the same message**" … "spec path."; "E2E is slow" … "gap in the review." | M | `G/ui-review.md`; "Launch a tester only when … skip and say so." stays |
| R 179-193 | "`ui` → launch the tester" … "never `rm`." | M | `G/ui-review.md`; the command, exit 2 and both `none` answers (162-178) stay |
| R 305-310 | "In `auto`" … "blocked stop." | M | `G/auto.md` |
| S 195-200 | "Also hand the agent" … "`--body-file`." | M + E3 | `G/ui-review.md` |
| S 232-236 | "4. After `gh pr create` returns" … "nothing by hand)." | M | `G/ui-review.md` |
| S 238-240 | "In `auto`, a red gate" … "deletes the record and its ledger." | M | `G/auto.md` |
| S 255-266 | "Via the `github` agent:" … "`/loop:review`." | M | `G/no-remote.md` |
| S 267-294 | "3. After the merge, clean up." … "don't override it." | M | `G/closing.md`; the numbered line "3. After the merge, clean up." stays, with the pointer |
| S 353-367 | the section "Small-ticket integration", its heading kept | M | `G/small.md` |
| S 387-388 | "For a small ticket, print its cleanup" … "close this terminal`." | M | `G/small.md` |

Kept on purpose: O Phase 0 step 2 with the `blocked` answer and the `Release` question (a resume needs it before any pointer); O phase boundaries, checkpoints, attempt ceiling, shell discipline; O 398-407 "Contract amendment" (8 past passes, 785 bytes); R stage 2.5 and S 1bis (`critical`: 44 of 78 passes); S 324-329 `pr-assets` cleanup (it runs after the merge, whatever the pass); S 296-299; the gate fence, the skeletons, the overlay slots, the PR body and the `gh pr create` form.

### Edited sentences
- **E1**, O "Validation mode", in place of the table: "In `moi`, every gate after the contract is the user's: the mock-up, the contract at the first gate, the plan-critic's `interpretation` findings, the open questions and the test plan, a frozen-test correction. In both modes the agent commits, pushes and opens the PR; the user merges."
- **E2**, P step 7: the title keeps "**TEST PLAN GATE — stop and ask the user** (`moi`)."; the `auto` sentence becomes the pointer.
- **E3**, S step 4: "The order, when a PR is opened: the agent commits and pushes; the main thread writes `docs/work/<slug>/pr-body.md` with Write; the agent is called again to run `gh pr create … --body-file`." (The four-step order with screenshots is in `G/ui-review.md`.)

A heading or numbered step named by a citer or a pin stays in its prompt, followed by its pointer.

## Contracts

### Pointer line
On its own line, before the step where the branch acts:

```
**<condition, checkable now>** → `.claude/guides/loop/<file>.md`, "<its section>", replaces what follows here. Read the file in full first; already read in this session, apply it without reading it again.
```

"replaces what follows here" reads "adds to what follows here" where the kept text still applies. The condition decides the branch; having read the file never does. When the condition is false, the text goes on as if the line were not there.

| # | Place | Condition | Guide, effect |
| --- | --- | --- | --- |
| 1 | O "Validation mode" | The user's choice is `auto` (the spec's `Validation:` line, or, for a full entry, the Phase 0 answer copied into the handoff), or `loop-record.py --mode` prints `auto` or `blocked` | `auto.md`, adds |
| 2 | O end of Phase 1 | Same choice as 1, and research is written | `auto.md` "Contract gate", adds: that gate comes before Phase 2 |
| 3 | P step 7 | `loop-record.py --mode` prints `auto` or `blocked` | `auto.md` "Plan gate", replaces the step |
| 4 | R stage 3 step 5 | same as 3 | `auto.md` "Review", replaces the step |
| 5 | S 4bis-PR, before item 1 | same as 3 | `auto.md` "Ship", adds |
| 6 | O Phase 0 step 0 | `grep -rls --include=handoff.md --exclude-dir=node_modules '^phase: awaiting-merge' docs/work .claude/worktrees` prints a path (amended at review round 1, F2) | `closing.md` "Closing check", adds |
| 7 | S 4bis-local item 3, named from O step 0 and S 4bis-PR's last paragraph | The branch of a pass is merged, with a remote or not | `closing.md` "Clean-up", replaces |
| 8 | O Phase 0 step 1 | today's selection sentence, unchanged | `small.md`, adds: the file says which steps are skipped or replaced |
| 9 | S "Small-ticket integration", and one line before step 4 | the plan header says `Pipeline: small` | `small.md` "Ship", adds |
| 10 | O Phase 0.5 | `git worktree list` prints more than one tree, or the board has an `IN LOOP` line that is not this pass's, or a `docs/work/*/handoff.md` of another pass has a `phase:` other than `shipped`, or the user asked for this pass in the background | `fork.md`, adds: the file decides whether to fork |
| 11 | S 4bis-local | `git remote get-url origin` fails | `no-remote.md`, replaces items 1 and 2 only: item 3 and the red-gate paragraph still apply |
| 12 | R stage 0 | the diff holds a `.tsx`, `.jsx`, `.css` or `.html` file, or changes what a user sees | `ui-review.md` "Stage 0", adds |
| 13 | R stage 1, at the kept E2E sentence | the diff has a user flow that crosses screens or depends on a guard | `ui-review.md` "E2E", adds |
| 14 | R PR screenshots, third answer | `kit-pr-assets.py ui` prints `ui`, or the `none` answer was overruled | `ui-review.md` "Screenshots", adds |
| 15 | S step 4, and S 4bis-PR after item 3 | `plan.md`'s `## Gate` holds a `Screenshots run:` line | `ui-review.md` "Ship", adds |
| 16 | O Phase 4, after the rows sentence | a frozen case must change and no gate row covers it | `frozen-cases.md`, adds |
| 17 | P step 7, at the rows block | the plan rewrites an existing case of a test-after file | `frozen-cases.md` "Declared rewrites", adds |
| 18 | O Phase 4 routing, O Phase 5 step 2 | `.claude/workflow-routing.yml` says `provider: codex` for the role, `codex --version` succeeds and `--inline-execute` was not given | `codex.md`; Phase 4: adds; Phase 5: replaces the `implementer` bullet, never both |

### Guide shape
First line: the branch it holds, and the prompts that send here. Then the moved text, under one heading per prompt and step. No new rule. `auto.md` names the two other files that hold an `auto` sentence (`frozen-cases.md`, and the exit-2 answer kept in `review.md`), and its "Plan gate" section sends to `frozen-cases.md` "Declared rewrites" when the plan rewrites a test-after case.

## Write chain (sequential)
1. **Pin list, by reading.** Every pin on O, P, R, S whose subject, start or end anchor is in a row above: case id, kind (presence, absence, order, slice), old target, new target. It goes to `proof.md` before any text moves. Three kinds stay green when their text leaves, so running the suite does not find them: absence pins on a whole prompt (PK28.3, AMC24, AMC24.2, AMC25.5b, AMC26.3d, AMC26.8d among them), pins that a pointer line satisfies by itself (PK35.2), slices whose end anchor moves (PK46, PK64).
2. LL cases written, seen red.
3. `orchestrate.md` with `auto.md`, `small.md`, `closing.md`, `fork.md`, `codex.md`, `frozen-cases.md`; pins of the list retargeted. Suite green.
4. `plan.md`. Suite green.
5. `review.md`, `ui-review.md`, `guides/review/tests.md`. Suite green.
6. `ship.md`, `no-remote.md`. Suite green.
7. Installer and doctor cases, green.
8. Citers: every place of research's list resolves; `docs/Claude_Workflows.md`, the audit's lever line.
9. Proof V1 to V4, `proof.md`. Then kit-lint, and the full kit set in the background from the review start.

## Parallel lots (inside this track, same tree)
none — fully sequential: the suite and `auto.md` are shared by every step.

## Track isolation
- Worktree: none, single track. Branch `feat/lean-loop-prompts` from main.
- Shared foundations touched: none.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/commands/loop/orchestrate.md` | Edit | rare branches out, pointers in |
| `.claude/commands/loop/plan.md` | Edit | same |
| `.claude/commands/loop/review.md` | Edit | same |
| `.claude/commands/loop/ship.md` | Edit | same |
| `.claude/guides/loop/auto.md` | Create | `auto`, blocked stop, Contract gate, `Kit release` |
| `.claude/guides/loop/small.md` | Create | small pipeline, end to end |
| `.claude/guides/loop/fork.md` | Create | worktree, kit-local, the contract that follows |
| `.claude/guides/loop/closing.md` | Create | closing check, clean-up after a merge |
| `.claude/guides/loop/no-remote.md` | Create | 4bis-local up to the merge |
| `.claude/guides/loop/ui-review.md` | Create | stage 0, E2E, screenshots |
| `.claude/guides/loop/frozen-cases.md` | Create | the unfreeze queue, declared rewrites |
| `.claude/guides/loop/codex.md` | Create | the two Codex handoffs |
| `.claude/guides/review/tests.md` | Edit | the case added beyond the plan, the drifting assertion |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | LL cases, pins that follow |
| `.claude/hooks/test-install.sh` | Edit | LL8, LL9 |
| `.claude/hooks/test-kit-doctor.sh` | Edit | LL10 |
| `docs/Claude_Workflows.md` | Edit | where the rare branches live |
| `docs/measurements/token-context-audit-2026-12-21.md` | Edit | lever L3 |
| `docs/work/lean-loop-prompts/proof.md` | Create | pin list, sizes, V1 result, cold reader |

Permission widening: none

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
none: no `utils`, `mapper`, `repository` or `services` file in this repo.

### Suite cases
#### `.claude/hooks/test-workflow-contracts.sh`
**Core behaviour**
- [ ] LL1 one case per row of the pointer table: in the slice of its place, the pointer holds its condition's telling words, its guide's path and its effect (`adds`, or `replaces` with what it replaces when that is not the whole step)
- [ ] LL2 each of the eight guides exists, names the prompts that send to it, holds each section a pointer names, and is named by at least one pointer; `auto.md` "Plan gate" names `frozen-cases.md` "Declared rewrites"
- [ ] LL3 for each M row, one telling sentence is absent from the prompt and present in its guide
**Business rules**
- [ ] LL4 the strings `loop-record.py` parses for the Contract gate and `Kit release` are in `auto.md`, character for character; those of the plan go stay in `plan.md`, the `Release` question in `orchestrate.md`
- [ ] LL5 in O Phase 0, the closing pointer comes first, then the small one, then the resume step, then the FEATURE READY check
- [ ] LL6 `moi` stands alone: O holds E1, and P step 7 holds "The rest of this step is the `moi` gate." right after its pointer
- [ ] LL7 the pointers of rows 3, 4 and 5 name `--mode` and not the spec line; those of rows 1 and 2 name the Phase 0 answer of a full entry
- [ ] LL11 the clean-up pointer (row 7) stands in S 4bis-local item 3 and its condition says "with a remote or not"; O step 0 and S 4bis-PR lead to it
**Existing pins**
- [ ] each pin of the pin list reads its new target with the same needle; none is dropped, merged or turned into "in one file or the other". An absence pin whose subject moved reads the new guide **and** still reads the prompt
- [ ] `commands/loop/` still holds 13 files; the skeleton, gate-fence and first-15-lines pins pass untouched

#### `.claude/hooks/test-install.sh`
- [ ] LL8 a fresh install holds the eight guides, for core, `--react-ts`, `--fastapi`, `--supabase` and `--nextjs`, and the manifest lists them
- [ ] LL9 an update of a project installed from the Base delivers them with the four prompts, and keeps its filled `overlays/commands/loop/ship.md`

#### `.claude/hooks/test-kit-doctor.sh`
- [ ] LL10 the doctor reports a `guides/loop/` file that a prompt names and that is missing

**Mutation check, by hand, not kept**, on scratch copies: each pointer line removed; each condition replaced by a narrower one (rows 1, 7, 10); each guide removed; each sentence LL3 reads removed from its guide; each moved absence pin with the forbidden string put into the new guide → red under a case of its own.

### Verification by execution (outside the repo)
- [ ] V1 no obligation lost: a script reads the Coverage rows, splits the Base prompts into sentences and table rows, and checks each one **in the file its row names, with the same number of occurrences**; the rest must be K, in the same prompt. Shown to fail on copies with a sentence removed, a sentence moved to the wrong guide, and one of two identical sentences removed
- [ ] V2 sizes, `wc -lc`: each prompt before and after; the usual pass; the same with a UI diff, and with a waiting handoff; the pass of each branch, prompts plus its guide. Usual pass at least 25 % smaller; the two variants are reported, with the reason if they are under 25 %; no branch more than 5 % larger than today
- [ ] V3 cold reader: 19 situations, each with its right next action written down from the Base texts before the readers run. Usual pass start; resume in `execute`; resume on a blocked record; `auto` spec with research just finished; **story entry, `auto` chosen at Phase 0, research just finished**; **`auto` at the plan gate, `auto.md` read earlier**; `auto` at review with a fix choice; a denied kit write in `auto`; small ticket; merged PR waiting; **forked track merged, with a remote**; kit-local fork; **second pass while the first runs in the main tree**; frozen case wrong in `moi`, and in `auto`; **`auto`, plan with a widening not listed at the Contract gate** (a blocked stop); UI diff at review; no remote, **before the merge and after it** (the clean-up); `critical` ship. One fresh agent gets the Base texts, one the new ones; both start from the four prompts only and say which files they opened. The new texts score at least as well, and each branch's guide was opened when needed and only then
- [ ] V4 the machine-read strings of research's first table are found unchanged, each in the file the plan gives

## Vigilance (carried from research)
- No string read by a hook or a script changes; a wrong one breaks `auto` with no red suite.
- Text no suite pins is protected by V1 only: O "never tell the user to type a command", S third failure, the `Rules` lists of P and S.
- A pointer's condition is checkable at that moment, with a command or a file already read, and stands before the step it serves.
- The condition alone decides the branch; "already read" only saves the reading.
- `critical` text stays in the prompts.
- No bash fence between `### 1. Gates` and its fence in S, and the first `pnpm audit` line does not move.
- The three skeletons stay in their prompts.
- A presence pin that follows a text reads the new file only, never the union.
- No new rule and no softened wording in a moved text; only E1, E2 and E3 are new sentences.
- `docs/measurements/post-quantum-2026-12-26.md` is another subject: never staged. The board's closing line of `addon-security-majors` goes with this pass's commit.
- The 25 % counts UI review and the closing check as rare, on this repo's record: V2 reports both variants (F6).
- After the merge, a guide's sentence that no pin reads can be deleted with every suite green (F10): LL3 reads one per row, the rest is V1's, once.
- `auto` sentences live in `auto.md`, `frozen-cases.md` and R's exit-2 answer: `auto.md` names the two others (F11).
- PK46 starts in kept text and ended in moved text: its new end anchor is in R (F13).

## Plan critic
- completeness: 95
- quality: 93
- surviving blockers: none
- pass 1: seven Majors (pointer conditions too narrow, pin list and V1 too weak); pass 2: two Majors (a "replaces" too wide); pass 3: clear, two Minors taken into the plan.

## Gate
- 2026-12-29 go (user)
- Contract: as written
- Does the closing check leave the prompt? → yes, behind the `grep` condition
- Is `auto` rare enough to leave the prompts? → yes, 16 specs against 37 in `moi`
- Is 25 % a floor or a goal? → a floor for the usual pass; the pass with a UI diff is measured and reported apart

## Acceptance criteria (carried from the entry artifact)
- [ ] 1. A coverage table in the plan lists every obligation, ban, exact command, exact question text and number of the four prompts as they are today, each with its destination: kept, moved (file), or deleted (the path that already says it). Nothing is left without a destination.
- [ ] 2. Each moved branch has one line in the prompt with its condition and its path, placed before the step where the branch acts; no moved file is needed to know that it must be read.
- [ ] 3. The strings a hook or a script reads (gate headers and first lines, record commands, handoff and plan fields, overlay slot names) are unchanged.
- [ ] 4. The size of each prompt before and after is measured the same way and reported in lines and bytes; so is the total read by a usual pass, and by a pass that takes each moved branch. The usual pass reads at least 25 % less over the four prompts, or the plan says why not. No moved branch makes its own pass read more than 5 % more than today.
- [ ] 5. No existing suite case is dropped or weakened: a pin whose text moved follows it to the new file, and a new case fails when a pointer line or the file it names is missing.
- [ ] 6. No file of the kit cites a section, a step or a file that no longer exists.
- [ ] 7. A fresh install and an update both deliver the new files with the prompts that name them, in every profile, and a project's overlays still apply.
- [ ] 8. A reader with no context, given only the new texts, names the right next action for a set of situations covering the usual pass and each moved branch; the same set, run on today's texts, serves as the reference.
- [ ] 9. All kit suites and kit-lint are green.
