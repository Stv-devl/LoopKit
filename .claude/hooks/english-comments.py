#!/usr/bin/env python3
#
# Hook: english-comments
# Event: PreToolUse (Write|Edit)
# Purpose: Comments in TS/JS sources must be English, JSDoc-only, attached to a
#          declaration, and short. Python sources are held to the same four
#          checks, swapping `//`/JSDoc for `#`/docstring — a docstring IS the
#          documented form there, so it plays the JSDoc role. See
#          .claude/rules/03-conventions.md.
#
#   1. French comment/docstring : accented char, or 2+ French stopwords in a block
#   2. Non-docstring comment    : `//`/`/* */` (JS) or a bare `#` (Python)
#                              explaining code, except tooling directives, JSX
#                              comments and section banners. `{/* ... */}` is
#                              the only way to comment inside JSX, and a banner
#                              (`// --- Folders ---` / `# --- Folders ---`) is
#                              structure, not prose; both skip checks 2-4, and
#                              check 1 still applies.
#   3. Floating doc block    : a JSDoc/docstring sitting on a statement (if,
#                              for, while, try, ...) instead of a declaration
#   4. Verbose doc block     : block longer than MAX_DOC_LINES lines
#
# NOTE: on Edit, only the inserted delta (new_string) is inspected, not the whole
#       file. A French comment already present elsewhere passes through here —
#       backstop = reviewer agent. That delta may also START inside a comment
#       block, which the scanner infers rather than knows: see
#       _starts_inside_block.

import io
import sys
import json
import re
import os
import time
import tokenize
import atexit
import subprocess

RAW_ASK = (b'{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask",'
           b'"permissionDecisionReason":"a kit hook failed and could not judge this call."}}')


def _auto_blocked() -> bool:
    """True when hook-guarded.sh's cwk_auto_mode proves auto on an absolute CLAUDE_PROJECT_DIR; any failure is False."""
    try:
        root = os.environ.get("CLAUDE_PROJECT_DIR", "")
        if not root.startswith("/"):
            return False
        lib = os.path.join(os.path.dirname(os.path.abspath(__file__)), "hook-guarded.sh")
        if not os.path.isfile(lib):
            lib = os.path.join(root, ".claude", "hooks", "hook-guarded.sh")
        if not os.path.isfile(lib):
            return False
        return subprocess.run(["bash", "-c", 'source "$1"; cwk_auto_mode "$2"', "_", lib, root],
                              stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                              timeout=2).returncode == 0
    except Exception:
        return False


def _ask_on_crash(kind, value, trace) -> None:
    """Any uncaught error asks (a blocked stop in auto): exit 1 would let the write through."""
    try:
        note = (f"{os.path.basename(sys.argv[0])} failed ({kind.__name__}: {value}); this hook could not judge "
                "the call. If it repeats, rerun install.sh on this project, or /kit:init.")
        decision = "ask"
        if _auto_blocked():
            decision, note = "deny", f"auto mode — blocked stop: {note}"
        out = json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": decision,
                                                 "permissionDecisionReason": note}},
                         ensure_ascii=False).encode("utf-8", "replace")
    except BaseException:
        out = RAW_ASK
    try:
        sys.stdout.flush()
    except BaseException:
        pass
    try:
        os.write(1, out)
    except BaseException:
        pass
    os._exit(0)


sys.excepthook = _ask_on_crash

# --- timing ------------------------------------------------------------------
# Same log and same TSV columns as hook-lib.sh and enforce-architecture.py, so
# hook-timings-report.sh sees this hook too. A hook missing from the log reads as
# a hook that costs nothing, and 11-token-budget.md leans on that report to
# decide what is worth optimising. Off with CWK_HOOK_TIMING=0.
if os.environ.get("CWK_HOOK_TIMING", "1") == "1":
    _T0 = time.time()

    def _record() -> None:
        log = os.path.join(
            os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd()), ".claude", ".hook-timings.log"
        )
        try:
            with open(log, "a") as fh:
                fh.write(
                    "%d\t%s\t%d\t%s\t%s\n"
                    % (_T0 * 1000, "english-comments", (time.time() - _T0) * 1000, "-", "-")
                )
        except OSError:
            pass

    atexit.register(_record)


CURRENT_PATH = ""


