# Plan: control view (Pour toi)   (entry: docs/specs/plan-control-view.md · research: docs/work/plan-control-view/research.md · design: n/a)
Token profile: economy
Base: 70b42c7

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Avant que le code soit écrit, tu lis en 3 minutes ce que la feature touche et
pourquoi : à la validation du plan en `moi`, au Contract gate en `auto`, à la
question de go en `/loop:small`. La PR te renvoie vers la même vue.

### Ce que ça touche
```
LoopKit/.claude/
├── commands/loop/
│   ├── spec.md          (~) en auto : écrit la vue, lignes « vérifié » ou « hypothèse »
│   ├── research.md      (~) en auto : liste les écarts avec la vue, majeurs ou mineurs
│   ├── orchestrate.md   (~) Contract gate : affiche la vue et les écarts majeurs
│   ├── plan.md          (~) en moi : écrit la vue, affichée en premier à la validation
│   ├── ship.md          (~) le corps de PR porte le lien « Pour toi »
│   └── small.md         (~) mini-vue dans la spec small, montrée avant ton go
├── agents/
│   ├── plan-critic.md   (~) auto : signale chaque ajout majeur absent de la vue validée
│   ├── arbiter.md       (~) auto : accepte ou refuse cet ajout, selon le critère qui l'exige
│   └── github.md        (~) modèle de PR : ligne « Pour toi : » après « Where to look »
└── hooks/
    └── test-workflow-contracts.sh   (~) vérifie chaque changement (PK71)
```
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, tables lues : aucune (kit sans base de données).

### Pourquoi chaque ajout
- Vue dans le plan (moi) : critère 1, tu valides le plan avant le code.
- Vue dans la spec (auto) : critère 2, le Contract gate est ton dernier arrêt.
- Écarts avec la vue : critère 3, la vue de la spec précède la recherche.
- Contract gate qui l'affiche : critère 4.
- plan-critic + arbiter : critère 5, sinon un ajout majeur passe en silence.
- Lien de PR : critère 6.
- Mini-vue small : critère 7, ton seul arrêt avant le merge en voie rapide.
- Alternative écartée : faire bloquer plan-critic sur ces ajouts. Le routeur les renverrait en réécriture puis en BLOCKED, sans jamais passer par l'arbiter.

### Comment tu testes
1. `bash .claude/hooks/test-workflow-contracts.sh` → `workflow contract fixtures: green.`
2. Prochaine feature en `moi` → « Pour toi » s'affiche en tête de la validation du plan.
3. Prochaine feature en `auto` → la spec a « Pour toi », le Contract gate l'affiche.
4. Prochain `/loop:small` → la mini-vue s'affiche dans la question de go.
5. Sa PR → la ligne `Pour toi :` pointe vers le plan (moi) ou la spec (auto).

## Skips
- DB : SKIP — no database.
- Backend : SKIP — kit prompt text only.
- Interface : SKIP — no screen.
- Test-first layers (utils/mapper/repository) : SKIP — none touched; the contract
  suite is the test, written first and observed red (kit pattern, PK blocks).

## Write chain (sequential)
1. Tests — append the PK71 block to `test-workflow-contracts.sh` (cases below);
   run it, observe PK71 red, nothing else red.
2. `plan.md` — skeleton section + write rule + step 7 print (moi) + auto arbiter inputs.
3. `spec.md` — auto-only section in the template + carve-out of L89 / step 2.
4. `research.md` — `## Écarts avec la vue` in the template + read rule L45.
5. `orchestrate.md` — Contract gate print + amendment row.
6. `plan-critic.md` — `Hors vue :` vigilance rule (auto), inputs include spec view + research gaps.
7. `arbiter.md` — `Addition outside the view` decision row + inputs.
8. `github.md`, `ship.md` — `**Pour toi :**` line in the template and the step-2 note.
9. `small.md` — mini-view in the template + step 5 shows it first.
10. Run the suite → green; run `bash .claude/hooks/test-hooks.sh` and
    `bash .claude/hooks/test-small-lane.sh` once (regression).
11. Refactor — wording only, suite green, no assertion edited.

## Parallel lots (inside this track, same tree)
none — fully sequential (one test file asserts every prompt).

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: none (kit prompts; no hook or script code).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/commands/loop/spec.md | Edit | auto view in the spec template, bounded read |
| .claude/commands/loop/research.md | Edit | `## Écarts avec la vue` |
| .claude/commands/loop/orchestrate.md | Edit | Contract gate print, amendment row |
| .claude/commands/loop/plan.md | Edit | moi view in skeleton, gate print, auto inputs |
| .claude/commands/loop/ship.md | Edit | pr-body `Pour toi` note |
| .claude/commands/loop/small.md | Edit | mini-view in the small template, step 5 |
| .claude/agents/plan-critic.md | Edit | `Hors vue :` vigilance rule, inputs |
| .claude/agents/arbiter.md | Edit | view-addition decision |
| .claude/agents/github.md | Edit | `**Pour toi :**` template line |
| .claude/hooks/test-workflow-contracts.sh | Edit | PK71 block |

