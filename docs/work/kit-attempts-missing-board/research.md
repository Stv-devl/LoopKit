# Research: kit-attempts.py keeps its exit-3 contract when the board cannot be marked   (entry: docs/specs/kit-attempts-missing-board.md)
Token profile: economy

Probes: done inline on the main thread (one file plus one suite). No agent was used.

## Pattern to follow
- `.claude/hooks/kit-attempts.py:111-113` `refuse()` is the existing stderr shape: `kit-attempts: <what> …` on stderr. A warning should use the same `kit-attempts:` prefix, without `SystemExit`.
- `log_health` (`:33-48`) already swallows an `OSError` so that the probe never fails the gate it observes. This is the same "degrade, never fail" stance the spec asks of the board step.

## Wiring points
- `main()` `:144-152`. `record()` writes the count first (`:145`). At the ceiling with `--board`/`--unit`, it calls `block_board` (`:146-149`), then prints the JSON (`:150-151`) and returns 3 (`:152`). A raise in `block_board` skips both the JSON and the exit 3.
- `block_board` `:69-85`:
  - `path.read_text` (`:70`) raises `FileNotFoundError` on an absent board. This is the crash seen on 2026-12-09.
  - `:78-79` raises `ValueError` when the unit matches 0 or 2+ lines. Same traceback, same loss.
- The path check `board_allowed` (`:106-108`, called at `:128`) works on `Path.resolve()`, which does not need the file to exist. So an absent `docs/product/backlog.md` passes the check and reaches `block_board`.
- Callers:
  - `.claude/commands/loop/orchestrate.md`, "Gate attempt ceiling", passes `--board docs/product/backlog.md --unit "<cell>"` unconditionally;
  - the small pipeline (`orchestrate.md:189`) runs without `--board`.
- The allow rule is `install.sh:399` `Bash(python3 .claude/hooks/kit-attempts.py *)`.

## Reusable
- `refuse()`'s message prefix.
- The suite `.claude/hooks/test-attempts.sh` (91 lines, `set -euo pipefail`, scratch `CLAUDE_PROJECT_DIR`, `CWK_HEALTH_LOG=0`). Its `refused()` helper (`:33-43`) is a model for capturing stderr and the exit code under `set +e`.
- The board fixture `.claude/hooks/fixtures/_harness/backlog.md`: one unit, `Example bug`. A two-line match needs a second row with the same first cell, built in scratch, never added to the shared fixture.
- Suite wiring:
  - `.github/workflows/kit-ci.yml:67` runs `test-attempts.sh`;
  - `install.sh:408` holds its allow rule;
  - the full `test-hooks.sh` run also includes it. No new wiring is needed.

## Blast radius
- One module, `.claude/hooks/kit-attempts.py`. Only `main()` and `block_board` change.
- The `# cwk-guard-api: 1` line (`:2`) stays as it is.
- Consumers read only the exit code and the stdout JSON (orchestrate "Gate attempt ceiling", the small pipeline). Neither changes for the success path.
- Test file: `.claude/hooks/test-attempts.sh`. Existing cases stay byte-identical, and new cases are pure insertions. The frozen-test rule applies to kit shell suites as in earlier passes (the main thread writes the cases, because the test-writer's guard refuses kit shell suites).
- No doc states the crash. The orchestrate text "the script writes `BLOCKED — …` into the exact unit cell" stays true when the cell exists. A one-line mention of the warning is optional and is an open question below.

## Live DB state
n/a, kit script with no database.

## External surface
n/a, no third party.

## Traps (points of vigilance for the review)
- The board must stay byte-identical when the unit matches 0 or 2+ lines. Today the temp-file write happens only after the match check, and this must stay so.
- The warning must go to stderr only. Stdout must stay the single JSON line, because callers parse it.
- Exit 3 must hold even when the board step fails. Never 1 (an uncaught exception) and never 2 (that code means a path refusal).
- Catching too broadly would hide real bugs. Catch only `FileNotFoundError`, plus the unit-match condition, signalled by a dedicated path rather than by a bare `except Exception`. A board that exists but cannot be read (permission) or is a directory is not in the contract. Decide whether it degrades too or stays a crash (open question 2).
- The `--board`-without-`--unit` path keeps `parser.error` (exit 2), which is OUT of scope.
- A new case must run with `CWK_HEALTH_LOG=0` and the scratch `CLAUDE_PROJECT_DIR`, like the rest of the suite. It must run its own gate key, or a fresh artifact, so the count reaches 3 without colliding with the `tests` and `boardgate` keys already used.

## Open questions
1. Should the orchestrate "Gate attempt ceiling" paragraph gain one sentence about the warning ("absent board or unmatched unit: stderr warning, exit 3 kept")? It is not required by the criteria. Proposed: no, to keep the pass to the script and its suite.
2. A board that exists but cannot be read (`PermissionError`, `IsADirectoryError`): degrade like an absent board, or keep the crash? Proposed: degrade on any `OSError` from the read and write. The exit-3 contract is the point, and the warning names the error.
3. Warning wording. Proposed:
   - `kit-attempts: board <path> not found, unit not marked BLOCKED`;
   - `kit-attempts: unit '<unit>' matched <n> board lines, unit not marked BLOCKED`.
