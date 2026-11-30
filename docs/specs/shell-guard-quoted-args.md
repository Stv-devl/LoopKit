# Spec: the shell guard stops reading a kit script's quoted argument as a command (K3)
Token profile: critical
Validation: auto

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Une raison passée à un script du kit, par exemple `kit-attempts.py fail … "… gh pr create …"`, ne doit plus être refusée comme si c'était une action sur un PR.
Le garde-fou continue de lire tout ce qui s'exécute vraiment : une commande, une substitution `$(…)`, une chaîne `&&`, un appel `bash -c`.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── enforce-git-workflow.sh            (~) les tests par regex sur toute la ligne (gh pr, gh issue/api, comment, git push) cherchent sur un texte où le contenu entre guillemets d'un appel à un script du kit est masqué — vérifié (.claude/hooks/enforce-git-workflow.sh:2329)
    ├── prevent-destructive-commands.sh    (~) même masquage si ses regex de ligne entière refusent aussi ce cas — hypothèse
    └── test-hooks.sh                      (~) nouveaux cas : faux positifs levés, vraies commandes toujours refusées
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- Masquage du contenu entre guillemets d'un script du kit : le premier critère d'acceptation l'exige.
- Alternative écartée : `--reason-file` dans kit-attempts. Il ne corrige qu'un seul script, et c'est toi qui as choisi le garde-fou plus fin.

### Comment tu testes
1. Lancer `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md review "the gh pr create form was refused"` : pas de refus « acts on a pull request ».
2. Lancer `python3 .claude/hooks/kit-attempts.py fail x review "$(gh pr create …)"` : le refus est toujours là.

## Objective
A quoted argument of a kit script (`.claude/hooks/kit-*.py`, `.claude/scripts/*`, `.claude/hooks/loop-record.py` is out of scope, see Scope) is data to the shell guard. It no longer triggers a git or GitHub ask or deny by its text. Everything the shell actually runs is still judged.

## Scope
- IN:
  - the whole-line regex checks in `enforce-git-workflow.sh` (`gh pr …`, `gh issue|release|repo|api`, `comment`, `git push`, force push, merge/rebase) read a copy of the command in which the contents of each single- or double-quoted argument of a kit-script call are blanked;
  - the same applies to any whole-line check of `prevent-destructive-commands.sh` that research finds refusing a quoted kit-script argument;
  - new hook cases.
- OUT:
  - a double-quoted argument holding `$(`, a backtick, `<(`, or `${`: the shell runs those, so their contents are still read;
  - arguments of any non-kit command (`echo "git push"`, `grep "gh pr create"`) keep today's behaviour;
  - `loop-record.py` and the `--release` literal guard (`LOOP_RECORD_RUN_RE`), which keep reading the whole line;
  - `bash -c`, `sh -c`, `eval` and any interpreter `-c`, whose quoted text is a program;
  - K4 (`cmd && bash <suite>`).

## Data model
none

## Custom backend
NONE: kit tooling.

## Front surface
none

## Acceptance criteria
- [ ] `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md review "reason with gh pr create --base main"` gets no pull-request ask and no `auto mode — blocked stop` deny, in moi and in auto.
- [ ] The same holds for a quoted reason naming `git push`, `gh api`, `gh issue create`, `gh pr comment` or `git merge`, passed to a kit script (`kit-*.py` or `.claude/scripts/*`).
- [ ] A command substitution, backtick, `<(` or `${` inside a double-quoted kit-script argument is still read: `"$(gh pr create …)"` and `` "`git push`" `` still ask in moi, and are denied in auto.
- [ ] A real call after the kit script still asks: `kit-attempts.py … "x" && gh pr create …`, `; git push` and `| gh api …`.
- [ ] A quoted argument of a non-kit command (`echo "gh pr create"`, `bash -c "git push"`) keeps today's decision.
- [ ] `loop-record.py` calls keep today's decision, including a quoted `--release`.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint and the rules floor.

## Business logic to cover
- The blanking keeps the command's shape: words, separators and unquoted text unchanged, only quoted contents emptied.
- What is blanked: the contents of a quoted argument to a kit script, and only those.
- What is never blanked: an expansion inside double quotes, an unterminated quote (fail closed: the line is read whole), another command's arguments, an interpreter's `-c` program.
- After the blanking, every existing ask and deny on a real command keeps its text.
