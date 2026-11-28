# Plan: Python freeze insertion gaps   (entry: docs/specs/python-freeze-gaps.md · research: docs/work/python-freeze-gaps/research.md · design: n/a)
Token profile: economy
Base: 6aea93a
Pipeline: light
Validation: moi

## Skips
- DB : SKIP — no data model (spec).
- Backend : SKIP — kit hook, no service layer of an app.
- Front / Wiring : SKIP — no surface.
- INTERFACE : SKIP — no screen.
- Test-first legs : none — the two files are kit hooks, outside the freeze matcher; their suite is the bash fixture group below, written first, observed red, never rewritten (same shape as docs/work/ecocrew-day-fixes/plan.md:127).

## Write chain (sequential)
1. **Fixtures first.** Add `run_pf_cases` (PF1-PF26, with its own local project helpers: `pi_proj`/`pw_plain` are local to other groups) to `.claude/hooks/test-hooks.sh`, its call in the full run, and a `--pf-only` flag. Run `bash .claude/hooks/test-hooks.sh --pf-only`: observe the reproduction cases PF1, PF2, PF3 and every other case marked *(red)* fail on 6aea93a; cases marked *(green)* already pass and pin behaviour that must not move.
2. **F1 + Q4 + Q5 — inserted bindings.** `tdd_py_lib.py`: one helper `inserted_bindings(current, old, new)` → `(names, imported, problem)`: parse the result of the edit with `ast`; `problem` = `"the file does not parse after the edit"` when it fails. The **inserted lines** are the whole lines of the result that come from the part of `new` outside its single copy of `old` — never the anchor's own lines (an append's leading `\n` ends the anchor's line and does not make it inserted). A **module-level** statement is collected only when its whole span (decorators included) lies inside the inserted lines; a statement that opens before them (the enclosing `class TestB:`, the anchor's own `def`) is never collected. Collected bindings: `Import`/`ImportFrom` via `_bindings` (star → `problem` = `"the inserted block star-imports a module at module level: any name it brings may rebind one the frozen cases use"`), `Assign`/`AnnAssign`/`AugAssign` `Name` targets (tuple/list/starred unpacked), `FunctionDef`/`AsyncFunctionDef`/`ClassDef` names; `imported` = the names bound by the collected imports. `tdd-freeze-tests-py.py` `insertion_refusal`: a new branch after the skip branch and before the patch branch: refuse with `problem`, else when a bound name is an identifier of `current` (same regex as tdd_py_lib.py:772), else when an imported name starts with `test_`; the reason names each name in backticks. `without_head_imports`: an import binding a `test_*` name returns None (Q4, head path).
2bis. **Head-path reason surfaces.** `tdd-freeze-tests-py.py` `main()` (:342-351): when the head path computed a bare text (`bare is not None`, `bare != old_string`) and `insertion_refusal(..., bare, ..., True)` returns a reason, that reason is the one denied (through the same deny text and the same rows-mode branch), instead of the plain path's "replaces the anchor". Every other flow is unchanged.
3. **F2 — insertion point inside a case.** `insertion_refusal`, in the indent branch's place: (a) text inserted **after** the anchor while the anchor end lies in a case body (`enclosing_case_indent` not None) and the next non-blank line of `current` after the anchor is indented deeper than that case's column → refuse, naming the case; (b) text inserted **before** the anchor while the anchor start lies in a case body → refuse the same way. The existing deeper-indent refusal (PW2 needle "INSIDE a case") keeps its text.
4. **F3 — head below a comment.** `without_head_imports`: both heads (current and result) are extended over the blank and `#`-comment lines that follow the last head statement, so those unchanged lines are aligned as kept; everything else in the function is unchanged.
5. **Docs in code.** The module docstring of `tdd-freeze-tests-py.py` (:20-27) and the deny text "Denied:" list name the three new refusals; the known limits line adds: bindings inside a class body, `for`/`with … as`/walrus/`global` targets. `without_head_imports` docstring names the comment/blank allowance and the `test_*` ban.
6. **Refactor** under a green `--pf-only` and full run: no fixture edited.
7. **Gates.** `bash .claude/hooks/test-hooks.sh` (full), `.claude/scripts/kit-lint.sh`.

