# Plan: backend-parallel-tests   (entry: docs/specs/backend-parallel-tests.md · research: docs/work/backend-parallel-tests/research.md · design: n/a)
Token profile: economy
Base: 9cd7877 (feat/whole-tree-staging, PR #59) — or main once #59 merges

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
L'addon FastAPI livre son propre module de parallélisation des tests backend (une base par worker xdist, tests de chronométrage mis à l'écart des workers), dans `.claude/hooks/`, rafraîchi à chaque install : c'est la version du kit qui fait foi. Le pattern et la règle backend disent comment le brancher (`-n auto`). L'install n'écrit rien dans `backend/`, donc EcoCrew continue de tourner avec son propre fichier jusqu'à sa petite passe de bascule.

### Ce que ça touche
~~~
LoopKit/
├── addons/fastapi/hooks/xdist_lib.py              (+) le module : nom de base par worker (Postgres + SQLite), création de la base Postgres, tri des tests de chronométrage
├── addons/fastapi/hooks/test_xdist_lib.py         (+) ses tests (python3 seul, valeurs écrites en dur)
├── addons/fastapi/skills/patterns/pytest-backend.md (~) section « Exécution parallèle » : import du module dans le conftest, pyproject (-n auto, pytest-xdist), passe chronométrage
├── addons/fastapi/rules/07-backend.md             (~) `-n auto` comme run par défaut (≤ 8 lignes, budget 290)
├── .claude/hooks/kit-doctor.py                    (~) xdist_lib.py déclaré « pas un hook » (sinon signalé muet)
├── .claude/hooks/test-hooks.sh                    (~) lance test_xdist_lib.py
└── .claude/hooks/test-install.sh                  (~) IN101 module livré/rafraîchi/absent sans l'addon ; IN102 backend façon EcoCrew intact
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table (le module nomme et crée des bases de test au moment des tests).

