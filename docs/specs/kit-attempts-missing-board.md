# Spec: kit-attempts.py keeps its exit-3 contract when the board cannot be marked
Token profile: economy
Validation: moi

## Objective
When the third failure of a gate is recorded with `--board/--unit`, and the board file does not exist or the unit matches zero or several lines, `kit-attempts.py fail` warns on stderr and keeps its normal output and exit code 3, instead of crashing with a traceback.

## Scope
- IN :
  - `--board` names a file that does not exist at the ceiling. Print one stderr line saying the board is absent and the unit was not marked, print the usual JSON on stdout, and exit 3;
  - `--unit` matches 0 lines, or more than 1 line, of an existing board at the ceiling. Same handling: one stderr line naming the unit and its match count, the usual JSON, exit 3, and the board file left byte-identical;
  - the count is still written to `attempts.json` before the board step, as it is today.
- OUT :
  - the path checks `board_allowed`/`artifact_allowed`: a board outside `docs/product/` is still refused with exit 2;
  - the `--board` without `--unit` case: it still exits through `parser.error`;
  - creating a missing board;
  - other kit-attempts behaviours (pass, show, health log);
  - the orchestrate/ship prompts that call it (source: `docs/work/nextjs-authz-surfaces/follow-ups.md` item 14).

## Data model
none

## Custom backend
NONE — kit hook script (Python), no app code.

## Front surface
none — `.claude/hooks/kit-attempts.py` and its suite `.claude/hooks/test-attempts.sh`.

## Acceptance criteria
- [ ] Third `fail` with `--board docs/product/backlog.md` absent: exit 3, stdout JSON with `"blocked": true` and `"count": 3`, one stderr line naming the board as absent, and no `Traceback` on stderr. `attempts.json` holds count 3.
- [ ] Third `fail` with an existing board and a `--unit` matching no line: exit 3, the same JSON, one stderr line naming the unit and `0` matches, no traceback, and the board left byte-identical.
- [ ] The same with a `--unit` matching 2 lines: exit 3, the stderr line names the match count `2`, and the board is left byte-identical.
- [ ] Existing behaviour unchanged: a matching unit is still rewritten to `BLOCKED — <gate> failed 3x : <reason>`, below the ceiling nothing touches the board, and the whole `test-attempts.sh` suite stays green.

## Business logic to cover
- At the ceiling, a board step that cannot apply (absent file, unit not matched exactly once) degrades to a stderr warning and never changes the exit code or the JSON.
- The board file is never written when the unit match is not exactly one.
- The attempts count is recorded whatever happens to the board step.
