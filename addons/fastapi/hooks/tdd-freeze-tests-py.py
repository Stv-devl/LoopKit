#!/usr/bin/env python3
# cwk-guard-api: 1
#
# Hook: tdd-freeze-tests-py
# Event: PreToolUse (Write|Edit)
# Purpose: Once a pytest file of a test-first layer has been written and proved
#          red, it stops moving. The implementation bends to the test, never the
#          reverse. The twin of tdd-freeze-tests.sh.
#
# Allowed:  adding a case, as a pure insertion carrying its own assertion.
#           Re-saving the file byte-for-byte identical (the only way to ask for a
#           fresh RED verdict when the red was observed inside a subagent).
# Denied:   rewriting an assertion, renaming or deleting a case, anchoring the
#           insertion INSIDE an existing case, and the four shapes below that
#           neutralise a case without touching a single assertion.
#
# `.claude/.tdd-unfrozen` is the visible exception, shared with the TypeScript
# cycle: a path, with a reason, in review.

"""Freezes the pytest files of a test-first layer: a pure new case passes, every other edit is refused.

In auto mode, with an arbiter `unfreeze` verdict for the file and no `refuse` verdict, whole import
statements added to the import head (docstring, `from __future__`, comments, imports, and the blank
and comment lines just below them) pass too, rows mode or not, alone or with a pure new case. Refused
even then: a Write, a changed or removed head line, a star import, a `pytestmark`-like or `test_*`
binding, a name already used in the file. A pure new case is refused when it binds at module level a
name the file already uses (import, assignment, def, class, fixture, also inside a module-level
`if`/`try`/`with`/`for`/`while`/`match`), when it ends at module level on a decorator that would
decorate the frozen def below it, or when the line after it is indented deeper than the block. Known
limits: an imported fixture (autouse, or one that shadows a conftest fixture by name) is not
detected; bindings inside a class body, a decorator left dangling at the end of a block inside a
class body, and walrus/`global` targets are not read.
"""

import ast
import json
import os
import re
import sys


def _auto_blocked() -> bool:
    """True when hook-guarded.sh's cwk_auto_mode proves auto on an absolute CLAUDE_PROJECT_DIR; any failure is False."""
    try:
        import subprocess
        root = os.environ.get("CLAUDE_PROJECT_DIR", "")
        if not root.startswith("/"):
            return False
        guarded = os.path.join(os.path.dirname(os.path.abspath(__file__)), "hook-guarded.sh")
        if not os.path.isfile(guarded):
            guarded = os.path.join(root, ".claude", "hooks", "hook-guarded.sh")
        if not os.path.isfile(guarded):
            return False
        return subprocess.run(["bash", "-c", 'source "$1"; cwk_auto_mode "$2"', "_", guarded, root],
                              stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                              timeout=2).returncode == 0
    except Exception:
        return False


def _ask_on_crash(kind, value, trace):
    """Any uncaught error, a mismatched tdd_py_lib.py included, asks (a blocked stop in auto): exit 1 would let
    the write through."""
    note = (f"{os.path.basename(sys.argv[0])} failed ({kind.__name__}: {value}); the hooks in .claude/hooks come "
            "from two kit versions. Restore them: rerun install.sh on this project, or /kit:init.")
    decision = "ask"
    if _auto_blocked():
        decision, note = "deny", f"auto mode — blocked stop: {note}"
    sys.stdout.flush()
    sys.stdout.buffer.write(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse",
                                                              "permissionDecision": decision,
                                                              "permissionDecisionReason": note}},
                                       ensure_ascii=False).encode("utf-8", "replace"))
    sys.stdout.buffer.flush()
    os._exit(0)


sys.excepthook = _ask_on_crash
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import tdd_py_lib as lib  # noqa: E402

lib.register_timing("tdd-freeze-tests-py")

ASSERTION_RE = re.compile(r"(^|\W)assert(\s|\()|pytest\.raises|assertRaises|assert_")
# `def test_x(` or `async def test_x(`, the head of a case that already runs.
CASE_HEAD_RE = re.compile(r"(^|\W)(?:async\s+)?def\s+test_[A-Za-z0-9_]*\s*\(")
CONTROL_FLOW_RE = re.compile(r"(^|[\s;:])(return|raise)(\s|$|\()")


def _indent(line: str) -> int:
    return len(line) - len(line.lstrip())


def _spans_whole_lines(current: str, start: int, length: int) -> bool:
    """The anchor starts at a line start and ends at a line end (or EOF)."""
    if start > 0 and current[start - 1] != "\n":
        return False
    end = start + length
    return end >= len(current) or current[end] == "\n"