def _log_health_deny(reason: str) -> None:
    """One JSONL line per real refusal — read back by
    kit-doctor.py check_kit_health (the other writers: hook-lib.sh cwk_log_health, which also
    logs asks, and the fastapi addon). Best-effort: never lets an observability write turn into
    a second reason to fail a call already being denied."""
    if os.environ.get("CWK_HEALTH_LOG") == "0":
        return
    log = os.path.join(os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd()), ".claude", ".kit-health.jsonl")
    try:
        with open(log, "a") as fh:
            fh.write(json.dumps({
                "ts": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                "source": "hook:english-comments",
                "event": "deny",
                "reason": reason,
                "file": CURRENT_PATH,
            }) + "\n")
    except OSError:
        pass

MAX_DOC_LINES = 10

# `//` comments that are tooling directives, not prose.
DIRECTIVE = re.compile(
    r"^\s*/?\s*(eslint-|@ts-|prettier-ignore|biome-ignore|v8 ignore|"
    r"istanbul ignore|<reference|#!|@vitest-environment|deno-lint-ignore|"
    r"noinspection)"
)

# Section banners: structure, not prose about the code. The decoration IS the
# test — a run of rule characters wrapping the label, or standing alone. An
# undecorated label (`// Upload folders`) stays an implementation comment, so
# this cannot be used to smuggle an explanation past check 2.
SECTION_RULE = re.compile(
    r"^\s*(?:[-=*#_─━—~]{2,}.*[-=*#_─━—~]{2,}|[-=*#_─━—~]{3,})\s*$"
)

# The middle line of a three-line banner carries no decoration of its own — the
# rules above and below are the decoration. Without this, `// TYPES` between two
# `// =====` lines reads as an implementation comment.
RULE_ONLY = re.compile(r"^\s*[-=*#_─━—~]{3,}\s*$")

# Generated or declaration files: never authored by hand.
SKIPPED = re.compile(r"(\.d\.ts|\.gen\.ts|routeTree\.gen\.tsx?)$")

# Tests and mocks keep their step-by-step comments; English is still enforced.
LOOSE = re.compile(r"(\.test\.tsx?|\.spec\.tsx?)$|/(mocks|__mocks__|test)/")

ACCENTED = re.compile(r"[àâäçéèêëîïôöùûüÿœæÀÂÄÇÉÈÊËÎÏÔÖÙÛÜŸŒÆ]")

# Project-specific terms that carry no useful translation: trade vocabulary,
# and the real titles of user-facing pages. Removed before the French test, so
# an English sentence naming one is not read as French prose. An allowlist, not
# a loosened heuristic: widening the stopword rule instead risks letting a
# fully French comment through undetected. Empty until this project adds its
# own terms below, pipe-separated.
DOMAIN_TERMS_LIST: list[str] = []
DOMAIN_TERMS = re.compile(
    "|".join(re.escape(t) for t in DOMAIN_TERMS_LIST) or r"(?!)",
    re.IGNORECASE,
)

# Python: tests and generated migrations keep their prose loose. A revision is
# written by Alembic, not by hand.
LOOSE_PY = re.compile(r"(^|/)(test_[^/]*|conftest)\.py$|/(alembic|migrations)/versions/")

# Python's tooling directives: never prose about the code.
PY_DIRECTIVE = re.compile(
    r"^\s*(!|-\*-|noqa|type:\s*ignore|pragma\s*:|pylint\s*:|nosec|ruff\s*:|"
    r"mypy\s*:|fmt\s*:\s*(on|off)|isort\s*:|cwk-guard-api:\s*\d+\s*$)",
    re.IGNORECASE,
)

# A block opener that is never a declaration: a docstring-shaped string right
# after one of these lines is a floating note, not a module/function/class
# docstring.
PY_BLOCK_STATEMENT = re.compile(
    r"^\s*(if|elif|else|for|while|try|except|finally|with)\b.*:\s*$"
)

