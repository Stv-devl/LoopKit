# Spec: control view (a 3-minute section for the user, in the plan in `moi`, in the spec in `auto`)
Token profile: economy
Validation: moi

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Avant que le code soit écrit, tu lis en 3 minutes ce que la feature touche et
pourquoi. En `moi`, tu le vois au moment de valider le plan. En `auto`, tu le vois
au moment de valider le contrat, et la PR te renvoie vers la même vue.

### Ce que ça touche
```
LoopKit/
└── .claude/
    ├── commands/loop/
    │   ├── spec.md          (~) en auto : écrit la vue, chaque ligne vérifiée ou hypothèse
    │   ├── research.md      (~) en auto : liste les écarts avec la vue, majeurs ou mineurs
    │   ├── orchestrate.md   (~) en auto : le Contract gate affiche la vue et les écarts majeurs
    │   ├── plan.md          (~) en moi : écrit la vue en tête du plan, affichée à la validation
    │   ├── ship.md          (~) la PR porte le lien « Pour toi »
    │   └── small.md         (~) mini-vue dans la spec small, montrée avant ton go
    ├── agents/
    │   ├── plan-critic.md   (~) signale un ajout majeur absent de la vue validée
    │   ├── arbiter.md       (~) refuse cet ajout si aucun critère ne l'exige
    │   └── github.md        (~) ajoute la ligne « Pour toi » au corps de la PR
    └── hooks/
        └── test-workflow-contracts.sh   (~) vérifie que chaque changement est en place
```
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, tables lues : aucune (kit sans base de données).

### Pourquoi chaque ajout
- Vue dans le plan (moi) : tu valides le plan avant le code, c'est ton point de contrôle.
- Vue dans la spec (auto) : le Contract gate est ton dernier arrêt, le plan n'existe pas encore.
- Écarts avec la vue : la vue de la spec est écrite avant la recherche, elle peut se tromper.
- Contrôle par plan-critic et l'arbiter : sans eux, un ajout majeur passerait en silence en auto.
- Lien dans la PR : en auto, tu relis au moment du merge.
- Alternative écartée : un arrêt `BLOCKED` sur écart majeur. Il ferait perdre le mode auto pour la suite.
- Alternative écartée : une vue au niveau de la spec dans les deux modes, à cause des hypothèses en trop en moi.

### Comment tu testes
1. Lance une petite spec en `moi` → à la validation du plan, « Pour toi » s'affiche en premier.
2. Lance une spec en `auto` → la spec contient « Pour toi », et le Contract gate l'affiche avec les écarts majeurs.
3. Ouvre la PR → la ligne `Pour toi :` pointe vers le plan (moi) ou la spec (auto).
4. `bash .claude/hooks/test-workflow-contracts.sh` → tout passe.

## Objective
The user reads, in French and in under 3 minutes, what a feature touches (areas,
tables, routes, dependencies, destructive migration), why each addition exists
and how to test it — at their last control point before the code: the plan gate
in `moi`, the Contract gate in `auto` — and finds the same view linked from the PR.

## Context (verified 2026-11-28 at 70b42c7)
- `moi`: the user stops at the plan gate (`.claude/commands/loop/plan.md` step 7,
  L195-235); the plan skeleton (~L250-366) is written for agents only.
- `auto`: the user's last stop before the merge is the Contract gate
  (`.claude/commands/loop/orchestrate.md` L279-299); the plan is written after
  it and its gate goes to the `arbiter`. The user never sees the plan before the PR.
- `loop-record.py:369-393` parses only the first two lines of the Contract gate
  question (`Contract go — …`, `Validation: auto`): content printed below them is
  free.
- The validation mode is asked in `/loop:spec` step 1, before the spec is
  written, so the spec knows which mode it is written for.
- `plan-critic` already refuses speculative files/layers (Quality, last bullet).
- Source: the user's own mini-spec format (file tree with (+)/(~)/(-), tables
  with per-column status, destructive migration yes/no, one-line justification
  per addition, rejected alternative, verified vs hypothesis, how you test).