## Contracts
Exact strings the prompts carry (the PK71 needles):
- Section title, every template: `## Pour toi (lecture 3 min)`; legend:
  `Légende : (+) nouveau · (~) modifié · (-) supprimé`.
- Five parts, in this order, in the plan and spec `## Pour toi` template sections:
  `### Objectif`, `### Ce que ça touche`, `### Tables`, `### Pourquoi chaque ajout`,
  `### Comment tu testes`. Small: `### Objectif`, `### Ce que ça touche`,
  `### Comment tu testes` only.
- plan.md: `written in \`moi\` only`; `its tree lists exactly the paths of \`## Files\``;
  step 7: `prints \`## Pour toi\` verbatim after the parsed block and a blank line`,
  placed before the light-pass `Contract (validated by this go)` print;
  auto arbiter inputs: `the spec's \`## Pour toi\` and research's \`## Écarts avec la vue\``.
- spec.md: `written on \`Validation: auto\` only`; markers `vérifié` / `hypothèse`;
  coarse rule `areas (feature folders), tables/columns, routes, dependencies,
  destructive migration — not every file`; carve-out: `the one read this command does`.
- research.md: `## Écarts avec la vue`; `majeur` kinds `table/column, route,
  dependency, destructive migration, rights`; `aucun` when none.
- orchestrate.md Contract gate: the two parsed lines unchanged and adjacent, then
  `the spec's \`## Pour toi\` verbatim, then research's \`majeur\` gaps`, then
  `Contract (validated by this go)`. Amendment row: `\`Pour toi\` → Phase 1`.
- View additions in `auto` (validated view = spec's `## Pour toi` + research's
  `## Écarts avec la vue`). plan-critic never blocks on them (classes a-d unchanged):
  it reports each `majeur` addition absent from the validated view as `kind:
  vigilance`, Minor, its claim opening `Hors vue :`, naming the acceptance criterion
  that would require it or `aucun`. The route appends it to `## Vigilance` (no
  rewrite, no attempt, never BLOCKED: kit-gate-route.py:324-342).
  plan.md step 7 auto hands every `Hors vue :` line to the arbiter with the spec's
  `## Pour toi` and research's `## Écarts avec la vue`, **one fresh arbiter per
  `Hors vue :` line**, before the test-plan arbiter. arbiter.md decision row
  `Addition outside the view (plan step 7, auto)`, verdict block `kind: decision`,
  `verdict: accept` (a criterion requires it) or `verdict: refuse` (none does: the
  gate's second round rewrites the plan inside the view; a refusal on that second
  round falls under step 7's pre-existing 2-round cap, plan.md:154-155 — no new
  stop is added). Rule string:
  `refuse a \`majeur\` addition no acceptance criterion requires`. Verdicts are
  ledgered (loop-record.py:476-477), so the PR's `Decided without you` lists them.
- github.md: `**Pour toi :** <docs/work/<slug>/plan.md in \`moi\`, docs/specs/<slug>.md in \`auto\`>`
  right after `**Where to look**` (the rendered text holds `Pour toi :`, AC6's
  literal); ship.md step 2: `the \`**Pour toi :**\` line`, filled with the real path
  of the run's mode.
- small.md: the mini-view sits after the header lines (`Base:`), before
  `## Objective`; its tree lists exactly the `## Files` paths; step 5: `shows the
  \`## Pour toi\` section first`.
- Unchanged: `Contract go — docs/work/<slug>/research.md`, `Validation: auto`,
  `Plan go — docs/work/<slug>/plan.md` as first lines; the PK32/AMC10 order; the
  small scripts.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — none (no utils/mapper/repository layer)