FRENCH_WORDS = {
    "le", "la", "les", "un", "une", "des", "du", "de", "dans", "pour", "avec",
    "sans", "sur", "sous", "est", "sont", "etre", "avoir", "fait", "faire",
    "cette", "cet", "ces", "qui", "que", "dont", "pas", "ne", "plus", "alors",
    "donc", "mais", "aussi", "chaque", "tous", "toutes", "tout", "aucun",
    "retourne", "renvoie", "recupere", "permet", "doit", "peut", "verifie",
    "utilise", "ajoute", "supprime", "liste", "valeur", "ligne", "champ",
    "tableau", "chaine", "fichier", "erreur", "utilisateur", "appelle",
    "selon", "depuis", "entre", "vers", "ici", "celui", "celle", "leur",
    "notre", "nous", "vous", "elle", "ils", "elles", "sinon", "ainsi",
}

STATEMENT = re.compile(
    r"^\s*(if|for|while|switch|return|try|catch|finally|else|do|throw|await|"
    r"break|continue)\b"
)

# A `/` opens a regex literal when what precedes it cannot end an expression.
# Without this the scanner walks INTO the regex body and reads the `//` of
# `/https:\/\//` as a line comment — every file with an escaped slash in a
# regex was denied as an "implementation comment".
REGEX_PREV_CHARS = set("(,=:[!&|?{};+-*%~^<>")
REGEX_PREV_WORDS = {
    "return", "typeof", "case", "in", "of", "new", "delete", "void", "do",
    "else", "yield", "await", "instanceof",
}
IDENT_TAIL = re.compile(r"[A-Za-z_$][A-Za-z0-9_$]*$")


def _regex_starts_at(line: str, j: int) -> bool:
    """Is the `/` at index j the opening of a regex literal rather than a division?

    Biased towards "regex": guessing regex on a division only makes the scanner
    skip ahead (a missed comment, i.e. a false negative on a deny hook), while
    guessing division on a regex blocks legitimate code.
    """
    k = j - 1
    while k >= 0 and line[k] in " \t":
        k -= 1
    if k < 0:
        return True
    ch = line[k]
    if ch in REGEX_PREV_CHARS:
        return True
    if ch.isalnum() or ch in "_$":
        m = IDENT_TAIL.search(line[: k + 1])
        return bool(m and m.group(0) in REGEX_PREV_WORDS)
    return False


def _skip_regex(line: str, j: int):
    """Index just past the closing `/`, or None if the literal does not close here."""
    k = j + 1
    while k < len(line):
        c = line[k]
        if c == "\\":
            k += 2
            continue
        if c == "[":  # char class: a `/` inside it does not close the literal
            k += 1
            while k < len(line) and line[k] != "]":
                k += 2 if line[k] == "\\" else 1
        elif c == "/":
            return k + 1
        k += 1
    return None


# An Edit's delta can START inside a `/** */` block, and nothing in it says so.
# Scanned from a neutral state those lines read as code, so the first `//` they
# contain — a URL, a `//` shown in an example — was reported as an
# implementation comment, and a JSDoc containing one could only be edited by
# re-including its `/**`. Same class as the regex-literal case above: the
# scanner in the wrong state.
CONTINUATION = re.compile(r"^\s*\*")


def _starts_inside_block(lines) -> bool:
    """Does this delta begin in the middle of a block comment?

    Biased towards "yes", like _regex_starts_at: a wrong yes hides a comment
    from the scanner (a false negative on a deny hook, backstopped by the
    reviewer agent), a wrong no blocks a legitimate edit.
    """
    for line in lines:
        if not line.strip():
            continue
        return bool(CONTINUATION.match(line)) and "/*" not in line
    return False


def deny(reason: str) -> None:
    _log_health_deny(reason)
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }))
    sys.exit(0)


