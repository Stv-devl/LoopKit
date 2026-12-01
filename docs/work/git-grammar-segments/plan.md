# Plan: the git hook's grammar ask reads git calls, not words   (entry: docs/specs/git-grammar-segments.md · research: docs/work/git-grammar-segments/research.md · design: n/a)
Token profile: critical
Base: 9399a4e

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Le hook git ne te demande plus de confirmation quand les mots add, stage, commit ou switch apparaissent ailleurs que comme sous-commande git (un argument de script du kit, un chemin, un `--grep`). Il demande toujours sur un vrai `git add` / `commit` / `switch` non strict, sur `git worktree add`, et sur un alias qui y mène.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/
│   ├── enforce-git-workflow.sh                   (~) grammar_triggered lit les appels git parsés ; le parseur signale un git caché dans le texte d'un autre programme ; repli sur l'ancien test par mots dès qu'un doute existe
│   └── fixtures/_harness/git-guard.jsonl         (~) G24.01-G24.21 ajoutées ; G14.26, G14.69, G14.126 passent de ask à pass
└── docs/work/kit-cwd-git-prefix/follow-ups.md    (~) le follow-up 6 marqué livré
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- Le repli sur l'ancien test par mots : la règle métier « quand le hook ne peut pas lister les appels git avec certitude, l'ancien déclencheur s'applique ».
- `worktree` déclenche le repli : le critère « `git worktree add` demande toujours » (la ligne parsée ne porte pas le mot `add`).
- `effective_sub` : le critère « un alias qui mène à add/stage/commit/switch demande ».
- Le signal « git caché » du parseur (`timeout 5 bash -c 'git add -A'`, `xgit add -A`, `git -C x` sans sous-commande, `bash <<< 'git add -A'`, un `eval` trop imbriqué) : le critère « un appel git que le parseur ne lit pas demande toujours » et « toute ligne existante garde son verdict ».
- Un argument que git exécute comme commande (`git rebase -x 'git commit --amend' main`) compte comme un appel caché : la demande reste. C'est la réponse proposée à F8, à confirmer au gate.
- Alternative écartée : appliquer `worktree_rule` aux appels directs. Ce serait une ouverture du garde, et tu as choisi « toujours demander ».

### Comment tu testes
1. `git status && python3 .claude/hooks/kit-pr-assets.py commit x` → plus de demande du hook git.
2. `git status && git commit -m x` → la demande « not a plain git call » reste.
3. `git worktree add .claude/worktrees/x -b feat/x` → la demande reste.

## Skips
- DB: SKIP, no data.
- Backend: SKIP, shell hook only.
- Front: SKIP, no UI.
- INTERFACE: SKIP, no screen.

