# Plan: kit-attempts marks the board from a story path, from any subfolder   (entry: docs/specs/kit-attempts-board-unit.md · research: docs/work/kit-attempts-board-unit/research.md · design: n/a)
Token profile: economy
Base: df6d08f

## Skips
- DB : SKIP — no database.
- Backend / Front / Wiring : SKIP — one kit Python script, already wired (`kit-ci.yml:67`, `install.sh:399`).
- INTERFACE : SKIP — no screen.

## Write chain (sequential)
1. RED — the main thread inserts BU1-BU10 into `.claude/hooks/test-attempts.sh`, as one block right before the HJ2/HJ1 block (HJ stays last), then runs the suite. It must fail on BU1 (stderr `matched 0 board lines`, no BLOCKED line). `test-writer` is not used: its guard refuses kit shell suites (precedent: kit-attempts-missing-board).
2. GREEN — `.claude/hooks/kit-attempts.py`: unit match on column 1 or 2 in `block_board`; `from_root()` applied to the artifact and the board in `main()` before the allow checks. Run the suite after each of the two changes.
3. Prompt — `.claude/commands/loop/orchestrate.md:119-127`: the `--unit` example names the story path.
4. Tests — the whole `test-attempts.sh`; at ship `test-workflow-contracts.sh`, `test-hooks.sh`, `kit-lint.sh` (ruff + shellcheck).
5. Refactor — none planned beyond the minimal code.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: none.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/hooks/kit-attempts.py` | Edit | `block_board` matches `cells[0] == unit or cells[1] == unit`; new `from_root()`; `main()` rebases artifact and board before `artifact_allowed`/`board_allowed` |
| `.claude/hooks/test-attempts.sh` | Edit | BU1-BU10, pure insertion before HJ2 |
| `.claude/commands/loop/orchestrate.md` | Edit | `--unit` example and the sentence after it name the story path |

Permission widening: none

## Contracts
- `from_root(path: Path, probe: Path) -> Path` — returns `<top>/<path>` when all hold, else `path` unchanged:
  - `path` is relative and its first part is `docs`;
  - `probe` does not exist from cwd (`probe.exists()` false);
  - `git rev-parse --show-toplevel` (run in cwd, `capture_output=True, text=True, check=False`) exits 0 with a non-empty top level whose `resolve()` differs from `Path.cwd().resolve()`.
  A missing `git` binary (`FileNotFoundError`/`OSError` from `subprocess.run`) leaves `path` unchanged.
- `main()`: `args.artifact = from_root(args.artifact, args.artifact.parent)` (open question 1: the probe is the `docs/work/<slug>` folder, where `attempts.json` lives, as `kit-gate-route.py` `enter_root` does); `args.board = from_root(args.board, args.board)` when given (open question 2: each path decided independently). Both before `artifact_allowed` (`:134`), so `attempts.json` (`:138`) and the board land at the top level. `artifact_allowed`, `board_allowed`, `clean_prefix` unchanged.
- `block_board`: a row matches when `len(cells) >= 5 and (cells[0] == unit or cells[1] == unit)`; one row counts once whatever cell matched. Exactly one matching row → write as today; otherwise the #49 reason `unit '<unit>' matched <n> board lines` unchanged. Matching stays exact equality on stripped cells.
- `log_health` unchanged (out of scope).
- Prompt `orchestrate.md:121`: `--unit "<story path from the Entry artifact column, or the exact Feature / story cell>"`; `:124-125` "into that line's state cell".

## Test plan (gate — validated before EXECUTE)

### Test-first — `.claude/hooks/test-attempts.sh` (kit shell suite, frozen after the go)
This plan corrects a defect: BU1 reproduces it (ecocrew 2026-12-10, review at 3 failures, line not marked BLOCKED).

Shared fixtures (literals, written in the block):
- `BU_LINE='| plan x 2.3 — titre | docs/stories/x/2.3.md | full | IN LOOP | — |'`, `BU_DONE='| plan x 2.3 — titre | docs/stories/x/2.3.md | full | BLOCKED — <key> failed 3x : three | — |'` with `<key>` the case's gate key;
- a board is the fixture's two header lines plus the case's rows, under `$SCRATCH/docs/product/` (non-git scratch) for BU1-BU5;
- BU1-BU5 use `mb_ceiling <key> --board <b> --unit <u>` where stderr must be one line, or, where stderr must be empty, the same three calls asserting `[[ ! -s mb.err ]]`; each case its own gate key `bu1`…`bu10`;
- BU6-BU10 build a git repo `$SCRATCH/bugit` (`git init -q`), with `docs/work/bu/plan.md`, `docs/product/backlog.md` (headers + `BU_LINE`), `src/a.md` (`untouched`), and an empty `backend/`; calls run in a subshell `(cd "$SCRATCH/bugit/backend" && python3 "$HOOKS_DIR/kit-attempts.py" …)` with relative `docs/…` paths.

**Reproduction**
- [ ] BU1 third fail with `--unit docs/stories/x/2.3.md` on a board holding `BU_LINE`: exit 3, JSON `.blocked == true and .count == 3 and .gate == "bu1"`, stderr empty, the board holds exactly `BU_DONE` (key `bu1`) and no `IN LOOP` row left.

**Business rules**
- [ ] BU2 a path in column 2 of two rows (`BU_LINE` and `| plan y 1.1 | docs/stories/x/2.3.md | full | IN LOOP | — |`): exit 3, one stderr line holding `kit-attempts: unit 'docs/stories/x/2.3.md' matched 2 board lines, unit not marked BLOCKED`, board byte-identical (`cmp` against a copy taken before the third call).
- [ ] BU3 a path in column 2 of one row and column 1 of another (`BU_LINE` and `| docs/stories/x/2.3.md | docs/stories/y/1.1.md | full | IN LOOP | — |`): same as BU2 (count 2, byte-identical, exit 3).
- [ ] BU4 `--unit 'plan x 2.3 — titre'` (exact column 1) on a board holding `BU_LINE`: exit 3, stderr empty, board holds `BU_DONE` (key `bu4`). The existing `Example bug` case (`:15-26`) stays as well.

**Edge cases**
- [ ] BU5 a row whose columns 1 and 2 both equal the unit (`| docs/stories/z/9.9.md | docs/stories/z/9.9.md | full | IN LOOP | — |`, only row): counted once → exit 3, stderr empty, row becomes `| docs/stories/z/9.9.md | docs/stories/z/9.9.md | full | BLOCKED — bu5 failed 3x : three | — |`.
- [ ] BU6 from `bugit/backend/`, three `fail docs/work/bu/plan.md bu6 <one|two|three>`, the third with `--board docs/product/backlog.md --unit docs/stories/x/2.3.md`: exit 3; `bugit/docs/work/bu/attempts.json` has `.bu6.count == 3`; `bugit/backend/docs` does not exist; the root board holds `BU_DONE` (key `bu6`); stderr empty on the third call.
- [ ] BU7 from `bugit/backend/`, `--board docs/product/../../src/a.md` at the third fail (artifact `docs/work/bu/plan.md`, gate `bu7` with two prior fails): exit 2, stderr holds `kit-attempts: board must live at`, `bugit/src/a.md` still reads `untouched`, `bugit/docs/work/bu/attempts.json` byte-identical to the copy taken before the call.
- [ ] BU8 worktree-aware (runs before any `backend/docs` exists in `bugit`): after `git -C bugit add -A` and a commit (`git -C bugit -c user.name=t -c user.email=t@t -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -qm bu`), `git -C bugit worktree add -q "$SCRATCH/bugit-track" -b bu-track`, `mkdir -p "$SCRATCH/bugit-track/backend"`; from `bugit-track/backend/`, one `fail docs/work/bu/plan.md bu8 one`: `bugit-track/docs/work/bu/attempts.json` has `.bu8.count == 1`; `bugit/docs/work/bu/attempts.json` has no `bu8` key; `bugit-track/backend/docs` does not exist.
- [ ] BU9 from `bugit/backend/` with `backend/docs/work/bu/` present (`mkdir -p`, after BU8): one `fail docs/work/bu/plan.md bu9 one` writes `bugit/backend/docs/work/bu/attempts.json` (`.bu9.count == 1`) and `bugit/docs/work/bu/attempts.json` has no `bu9` key — a path present from cwd is not rebased.
- [ ] BU10 non-git cwd untouched: from `$SCRATCH/a/b` (exists, non-git), one `fail docs/work/bu10/plan.md bu10 one`: exit 0, `$SCRATCH/a/b/docs/work/bu10/attempts.json` has `.bu10.count == 1` (today's behaviour, no fallback outside a work tree).

Expected values are literals in the suite; none is computed by `kit-attempts.py`. Defects each case catches: BU1 col 2 ignored; BU2/BU3 a first-match `break` or a per-cell count; BU4 col 1 dropped; BU5 a row counted twice; BU6 no fallback; BU7 a loosened allow check; BU8 main-tree root instead of the cwd's work tree; BU9 fallback without the existence probe; BU10 fallback on a non-git cwd or an exception.

The existing cases stay byte-identical (`:15-26` exact column 1, B2a refusals, MB1-MB5, HJ1-HJ2).

### Test-after
none.

## Vigilance (carried from research)
- The fallback runs before `artifact_allowed`: from a subfolder no `attempts.json` may land under the subfolder (BU6).
- Fallback only for relative paths whose first part is `docs`, missing from cwd, inside a git work tree; absolute paths, present paths and a non-git cwd untouched (BU9, BU10, B2a cases).
- `artifact_allowed`/`board_allowed`/`clean_prefix` byte-identical; `..` escapes still exit 2 after rebasing (BU7).
- Top level = cwd's own work tree via `git rev-parse --show-toplevel` (BU8), never `kit-track.py main_root()`.
- (F1) The rebase must come before `artifact_allowed`/`board_allowed`: no case tells the two orders apart (a cwd under `<repo>/.claude/hooks` would refuse a valid `docs/work/<slug>/plan.md` with exit 2 if checked first) — review checks the order in `main()`.
- (F3) BU8's commit passes `-c commit.gpgsign=false -c core.hooksPath=/dev/null` so a developer's global git config cannot abort it.
- (F4, F6) BU6-BU10 assume no `GIT_DIR`/`GIT_WORK_TREE` is exported and BU10 that `$SCRATCH` is outside any work tree: the BU block opens with `unset GIT_DIR GIT_WORK_TREE`. The earlier B2a refusals stay byte-identical and unprotected by it (known limit, as today).
- A row counts once even when both cells match (BU5); column 1 of one row + column 2 of another = 2 (BU3).
- Exact string equality on stripped cells: no `./` normalisation, no slug.
- Ceiling JSON on stdout and the single stderr warning line unchanged; no bare `except Exception` (catch `OSError` around `subprocess.run` only).
- New cases use their own gate keys, sit before HJ2/HJ1; the main scratch stays non-git; `bugit` and `bugit-track` live under `$SCRATCH` and go with its `trap` (`rm -r`, which handles a worktree's `.git` file).
- No `cwk-guard-api` bump (`kit-gate-route.py` took the same kind of change in #50 without one).
- ruff `E4,E7,E9,F` and shellcheck `-S warning` clean.

- (F5) Case references in this section follow the pass-2 numbering (BU8 worktree, BU9 present path).

## Acceptance criteria (carried from the entry artifact)
- [ ] Third `fail` with `--unit docs/stories/x/2.3.md` on a board whose line has that path in column 2: the line's state cell becomes `BLOCKED — <gate> failed 3x : <reason>`, exit 3.
- [ ] `--unit` equal to the exact first cell still works as today.
- [ ] A path matching two lines (column 1 or 2): #49 warning with count 2, board byte-identical, exit 3.
- [ ] Run from a subfolder with relative `docs/work/<slug>/plan.md` and `--board docs/product/backlog.md`: same result as from the root; a board outside `docs/product/` is still refused with exit 2.
- [ ] Whole `test-attempts.sh` suite green.

## Plan critic
- completeness: 92
- quality: 88
- surviving blockers: none
- Pass 1: F2 Major (BU8 leftovers broke BU9, verifier CONFIRMED) → cases reordered; F1, F3, F4 → Vigilance.
- Pass 2: clear; F5, F6 → Vigilance.

## Gate
- 2026-12-11 arbiter go (auto)
- Contract: as written (Contract gate 2026-12-11)
- Open question 1 (missing from cwd, artifact) → probe the `docs/work/<slug>` folder (BU6, BU9)
- Open question 2 (board and artifact) → each resolved independently by the same rule (BU6)