def added_base_indent(added: str) -> int:
    """The column the inserted block starts at, ignoring blank lines."""
    body = [ln for ln in added.split("\n") if ln.strip()]
    return min(_indent(ln) for ln in body) if body else 0


def enclosing_case_indent(current: str, offset: int):
    """Indent of the `def test_…` whose body contains `offset`, or None.

    Python has no closing delimiter, so "inside a case" is decided by
    indentation once the def's header is closed (`lib.case_header_end`, a
    header wrapped over several lines is one header): the body of a
    `def test_…` runs until the first non-blank line indented at or below the
    def's own column.
    """
    pos = 0
    case_indent = None
    header_end = -1
    lines = current.split("\n")
    for index, line in enumerate(lines):
        end = pos + len(line)
        if line.strip() and index > header_end:
            if case_indent is not None and _indent(line) <= case_indent:
                case_indent = None
            if lib.CASE_DEF_RE.match(line):
                case_indent = _indent(line)
                header_end = lib.case_header_end(lines, index)
        if pos <= offset <= end + 1:
            return case_indent
        pos = end + 1
    return case_indent


def _cases_with_decorators(current: str) -> list:
    """`lib._py_cases(current)` with each case starting at its first decorator line, a decorator
    call wrapped over several lines included. Unchanged when `current` does not parse."""
    cases = lib._py_cases(current)
    try:
        tree = ast.parse(current)
    except (SyntaxError, ValueError):
        return cases
    firsts = {node.lineno: min(d.lineno for d in node.decorator_list) for node in ast.walk(tree)
              if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)) and node.decorator_list}
    offsets, pos = [], 0
    for line in current.split("\n"):
        offsets.append(pos)
        pos += len(line) + 1
    adjusted = []
    for case in cases:
        first = firsts.get(current.count("\n", 0, case["start"]) + 1)
        adjusted.append({**case, "start": offsets[first - 1]} if first else case)
    return adjusted


def split_case(current: str, anchor_at: int, anchor_end: int, new_string: str, old_string: str) -> str:
    """The name of the frozen case the insertion point cuts in two, or "".

    A case starts at its first decorator line. Text added after the anchor cuts the case holding
    the anchor's last character when lines of that case follow the anchor; text added before the
    anchor cuts the case holding the anchor's first non-blank character when the anchor does not
    open it (an all-blank anchor cuts nothing). Either way the frozen case's remaining lines would
    run under the inserted block.
    """
    at = new_string.find(old_string)
    cases = _cases_with_decorators(current)

    def holding(offset: int):
        return next((c for c in cases if c["start"] <= offset < c["end"]), None)

    if new_string[at + len(old_string):].strip() and anchor_end > anchor_at:
        case = holding(anchor_end - 1)
        if case and current[anchor_end:case["end"]].strip():
            return case["title"]
    first = re.search(r"\S", current[anchor_at:anchor_end])
    if new_string[:at].strip() and first:
        offset = anchor_at + first.start()
        case = holding(offset)
        if case and offset > case["start"]:
            return case["title"]
    return ""


def deeper_next_line(current: str, anchor_end: int, new_string: str, old_string: str) -> bool:
    """The text added after the anchor is followed by a line of `current` indented deeper than the
    block's own base column, so that line would move into the block."""
    at = new_string.find(old_string)
    after = new_string[at + len(old_string):]
    if not after.strip():
        return False
    following = next((ln for ln in current[anchor_end:].split("\n") if ln.strip()), "")
    return bool(following) and _indent(following) > added_base_indent(after)


def top_level_control_flow(added: str) -> bool:
    """A `return`/`raise` at the inserted block's OWN top level.

    `^\\s*(return|raise)` was line-start-only, so `if True: return` — inserted
    after a genuine assertion, killing every case below it — was allowed. Reading
    the statement anywhere on a line at the block's base indent catches the
    compound form; a `return` inside the new case's body sits deeper and is
    ordinary code.
    """
    body = [ln for ln in added.split("\n") if ln.strip()]
    if not body:
        return False
    base = min(_indent(ln) for ln in body)
    return any(_indent(ln) == base and CONTROL_FLOW_RE.search(ln) for ln in body)
