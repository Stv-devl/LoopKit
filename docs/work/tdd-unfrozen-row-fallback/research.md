# Research: an id-carrying .tdd-unfrozen line never falls back to a whole-file exemption   (entry: docs/specs/tdd-unfrozen-row-fallback.md)
Token profile: critical

## Pattern to follow
- The auto branch of the same decision is already rows-only: `tdd-freeze-tests.sh:500-503` (`unfrozen_names "$UNFROZEN_LIST" || unfrozen_names "$ROWS_LIST"` → `ROWS_MODE=1`, never `exit 0`); Python twin `tdd-freeze-tests-py.py:367-369`. The moi id-line branch should end like it when the record is invalid, but in **plain frozen** mode (the AC says a pure new case still passes), not rows mode.
- The id shape already exists: `loop-record.py:643` `UNFROZEN_LINE_RE` = `(\S+)[ \t]+#[ \t]*([UMRBumrb][0-9]+!?(?:[ \t]*,[ \t]*[UMRBumrb][0-9]+!?)*)[ \t]*:.*`, applied with `fullmatch(line.strip())` (`:661`). Byte-identical copies: `tdd-freeze-tests.sh:205` (embedded python, fills `listed`), `tdd_py_lib.py:562` (`unfrozen_ids`).

## Wiring points
- Bash decision block `tdd-freeze-tests.sh:495-509`:
  - moi project list `:504-506`: `elif unfrozen_names "$UNFROZEN_LIST"; then freeze_rows has </dev/null || exit 0` ← the fallback.
  - moi worktree list `:507-508`: `elif [[ "$ROWS_LIST" != "$UNFROZEN_LIST" ]] && unfrozen_names "$ROWS_LIST"; then ! freeze_rows has </dev/null || ROWS_MODE=1` — with no valid record this already falls through to the frozen path (no `exit 0`); AC 7 is likely already true for a pure id line, to be pinned by a case.
- `unfrozen_names` `:470-494`: strips from the first `#` (`:474`), keeps the first field (`:485`), substring match `*"$line"*` (`:489`). Id-blind: an id line and a bare line read the same.
- `freeze_rows has` `:196-197` exits 1 on: no git toplevel `:164`, record symlink `:168`, unreadable/invalid JSON `:172`, not dict / `version != 1` / `rows` not a list `:174`, detached HEAD `:176-178`, foreign branch (base check or `merge-base --is-ancestor` fails) `:179-184`, **valid record with no row for this path** `:197`. Git `timeout=5` `:159`.
- Python: `tdd-freeze-tests-py.py:370-373` `elif lib.is_unfrozen(file_path): rows = lib.loop_rows(file_path); if not rows: sys.exit(0)`; worktree `:374-375` `elif lib.rows_entry(...)`. `is_unfrozen` `tdd_py_lib.py:458-472` → `_names_path` `:436-448` (`line.split("#",1)[0].strip().split()`, `"/" in entry[0] and entry[0] in target`), id-blind. Record: `_loop_record` `:487-517` (symlink/bad JSON/version/rows/branch/detached/`_git` timeout 5 `:478-484` → `None`), `loop_rows` `:520-526`.
- Deny texts: bash frozen-file `:760` (`Frozen test: '$FILE_PATH' is a test-first file …` + the five-step correction naming `$FILE_PATH  # <case id>: <one-line reason>`), insertion `:756`, rows `:451-455`; Python frozen Write `:416-432` (line template `:426`), non-insertion `:455-`, rows `:394-400`.

## Reusable
- `UNFROZEN_LINE_RE` (loop-record.py:643) and its two copies — the id shape is not to be reinvented.
- `freeze_rows has` / `lib.loop_rows` already answer "is there a valid record with rows for this path".
- Existing test helpers in `.claude/hooks/test-hooks.sh`: `lp_unfrozen_repo` `:5228`, `lp_freeze_project` `:5343-5349`, `lp_freeze` `:5356-5362`, `lp_c3b` `:5365`; Python via `rv2_pair` `:2770-2776`, `lp_py_project` `:5383-5389`, `run_pw_cases` `:5412-5480`. No freeze fixture JSON mentions `.tdd-unfrozen`; the cases are inline.
- Import precedent for a hyphenated module: `test_imported_symbols.py:8-14` (`importlib.util.spec_from_file_location`); sys.path precedent `tdd_py_lib.py:86-99` (`_reader()`: own dir, else `$CLAUDE_PROJECT_DIR/.claude/hooks`).

