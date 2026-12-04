# Plan: kit-doctor reports a FastAPI app folder no server root covers   (entry: docs/specs/doctor-server-root-coverage.md · research: docs/work/doctor-server-root-coverage/research.md · design: n/a)
Token profile: critical
Base: 40ffa2e

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Sur un projet avec l'addon FastAPI, `kit-doctor` passe au rouge quand un dossier `app/` suivi par git n'est
couvert par aucun server root déclaré. Ce backend n'armerait jamais l'audit authz au ship. Le message nomme
le dossier et dit quoi ajouter à `server_roots`.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── kit-doctor.py          (~) la ligne `server-roots` gagne le constat « dossier app non couvert »
    └── test-kit-doctor.sh     (~) cas KD31-KD42
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
| Table | Colonne | Statut |
| --- | --- | --- |
| — | — | — |
Aucune modification, aucune table.

### Pourquoi chaque ajout
- Aucun fichier, aucune dépendance nouvelle : une fonction dans le check existant.
- Alternative écartée : élargir `detect_server_roots` à toute profondeur. Ça ne change que la proposition
  de `/kit:init` ; un projet déjà installé ne serait jamais prévenu.

### Comment tu testes
1. Projet avec l'addon FastAPI, `services/api/app/main.py` commité, `server_roots: []`, puis `/kit:doctor` →
   `MISSING  server-roots` nomme `services/api/app` et la correction.
2. Ajoute `services/api/app` à `server_roots` (et à la ligne `Server roots:` de la règle), relance → `ok`.

## Skips
- DB : SKIP, aucune donnée.
- Backend : SKIP, code de hook du kit.
- INTERFACE : SKIP, aucune surface utilisateur.
- Front test-first layers : SKIP. Aucun fichier `utils`/`mapper`/`repository`/`services` : le code du kit
  se teste par ses suites shell, test d'abord par discipline (RED observé avant le changement).

## Write chain (sequential)
1. Tests : `test-kit-doctor.sh`, cas KD31-KD42 après le bloc KD29-KD30.
   - Le bloc collecte ses échecs dans `KD_FAIL=()` au lieu de sortir au premier. À la fin du bloc :
     `(( ${#KD_FAIL[@]} == 0 )) || { echo "KD block failed: ${KD_FAIL[*]}" >&2; exit 1; }`.
   - Lancer la suite sur l'ancien `kit-doctor.py` et noter la liste imprimée. Elle doit être exactement
     `KD31 KD32 KD38 KD39 KD40a KD41 KD41b KD42` ; les épingles KD33, KD34, KD35, KD36, KD37 et KD40b
     passent déjà.
2. Code : `kit-doctor.py`.
   - Ajouter `app_folder_coverage(config) -> list[Finding]`, appelée par `check_server_roots` :
     `return server_roots_rule(config) + on_disk + app_folder_coverage(config)`.
   - Elle renvoie `[]` sans `ROOT/.claude/skills/patterns/FASTAPI-ADDON.md`.
   - Elle lance `git -c core.fsmonitor=false -C ROOT ls-files -z`.
     - `FileNotFoundError` → `[Finding("server-roots", SKIP, "app folders not checked: git missing")]`.
     - Code non nul → le même avec `not a git repository`.
   - Pour chaque chemin : cherche la DERNIÈRE occurrence de `(?:^|/)<module_root>/` (re.escape). Le
     dossier est le préfixe + `<module_root>`.
   - Le chemin n'est sous aucun root (`path == r or path.startswith(r + "/")`) → on retient son dossier.
   - Dossiers retenus, triés et dédoublonnés → un `Finding("server-roots", MISSING, "a FastAPI app folder
     is under no declared server root", [f"{folder}: tracked files under no server root  →  add it to
     server_roots in {PROJECT_JSON}" …])`.
   - Commentaire de doc : le jumeau du regex est `tdd_py_lib._split_root` (addon fastapi).
3. Lancer `test-kit-doctor.sh` : vert.
4. Refactor : rien d'attendu ; aucun cas modifié.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track (branch `feat/doctor-server-root-coverage` off main 40ffa2e).
- Shared foundations touched: none.

## Files
- .claude/hooks/kit-doctor.py
- .claude/hooks/test-kit-doctor.sh
Permission widening: none

## Contracts
- `app_folder_coverage(config) -> list[Finding]` (new, private to kit-doctor). `check_server_roots()`
  keeps its signature.
- Output contract:
  - the row reads `MISSING     server-roots            a FastAPI app folder is under no declared server root`;
  - one evidence line per folder: `<folder>: tracked files under no server root  →  add it to
    server_roots in .claude/project.json`;
  - the skip row: `skip        server-roots            app folders not checked: <reason>`.
- Doctor exit 1 whenever the MISSING row prints (MISSING is in `FAILING`).

## Test plan
File `.claude/hooks/test-kit-doctor.sh`. Each case writes the rule with `KD_ARCH` so the twin row agrees,
calls `kd_roots '<json>'`, then `git -C "$SCRATCH" add` on the files named. The expected values are
literals.