# Every way pytest is asked to not run a case. Unlike the TypeScript side there
# is NO lint rule behind this one: `@vitest/eslint-plugin` fails the build on
# `it.skip`, ruff has no equivalent for `@pytest.mark.skip`. So the freeze is the
# only thing that sees it, and it refuses it here rather than at /ship.
SKIP_RE = re.compile(
    r"@pytest\.mark\.(skip|skipif|xfail)|pytest\.skip\s*\(|pytestmark\s*="
)
# Patching the module under test turns every assertion in the frozen file into a
# statement about the patch. Patching what the service CALLS (an external client,
# another module) is legitimate and stays allowed — 07-backend.md asks for it.
#
# LIMIT, stated rather than hidden, and it is the same one the TypeScript twin
# declares: this matches a patch whose target is a STRING containing the dotted
# module. `monkeypatch.setattr(project, "slugify", ...)` — the module object,
# imported — is not matched, and neither is a target behind a variable.
# `/loop:review`'s `tests` dimension owns those.
PATCH_RE = re.compile(r"\b(?:mocker\.)?(?:patch|patch\.object)\s*\(|monkeypatch\.setattr\s*\(")


def patched_module_names(added: str, dotted: str, impl_rel: str) -> tuple:
    """Patches aimed at the module under test. Returns (names, kind).

    kind is "defined" when the patched name is code the module itself DEFINES —
    the one that must be refused, because every assertion in the frozen file
    would then run against the patch.

    A name the module merely IMPORTS is a different thing and stays allowed:
    `patch("app.services.project.send_email")` is the form
    `patterns/pytest-backend.md` requires in as many words ("patch where the
    name is looked up, not where it is defined"). A substring check cannot tell
    the two apart and got it exactly backwards — it denied the documented form
    and allowed patching at the origin, which that same file calls a bug.

    kind is "unwritten" when the implementation does not exist yet. Then EVERY
    patch on the module is refused, and the narrowness of the window is the
    reason rather than an argument against: between RED and GREEN there is no
    module to patch, so no such line can be legitimate — and one inserted here
    is frozen into the file before the code it will go on to neutralise exists.
    """
    matches = []
    for match in re.finditer(
        r"['\"]%s\.([A-Za-z_][A-Za-z0-9_]*)" % re.escape(dotted), added
    ):
        if match.group(1) not in matches:
            matches.append(match.group(1))
    if not matches:
        return [], ""

    abs_impl = os.path.join(lib.project_dir(), impl_rel)
    if not os.path.isfile(abs_impl):
        return matches, "unwritten"

    defined = lib.defined_names(abs_impl)
    hits = [n for n in matches if n in defined]
    return (hits, "defined") if hits else ([], "")


