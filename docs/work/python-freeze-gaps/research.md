# Research: Python freeze insertion gaps   (entry: docs/specs/python-freeze-gaps.md)
Token profile: economy

Base: main 6aea93a. Read inline on the main thread (two files, one test suite): no explorer launched.

## Pattern to follow
- The insertion path is `insertion_refusal` (addons/fastapi/hooks/tdd-freeze-tests-py.py:175-250): an ordered `if/elif` chain of refusals over `added = new_string.replace(old_string, "", 1)` (:204). A new refusal is one more branch with its own reason string; the deny wrapper (:355-376) prints it.
- The rebinding check to mirror already exists in the head path: `without_head_imports` collects the names a head import binds (`_bindings`, tdd_py_lib.py:720-727) and refuses `bound & present`, `present` = every identifier of `current` by regex (tdd_py_lib.py:772-774). Over-refusal (a name in a comment) is the accepted direction.
- Case extent is decided by indentation after the header: `enclosing_case_indent` (tdd-freeze-tests-py.py:77-101) and `_py_cases` (tdd_py_lib.py:608-628) share `CASE_DEF_RE` (tdd_py_lib.py:569) and `case_header_end` (:572-605).
- Tests: bash fixture groups in `.claude/hooks/test-hooks.sh`, one `run_<group>_cases` function per pass with its own id prefix. Nearest analogues: `run_pw_cases` (:5397-5463, `pw_plain` = file frozen whole, no record → plain insertion rules) and `run_py_import_head_cases` (:7298-7366, PI1-PI20, auto record + `unfreeze` verdict via `pi_proj`/`am_freeze_rec`/`day_v`). Assertion helper `pv_expect <id> pass|deny <out> [needle]` (:1887). Prior kit plans list these as "Test-after — kit shell fixture suites (outside the freeze matcher; written first, observed red, never rewritten)" (docs/work/ecocrew-day-fixes/plan.md:127).
- Free id prefixes: `PF`, `FG`, `PZ`, `PG` all have 0 hits in test-hooks.sh.

## Wiring points
- The hook runs on PreToolUse Write|Edit, only for `.py` frozen test paths (`lib.is_frozen_test`, :260).
- Edit flow (:339-382): (a) auto + `granted` + no refused ids → `without_head_imports` then `insertion_refusal(..., with_head=True)` on the bare text → notice and exit (:342-349); (b) else `insertion_refusal` on the raw edit (:351) → deny, or rows verdict when rows mode (:353-354).
- The head path is reachable **only in auto with an `unfreeze` verdict for the path** (:342). In `moi` a head import is always refused (PI14, test-hooks.sh:7352-7353). F3 therefore concerns the auto head path, and its deny text is the plain one (:356-376).
- Suite entry points: `--day-only` runs `run_py_import_head_cases` (test-hooks.sh:7873-7880); the full run calls every group. A new group needs its call in the full run and (by habit) its own `--<name>-only` flag.

## Reusable
- `_bindings(node)` (tdd_py_lib.py:720) — names bound by an import node; None on star.
- `HEAD_BANNED_NAMES` (:689-692) and the `pytest_` prefix rule (:766).
- `case_header_end`, `CASE_DEF_RE`, `_py_cases` — case extent; do not write a third copy.
- `lp_py_project` (test-hooks.sh:5368-5376): `tests/services/test_b.py` with `from app.services.b import g` + cases B1/B2, moi record row B2, `.tdd-unfrozen` line. `pw_plain` (:5419-5425) strips record and list for plain-insertion tests; `pi_proj` (:7305-7310) builds the auto + verdict state.