### Pourquoi chaque ajout
- `xdist_lib.py` dans `.claude/hooks/` : seul chemin d'addon que l'install copie et rafraîchit déjà (comme `tdd_py_lib.py`) — le kit prévaut sans toucher l'installeur.
- Ligne kit-doctor : sans elle, chaque projet FastAPI verrait « installé mais muet ».
- Alternative écartée : écrire dans `backend/` (première écriture de code projet, risque sur le conftest d'EcoCrew).

### Comment tu testes
1. `python3 addons/fastapi/hooks/test_xdist_lib.py` → vert.
2. `.claude/hooks/test-install.sh` → IN101 et IN102 verts.
3. Plus tard dans EcoCrew : remplacer l'import de `tests/xdist_support.py` par le module du kit → mêmes noms de base (`…_gw3`).

## Skips
- DB, Backend app, Front, Wiring : SKIP — kit addon files only.
- INTERFACE : SKIP — no user surface.

## Write chain (sequential)
1. `addons/fastapi/hooks/test_xdist_lib.py` (stdlib, run as `python3 <file>`, prints a one-line green summary, exits 1 on any failure) → run → red (module absent: ImportError reported as a failure, not a crash).
2. `addons/fastapi/hooks/xdist_lib.py` (stdlib only at import; English docstrings; no `Any`) → test green.
3. test-hooks.sh: `run_addon_xdist_lib` (copy of `run_addon_imported_symbols`), appended to `UNITS`.
4. test-install.sh IN101, IN102 → run → IN101 red on its doctor assertion (`xdist_lib.py` under "registered nowhere"), IN102 green by construction (a guard).
5. kit-doctor.py: `xdist_lib.py` in `NON_HOOKS` → IN101 green.
6. `patterns/pytest-backend.md` new section `## Parallel runs (pytest-xdist)` after `## conftest.py`: the conftest loading the module by path, the worker `DATABASE_URL` set before settings load, the Postgres database ensured per worker, the timing hook; `pyproject.toml` with `pytest-xdist` in dev deps, the `timing` marker registered, `addopts = "-n auto …"`; the coverage floor on the combined run (pass 1 `--cov-fail-under=0` in parallel, pass 2 `-n 0 -m timing --cov-append` with the floor, as EcoCrew's `scripts/test-all.sh`); the caveat on shared temp files and fixed ports between workers. `rules/07-backend.md`: Commands + pyproject `addopts` (≤ 8 lines, budget header unchanged).
7. kit-suites + kit-lint.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track. Branch `feat/backend-parallel-tests` from main if #59 has merged by EXECUTE, else stacked on `feat/whole-tree-staging` (PR base = that branch, merge #59 first).
- Shared foundations touched: none.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| addons/fastapi/hooks/xdist_lib.py | Create | kit-owned xdist helpers |
| addons/fastapi/hooks/test_xdist_lib.py | Create | stdlib kit tests of the module |
| addons/fastapi/skills/patterns/pytest-backend.md | Edit | parallel-run section |
| addons/fastapi/rules/07-backend.md | Edit | `-n auto` default |
| .claude/hooks/kit-doctor.py | Edit | NON_HOOKS entry |
| .claude/hooks/test-hooks.sh | Edit | run the module tests |
| .claude/hooks/test-install.sh | Edit | IN101, IN102 |

Permission widening: none

## Contracts
`.claude/hooks/xdist_lib.py` (installed), stdlib at import:
- `worker_database_url(base_url: str, worker: str | None) -> str` — EcoCrew-compatible name and output for Postgres; worker falsy → `base_url` unchanged. Postgres/other server URLs: database path segment `<db>` → `<db>_<worker>`, everything else (driver, creds, host, port, query) byte-kept. SQLite: `:memory:` and empty database unchanged (one memory DB per process already); a file `name.ext` → `name_<worker>.ext` (no ext → `name_<worker>`). A server URL with no database → `ValueError`.
- `create_database_sql(name: str) -> str` → `CREATE DATABASE "<name>"`; `name` must match `^[A-Za-z_][A-Za-z0-9_]{0,62}$`, else `ValueError` (never interpolated raw).
- `ensure_postgres_database(execute: Callable[[str], object], exists: Callable[[str], bool], name: str) -> bool` — creates when `exists(name)` is false (one `execute(create_database_sql(name))`), returns whether it created; never issues anything else. The conftest passes an AUTOCOMMIT connection's lookup and execute (shown in the pattern).
- `timing_split(nodeids: Iterable[str], timing: Collection[str], worker: str | None, markexpr: str, explicit_paths: bool = False) -> tuple[list[str], list[str]]` — EcoCrew-compatible: (marked, deselected); an id matches on its part before `[`; deselected only when `worker` and not `markexpr` and not `explicit_paths`.
- The project keeps its own timing set and base URL; the pattern loads the module by file path (`importlib.util.spec_from_file_location("xdist_lib", ROOT / ".claude" / "hooks" / "xdist_lib.py")`, `ROOT = Path(__file__).resolve().parents[2]` for a backend in a subfolder, `parents[1]` when the backend is the repo root), so no kit module shadows a project one (Q7).
- The URL's rest is kept as written (not re-rendered as SQLAlchemy does: query order and password quoting stay the caller's); a password must be percent-encoded, as SQLAlchemy also requires (Q6, stated in the docstring).

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None in the 05-testing sense (no utils/mapper/repository/services name; kit Python follows the kit's own cycle). The module's test file is still written and observed red first (write chain 1).

### Kit tests
#### `addons/fastapi/hooks/test_xdist_lib.py` (stdlib, literal expected values)
**Core behaviour**
- X1 a Postgres URL gets the worker suffix on its database: `postgresql+psycopg://ecocrew:ecocrew@localhost:5433/ecocrew_test_ship25b` with `gw3` → `postgresql+psycopg://ecocrew:ecocrew@localhost:5433/ecocrew_test_ship25b_gw3` (EcoCrew's literal).
- X2 outside xdist (`None` and `""`) the URL is returned unchanged.
- X3 two workers on the same base get distinct names: `gw0` → `…/app_test_gw0`, `gw1` → `…/app_test_gw1`.
- X4 the query string and credentials are kept: `postgresql://u:p%40ss@db.local/app_test?sslmode=disable` with `gw1` → `postgresql://u:p%40ss@db.local/app_test_gw1?sslmode=disable`.
**SQLite**
- X5 `sqlite+aiosqlite:///:memory:` with `gw0` → unchanged; an empty database `sqlite://` and `sqlite+aiosqlite://` with `gw0` → unchanged (in-memory, never a stray file).
- X6 a relative file `sqlite+aiosqlite:///./test.db` with `gw2` → `sqlite+aiosqlite:///./test_gw2.db`; an absolute `sqlite:////tmp/t.db` with `gw0` → `sqlite:////tmp/t_gw0.db`; no extension under a dotted folder `sqlite:///./data/app` with `gw1` → `sqlite:///./data/app_gw1`; a query kept after the file `sqlite:///./t.db?mode=rwc` with `gw0` → `sqlite:///./t_gw0.db?mode=rwc`.
- X6b SQLite outside xdist: `sqlite:///./test.db` with `None` → unchanged; `gw0` and `gw1` on it → `test_gw0.db`, `test_gw1.db` (distinct).
**Errors**
- X7 a server URL with no database (`postgresql://u@h/`) with `gw0` raises `ValueError`.
- X8 `create_database_sql("ecocrew_test_gw0")` → `CREATE DATABASE "ecocrew_test_gw0"`; `a"b`, `x; DROP`, `1abc` and a 64-char name each raise `ValueError`.
- X9 `ensure_postgres_database`: absent → exactly one statement sent, `CREATE DATABASE "app_test_gw0"`, returns True; present → nothing sent, returns False (the statements recorded by the fake execute are the only trace of the effect).
**Timing**
- X10 in worker `gw0`, no `-m`, no explicit path: ids in the timing set (and `t.py::slow[1]` by its base `t.py::slow`) are marked and deselected; other ids untouched.
- X11 with `-m timing`: marked, none deselected.
- X12 with explicit paths: marked, none deselected.
- X13 outside xdist: marked, none deselected.

#### `.claude/hooks/test-install.sh`
- IN101 "the FastAPI addon ships `.claude/hooks/xdist_lib.py` identical to the kit's, refreshes an edited copy with a backup, and a non-FastAPI install has none":
  - `--fastapi` target: file present, `cmp` equal to `addons/fastapi/hooks/xdist_lib.py`; `kit-doctor.py` run on that target (output captured with `|| true`, its exit is not this case's) prints no line naming `xdist_lib.py`, and prints at least one line (an empty capture fails the case);
  - append `# local` → reinstall `--fastapi` → equal again, exactly one `.claude/kit-backup/*/.claude/hooks/xdist_lib.py` equal to the edited copy (IN32 shape);
  - a plain install (no addon) → no `.claude/hooks/xdist_lib.py`.
- IN102 "an install over an EcoCrew-shaped backend leaves every file under backend/ byte-identical": a target holding `backend/pyproject.toml`, `backend/tests/conftest.py` (importing `tests.xdist_support`), `backend/tests/xdist_support.py`; checksum list of `backend/` before; install `--fastapi`; checksum list after identical, and no new file under `backend/`.

## Vigilance (carried from research)
- SQLite handled explicitly (no `:memory:_gw0`, suffix before the extension, no `None_gw0`).
- EcoCrew-compatible names and signatures; X1 uses EcoCrew's literal.
- Stdlib-only at import; no sqlalchemy import anywhere in the module.
- `CREATE DATABASE` name validated, never raw.
- A reinstall without `--fastapi` keeps the module (IN56 shape) — acceptable, same as `tdd_py_lib.py`.
- `NON_HOOKS` lists the module.
- 07-backend.md within budget; `test-rules-floor.sh` green.
- `timing_split` keeps every test under `-m` or explicit paths.
- English docstrings/comments only (english-comments hook), no `Any`.
- F2: AC2 proved for SQLite too (X5, X6b).
- F3: the pattern ships the two-pass floor, the `timing` marker registration and the temp files/ports caveat (step 6); a copy-paste `addopts` with the floor and `-n auto` alone must not be presented as the gate.
- Q1: IN101 observed red on the doctor line before NON_HOOKS (step 4 then 5).
- Q4: `-n auto` in addopts reaches `tdd-prove-red-py` (`sanitized_addopts` keeps `-n`): review checks the prover on an `-n auto` project (output parsing, worker start under RUN_TIMEOUT); if it breaks, the prover adds `-n 0` — or a follow-up.
- Q5: stacked PR on `feat/whole-tree-staging`: after #59 merges its branch must be deleted (GitHub retargets to main) or the PR base switched to main before merging this one.
- Q6, Q7, Q8: in the contracts above.

## Acceptance criteria (carried from the entry artifact)
- [ ] An install with `--fastapi` ships the module at its `.claude/` path; an install without the addon does not; a reinstall over an older copy replaces it.
- [ ] The module gives each xdist worker its own database name from the same base URL (`gw0`, `gw1` distinct, no suffix outside xdist), for SQLite and Postgres URLs, proved by kit tests with literal expected names.
- [ ] Inside an xdist worker the `timing`-marked tests are deselected unless asked for explicitly; outside xdist they run (kit test).
- [ ] `patterns/pytest-backend.md` shows the conftest importing the module from a backend in a subfolder, and the `pyproject.toml` lines (`pytest-xdist`, `-n auto`, coverage floor); `rules/07-backend.md` names `-n auto` as the default run.
- [ ] An install over a fixture shaped like EcoCrew (`backend/tests/conftest.py` importing its own `xdist_support.py`) leaves every file under `backend/` byte-identical.
- [ ] `kit-suites.sh` and `kit-lint.sh` green.

## Plan critic
- pass 1: completeness 86, quality 82 — F1 (Major, empty SQLite DB untested) → X5 extended; F2, F3, Q1-Q8 Minor → cases / write chain / contracts / Vigilance.
- pass 2: completeness 95, quality 91 — F1 fixed, no new finding.
- surviving blockers: none

## Gate
- 2026-12-14 go
- Contract: as written
- Module name/place → `.claude/hooks/xdist_lib.py`, loaded by path in the conftest
- Scope → pure helpers + `ensure_postgres_database(execute, exists, name)`
- Timing tests → project-owned set passed in; the hook applies the marker
- Branch: stacked on feat/whole-tree-staging (PR #59 still open at the go)