def insertion_refusal(current: str, old_string: str, new_string: str, impl_rel: str, dotted: str,
                      with_head: bool = False) -> str:
    """Why this Edit is not a pure insertion of a case carrying its own assertion, or "" when it is.

    `with_head`: the Edit also adds head imports, so its anchor runs from the head to the insertion
    point and only its last line is tested for opening a case.

    The anchor must span whole lines: a partial anchor looks untouched while the rest of its
    line is rewritten (measured: `slugify("A, B!")` cut out of its `assert`). Whether the
    addition lands inside a case is decided by its own column, never by the anchor's
    assertion, since the last line of the previous case is an assert by convention.
    """
    refused = ""
    anchor_at = current.find(old_string) if old_string else -1

    if not old_string:
        refused = "the edit does not anchor on anything the file already contains"
    elif old_string not in new_string:
        refused = "the edit replaces the anchor instead of inserting after it"
    elif anchor_at < 0:
        refused = "the anchor does not appear in the file as it stands"
    elif not _spans_whole_lines(current, anchor_at, len(old_string)):
        refused = (
            "the anchor covers only part of a line. A pure insertion anchors on whole "
            "lines; a partial anchor leaves the rest of the line to be rewritten while "
            "the anchor itself looks untouched"
        )

    if not refused:
        added = new_string.replace(old_string, "", 1)
        anchor_end = anchor_at + len(old_string)
        case_indent = enclosing_case_indent(current, anchor_end)
        split = split_case(current, anchor_at, anchor_end, new_string, old_string)
        names, imported, problem = lib.inserted_bindings(current, old_string, new_string)
        used = lib.identifiers(current)
        rebound = [n for n in names if n in used]
        collected = [n for n in imported if n.startswith("test_")]
        if case_indent is not None and added_base_indent(added) > case_indent:
            refused = (
                "the inserted block is indented into the body of the `def test_…` it "
                "follows, so it lands INSIDE a case that already runs. A new case "
                "dedents back to column %d" % case_indent
            )
        elif split:
            refused = (
                "the insertion point lies inside the case `%s`: its remaining lines would "
                "move into the inserted block. Anchor on the whole last line of the case" % split
            )
        elif deeper_next_line(current, anchor_end, new_string, old_string):
            refused = (
                "the next line of the file is indented deeper than the inserted block, so it would "
                "move into the block. Anchor on the whole last line of the enclosing case instead"
            )
        elif CASE_HEAD_RE.search(old_string.rsplit("\n", 1)[-1] if with_head else old_string):
            refused = (
                "the anchor opens an existing `def test_…`, so the insertion lands "
                "INSIDE a case that already runs. Inserting a `return` at the top of a "
                "case leaves every assertion byte-for-byte intact and kills it anyway"
            )
        elif not ASSERTION_RE.search(added):
            refused = "the inserted block carries no assertion of its own"
        elif top_level_control_flow(added):
            refused = (
                "the inserted block carries a return/raise at its own top level, which "
                "skips the cases below it — `if True: return` on one line included"
            )
        elif SKIP_RE.search(added):
            refused = (
                "the inserted block skips or xfails a case. Nothing else catches this "
                "on Python — ruff has no equivalent of `no-disabled-tests` — so a "
                "skipped case would ship green and unnoticed"
            )
        elif problem:
            refused = problem
        elif rebound:
            refused = (
                "the inserted block binds %s at module level, a name the frozen cases already "
                "use: it would rebind it for them. Give the new name a fresh spelling"
                % ", ".join("`%s`" % n for n in rebound)
            )
        elif collected:
            refused = (
                "the inserted block imports %s, which pytest would collect as a case with no "
                "assertion of this file" % ", ".join("`%s`" % n for n in collected)
            )
        elif PATCH_RE.search(added):
            patched, kind = patched_module_names(added, dotted, impl_rel)
            names = ", ".join("`%s`" % p for p in patched)
            if kind == "defined":
                refused = (
                    "the inserted block patches %s — code DEFINED by the module under "
                    "test (`%s`). Every assertion in this frozen file would then run "
                    "against the patch and pass whatever the implementation does. "
                    "Patching a name the service merely *imports* is a different thing "
                    "and stays allowed: that is the form `patterns/pytest-backend.md` "
                    "asks for" % (names, dotted)
                )
            elif kind == "unwritten":
                refused = (
                    "the inserted block patches %s on `%s`, which does not exist yet — "
                    "you are between RED and GREEN. Nothing there can be patched "
                    "legitimately, and a line added now is frozen into the file before "
                    "the code it would neutralise is even written" % (names, dotted)
                )
    return refused