## Blast radius
- `insertion_refusal` callers: tdd-freeze-tests-py.py:344 (head path, `with_head=True`, on the bare text) and :351 (plain). A new F1/F2 refusal applies to both; the head path's bare text has the imports removed, so F1 there sees only the case part.
- `without_head_imports` caller: tdd-freeze-tests-py.py:343 only (grep). `enclosing_case_indent` caller: :205 only.
- Existing fixtures that must stay green and touch these paths: PW1-PW9.3 (:5430-5460, PW5 = plain append after the last line passes), PI1-PI20 (:7322-7364, PI12 = head import + new case in one Edit passes, PI13 = mid-case `import os` denied, PI20 = `import os` dedented after the last line denied for "no assertion"), RV19-RV20 (:2985-3000, RV20 = append `def test_g()` after `assert f() == 1` passes), LP58.5 (:6021), and the rows-mode groups calling the hook (:5619-5640, :5883, :6943-6952, :7245, :7726).
- The addon is copied into projects by `install.sh`; there is no second copy of these two files in the kit repo (grep `freeze-tests-py`).
- Docs that describe the insertion rule: deny text (:356-376), module docstring (:20-27), `addons/fastapi/rules/07-backend.md:137` and `.claude/agents/implementer.md:62` (follow-up #13 of ecocrew-day-fixes: they say an import-only insertion is refused unconditionally — already out of date, not in this spec's scope).

## Live DB state
n/a — kit hook.

## External surface
n/a — CPython `ast` only (`end_lineno`/`end_col_offset` since 3.8) [01-stack.md: Node/TS stack; Python version of the addon is the project's].

## Defect traces (current code, 6aea93a)

**F1 — no rebinding check on a plain insertion.** `insertion_refusal` (:203-249) checks indent, case head, assertion, top-level return/raise, skip, patch — never the names the block binds. Edit on lp_py_project's file, anchor `    assert g(0) == 0` (last line), new = anchor + `\n\n\nfrom app.services.c import g\n\n\ndef test_b3_x():\n    assert g(3) == 3`: added base indent 0, not inside a case after the last line, has an assertion → allowed. At import time `g` is rebound before any case runs, so B1/B2 run against `app.services.c.g`. Same with `g = lambda x: x`, `def g(x): ...`, `@pytest.fixture def db()` (a fixture name a frozen case takes as a parameter), a class `g`. Follow-up #15 adds: an imported `test_*` name is collected as a case (`from h import test_x`), both in the plain path and the auto head path (`_bindings` gives `test_x`, not banned, fresh → allowed).

**F2 — mid-case anchor.** `enclosing_case_indent(current, anchor_end)` (:77-101) returns the indent of the case whose body holds the offset; `insertion_refusal` refuses only when `added_base_indent(added) > case_indent` (:206). A new case at column 0 after `    full = 12.5` of B1 (wrapped fixture, test-hooks.sh:5426-5427) passes the indent check, the anchor is not a case head, the block has an assertion → allowed; the following `    assert g(full) == 1` now belongs to the new case and B1 loses its assertion. The rule missing: when the anchor ends inside a case, the next non-blank line after it must be at or below the case's column (the case ends at the anchor).

**F3 — head import below a comment.** `_head_statements` (tdd_py_lib.py:695-709) ends the head at the last import's `end_lineno`; `head_cur = cur_lines[:before[1]]` (:744). With `from app.services.b import g`, blank, `# helpers`, blank, case: an anchor `# helpers` and new `# helpers\nimport os` puts `import os` inside the result's head (comments are not statements), but the blank and comment lines between the last import and it are not in `head_cur`, so they are marked not-kept (:745-750); the loop at :777-786 then rejects the blank line (`lo < start`) and the comment line (not covered, not blank) → None. The plain path then refuses "the inserted block carries no assertion of its own" (:218-219), and the deny text (:356-376) names only the case-append anchor, never the last-import anchor. Lines before `start` are unchanged text by construction (`result[:start] == current[:start]`), so treating unchanged lines between the old head end and the new import as kept is safe.

## Traps (points of vigilance for the review)
- F1 must judge the block's own top-level bindings, not every identifier in it: a new case's body reusing `g` is the normal case and must pass (AC1 "fresh names still allowed"; PW5, RV20, PI12 stay green).
- F1's `present` set must come from `current`, never from the result, or every bound name is trivially present.
- F1 on the head path (:344) runs on the bare text: the imports were already judged by `without_head_imports`; do not double-refuse them, and do not let the bare text hide a case-part binding.
- The new case's own `def test_…` name is a binding: a duplicate of an existing case name shadows the frozen case (module-level redefinition, only the last runs) — it must be refused, a fresh name allowed.
- Decorated defs (`@pytest.fixture`, `@pytest.mark.parametrize`) bind the def name; a class-level block (cases in `class TestB:`, PW8/PW9) binds inside the class — decide and state whether F1 covers class scope (careless-agent model: top level is the spec's wording).
- An inserted block that does not parse alone (partial, continuation): F1 must not crash (crash = ask via excepthook, :35-46) and must not silently pass — parse the whole result and pick the top-level statements whose lines fall in the inserted range, or deny.
- F2 must keep PW2 ("INSIDE a case" for a deeper block), PI13 and RV20 unchanged; blank lines after the anchor are not "the next line"; a header-only anchor (wrapped def) is already refused by CASE_HEAD_RE.
- F2 inside `class TestB:` methods: case column is 4, a sibling method at 4 after a mid-method line is the same defect.
- F3 must keep PI19 (replacing the import denied), PI15-PI17.3 (star/banned names), PI11 (Write) and PI14 (moi) as they are; a changed comment line between imports and anchor is a changed line, not kept.
- F3's alternative (keep refusing, name the last-import anchor) changes only deny text: pin the needle in a fixture.
- Deny texts are English and are the spec of the hook (05-testing.md "What the hooks refuse"): every new refusal string gets a fixture needle.
- 03-conventions: no implementation comments; docstrings on changed functions stay true (module docstring :20-27 lists what is refused).
- Kit ship gate is `.claude/scripts/kit-lint.sh` (shellcheck/ruff/actionlint): new Python must pass ruff.

## Open questions
1. F3: allow the head import anchored on a blank/comment line just below the imports (AC3 first branch), or keep refusing and only make the deny name the last-import anchor (AC3 second branch)? Proposed: **allow** — the fix is local to `without_head_imports` (treat unchanged lines between the old head end and the added import as kept), and the improved deny line is cheap to add as well for what stays refused.
2. F1 scope of "bound": imports, assignments (`Name` targets incl. tuple unpacking, annotated, augmented), `def`/`async def`/`class` at the block's top level. Proposed: yes to these; `for`/`with ... as`/walrus/`global` stay known limits, stated in the docstring.
3. F1 at class scope (a block added inside `class TestB:` rebinding a method name used by its frozen cases): cover it or state it as a known limit? Proposed: known limit (spec says "at top level").
4. Follow-up #15's second half — a `test_*` name brought in by an import (head path or plain path) is collected as a foreign case: in scope? Proposed: yes, refuse an imported `test_*` binding in both paths (one condition, same reason family); it is in the spec's source list (#15).
5. F1 when the inserted block does not parse within the result (the result itself fails `ast.parse`): deny with "the file does not parse after the edit", or fall back to the current behaviour? Proposed: deny — a frozen file that no longer parses cannot run its cases.