def scan(content: str):
    """Split the delta into comments, skipping strings and template literals.

    Returns (line_comments, block_comments) where each entry is
    (line_index, text) / (line_index, lines, is_jsdoc, is_jsx).
    """
    lines = content.split("\n")
    line_comments = []
    block_comments = []
    quote = None
    block = None

    # Assumed JSDoc: the opener is not in the delta, so its kind is unknown, and
    # guessing `/*` would deny the block outright at check 2.
    if _starts_inside_block(lines):
        block = {"start": 0, "lines": [], "jsdoc": True, "jsx": False}

    for i, line in enumerate(lines):
        if block is not None:
            end = line.find("*/")
            block["lines"].append(line if end == -1 else line[:end])
            if end != -1:
                block_comments.append(
                    (block["start"], block["lines"], block["jsdoc"], block["jsx"])
                )
                block = None
            continue

        j = 0
        while j < len(line):
            c = line[j]
            if quote:
                if c == "\\":
                    j += 2
                    continue
                if c == quote:
                    quote = None
            elif c in "\"'`":
                quote = c
            elif c == "/":
                nxt = line[j + 1] if j + 1 < len(line) else ""
                if nxt == "/":
                    line_comments.append((i, line[j + 2:]))
                    break
                if nxt == "*":
                    jsdoc = line[j:].startswith("/**")
                    jsx = line[:j].rstrip().endswith("{")
                    end = line.find("*/", j + 2)
                    if end != -1:
                        block_comments.append((i, [line[j:end]], jsdoc, jsx))
                        j = end + 2
                        continue
                    block = {
                        "start": i,
                        "lines": [line[j:]],
                        "jsdoc": jsdoc,
                        "jsx": jsx,
                    }
                    break
                if _regex_starts_at(line, j):
                    end = _skip_regex(line, j)
                    if end is not None:
                        j = end
                        continue
            j += 1

        # Single and double quotes do not span lines; backticks do.
        if quote in ("'", '"'):
            quote = None

    return line_comments, block_comments


def scan_python(source: str):
    """Every comment and docstring of a Python delta.

    Returns (line_comments, docstrings): line_comments as (line, text),
    docstrings as (line, text, line_count) — the count feeds check 4, the same
    way a JS block comment's line count does.

    `tokenize` rather than a regex, for the same reason as no-any-type-py.py: a
    `#` inside a string is not a comment, and a docstring is a triple-quoted
    string that no line-oriented scan can find the end of. An Edit inserts a
    fragment, not a module, so failing to tokenize is the common case, not the
    exception — fall back to a cheap line scan rather than checking nothing.
    """
    line_comments: list[tuple[int, str]] = []
    docstrings: list[tuple[int, str, int]] = []
    quotes = ('"""', "'''")
    try:
        prev_type = tokenize.INDENT
        for tok in tokenize.generate_tokens(io.StringIO(source).readline):
            if tok.type == tokenize.COMMENT:
                line_comments.append((tok.start[0], tok.string.lstrip("#")))
            elif tok.type == tokenize.STRING and prev_type in (
                tokenize.INDENT, tokenize.NEWLINE, tokenize.NL, tokenize.DEDENT,
            ):
                # A string in statement position is a docstring: prose, not data.
                nlines = tok.end[0] - tok.start[0] + 1
                docstrings.append((tok.start[0], tok.string.strip("\"'"), nlines))
            if tok.type not in (tokenize.NL, tokenize.COMMENT):
                prev_type = tok.type
        return line_comments, docstrings
    except (tokenize.TokenError, IndentationError, SyntaxError):
        for i, line in enumerate(source.split("\n"), start=1):
            stripped = line.strip()
            if stripped.startswith("#"):
                line_comments.append((i, stripped.lstrip("#")))
            elif stripped.startswith(quotes):
                docstrings.append((i, stripped.strip("\"'"), 1))
        return line_comments, docstrings


# Quoted text is the interface's own copy, in the user's language by design
# (03-conventions.md): an English comment naming « Mesures non classées » is not
# French prose. Quotes are set aside only when the words left outside them read
# as English, so French prose wrapped whole in quotes is still French.
QUOTED = re.compile(r"«[^»]*»|“[^”]*”|\"[^\"]*\"|`[^`]*`")
ENGLISH_WORDS = {
    "the", "a", "an", "of", "to", "is", "are", "and", "or", "for", "with", "in",
    "on", "when", "this", "that", "it", "its", "from", "by", "as", "at", "be",
    "row", "label", "group", "button", "shows", "returns", "renders", "named",
}

# The one implementation comment the rules ask for: the reason a memoization is
# kept despite React Compiler (03-conventions.md), right above it, a lint
# directive aside.
MEMO_REASON = re.compile(r"^\s*memo:\s+\S")
MEMOIZED = re.compile(
    r"(^\s*|[=(:,]\s*|export\s+default\s+)(React\.)?(useMemo|useCallback|memo)\s*[(<]"
)

