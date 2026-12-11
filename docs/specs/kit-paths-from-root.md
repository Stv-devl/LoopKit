# Spec: kit scripts work from a subfolder and over several branches
Token profile: economy
Validation: auto

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Hier (2026-12-10, ecocrew / agencestv / CRMperso) les agents ont pris 6 refus en bouclant `loop-pr-state.sh` sur plusieurs branches, 3 échecs parce que le shell était resté dans un sous-dossier (`backend/`, `frontend/src/...`), et 7 refus en enchaînant `loop-record.py --mode` avec d'autres commandes. Cette passe supprime ces allers-retours sans assouplir aucun garde.

### Ce que ça touche
~~~
LoopKit/
├── .claude/scripts/loop-pr-state.sh          (~) accepte plusieurs branches, une ligne « <branche> <état> » par branche — vérifié (.claude/scripts/loop-pr-state.sh)
├── .claude/hooks/kit-gate-route.py           (~) un chemin relatif docs/work/… se lit depuis la racine de l'arbre git courant — vérifié (.claude/hooks/kit-gate-route.py:548)
├── .claude/hooks/prevent-destructive-commands.sh (~) texte du refus kit-cwd : nomme le dossier courant et la racine à viser — vérifié (:1113)
├── .claude/commands/loop/{plan,review,interface,orchestrate,tracks}.md (~) « seule, dans son propre appel Bash » à côté de loop-record.py --mode ; boucle loop-pr-state remplacée par l'appel multi-branches — vérifié (grep)
└── .claude/hooks/test-hooks.sh, test-gate-route.sh (~) cas ajoutés — hypothèse (emplacement exact des cas)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- multi-branches de loop-pr-state : 6 refus kit-cwd sur des boucles `for b in …` (le garde refuse à raison un script kit dans une boucle).
- racine git pour kit-gate-route : 2 échecs « cannot read docs/work/… » avec le shell dans `backend/`.
- Alternative écartée : autoriser les scripts kit dans une boucle ou une chaîne côté garde — c'est un assouplissement (profil critical) pour un gain identique.

### Comment tu testes
1. Dans un projet installé : `.claude/scripts/loop-pr-state.sh --chain feat/a feat/b` → deux lignes `feat/a <état>` et `feat/b <état>`.
2. `cd backend` puis `python3 /abs/.claude/hooks/kit-gate-route.py route docs/work/<slug>/route-plan-1.json` → la route est lue, pas d'erreur.
3. Lancer `.claude/scripts/loop-pr-state.sh x` depuis `backend/` → le refus kit-cwd cite `backend` et la racine du projet.

## Objective
Kit scripts stop failing for reasons the agent cannot see: several branches in one `loop-pr-state.sh` call, `docs/work/…` paths of `kit-gate-route.py` read from the git root, a kit-cwd deny that names the directories, and prompts that say `loop-record.py --mode` runs alone.

## Scope
- IN :
  - `loop-pr-state.sh [--chain] <branch> [<branch>…]`: one branch keeps today's output exactly (one word); two or more print one line per branch, `<branch> <word>`, in argument order, exit 0. Same per-branch semantics as today;
  - `kit-gate-route.py`: a relative input path that does not exist from the current directory, and that starts with `docs/work/`, is resolved against the top level of the git work tree containing the current directory (a worktree resolves to itself); an absolute path or an existing relative path behaves as today;
  - the kit-cwd deny text (`prevent-destructive-commands.sh`) appends the current directory and the root to aim at (`cd <root> && <command>`) when the hook knows both; the deny condition is unchanged;
  - prompts: every `python3 .claude/hooks/loop-record.py --mode` mention in `.claude/commands/loop/{plan,review,interface,orchestrate}.md` says it runs alone in its own Bash call; `orchestrate.md`/`tracks.md` show the multi-branch `loop-pr-state.sh` form where several handoffs are checked.
- OUT :
  - any new allowed form in the shell guard (no `--help`, no kit script inside a loop or chain);
  - `kit-attempts.py` paths and board unit matching (spec `kit-attempts-board-unit`);
  - the French/implementation comment hook, the TDD hooks, `/tmp` write denials.

## Data model
none

## Custom backend
NONE — kit scripts and prompts only.

## Front surface
none.

## Acceptance criteria
- [ ] `loop-pr-state.sh --chain <one branch>` prints exactly what it prints today (single word); usage errors unchanged (no branch, a branch starting with `-` → exit 2).
- [ ] `loop-pr-state.sh --chain b1 b2` with stubbed `gh` prints `b1 <word>` then `b2 <word>`, each word computed as the single-branch call would; a `-x` argument anywhere → usage, exit 2.
- [ ] `kit-gate-route.py route docs/work/<slug>/route-plan-1.json` run from a subfolder of the repo reads the file at the git top level; from a worktree subfolder it reads the worktree's file; a path missing at both places still fails with `cannot read`.
- [ ] The kit-cwd deny, for a relative kit script run from a subfolder, contains the current directory and the project root; every existing kit-cwd allow/deny case in `test-hooks.sh` keeps its verdict.
- [ ] `grep` over the five prompts finds no `loop-record.py --mode` mention without "alone"; `test-workflow-contracts.sh` and the whole hook suite stay green.

## Business logic to cover
- Multi-branch output: order, per-branch word equal to the single call, one-branch output unchanged.
- Root fallback of kit-gate-route: only for a relative `docs/work/` path missing from cwd; worktree-aware; no change for absolute paths.
- kit-cwd deny text names cwd and root, verdict unchanged.