## Parallel lots (inside this track, same tree)
none — fully sequential (two source files, one suite).

## Track isolation
- Worktree: none, single track (no other pass in flight).
- Shared foundations touched: none (kit addon hooks only).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/test-hooks.sh | Edit | `run_pf_cases` PF1-PF26, full-run call, `--pf-only` (added only) |
| addons/fastapi/hooks/tdd_py_lib.py | Edit | `inserted_bindings`; `without_head_imports` comment/blank extension + `test_*` ban |
| addons/fastapi/hooks/tdd-freeze-tests-py.py | Edit | F1 and F2 branches in `insertion_refusal`; head-path reason in `main()`; docstring and deny text |

## Contracts
- `tdd_py_lib.inserted_bindings(current: str, old: str, new: str) -> tuple[list[str], list[str], str]` — `(names, imported, problem)`: names in first-seen order, `imported` the subset bound by imports; `problem` `""` or an English reason. Never raises on bad input (the hook's crash path asks).
- New refusal reasons (English, fixture needles):
  - F1: ``the inserted block binds `g` at module level, a name the frozen cases already use: it would rebind it for them``  (needle `` binds `g` ``)
  - Q4: ``the inserted block imports `test_x`, which pytest would collect as a case with no assertion of this file``  (needle `` imports `test_x` ``)
  - Q5: `the file does not parse after the edit` (needle `does not parse`)
  - star: `the inserted block star-imports a module at module level: any name it brings may rebind one the frozen cases use` (needle `star-imports`)
  - F2: ``the insertion point lies inside the case `test_b1_restores_all`: its remaining lines would move into the inserted block``  (needle `inside the case`)

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
none — no file under the freeze matcher.

### Test-after — kit shell fixture suite (outside the freeze matcher; written first, observed red, never rewritten)

#### .claude/hooks/test-hooks.sh — `run_pf_cases` (ids PF)
Plain state = `lp_py_project` then record and `.tdd-unfrozen` removed (as `pw_plain`, :5419): `tests/services/test_b.py` is `from app.services.b import g`, B1 `def test_b1_returns_ok(): assert g(1) == 1`, B2 `def test_b2_returns_err(): assert g(0) == 0`. Auto state = `pi_proj <dir> on "[$(day_v tests/services/test_b.py B2 unfreeze)]"` (:7305). "Append" = anchor `    assert g(0) == 0`, new = anchor + `\n\n\n` + block.

**Reproduction**
- [ ] PF1 *(red)* plain: appending `from app.services.c import g` then `def test_b3_x(): assert g(3) == 3` is denied, reason names `` `g` `` (F1)
- [ ] PF2 *(red)* plain, wrapped file of PW (:5426-5427, B1 = `async def test_b1_restores_all(` … `    full = 12.5`, `    assert g(full) == 1`): anchor `    full = 12.5`, new = anchor + `\n\n\ndef test_b3_new():\n    assert g(3) == 3` is denied, needle `inside the case` (F2)
- [ ] PF3 *(red)* auto state, file `from app.services.b import g`, blank, `# helpers`, blank, blank, B1, B2: anchor `# helpers`, new `# helpers\nimport os` passes (F3, AC3)

**Core behaviour**
- [ ] PF4 *(green)* plain: appending a fresh case `def test_b3_new(): assert g(3) == 3` passes (AC1 second half)
- [ ] PF5 *(green)* plain wrapped file: the same new case appended after B1's last line `    assert g(full) == 1` passes (AC2 second half)
- [ ] PF6 *(red)* auto state, same file as PF3: anchor `# helpers`, new `import os\n# helpers` (import before the comment) passes

**Business rules — F1 bindings (plain, append + a fresh asserting case `def test_b3_x(): assert g(3) == 3` unless said)**
- [ ] PF7 *(red)* `g = lambda x: x` → denied, `` binds `g` ``
- [ ] PF8 *(red)* `def g(x):\n    return x` → denied, `` binds `g` ``
- [ ] PF9 *(red)* `class g:\n    pass` → denied, `` binds `g` ``
- [ ] PF10 *(red)* `g, h = 1, 2` → denied, `` binds `g` ``
- [ ] PF11 *(red)* file whose B1 takes a fixture (`def test_b1_returns_ok(db):`): `@pytest.fixture\ndef db():\n    return 1` → denied, `` binds `db` ``
- [ ] PF12 *(red)* appending a second `def test_b1_returns_ok():\n    assert g(5) == 5` (duplicate case name) → denied, `` binds `test_b1_returns_ok` ``
- [ ] PF13 *(green)* `def _three():\n    return 3` then `def test_b3_x(): assert g(_three()) == 3` → passes (fresh helper)
- [ ] PF14 *(green)* `from app.services.c import h` then `def test_b3_x(): assert h(3) == 3` → passes (fresh import)
- [ ] PF15 *(red)* `from h import test_x` then the asserting case → denied, `` imports `test_x` `` (Q4, plain)
- [ ] PF16 *(red)* auto state: head insertion `from h import test_x` after `from app.services.b import g` → denied (Q4, head path)
- [ ] PF17 *(red)* auto state with the list off (`pi_proj … off`, rows mode off, as PI2): one Edit adding `from datetime import UTC` to the head and appending `g = 1` plus an asserting case → denied, `` binds `g` `` (F1 on the head path's bare text)
- [ ] PF18 *(red)* plain: appending `def test_b3_x(:\n    assert g(3) == 3` → denied, `does not parse` (Q5)
- [ ] PF25 *(red)* plain: appending `from app.services.c import *` then the asserting case → denied, `star-imports`

**Business rules — F2 insertion point**
- [ ] PF19 *(red)* plain, file with `class TestB:` and method `    def test_b2_returns_err(self):` / `        v = 0` / `        assert g(v) == 0`: anchor `        v = 0`, new = anchor + `\n\n    def test_b3_x(self):\n        assert g(3) == 3` → denied, `inside the case`
- [ ] PF20 *(green)* same file: the same method appended after `        assert g(v) == 0` → passes
- [ ] PF21 *(red)* plain wrapped file: anchor `    assert g(full) == 1`, new = `def test_b3_new():\n    assert g(3) == 3\n` + anchor (text inserted before a line of B1) → denied, `inside the case`

**Edge cases — F3 limits**
- [ ] PF22 *(green)* auto state, PF3 file: anchor `# helpers`, new `# helpers\nfrom x import g` → denied (binding already present)
- [ ] PF23 *(green)* moi (`pi_proj … moi`, list off), PF3 file: the PF3 edit → denied (head path is auto-only, PI14 unchanged)
- [ ] PF24 *(green)* auto state, PF3 file: anchor `# helpers`, new `# helpers\nX = 1` → denied (not an import, no assertion)
- [ ] PF26 *(red)* auto state, PF3 file: anchor = the blank line below the import plus `# helpers` (`\n# helpers`, starting at the blank line), new `\nimport os\n# helpers` → passes (AC3 blank-line anchor)

**Suite integrity (AC4)**
- [ ] The full `bash .claude/hooks/test-hooks.sh` stays green: PW1-PW9.3, PI1-PI20, RV19-RV20, LP58.5 and every rows-mode group calling the hook unchanged.

## Vigilance (carried from research)
- F1 judges only the block's own module-level bindings; a new case body reusing `g` passes (PF4, PF13, PF14, PW5, RV20, PI12).
- F1's identifier set comes from `current`, never from the result.
- F1 on the head path runs on the bare text: imports already judged there are not refused twice, and the case part is still judged (PF17).
- A duplicate `def test_…` name is a binding and is refused (PF12).
- Decorated defs bind their name (PF11); class-body bindings are a stated known limit, not silently uncovered.
- `inserted_bindings` never raises: an unparsable result is a deny with its own reason (PF18), never the crash-ask path.
- F2 keeps PW2's "INSIDE a case" text, PI13 and RV20; blank lines after the anchor are skipped when finding the next line; class methods use the method's column (PF19-PF20).
- F2 covers text inserted before the anchor too (PF21).
- F3 keeps PI11, PI14, PI15-PI17.3, PI19 as they are; a comment line is kept only when unchanged.
- Every new refusal string has a fixture needle; deny texts are English.
- No implementation comments; changed docstrings stay true (module docstring :20-27, deny "Denied:" list, `without_head_imports`).
- Kit ship gate `.claude/scripts/kit-lint.sh` (ruff on the two Python files, shellcheck on test-hooks.sh).
- `AnnAssign` (`g: int = 1`), `AugAssign` (`g += 1`), starred unpacking and `async def` are handled as named in step 2 though no PF case pins each (critic F3).
- The inserted lines never include the anchor's own line: an append's leading `\n` would otherwise collect the previous case's def (PW5, RV20, PI12, PF4, PF5 stay green) (critic F6).
- F2(b) reads the anchor start through `enclosing_case_indent`, whose line-start offset maps to the previous line and whose case does not close on blank lines: an insertion before a module-level line that follows a case's trailing blanks may be over-refused; check the reason stays true or the offset is taken on the anchor's own line (critic F7).
- `run_pf_cases` defines its own project helpers; `--pf-only` must run it alone (critic F8).
- AC3's blank-line anchor is pinned by PF26 (critic F2).

## Acceptance criteria (carried from the entry artifact)
- [ ] An insertion that binds at top level a name referenced by an existing case
      (import, assignment, def, fixture) is denied with a message naming it; a
      new case binding fresh names is still allowed.
- [ ] A new case inserted after a line that is not the last of a frozen case is
      denied; the same case after the last line is allowed.
- [ ] A pure head import anchored on a comment or blank line just below the
      imports is allowed (or, if kept refused, the deny names the last-import
      anchor that works).
- [ ] Each case fails on the current hook where the defect exists; all existing
      fixtures stay green.

## Open questions (proposed answers, decided at the test-plan gate)
1. F3 allow or better deny? → **allow** (PF3, PF6); no deny-text change.
2. F1 binding kinds → imports, `Name` assignment targets (incl. unpacking, annotated, augmented), `def`/`async def`/`class` (PF7-PF12); `for`/`with … as`/walrus/`global` = known limits in the docstring.
3. F1 at class scope → known limit (stated), not covered.
4. Imported `test_*` names → refused in both paths (PF15, PF16).
5. Result that does not parse → denied with its own reason (PF18).

## Plan critic
- pass 1: completeness 86, quality 62 — 3 Majors (star case, PF20 ClassDef, PF17 reason) survived the verifier, rewritten
- pass 2: completeness 95, quality 88 — F1/F4/F5 fixed, 1 Minor (signature) fixed in place
- surviving blockers: none

## Gate
- 2026-11-28 go (user, Plan gate); frozen cases to amend: none
- Contract: as written
- Q1 F3 allow or better deny → allow (PF3, PF6, PF26)
- Q2 F1 binding kinds → imports, Name assignment targets (unpacking, annotated, augmented), def/async def/class; for/with/walrus/global = known limits
- Q3 F1 at class scope → known limit, stated
- Q4 imported test_* names → refused in both paths (PF15, PF16)
- Q5 result that does not parse → denied (PF18)
- amended 2026-11-28 (review ceiling, user choice a): PF34 (class-level dangling `@property` denied) removed with the `dangling_decorator` text rule, which over-refused a `@` matrix-multiply line (R6); a decorator left dangling inside a class body is a stated known limit (R5, R7 → follow-ups); the module-level ast check (PF31, PF35) stays