# A note on how to apply a change, left in the code instead of applied.
INSERTION_NOTE = re.compile(
    r"^\s*(import lines?\b|imports? to add\b|add (this|these|the following|at the top|after|before)\b|"
    r"append (this|these|to|after)\b|insert (this|these|here|after|before|at)\b|"
    r"full replacement\b|no new imports?\b|extra imports?\b)",
    re.IGNORECASE,
)


# In a JSDoc, "Insert at the cursor" describes the API. Only the phrasings that
# can never describe behaviour are notes left behind there.
INSERTION_NOTE_DOC = re.compile(
    r"^\s*(import lines?\b|imports? to add\b|full replacement\b|no new imports?\b|extra imports?\b)",
    re.IGNORECASE,
)


def _english_outside_quotes(text: str) -> bool:
    outside = re.findall(r"[A-Za-z]+", QUOTED.sub(" ", text).lower())
    return len({w for w in outside if w in ENGLISH_WORDS}) >= 2


def is_french(text: str) -> bool:
    text = DOMAIN_TERMS.sub(" ", text)
    if _english_outside_quotes(text):
        text = QUOTED.sub(" ", text)
    if ACCENTED.search(text):
        return True
    words = re.findall(r"[A-Za-z]+", text.lower())
    return len({w for w in words if w in FRENCH_WORDS}) >= 2