## The view — `## Pour toi (lecture 3 min)`, in French
- Header: `Taille : petite | moyenne | grosse · Migration destructive : oui | non | aucune migration`
- `Objectif`: 2 sentences, business language.
- `Ce que ça touche`: ASCII tree, `(+)` nouveau · `(~)` modifié · `(-)` supprimé,
  a short business note per line.
- `Tables`: `Table | Colonne | Statut` (touched tables only; PK/FK and changed
  or read columns; `+ ajout`, `~ modif (avant : …)`, `- suppression`, `lu`), then
  one line on existing data; or `Aucune modification, tables lues : …`.
- `Pourquoi chaque ajout`: one line per new table/column/route/dependency/
  component naming the acceptance criterion requiring it; `Alternative écartée : …`
  when a heavier option was tempting.
- `Comment tu testes`: 2-4 in-app actions with the expected result.

## Scope
- IN :
  - **`moi` — in the plan.** `/loop:plan` writes the view first in
    `docs/work/<slug>/plan.md`; its tree lists exactly the paths of `## Files`.
    Step 7 prints it verbatim first, above the contract and the test plan
    (light, full, BUG).
  - **`auto` — in the spec.** `/loop:spec`, on `Validation: auto`, writes the view
    in `docs/specs/<slug>.md` after a bounded read-only look at the touched code.
    Coarse on purpose: areas (feature folders), tables/columns, routes,
    dependencies, destructive migration — not every file. Each line carries
    `vérifié` (file read, path given) or `hypothèse`.
  - **`auto` — research checks it.** `/loop:research` adds `## Écarts avec la vue`
    to `research.md`: each refuted hypothesis, classed `majeur` (table/column,
    route, dependency, destructive migration, rights/authorization) or `mineur`
    (other); `aucun` when none. Confirmed lines are not repeated.
  - **`auto` — the Contract gate shows it.** Below its two parsed lines, the
    question prints the spec's view verbatim, then the `majeur` gaps, then the
    contract as today. No new stop; the view is amended through the existing
    "Contract amendment" rules.
  - **`auto` — the plan stays inside the view.** `plan-critic` flags any plan
    addition that is `majeur` and absent from the validated view (spec view plus
    research gaps); the `arbiter` decides it with the view as input, and refuses
    one that no acceptance criterion requires — the plan is then rewritten within
    the view. No new stop, no `BLOCKED`.
  - **PR link.** `pr-body.md` carries one line `Pour toi : <path>` — the plan in
    `moi`, the spec in `auto` — within the existing line cap.
  - **`/loop:small` — a mini-view in the small spec.** The small spec template
    (`.claude/commands/loop/small.md`) gains `## Pour toi (lecture 3 min)` with
    three parts only: `### Objectif`, `### Ce que ça touche` (tree of exactly the
    `## Files` paths, `(+)`/`(~)`/`(-)`), `### Comment tu testes`. No `Tables` nor
    `Pourquoi` part: the S2 triggers already route schema, dependency, new screen
    and authorization to `/loop:spec`. It is shown in the step 5 question, before
    go. It parses nowhere: small scripts keep reading `## Files` only.
  - Contract assertions in `.claude/hooks/test-workflow-contracts.sh` for each
    point above.
- OUT :
  - No view in the spec in `moi`, no view in the plan in `auto`.
  - No change to `loop-record.py` nor to the gate headers it parses.
  - No checkbox decisions in files: decisions stay `AskUserQuestion`.
  - No mockup route, no draft-branch push (`/loop:interface` owns the screen).
  - No Mermaid, no artifact page.
  - The full/BMAD entry (stories) is untouched.
  - No change to the small scripts (`small-*.sh`) nor to the S2 triggers.

## Data model
none

## Custom backend
NONE — kit prompt and agent text only.

## Front surface
none (kit files: `.claude/commands/loop/{spec,research,plan,orchestrate,ship,small}.md`,
`.claude/agents/{plan-critic,arbiter,github}.md`,
`.claude/hooks/test-workflow-contracts.sh`)

## Acceptance criteria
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

## Business logic to cover
- The contract suite fails if any of the six prompt changes is removed, or if
  the Contract gate's two parsed lines change.
