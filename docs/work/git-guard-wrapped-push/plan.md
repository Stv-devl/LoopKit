# Plan: git guard catches a push or merge behind an unread wrapper   (entry: docs/specs/git-guard-wrapped-push.md · research: docs/work/git-guard-wrapped-push/research.md · design: n/a)
Token profile: critical
Base: 0dd4ab0

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Un `git push` (ou un `merge`/`rebase` sur `main`) caché derrière un wrapper que le hook git ne lit pas
(`timeout`, `sudo`, `xargs`, `stdbuf`…) avec une option globale (`git -C . push`) passe aujourd'hui sans
validation. Après la passe, il demande la même validation que s'il était écrit tout seul.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── enforce-git-workflow.sh               (~) le scan de repli voit aussi push/send-pack/merge/rebase ; deux nouvelles demandes
    └── fixtures/_harness/git-guard.jsonl     (~) cas G25.01-G25.23 (rouges avant, verts après ; G25.11-15 témoins)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- ligne de repli `?fb-push` : critère 1 (push/send-pack emballé → validation push, force → validation force).
- ligne de repli `?fb-merge` : critère 2 (merge/rebase emballé sur `main` → validation merge, pas sur une branche de feature).
- Un merge emballé vers un dossier que le hook ne peut pas lire (`git -C $D merge`, `-C /nonexistent`) demande
  aussi, comme la forme simple (critères 2 et 4).
- Alternative écartée : élargir les regex texte (`git (options)* push`) — tu as choisi les lignes de repli au cadrage.

