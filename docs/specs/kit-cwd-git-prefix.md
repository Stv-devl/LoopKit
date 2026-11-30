# Spec: kit-cwd accepts plain git commands before a kit script (K4)
Token profile: critical
Validation: auto

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Today `git update-index … && bash .claude/hooks/test-pr-body.sh` is refused by the `kit-cwd` rule, which costs a round trip. A chain of plain `git` commands joined by `&&` before a kit script will pass. Everything that can change the shell's directory still asks.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── shell_targets.py   (~) kit_cwd_rows / note_kit: a git prefix chain counts as "nothing ran before" — vérifié (.claude/hooks/shell_targets.py:695-722)
    ├── prevent-destructive-commands.sh   (~) the kit-cwd deny text names the new allowed form — vérifié (.claude/hooks/prevent-destructive-commands.sh:1044)
    ├── fixtures/_harness/shell-guard.jsonl   (+) new X-rows (pass and ask) — vérifié (X24 rows live there)
    └── fixtures/_harness/shell-guard.jsonl   (~) X24.469 deny → pass (AC1-AC2) — vérifié (.claude/hooks/fixtures/_harness/shell-guard.jsonl:801)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- The `git` prefix: the case actually measured (pr-human-body K4). git is an external program, so it cannot change the parent shell's directory.
- Alternative set aside: any external program (it depends on a complete list of builtins, the ship audit 5 trap), and `;` as a connector (not measured).

### Comment tu testes
1. `git status && bash .claude/hooks/test-pr-body.sh` from the root → no kit-cwd ask.
2. `cd x && git status && bash .claude/hooks/test-pr-body.sh` → still denied (kit-cwd).
3. `git() { cd x; }; git status && bash .claude/hooks/test-pr-body.sh` → still denied.
4. `git -c core.pager=x log && bash .claude/hooks/test-pr-body.sh` → still denied (an option before the subcommand).

## Objective
A kit script run by a relative path passes kit-cwd when everything before it is one or more plain `git` commands joined by `&&`, optionally headed by the existing lone `cd <absolute root> &&`.

## Scope
- IN:
  - `kit_cwd_rows` and its position bookkeeping in `shell_targets.py`;
  - the kit-cwd deny text in `prevent-destructive-commands.sh`;
  - new fixture rows, both pass and ask.
- A **plain git segment** has all of the following:
  - its program word is literally `git` (not a path, not quoted, not `command git` or `env git`);
  - no assignment before it (`GIT_DIR=… git`);
  - no `$`, backtick, `<(`, `>(` or glob anywhere in the segment;
  - no option before the subcommand (`git <subcommand> …`). This rules out `-C`, `--git-dir`, `--work-tree`, `-c`, `--exec-path`, `--config-env` and the rest: `-c core.pager=…` would make git run an arbitrary program;
  - no redirect, except the fd duplications `2>&1` and `>&2`;
  - every connector from the head of the command to the kit script is `&&`.
- OUT:
  - any other program (ls, grep, …);
  - `;`, `||` and `|` before the kit script;
  - a function, alias or `git` defined in the same command (it asks: any segment that is not a plain git segment or the head `cd` breaks the chain);
  - the kit prompts' wording "nothing else before them" stays, since it is stricter than the rule;
  - the existing positions (first segment, `cd <abs root> &&` then the kit) are unchanged.

## Data model
none

## Custom backend
NONE — kit hook change only.

## Front surface
none

## Acceptance criteria
- [ ] `git update-index --chmod=+x x && bash .claude/hooks/test-pr-body.sh` from the project root gets no kit-cwd ask.
- [ ] `git add a && git status && bash .claude/hooks/test-hooks.sh` and `cd <abs root> && git status && bash .claude/hooks/test-hooks.sh` pass kit-cwd.
- [ ] Each of these still gets the kit-cwd deny (it is a deny in every mode, never an ask):
  - `cd sub && git status && bash .claude/hooks/test-hooks.sh`;
  - `git status; bash .claude/hooks/test-hooks.sh`;
  - `git status || bash …`;
  - `git status | bash …`;
  - `GIT_DIR=x git status && bash …`;
  - `command git status && bash …`;
  - `/usr/bin/git status && bash …`;
  - `"git" status && bash …`;
  - `git $(cd x) && bash …`;
  - `git() { cd x; } && git status && bash …`;
  - `ls && bash …`;
  - a git segment from a hook cwd that is not the root or a registered worktree;
  - `git -c core.pager=x log && bash …`, `git --exec-path=x status && bash …`, `git -C sub status && bash …`;
  - `git show HEAD:x > y && bash …`.
- [ ] Every existing kit-cwd row (X24 and later) keeps its verdict, except X24.469 (`git status && bash .claude/hooks/test-hooks.sh` from the root). AC1-AC2 require that row to flip from deny to pass.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint and the rules floor.

## Business logic to cover
- The chain is counted from the head: an optional `cd <abs root>`, then zero or more plain git segments, then the kit script, every connector `&&`.
- A plain git segment is literal: anything the shell could expand or redefine breaks the chain, and so does any option before the subcommand or any redirect other than an fd duplication.
- The directory check is unchanged: the hook cwd, or the `cd` target, must still be the root or a registered worktree.
