# Research: kit-doctor reports a FastAPI app folder no server root covers   (entry: docs/specs/doctor-server-root-coverage.md)
Token profile: critical

Inline research on the main thread: two files plus their direct readers. No explorer was launched, since
the surface is one check and one test file.

## Pattern to follow
- `check_server_roots` (`.claude/hooks/kit-doctor.py:146-156`) already adds an on-disk finding to the
  rule/`project.json` twin: `on_disk = [Finding("server-roots", MISSING, "a declared server root is not on
  disk", [f"{root}: not a directory  →  move it back, or correct server_roots in {PROJECT_JSON}" …])]`.
  The new finding is a third list built the same way and returned in the same concatenation.
- The git call style is `subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", str(ROOT), …],
  capture_output=True, text=True)`, catching `FileNotFoundError` → `skip(…, "git")`
  (`kit-doctor.py:686-692`).
- The test harness lives in `.claude/hooks/test-kit-doctor.sh`.
  - KD14/KD28-KD30 at :370-402 use `kd_roots '<json>'`, which writes a `project.json` with
    `.server_roots = $r` into `$SCRATCH` and runs the copied `kit-doctor.py`.
  - `$SCRATCH` is already a git repo (`git -C "$SCRATCH" init -q`, :34), and `KD_ARCH` holds the rule.

## Wiring points
- `CHECKS` (`kit-doctor.py:1573-1586`): `check_server_roots` is already in `twins`; no new row is
  needed.
- Exit code: `main()` returns 1 when any finding's status is in `FAILING` (`kit-doctor.py:~1626`),
  and MISSING is failing (the existing on-disk MISSING makes KD29 red). A new MISSING therefore turns
  the doctor's exit to 1.
- `project_values()` (`kit-doctor.py:93-109`) gives `config`.
  - `config.fastapi["module_root"]` is the validated segment (`project_config.py:302`, `_segment`).
  - `config.server_roots` is the tuple of declared roots (`project_config.py:96`).

## Reusable
- The module-root match comes from `addons/fastapi/hooks/tdd_py_lib.py:212-233` (`_split_root`).
  - `re.finditer(r"(?:^|/)%s/" % re.escape(root), rel)` keeps the LAST match.
  - The prefix is everything before it.
  - It mirrors `enforce-backend-layers.py`'s `MODULE_ROOT`.
  - kit-doctor cannot import the addon library: it is absent from the kit source's `.claude/hooks/` and
    from a core install. The same regex is restated, and the comment names its twin.
- Coverage is decided the way the audit reads it: `path == r or path.startswith(r + "/")`
  (`kit-audit-surface.py:168`). That reading is what decides whether `authz` arms, so it is the definition
  to copy.
- Whether the addon is installed is shown by its marker:
  - `install.sh:155-159` `addon_marker fastapi` → `.claude/skills/patterns/FASTAPI-ADDON.md`, the file
    install itself reads to know a previous run installed the addon (`install.sh:794-797`);
  - the kit source does not carry that file under `.claude/skills/patterns/`, checked by `ls`, so the new
    finding never fires on the kit repo itself.

## Blast radius
- Only `check_server_roots`'s return value changes. `kit-doctor.py` is called by `/kit:doctor`,
  `/kit:init` (final step), `test-kit-doctor.sh`, `test-install.sh` (doctor run on a fresh install) and CI
  through those suites.
- A fresh `--fastapi` install in `test-install.sh` has a git repo? To check in plan: if the fixture
  tracks an `app/` without declaring it, the new MISSING would turn that suite red. Fixtures that run
  the doctor on an installed tree with the addon are the risk.
- No other reader of `server-roots` output: `kit-health`/`health` read jsonl, not the doctor.

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- The segment match must be bounded: `webapp/`, `apps/`, `myapp/`, `app.py` and `src/app_x/` must not
  match. The only shape is `(^|/)<root>/`.
- Take the LAST occurrence (the TDD side's choice). `backend/app/app/x.py` → folder `backend/app/app`.
- Prefix coverage must test a whole segment. `backend/ap` must not cover `backend/app`, so the test is
  `== r or startswith(r + "/")`, never a bare `startswith(r)`.
- A root narrower than the folder (`backend/app/api` declared, `backend/app/models.py` tracked) leaves
  files outside the audit (Open question Q1).
- Use tracked files only (`git ls-files`): an ignored `app/` (a venv's site-packages holding
  `…/app/…`) must not report. A tracked vendored tree still would; that is accepted, since it is in git.
- `git ls-files` prints quoted paths for non-ASCII names unless `-z`, so use `-z`.
- Outside git, or when git fails, the check must not raise. Today an uncaught `CalledProcessError` would
  abort the whole doctor run.
- A degraded config (`project_values()` → None) already returns `unchecked` before this code: keep it so.
- Each folder is reported once, sorted, so the output is deterministic for `grep -F` in tests.
- An existing installed-fixture suite (`test-install.sh`) that runs the doctor on a `--fastapi` install
  must stay green.
- Large repos: one `ls-files` call, linear scan; no per-file subprocess.

## Open questions
- Q1: What does a declared root narrower than the app folder mean (`backend/app/api` declared,
  `backend/app/models.py` tracked)? Proposed: coverage is per tracked file. The folder is reported when
  at least one of its tracked files lies under no declared root, because that file would not arm the
  audit.
- Q2: How does the check degrade without git (not a repo, git missing, non-zero exit)? Proposed: one
  `skip` row `server-roots` "app folders not checked: <git missing | not a git repository>". It is not
  failing, and the rule/`project.json` rows still print.
- Q3: How is the addon detected? Proposed: `.claude/skills/patterns/FASTAPI-ADDON.md` exists, which is
  install's own marker. Alternatives were rejected:
  - `07-backend.md`: shipped by both backend addons' rules.
  - `server_roots` non-empty: misses exactly the undeclared case.