### Contract suite — `.claude/hooks/test-workflow-contracts.sh`, block PK71, written first, observed red
**Core behaviour**
- [ ] PK71 plan skeleton holds `## Pour toi (lecture 3 min)` between `Base:` and `## Skips` (in_order on the template section)
- [ ] PK71.2 plan.md says the view is written in `moi` only and its tree lists exactly the paths of `## Files`
- [ ] PK71.3 plan step 7 prints `## Pour toi` verbatim after the parsed block, that instruction comes before `Contract (validated by this go)` in step 7, and `Plan go —` still opens the gate text
- [ ] PK71.4 spec template holds `## Pour toi (lecture 3 min)`, written on `Validation: auto` only, with `vérifié`, `hypothèse` and the coarse rule `not every file`
- [ ] PK71.5 research template holds `## Écarts avec la vue` with `majeur`, `mineur` and the majeur kinds list
- [ ] PK71.6 orchestrate Contract gate: `Validation: auto` < `## Pour toi` < `Contract (validated by this go)` (in_order on the Phase 1 section), and the line right after `Contract go — docs/work/<slug>/research.md` is `Validation: auto`
- [ ] PK71.15 small template holds `## Pour toi (lecture 3 min)` between `Base:` and `## Objective`, with `### Objectif` < `### Ce que ça touche` < `### Comment tu testes` and no `### Tables`
**Business rules**
- [ ] PK71.7 plan-critic reports a `majeur` addition absent from the validated view as `vigilance` opening `Hors vue :`, its inputs name the spec's `## Pour toi` and research's `## Écarts avec la vue`, the rule says `in \`auto\` only`, and the four classes (a)-(d) are unchanged
- [ ] PK71.8 arbiter holds the `Addition outside the view` row with `accept` / `refuse`, `kind: decision`, and the string `refuse a \`majeur\` addition no acceptance criterion requires`; plan step 7's auto inputs name the view and the `Hors vue :` lines, one arbiter per line, and a `refuse` says `rewritten inside the view`
- [ ] PK71.14 each `## Pour toi` template section (plan.md, spec.md) holds `### Objectif` < `### Ce que ça touche` < `### Tables` < `### Pourquoi chaque ajout` < `### Comment tu testes`
- [ ] PK71.9 github template: `**Where to look**` < `**Pour toi :**` < `**Uncertain**`; ship step 2 names the `**Pour toi :**` line
- [ ] PK71.17 github template's `**Pour toi :**` line holds `docs/work/<slug>/plan.md in \`moi\`` and `docs/specs/<slug>.md in \`auto\`` (mode → path mapping)
- [ ] PK71.10 orchestrate amendment rules map `Pour toi` → Phase 1
- [ ] PK71.16 small step 5 shows the `## Pour toi` section first, and small.md says its tree lists exactly the `## Files` paths
**Edge cases**
- [ ] PK71.11 every legend line carries `(+) nouveau · (~) modifié · (-) supprimé` (plan, spec and small templates)
- [ ] PK71.12 no template line inside any `## Pour toi` section starts with `Base:`
- [ ] PK71.13 spec.md L89 carve-out present: `the one read this command does`

### Test-after
- `bash .claude/hooks/test-hooks.sh` green (loop-record parsing; no case added).
- `bash .claude/hooks/test-small-lane.sh` green (small scripts ignore the new section; no case added).

## Vigilance (carried from research)
- The moi Plan gate text still opens with `Plan go —`, nothing between it and the rows block.
- The Contract gate's two parsed lines stay byte-identical and adjacent; the view goes below them.
- The plan's view is written after `## Files` is settled, though printed first; same for small.
- No view line starts with `Base:`.
- plan-critic's view rule is vigilance only (`Hors vue :`), never a class (a)-(d) finding;
  the arbiter alone accepts or refuses it at step 7 — no rewrite loop and no BLOCKED
  through the plan-critic route; only step 7's existing 2-round cap applies.
- F2: the PR line renders `Pour toi :` (AC6 literal), bold key `**Pour toi :**`.
- F3: plan-critic's `Hors vue :` rule applies in `auto` only; a refusal means the plan is rewritten inside the view.
- The `Addition outside the view` verdict is `kind: decision`, one arbiter launch per line.
- spec.md "Don't do the research here" carved out explicitly for the auto view.
- `**Pour toi :**` stays outside the guarded block, the PK32/AMC10 order holds, and the
  PR line carries a real path, never the placeholder.
- The small mini-view stays its own `## ` section (never inside `## Files`) and has no Tables/Pourquoi part.
- No view in the spec in `moi`, none in the plan in `auto`.

## Acceptance criteria (carried from the entry artifact)
- [ ] The plan skeleton holds `## Pour toi (lecture 3 min)` with the five parts and
      the legend; `plan.md` states the view is written in `moi` only and its tree
      lists exactly the paths of `## Files`; step 7 prints it first.
- [ ] The spec template holds the same section, written on `Validation: auto`
      only, coarse, each line marked `vérifié` or `hypothèse`.
- [ ] `research.md`'s template holds `## Écarts avec la vue` with the
      `majeur`/`mineur` split and its list of `majeur` kinds.
- [ ] The Contract gate prints the view and the `majeur` gaps below its two
      parsed lines, which stay unchanged.
- [ ] `plan-critic` flags an unvalidated `majeur` addition in `auto`; the `arbiter`
      refuses it when no acceptance criterion requires it.
- [ ] `pr-body.md` carries the `Pour toi : <path>` line, plan in `moi`, spec in `auto`.
- [ ] The small spec template holds `## Pour toi (lecture 3 min)` with
      `### Objectif`, `### Ce que ça touche` (exactly the `## Files` paths) and
      `### Comment tu testes`, and `/loop:small` step 5 shows it before go.
- [ ] `test-workflow-contracts.sh` asserts each criterion above and passes.

## Plan critic
- completeness: 95
- quality: 91
- surviving blockers: none

## Gate
- 2026-11-28 go
- Contract: amended: /loop:small mini-view (Objectif, Ce que ça touche, Comment tu testes) added to Scope IN, small removed from OUT, AC "small spec template holds the mini-view, step 5 shows it" added — validated as written at this go
- Q1 out-of-view addition → `Hors vue :` vigilance, one arbiter per line, `kind: decision`
- Q2 moi gate view → in the question text after the parsed block and a blank line
- Q3 `Pour toi` amendment → Phase 1
- Q4 PR line → `**Pour toi :**` right after `**Where to look**`, no cap change
- Q5 small mini-view → after `Base:`, before `## Objective`; step 5 shows it first