Shared setup:
- At the block's start: `printf x > "$SCRATCH/.claude/skills/patterns/FASTAPI-ADDON.md"`, the addon
  marker. KD35 removes it and restores it right after its own run, so KD36-KD42 run with the marker
  present.
- Every case removes its files, then runs `git -C "$SCRATCH" rm -q --cached -r --ignore-unmatch` on them.
- At the block's end: remove the marker, `KD_ARCH` and `project.json`.
- A failed check appends its id to `KD_FAIL` (write chain step 1); the block exits once, after the last
  case.
- Negative checks use `grep -F` on a token that no expected line contains, e.g. `svc/app: tracked` and
  `backend/app: tracked`. They never anchor `^` against the 34-space evidence indent.
- The KD41 and KD41b dirs are removed by the EXIT trap, which is extended to them.

Cases:
- KD31 Depth 3 with a marker.
  - Setup: tracked `services/api/app/main.py` and `services/api/app/routes.py`; `server_roots: []`; rule
    `Server roots: none.`
  - Expected:
    - `MISSING +server-roots`;
    - exactly ONE line containing `services/api/app: tracked files under no server root`;
    - that line contains `add it to server_roots in .claude/project.json`;
    - the `N divergence(s)` count is one more than in KD33's run. The exit code is already 1 here
      because of the stamp divergence, so that count stands in for it.
  - Defect caught: no depth search, one line per file, a dropped remedy, or a status outside FAILING.
- KD32 Marker-less app.
  - Setup: tracked `backend/app/routes.py` only.
  - Expected: MISSING; the line names `backend/app`.
  - Defect caught: a `main.py`/`__init__.py` marker required.
- KD33 The root is the folder.
  - Setup: rule `` `backend/app` ``; `server_roots ["backend/app"]`; tracked `backend/app/routes.py`.
  - Expected: `ok +server-roots`, and no `tracked files under no server root`.
- KD34 The root contains the folder.
  - Setup: root `backend`; tracked `backend/app/routes.py`.
  - Expected: no `tracked files under no server root`.
- KD35 No addon.
  - Setup: marker removed (restored after the case); tracked `services/api/app/main.py`; roots `[]`.
  - Expected: no `tracked files under no server root`.
  - Defect caught: the addon gate is missing.
- KD36 Untracked folder.
  - Setup: `services/api/app/main.py` on disk, never `git add`ed.
  - Expected: no `tracked files under no server root`.
  - Defect caught: the check reads the disk.
- KD37 Segment bounds.
  - Setup: tracked `webapp/x.py`, `apps/y.py`, `app.py`, `myapp/z.py`, `src/app_x/w.py`.
  - Expected: no `tracked files under no server root`.
  - Defect caught: substring matching.
- KD38 Custom module_root.
  - Setup: `project.json` `.fastapi.module_root = "src_app"`, written with jq like `kd_roots`; tracked
    `svc/src_app/a.py` and `svc/app/b.py`.
  - Expected: a line naming `svc/src_app`, and no line starting `svc/app:`.
  - Defect caught: a hard-coded `app`.
- KD39 Root as a mere prefix string.
  - Setup: rule and roots `backend/ap`; tracked `backend/app/routes.py`.
  - Expected: a line naming `backend/app: tracked files under no server root`.
  - Defect caught: a bare `startswith(r)`.
- KD40a Root narrower than the folder (Q1).
  - Setup: roots `backend/app/api`; tracked `backend/app/api/r.py` and `backend/app/models.py`.
  - Expected: a line naming `backend/app`.
- KD40b Every file covered (Q1).
  - Setup: the same root with only `backend/app/api/r.py` tracked.
  - Expected: no line.
- KD41 Outside git (Q2).
  - Setup: a separate `mktemp -d /var/tmp/kd41.XXXXXX` holding:
    - copies of `kit-doctor.py` and `project_config.py`;
    - the marker;
    - `project_config.py defaults` with `server_roots = []`, written by jq;
    - `.claude/rules/02-architecture.md` containing `# Arch\n\n## Router\n`;
    - `app/main.py` on disk.
  - No git. Run under `env -u GIT_DIR -u GIT_WORK_TREE -u GIT_INDEX_FILE`, capturing `2>&1`.
  - Expected:
    - `skip +server-roots +app folders not checked: not a git repository`;
    - `ok +server-roots +no Backend section, no server root` still prints;
    - no `Traceback`.
  - Defect caught: an uncaught non-zero git exit.
- KD41b Git missing (Q2).
  - Setup: the same dir, run with `PATH` holding only a `python3` symlink. It follows the `$GH_WS/nogh`
    pattern at `test-kit-doctor.sh:193`, but in its own dir and without git.
  - Capture `2>&1`.
  - Expected:
    - `skip +server-roots +app folders not checked: git missing`;
    - the `ok +server-roots` rule row still prints;
    - no `Traceback`.
  - Defect caught: a `FileNotFoundError` raised out of the check.
