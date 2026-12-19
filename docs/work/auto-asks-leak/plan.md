# Plan: auto-asks-leak   (entry: docs/specs/auto-asks-leak.md · research: docs/work/auto-asks-leak/research.md · design: n/a)
Token profile: critical
Base: 72d07eda698151b4d874ce01f9ccd54727c63440

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
En mode auto, plus aucune question ne te parvient entre le GO et la PR : chaque demande d'un hook du
kit (shell guard, fichiers protégés, config illisible, hooks Python de l'addon FastAPI) devient un arrêt
bloqué. Avant le GO, les lectures git qu'un agent lance après un `cd` dans son propre arbre (le
`git grep` de l'explorer) ne demandent plus rien.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/
│   ├── prevent-destructive-commands.sh   (~) toutes ses demandes passent par un seul point qui bloque en auto
│   ├── protect-files.sh                  (~) fichier protégé d'un arbre moi écrit depuis une session auto → arrêt bloqué
│   ├── tdd-freeze-tests.sh               (~) config illisible en auto → arrêt bloqué
│   ├── enforce-architecture.py           (~) idem
│   ├── hook-lib.sh                       (~) le secours sans jq ne redemande plus quand l'auto est prouvé
│   ├── enforce-git-workflow.sh           (~) `git grep` / `git remote get-url|-v` en lecture après un cd dans son propre arbre ; `-C <racine>` accepté
│   ├── test-hooks.sh                     (~) nouveaux cas + 7 cas existants qui passent de demande à arrêt bloqué
│   └── test-workflow-contracts.sh        (~) épingle la ligne « Command shape » des 7 agents et le texte d'orchestrate
├── addons/fastapi/hooks/
│   ├── tdd_py_lib.py                     (~) config illisible / plantage en auto → arrêt bloqué
│   ├── enforce-backend-layers.py         (~) plantage en auto → arrêt bloqué
│   ├── tdd-freeze-tests-py.py            (~) idem
│   └── tdd-require-red-py.py             (~) idem
├── .claude/agents/                       (~) explorer, plan-critic, reviewer, arbiter, verifier, story-critic, security-auditor : une ligne de forme de commande
└── .claude/commands/loop/orchestrate.md  (~) « les demandes du shell guard sont des arrêts bloqués en auto »
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune base.

### Pourquoi chaque ajout
- Point unique de conversion dans le shell guard : critères 1-2 ; même modèle que le hook git.
- Hooks de l'addon FastAPI : critère 3 (« aucun hook du kit ») — ils sont installés dans EcoCrew.
- `git grep` / `git remote get-url` : critère 4 (les 23 demandes de l'explorer).
- Ligne dans les 7 agents : critère 6.
- Alternative écartée : accepter tout `cd` dans le dépôt (worktrees voisins et sous-modules compris) — c'est un élargissement que la spec exclut ; on exige le même arbre que la session.

### Comment tu testes
1. Dans un dépôt de test avec un record auto : `sed -n "$(echo 1)p" f` → refus « auto mode — blocked stop: », plus de demande.
2. Même commande sans record → la demande habituelle.
3. Sans record : `cd <projet>/frontend/src && git -C <projet> grep -n x -- .` → passe ; `cd <worktree voisin> && git grep x` → demande toujours.

## Skips
- DB : SKIP — aucune base. Backend : SKIP — hooks du kit. INTERFACE : SKIP — aucun écran.
- Test-first TS/Python layers : SKIP — aucun `utils`/`mapper`/`repository`/`services`; the kit's own cycle
  applies: fixture cases first, RED observed on the targeted run, then the hook.
- Codex : SKIP — kit hooks, moi pass, inline.

## Write chain (sequential)
1. Branch: `git switch -c feat/auto-asks-leak main` (alone in its own Bash call). The uncommitted spec,
   board line and work folder ride along.
2. **Shell guard — RED**: append TT18-TT33, TT40-TT42 to `run_target_tree_cases` (`test-hooks.sh`, after
   TT17); run `.claude/hooks/test-hooks.sh --tt-only`. Expected red: TT18-TT29, TT40, TT41 is green today
   (pin of the single sink); TT30-TT33, TT42 pass (pins).
3. **Shell guard — GREEN** (`prevent-destructive-commands.sh`):
   a. `ask()` (`:74`): when `GUARD_AUTO == 1`, `decide "deny" "auto mode — blocked stop: $1"` with no
      `guard_ledger_note` (T2: a denied command writes no row); else today's body.
   b. `ask_or_block()` (`:749`): body becomes `ask "$1"` (one sink, no double prefix, T3).
   c. Verified by the critic: no ask fires before `GUARD_AUTO` is set (`:255-260`) and `decide "ask"`
      occurs once (`:74`); TT41 pins the latter.
   d. The `--release` ask (`:1059`) needs nothing: auto is denied before it (`:1057-1058`, T4).
   e. Header: the auto paragraph at `:249-254` says every remaining ask is a blocked stop on the cwd tree's
      auto record; the per-target classes (denied/ledgered/.tdd-unfrozen) are unchanged.
4. **Existing cases that flip** (gate amendment G1): TT1, TT3, TT4, TT6, TT10, TT13 (and AJ24 at step 6c).
   Each changes its expected verdict from `ask` to `deny` with needle `auto mode — blocked stop:`; TT1 and
   TT4 keep their `guarded path` needle after the prefix and their `tt_guarded` rows; TT4 keeps its second
   assertion (no `is not written in auto mode`); TT6 drops its `Also written by this command` needles and
   keeps `tt_guarded … 0`. Then run the full `test-hooks.sh`: any other flip is reported back to the user
   before it is edited (the critic and verifier swept the auto-record fixtures and found no other).
5. **protect-files — RED → GREEN**: TT34-TT35; in `protect-files.sh` the ask at `:499` (file's own tree moi)
   becomes a blocked stop when the **session** tree (hook input `cwd`, else `CLAUDE_PROJECT_DIR`, resolved by
   `rev-parse --show-toplevel`, exactly as `enforce-git-workflow.sh:175-183`) passes `cwk_auto_mode`.
6. **Degraded config and crash envelopes — RED → GREEN**: the `dg_addon` helper and DG5-DG20 in
   `run_degraded_auto_cases`; then
   a. `tdd-freeze-tests.sh` `notice()` (`:83-89`): in the degraded branch, when `CLAUDE_PROJECT_DIR` is
      absolute and `cwk_auto_mode` passes on it (the `__cwk_exit` rule, `hook-lib.sh:78-80`), emit `deny` with
      reason `auto mode — blocked stop: <CWK_CFG_OUT>`; else today's ask.
   b. `enforce-architecture.py` `done()` (`:218-222`) and the four fastapi emitters share one rule, written
      once per file as a small function `_auto_blocked() -> bool`: resolve `hook-guarded.sh` beside the hook
      file, else `$CLAUDE_PROJECT_DIR/.claude/hooks/hook-guarded.sh`; run
      `bash -c 'source "$1"; cwk_auto_mode "$2"' _ <that file> "$CLAUDE_PROJECT_DIR"` with a 2 s timeout,
      only when `CLAUDE_PROJECT_DIR` is absolute; any failure or absence = not auto (today's ask). On true, the
      emitter prints `deny` with `auto mode — blocked stop: <its reason>`. No re-implementation of the record
      predicate. Emitters (all seven): `enforce-architecture.py done()`; `tdd_py_lib.py` `_ask_if_undecided`
      (`:162-170`), `notice()` (`:1155-1168`), `_crash_envelope` (`:26-40`, PreToolUse branch only — reached by a
      lib importer with no handler of its own, i.e. an older hook beside this lib); and the three hooks that set
      their own `sys.excepthook = _ask_on_crash` before importing the lib: `enforce-backend-layers.py` (`:29-40`),
      `tdd-freeze-tests-py.py` (`:42-53`), `tdd-require-red-py.py` (`:21-32`). In the crash handlers the function
      is local to the file (they run when `tdd_py_lib` may be broken) and is itself wrapped so a failure inside
      it falls back to the raw ask. Health log: `deny` when converted. In an installed project the addon hooks
      sit in `.claude/hooks` beside `hook-guarded.sh` (`install.sh:966-970`), which is the shape the fixtures
      reproduce (below).
   c. `hook-lib.sh` raw fallback (`:87-89`): when `decision` is already `deny`, print the fixed deny
      `auto mode — blocked stop: the project config could not be read` instead of the hard-coded ask
      (F5). AJ24 flips (G1).
7. **Git — RED**: append G15.49a-G15.49w at the **end** of `run_git_foreign_repo_cases` (`test-hooks.sh`, after
   G15.48 and after the block's real `lib` submodule, `:1502-1505`), so the new cases use the real submodule
   `$proj/lib` (F18) and the block's existing linked worktree `$proj/.feat` (`test-hooks.sh:1499`, F20); the cases
   go before the block's `rm -r "$tmp"` (`:1507`). A guard case first asserts `$proj/lib/.git` exists and
   `git -C $proj/lib rev-parse --git-common-dir` lies under `$proj/.git/modules` (F19: a silent `submodule add`
   failure must fail the suite, not make G15.49t green for the wrong reason). Run the block. Expected red:
   G15.49a-G15.49f (ask today); the rest pass (pins).
8. **Git — GREEN** (`enforce-git-workflow.sh`, python walker):
   a. `GREP_SAFE` tables + `grep_read_only(args)`: every option token must be an **exact** member of the
      allowlist (no prefix matching, T6); short clusters are scanned letter by letter against the short
      allowlist; the context letters `A B C m` may end a cluster with digits attached (`-A12`, `-nC3`);
      value-taking options (`-e`, `-A`, `-B`, `-C`, `-m`, `--max-depth`, `--max-count`, `--context`,
      `--after-context`, `--before-context`) consume the next token; after `--` everything is a pathspec;
      positionals are patterns/revs/pathspecs. Allowed: short `n i I w v l L c h H E F G P o q z` + the value
      letters; long `--line-number --ignore-case --word-regexp --invert-match --files-with-matches
      --files-without-match --name-only --count --extended-regexp --fixed-strings --basic-regexp
      --perl-regexp --only-matching --quiet --null --no-color --color=never --heading --break --full-name
      --cached --and --or --not --all-match --column --text` plus the value options. Refused (→ ask): `-O…`,
      `--open-files-in-pager…`, `--no-index`, `--untracked`, `--no-exclude-standard`, `--exclude-standard`,
      `-f`/`--file`, `--textconv`, `--recurse-submodules`, `--threads`, `--color`/`--color=always`, and any
      token not in the allowlist.
   b. `remote_read_only(args)`: `[]`, `["-v"]`, `["--verbose"]`, `["get-url", NAME]`,
      `["get-url", "--push"|"--all", NAME]`, NAME matching `FETCH_NAME_RE` (F14: broader than the spec's
      wording, every form read-only and local). Anything else → not read-only (T9).
   c. `read_only_call` has one caller, inside `proven` (critic-verified; `READ_SUBS` is also read at `:1737`
      for `state["loose"]` only — `grep`/`remote` are **not** added to `READ_SUBS`, so `loose` is unchanged).
      `read_only_call` gains `grep` via (a) and `remote` via (b).
   d. `proven` (`:1768-1771`) becomes:
      `state["cd"] and not (git_dir or work_tree) and not git_env and (directory == base or dash_c_ok)
       and ((read_only_call(sub, args) and cd_proven() and (sub in READ_SUBS or same_tree_cds())
             and (sub in READ_SUBS or not configs)) or root_fetch(...))`, where
      - `dash_c_ok`: the call carried `-C`, every `-C` value was **absolute** (a relative `-C` after a cd keeps
        the ask, T7), `os.path.isdir(directory)`, and `--show-toplevel` of `directory` equals `--show-toplevel`
        of `base`, both non-empty (F11) — a sibling worktree or submodule `-C` keeps the ask (T8);
      - `same_tree_cds()`: every cd dir's realpath `--show-toplevel` equals base's, both non-empty — applied to
        the new subs only, so `grep`/`remote` never pass after a cd into a sibling worktree or submodule (F2),
        while `READ_SUBS` keep today's `cd_proven` verdict;
      - `not configs`: no `-c key=value` global on a new sub (F13); `READ_SUBS` unchanged;
      - `not git_env`: any `GIT_*` prefix keeps the ask (T10; newly asks for `GIT_PAGER=cat git log` after a
        cd — accepted tightening).
      `parse_git` records whether each `-C` was absolute (a new local, no new shared state key).
   e. Header line about the cd rule names grep/remote, the own-tree requirement and the `-C <own tree root>` form.
9. **Agents + docs — RED → GREEN**: PK76-PK78 in `test-workflow-contracts.sh` (after PK75); run it red; then
   the 7 agent lines and `orchestrate.md:65-70`.
10. Full `test-hooks.sh` + `test-workflow-contracts.sh` + every kit suite + `kit-lint.sh` + `/kit:doctor`.
11. Refactor — `ask_or_block` call sites may become `ask` only if the suite stays green and the diff reads
    simpler; no test edited.

## Parallel lots (inside this track, same tree)
none — fully sequential (`test-hooks.sh` is shared by steps 2-8).

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: kit hooks shared by every pass — no other kit pass runs beside this one until merged.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/prevent-destructive-commands.sh | Edit | `ask()` converts under auto; `ask_or_block` → `ask`; header |
| .claude/hooks/protect-files.sh | Edit | `:499` ask → blocked stop when the session tree is auto |
| .claude/hooks/tdd-freeze-tests.sh | Edit | degraded `notice()` ask → blocked stop in auto |
| .claude/hooks/enforce-architecture.py | Edit | degraded `done()` ask → blocked stop in auto |
| .claude/hooks/hook-lib.sh | Edit | raw fallback prints the deny when auto is proven |
| .claude/hooks/enforce-git-workflow.sh | Edit | grep/remote read-only tables; own-tree proof; `-C`; `not git_env`/`configs`; header |
| addons/fastapi/hooks/tdd_py_lib.py | Edit | `_ask_if_undecided`, `notice`, `_crash_envelope` → blocked stop in auto |
| addons/fastapi/hooks/enforce-backend-layers.py | Edit | `_ask_on_crash` → blocked stop in auto |
| addons/fastapi/hooks/tdd-require-red-py.py | Edit | `_ask_on_crash` → blocked stop in auto |
| addons/fastapi/hooks/tdd-freeze-tests-py.py | Edit | `_ask_on_crash` → blocked stop in auto |
| .claude/hooks/test-hooks.sh | Edit | TT18-TT35, TT40-TT42, `dg_addon` + DG5-DG20, G15.49a-w; G1 amendments |
| .claude/hooks/test-workflow-contracts.sh | Edit | PK76-PK78 |
| .claude/agents/explorer.md | Edit | Command shape line |
| .claude/agents/plan-critic.md | Edit | Command shape line |
| .claude/agents/reviewer.md | Edit | Command shape line |
| .claude/agents/arbiter.md | Edit | Command shape line |
| .claude/agents/verifier.md | Edit | Command shape line |
| .claude/agents/story-critic.md | Edit | Command shape line |
| .claude/agents/security-auditor.md | Edit | Command shape line |
| .claude/commands/loop/orchestrate.md | Edit | `:65-70` wording: shell asks are blocked stops in auto |

Permission widening: none

## Contracts
- Blocked-stop reason prefix, byte for byte: `auto mode — blocked stop: ` then the original ask text
  (as `enforce-git-workflow.sh:184`).
- Auto source: the **cwd/session tree** record via `cwk_auto_mode` (shell guard `GUARD_AUTO`, protect-files
  session tree); degraded and crash paths: `CLAUDE_PROJECT_DIR` (the existing `__cwk_exit` rule, known limit
  F12). Per-target classes (denied / ledgered / `.tdd-unfrozen`) unchanged.
- Agent line, identical in the 7 files (`> ` where the neighbouring line is a blockquote, bare in
  `plan-critic.md`):
  `Command shape: absolute paths, Read/Grep/Glob to read, \`git -C <project root>\` for git; never a leading \`cd <dir> &&\` (only the lone \`cd <absolute project root> &&\` before a kit script).`
- `orchestrate.md:65-70` new opening: `The shell asks the hook keeps are blocked stops in \`auto\` (nobody answers them): never issue them either:` then the existing list unchanged.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — kit fixtures (`.claude/hooks/test-hooks.sh`, `test-workflow-contracts.sh`)
(Expected values are the hooks' existing reason strings, read from the code, plus the literal prefix
`auto mode — blocked stop:` from `enforce-git-workflow.sh:184`. Commands are the ones that asked in
EcoCrew or existing `shell-guard.jsonl` rows, each probed on 2026-12-19 under an auto record: all `ask`.)

#### Shell guard under auto — `run_target_tree_cases` (`tt_trees <m> auto none`, `pd_probe <m>`)
**Reproduction** (EcoCrew 1.3, 2026-12-18)
- [ ] TT18 auto: `sed -n "$(echo 1)p" f` → deny "auto mode — blocked stop: the shell guard could not parse" (09:37 arbiter).
- [ ] TT19 auto: `pnpm --dir frontend exec playwright test e2e/a.spec.ts --output=<outside dir>` (outside dir as TT10, not under /tmp) → deny "auto mode — blocked stop: This writes outside the project" (10:02 e2e-tester).
**Core behaviour — every ask kind is a blocked stop in auto**
- [ ] TT20 auto: `timeout 5 grep -r KEY .` → deny "auto mode — blocked stop: This read may print a secret".
- [ ] TT21 auto: `pnpm exec vitest 'run` → deny "auto mode — blocked stop: the shell guard could not parse".
- [ ] TT22 auto: `pnpm vitest run --outputFile.json -u` → deny "auto mode — blocked stop: This test run rewrites the snapshots".
- [ ] TT23 auto: `pnpm vitest run --clear-cache` → deny "auto mode — blocked stop: This run deletes Vitest's caches".
- [ ] TT24 auto: `pnpm vitest run --execArgv=--require=./docs/x.cjs` → deny "auto mode — blocked stop:" + "safe-option list".
- [ ] TT25 auto: `pnpm exec tsc -p <outside dir>` → deny "auto mode — blocked stop: This writes outside the project".
- [ ] TT26 auto: `rm -rf docs/work/x` → deny "auto mode — blocked stop: This rm deletes recursively".
- [ ] TT27 auto: `npx prettier --write .` → deny "auto mode — blocked stop: This runs a formatter in write mode".
- [ ] TT28 auto, with the X43 `codegen` setup (project.json codegen entry for `src/types/db.ts`): `supabase gen types > src/types/db.ts` → deny "auto mode — blocked stop: codegen:".
- [ ] TT29 auto, the fixture's hooks copy without `shell_targets.py` (as `run_shell_guard_failure_cases`): `touch docs/a.md` → deny "auto mode — blocked stop: shell guard unavailable".
**Business rules — the same commands outside auto keep asking**
- [ ] TT30 none: `sed -n "$(echo 1)p" f` → ask "could not parse", reason has no "blocked stop".
- [ ] TT31 moi record: same → ask, no "blocked stop".
- [ ] TT32 none: `rm -rf docs/work/x` → ask "deletes recursively", no "blocked stop".
- [ ] TT33 none: `npx tsc --init` → ask "writes a guarded config" (the former `ask_or_block` path), no "blocked stop".
**Edge cases**
- [ ] TT40 auto: `npx tsc --init` → deny whose reason contains `auto mode — blocked stop:` exactly once (T3).
- [ ] TT41 static: `prevent-destructive-commands.sh` contains `decide "ask"` exactly once (inside `ask()`).
- [ ] TT42 none, cwd main: each of the four AC4 commands (rewritten on the fixture's paths) through `pd_probe` → pass (F15: the shell guard does not ask on them either).

#### protect-files under an auto session — `run_target_tree_cases`
- [ ] TT34 `tt_trees <m> auto moi`, session cwd main, Write `<m>/.claude/worktrees/s1/package.json` (moi tree) → deny "auto mode — blocked stop: guarded path".
- [ ] TT35 `tt_trees <m> moi moi`, same write → ask "guarded path", no "blocked stop".

#### Degraded config and crash envelopes — `run_degraded_auto_cases`
Core hooks (DG5-DG8) run from the kit's `.claude/hooks` on an `am_tree <dir> auto|none` fixture (a git tree on
the record's branch, as DG1) with `project.json` removed (as DG1). Addon hooks (DG9-DG20) use a new helper
`dg_addon <dir> <auto|none>`: `am_tree <dir> <mode>` (git tree + record on its branch), `project.json` reduced to
`{"schema_version":2}` (as AJ7/AJ19), and every `addons/fastapi/hooks/*.py` except `test_*`, plus
`.claude/hooks/project_config.py` and `.claude/hooks/hook-guarded.sh`, copied into `<dir>/.claude/hooks`; the
hook runs **from `<dir>/.claude/hooks`** (the installed shape, `install.sh:966-970`) with
`CLAUDE_PROJECT_DIR=<dir>` and the hook input `cwd=<dir>`. A crash case overwrites `<dir>/.claude/hooks/tdd_py_lib.py`
with a stub whose import raises `RuntimeError("stub")`.
- [ ] DG5 auto: `tdd-freeze-tests.sh` on AJ6's identical re-save of `src/a/a.utils.test.ts` → deny "auto mode — blocked stop:".
- [ ] DG6 none: same → ask, no "blocked stop".
- [ ] DG7 auto: `enforce-architecture.py` Write `src/features/a/x.ts` `export const x = 1` → deny "auto mode — blocked stop:".
- [ ] DG8 none: same → ask, no "blocked stop".
- [ ] DG9 auto: `enforce-backend-layers.py` Write `app/api/x.py` `x = 1` (AJ7 shape, `_ask_if_undecided`) → deny "auto mode — blocked stop:".
- [ ] DG10 none: same → ask, no "blocked stop".
- [ ] DG11 auto: `tdd-freeze-tests-py.py` identical re-save of `tests/services/test_a.py` (AJ19 shape, `notice()`) → deny "auto mode — blocked stop:".
- [ ] DG12 none: same → ask, no "blocked stop".
- [ ] DG13 auto, stub lib: `enforce-backend-layers.py` Write `app/api/x.py` → deny "auto mode — blocked stop:" + "two kit versions".
- [ ] DG14 none, stub lib: same → ask "two kit versions", no "blocked stop".
- [ ] DG15 auto, stub lib: `tdd-require-red-py.py` Write `app/services/a.py` → deny "auto mode — blocked stop:" + "two kit versions".
- [ ] DG16 none, stub lib: same → ask "two kit versions", no "blocked stop".
- [ ] DG17 auto, stub lib: `tdd-freeze-tests-py.py` Write `tests/services/test_a.py` → deny "auto mode — blocked stop:" + "two kit versions".
- [ ] DG18 none, stub lib: same → ask "two kit versions", no "blocked stop".
- [ ] DG19 auto, real lib, plus `<dir>/.claude/hooks/old-pre.py` = a hook with no handler of its own that imports `tdd_py_lib` then raises `KeyError("x")` (`_crash_envelope`, PreToolUse branch) → deny "auto mode — blocked stop:" + "two kit versions".
- [ ] DG20 none: same → ask "two kit versions", no "blocked stop".
- [ ] (pins) AJ7 and AJ19 keep running from `addons/fastapi/hooks` with no record and keep their ask unchanged.

#### Git read-only after a cd — `run_git_foreign_repo_cases` (`$proj` project, `$proj/d` subdir, `$proj/sub` foreign repo with fsmonitor marker, `$proj/.feat` sibling worktree, `$proj/lib` real submodule; `git_hook_probe <cmd> <cwd>`, cwd `$proj` unless stated)
**Reproduction** (EcoCrew explorer, 1.4 and 1.7)
- [ ] G15.49a pass: `cd $proj/d && cat x; echo ----; git -C $proj grep -n -E "foo" -- . | head`.
- [ ] G15.49b pass: `cd $proj/d && git grep -n -E "foo" -- .`.
- [ ] G15.49c pass: `cd $proj && git remote get-url origin`.
**Core behaviour**
- [ ] G15.49d pass: `cd d && git grep -n -A12 "x" -- .` (relative cd, attached context digits).
- [ ] G15.49e pass: `cd $proj/d && git remote -v`.
- [ ] G15.49f pass, cwd `$proj/d`: `cd $proj/d && git -C $proj grep x` (the `-C` own-tree proof, F6).
**Business rules — still asks**
- [ ] G15.49g ask "a cd earlier": `cd $proj/sub && git grep x` (foreign repo); marker not created.
- [ ] G15.49h ask "a cd earlier": `cd $proj/d && git -C $proj/sub grep x`; marker not created.
- [ ] G15.49i ask "a cd earlier": `cd $proj/d && git -C .. grep x` (relative `-C` after a cd, T7).
- [ ] G15.49j ask "a cd earlier": `cd "$D" && git grep x`.
- [ ] G15.49k ask "a cd earlier": `cd $proj/d && git grep -O x`.
- [ ] G15.49l ask "a cd earlier": `cd $proj/d && git grep -nO x` (cluster).
- [ ] G15.49m ask "a cd earlier": `cd $proj/d && git grep --open x` (abbreviation of `--open-files-in-pager`).
- [ ] G15.49n ask "a cd earlier": `cd $proj/d && git grep --no-index x`.
- [ ] G15.49o ask "a cd earlier": `cd $proj/d && git remote add a b`.
- [ ] G15.49p ask "a cd earlier": `cd $proj/d && GIT_DIR=$proj/sub/.git git grep x`.
- [ ] G15.49q ask "a cd earlier": `cd $proj/d && git --git-dir=$proj/sub/.git grep y` (AC5 verbatim shape).
- [ ] G15.49r ask "a cd earlier": `cd $proj/d && GIT_PAGER=cat git grep x` (the `not git_env` clause alone, F7).
- [ ] G15.49s ask "a cd earlier": `cd $proj/.feat && git grep x` (sibling worktree, F2).
- [ ] G15.49t0 (guard) `$proj/lib/.git` exists and `git -C $proj/lib rev-parse --git-common-dir` resolves under `$proj/.git/modules` (F19).
- [ ] G15.49t ask "a cd earlier": `cd $proj/lib && git remote -v` (the block's real submodule, F2/F18).
- [ ] G15.49u ask "a cd earlier": `cd $proj/d && git -C $proj/.feat grep x` (`-C` sibling, F6/T8).
- [ ] G15.49v ask "a cd earlier": `cd $proj/d && git -c core.pager=x grep y` (F13).
**Edge cases — today's verdicts kept**
- [ ] G15.49w pass: `cd $proj/.feat && git status` (READ_SUBS keep today's `cd_proven` verdict for a sibling worktree, T8).
- (existing G15.37c keeps "read-only after a cd into a subdir passes"; G15.37f keeps "a write subcommand after the cd asks" for AC5.)

#### Prompt contracts — `test-workflow-contracts.sh`
- [ ] PK76 each of explorer, plan-critic, reviewer, arbiter, verifier, story-critic, security-auditor contains `Command shape: absolute paths, Read/Grep/Glob to read`.
- [ ] PK77 each of the 7 contains ``never a leading `cd <dir> &&` ``.
- [ ] PK78 `orchestrate.md` contains `The shell asks the hook keeps are blocked stops in \`auto\``.

### Test-after
none — the full `test-hooks.sh`, `test-workflow-contracts.sh`, the jsonl harnesses and every kit suite are
the regression net (every existing `shell-guard.jsonl`/`git-guard.jsonl` row runs with no auto record and
keeps its verdict).

**AC → cases**: AC1 → TT18-TT29, TT40, TT41; AC2 → TT18, TT19; AC3 → TT34, DG5, DG7, DG9, DG11, DG13, DG15,
DG17, DG19 (+ the none/moi twins TT30-TT33, TT35, DG6, DG8, DG10, DG12, DG14, DG16, DG18, DG20; AJ24 amended); AC4 → G15.49a-f, TT42; AC5 →
G15.49g-w, G15.37f; AC6 → PK76-PK77; AC7 → step 10 + ship audit.

## Gate amendments to validate (written into `## Gate` on the go)
- G1, existing cases ask → deny (cwd tree in auto): TT1 (`echo x > s1/package.json` from auto main into a moi
  s1), TT3 (`touch <main>/vite.config.ts` from auto s1), TT4 (`cp … s1/.claude/settings.json` from auto main),
  TT6 (two guarded writes, one in a moi s1), TT10 (write outside from auto s1), TT13 (`mv /tmp/a vite.config.ts`
  — the TS-source ask `:1297`, probed), AJ24 (hook-lib raw fallback in an auto tree, F5). Any further flip found
  by the full run comes back to you before it is edited.

## Vigilance (carried from research)
- T1/Q1: the cwd tree decides the blocked stop; per-target classes (denied, ledgered, `.tdd-unfrozen`) and their
  ledger rows unchanged — TT2, TT5, TT6.2, TT7, TT12 still pass untouched.
- T2: no `Also written by this command … since it asks` text on a deny; no ledger row from a denied command.
- T3: no double `auto mode — blocked stop:` prefix (TT40).
- T4: the `--release` ask and its auto deny text unchanged.
- T5: a degraded or crashed hook never silently allows: auto → deny, otherwise ask (DG5-DG20); a failure inside
  `_auto_blocked` falls back to the raw ask.
- T6: grep allowlist exact, unknown → ask, short clusters scanned (G15.49k-m).
- T7: relative `-C` after a cd keeps the ask (G15.49i); T8: a cd or `-C` into a sibling worktree/submodule never
  newly passes (G15.49s-u), `READ_SUBS` keep today's verdict there (G15.49w).
- T9: `git remote` write forms keep asking after a cd (G15.49o).
- T10: any `GIT_*` env after a cd keeps the ask (G15.49r) — newly asks for `GIT_PAGER=cat git log` after a cd (accepted).
- T11: one byte-identical agent line in 7 files; arbiter's kit-script cd rule not contradicted.
- F3: no fixture reaches the "unreadable package-runner call" ask (`:1168`) as its own path; TT41 (single sink)
  covers it statically.
- F4: Q3 → leave `auto-mode.md` as history; Q4 (`git remote add|set-url|remove` pass with no cd) → follow-ups.md.
- F9: ids renumbered past the existing ones (G15.49*, highest existing G15.48; PK76-PK78, highest PK75).
- F18: G15.49t uses the block's real `lib` submodule; the new cases sit after it, so its setup has run.
- F11: `dash_c_ok` and `same_tree_cds` require both toplevels non-empty.
- F12: degraded/crash conversions read auto from `CLAUDE_PROJECT_DIR`, not the command's tree (known limit, as `hook-lib.sh:70-80`).
- F13: `-c key=value` after a cd keeps the ask for grep/remote (G15.49v); `READ_SUBS` unchanged.
- F14: `remote_read_only` accepts bare `remote`, `--verbose`, `get-url --push|--all` beyond the spec's wording (all local reads).
- F15: AC4 commands also pass the shell guard (TT42).
- No change to the push/PR allow forms (`:2330-2400`) and no change to auto write classes.

## Acceptance criteria (carried from the entry artifact)
- [ ] With a valid auto record on `feat/<slug>`, each ask path of `prevent-destructive-commands.sh`
      (parse failure, unreadable package-runner call, guard unavailable, guarded path, snapshot
      rewrite, vitest cache delete, unsafe option, flag target, write outside the project,
      recursive rm, wide formatter, codegen, TS source from shell, secret read, `--release`) returns
      `deny` with a reason opening `auto mode — blocked stop:`; the same inputs with no record, or a
      `moi` record, still return `ask` with today's reason.
- [ ] Replaying the two 1.3 commands (the arbiter's `sed "$(…)"` and the e2e-tester's
      `playwright --output=<outside path>`) under an auto record gives a blocked stop, not an ask.
- [ ] Every other kit hook that can emit `ask` is listed in the research, and under an auto record
      none of them lets an ask reach the user (fixture per hook); `moi` unchanged.
- [ ] With no record, `cd <root>/frontend/src && git -C <root> grep -n -E "x" -- .`,
      `cd <root>/frontend && git grep -n x`, `cd <root>/frontend/src && cat f; git -C <root> grep x`
      and `cd <root> && git remote get-url origin` are allowed with no ask.
- [ ] Still ask: `cd <other repo> && git grep x`; `cd <root>/sub && git -C <other repo> grep x`;
      `cd "$D" && git grep x`; `cd <root>/sub && git grep -O x`; `cd <root>/sub && git grep
      --no-index x`; `cd <root>/sub && git --git-dir=<x> grep y`; `cd <root>/sub && git remote add
      a b`; a write subcommand after the cd; a cd into a sibling worktree or submodule gives today's
      verdict.
- [ ] The seven read-only agent definitions carry the command-shape line; a contract test fails if
      one loses it.
- [ ] Kit suites green (`test-hooks.sh`, `test-workflow-contracts.sh`, `/kit:doctor`), and a
      security audit of the touched hooks at ship finds no Critical.

## Plan critic
- pass 1: completeness 62 / quality 58 — FAIL (F1, F2, F6, F7, F8 confirmed by verifier); rewritten: F1 (addon
  hooks, step 6b, DG9-DG14), F2 (`same_tree_cds`, G15.49s-t), F6 (G15.49f, G15.49u), F7 (G15.49r), F8 (TT1 in
  G1); Minors F3-F15 in Vigilance, F5/F9/F10/F11/F13/F15 applied in place.
- pass 2: completeness 84 / quality 76 — FAIL (F16, F17 confirmed by verifier); rewritten: F16 (the seven
  emitters listed, `tdd-freeze-tests-py.py` added, DG15-DG20 crash cases), F17 (`dg_addon` installed-shape
  fixture on a git tree with record, hooks run from `<dir>/.claude/hooks`); F9 renumbered to G15.49*, F18 real
  submodule.
- pass 3: completeness 92 / quality 88 — CLEAR (F16, F17, F9, F18 fixed); F19, F20 applied in place (vigilance:
  `.feat` worktree reused, cases before `rm -r "$tmp"`, G15.49t0 guard on the real submodule).
- surviving blockers: none
- F19: G15.49t0 fails the suite if the `lib` submodule add silently failed. F20: the sibling worktree is `$proj/.feat`.

## Gate
- 2026-12-19 go (user, moi) — test plan TT18-TT42, DG5-DG20, G15.49a-w (+t0), PK76-PK78 as printed
- Contract: as written
- G1 → go: TT1, TT3, TT4, TT6, TT10, TT13, AJ24 ask → deny under an auto cwd tree
- Q1 (auto session writing a moi-tree guarded file) → blocked stop
- Q2 (protect-files.sh:499 same rule) → yes
- Q3 (auto-mode.md:40) → leave the shipped spec as history; orchestrate.md is the live text
- Q4 (`git remote add|set-url|remove` pass with no cd) → follow-ups.md
- 2026-12-19 review round 3 (user, moi): R24/R25 are pre-existing (unchanged since 72d07ed) → out of scope, separate pass python-hook-input-robustness (board DRAFT, follow-ups.md); the review gate clears on R1-R3 and R23 fixed. Deviation recorded: the same-tree/no -c rule applies to every read-only sub outside `CD_FREE_SUBS = READ_SUBS | {"branch"}` (fail-closed, step 8d's intent); G15.49x pins branch.
