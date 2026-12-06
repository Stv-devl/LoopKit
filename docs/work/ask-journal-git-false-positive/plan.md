# Plan: Ask journal and git-guard false positive   (entry: docs/specs/ask-journal-git-false-positive.md · research: docs/work/ask-journal-git-false-positive/research.md · design: n/a)
Token profile: critical
Base: dc55891

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Chaque validation manuelle demandée par un hook du kit laisse une ligne `ask` dans le journal
`.claude/.kit-health.jsonl`, et `/kit:doctor` les compte par hook. Les tests du kit n'écrivent plus dans
le vrai journal, et un `grep` dont le motif entre quotes simples contient un `$` ne déclenche plus de validation.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/
│   ├── hook-lib.sh                    (~) logger commun deny|ask ; le filet (trap) journalise ce qu'il imprime
│   ├── prevent-destructive-commands.sh (~) decide() journalise aussi les ask ; préflight nomme le logger
│   ├── enforce-git-workflow.sh        (~) decide() journalise deny et ask ; un `$` entre quotes simples n'est plus « incertain »
│   ├── protect-files.sh               (~) decide() journalise deny et ask ; préflight nomme le logger
│   ├── tdd-freeze-tests.sh            (~) notice() journalise quand elle imprime un ask ; préflight
│   ├── enforce-architecture.py        (~) decide() journalise aussi les ask
│   ├── english-comments.py            (~) commentaire « qui écrit le journal » à jour
│   ├── kit-attempts.py                (~) respecte CWK_HEALTH_LOG=0
│   ├── kit-health.py                  (~) respecte CWK_HEALTH_LOG=0
│   ├── kit-doctor.py                  (~) compte les ask par hook
│   ├── test-hooks.sh                  (~) cas AJ1-AJ24, KH4
│   ├── test-attempts.sh               (~) isolé du vrai journal ; cas HJ1-HJ2
│   ├── test-kit-doctor.sh             (~) cas KD46-KD47
│   └── fixtures/_harness/git-guard.jsonl (~) G24.46-G24.54
├── .claude/commands/loop/review.md    (~) phrase sur le journal (ask en plus de deny)
└── addons/fastapi/hooks/
    ├── tdd_py_lib.py                  (~) logger Python ; deny, notice et filet atexit journalisent
    └── no-any-type-py.py              (~) son deny journalise (copie du logger, il n'importe pas tdd_py_lib)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
| Table | Colonne | Statut |
| --- | --- | --- |
| — | — | — |
Aucune modification, aucune table. Le journal gagne des lignes `event: "ask"` au même format que `deny`.

### Pourquoi chaque ajout
- Aucun fichier nouveau : un logger par langage dans les bibliothèques existantes (`hook-lib.sh`, `tdd_py_lib.py`).
- Journaliser aussi les deny des hooks qui n'en écrivaient pas (git, protect-files, FastAPI) : le critère
  « un deny ajoute exactement une ligne deny » vaut alors pour tous.
- Le préflight de chaque hook nomme le nouveau logger : avec un `hook-lib.sh` plus ancien, le hook refuse
  (exit 2) au lieu de planter en exit 127, que Claude Code lit comme « autorisé ».
- Alternative écartée pour git : une borne à gauche sur le mot `git`. Elle laissait passer `xgit add -A`
  et `env -Sgit commit -m x`. Le correctif retenu ne change que la lecture des quotes simples, où bash
  n'étend rien.

### Comment tu testes
1. Dans LoopKit, fais une commande qui demande validation (ex. `rm -r build`), réponds → une ligne
   `"event": "ask"` apparaît en fin de `.claude/.kit-health.jsonl`.
2. `/kit:doctor` → ligne `hook asking most often: …` avec le détail par hook.
3. Lance `bash .claude/hooks/test-attempts.sh` → le vrai journal ne gagne aucune ligne.
4. Lance le `grep -nF '[[ "$msg" == … ]]' …/enforce-git-workflow.sh` → plus de prompt.

## Skips
- DB : SKIP, aucune donnée.
- Backend : SKIP, code de hook du kit.
- INTERFACE : SKIP, aucune surface utilisateur.
- Front test-first layers : SKIP. Aucun fichier `utils`/`mapper`/`repository`/`services` : le code du kit
  se teste par ses suites shell, test d'abord par discipline (RED observé avant le changement).
- Crash envelopes FastAPI (`_crash_envelope`, `_ask_on_crash` ×3) : hors passe si Q5 est pris comme proposé.

## Write chain (sequential)
1. Branch `feat/ask-journal-git-false-positive` off main dc55891.
2. Tests first, all four files, then one run each on the unchanged code; record the failing list:
   - `test-hooks.sh`: new `run_ask_journal_cases` (AJ1-AJ24) + flag `--aj-only` + call in the default run;
     KH4 appended to `run_kit_health_cases`.
   - `fixtures/_harness/git-guard.jsonl`: G24.46-G24.54 (run with `CWK_CASE_PREFIX=G24. test-hooks.sh --drift-only`).
   - `test-attempts.sh`: isolation line at the top + HJ2 then HJ1, last in the file.
   - `test-kit-doctor.sh`: KD46-KD47.
   - Expected failing list on dc55891, exactly: AJ1-AJ7, AJ10-AJ14, AJ19, AJ20, AJ23, AJ24, KH4, G24.46,
     HJ1, KD46, KD47. Pins that already pass: AJ8, AJ9, AJ15-AJ18, AJ21, AJ22, G24.47-G24.54, HJ2.
     A pin that fails on dc55891, or a RED case that passes, stops EXECUTE: the case or its setup is
     wrong, back to the plan gate.
3. `hook-lib.sh`: `cwk_log_health <event> <reason>` (body of today's `cwk_log_health_deny`, `event` from
   `$1`); `cwk_log_health_deny` and `cwk_log_health_ask` become one-line wrappers. `__cwk_exit` logs right
   before printing: the jq branch logs `$decision`; the printf fallback logs `ask` (what it prints).
4. Bash hooks:
   - `prevent-destructive-commands.sh` decide() :57 → `if [[ $decision == deny || $decision == ask ]]; then
     cwk_log_health "$decision" "$reason"; fi`; the same `if` block in `enforce-git-workflow.sh` decide()
     :127 and `protect-files.sh` decide() :84; `tdd-freeze-tests.sh` notice() logs `ask` only in its ask
     branch (:88).
   - Each of the four adds `cwk_log_health` to its preflight `declare -F` list (pd :19, eg :86, pf :41,
     tf :48) and names it in the BLOCKED text.
5. `enforce-architecture.py` decide(): `_log_health_deny` → `_log_health(event, reason)` for deny and ask.
6. `addons/fastapi/hooks/tdd_py_lib.py`: `log_health(event, reason)` (twin of the bash body: switch,
   `CLAUDE_PROJECT_DIR` else cwd, source `hook:<basename of sys.argv[0] without .py>`, `file` "",
   `except OSError: pass`), called in `deny()`, in `notice()`'s ask branch, in `_ask_if_undecided()`.
   `no-any-type-py.py` (does not import tdd_py_lib, :21-27): an inline copy of the same function, called in
   its `deny()` (:72).
7. `kit-attempts.py log_health` and `kit-health.py`: return without writing when `CWK_HEALTH_LOG == "0"`.
8. `kit-doctor.py check_kit_health`: `hook_ask` bucket (`elif source.startswith("hook:") and kind == "ask"`)
   and its Finding `hook asking most often: <h> (<n>x)` with `<h>: <n> ask(s)` lines, after the deny block.
9. `enforce-git-workflow.sh grammar_uncertain` :2508: the test `[[ "$BLANK" == *[\$\`\\]* ]]` becomes
   `blank_has_live_special`, a bash scanner over `$BLANK`, true when:
   - `$BLANK` holds a newline or `<<` (heredocs, multi-line: today's raw test, unchanged), or
   - outside quotes: a `\`, a backtick, a `$` (a `$'` included), or a `#` at word start (start, blank,
     `;`, `&`, `|`, `(`) — a comment's apostrophe must never open a quote;
   - inside double quotes: a `\`, a backtick or a `$` (an apostrophe there opens nothing);
   - inside single quotes: a `\` (keeps `echo 'g\it commit' | sh` asking, critic F10);
   - the line ends inside a quote.
   Inside single quotes only `$` and backtick stop counting. The `$'\r'` test on `$COMMAND` and every
   other clause stay. The hook's "Deliberate limits" header gains one line: a `$` inside single quotes
   piped to a shell the parser does not walk (`echo 'git${IFS}commit' | sh`) is no longer caught by the
   word fallback, the same class as `echo 'g"i"t commit' | sh`, open on dc55891.
10. Prose writer lists: hook-lib.sh comment (:134-142), enforce-architecture.py (:57-58),
    english-comments.py (:66-67), kit-attempts.py (:34-36), kit-health.py (:2-6), kit-doctor.py
    docstring (:1543-1547), `.claude/commands/loop/review.md:225-230`.
11. Run every suite touched + the full `test-hooks.sh` (every git-guard fixture included): green.
    Refactor: none expected, no case edited.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track (branch `feat/ask-journal-git-false-positive` off main dc55891).
- Shared foundations touched: kit hooks shared by every installed project (through install.sh).

## Files
- .claude/hooks/hook-lib.sh
- .claude/hooks/prevent-destructive-commands.sh
- .claude/hooks/enforce-git-workflow.sh
- .claude/hooks/protect-files.sh
- .claude/hooks/tdd-freeze-tests.sh
- .claude/hooks/enforce-architecture.py
- .claude/hooks/english-comments.py
- .claude/hooks/kit-attempts.py
- .claude/hooks/kit-health.py
- .claude/hooks/kit-doctor.py
- .claude/hooks/test-hooks.sh
- .claude/hooks/test-attempts.sh
- .claude/hooks/test-kit-doctor.sh
- .claude/hooks/fixtures/_harness/git-guard.jsonl
- .claude/commands/loop/review.md
- addons/fastapi/hooks/tdd_py_lib.py
- addons/fastapi/hooks/no-any-type-py.py
Permission widening: none

## Contracts
- Journal line, deny and ask alike: `{"ts":"YYYY-MM-DDTHH:MM:SSZ","source":"hook:<name>","event":"deny"|"ask","reason":<text printed>,"file":<path or "">}`.
- The event logged is the decision **printed**: an auto-mode ask turned deny logs `deny` (Q3).
- One printed decision → exactly one line; allow / systemMessage → none.
- `CWK_HEALTH_LOG=0` → no write, for every writer (hooks, kit-attempts.py, kit-health.py).
- A failed append never changes the printed decision or the exit code.
- A hook beside a `hook-lib.sh` without `cwk_log_health` exits 2 with a BLOCKED line naming it.
- Doctor: `ok          health                  hook asking most often: <h> (<n>x)` + `<h>: <n> ask(s)` lines,
  severity OK (informational, never fails the doctor).
- Git guard: a `$` or backtick inside single quotes no longer makes the line uncertain; one call class
  that asked before now passes and is recorded as a deliberate limit (step 9).

## Test plan
Kit suites, no id letter of `05-testing.md` (no test-first layer). Expected values are literals.

### `.claude/hooks/test-hooks.sh` — `run_ask_journal_cases` (flag `--aj-only`)
Helpers:
- `aj_run <hook path> <dir> <input json> [VAR=val…]`: the input JSON carries `cwd: <dir>`; runs the hook
  from `<dir>` with `env -u CWK_HEALTH_LOG CLAUDE_PROJECT_DIR=<dir> CWK_HOOK_TIMING=0` (extra vars
  appended); prints the verdict line, the exit code line, then the output, as `project_hook_probe` does.
- `aj_lines <dir> <event> <source>`: count of journal lines with that event and source whose `ts` matches
  `^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$` (0 when the file is absent).
- `aj_reason <dir> <event> <source> <needle>`: true when that line's `reason` contains `<needle>`.
Trees: `pv_project` (config present) unless the case says otherwise; `am_tree none|auto`; `make_seed_repo`;
`pv_addon_project`. Every tree has `<dir>/.claude/` before the run. Each case asserts the verdict, the line
count(s), and the reason needle named.

**Core behaviour — each ask-emitting hook journals its ask**
- [ ] AJ1 prevent-destructive (`pv_project`, `build/` present): `rm -r build` → ask; 1 `ask` /
      `hook:prevent-destructive-commands`, reason has `This rm deletes recursively`; total lines 1. RED.
- [ ] AJ2 enforce-git: `git switch main` in `am_tree none` (feat/s1) → ask; 1 `ask` /
      `hook:enforce-git-workflow`, reason has `not a plain git call`. RED.
- [ ] AJ3 protect-files: Write `package.json` in `am_tree none` → ask; 1 `ask` / `hook:protect-files`, reason
      has `guarded path`. RED.
- [ ] AJ4 hook-lib trap: `am_tree none`, `project.json` removed, `git add x` (DG2) → ask; 1 `ask` /
      `hook:enforce-git-workflow`, reason has `rerun install.sh` (the config note). RED.
- [ ] AJ5 enforce-architecture degraded: no `project.json`, Write `src/features/a/x.ts` `export const x = 1`
      → ask; 1 `ask` / `hook:enforce-architecture`, reason has `rerun install.sh`. RED.
- [ ] AJ6 tdd-freeze degraded notice: no `project.json`, identical re-save of an existing
      `src/a/a.utils.test.ts` → ask; 1 `ask` / `hook:tdd-freeze-tests`, reason has `identical re-save`,
      `file` = the absolute test path. RED.
- [ ] AJ7 fastapi `_ask_if_undecided`: PX7 `invalid` project, `enforce-backend-layers.py` Write
      `app/api/x.py` `x = 1` → ask; 1 `ask` / `hook:enforce-backend-layers`, reason has `rerun install.sh`. RED.
- [ ] AJ19 fastapi `notice()` ask: PX7 `invalid` project with `tests/services/test_a.py` on disk,
      `tdd-freeze-tests-py.py` identical re-save of it → ask; 1 `ask` / `hook:tdd-freeze-tests-py`, reason has
      `rerun install.sh`. RED.

**Business rules — what is logged, and how many times**
- [ ] AJ8 allow logs nothing: `ls` through prevent-destructive in `pv_project` → pass; journal absent.
- [ ] AJ9 a deny stays one deny line: `chmod 777 x` in `pv_project` → deny; 1 `deny`, 0 `ask`, reason has
      `chmod 777`. (pin)
- [ ] AJ10 enforce-git deny now journaled: `git commit -m x` in a `make_seed_repo` tree on main (config via
      `pv_project`) → deny; 1 `deny` / `hook:enforce-git-workflow`, reason has `never commit on 'main'`. RED.
- [ ] AJ11 auto-converted ask logs deny: `am_tree auto`, `git switch main` → deny; 1 `deny`, 0 `ask`, reason
      has `auto mode — blocked stop:`. RED.
- [ ] AJ12 trap in auto logs deny (DG1) → deny; 1 `deny` / `hook:enforce-git-workflow`, 0 `ask`, reason has
      `auto mode — blocked stop:`. RED.
- [ ] AJ13 protect-files auto deny (DG4) → deny; 1 `deny` / `hook:protect-files`, reason has `auto mode —
      blocked stop:`. RED.
- [ ] AJ14 fastapi deny journaled: PX7 `invalid`, `tdd-require-red-py.py` Write `app/services/a.py` → deny;
      1 `deny` / `hook:tdd-require-red-py`, reason has `rerun install.sh`. RED.
- [ ] AJ20 no-any-type-py deny journaled: `pv_addon_project`, Write `app/x.py` `x: Any = 1` → deny; 1 `deny` /
      `hook:no-any-type-py`, reason has `Any`. RED.
- [ ] AJ15 enforce-architecture deny stays single: `pv_project`, `src/features/orders/x.ts` importing
      `@/features/profile/y` → deny; 1 `deny`, 0 `ask`, reason has `Cross-feature import`. (pin)

**Stale library**
- [ ] AJ23 a copy of the current hooks beside `git show dc55891:.claude/hooks/hook-lib.sh` (PX11 pattern):
      prevent-destructive (`rm -r build`), enforce-git-workflow (`git switch main`), protect-files (Write
      `package.json`), tdd-freeze-tests (Write a test file) → each exit 2, stderr names `cwk_log_health`,
      never exit 127. RED (today they run and decide).

**Edge cases**
- [ ] AJ16 bash off-switch: AJ1 with `CWK_HEALTH_LOG=0` → ask; journal absent. (pin)
- [ ] AJ17 bash unwritable journal: a directory at `.claude/.kit-health.jsonl`, AJ1 → verdict ask, exit 0,
      reason unchanged. (pin)
- [ ] AJ21 Python off-switch: AJ7 with `CWK_HEALTH_LOG=0` → ask; journal absent. (pin)
- [ ] AJ22 Python unwritable journal: a directory at the journal path, AJ7 → verdict ask, exit 0. (pin)
- [ ] AJ18 identical re-save with a valid config (`pv_project`) prints a systemMessage and logs nothing. (pin)
- [ ] AJ24 the trap's printf fallback in auto: the DG1 setup (`am_tree auto`, `project.json` removed,
      `git add x`) with a `jq` shim on PATH that exits 1 only when its first argument is exactly `-n` (and
      runs the real jq otherwise: the logger's `jq -cn` must still work) → printed ask with reason `the project config could not be read`; exactly 1 `ask` /
      `hook:enforce-git-workflow`, 0 `deny`. RED.

### `.claude/hooks/test-hooks.sh` — `run_kit_health_cases`
- [ ] KH4 its own `mktemp -d` with `.claude/` created: `kit-health.py finding --dim tests --verdict confirmed
      --summary x` with `CWK_HEALTH_LOG=0` → exit 0, no journal file. RED.

### `.claude/hooks/fixtures/_harness/git-guard.jsonl`
**Reproduction**
- [ ] G24.46 pass: `grep -nF '[[ "$msg" == "chore(pr-assets): add $branch "* ]] || return 1' .claude/hooks/enforce-git-workflow.sh`. RED: ask.
**Must keep asking** (reason `let the user decide` each; all ask on dc55891 through the word fallback)
- [ ] G24.47 `echo "$x" add .claude/hooks/enforce-git-workflow.sh` — a `$` in double quotes stays live.
- [ ] G24.48 `echo $'\x41' add .claude/hooks/enforce-git-workflow.sh` — ANSI-C quoting stays live.
- [ ] G24.49 `grep -n 'add'$x .claude/hooks/enforce-git-workflow.sh` — a `$` right after the closing quote.
- [ ] G24.50 `grep -n add .claude/hooks/enforce-git-workflow.sh # don't $x won't` — the `#` rule: a balanced
      comment apostrophe pair must not hide the `$`.
- [ ] G24.51 `env -Sgit commit -m x` — loose program, no `$` (critic F6).
- [ ] G24.52 `grep -n 'add $x' .claude/hooks/enforce-git-workflow.sh && echo 'x` — unterminated quote (asks
      through PARSE_FAILED first).
- [ ] G24.53 `echo "it's $x won't" add .claude/hooks/enforce-git-workflow.sh` — an apostrophe inside double
      quotes opens nothing; the balanced pair ends outside every quote even under a wrong reading, so only
      that wrong reading hides the `$` (critic F11, F13).
- [ ] G24.54 `grep -n 'add \d$' .claude/hooks/enforce-git-workflow.sh` — a `\` inside single quotes stays live
      (critic F10).
- [x] G24.55-G24.61 (review F1, fix batch 1): `eval`, `bash -c`, `env -S`, `trap`, `G=git bash -c` hiding a
      re-parsed git in single quotes → ask. G24.62 pass: `grep -n 'a`b' …` (a lone backtick, no git).
- [x] G24.63-G24.71 (review F1 round 2, fix batch 2, quoted-text rule): `timeout`, `sudo`, `xargs`,
      `find -exec`, `flock -c`, `env -S '…'`, `env -i`, `watch`, `| sh` before a quoted `git${IFS}…` → ask.
      G24.72-G24.73 pass: a quoted `$` with no git (`trap 'rm -f "$tmp"' EXIT`, `grep -n 'add $b' …`).
- [x] G24.74-G24.78 (round 3 check, main thread): `su -c`, `doas`, `nice`/`stdbuf`, `parallel`, `script -c`
      — the wrappers F1 names without a closure fixture → ask.

### `.claude/hooks/test-attempts.sh`
Top of file, after `SCRATCH`: `export CLAUDE_PROJECT_DIR="$SCRATCH" CWK_HEALTH_LOG=0`. The two cases go last,
HJ2 first (each in its own dir), so a RED HJ1 cannot hide HJ2.
- [ ] HJ2 `kit-attempts.py fail <artifact> tests x` with `CLAUDE_PROJECT_DIR=$SCRATCH/hj2` (has `.claude/`) and
      `env -u CWK_HEALTH_LOG` → exactly 1 line, `source` `gate:tests`, `event` `fail`, `reason` `x`. (pin)
- [ ] HJ1 the same with `CLAUDE_PROJECT_DIR=$SCRATCH/hj1` and `CWK_HEALTH_LOG=0` → no
      `$SCRATCH/hj1/.claude/.kit-health.jsonl`. RED.

### `.claude/hooks/test-kit-doctor.sh`
- [ ] KD46 journal with 2 `ask` `hook:protect-files`, 1 `ask` `hook:enforce-git-workflow`, 1 `deny`
      `hook:protect-files` → output has `hook asking most often: protect-files (2x)`, `protect-files: 2 ask(s)`,
      `enforce-git-workflow: 1 ask(s)`, and still `hook refusing most often: protect-files (1x)`. RED.
- [ ] KD47 journal holding only `ask` lines → no `records no recognised event yet`. RED.

## Vigilance (carried from research)
- The logged event is the decision printed: auto-mode conversions (enforce-git :156, prevent-destructive :749,
  hook-lib :80) log `deny`, never `ask`, never twice (AJ11, AJ12, AJ13); the trap's printf fallback logs
  `ask` (AJ24). Every decide()/notice() sets `__CWK_DECIDED` through `cwk_cfg_reason`, so the trap stays
  silent after them (no double line).
- Degraded notice/trap paths log only when an ask is actually printed (AJ6, AJ18, AJ19).
- Logger never changes the decision or the exit code; honours `CWK_HEALTH_LOG=0` (AJ16, AJ17, AJ21, AJ22,
  KH4, HJ1).
- Stale `hook-lib.sh`: the hooks refuse (exit 2), never 127 (AJ23). A stale `tdd_py_lib.py` simply logs
  nothing: `log_health` is only called from inside it (critic F12).
- The git change touches only single-quote reading: G14.76 (`xgit add -A`), G24.12, every research
  must-keep-asking fixture, and G24.47-G24.54 stay as they are (full git-guard run, step 11). Known limit
  recorded in the hook header (step 9, critic F10).
- No personal path in the shipped fixture (G24.46 uses the relative path).
- test-attempts.sh assertions read scratch artifacts, not the journal: unchanged.
- Prose writer lists updated (step 10).
- Ship check, not a frozen case: line count of the real `.claude/.kit-health.jsonl` before and after
  `test-hooks.sh` + `test-attempts.sh` is equal.
- (critic F5) Every AJ case asserts its reason needle; AJ6 also asserts `file`.

## Acceptance criteria (carried from the entry artifact)
- [ ] Each ask-emitting hook, given an input that makes it ask, prints the same
      `permissionDecision: "ask"` as before **and** appends exactly one line with
      `event: "ask"`, `source: "hook:<name>"`, and the reason.
- [ ] An allowed call appends nothing; a denied call still appends exactly one
      `deny` line (no double line when a path both asks and denies).
- [ ] With `CWK_HEALTH_LOG=0`, an ask appends nothing.
- [ ] An unwritable journal leaves the ask decision unchanged.
- [ ] `/kit:doctor` prints an ask count per source.
- [ ] After a full `test-hooks.sh` run, the real `.claude/.kit-health.jsonl` has
      gained no line.
- [ ] The grep above is no longer asked by the git guard; the fixture failed before
      the fix and passes after.
- [ ] Every existing git-guard fixture still passes: a real `git commit`,
      `git push`, `git merge` hidden in a chain, substitution, wrapper or
      `eval` keeps its ask/deny (security-auditor checks this at ship).

## Open questions (for the plan gate)
- Q1 git fix shape → single-quote reading (step 9), not a left boundary (critic F6).
- Q2 deny journaling for the hooks that had none → yes (AJ10, AJ13, AJ14, AJ20).
- Q3 auto-converted asks → logged as `deny` (AJ11, AJ12).
- Q4 `kit-health.py` switch → yes (KH4).
- Q5 FastAPI crash envelopes → OUT of this pass: they fire when the addon itself is broken (often before
  `tdd_py_lib` loads, so no shared logger exists); the spec OUT gains the line on the go.

## Plan critic
- pass 1: completeness 68, quality 52 — rewrite (F2, F3, F6, F7, F8; F1 refuted)
- pass 2: completeness 86, quality 80 — rewrite (F9: AJ24 now in auto, RED); F10-F12 vigilance applied
- pass 3: completeness 92, quality 88 — F9 fixed; F13 (G24.53 rewritten), F14 (step 2 range) applied
- completeness: 92
- quality: 88
- surviving blockers: none

## Gate
- 2026-12-05 go (user, moi)
- Contract: as written
- Q1 git fix shape → single-quote reading, `\` stays live (step 9)
- Q2 deny journaling for git, protect-files, FastAPI → yes
- Q3 auto-converted asks → logged `deny`
- Q4 kit-health.py switch → yes
- Q5 FastAPI crash envelopes → OUT of this pass (spec OUT updated)
- Known limit accepted: `echo 'git${IFS}commit' | sh` no longer asks (same class as `echo 'g"i"t commit' | sh`)
- 2026-12-05 review round 2 (user, moi): fix design for F1 = the quoted-text rule. A `$` or backtick
  inside single quotes stays live when the same single-quoted text contains `git` (any case); the trap
  arm is dropped. This supersedes the known limit above (the `| sh` form asks again). Remaining limit,
  written in the header: a variable set outside the quotes (`G=git sudo sh -c '$G commit'`).