- KD42 Nested segment, read as the twin reads it.
  - Setup: tracked `backend/app/app/x.py`; roots `[]`.
  - Expected: a line `backend/app: tracked…`, and no line `backend/app/app: tracked…`.
  - Defect caught: a matcher that diverges from `_split_root`'s non-overlapping finditer.
### Added at review
- KD43, round 1 (T1 pin): tracked `x/app/y/app/c.py` → `x/app/y/app`, never `x/app`, so the last
  non-overlapping match is pinned.
- KD44, round 1 (C1): roots `[backend/app]`, tracked `backend/app/routes.py`, `frontend/src/app/store.ts`
  and `android/app/build.gradle` → `ok`, no line. Only `.py` files are counted, as the twins count them.
- KD45, round 1 (C2), guarded in round 2 (R1): a tracked Latin-1 name `latin/app/caf\351.py` → no
  Traceback, the folder line and the summary. A filesystem that refuses the name gets a skip line.

## Vigilance
- Segment-bounded match only: `(^|/)<root>/`, last occurrence (KD37, KD42).
- Whole-segment coverage: `== r or startswith(r + "/")` (KD39).
- Per-file coverage (KD40a/b).
- Tracked files only, through `ls-files -z` (KD36).
- Gated on the addon marker; the kit source has none, so the kit's own doctor stays green.
- No uncaught exception from git (KD41); a degraded config stays `unchecked` (unchanged path).
- Deterministic output: sorted, deduplicated (KD31).
- `test-install.sh` runs the doctor on fresh installs: it must stay green (ship gate).
- No new hot-rule line; `02-architecture.md` is untouched.
- (critic F2) KD31 asserts the remedy text and exit 1.
- (critic F6) `git rm --cached` uses `--ignore-unmatch`; the KD41 dirs are in the EXIT trap.
- (critic F7) Negative greps are `-F` on `<folder>: tracked`, never anchored `^`; KD41 captures `2>&1`.
- (critic F8) KD41 and KD41b run with `GIT_DIR`, `GIT_WORK_TREE` and `GIT_INDEX_FILE` unset.
- (critic F9) KD31's failing-status check compares divergence counts with KD33's run, not the exit code.
- (critic F10) A count lives inside `[[ "$(grep -c …)" -eq 1 ]] || KD_FAIL+=(…)`, never as a bare
  assignment under `set -e`.

## Plan critic
- Pass 1: completeness 84, quality 58. FAIL on 4 Majors (F1, F3, F4, F5), rewritten.
- Pass 2: completeness 93, quality 86. F1, F3, F4 and F5 fixed; F9 and F10 went to Vigilance.
- Surviving blockers: none.

## Gate
- 2026-12-04: go.
- Contract: as written.
- Q1 → per-file coverage. A folder is reported when one of its tracked files is under no declared root
  (KD40a/KD40b).
- Q2 → no git, or git fails → a non-failing `skip server-roots` row, "app folders not checked: not a git
  repository | git missing" (KD41/KD41b).
- Q3 → the addon is detected by `.claude/skills/patterns/FASTAPI-ADDON.md` (KD35).
- RED observed on 40ffa2e: `KD block failed: KD31 KD32 KD38 KD39 KD40a KD42 KD41 KD41b`, exactly the
  planned list.
- amended 2026-12-04 KD42 (user's go):
  - Before: "`backend/app/app/x.py` → `backend/app/app`, last occurrence".
  - After: "→ `backend/app`, the twin `_split_root`'s non-overlapping finditer".
  - Reason: the twin never sees the second segment, so the TDD side takes `backend/app` as module root;
    the plan's reading of the twin was wrong. The code was unchanged.

## Acceptance criteria (verbatim from the spec)
- [ ] With the FastAPI addon installed and a tracked `services/api/app/main.py`, no declared root covering
      it: `server-roots` reports MISSING and names `services/api/app`. → KD31
- [ ] Same with a marker-less tracked `backend/app/routes.py` (no `main.py`, no `__init__.py`): MISSING,
      naming `backend/app`. → KD32
- [ ] A tracked `app/` folder under a declared root (the root itself, or a root that contains it) yields no
      such finding: the check stays `ok` when the rule and `project.json` agree. → KD33, KD34
- [ ] A project without the FastAPI addon, holding the same tracked `services/api/app/`, yields no such
      finding. → KD35
- [ ] An `app/` folder that exists on disk but holds no tracked file (ignored or untracked) yields no
      finding. → KD36
- [ ] A segment merely containing `app` (`webapp/`, `apps/`, `app.py`) is never read as the module root.
      → KD37
- [ ] A non-default `fastapi.module_root` (e.g. `src_app`) is the segment searched, not `app`. → KD38
- [ ] Outside a git repository, or when git fails, the check does not crash: the finding is skipped and
      the rest of `server-roots` still reports. → KD41, KD41b
- [ ] Every existing kit-doctor case stays green. → full `test-kit-doctor.sh` and the ship gates