### Un écart avec ton spec à trancher (Q2)
Le repli lit les mots, pas leur position : `timeout 5 grep git -C x push f` (un grep, aucune écriture git) se
mettra à demander ; de même `timeout 5 grep git -C x merge f` demandera « not a git work tree », sur toute
branche. Ton spec dit « rien qui passe aujourd'hui sans écriture git ne se met à demander ». Proposé :
accepter (rare, et `timeout 5 grep git add f` est déjà refusé aujourd'hui par la même lecture) et amender cette
ligne du spec ; sinon il faut exiger `git` en position de commande, plus fragile.

### Comment tu testes
1. Sur une branche de feature, lancer `timeout 120 git -C . push origin feat/x` → Claude Code affiche la demande « This pushes to a remote ».
2. Sur `main`, lancer `timeout 5 git -C . merge feat/x` → demande « This integrates into 'main' ».
3. `timeout 5 git -C . log` → passe sans demande, comme avant.

## Skips
- DB : SKIP — aucune base.
- Backend : SKIP — hook shell du kit.
- Front / INTERFACE : SKIP — aucun écran.
- Test-first TS/Python layers : SKIP — aucun `utils`/`mapper`/`repository`/`services`; the kit's own
  cycle applies: fixtures first (RED observed on `--drift-only`), then the hook.

## Write chain (sequential)
1. Branch: `git switch -c feat/git-guard-wrapped-push feat/ask-journal-git-false-positive` (stacked on PR #40).
2. RED — `test-writer` appends G25.01-G25.23 to `git-guard.jsonl`; run `.claude/hooks/test-hooks.sh --drift-only`:
   expected failing list exactly G25.01-G25.10 and G25.16-G25.23; G25.11-G25.15 pass already (pins).
3. GREEN — `enforce-git-workflow.sh` (locate by symbol, not line number: PR #40 may move lines, F11):
   a. `fallback_rows` gains a keyword `remote=False`; only the unread call site (`if state["unread"]:`,
      H:1957-1959) passes `remote=True`. The failed path (H:1953) and the capped path (H:1960-1962, strict)
      never emit the new rows, so 82-r3-segment-cap-reason-ask keeps "could not read" (F7).
   b. With `remote=True`, the option skipper also tracks the target directory: start at `base`; `-C <v>` →
      `os.path.join(dir, v)` (a literal join, even for `$D` or `~`: such a path is never a readable work tree,
      so 3d fails closed); `--work-tree=<v>` / `--work-tree <v>` → `os.path.join(<dir after every -C>, v)`;
      else `--git-dir=<v>` → `os.path.join(<dir after every -C>, v)` (as the plain path, H:1720-1721:
      `dir_protected` then reads that git dir's HEAD; no fail-closed claim in comments or header, F14). Relative to the `-C` folder, as parse_git (H:1718-1721) and git itself do (F12). Tabs and
      newlines in the dir become spaces, as parse_git does (H:1728, F9).
   c. After the skipper: `sub in ("push", "send-pack")` → `?fb-push\t{dir}\t0\t{force}\t-\t-` with
      `force = 1 if sub == "push" and is_force(rest) else 0` (the plain rule, H:1727);
      `sub in ("merge", "rebase")` → `?fb-merge\t{dir}\t0\t0\t{sub}\t-`.
   d. Deny-pass loop (`[[ "$SUB" == "?fb-add" ]] && deny …` then the skip list): add `?fb-push`, `?fb-merge`
      to the skip list. Ask-pass loop, before the `continue` on `?unread`/`?fb-add`:
      `?fb-push` → `FORCE==1` asks `FORCE_REASON`, then `PUSH_REASON`;
      `?fb-merge` mirrors the plain path's tail exactly (the `rev-parse --is-inside-work-tree` block and the
      `dir_protected` block after it): DIR not a work tree the hook can read → ask
      "'git <sub>' targets '<DIR>', which is not a git work tree the hook can read. …" (same text);
      else `dir_protected "$DIR"` → `merge_reason "$SEG_BRANCH"` (SEG_BRANCH is set by that call, F8);
      else `continue`.
   e. Header: the wrappers line (~H:62-63) says a wrapped push/send-pack/merge/rebase now gets a fallback
      row (git as its own token; still not unwrapped; git inside a quoted script `sudo sh -c '…'` and a
      wrapped alias get none); the `?fb-add`/`?fb-flags` comment (~H:241-242) lists `?fb-push`/`?fb-merge`;
      one limit line for Q2 (a `git` word passed as an argument of the wrapped program,
      `timeout 5 grep git -C x push f`, is read as a git call and asks).
4. Full `test-hooks.sh` + every kit CI suite + `kit-lint.sh`.
5. Refactor — none planned; only if the suite is green and the change reads twice.

## Parallel lots (inside this track, same tree)
none — fully sequential (one hook file, one fixture file).

## Track isolation
- Worktree: none, single track (stacked on feat/ask-journal-git-false-positive, PR #40 open).
- Shared foundations touched: none (kit hook; the same file as PR #40 → stacked, not parallel).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/enforce-git-workflow.sh | Edit | fallback rows + two ask branches + header |
| .claude/hooks/fixtures/_harness/git-guard.jsonl | Edit | G25.01-G25.23 |

Permission widening: none

## Contracts
- New fallback rows, same 6-column shape as `?fb-add`: `?fb-push\t<dir>\t0\t<0|1>\t-\t-`,
  `?fb-merge\t<dir>\t0\t0\t<merge|rebase>\t-`. Emitted only at the unread call site. Read only inside H.
- Reasons reused verbatim: `PUSH_REASON` (H:170, contains "pushes to a remote"), `FORCE_REASON` (H:171,
  "FORCE push"), `merge_reason` (H:192, "This integrates into '<branch>'").
- Fixture line: `{"id","verdict","setup"?,"cwd"?,"command","reason"?}`; `reason` is a substring;
  default cwd `__FEAT_TREE__` (feat branch); `__MAIN_TREE__` is main with commits.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — kit fixtures: `.claude/hooks/fixtures/_harness/git-guard.jsonl`
(Run: `.claude/hooks/test-hooks.sh --drift-only`. Push cases use `setup: "lp"` like G21.010-G21.018.
Expected values are the hook's existing reason strings, H:170-171 and H:192, not recomputed.)

**Reproduction** (the audit-1.json Major, fails on 0dd4ab0: pass)
- [ ] G25.01 ask "pushes to a remote": `timeout 120 git -C . push origin feat/s1` (lp, feat tree).

**Core behaviour — wrapped push** (G25.02 and G25.04 are AC 1's literal shapes, F5)
- [ ] G25.02 ask "pushes to a remote": `sudo git --no-pager push` (lp).
- [ ] G25.03 ask "pushes to a remote": `xargs git -c a=b push origin feat/s1` (lp).
- [ ] G25.04 ask "pushes to a remote": `stdbuf -oL git -C /r send-pack x` (lp; `/r` does not exist — the
      push ask does not depend on the dir).
- [ ] G25.05 ask "FORCE push": `timeout 120 git -C . push --force origin feat/s1` (lp).
- [ ] G25.06 ask "FORCE push": `timeout 120 git --no-pager push -f origin feat/s1` (lp).
- [ ] G25.07 ask "FORCE push": `sudo git -C . push origin +feat/s1` (lp).
- [ ] G25.18 ask "FORCE push": `timeout 5 git -C . push --force-with-lease origin feat/s1` (lp).
- [ ] G25.19 ask "pushes to a remote": `git status && timeout 5 git -C . push origin feat/s1` (lp; a wrapped
      push after a walked read-only call).

**Business rules — wrapped merge/rebase only on a protected branch**
- [ ] G25.08 ask "integrates into 'main'": cwd `__MAIN_TREE__`, `timeout 5 git -C . merge feat/x`.
- [ ] G25.09 ask "integrates into 'main'": cwd `__MAIN_TREE__`, `sudo git -c a=b rebase main` (AC 2 verbatim).
- [ ] G25.10 ask "integrates into 'main'": cwd `__FEAT_TREE__`, `timeout 5 git -C __MAIN_TREE__ merge feat/x`
      (Q1: the `-C` target's branch decides).
- [ ] G25.11 pass: cwd `__FEAT_TREE__`, `timeout 5 git -C . merge main` (feature branch, not protected). (pin)
- [ ] G25.12 pass: cwd `__MAIN_TREE__`, `timeout 5 git -C __FEAT_TREE__ merge main` (Q1: target is a feature
      branch). (pin)
- [ ] G25.20 ask "integrates into 'main'": cwd `__MAIN_TREE__`, `timeout 5 git -C . merge --ff-only feat/x`
      (the plain form asks too, 32-g2a).
- [ ] G25.22 ask "integrates into 'main'": cwd `__FEAT_TREE__`,
      `sudo git --work-tree=__MAIN_TREE__ --git-dir=__MAIN_TREE__/.git merge feat/x` (F6: `--work-tree` sets the
      target).
- [ ] G25.23 ask "integrates into 'main'": cwd `__FEAT_TREE__`, `sudo git -C __MAIN_TREE__ --work-tree=. merge feat/x`
      (F12: `--work-tree` is relative to the `-C` folder).

**Business rules — a target the hook cannot read fails closed, as the plain path (35-g2d)**
- [ ] G25.17 ask "not a git work tree the hook can read": cwd `__MAIN_TREE__`, `timeout 5 git -C $D merge feat/x`
      (`$D` is never expanded by the runner).
- [ ] G25.21 ask "/nonexistent": cwd `__MAIN_TREE__`, `timeout 5 git -C /nonexistent merge x` (F2: the wrapped
      twin of 35-g2d).

**Edge cases — nothing read-only starts asking**
- [ ] G25.13 pass: `timeout 5 git -C . log`. (pin)
- [ ] G25.14 pass: `sudo git status`. (pin)
- [ ] G25.15 pass: `timeout 60 git -C . fetch origin`. (pin)
- [ ] G25.16 ask "pushes to a remote": `timeout 5 grep git -C x push f` (Q2: a `git` word passed to the
      wrapped program is read as a git call — the accepted false positive, as `?fb-add` already denies
      `timeout 5 grep git add f`).

**Added after the go (review round 1 fix batch, pure appended cases)**
- [x] G25.24 ask "integrates into 'main'": cwd `__FEAT_TREE__`, `sudo git --git-dir=__MAIN_TREE__/.git merge feat/x`
      (review F2: pins the `--git-dir`-only target; green before the fix).
- [x] G25.25 ask "follows a cd earlier": cwd `__FEAT_TREE__`, `cd __MAIN_TREE__ && timeout 5 git merge feat/x`
      (review F1 reproduction; red before the fix).
- [x] G25.26 ask "follows a cd earlier": cwd `__FEAT_TREE__`, `(cd __MAIN_TREE__; timeout 5 git merge feat/x)` (F1).
- [x] G25.27 ask "follows a cd earlier": cwd `__FEAT_TREE__`, `pushd __MAIN_TREE__ && sudo git rebase main` (F1).
- [x] G25.28 pass: cwd `__FEAT_TREE__`, `cd __MAIN_TREE__ && timeout 5 git status` (F1 pin: a wrapped read after a cd
      keeps its verdict).

**AC → cases (F4)**: AC 1 → G25.01-G25.07, G25.18, G25.19; AC 2 → G25.08-G25.12, G25.20, G25.22, G25.23 (+ G25.17,
G25.21 for an unreadable target); AC 3 → the red list G25.01-G25.10, G25.16-G25.23 (the pins G25.11-G25.15
"keep their current verdict", spec Scope: "plus pins that must keep their current verdict"); AC 4 → the full
`test-hooks.sh` run, 82-r3 and 35-g2d included; AC 5 → G25.13-G25.15.

### Test-after
none — every existing git-guard fixture and the full `test-hooks.sh` run are the regression net
(acceptance criterion 4; G21.*, G22.101 keep the plain push and the record allow).

## Vigilance (carried from research)
- fallback_rows reads words, not command position: check the only new asks on read-only lines are the
  Q2 shape (G25.16), and that `timeout 5 git -C . log` / `sudo git status` / `fetch` still pass.
- fallback_rows scans the whole text once any segment is unread: a compound with a walked push and a
  fb push asks once with the same reason; no deny appears.
- A fb row's DIR must carry the `-C` / `--work-tree` / `--git-dir` target (Q1, F6); a target the hook cannot
  read as a work tree asks the plain path's "not a git work tree" text, never "not protected" (F1, F2).
- The new rows come only from the unread call site; the failed and capped paths keep their "could not read"
  asks (82-r3, F7).
- The `?fb-merge` reason names the branch `dir_protected` just tested (SEG_BRANCH), never a stale one (F8).
- The fallback dir is sanitised of tabs/newlines like parse_git (F9).
- AC 3 is read as the red list; the pins keep their verdict (F4, spec Scope). AC 1's literal shapes are
  G25.02 and G25.04 (F5).
- A wrapped alias (`timeout 5 git -C . p`, alias.p=push) still gets no row: the header must not claim it (F10).
- Stacked on PR #40 (same hook): edits located by symbol; if PR #40 moves, rebase before GREEN (F11).
- `--work-tree` / `--git-dir` resolve relative to the `-C` folder, as git does (F12, G25.23).
- No comment or header claims a fail-closed `--git-dir` target: `dir_protected` reads its HEAD (F14).
- The header's Q2 limit line names both shapes: a wrapped program's `git … push` word asks push, its
  `git -C x merge` word asks "not a git work tree" (F13).
- FORCE is computed in the fallback with `is_force`, push only (send-pack as the plain path: no force).
- The deny-pass loop (H:2200) skips `?fb-push`/`?fb-merge`; the ask branches sit before effective_sub,
  so no alias ask fires on a fb row.
- `flock x -c 'git -C . push'` / `sudo sh -c 'git -C . push'` (git inside a quoted script) stay out of
  scope (Q3) → follow-up, not silently claimed by the header.
- `# cwk-guard-api: 6` (H:2) and the `PROTECTED_BRANCHES` line untouched; the record allow
  (`record_allow`, H:2279-2361) unchanged.

## Acceptance criteria (carried from the entry artifact)
- [ ] On a feature branch, `timeout 120 git -C . push origin feat/x`, `sudo git --no-pager push`,
      `xargs git -c a=b push` and `stdbuf -oL git -C /r send-pack x` each return `ask` with the push
      reason; a wrapped push carrying `--force` / `-f` returns `ask` with the force reason.
- [ ] On `main`, `timeout 5 git -C . merge feat/x` and `sudo git -c a=b rebase main` return `ask`
      with the merge reason; the same wrapped merge on a feature branch is not asked by this rule.
- [ ] Every new fixture fails before the fix and passes after.
- [ ] The pass's own plain push (`git push -u origin <branch>` with a valid loop record) keeps its
      current verdict, and every existing git-guard fixture still passes (full `test-hooks.sh`).
- [ ] A read-only wrapped call (`timeout 5 git -C . log`, `sudo git status`) keeps its current
      verdict.

## Plan critic
- pass 1: completeness 78 / quality 58 — FAIL (F1, F2, F7 confirmed by verifier; F3 interpretation)
- pass 2: completeness 92 / quality 84 — F1, F2, F7 fixed; F12, F13 applied in place (vigilance)
- pass 3 (contract amendment re-entry): completeness 94 / quality 92 — F3 fixed by the amended spec;
  F14 wording fixed in place (vigilance)
- surviving blockers: none

## Gate
- 2026-12-06 go (user, moi) — test plan G25.01-G25.23 as printed
- Contract: amended: Business logic — "Nothing that passes today without a git write starts asking" gains
  the Q2 exception (a `git` word passed as an argument of the wrapped program reads as a git call)
- Q1 (`-C` / `--work-tree` / `--git-dir` target) → the target's branch decides; an unreadable target asks
  the plain path's "not a git work tree" text
- Q2 (`timeout 5 grep git -C x push f`) → accepted false positive, spec amended (F3)
- Q3 (git inside a quoted script behind a wrapper, `sudo sh -c 'git -C . push'`) → out of this pass, follow-up
- Plan critic, open F3 → answered by Q2
