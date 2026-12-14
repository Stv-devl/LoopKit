# Plan: whole-tree-staging   (entry: docs/specs/whole-tree-staging.md · research: docs/work/whole-tree-staging/research.md · design: n/a)
Token profile: economy
Base: 87fe57e

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Le coupable est trouvé : install.sh écrit le bloc `.gitignore` avec un heredoc non protégé, et deux commandes citées entre backticks dans ses commentaires (`git worktree remove`, `git add .`) sont **exécutées** à chaque install, dans le dossier courant. `git add .` indexe tout l'arbre, fichiers non suivis compris. On protège le heredoc, on le prouve par un test, et kit-suites échoue désormais si l'index du repo change pendant un run.

### Ce que ça touche
~~~
LoopKit/
├── install.sh                          (~) ensure_gitignore : marque via printf, bloc via heredoc protégé
├── .claude/hooks/test-install.sh       (~) nouveau cas IN100 : install lancée depuis un repo git, index intact, commentaires entiers
├── .claude/scripts/kit-suites.sh       (~) empreinte de l'index avant/après ; ligne rouge + exit 1 si elle change
└── .claude/hooks/test-kit-suites.sh    (~) nouveau cas KS19 : un job qui indexe un fichier fait échouer le run
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- Le contrôle dans kit-suites : le critère « kit-suites échoue quand un job modifie l'index ».
- Alternative écartée : restaurer l'index automatiquement (hors contrat : un changement est signalé, jamais réparé en silence).

### Comment tu testes
1. `.claude/hooks/test-install.sh` → IN100 rouge sur l'install.sh actuel, vert après.
2. `.claude/hooks/test-kit-suites.sh` → KS19 rouge avant le contrôle, vert après.
3. Un `git status` avant/après un `kit-suites.sh` complet → identique.

## Skips
- DB, Backend, Front, Wiring : SKIP — kit installer and kit runner only.
- INTERFACE : SKIP — no user surface.

