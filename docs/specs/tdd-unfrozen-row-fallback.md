# Spec: an id-carrying .tdd-unfrozen line never falls back to a whole-file exemption
Token profile: critical
Validation: moi

## Objective
A `.tdd-unfrozen` line that carries frozen-case ids (`<path>  # U3,M1: <reason>`) unfreezes only those
cases while the loop record backing them is valid; with no valid record it unfreezes nothing, so the
file stays fully frozen. A bare path line keeps its whole-file exemption, unchanged.

## Why (verified on main 862ae65)
- `protect-files.sh:338` (`unfrozen_record_rows`) lets an id line be written with no prompt when the
  record's rows back it.
- `tdd-freeze-tests.sh:493-510`: outside auto mode, a line of the project list naming the file runs
  `freeze_rows has </dev/null || exit 0`. `unfrozen_names` (`:470`) drops everything after the first
  field, so an id line reads exactly like a bare path line. `freeze_rows has` (`:163-197`) exits 1 on
  a missing/invalid record, detached HEAD, another branch, or a git timeout, so the file is then
  exempt as a whole.
- Python twin, same shape: `addons/fastapi/hooks/tdd-freeze-tests-py.py:370-373` (`is_unfrozen` then
  `if not rows: sys.exit(0)`), parser `addons/fastapi/hooks/tdd_py_lib.py:458` (`is_unfrozen`).
- Only `ship.md` step 4 (a prompt line, `.claude/commands/loop/ship.md:169`) removes applied lines
  before the commit. `loop-record.py` `drop_record` → `comment_row_lines` (`:617-669`) runs after
  `gh pr create`, so its edit is never in the shipped commit.
- Failure: a pass skips step 4, the committed `.tdd-unfrozen` holds an id line, the PR merges. On
  main (no record) every later moi pass may rewrite or delete any case of that test file. Worktree
  copies match through the substring test. Auto mode is not exposed (`:500-502` force rows mode).

## Scope
- IN:
  - Both parsers recognise an **id line**: the canonical shape `loop-record.py` already defines as
    `UNFROZEN_LINE_RE` (`<path>` blanks `#` ids `[UMRB]<n>[!]` comma-separated `:` reason). One
    definition of the shape per language, the three readers (bash hook, Python lib, loop-record.py)
    agreeing on it.
  - Outside auto mode, a file named **only** by id lines is in rows mode when the record is valid
    (today's behaviour), and fully frozen when it is not — never `exit 0`.
  - A file named by at least one bare path line (no id comment) keeps the whole-file exemption, as
    today, whatever id lines also name it.
  - The same on the `ROWS_LIST` (worktree tree list) branch (`:506-508`) and in the Python hook.
  - The frozen-file deny shown in the "record invalid" case says why (the id line is inert without
    its pass's record) and what to do (a bare path line with a reason, which keeps the guarded ask).
  - Fixture rows / test-hooks cases for every AC, both hooks.
- OUT:
  - Auto mode paths (already rows-only).
  - Refusing a live id line at commit time (`enforce-git-workflow.sh`): not needed once the line is
    inert; parked.
  - Moving `comment_row_lines` before the commit, or changing ship.md step 4.
  - The substring path match itself (`*"$line"*`) — kept; tightening it is a separate change.
  - The guarded ask on writing `.tdd-unfrozen` (`protect-files.sh`), unchanged.

## Data model
none

## Custom backend
NONE — kit hook change only.

## Front surface
none

## Acceptance criteria
- [ ] moi, valid record whose rows back `x.test.ts  # U3: r`: editing case U3 passes, editing another
      case of the file is denied (unchanged).
- [ ] moi, the same line, record absent: any change to an existing case of `x.test.ts` is denied as
      frozen; a pure new case outside existing bodies still passes.
- [ ] moi, the same line, record present but HEAD detached / on another branch / record invalid
      JSON: same as absent — frozen, not exempt.
- [ ] moi, `x.test.ts  # reason without ids` or `x.test.ts reason`: whole-file exemption with or
      without a record (unchanged).
- [ ] moi, both an id line and a bare line naming the file: whole-file exemption (unchanged).
- [ ] The same five cases hold for a Python test file through `tdd-freeze-tests-py.py`.
- [ ] A worktree's own `.tdd-unfrozen` (ROWS_LIST) id line with no valid record: frozen.
- [ ] Every existing freeze case keeps its verdict except the ones that pinned the fallback (listed
      in the plan, each flip named).
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint, the rules floor, the Python
      addon suite.

## Business logic to cover
- An id line and a bare line are told apart by one shape, the same in bash, the Python lib and
  loop-record.py.
- A file is exempt as a whole only through a bare line; id lines only ever narrow the freeze to
  record-backed rows.
- Record invalidity (absent, unreadable, wrong version, detached HEAD, foreign branch, git timeout)
  turns an id line inert, never permissive.
