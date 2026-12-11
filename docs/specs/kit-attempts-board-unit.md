# Spec: kit-attempts marks the board from a story path, from any subfolder
Token profile: economy
Validation: auto

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Le 2026-12-10 dans ecocrew, au 3ᵉ échec d'une revue, `kit-attempts.py fail … --unit "2.3"` a planté : la cellule du board porte le titre complet (`plan cotes-zone-affichage 2.3 — …`). Depuis la PR #49 il ne plante plus, mais la ligne ne passe toujours pas `BLOCKED`. Cette passe fait marcher le marquage avec le chemin de la story, et lit les chemins relatifs depuis la racine quand le shell est dans un sous-dossier.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/kit-attempts.py      (~) --unit accepte la cellule exacte OU le chemin de la story (colonne « Entry artifact ») ; chemins docs/… relatifs lus depuis la racine git — vérifié (.claude/hooks/kit-attempts.py:69-120)
├── .claude/commands/loop/orchestrate.md (~) l'exemple --unit donne le chemin de la story — vérifié (:121)
└── .claude/hooks/test-attempts.sh     (~) cas ajoutés — vérifié (suite existante)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- chemin de story : il est unique dans le board et l'agent l'a toujours en main ; la cellule titre ne l'est jamais exactement.
- racine git : `kit-attempts fail <slug>` et les chemins relatifs échouent quand le shell est dans `backend/`.

### Comment tu testes
1. Board avec la ligne `| plan x 2.3 — titre | docs/stories/x/2.3.md | full | IN LOOP | — |`, 3ᵉ `fail` avec `--unit docs/stories/x/2.3.md` → la ligne passe `BLOCKED — review failed 3x : …`, exit 3.
2. Même commande depuis `backend/` avec des chemins `docs/…` relatifs → même résultat.

## Objective
At the ceiling, `kit-attempts.py fail --board <b> --unit <u>` marks the unit's line when `<u>` is either the exact `Feature / story` cell or the line's entry-artifact path, and its relative `docs/` paths work from a subfolder of the repo.

## Scope
- IN :
  - `--unit` matches a board line when it equals the first cell (today) or the second cell (the entry artifact path); still exactly one line, else the #49 warning and exit 3;
  - the artifact and `--board` paths: relative, starting with `docs/`, missing from cwd → resolved against the git top level of cwd (worktree-aware); then the existing `artifact_allowed`/`board_allowed` checks apply unchanged;
  - `orchestrate.md` names the story path as the `--unit` value.
- OUT :
  - accepting a bare slug in place of the artifact path;
  - loosening `artifact_allowed`/`board_allowed`;
  - `loop-pr-state.sh`, `kit-gate-route.py` (spec `kit-paths-from-root`).

## Data model
none

## Custom backend
NONE — kit hook script.

## Front surface
none.

## Acceptance criteria
- [ ] Third `fail` with `--unit docs/stories/x/2.3.md` on a board whose line has that path in column 2: the line's state cell becomes `BLOCKED — <gate> failed 3x : <reason>`, exit 3.
- [ ] `--unit` equal to the exact first cell still works as today.
- [ ] A path matching two lines (column 1 or 2): #49 warning with count 2, board byte-identical, exit 3.
- [ ] Run from a subfolder with relative `docs/work/<slug>/plan.md` and `--board docs/product/backlog.md`: same result as from the root; a board outside `docs/product/` is still refused with exit 2.
- [ ] Whole `test-attempts.sh` suite green.

## Business logic to cover
- Unit matching on column 1 or 2, exactly-once rule kept.
- Root fallback for relative `docs/` paths, then the unchanged allow checks.
