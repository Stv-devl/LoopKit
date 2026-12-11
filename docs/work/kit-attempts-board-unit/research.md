# Research: kit-attempts-board-unit   (entry: docs/specs/kit-attempts-board-unit.md)
Token profile: economy

## Pattern to follow
- Root fallback, same shape one script over: `kit-gate-route.py` `enter_root` (added by PR #50, d4ad20b): when `docs/work/<slug>` is not a directory from cwd, `git rev-parse --show-toplevel` (cwd's own work tree, so worktree-aware) and use it; cwd outside any work tree → left as it is. Here the spec asks to rebase the **paths** (artifact, board), not to `chdir`: `log_health` reads `CLAUDE_PROJECT_DIR` or cwd (`.claude/hooks/kit-attempts.py:41`) and is out of scope.
- Board matching today: `block_board` `.claude/hooks/kit-attempts.py:69-93` — table rows (`|`-prefixed), cells stripped, `len(cells) >= 5 and cells[0] == unit`, exactly one match else the #49 reason `unit '<u>' matched <n> board lines` (`:85-86`); state cell is `cells[3]` (`:88`).
- Suite: `.claude/hooks/test-attempts.sh` (154 lines). Scratch from `mktemp -d` (not a git repo) `:5-13`, fixture board `.claude/hooks/fixtures/_harness/backlog.md` (header + `| Example bug | docs/work/example/debug.md | BUG | IN LOOP | — |`); helpers `refused` (runs from `$SCRATCH/a/b`, exit 2 + message) `:35-46`, `mb_fail`/`mb_ceiling` (3 fails, exit 3, JSON, exactly one stderr line, no Traceback) `:78-101`; case ids MB1-MB5, HJ1-HJ2; HJ kept last on purpose (`:134-135`).

## Wiring points
- `main` `.claude/hooks/kit-attempts.py:124-162`: parse → `artifact_allowed(args.artifact)` `:134` / `board_allowed(args.board)` `:136` (exit 2 via `refuse` `:119-121`) → `path = args.artifact.parent / "attempts.json"` `:138` → `block_board(args.board, …)` at the ceiling `:154-159`. The root fallback slots in before `:134`, so the allow checks see the rebased path unchanged.
- `artifact_allowed` `:105-111`, `board_allowed` `:114-116`, `clean_prefix` `:96-102`: all on `path.resolve().parts`.
- Prompt: `.claude/commands/loop/orchestrate.md:119-127` — the example `--unit "<exact Feature / story cell>"` `:121` and the sentence "writes … into the exact unit cell" `:124-125`. Other callers (`review.md:255-256`, `plan.md:149,234,254`, `interface.md:97`, `orchestrate.md:190,197,304,308`) pass no `--unit`: unchanged.
- CI: `.github/workflows/kit-ci.yml:67` runs `test-attempts.sh`; `test-workflow-contracts.sh:881` lists it among the K2 suites.

## Reusable
- `enter_root`'s git call shape (`kit-gate-route.py`, `subprocess.run(["git","rev-parse","--show-toplevel"], capture_output=True, text=True, check=False)`).
- `mb_fail` / `mb_ceiling` helpers and the fixture board — extend, do not rewrite.
- The #49 warning text and exit-3 contract (`:85-86`, `:157-162`).

## Blast radius
- No prose pin on `exact Feature / story cell`: the string exists only in `orchestrate.md:121` (repo grep, `docs/` excluded); `test-workflow-contracts.sh` pins only `kit-attempts.py` + `without \`--board/--unit\`` on the small branch (`:487-491`) and the allow globs (`:795`, `:1941-1945`). No `.claude/overlays/commands/loop/orchestrate.md` (overlays hold only `ship.md`).
- `# cwk-guard-api: 1` (`kit-attempts.py:2`): PR #50 changed `kit-gate-route.py` (also api 1) without a bump; nothing here changes a guard contract.
- Existing `refused` cases run from `$SCRATCH/a/b` with relative `docs/work/…` paths (`:47-58`): the scratch is not in a git work tree, so the fallback finds no top level and they keep refusing — as long as the fallback is a no-op outside a work tree.
- Lint: ruff `E4,E7,E9,F` on `.claude/hooks`, shellcheck `-S warning` on the suite (memory: run both locally before ship, `uvx ruff@0.17.4`, `uvx --from shellcheck-py shellcheck`).

## Live DB state
n/a

## External surface
n/a — git CLI only, `rev-parse --show-toplevel` already used by `kit-gate-route.py` and `loop-record.py:103`.

## Écarts avec la vue
- mineur — « Même commande depuis `backend/` » → the shell guard denies a kit script run **by relative path** from a nested folder (`kit-cwd`, `prevent-destructive-commands.sh:1113-1127`); from `backend/` the command works with the script given by its absolute path (or from a plain terminal). The fix is in the script, the test drives it with an absolute script path.
- mineur — « `kit-attempts fail <slug>` … échouent » → a slug is not accepted and stays OUT (spec Scope OUT); today the real failure from a subfolder is silent: `docs/work/x/plan.md` passes `artifact_allowed` and `attempts.json` is created under `backend/docs/work/x/` (`:105-111`, `:138`, `write_atomic` `mkdir parents` `:27`), the board is reported not found.

Écarts majeurs : aucun.

## Traps (points of vigilance for the review)
- The silent wrong write: from a subfolder the artifact path already passes the allow check, so the fallback must run **before** `artifact_allowed` and `attempts.json` must land at the root, never under the subfolder.
- Fallback trigger: only a relative path whose first segment is `docs`, only when it is missing from cwd, only inside a git work tree; absolute paths, paths already present from cwd, and a cwd outside any work tree are untouched (the existing `refused` cases depend on it).
- After rebasing, `artifact_allowed`/`board_allowed` apply unchanged: `docs/work/../../.claude/x/plan.md` and `docs/product/../../src/a.md` shapes must still exit 2.
- Worktree-aware: the top level is the cwd's own work tree (`git rev-parse --show-toplevel`), never the main tree; a `.claude/worktrees/<t>/backend` cwd resolves to the track.
- Unit matching: a line counts once even when column 1 and column 2 both equal the unit; a unit equal to column 1 of one line and column 2 of another is 2 matches → #49 warning, board byte-identical, exit 3.
- Matching stays exact string equality on stripped cells — no path normalisation (`./docs/…`), no slug, no case folding.
- The ceiling JSON on stdout and the single stderr warning line (MB contract) must not change.
- Tests needing a git work tree must `git init` their own scratch dir; the existing scratch must stay non-git so B2a cases keep their meaning. New cases go before HJ (kept last).

## Open questions
1. "Missing from cwd" for the artifact: test the artifact file itself, or its `docs/work/<slug>` directory (what `enter_root` tests, and where `attempts.json` lives)? Research suggests the directory: a `fail` on a plan not yet written still targets the right folder, and both paths agree with #50.
2. Board and artifact resolved independently (each its own existence check) or together from one decision? Research suggests independently, each by the same rule: a board missing from cwd while the artifact exists there is still the root's board.
