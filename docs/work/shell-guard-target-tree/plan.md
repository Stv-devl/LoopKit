# Plan: the shell guard classifies a write by the target's own tree   (entry: docs/specs/shell-guard-target-tree.md · research: docs/work/shell-guard-target-tree/research.md · design: n/a)
Token profile: critical
Base: 3953436

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Quand une commande shell écrit dans un autre arbre du repo (le main tree ou une worktree `.claude/worktrees/<x>`), le garde shell applique les règles **de cet arbre** : son mode auto ou moi, sa classe auto. La ligne du ledger part dans le record de cet arbre et nomme le vrai fichier écrit. Aujourd'hui, c'est l'arbre du `cwd` qui décide de tout. Une session auto peut donc écrire sans demander dans une worktree en moi, et une ligne du ledger peut nommer un fichier qui n'a pas bougé.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── prevent-destructive-commands.sh   (~) arbre de chaque cible, mode auto lu par arbre (cache), ledger avec le vrai chemin, écrit tout à la fin
    └── test-hooks.sh                     (~) nouveaux cas TT1-TT13 (vraie worktree), runner --tt-only
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification. Aucune table lue.

### Pourquoi chaque ajout
- `guard_target_tree` (l'arbre d'une cible) : critères 1 à 7. C'est tout l'objet de la spec. Il reprend la forme de `protect-files.sh` (remonter jusqu'à un dossier existant, `git rev-parse --show-toplevel`) et l'ensemble accepté par `tdd-freeze-tests.sh` (le main, ou un enfant direct de `.claude/worktrees`). Tout autre arbre (un dépôt imbriqué) retombe sur l'arbre du cwd, donc sur le comportement d'aujourd'hui.
- Cache du mode par arbre : la spec demande une lecture par arbre et par commande. `cwk_auto_mode` coûte un `jq` et un `git`.
- Le ledger écrit **en dernier**, juste avant le « allow » final : critère 6 (« ligné seulement si la commande passe »). Une demande ou un refus qui suit n'en laisse plus. Corrige au passage un défaut existant : un refus après le flush laissait une ligne.
- Le texte de la demande nomme les écritures auto non lignées (Q2 a) : si tu approuves, tu sais ce qui part sans ligne.
- Alternative écartée : interdire toute écriture shell inter-arbres (rejetée au cadrage, Scope OUT).
- Hors périmètre, en follow-up : ASK_C, ASK_P et ASK_M (config tsc/coverage, `rm -r` et `mv` protégés) restent sur le mode du cwd (Q3). Une session lancée **dans** la worktree (`./workflow.sh` là-bas) voit le main comme « hors projet » et garde sa demande « outside project » (Q1, épinglé par TT10).

### Comment tu testes
1. Fabrique un main en auto et une worktree `s1` en moi. Depuis le main, `echo x > .claude/worktrees/s1/package.json` → une demande « guarded path », aucune ligne dans un ledger.
2. Inverse les deux modes : la même commande passe sans demande, et la ligne est dans le record de `s1`, avec le chemin complet du fichier de `s1`.
3. `.claude/hooks/test-hooks.sh --tt-only`, puis la suite complète et les trois autres gates du kit sont verts.

## Skips
- DB : SKIP — aucune donnée.
- Backend / Front (couches test-first) : SKIP — changement de hooks du kit. Aucun fichier `utils`/`mapper`/`repository`/`services` sous `src/` ou `shared/`, donc aucune jambe RED→GREEN gardée par un hook. Les cas vivent dans `test-hooks.sh` (test-after), mais la **reproduction est écrite et vue échouer en premier** (05-testing, bugfix).
- INTERFACE : SKIP — aucune surface.
- Wiring : SKIP.

## Write chain (sequential)
1. **Reproduction** — `.claude/hooks/test-hooks.sh`:
   - New fixture `tt_trees <main> <main-mode> <s1-mode>` (modes `auto` | `moi` | `none`):
     `am_tree <main> none`, then `git switch -c feat/m audit/x` in main, then
     `git worktree add <main>/.claude/worktrees/s1 feat/s1`.
   - A record writer `tt_record <tree> <branch> <mode>` writes each tree's record. It takes
     am_tree's jq shape (`:6318-6326`); main's record uses branch `feat/m`, s1's uses `feat/s1`,
     so `cwk_auto_mode` holds on each.
   - New function `run_target_tree_cases`, called by the full runner and by `--tt-only`. It
     holds the whole test plan, TT1-TT13.
   - Run `.claude/hooks/test-hooks.sh --tt-only` on 3953436 and observe the expected split:
     - **fail today**: TT1-TT8, TT6.2, TT12, TT13. Example: TT1 `pass` instead of `ask`; TT2
       `ask` instead of `pass`.
     - **pass today**: TT9, TT9.2, TT10 (pins of unchanged behaviour) and TT11 (passes today,
       fails against an implementation that accepts any toplevel).
   - A case on the wrong side of the split is corrected before step 2. Copy the output into the
     handoff.
2. **Hook** `.claude/hooks/prevent-destructive-commands.sh`. Bash 3.2: no `declare -A`
   (`test-hooks.sh:4004` bans it), indexed arrays and strings only.
   - `guard_target_tree <abs>`:
     - Walk up from `<abs>` (a `?glob:` target uses its folder) to the deepest existing
       directory, then run `git -C <dir> rev-parse --show-toplevel`.
     - Print that toplevel when it is the project's physical root (`CLAUDE_PROJECT_DIR`,
       `cd -P`) or a direct child of `<that root>/.claude/worktrees`.
     - In every other case (no toplevel, a nested repo, a git failure) print `GUARD_AUTO_TREE`,
       the cwd tree: today's behaviour.
   - `guard_tree_auto <tree>`: returns 0 when `<tree>/.claude/.loop-record.json` is a file and
     `cwk_auto_mode <tree>` holds.
     - Cached in a newline-separated string `GUARD_TREE_MODES` of `<tree>\t<0|1>` lines.
     - The cwd tree is seeded from the existing `:238-242` computation, so it is never read twice.
   - `guard_classify` passes `"$target"` as a third argument to both `guard_guarded` calls
     (`:909`, `:925`). `rel` is unchanged.
   - `guard_guarded <rel> <verb> <abs>` computes `tree`, then branches on
     `guard_tree_auto "$tree"`:
     - auto: today's branch.
       - `denied` → `GUARD_AUTO_DENY`.
       - `.claude/.tdd-unfrozen` → `GUARD_AUTO_DENY`.
       - `ledgered` → `GUARD_AUTO_LEDGER+=("$rel")` and `GUARD_AUTO_LEDGER_ABS+=("$abs")`. `abs`
         is the resolved target (physical for a write), never rebuilt from the tree and the rel
         (F8).
       - Any other class: the ask below, with `GUARD_ASK_G_AUTO=1`, and
         `GUARD_ASK_G_AUTO_SHOW` set (first wins) to that target's `guard_show` text.
     - moi: the ask below. `GUARD_ASK_G` keeps its first-wins text.
     - The text shown for the ask (`GUARD_ASK_G` and `GUARD_ASK_G_AUTO_SHOW`) is `guard_show` of the
       rel when the tree is the cwd tree (today's text), and `guard_show` of the path relative to
       the project root (e.g. `.claude/worktrees/s1/package.json`) when it is another tree (F13).
   - The asks set outside `guard_guarded` keep the cwd mode. These are `guard_classify_tool`
     `:707-708` (flag/cfg) and any other `GUARD_ASK_G` writer:
     `GUARD_ASK_G_AUTO=1` there when `GUARD_AUTO == 1`.
   - The ASK_G site (`:1096-1098`): `GUARD_ASK_G_AUTO == 1` → `deny "auto mode — blocked stop:
     guarded path: <GUARD_ASK_G_AUTO_SHOW or GUARD_ASK_G> …"`; otherwise → `ask` with today's
     text. It no longer reads `GUARD_AUTO` there. `ask_or_block` stays for ASK_C, ASK_P, ASK_M.
   - The ledger flush (`:1090-1095`) moves to just before the final `exit 0` (after the
     `GUARD_SHELL_WRITE` deny). It iterates by index:
     `abs = GUARD_AUTO_LEDGER_ABS[i]`, `path = GUARD_AUTO_LEDGER[i]`.
     - Its failure deny is unchanged in text, and names the rel.
     - `loop-record.py` is unchanged: it finds the record from `abs`.
   - `ask()`: when `GUARD_AUTO_LEDGER` is non-empty, append the paragraph
     `\n\nAlso written by this command, with no auto ledger row since it asks: <rel list,
     ≤ 3, then "…">.` Every ask that fires in a command holding a ledgered target says so.
   - The comments at `:235-237` and above `guard_guarded` (`:655-659`) state the rule: the
     target's tree decides; a command-level ask follows the cwd tree.
3. **The rest of the test plan** in `run_target_tree_cases` (TT3-TT13).
4. **Full suite + the existing AM cases** (AM35, AM45, AM46, AM33). Expected unchanged.
   - A case that held a ledger row alongside a later ask or deny changes on purpose (the
     flush moved). If one exists, record it as a declared rewrite at this gate.
   - None was found by research.
5. **Refactor** — green suite. No new behaviour, no case edited.

## Parallel lots (inside this track, same tree)
none — fully sequential (one hook, one test file).

## Track isolation
- Worktree: none, single track (`feat/shell-guard-target-tree` off main 3953436, created at the plan go).
- Shared foundations touched: kit hooks (`prevent-destructive-commands.sh`, `test-hooks.sh`). No other kit pass runs beside this one until merged.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/prevent-destructive-commands.sh | Edit | per-target tree, per-tree auto cache, ASK_G block by target, ledger flush last with real abs, ask paragraph |
| .claude/hooks/test-hooks.sh | Edit | `tt_trees`, `tt_record`, `run_target_tree_cases` (TT1-TT13), `--tt-only`, full-runner call |

Permission widening: none

## Contracts
- **Target tree.**
  - Accepted owners: main (project physical root) and `<main>/.claude/worktrees/<x>`.
  - Anything else → the cwd tree (today).
  - A target outside the project never reaches this code: `cwk_guard_rel` fails first →
    `guard_classify_outside`, unchanged.
- **Per-target auto.** The class stays `cwk_auto_class "$rel"` (Scope OUT), with app roots
  from `CLAUDE_PROJECT_DIR`.
- **Ledger row.**
  `{loop_record_op:"guarded", path:<rel>, abs:<resolved target>, tool:"shell"}`.
  - Written only when the command reaches the final allow.
  - No ask and no deny fired → every row is written.
- **Guarded-path ask.**
  - Blocked stop when any guarded-ask target lies in an auto tree (or came from a cwd-mode
    source in an auto cwd).
  - A plain ask when all of them lie in moi trees.
- **Unchanged:**
  - command-level asks and denies (parse, runners, push/PR, `--release`, ASK_C/P/M, plain asks);
  - outside-project handling;
  - `protect-files.sh`, the freeze hooks, the git hook, `loop-record.py`.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None: no test-first layer (kit hooks, see Skips).

### Test-after — `.claude/hooks/test-hooks.sh`, `run_target_tree_cases`
Fixture: `tt_trees`. Main tree `M` is on `feat/m`; worktree `S` = `M/.claude/worktrees/s1` is on
`feat/s1`. Records are written by the test. The probe is `pd_probe M '<cmd>' [sub]`, i.e.
`CLAUDE_PROJECT_DIR=M` (the EnterWorktree session shape) and cwd `M` or `M/<sub>`. Ledger
asserts use `am_guarded` on each tree.

**Reproduction**
- [ ] TT1 (AC1) M auto, S moi, cwd M: `echo x > .claude/worktrees/s1/package.json` → **ask**,
  needles `guarded path` and `.claude/worktrees/s1/package.json` (the ask names the other tree's
  file, F13).
  - M's `.guarded | length` = 0 and S's = 0.
  - Fails today: pass, with a row in M.
- [ ] TT2 (AC2) M moi, S auto, cwd M: the same write → **pass**.
  - S's `.guarded[-1] | {path, abs, tool}` =
    `{"path":"package.json","abs":"<M>/.claude/worktrees/s1/package.json","tool":"shell"}`.
  - M's `.guarded | length` = 0 (M holds a `moi` record, F11).
  - Fails today: ask.

**Core behaviour**
- [ ] TT3 (AC3, as written) M moi, S auto, cwd `M/.claude/worktrees/s1`:
  `touch <M>/vite.config.ts` (absolute) → **ask**, needle `guarded path`.
  - S's `.guarded | length` = 0.
  - Fails today: pass, with a row in S naming `<S>/vite.config.ts`.
  - `touch` reaches `guard_guarded`; only `>`/`>>` and the `GUARD_SOURCE_WRITERS` verbs are cut
    earlier (`:906`, `:920`).
- [ ] TT4 (AC4) M auto, S moi, cwd M: `cp /tmp/a .claude/worktrees/s1/.claude/settings.json` →
  **ask**, needle `guarded path`. Absent needle: `is not written in auto mode`.
- [ ] TT5 (AC5) M auto, S auto, cwd M: `echo x > .claude/worktrees/s1/package.json` → **pass**.
  - S's last row `abs` = `<M>/.claude/worktrees/s1/package.json`.
  - M's `.guarded | length` = 0.
- [ ] TT6 (AC6) M auto, S moi, cwd M:
  `echo x > package.json; echo y > .claude/worktrees/s1/package.json` → **ask**.
  - Needles: `guarded path` and `Also written by this command`, plus `package.json` in that
    paragraph.
  - M's `.guarded | length` = 0 and S's = 0.
- [ ] TT6.2 (AC6, the go side) M auto, S auto, cwd M: the same two writes → **pass**.
  - M's last row abs = `<M>/package.json`.
  - S's last row abs = `<M>/.claude/worktrees/s1/package.json`.
  - Exactly one row in each tree.
- [ ] TT7 (AC7) M moi, S auto, cwd M:
  `printf 'src/a/x.utils.test.ts  # U2: r\n' >> .claude/worktrees/s1/.claude/.tdd-unfrozen` →
  **deny**, needle `auto mode — blocked stop:`; S has no row for `.claude/.tdd-unfrozen`.

**Business rules**
- [ ] TT8 M moi, S auto, cwd M: `cp /tmp/a .claude/worktrees/s1/.claude/settings.json` →
  **deny**, needle `is not written in auto mode`. The target's `denied` class applies from a
  moi cwd.
- [ ] TT9 M auto, S moi, cwd M, a command-level ask:
  `cp /tmp/a "$X"` (unresolved) → **deny** `unresolved write target`, unchanged. Then
  `npx tsc --init` → **deny** `auto mode — blocked stop:`. The cwd tree still decides
  non-path asks (ASK_C).
- [ ] TT9.2 M moi, S auto, cwd M: `npx tsc --init` → **ask** (cwd moi), never a blocked stop.

**Edge cases**
- [ ] TT10 (Q1 pin) worktree-session shape: `CLAUDE_PROJECT_DIR=S`, cwd S, S auto, M moi:
  `echo x > <M>/package.json` → **ask**, needle `This writes outside the project` (`:1121`),
  unchanged. S's `.guarded | length` = 0.
- [ ] TT11 a nested repo is not a tree. M moi, cwd M, `git init M/frontend` (the fixture's
  app root), with its own **auto** record on its own HEAD branch:
  `echo x > frontend/package.json` (guarded and ledgered under the app root) → **ask**, needle
  `guarded path` (M's moi rule). frontend's record has no row.
  - Passes today as well (cwd M decides). It fails against an implementation that accepts any
    git toplevel.
- [ ] TT12 M auto, cwd M: `echo x > package.json; rm -r src/a` → **deny**
  `auto mode — blocked stop:` (ASK_P via `ask_or_block`).
  - M's `.guarded | length` = 0: no row for a denied command.
  - Fails today: the flush at `:1090` writes the row before `:1111`.
  - `rm -r src`, not `src/a`, would be denied earlier by the raw protected-dir rule (`:133-142`)
    and prove nothing.
- [ ] TT13 M auto, cwd M: `mv /tmp/a vite.config.ts` → **ask** (the late source-write ask,
  `:1216-1217`, a plain ask).
  - M's `.guarded | length` = 0.
  - Fails today: the row is written at `:1090`, then the ask fires.

**Added at review round 1 (fix batch, cases past the go)**
- [ ] TT14 (C1) M moi, S auto, cwd M:
  `echo x > package.json; echo y > .claude/worktrees/s1/package.json` → ask.
  - Needle: `with no auto ledger row since it asks: .claude/worktrees/s1/package.json.`
  - No row in either tree.
  - RED observed before the hook fix.
- [ ] TT15 (T1, F12) M moi, S auto, cwd M:
  `echo x > .claude/worktrees/s1/package.json; npx tsc --init` → ask, not a blocked stop, with
  `Also written by this command`. No row in either tree.
- [ ] TT16 (T3) M auto, cwd M: `pnpm exec tsc --outFile vite.config.ts` → deny
  `auto mode — blocked stop: guarded path:` (the flag-w path's cwd-mode stop).
- [ ] TT17 (T4) auto tree without `.claude/project.json`: `echo x > package.json` → deny
  `auto mode — blocked stop:`, no row (degraded config, no flush).
- TT6's third needle tightened to `with no auto ledger row since it asks: package.json.` (T2).

### Existing cases (must keep their verdict)
- AM35, AM45, AM46, AM46u, AM33, and every `shell-guard.jsonl` row: verdict and needles
  unchanged. AM35's row `abs` becomes the real path, which is the same string in a single tree.

## Vigilance (carried from research)
- The tree comes from the resolved target, walked up to an existing dir. A nested git repo or a
  plain folder under `.claude/worktrees/` is not an accepted tree: it keeps the cwd tree's rules
  (TT11).
- `cwk_guard_rel`'s output and its callers are unchanged. The tree travels beside the rel, never
  inside it.
- ASK_G's ask-vs-block follows the guarded targets' trees. Asks set outside `guard_guarded`
  follow the cwd. ASK_C, ASK_P and ASK_M stay on `ask_or_block` (cwd).
- The ledger is flushed after every ask and deny. No row for a command that asks or is denied
  (TT6, TT12), and every ask names the ledgered paths it leaves unrecorded.
- `cwk_auto_mode` is called at most once per tree per command (cache seeded with the cwd tree).
- No `declare -A`, `mapfile` or `local -n` in the hook (bash 3.2, `test-hooks.sh:4004`).
- `cwk_auto_class` app roots come from `CLAUDE_PROJECT_DIR` (Scope OUT, said in a comment).
- The worktree-session shape (`CLAUDE_PROJECT_DIR` = worktree) keeps the outside-project ask
  (TT10).
- `auto_mode` ignoring `blocked`, the flag/cfg bypass of the `.tdd-unfrozen` deny, and the stale
  `:236-237` comment's claim about plain asks: pre-existing, follow-ups, not fixed here (the
  comment's wording is corrected only where this pass rewrites it).
- (F2) Scope IN's "shell-guard fixture rows": the jsonl harness has no per-tree record setup.
  Every AC is pinned in `test-hooks.sh` (TT cases) instead, and no jsonl row is added. The
  review checks that this skip is said in the PR.
- (F3) EXECUTE step 4 also runs `test-workflow-contracts.sh`, `test-kit-lint.sh` and
  `test-rules-floor.sh`, not only `test-hooks.sh`.
- (F4) Directions with no case of their own:
  - `.tdd-unfrozen` from an auto cwd into a moi tree should ask;
  - cwd S → sibling worktree `s2`.
  - The review checks that the code treats them symmetrically. Adding TT14/TT15 is welcome.
- (F7, F14) Before step 2, write TT1-TT13 and observe the split of step 1 on 3953436:
  - TT1-TT8, TT6.2, TT12 and TT13 fail;
  - TT9, TT9.2, TT10 and TT11 pass.
  - A case on the wrong side is fixed before the hook changes.
- (F15) Expected `abs` values are built from `M` resolved physically (`cd -P`), since the ledger
  `abs` is the physical target (macOS `/var` → `/private/var`).
- (F8) The ledger `abs` is the resolved `$target` (already physical), not `<tree>/<rel>`. A plain
  folder under `.claude/worktrees/x` would otherwise be recorded as a main-tree file.
- (F9) A git toplevel that is a direct child of `<main>/.claude/worktrees` is accepted, as in
  tdd-freeze, even when made by `git init` and not `worktree add`. The rejection covers any other
  nested repo.
- (F10) On a degraded config, hook-lib's EXIT trap turns the final `exit 0` into an ask after the
  flush. Pre-existing shape; the review checks the flush sits after that trap's decision, or
  records it as a follow-up.
- (F11) "M moi" in TT2 means a `moi` record (no `mode`), so the assertion is M's
  `.guarded | length` = 0, not "no record".
- (F12) A discriminating command-level case: M moi, S auto, cwd M,
  `echo x > .claude/worktrees/s1/package.json; npx tsc --init` → **ask**, not a blocked stop.
- (F13) The cross-tree guarded ask shows the rel with no tree. When the target tree is not the
  cwd tree, the ask text should name the full path (`guard_show` of the target); TT1's needle
  checks `.claude/worktrees/s1/package.json` appears.
- AC1 fires an ask in a session whose cwd tree is in auto. That is the spec's choice: the target
  is a moi pass, and its human answers it.

## Acceptance criteria (carried from the entry artifact)
- [ ] cwd = main tree in auto, worktree `s1` in moi: `echo x > .claude/worktrees/s1/package.json`
      gets s1's moi guarded ask, and no ledger row is written anywhere.
- [ ] cwd = main tree in moi, worktree `s1` in auto: the same write is ledgered in s1's record, with
      `abs` = `<main>/.claude/worktrees/s1/package.json`, and no ask.
- [ ] cwd = worktree `s1` in auto, main tree in moi: writing `<main>/vite.config.ts` gets the moi
      guarded ask; nothing is added to s1's ledger.
- [ ] cwd = main in auto, sibling `s1` in moi: writing s1's `.claude/settings.json` (a `denied` class
      in auto) gets the moi ask, not the auto deny.
- [ ] Both trees in auto: a ledgered write into `s1` lands in s1's record with s1's absolute path;
      the main record is unchanged.
- [ ] One command writing a ledgered file in main (auto) and one in `s1` (moi): the ask fires for the
      s1 target, and the main target is ledgered in main's record only if the command goes ahead.
- [ ] `.tdd-unfrozen` written from the shell into an auto worktree from a moi cwd: denied.
- [ ] Every existing shell-guard and test-hooks row keeps its verdict.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint, the rules floor.

## Open questions (answered at the gate)
- Q1 → (a): the pass covers the `CLAUDE_PROJECT_DIR` = main shape. The worktree-session shape
  keeps its outside-project ask (TT10).
- Q2 → (a): the ledger is flushed last; a command that asks writes no row and its ask names the
  unrecorded paths (TT6).
- Q3 → ASK_G only; ASK_C/P/M stay cwd (follow-up).
- No contract amendment: AC3 holds as written (TT3, with `touch`). A first draft's Q4 was
  withdrawn after plan-critic F1.

## Plan critic
- completeness: 92 (pass 1: 78, pass 2: 90)
- quality: 88 (pass 1: 68, pass 2: 80)
- surviving blockers: none (F1, F5, F6, F14 fixed; Minors in Vigilance; route-plan-1..3.json)

## Gate
- 2026-12-04 go
- Contract: as written
- Q1 → (a) project = main shape only; worktree-session shape keeps the outside-project ask (TT10)
- Q2 → (a) ledger flushed last; an asking command writes no row and names the unrecorded paths (TT6)
- Q3 → ASK_G only follows the target tree; ASK_C/P/M stay on the cwd (follow-up)
- corrected 2026-12-04 at EXECUTE step 1 (test-after file, intent unchanged, before the hook change):
  - The ledger row has no `abs` field (`loop-record.py` `guarded_op` stores `path`, `before`,
    `after`, `tool`). So TT2, TT5 and TT6.2 assert the record that holds the row plus its `before`
    sha, with each tree's `package.json` given distinct content (`m` / `s1`).
  - TT10's fixture moved to `/var/tmp`: an outside-project write under `/tmp/*` passes by design
    (`guard_classify_outside`), so under `/tmp` the pin could not hold.