## Write chain (sequential)
1. RED: append G24.01-G24.21 to `git-guard.jsonl` and flip G14.26, G14.69 and G14.126 to `pass` (drop their `reason`). Run the full `bash .claude/hooks/test-hooks.sh`. Expected red: G24.01-G24.04, G24.07 and the three flips. Every other new row must already be green, because it pins today's behaviour. A pin row that is red only on its `reason` substring takes today's reason (the file is not frozen); a pin red on its verdict stops the pass.
2. GREEN, in `enforce-git-workflow.sh`:
   - in the parser (Python heredoc), set `state["loose"]` (Contracts) and print `#loose` just before `#end`;
   - in bash, right after the `#end` strip (`:1938`), read and strip `#loose` into `GIT_LOOSE=1`, both forms (Contracts), before any `PARSED` consumer;
   - add `grammar_uncertain` and the `grammar_word` helper (today's regex);
   - rewrite `grammar_triggered` (Contracts);
   - change the call at `:2516` to `grammar_triggered || return 0`;
   - update the header comment (`:40-48`, `:61-68`) in one or two lines.
3. Gates: full test-hooks, workflow contracts, kit-lint, rules floor.
4. Mark follow-up 6 of `docs/work/kit-cwd-git-prefix/follow-ups.md` shipped.
5. Refactor: none planned.

## Parallel lots (inside this track, same tree)
None: fully sequential.

## Track isolation
- Worktree: none, single track (main tree, branch `feat/git-grammar-segments` from main 9399a4e).
- Shared foundations touched: none (kit hook only).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/enforce-git-workflow.sh | Edit | `grammar_triggered` on parsed rows, with a word fallback |
| .claude/hooks/fixtures/_harness/git-guard.jsonl | Edit | G24.01-G24.21; G14.26, G14.69 and G14.126 → pass |
| docs/work/kit-cwd-git-prefix/follow-ups.md | Edit | follow-up 6 marked shipped |

Permission widening: none

## Contracts
`grammar_word <text>`: today's regex, unchanged.
- `<text>` matches `git($|[^A-Za-z0-9_])`;
- and it matches `(^|[^A-Za-z0-9_])(add|stage|commit|switch)($|[^A-Za-z0-9_])`.

The loose token test: a token matches `(^|[^A-Za-z0-9_])git[ \t]` (a git command line inside one argument). `--exclude-dir=.git` (G14.126) and `src/git.ts` do not match: no blank after `git`.

Parser `state["loose"]` (new key, default False), set in these places only, all inside the per-segment loop of `walk` or inside `parse_git`, never after the loop:
1. `walk`, final branch (`prog` not git, not a shell, not `eval`/`cd`/`pushd`/`popd`): today's exact-`git`-token test sets `unread` (`:1804-1805`); add an `elif` right after it: loose when `os.path.basename(prog)` ends in `git`, or some token of `seg[i:]` matches the loose token test (`timeout 5 bash -c 'git add -A'`, `xargs sh -c …`, `nice -n 5 bash -c …` whose `-n` becomes `prog`; `xgit add -A`).
2. `walk`, shell branch (`:1785-1801`): loose when the branch leaves without handing a `-c` text to `nested` (a non-flag word such as `<<<` or the value of `-O`/`--rcfile` stops the flag scan; or no text follows `-c`) and some token of `seg[i+1:]` is `git`, ends in `/git`, or matches the loose token test (`bash <<< 'git add -A'`, `bash -O extglob -c 'git add -A'`).
3. `walk`, depth cap: loose when an `eval` (`:1781`) or a shell `-c` text (`:1795`) is skipped because `depth >= 3` (`bash -c 'sh -c "eval eval git add -A"'`).
4. `parse_git`, no subcommand (`i >= len(seg)`, `:1697`): loose (G14.138, `git -C <tree>&id add …`).
5. `parse_git`, a call whose subcommand is not in the parser's `READ_SUBS` and one of whose arguments (`seg[i+1:]`) matches the loose token test: loose (F8, proposed answer at the gate: an argument git runs as a command, `rebase -x`, `submodule foreach`, `bisect run`, `filter-branch`, `difftool --extcmd`, counts as a hidden call). G14.26 `git log --grep "git add"` is a `READ_SUBS` call and still passes.

Loose only brings back today's word test, so it can never turn a row that passes today into an ask, and a strict form still passes after the fallback (`grammar_strict` decides). It feeds only `grammar_uncertain`; no other consumer reads it.

The `#loose` strip (bash, inside the trusted branch right after the `#end` strip at `:1938`): `PARSED` is either exactly `#loose` (a line with no row, G14.76) → set `GIT_LOOSE=1` and `PARSED=""`; or ends in `$'\n'#loose` → set `GIT_LOOSE=1` and drop that last line. Both forms are handled; it runs before `:1943`, `FIRST_DIR` `:1947`, `UNREAD` `:1953`, `floor_subs` and the row loop `:2402`.

`grammar_uncertain`: true (0) when any of these holds:
- `PARSE_TRUSTED` is not 1, or `PARSE_FAILED` is 1;
- `GIT_LOOSE` is 1;
- some `PARSED` row's column 1 starts with `?` (`?unread`, `?hidden`, `?fb-add`, `?fb-flags`, `?fb-cap`) or equals `UNPARSABLE`;
- some row's column 3 (`alias_cfg`) is 1;
- `BLANK` holds a `$`, a backtick or a backslash. The parser cannot attribute a word like `git$x` to a call, and a blanked kit argument does not count.

`grammar_triggered` (no argument; it reads `PARSED`, `BLANK`, `BLANK_NORM`):
1. `grammar_uncertain` → return `grammar_word "$BLANK" || grammar_word "$BLANK_NORM"` (today's behaviour).
2. Otherwise, for each `PARSED` row (columns 1 `sub` and 2 `dir`):
   - run `effective_sub "$sub" "$dir"`;
   - a `!` alias (`ALIAS` starting with `!`) → return the word fallback. Defensive only: the row loop at `:2418` asks first on a `!` alias, so no row observes this branch (F4);
   - `sub` not a builtin and `ALIAS` empty (an external `git-<ext>` or an unknown word) → return the word fallback (F5);
   - `EFF_SUB` in add|stage|commit|switch → return 0;
   - `EFF_SUB` = `worktree` → if the word fallback is true return 0, else continue.
3. No row triggered → return 1.

**Review round 1 amendment (2026-12-01, fix batch R1-R8; it supersedes loose item 5 and `grammar_triggered` steps 1-3 above):**
- Parser: every git call whose raw subcommand is not in `READ_SUBS` is loose (replaces item 5's token test); every git call carrying a `-c`/`--config-env` value is loose, whatever its subcommand; a program whose basename starts with `git-` is loose; a shell `-c` whose next word starts with `-` is loose.
- `grammar_uncertain` also holds when `COMMAND` contains a CR.
- `grammar_triggered` = the row trigger OR (`grammar_uncertain` AND the word test). The row trigger reads every row (no early return): `effective_sub` on each row whose sub does not start with `?` and is not `UNPARSABLE`; `EFF_SUB` in add|stage|commit|switch → 0. The worktree, `!` alias and non-builtin branches go: those calls are loose, so the word test decides them as today.
- Effect: the word test is skipped only on a certain line whose every git call is read-only (`READ_SUBS`) with no `-c`; the row trigger only adds asks (aliases).

**Review round 2 amendment (2026-12-01, fix batch N1-N2, plus R12/N5 cleanup and N7 wording):**
- Parser, `parse_git`: a git call carrying any prefix assignment other than `GIT_DIR=` or `GIT_WORK_TREE=` is loose (N1: `GIT_EXTERNAL_DIFF`, `GIT_PAGER`, `env GIT_…=`).
- Parser, `walk`: an assignment-only segment (`i >= len(seg)`) holding any assignment is loose (N1: `GIT_EXTERNAL_DIFF=…; export GIT_EXTERNAL_DIFF; git diff`).
- Parser, `walk`: a segment holding a token that contains `<(` or `>(` is loose (N2: process substitution).
- `grammar_uncertain`'s awk keeps only the `?` arm: `$1 == "UNPARSABLE"` and `$3 == "1"` are dead (N5, R12).
- Effect: the word test is skipped only on a certain line whose every git call is read-only, with no `-c`, no prefix assignment beyond `GIT_DIR`/`GIT_WORK_TREE`, no assignment-only segment and no process substitution.

`grammar_decide`: line `:2516` becomes `grammar_triggered || return 0`. `grammar_strict`, the allow branch and the ask text at `:2546` are unchanged.

Runs under `LC_ALL=C`, as today (`grammar_decide` sets it).

## Test plan (gate — validated by the user before EXECUTE)

Fixture rows in `.claude/hooks/fixtures/_harness/git-guard.jsonl`, run by `run_git_guard_cases` (`test-hooks.sh:1010`):
- `setup` defaults to `plain`, `cwd` to `__FEAT_TREE__` (the fixture repo carries `alias.ci=commit`, `alias.q='!sh -c x'` and `alias.wa='worktree add'`, `test-hooks.sh:431-437`);
- `reason` is a substring of the hook's reason.

These are not TDD-frozen files: no `.tdd-unfrozen` line and no case-hash. `Frozen cases to amend: none`.

#### .claude/hooks/fixtures/_harness/git-guard.jsonl
**Reproduction** (the kit-cwd-git-prefix follow-up 6; red on today's code)
- [ ] G24.01 pass: `git status && python3 .claude/hooks/kit-pr-assets.py commit x`
- [ ] G24.02 pass: `git status && python3 .claude/hooks/kit-gate-route.py diff docs/work/add-login/plan.md fix`

**Core behaviour**
- [ ] G24.03 pass: `git log --grep commit`
- [ ] G24.04 pass: `git diff -- docs/switch.md`
- [ ] G14.26 flips ask → pass: `git log --grep "git add"`
- [ ] G14.69 flips ask → pass: `git diff src/commit.ts`
- [ ] G14.126 flips ask → pass: `grep -rn add --exclude-dir=.git .`

**Business rules: the ask stays** (each reason `not a plain git call`)
- [ ] G24.05 ask: `git status && git commit -m x`
- [ ] G24.06 ask: `git switch main`
- [ ] G24.07 ask: `git ci -m x` (alias.ci → commit; red today: no word matches)
- [ ] G24.08 ask: `git status && git worktree add ../x`
- [ ] G24.09 ask: `git -C __FEAT_TREE__ commit -m y && git status` (AC `git -C x commit -m y && …`)
- [ ] G24.10 ask: `echo $(git commit -m x)` (AC hidden call)
- [ ] G24.11 ask: `eval "git commit -m x"` (AC hidden call)
- Already pinned, not duplicated: G13.15 `git status && git add src/x.ts` (ask), G16.079 `git worktree add .claude/worktrees/x -b feat/x` (ask), G16.078 `git wa .claude/worktrees/x -b feat/x` (pass), G3.01 `git add src/x.ts` (pass, the strict form).

**Edge cases: the fallback keeps the word trigger** (each reason `not a plain git call`)
- [ ] G24.12 ask: `git status && echo $HOME commit`. A `$` makes the line uncertain; the word fallback fires.
- [ ] G24.13 ask: `timeout 5 git status && echo commit`. `?unread` keeps the word fallback.
- [ ] G24.14 ask: `timeout 5 bash -c 'git add -A'`. A git command line in another program's argument: loose.
- [ ] G24.15 ask: `xargs sh -c 'git commit -m x'`. Loose.
- [ ] G24.16 ask: `nice -n 5 bash -c 'git add -A'`. `nice` is a prefix, `-n` becomes the program: loose.
- [ ] G24.17 ask: `git frobnicate commit`. Not a builtin, no alias: the word fallback fires (F5).
- [ ] G24.18 ask: `bash <<< 'git add -A'`. The shell branch never walks the text: loose (F7).
- [ ] G24.19 ask: `bash -O extglob -c 'git add -A'`. `-O`'s value stops the flag scan: loose (F7).
- [ ] G24.20 ask: `bash -c 'sh -c "eval eval git add -A"'`. The second `eval` (bash -c → sh -c → first eval) is skipped at the depth cap: loose (F7).
- [ ] G24.21 ask: `git rebase -x 'git commit --amend' main`. A git argument run as a command: loose (F8, proposed answer).
- G14.76 `xgit add -A` and G14.138 `git -C __FEAT_TREE__&id add src/x.ts` keep their ask through the loose signal (a program ending in `git`; a git call with no subcommand).

**Review round 1 fix batch** (each ask, reason `not a plain git call` unless noted; red at fix-base f18c4e2 unless noted)
- [x] G24.22 ask: `git bisect run git add -A`. Reason `rewrites the work tree`: in the installed fixture the kit rule asks first, so this row does not pin R1 (follow-up N4); green at f18c4e2.
- [x] G24.23 `git for-each-repo --config=maintenance.repo commit -am x`; G24.24 `git rebase -x'git commit --amend' main`; G24.25 `git submodule foreach git add -A` (green at f18c4e2, pins the `READ_SUBS` condition).
- [x] G24.26 `git ci -m "$x"`; G24.27 `git ci -m x && timeout 5 git status`.
- [x] G24.28 `git update-index --add .env.local`; G24.29 `git commit-tree HEAD^{tree} -m x`; G24.30 `git notes add -m x`.
- [x] G24.31 `git frobnicate && git ci -m x`.
- [x] G24.32 `git -c diff.external='git commit -am x #' diff`; G24.33 `git -c core.fsmonitor='git add -A #' status`.
- [x] G24.34 `git rebase -x "gi''t commit --amend" main`.
- [x] G24.35 setup `nopy`: `git frobnicate commit` (green at f18c4e2, pins the parser-absent arm).
- [x] G24.36 `/usr/lib/git-core/git-commit -m x`; G24.37 `bash -c -- 'git commit -am x'`; G24.38 `echo x` CR `#; git commit -m x`; G24.39 `git wa .claude/worktrees/x -b feat/y && git ci -m y` (green at f18c4e2, pins the row trigger).

**Review round 2 fix batch** (each ask, reason `not a plain git call`)
- [x] G24.40 `GIT_EXTERNAL_DIFF='git add -A; true' git diff`
- [x] G24.41 `env GIT_EXTERNAL_DIFF='git commit -am x #' git diff`
- [x] G24.42 `GIT_EXTERNAL_DIFF='git add -A; true'; export GIT_EXTERNAL_DIFF; git diff`
- [x] G24.43 `git diff <(git commit -am x)`
- [x] G24.44 `git log -p <(git add -A)`
- [x] G24.45 `bash run.sh git add -A` (green before: pins the bare `git` token arm, R12)

Every existing row keeps its verdict (AC), including those that need the fallback:
- G14.72 `git$x add -A`;
- G14.76 `xgit add -A`, G14.138 `git -C __FEAT_TREE__&id add src/x.ts`;
- G14.90;
- G14.125 `xargs git`;
- G14.23 and G9.14 `timeout 5 git …`;
- G13.29 `bash -c 'git add …'`;
- G16.050-G16.054, G16.078 and the worktree rows G14.70, G16.079, G17.75, G22.115.2, G22.116, G22.117, G22.129.

### Test-after
None: the rows above are the whole proof. They run in the full suite.

## Vigilance (carried from research)
- Every "not read with certainty" signal keeps the word trigger: `PARSE_TRUSTED=0`, `PARSE_FAILED`, `UNPARSABLE`, `?unread`, `?hidden`, `?fb-*`, `alias_cfg=1`, a `$`, a backtick or a backslash in `BLANK`. `?unread` alone does not set `PARSE_FAILED`.
- Column 1 is the raw subcommand. The check must go through `effective_sub`, and a `!` alias falls back.
- `git worktree add` keeps its ask through the `worktree` fallback; an alias to `worktree add` (G16.05x) keeps its own rule.
- `BLANK_NORM` (`gi"t" add`) stays in the fallback.
- The ask text at `:2546` is unchanged; rows match it by substring.
- `effective_sub` sets the globals `EFF_SUB` and `ALIAS`. They are reset per row and must not leak a wrong value into a later check (`grammar_decide` is the last decision).
- The `#loose` line is stripped before every `PARSED` consumer (`FIRST_DIR` awk, the row loop at `:2402`, `floor_subs`, the gh scans): a `#loose` read as a row would reach `effective_sub` and ask on a missing dir.
- `state["loose"]` never touches `unread`, `capped` or the fallback rows: it adds no `?fb-*` row and changes no other ask.
- The loose token test needs a blank after `git`: `--exclude-dir=.git` (G14.126) and a path like `src/git.ts` stay plain arguments.
- The full test-hooks run takes about 25 min.

## Acceptance criteria (carried from the entry artifact)
- [ ] `git status && python3 .claude/hooks/kit-pr-assets.py commit x` gets no grammar ask.
- [ ] `git status && python3 .claude/hooks/kit-gate-route.py diff docs/work/add-login/plan.md fix` gets no grammar ask.
- [ ] `git log --grep commit` and `git diff -- docs/switch.md` get no grammar ask: the subcommand is log or diff.
- [ ] Each of these still gets the grammar ask (or the deny the hook gives today):
  - a real `git add`, `git stage`, `git commit` or `git switch` call in a chain, or one that is not in a strict form;
  - `git -C x commit -m y && …`;
  - a git call the parser cannot read (an unclosed quote, a hidden call such as `$(git commit)` or `eval "git commit"`), whenever it holds those words.
- [ ] `git worktree add …` still gets the grammar ask (G14.70, G16.079, G17.75, G22.115.2, G22.116, G22.117, G22.129 keep their verdict).
- [ ] A repo alias that resolves to add, stage, commit or switch (`git ci` with `alias.ci=commit`) gets the grammar ask. A `!` shell alias falls back to the word trigger.
- [ ] Every strict form that passes today still passes. Every existing git-guard and shell-guard row keeps its verdict, except G14.26, G14.69 and G14.126, which flip from ask to pass: the four words appear there only as arguments.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint and the rules floor.

## Plan critic
- pass 1 (2026-11-30): completeness 68, quality 52. F1 Critical, F2 and F3 Major: all demonstrated, verified on the main thread 2026-12-01 (`walk` `:1806` tests only an exact `git` token; `nice` is a prefix so `-n` becomes the program; `parse_git` `:1697` emits no row without a subcommand; no fixture row for the three F3 commands). Route `rewrite`, attempt 1/3.
  - F1 → the parser's `loose` signal + G24.14-G24.16.
  - F2 → option (b), no AC change: G14.76 and G14.138 keep their ask through `loose`.
  - F3 → G24.09-G24.11.
  - Minors: F4 noted as defensive in Contracts; F5 → fallback for a non-builtin without alias + G24.17; F6 → duplicate rows dropped (G13.15, G16.079, G16.078, G3.01 cited), reasons added.
- pass 2 (2026-12-01): completeness 82, quality 74. F1-F6 fixed. F7 Major demonstrated (shell branch and depth cap emit no signal), verified on the main thread (`:1781`, `:1785-1801`) → Contracts loose items 2-3 + G24.18-G24.20. F8 Major interpretation (git arguments run as commands) → route `arbitrate`; proposed answer written in: loose item 5 + G24.21, printed at the gate under `Plan critic, open`. F9 (line ref `:1804-1805`) and F10 (single-line `#loose`) fixed in Contracts. Attempt 2/3.
- pass 3 (2026-12-01): completeness 93, quality 88. F7-F10 fixed; F11 (Pour toi lines) and F12 (G24.20 note) Minors fixed in place. Route `clear` (`route-plan-3.json`), attempt passed.
- completeness: 93
- quality: 88
- surviving blockers: none (F8 interpretation open for the user at the gate)

## Gate
- 2026-12-01 go
- Contract: as written
- OQ1 worktree add → keeps its ask (user, 2026-11-30)
- OQ2 G14.26, G14.69, G14.126 → flip ask → pass (user, 2026-11-30)
- OQ3 aliases → resolved with `effective_sub`; a `!` alias falls back (user, 2026-11-30)
- F8 (plan critic, open) → a git argument run as a command is a hidden call: loose item 5, G24.21
