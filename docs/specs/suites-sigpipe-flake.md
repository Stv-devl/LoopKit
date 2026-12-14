# Spec: suites-sigpipe-flake — no `producer | grep -q` under pipefail in the kit
Token profile: economy
Validation: auto

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Les suites de tests du kit échouent parfois en CI sans message : une ligne `producteur | grep -q motif` sous `pipefail` tue le producteur par SIGPIPE (code 141) dès que grep a trouvé. On remplace toutes ces lignes par une forme sans tube, et kit-lint refuse d'en écrire de nouvelles.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/test-*.sh            (~) ~65 lignes `| grep -q` réécrites sans tube, dans 9 suites (workflow-contracts 30, kit-doctor 11, install 10, kit-suites 4, small-lane 4, kit-track 2, pr-assets 2, fullset 1, hooks 1) — vérifié (grep sur .claude/hooks/*.sh)
├── .claude/scripts/small-dispatch-check.sh   (~) 1 ligne du même motif — vérifié (grep)
├── .claude/scripts/kit-lint.sh        (~) une étape qui refuse `| grep -q` dans un script sous pipefail — vérifié (.claude/scripts/kit-lint.sh)
└── .github/workflows/kit-ci.yml       (~) peut-être la même étape, si K4a/K4b exigent que kit-lint et la CI restent jumeaux — hypothèse
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table : le kit n'a pas de base de données.

### Pourquoi chaque ajout
- Étape kit-lint : le critère « un nouveau `| grep -q` sous pipefail fait échouer kit-lint ».
- Alternative écartée : `| grep motif >/dev/null` (garde le tube, grep lit tout) — tu as choisi la forme sans tube.

### Comment tu testes
1. Lancer `kit-lint.sh` sur le kit → toutes les étapes `ok`.
2. Ajouter une ligne `printf x | grep -q x` dans une suite sous pipefail → kit-lint échoue et nomme le fichier et la ligne.
3. Relancer les 9 suites → toutes vertes ; la CI de la PR passe.

## Objective
No kit shell script running under `pipefail` pipes a producer into `grep -q`, and kit-lint refuses any new such line, so the kit suites can no longer fail at random with exit 141.

## Scope
- IN : every `… | grep -q…` line (any flag cluster containing `q`, e.g. `-qE`, `-Fq`) in a kit shell script that runs under `pipefail` — the 9 suites under `.claude/hooks/test-*.sh` and `.claude/scripts/small-dispatch-check.sh` — rewritten without a pipe: `grep -q <pattern> <file>` or `grep -q <pattern> <<<"$output"` (output captured first). A kit-lint step that fails on such a line and names file:line; its twin in kit-ci.yml if the existing pinning (test-workflow-contracts K4a/K4b) requires it.
- OUT : scripts not under `pipefail`; other pipe-into-early-exit forms (`| head`, `| grep -m`) — recorded as follow-ups if found; the other board lines (docs-refresh-minors, install-glob-path, whole-tree-staging); any change to what a suite asserts.

## Data model
none

## Custom backend
NONE — kit shell scripts only.

## Front surface
none

## Acceptance criteria
- [ ] No kit shell script under `pipefail` holds a `| grep -q` (any flag cluster with `q`) line: the new kit-lint step reports none on the kit.
- [ ] Adding one such line to a script under `pipefail` makes `kit-lint.sh` exit non-zero, naming the file and line; the same line in a script without `pipefail` does not.
- [ ] Every rewritten suite still asserts the same thing: the 9 suites and kit-lint pass locally, and the PR's CI is green.
- [ ] The rewrite never reintroduces a pipe into `grep -q` (here-string or file argument only).

## Business logic to cover
- The kit-lint step's detection: flags a pipe into `grep` with a `q` flag in a `pipefail` script, ignores the same line in a script without `pipefail`, ignores `grep -q` reading a file or a here-string, and reports file:line.
- A rewritten assertion still fails when its pattern is absent (each suite keeps its red path).