def main() -> None:
    raw = sys.stdin.buffer.read()
    if not raw.strip():
        sys.exit(0)
    data = json.loads(raw.decode("utf-8", "replace"))

    tool_input = data.get("tool_input", {}) or {}
    path = (tool_input.get("file_path") or "").replace("\\", "/")
    global CURRENT_PATH
    CURRENT_PATH = path
    content = tool_input.get("content") or tool_input.get("new_string") or ""
    if not path or not content:
        sys.exit(0)

    # --- Python --------------------------------------------------------------
    if path.endswith(".py"):
        if LOOSE_PY.search(path):
            sys.exit(0)

        lines = content.split("\n")
        line_comments, docstrings = scan_python(content)

        # --- Check 1: French -------------------------------------------------
        for line_no, text in line_comments:
            if is_french(text):
                deny(
                    f"French comment at line {line_no}: #{text.strip()[:80]}\n\n"
                    "Comments, docstrings, logs and errors are written in English "
                    "(French is only for user-facing messages). "
                    "See .claude/rules/03-conventions.md."
                )
        for line_no, text, _ in docstrings:
            if is_french(text):
                deny(
                    f"French docstring at line {line_no}: {text.strip()[:80]}\n\n"
                    "Comments, docstrings, logs and errors are written in English "
                    "(French is only for user-facing messages). "
                    "See .claude/rules/03-conventions.md."
                )

        # --- Check 2: docstring only, no implementation `#` -------------------
        ruled = {i for i, t in line_comments if RULE_ONLY.match(t)}
        for i, text in line_comments:
            banner = SECTION_RULE.match(text) or {i - 1, i + 1} & ruled
            if INSERTION_NOTE.match(text) and not banner:
                deny(
                    f"Instruction left in the code: #{text.strip()[:80]}\n\n"
                    "This tells someone how to edit the file. Apply it instead and "
                    "drop the note. See .claude/rules/03-conventions.md."
                )
            if text.strip() and not PY_DIRECTIVE.match(text) and not banner:
                deny(
                    f"Implementation comment detected: #{text.strip()[:80]}\n\n"
                    "Only a docstring is allowed, on a module, function or class. "
                    "Explain the code by naming it better, not by commenting it. "
                    "See .claude/rules/03-conventions.md."
                )

        # --- Checks 3 & 4: docstring placement and length ---------------------
        for line_no, text, nlines in docstrings:
            if nlines > MAX_DOC_LINES:
                deny(
                    f"Docstring at line {line_no} is {nlines} lines "
                    f"(max {MAX_DOC_LINES}).\n\n"
                    "Keep it to a one-line summary plus Args/Returns. "
                    "Long explanations belong in docs/, not in the source."
                )

            prev_line = next(
                (ln for ln in reversed(lines[: line_no - 1]) if ln.strip()), None
            )
            if prev_line is not None and PY_BLOCK_STATEMENT.match(prev_line):
                deny(
                    f"Docstring at line {line_no} documents a statement, not a "
                    f"declaration ({prev_line.strip()[:60]}).\n\n"
                    "Docstrings go on modules, functions and classes — not inside "
                    "a block body. See .claude/rules/03-conventions.md."
                )

        sys.exit(0)

    if not re.search(r"\.(ts|tsx|js|jsx)$", path):
        sys.exit(0)
    if SKIPPED.search(path):
        sys.exit(0)
    loose = bool(LOOSE.search(path))

    lines = content.split("\n")
    line_comments, block_comments = scan(content)

    # --- Check 1: French ---------------------------------------------------
    for _, text in line_comments:
        if is_french(text):
            deny(
                f"French comment detected: //{text.strip()[:80]}\n\n"
                "Comments, logs and errors are written in English "
                "(French is only for user-facing messages). "
                "See .claude/rules/03-conventions.md."
            )
    for start, blines, _, _ in block_comments:
        body = " ".join(blines)
        if is_french(body):
            deny(
                f"French comment detected at line {start + 1}: "
                f"{body.strip()[:80]}\n\n"
                "Comments, logs and errors are written in English "
                "(French is only for user-facing messages). "
                "See .claude/rules/03-conventions.md."
            )

    # --- Check 2: JSDoc only -----------------------------------------------
    if loose:
        sys.exit(0)

    ruled = {i for i, t in line_comments if RULE_ONLY.match(t)}

    for i, text in line_comments:
        banner = SECTION_RULE.match(text) or {i - 1, i + 1} & ruled
        following = next(
            (ln for ln in lines[i + 1:] if not re.match(r"^\s*//\s*eslint-", ln)), ""
        )
        if MEMO_REASON.match(text) and MEMOIZED.search(following):
            continue
        if INSERTION_NOTE.match(text) and not banner:
            deny(
                f"Instruction left in the code: //{text.strip()[:80]}\n\n"
                "This tells someone how to edit the file. Apply it instead: make "
                "the import, the insertion or the replacement it describes, and "
                "drop the note. See .claude/rules/03-conventions.md."
            )
        if text.strip() and not DIRECTIVE.match(text) and not banner:
            deny(
                f"Implementation comment detected: //{text.strip()[:80]}\n\n"
                "Only JSDoc is allowed, and only on a declaration "
                "(function, hook, service, store, exported type). "
                "Explain the code by naming it better, not by commenting it. "
                "See .claude/rules/03-conventions.md."
            )
    block_text = {
        start: " ".join(bl).strip("/* \t") for start, bl, _, _ in block_comments
    }
    ruled_blocks = {i for i, t in block_text.items() if RULE_ONLY.match(t)}

    for start, blines, jsdoc, jsx in block_comments:
        if jsx:
            continue
        text = block_text[start]
        if (INSERTION_NOTE_DOC if jsdoc else INSERTION_NOTE).match(text.lstrip("* ")):
            deny(
                f"Instruction left in the code at line {start + 1}: {text[:80]}\n\n"
                "This tells someone how to edit the file. Apply it instead and "
                "drop the note. See .claude/rules/03-conventions.md."
            )
        banner = SECTION_RULE.match(text) or {start - 1, start + 1} & ruled_blocks
        if not jsdoc and text and not banner:
            deny(
                f"Non-JSDoc block comment at line {start + 1}.\n\n"
                "Use a /** ... */ JSDoc on the declaration, or no comment at all. "
                "See .claude/rules/03-conventions.md."
            )

    # --- Checks 3 & 4: JSDoc placement and length --------------------------
    for start, blines, jsdoc, jsx in block_comments:
        if not jsdoc or jsx:
            continue

        if len(blines) > MAX_DOC_LINES:
            deny(
                f"JSDoc block at line {start + 1} is {len(blines)} lines "
                f"(max {MAX_DOC_LINES}).\n\n"
                "Keep it to a one-line summary plus @param/@returns. "
                "Long explanations belong in docs/, not in the source."
            )

        nxt = next(
            (ln for ln in lines[start + len(blines):] if ln.strip()),
            None,
        )
        if nxt is not None and STATEMENT.match(nxt):
            deny(
                f"JSDoc at line {start + 1} documents a statement, not a "
                f"declaration ({nxt.strip()[:60]}).\n\n"
                "JSDoc goes on functions, hooks, services, stores and exported "
                "types — not inside a function body. "
                "See .claude/rules/03-conventions.md."
            )

    sys.exit(0)


if __name__ == "__main__":
    main()
