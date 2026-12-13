# Plan: install.sh stops seeding the kit's runtime files   (entry: docs/specs/install-runtime-leak.md · research: docs/work/install-runtime-leak/research.md · design: n/a)
Token profile: economy
Base: 9d84a8d

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Un projet installé depuis ton dépôt LoopKit ne reçoit plus les fichiers d'exécution du kit : ton `settings.local.json`, le journal `.kit-health.jsonl` de 1,5 Mo, les marqueurs de contexte (`.token-*`, …) et les traces du jeu complet. Un test installe depuis une copie du kit où tous ces fichiers sont plantés, et échoue si l'un d'eux arrive dans la cible, y compris un nouveau fichier ajouté plus tard à la liste de kit-doctor sans être filtré.

### Ce que ça touche
~~~
LoopKit/
├── install.sh                    (~) le filtre de copy_tree exclut chaque fichier d'exécution, ancré à la racine de .claude/
└── .claude/hooks/
    └── test-install.sh           (~) cas IN98 : copie du kit + fichiers plantés, aucun n'arrive dans la cible
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- IN98 : critères 1 et 2 (rien n'arrive ; une entrée de RUNTIME_PATHS non filtrée fait échouer le test, puisque le test plante la liste lue dans kit-doctor.py).
- Alternative écartée : lire RUNTIME_PATHS depuis install.sh (ton choix : liste explicite + test).

### Comment tu testes
1. `bash .claude/hooks/test-install.sh` → `install fixtures: green.` (IN98 rouge avant le filtre, vert après).
2. Installer depuis ce dépôt dans un dossier vide → pas de `.claude/settings.local.json` ni de `.claude/.kit-health.jsonl` dans la cible.

## Skips
- DB, Backend, Front, Wiring : SKIP — installer + its test only.
- Interface : SKIP — no screen.

## Write chain (sequential)
1. Reproduction first: add IN98 to `.claude/hooks/test-install.sh` (after IN97, before `echo 'install fixtures: green.'`); run the suite; observe IN98 fail on today's `install.sh` (at least `settings.local.json` and `.kit-health.jsonl` arrive with the marker).
2. `install.sh` `copy_tree`: add to the `find` filter, anchored at `$src/`: `.tdd-unfrozen`, `.token-*`, `.restart-ready`, `.codex-ready`, `.quota-warning`, `.kit-health.jsonl`, `settings.local.json`, `project.snapshot.json`, `project.proposed.json`, `INSTALL_PROFILE`, `.kit-snapshot`, `.fullset-record.json`, `.fullset-record.lock`, `hooks/probe`. Keep the existing exclusions untouched. Update the function's comment (runtime files of the kit's own sessions never ship; `RUNTIME_PATHS` in kit-doctor.py is the list, IN98 the parity check).
3. Run IN98 green, then the touched suites: `test-install.sh`, `test-kit-doctor.sh`, `test-workflow-contracts.sh`; `kit-lint.sh`.
4. Refactor: none expected (filter lines only).

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: none (installer only).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `install.sh` | Edit | `copy_tree` filter + comment |
| `.claude/hooks/test-install.sh` | Edit | IN98 |

Permission widening: none

## Contracts
- `copy_tree "$KIT_DIR/.claude" "$TARGET/.claude"` copies no path listed in `RUNTIME_PATHS` (kit-doctor.py:964-972) from the kit; `INSTALL_PROFILE` and `kit-backup/` may exist in the target with the installer's own content.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None in the front/backend sense (no `utils`/`mapper`/`repository`/`services`, no `tests/services`). The kit's shell suites are test-after by the matcher; this plan still writes the reproduction first and observes it red (step 1).

