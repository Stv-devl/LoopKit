# Research: small-anywhere   (entry: docs/specs/small-anywhere.md)
Token profile: economy

Paths are LoopKit's unless they start with `ecocrew/`. EcoCrew's `small-*.sh`, `kit-track.py` and
`next-feature-on-clear.py` are byte-identical to LoopKit's.

## Pattern to follow
- **Fork and close of a kit-local track**: `.claude/scripts/kit-track.py` (`fork` :225-271, `rollback`
  :274-281, `close` :393-446). It copies the git-ignored kit and docs, then writes
  `.claude/.kit-snapshot` with `slug`, `base`, `base_sha` and the sha256 of every copied file (:253-257).
  Already called by `/loop:tracks` and `.claude/guides/loop/fork.md`.
- **Configuration read by a Python kit script**: `.claude/hooks/kit-audit-surface.py:236-258`,
  `project_config.load_strict`, a refusal on `ConfigError`, anchors `("",) + app_roots`: the repo root
  always counts as an app folder, next to the declared ones.
- **Python layer and test mirror**: `addons/fastapi/hooks/tdd_py_lib.py` `is_test_first_impl` :299-317,
  `test_for_impl` :350-360 (`backend/app/services/x.py` → `backend/tests/services/test_x.py`).
- **`Contexte` question**: `.claude/commands/loop/plan.md` step 7, "A large context, not supervised".

## Wiring points
- `small-paths.sh`: no config read. `src/*` only (:41), foundations literal (:12), anchor
  `FOUNDATIONS=(` (:9) that test P3 edits with sed (`test-small-lane.sh:100-118`).
- `small-lib.sh`: `small_layer` :50-74 (every `.py` → `unmapped`), `small_test_of` :77-79,
  `small_needs_test` :82-90, `small_tdd_load` :15-26 (unreadable config → exit 3).
- `small-dispatch-check.sh`: kit-local refusal :36-39, dirty check on `src/` :98, "exists" through
  `HEAD:<spec>` :109-113, in-flight list from the spec commit :115-154, test required :168-172.
- `small-scope.sh`: spec commit :24-28, `Files` read from git :30, diff against `<spec commit>^`
  :41-43, "spec edited" :46-48.
- `small-plan.sh`: `Base:` sha :42, Create/Edit :47, TS test regex :62, `CHAIN` holds `DB` and
  `backend`, which `small_layer` never prints :66-68.
- `kit-track.py`: contracts exempted from the dirty refusal are `docs/specs/<slug>.md` and the story
  :236, never `docs/specs/small/<name>.md`. `close` prints a loop-only next step :446.
- `--status` is no script: a table the model follows, `.claude/commands/loop/small.md:20-29`.
- `.claude/hooks/project_config.py`: the shell records (:405-425) export `app_roots`, `module_root`,
  `tests_root`, not `server_roots`; `load` gives defaults when the file is absent, raises when malformed.
- Contract gate text: `.claude/guides/loop/auto.md:54-85`. Rule to narrow:
  `.claude/commands/loop/orchestrate.md`, "Phase boundaries", last bullet.
- Prompts that become false: `commands/loop/small.md` steps 4, 7, 8, `--status`, `## Rules` first bullet;
  `guides/loop/small.md` ejection and Ship cleanup; `commands/loop/tracks.md:237-240`;
  `guides/10-worktrees.md:151-161`; `README.md:101-109`.
- Tests: `test-small-lane.sh` (groups paths, plan, dispatch, scope, clear, kitlocal; floor 94 cases
  :707), `test-kit-track.sh` (KT1-KT50), `test-workflow-contracts.sh:966-986, 1066-1131, 2436-2462`.
  All suites: `.claude/scripts/kit-suites.sh`. Lint: `kit-lint.sh` (shellcheck, ruff).

## Reusable
- `kit-track.py fork|close` with its rollback, sha256 manifest and conflict handling.
- `project_config.py` as the one configuration reader (`load_strict`, `load`).
- The mirror rule of `tdd_py_lib.py`. The file itself is addon code, absent from a project without
  the FastAPI addon and from LoopKit's `.claude/hooks/`, so the kit core cannot import it.
- `kit_local` (`kit-track.py:84-87`), the same test as `small-dispatch-check.sh:36-38`.

## Blast radius
- `next-feature-on-clear.py` is imported by `small-dispatch-check.sh:43` and is silent in a `small-*`
  worktree and in any worktree holding `.kit-snapshot`: nothing to change for small there.
- `enforce-git-workflow.sh:2539-2561` denies a bare `git worktree add` on a kit-local project;
  `kit-track.py` is not concerned.
- `.claude/settings.json:58` allows `kit-track.py fork *`. `close` is left out on purpose, and
  `WT9.2` asserts it: a close asks the user. `install.sh:541-545` holds the installed copy.
- `loop-record.py` reads gate answers by header (:117-139, :308-328, :378-407): one more question with
  another header changes nothing. `AskUserQuestion` takes 4 questions at most (its own schema).