## Write chain (sequential)
0. Snapshot the real index (`git ls-files --stage` into the scratchpad) before any run of unfixed code: a test-install.sh run on the current install.sh stages the real tree (F5). After step 2, `git restore --staged` every path absent from the snapshot, and check the listing is back to the snapshot.
1. Reproduction A: IN100 in test-install.sh → run → red on current install.sh.
2. Fix A: install.sh `ensure_gitignore`: `printf '%s\n' "$GITIGNORE_MARK" >> "$gi"`, then `cat >> "$gi" <<'EOF'` with the block's remaining lines unchanged. → test-install.sh green.
3. Reproduction B: KS19 in test-kit-suites.sh → run → red (kit-suites today says nothing).
4. Fix B: kit-suites.sh: before the job loop, keep `git -C "$ROOT" ls-files --stage` (the listing itself, in the run's `$LOGS` dir); after `wait`, list again; if the two differ, `red=$((red + 1))` and print one line, before the summary line, in exactly the format of `## Contracts` (the paths are the lines present in one listing and not the other, by path, sorted, unique, at most 10 then ` …`). → test-kit-suites.sh green.
5. Full kit-suites run with an untracked file present → `git status --short` identical before/after (criterion 2), kit-lint.
6. Criterion 1 is met by research.md's `Root cause` section (suite, line, cwd mechanism); the PR body quotes it.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track (main tree, branch feat/whole-tree-staging from 87fe57e).
- Shared foundations touched: none.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| install.sh | Edit | ensure_gitignore: mark via printf, literal block via `<<'EOF'` |
| .claude/hooks/test-install.sh | Edit | new case IN100 after IN99 |
| .claude/scripts/kit-suites.sh | Edit | index fingerprint before/after, red line + count |
| .claude/hooks/test-kit-suites.sh | Edit | new case KS19 (+ its call in the case list) |

Permission widening: none

## Contracts
- kit-suites.sh: unchanged interface; an index change adds exactly one red line `kit-suites: FAIL repo index changed during the run: <path> <path> …` (paths space-separated, sorted, at most 10, then ` …`) and makes the exit 1; the summary counts it in `red`. Nothing is restored.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None: no `utils`/`mapper`/`repository`/`services` layer; kit shell suites follow their own cycle.

### Test-after — kit shell suites (new cases only, none rewritten)
#### `.claude/hooks/test-install.sh` — IN100 "IN100 install.sh run from inside a git repo leaves that repo's index untouched and writes both .gitignore comment commands whole."
**Reproduction** (fails on current install.sh)
- `$SCRATCH/in100-cwd`: `git init`, one untracked file `notes.txt` and one untracked `id.pem`; target `$SCRATCH/in100` created with `mkdir -p` and `git init` (no `.gitignore`), so the install reaches `ensure_gitignore`; the case also asserts the install exited 0, so a refused target cannot pass as red for the wrong reason.
- Run `(cd "$SCRATCH/in100-cwd" && "$ROOT/install.sh" "$SCRATCH/in100" --no-ci)`.
- Assert `git -C "$SCRATCH/in100-cwd" ls-files --stage` is empty (fail names the staged paths).
- Assert `$SCRATCH/in100/.gitignore` contains the literal line `# Le corps de PR de /loop:ship : écrit une fois, périmé après la PR, et non suivi il bloque \`git worktree remove\`.` and a line containing `` qu'un `git add .` ne les liste même pas. `` (grep -F).
- Defect that makes it fail: today the heredoc runs `git add .` in the cwd (both files staged) and drops both commands from the comments.
#### `.claude/hooks/test-kit-suites.sh` — KS19 "KS19 a job that stages a file in the runner's repo makes the run red and names the path."
**Reproduction** (fails on current kit-suites.sh)
- `new_tree`, a stub suite `test-stage.sh` that creates `stray.txt` and runs `git -C "$ROOT_OF_TREE" add stray.txt` (its own tree), `seal_tree`, `run_runner`.
- The stub reaches its own tree as the other stubs do, `ROOT="$(cd "$(dirname "$0")/../.." && pwd)"`, then `git -C "$ROOT" add stray.txt`.
- Assert exit 1, exactly one line equal to `kit-suites: FAIL repo index changed during the run: stray.txt`, and the summary line reading `1 red` (the stub job itself exits 0: the one red is the guard).
- A second sealed tree whose stub stages nothing: exit 0, no line containing `repo index changed` (the guard does not cry wolf).
- The suite's case-count floor (`CASES -lt 18`) rises to 19.
- Defect that makes it fail: today kit-suites never looks at the index.

## Vigilance (carried from research)
- `.gitignore` content byte-identical except the two restored phrases (mark first, same order).
- No other shipped heredoc expands backticks or `$(…)` in literal text.
- The guard reports and fails, never repairs the index.
- The guard reads ROOT (the runner's tree), so test-kit-suites' fixture repos stay separate.
- Both reproductions observed red before their fix.
- The real repo's index is back to the step-0 snapshot after the reproduction runs (F5); nothing of ours or the untracked pr-body-main.md stays staged.
- A manual `git add` during a background kit-suites run turns it red with this line; the line reads as "index changed", not as a suite defect (F6) — known, accepted.
- IN100 creates its target and asserts the install's exit 0 (F8); test-kit-suites.sh's floor is 19 (F7).
- Already-installed projects keep their truncated comments: `ensure_gitignore` returns early when the mark is present (install.sh:705), so a reinstall repairs nothing (F1, open question 2).

## Acceptance criteria (carried from the entry artifact)
- [ ] The culprit is named with evidence (suite, line, and why it reaches the real repo's index).
- [ ] With an untracked file in the repo, a full kit-suites run leaves `git ls-files --stage` and `git status --short` identical before and after.
- [ ] `install.sh` run from inside a git repo leaves that repo's index unchanged, and the `.gitignore` it writes carries both comment lines whole (`` `git worktree remove` `` and `` `git add .` ``).
- [ ] kit-suites fails, naming the change, when a job modifies the repo's index during the run (a fixture proves it red).
- [ ] `kit-suites.sh` and `kit-lint.sh` green.

## Plan critic
- pass 1: completeness 85, quality 70 — F4 (Major, two line formats) → rewritten (step 4 + Contracts + KS19 share one format); F1, F2, F5-F8 Minor → Vigilance / write chain.
- pass 2: completeness 92, quality 88 — F4 fixed, no new finding.
- surviving blockers: none

## Gate
- 2026-12-14 go
- Contract: amended: install.sh in Scope IN (culprit found by research) + criterion "install.sh run from inside a git repo leaves that repo's index unchanged, and the .gitignore it writes carries both comment lines whole" — accepted as written at this go
- Guard scope → index only (`git ls-files --stage`)
- Already-installed projects → fix forward only; the user is told to check EcoCrew's `git status`; no migration