### Test-after — `.claude/hooks/test-install.sh`
**Reproduction**
- [ ] IN98 an install from a scratch copy of the kit that holds every `RUNTIME_PATHS` entry carries none of them into the target:
  - `mkdir -p "$SCRATCH/in98-kit" "$SCRATCH/in98"` (install.sh refuses a missing target), then copy the kit with `tar -C "$ROOT" --exclude=./.git --exclude=./.claude/worktrees -cf - . | tar -C "$SCRATCH/in98-kit" -xf -` (live track forks are never copied; `worktrees` is planted fresh below);
  - read the entries from `$ROOT/.claude/hooks/kit-doctor.py` (the `RUNTIME_PATHS = {` … `}` block, every `".claude/…"` string), and fail if fewer than 15 are read (a parse that silently reads nothing must not pass);
  - the marker is built at runtime (`marker="IN98-$$-$(date +%s%N)"`), never a literal in test-install.sh, so no shipped file can carry it;
  - plant each entry in the copy with that marker: as a file, or, for an entry that is a folder in the kit checkout (`[ -d "$ROOT/<entry>" ]`) or one of `.claude/.tdd-red`, `.claude/worktrees`, `.claude/kit-backup`, as a folder holding `in98-marker` with the marker (an existing file or folder is replaced in the copy only);
  - run `"$SCRATCH/in98-kit/install.sh" "$SCRATCH/in98" --no-ci </dev/null`; it must exit 0;
  - the leak check covers only the planted destinations: for each entry, `$SCRATCH/in98/<entry>` (a file, or every file under the folder) must not contain the marker; each `grep` result is captured with `|| true` (set -euo pipefail), and the failure message names every leaked entry;
  - installer-written entries are named once in the case, `INSTALL_PROFILE kit-backup`: each must also appear in `copy_tree`'s filter in an exclusion form, `-path "$src/<entry>"` or `-name '<entry>'` (static check, `awk` over the function; the bare name in a comment does not count), so dropping its filter line fails even though the installer overwrites the copy;
  - sanity: the target still has `.claude/hooks/kit-doctor.py` and `.claude/INSTALL_PROFILE` (the install did run, and the installer's own file is there with its content).

  Defect it catches: any `RUNTIME_PATHS` entry missing from `copy_tree`'s filter (today: `settings.local.json`, `.kit-health.jsonl`, `.fullset-record.*`, `.token-*`, …), including an entry added to `RUNTIME_PATHS` later without a filter line (the parity criterion).

## Vigilance (carried from research)
- `settings.local.json` is filtered and covered by IN98.
- New exclusions are anchored at `$src/` (`-path "$src/<x>"`), never a bare `-name` that would drop a nested shipped file.
- `INSTALL_PROFILE` and `kit-backup/`: excluded from the copy, still written by the installer; IN98 does not fail on them when they carry installer content.
- IN98 never writes into the real checkout; it plants only in `$SCRATCH/in98-kit`.
- IN98 reads `RUNTIME_PATHS` from kit-doctor.py, never a hand-copied list, and fails on a parse that reads too few entries.
- IN98's marker is built at runtime and its check reads only the planted destinations (plan-critic F1: a literal marker in test-install.sh ships with the kit).
- A folder entry is excluded by a prune (`-path "$src/<dir>" -prune`), never only a `! -path` inside the `-type f` branch, which lets its contents through (plan-critic F6).
- Installer-written entries (`INSTALL_PROFILE`, `kit-backup`) are named once in IN98 and checked statically in the filter (plan-critic F5).
- The rest of the install is unchanged: existing cases and `No divergence.` on a fresh target stay green.

- A future folder entry of `RUNTIME_PATHS` not in the three-name list is planted as a folder only on a checkout that holds it (plan-critic F7): when one is added, add it to IN98's folder list in the same change.

## Acceptance criteria (carried from the entry artifact)
- [ ] Installing from a kit copy that holds every `RUNTIME_PATHS` file leaves none of them in the target with the kit's content (files the installer writes itself may exist, with the installer's content).
- [ ] A test fails if a `RUNTIME_PATHS` entry is neither excluded by `copy_tree` nor declared installer-written.
- [ ] Everything a fresh install shipped before still ships (test-install's existing cases stay green, a fresh target still reports `No divergence.` from kit-doctor).
- [ ] The touched suites pass (test-install, test-workflow-contracts, test-kit-doctor) and `kit-lint.sh` is green.

## Plan critic
- completeness: 85
- quality: 88 (pass 2; pass 1: 45, F1 Critical — literal marker shipped in test-install.sh — fixed)
- surviving blockers: none

## Gate
- 2026-12-13 go
- Contract: as written
- Q1 copy of the kit → tar pipe excluding ./.git and ./.claude/worktrees
- Q2 parity → one behavioural case IN98 + static filter check of the installer-written entries
- Frozen cases to amend: none · Permission widening: none