- `kit-manifest` and `install.sh:470-482` ship new files of `.claude/scripts/` with no edit.
- Consumers of `app_roots`, all reading it as an **app folder that contains `src/`**:
  `commands/loop/ship.md:59` (`. + "/src"`), `hook-guarded.sh:201-203, 371-377` (`<root>/package.json`,
  `<root>/src/setupTests.*`), `docs/ADAPTATION.md:508-512` (`frontend`), `kit-audit-surface.py:258`.

## Live DB state
n/a

## External surface
n/a — no third party. `git worktree remove` deletes ignored files without `--force`
(`.claude/guides/10-worktrees.md:147-148`).

## Écarts avec la vue
No `## Pour toi` in this spec (`moi`). Three statements of the spec that the code refutes:
- `app_roots` holds app folders, not source folders: EcoCrew must declare `frontend`, and the sources
  are `frontend/src`. The spec says "when `frontend/src` is declared"; taken literally, `/loop:ship`
  would scan `frontend/src/src` and the guard would stop protecting `frontend/package.json`.
- "`src` when none is declared" would refuse `src/` in CRMperso, which declares two tool folders under
  `app_roots` and keeps its app in `src/` with a versioned kit. Today small accepts `src/` there. The
  rest of the kit always counts the repo root as an app folder.
- `kit-track.py` does not "already solve" the fork for small: a spec written in the worktree after the
  fork is missing from the snapshot, and `close` would only report it, then delete it.

## Traps (points of vigilance for the review)
- A kit-local small ticket without a spec commit must not read as a failed dispatch: that state makes
  every later dispatch wait (`small-dispatch-check.sh:129-133, 160`).
- A bare `git worktree remove` on a kit-local ticket destroys `docs/work/small-<name>/`. Only a ticket with
  nothing to keep may get it.
- `close` refuses an unmerged branch without `--merged`: an ejected ticket needs its own honest way
  out, never `--merged` on a branch that is not merged.
- The ejection marker `docs/work/small-<name>/ejected` is ignored in EcoCrew: it is read on disk there,
  never through git.
- `small-scope.sh` runs in the worktree: the spec reference must be one that an edit of the spec does not
  move. On a kit-local ticket that is the sha256 in `.kit-snapshot`.
- `small-scope.sh` lists changes with `--exclude-standard`: the copied kit and docs are ignored, so they
  are not drift. This stops being true if one of them is not ignored.
- An unreadable `project.json` refuses; an absent one keeps today's behaviour (the suite's path
  fixtures have none and expect `ok`).
- `server_roots` also holds `backend/alembic` and, in LoopDesk, `src-tauri`; a root counts as Python
  only when its last segment is `fastapi.module_root`.
- Never import `tdd_py_lib.py` from the kit core. The mirror rule written in small must give the same
  answer as the addon's: one test compares the two.
- Foundation matching ignores case and `*` spans `/` (`small-paths.sh:29-38`): keep both for each root.
- `small-dispatch-check.sh` must leave no `__pycache__` (test D20): `python3 -I -B`.
- The dirty check before the go and the one of `kit-track.py fork` must agree, or the go is given
  and the fork then refuses.
- The `Contexte` question never adds itself on an unknown size, nor when supervised.
- After `/clear puis go`, the handoff must name the next phase, the branch must be `feat/<slug>` and the
  record must be written, in that order, before the turn ends.
- `test-workflow-contracts.sh` PR39 pins "Not supervised, `auto`: never request, never stop": the rule stays,
  with the Contract gate named as the one exception.
- Every path of this pass is kit code: each write may prompt, and `auto` would deny it. Mode stays `moi`.

## Open questions
1. What does EcoCrew declare? Proposed: `app_roots: ["frontend"]`; small accepts `<app root>/src/*`.
   The acceptance criterion is read as "when `frontend` is declared".
2. Is the repo root's `src/` still accepted when `app_roots` is not empty? Proposed: yes, always, as the
   rest of the kit does; without it CRMperso loses small.
3. Kit versioned but `docs/` ignored: no known project is in that case. Proposed: refuse the dispatch
   with one clear line, rather than invent a third place to store the spec's reference.
4. Kit-local but `docs/` versioned: fork with `kit-track.py`, spec committed first as today. Proposed: yes.
5. How does an ejected kit-local ticket close? Proposed: `kit-track.py close small-<name> --ejected`, which
   accepts the unmerged branch only if the marker is present, keeps the branch and brings the docs back.
6. Python paths refused as foundations beside `core/*`, `main.py` and migrations. Proposed: also
   `tests/conftest.py` and the package's own `__init__.py`; `models/*` too, since a model change is a
   schema change, which S2 already excludes.
7. Python run-once command: no setting holds it. Proposed: the spec's `## Verify` carries it, and the
   prompt gives the form `python -m pytest <test file>` from the folder above the server root.
8. `--status`: a table run by the model, or a script? The criterion asks that each state be recognised
   on a fixture, which needs something to run. Proposed: one read-only script, `small-status.sh`.