def main() -> None:
    payload = lib.read_payload()
    tool_input = payload.get("tool_input") or {}
    file_path = tool_input.get("file_path") or ""
    if not file_path or not file_path.endswith(".py"):
        sys.exit(0)
    lib.configure(ask_on_pass=True)
    if not lib.VALUES or not lib.is_frozen_test(file_path):
        sys.exit(0)

    abs_test = lib.abs_path(file_path)

    # The file does not exist yet: this is the RED phase, let it through.
    if not os.path.isfile(abs_test):
        sys.exit(0)

    rows = {}
    id_rows = id_line_inert = False
    auto, granted, refused_ids = lib.loop_auto(file_path)
    if auto:
        if lib.is_unfrozen(file_path) or lib.rows_entry(file_path):
            rows = {**granted, **lib.loop_rows(file_path)}
    else:
        kind, whole = lib.listing_kind(file_path), True
        if kind == "none":
            kind, whole = lib.listing_kind(file_path, worktree=True), False
        if kind == "bare":
            rows = lib.loop_rows(file_path)
            if not rows and whole:
                sys.exit(0)
        elif kind == "ids":
            if lib.record_valid(file_path):
                rows = lib.loop_rows(file_path)
                id_rows = True
            else:
                id_line_inert = True
    rows_mode = bool(rows) or bool(refused_ids) or id_rows
    inert_note = (
        "'.claude/.tdd-unfrozen' names this file only by case-id lines, and an id line unfreezes "
        "nothing without its pass's valid loop record (absent, invalid, another branch or a detached "
        "HEAD). Outside a pass, unfreeze the whole file with a bare path line and a reason — "
        "'%s  <reason>', no case id (that write asks you).\n\n" % file_path
        if id_line_inert else ""
    )

    try:
        with open(abs_test, encoding="utf-8") as fh:
            current = fh.read()
    except OSError:
        sys.exit(0)

    def rows_verdict() -> None:
        """Rows mode decides what the insertion rules would deny (docs/specs/loop-to-pr.md, step 5)."""
        why = lib.rows_refusal(file_path, rows, current, tool_input, payload.get("tool_name") or "",
                               auto, frozenset(refused_ids))
        if not why:
            lib.notice(
                "TDD: amended case(s) of the frozen test %s edited as recorded at the plan gate "
                "(loop record rows, .tdd-unfrozen ids). The amended cases go in the PR body "
                "(Frozen cases)." % file_path
            )
        lib.deny(
            "TDD: %s has amended cases recorded at the plan gate (rows mode), and this edit is "
            "refused: %s.\n\nEdit only the amended cases, one Edit per case, giving each the exact "
            "name the gate hashed. Any other correction is queued in "
            "docs/work/<slug>/unfreeze-queue.md (case id, old and new line, reason, hunk); the main "
            "thread stops once for the whole batch (orchestrate.md, Phase 4)." % (file_path, why)
        )

    impl_rel = lib.impl_for_test(file_path)
    dotted = lib.dotted_module(impl_rel)

    # ---- Write ---------------------------------------------------------------
    content = tool_input.get("content")
    if content is not None:
        if content == current:
            lib.notice(
                "TDD: identical re-save of the frozen test '%s' — allowed, nothing "
                "changed. tdd-prove-red-py is re-running it; read its verdict "
                "before writing any implementation." % file_path
            )
        if rows_mode:
            rows_verdict()
        lib.deny(
            inert_note +
            "TDD: %s is frozen — it was validated at the /loop:plan gate and proved red, "
            "and a wholesale overwrite rewrites assertions with nothing watching.\n\n"
            "Adding a case is allowed, as an Edit that inserts after the last line of "
            "the previous case and carries its own assertion. Correcting a case is a "
            "plan-level decision: a subagent stops and reports the case id and why; "
            "the main thread queues it in docs/work/<slug>/unfreeze-queue.md (case id, "
            "old and new line, reason, hunk) and stops once for the whole batch, where "
            "the main thread adds one line per path to `.claude/.tdd-unfrozen` (one "
            "write, it asks the user):\n\n"
            "    %s  # <case id>: <one-line reason>\n\n"
            "each plan line rewritten (same id), `amended` appended to plan.md's "
            "`## Gate`; the amended cases are listed in the PR body (Frozen cases). "
            "Then edit.\n\n"
            "The implementation bends to the test — fix %s instead."
            % (file_path, file_path, impl_rel)
        )

    # ---- Edit ----------------------------------------------------------------
    old_string = tool_input.get("old_string") or ""
    new_string = tool_input.get("new_string") or ""

    head_refused = ""
    if auto and granted and not refused_ids and old_string:
        bare = lib.without_head_imports(current, old_string, new_string)
        if bare is not None and bare != old_string:
            head_refused = insertion_refusal(current, old_string, bare, impl_rel, dotted, True)
        if bare is not None and not head_refused:
            lib.notice(
                "TDD: import statement(s) added to the head of the frozen test %s, backed by an arbiter "
                "`unfreeze` verdict (auto mode). Say which case needs them in the PR body (Frozen cases)."
                % file_path
            )

    refused = head_refused or insertion_refusal(current, old_string, new_string, impl_rel, dotted)

    if refused and rows_mode:
        rows_verdict()
    if refused:
        lib.deny(
            inert_note +
            "TDD: %s is frozen and this edit is not a pure insertion — %s.\n\n"
            "Allowed: appending a case. Anchor on the WHOLE last line of the previous "
            "case (an `assert` line is fine — that is what the last line of a case is), "
            "keep it verbatim, and let the added block dedent back to the column of "
            "`def test_…` and carry its own `assert` (or `pytest.raises`). No "
            "return/raise at its own top level, no skip/xfail, no patch of the module "
            "under test, no module-level name the file already uses, no `test_*` or "
            "star import.\n\n"
            "Denied: rewriting an assertion, renaming or deleting a case, anchoring on "
            "part of a line. That is a plan-level correction — a subagent stops and "
            "reports the case id and why; the main thread queues it in "
            "docs/work/<slug>/unfreeze-queue.md (case id, old and new line, reason, hunk) "
            "and stops once for the whole batch, where the main thread adds one line "
            "per path to `.claude/.tdd-unfrozen` (one write, it asks the user):\n\n"
            "    %s  # <case id>: <one-line reason>\n\n"
            "each plan line rewritten (same id), `amended` appended to plan.md's "
            "`## Gate`; the amended cases are listed in the PR body (Frozen cases). "
            "Then edit.\n\n"
            "The implementation bends to the test: fix %s."
            % (file_path, refused, file_path, impl_rel)
        )

    lib.notice(
        "TDD: case appended to the frozen test %s — allowed as a pure insertion. "
        "Say which behaviour it covers and why the /loop:plan test plan missed it."
        % file_path
    )


if __name__ == "__main__":
    main()