## Blast radius
- Readers of `.tdd-unfrozen` (all path-level unless noted): `tdd-freeze-tests.sh:205` (ids) and `:470-494`; `tdd-require-red.sh:146-160` (`is_unfrozen`, path only, comment "change all three together"); `protect-files.sh:296` `unfrozen_removal_only`, `:345-440` `unfrozen_record_rows` (own regex `:406`: **no `!`, non-empty reason**), `:443`; `tdd_py_lib.py:418-472`, `:551-566`; `tdd-require-red-py.py:62`; `loop-record.py:643-669` (`comment_row_lines`, callers `drop_record` `:690`, `release_in_place` `:734`).
- Writer: only `loop-record.py:666-669`; shell writes denied `prevent-destructive-commands.sh:668-669`.
- Install: `install.sh:880-884` copies `addons/fastapi/hooks/*.py` (minus `test_*`) into `<target>/.claude/hooks/`, beside `loop-record.py`. In the kit repo the addon dir has **no** `loop-record.py`; the tests run it from `$HOOKS_DIR/../../addons/fastapi/hooks` (`test-hooks.sh:2805`).
- Existing cases whose verdict rests on the fallback (bash, moi, id line):
  - **LP42** `test-hooks.sh:5584-5587` "norow": valid record with rows for `y.utils` only, list `x  # U2: r`, Edit of U3 → pass today.
  - **LP42.2** `:5588-5589` "norec": no record, same list, Edit of U3 → pass today.
  - **LP30.5** `:5619-5623` "basevalid": base rewritten by amend → record invalid, `# U2` line, U3 edit passes; comment says "the whole-file line applies".
  - Python: none found (probe not exhaustive on `:6964-7266`, `:7317-7450`).
- Unaffected: LP43 `:5590-5592` and LP43.py `:5648` (bare lines); LP33, LP40, LP33.2, AM73/AM74 (lowercase ids, valid rows), PW*, LP41*, LP51.2, LP56.2, LP57.2, LP58.5, AM41, AM63.13, PF3 (valid record or auto).
- Kit gates (`.github/workflows/kit-ci.yml`): `.claude/hooks/test-hooks.sh` `:56`, `test-kit-lint.sh` `:72`, `test-workflow-contracts.sh` `:78`, `test-rules-floor.sh` `:80`; the Python addon has no pytest step, its behaviour runs inside test-hooks.sh (`test_imported_symbols.py` at `:2383-2384`).

## Live DB state
n/a (kit hook change).

## External surface
n/a.

## Traps (points of vigilance for the review)
- An id line must be recognised by `fullmatch` on the stripped line, the canonical shape; a near-miss (`x  # U3 reason` without `:`) is then a **bare** line → whole-file exemption. Same classification in bash, the lib and loop-record.py, lowercase ids included (AM73/AM74).
- `protect-files.sh:406` differs (no `!`, non-empty reason). OUT of scope, but a test must not assume it agrees with the three readers.
- "Frozen" for an inert id line means the plain freeze (pure insertion allowed), **not** rows mode, which would refuse a new case.
- A file named by both a bare line and an id line keeps the whole-file exemption: bare wins regardless of order or list (project vs worktree).
- The substring match `*"$line"*` is kept: the id/bare classification must use the same path test, or a worktree path matches one and not the other.
- Embedded python in the bash hook: `json.load` `:213` and `open(path)` `:218` are outside any try; any new python there must fail closed (frozen), never `exit 0`.
- The Python lib may need the regex without `loop-record.py` beside it in the kit repo (addon dir); an import must have a working fallback or the hook breaks in tests.
- The new deny text (record invalid, id line inert) is the only place the user learns why the line stopped working; it must name the fix (a bare path line with a reason → the guarded ask).
- No `exit 0` may remain reachable from an id-only listing in moi on any invalid-record cause, timeout included.

## Open questions
1. **Valid record, but no row for this path (LP42)**: today `freeze_rows has` exits 1 → whole-file exemption. The spec's rule "id lines only ever narrow the freeze to record-backed rows" says frozen. Flip LP42 to deny? (recommended: yes, same verdict as "record absent").
2. **One definition of the id shape**: Python — `tdd_py_lib.py` imports `UNFROZEN_LINE_RE` from `loop-record.py` (sibling in installs, `$HOOKS_DIR`-relative fallback in the kit repo), or keeps its byte-identical copy pinned by a `test-workflow-contracts.sh` check that the copies are equal? Bash — the embedded python at `:205` already has the regex; the moi decision reuses that python (one copy in the file) rather than a second bash glob. (recommended: keep copies, pin byte-equality by contract test — no new import coupling across the addon boundary.)
3. **`tdd-require-red.sh:146-160` / `tdd-require-red-py.py:62`** read the list path-only too: does an inert id line still lift the RED requirement for module creation? Not in the spec's Scope; confirm OUT (follow-up) or IN.
4. Flipped cases LP42, LP42.2, LP30.5: rewrite their expectations (with the flip named in the plan) or keep them and add new cases? They live in `test-hooks.sh`, not a frozen test-first file, so a rewrite is allowed.
