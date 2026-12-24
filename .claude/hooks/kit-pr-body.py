#!/usr/bin/env python3
"""The PR body's `### Changed files` tree and `### Database` table.

Usage: kit-pr-body.py --base <ref>, from the repository root (docs/specs/pr-human-body.md).
Resolves <ref> to a commit sha, reads `git diff <sha>...HEAD` and the migration files at HEAD; writes nothing.
Exit 0 with the sections on stdout (nothing for an empty diff), 2 with a one-line
English reason on stderr and nothing on stdout when git cannot diff.
"""

from __future__ import annotations

import argparse
import ast
import re
import subprocess
import sys
from dataclasses import dataclass, field
from pathlib import PurePosixPath

MINUS = "−"
IGNORED = {"BEGIN", "COMMIT", "BEGIN TRANSACTION", "COMMIT TRANSACTION"}


class Refused(Exception):
    pass


@dataclass
class Change:
    status: str
    path: str
    old: str | None = None
    added: str = "0"
    deleted: str = "0"


@dataclass
class Row:
    kinds: list[str] = field(default_factory=list)
    details: list[str] = field(default_factory=list)
    rls_on: bool = False
    policies: int = 0
    dropped: int = 0
    files: list[str] = field(default_factory=list)


def git(*args: str) -> str:
    result = subprocess.run(["git", "-c", "core.quotePath=false", *args], capture_output=True, text=True)
    if result.returncode != 0:
        raise Refused((result.stderr.strip().splitlines() or ["no output"])[0])
    return result.stdout


def resolve(base: str) -> str:
    try:
        sha = git("rev-parse", "--verify", "--end-of-options", f"{base}^{{commit}}").strip()
    except Refused as error:
        raise Refused(f"kit-pr-body: cannot diff {base}...HEAD: {error}") from None
    if not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", sha):
        raise Refused(f"kit-pr-body: cannot diff {base}...HEAD: not a commit")
    return sha


def changes(base: str) -> list[Change]:
    span = f"{resolve(base)}...HEAD"
    try:
        status_out = git("diff", "-z", "--find-renames", "--name-status", span)
        num_out = git("diff", "-z", "--find-renames", "--numstat", span)
    except Refused as error:
        raise Refused(f"kit-pr-body: cannot diff {span}: {error}") from None
    found: dict[str, Change] = {}
    tokens = status_out.split("\0")
    i = 0
    while i < len(tokens) and tokens[i]:
        status = tokens[i][0]
        if status in "RC":
            found[tokens[i + 2]] = Change(status, tokens[i + 2], old=tokens[i + 1])
            i += 3
        else:
            found[tokens[i + 1]] = Change(status, tokens[i + 1])
            i += 2
    tokens = num_out.split("\0")
    i = 0
    while i < len(tokens) and tokens[i]:
        added, deleted, path = tokens[i].split("\t", 2)
        if path == "":
            path = tokens[i + 2]
            i += 3
        else:
            i += 1
        if path in found:
            found[path].added, found[path].deleted = added, deleted
    return list(found.values())


def stat(change: Change) -> str:
    if change.status == "D":
        return "deleted"
    if change.added == "-":
        return "bin"
    return f"+{change.added} {MINUS}{change.deleted}"


def leaf_label(change: Change) -> str:
    path = PurePosixPath(change.path)
    if change.old is not None:
        old = PurePosixPath(change.old)
        shown = old.name if old.parent == path.parent else change.old
        return f"{shown} → {path.name}  {stat(change)}"
    return f"{path.name}  {stat(change)}"


def render_tree(items: list[Change]) -> list[str]:
    root: dict[str, object] = {}
    for change in items:
        parts = PurePosixPath(change.path).parts
        node = root
        for part in parts[:-1]:
            node = node.setdefault(part + "/", {})  # type: ignore[assignment]
        node[parts[-1]] = change
    lines = ["."]

    def walk(node: dict[str, object], prefix: str) -> None:
        keys = sorted(node, key=lambda k: k.rstrip("/"))
        for index, key in enumerate(keys):
            last = index == len(keys) - 1
            value = node[key]
            label = leaf_label(value) if isinstance(value, Change) else key
            lines.append(prefix + ("└── " if last else "├── ") + label)
            if isinstance(value, dict):
                walk(value, prefix + ("    " if last else "│   "))

    walk(root, "")
    return lines


def is_alembic(path: str) -> bool:
    pure = PurePosixPath(path)
    folders = pure.parts[:-1]
    return (pure.suffix == ".py" and pure.name != "__init__.py" and folders[-1:] == ("versions",)
            and bool({"alembic", "migrations"} & set(folders)))


def is_migration(path: str) -> bool:
    pure = PurePosixPath(path)
    return is_alembic(path) or (pure.suffix == ".sql" and "migrations" in pure.parts[:-1])


def statements(text: str) -> list[str]:
    out: list[str] = []
    buf: list[str] = []
    i, n = 0, len(text)
    while i < n:
        ch = text[i]
        if ch == "-" and text.startswith("--", i):
            end = text.find("\n", i)
            i = n if end < 0 else end
            continue
        if ch == "'":
            end = text.find("'", i + 1)
            end = n - 1 if end < 0 else end
            buf.append(text[i:end + 1])
            i = end + 1
            continue
        if ch == "$":
            tag = re.match(r"\$[A-Za-z_]*\$", text[i:])
            if tag:
                close = text.find(tag.group(0), i + len(tag.group(0)))
                end = n if close < 0 else close + len(tag.group(0))
                buf.append(text[i:end])
                i = end
                continue
        if ch == ";":
            out.append("".join(buf))
            buf = []
        else:
            buf.append(ch)
        i += 1
    out.append("".join(buf))
    cleaned = [" ".join(s.split()) for s in out]
    return [s for s in cleaned if s and s.upper() not in IGNORED]


DOWN_RE = re.compile(r"--\s*(?:down|\+goose\s+down|migrate:down(?:\s.*)?)", re.I)
ROLLBACK_RE = re.compile(r"--\s*rollback\b.*", re.I)
SQL_NAME = r'[\w."`]+(?:-[\w."`]+)*'
SQL_STATEMENT_RE = re.compile(
    rf"""(?:
      (?:DROP|ALTER|CREATE)\s+
        (?:(?:OR\s+REPLACE|UNIQUE|MATERIALIZED|TEMP|TEMPORARY|UNLOGGED|GLOBAL|LOCAL|FOREIGN|EVENT|CONSTRAINT|DEFAULT)\s+)*
        (?:TABLE|INDEX|VIEW|POLICY|FUNCTION|PROCEDURE|TRIGGER|TYPE|SCHEMA|EXTENSION|SEQUENCE|DOMAIN|ROLE|USER
          |DATABASE|PUBLICATION|SUBSCRIPTION|AGGREGATE|CAST|COLLATION|OPERATOR|SERVER|LANGUAGE|RULE|STATISTICS
          |GROUP|PRIVILEGES|ROUTINE)\b
    | DELETE\s+FROM\b
    | INSERT\s+INTO\b
    | UPDATE\s+(?:ONLY\s+)?{SQL_NAME}(?:\s+(?:AS\s+)?\w+)?\s+SET\b
    | COMMENT\s+ON\b
    | GRANT\b.+\bTO\b
    | REVOKE\b.+\bFROM\b
    | TRUNCATE\s+(?:TABLE\s+)?(?:ONLY\s+)?{SQL_NAME}(?:\s*,\s*{SQL_NAME})*
        (?:\s+(?:RESTART|CONTINUE)\s+IDENTITY)?(?:\s+(?:CASCADE|RESTRICT))?\s*;
    | SELECT\b.*(?:{SQL_NAME}\(|\bFROM\b)
    | DO\s+(?:LANGUAGE\s+\w+\s+)?\$\w*\$
    | CALL\s+{SQL_NAME}\s*\(
    )""", re.I | re.X)
TRANSACTION_RE = re.compile(r"(?:BEGIN|COMMIT)(?:\s+TRANSACTION)?\s*;", re.I)


def split_up_down(text: str) -> tuple[str, str | None]:
    lines = text.split("\n")
    for index, line in enumerate(lines):
        if DOWN_RE.fullmatch(line.strip()):
            return "\n".join(lines[:index]), "\n".join(lines[index + 1:])
    return text, None


def statement_from(body: list[str]) -> str | None:
    """`body` joined up to its first `;`; None when it has none before a transaction line."""
    joined = ""
    for line in body:
        if TRANSACTION_RE.fullmatch(line):
            return None
        joined = f"{joined} {line}".strip()
        if ";" in joined:
            return joined[:joined.index(";") + 1]
    return None


def commented_sql(lines: list[str]) -> bool:
    """The comment lines `lines` opens with hold an SQL statement, closed by its `;`."""
    body: list[str] = []
    for line in lines:
        if not line.strip().startswith("--"):
            break
        body.append(line.strip()[2:].strip())
    return any(SQL_STATEMENT_RE.match(statement_from(body[index:]) or "") for index in range(len(body)))


def has_rollback(text: str) -> bool:
    """A live DOWN section, or a rollback written in comments under its header or the down marker."""
    _, down = split_up_down(text)
    if down is not None and (statements(down) or commented_sql(down.lstrip().split("\n"))):
        return True
    lines = text.split("\n")
    return any(ROLLBACK_RE.fullmatch(line.strip()) and commented_sql(lines[index + 1:])
               for index, line in enumerate(lines))


def has_downgrade(source: str) -> bool:
    """An Alembic revision's `downgrade` does something. Parsed, never imported."""
    try:
        module = ast.parse(source)
    except (SyntaxError, ValueError):
        return False
    for node in module.body:
        if isinstance(node, ast.FunctionDef) and node.name == "downgrade":
            return not all(does_nothing(stmt) for stmt in node.body)
    return False


def does_nothing(stmt: ast.stmt) -> bool:
    if isinstance(stmt, ast.Return):
        return stmt.value is None or (isinstance(stmt.value, ast.Constant) and stmt.value.value is None)
    if isinstance(stmt, ast.Expr):
        return isinstance(stmt.value, ast.Constant)
    return isinstance(stmt, (ast.Pass, ast.Raise))


def name(raw: str) -> str:
    return raw.replace('"', "")


def top_level_split(body: str) -> list[str]:
    parts, depth, buf = [], 0, []
    for ch in body:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        if ch == "," and depth == 0:
            parts.append("".join(buf).strip())
            buf = []
        else:
            buf.append(ch)
    parts.append("".join(buf).strip())
    return [p for p in parts if p]


REF_RE = re.compile(r"REFERENCES\s+(\S+?)\s*(\([^)]*\))?(?:\s|$)", re.I)


def create_columns(body: str) -> list[str]:
    columns: list[str] = []
    fks: dict[str, str] = {}
    for part in top_level_split(body):
        head = part.split()[0].upper()
        if head in ("CONSTRAINT", "PRIMARY", "UNIQUE", "CHECK", "EXCLUDE", "FOREIGN"):
            fk = re.search(r"FOREIGN\s+KEY\s*\(([^)]*)\)\s*REFERENCES\s+(\S+?)\s*(\([^)]*\))?(?:\s|$)", part, re.I)
            if fk:
                for col in fk.group(1).split(","):
                    fks[name(col.strip())] = name(fk.group(2)) + (fk.group(3) or "").replace(" ", "")
            continue
        col = name(part.split()[0])
        ref = REF_RE.search(part)
        columns.append(f"{col} → {name(ref.group(1))}{(ref.group(2) or '').replace(' ', '')}" if ref else col)
    return [f"{c} → {fks[c]}" if c in fks else c for c in columns]


def alter_actions(rest: str) -> list[str] | None:
    actions = []
    for part in top_level_split(rest):
        match = re.match(r"(ADD|DROP|ALTER)\s+(?:COLUMN\s+)?(?:IF\s+(?:NOT\s+)?EXISTS\s+)?(\S+)", part, re.I)
        if not match or match.group(2).upper() in ("CONSTRAINT", "PRIMARY", "UNIQUE", "CHECK", "FOREIGN"):
            return None
        actions.append(f"{match.group(1).lower()} {name(match.group(2))}")
    return actions


def apply(stmt: str, rows: dict[str, Row], order: list[tuple[str, str]], path: str) -> bool:
    def row(table: str) -> Row:
        key = ("t", name(table))
        if key not in order:
            order.append(key)
            rows[key[1]] = Row()
        found = rows[key[1]]
        if path not in found.files:
            found.files.append(path)
        return found

    def kind(target: Row, value: str) -> None:
        if value not in target.kinds:
            target.kinds.append(value)

    flags = re.I | re.S
    if m := re.match(r"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?(\S+?)\s*\((.*)\)\s*$", stmt, flags):
        target = row(m.group(1))
        kind(target, "create")
        target.details.extend(create_columns(m.group(2)))
        return True
    if m := re.match(r"ALTER\s+TABLE\s+(?:IF\s+EXISTS\s+)?(?:ONLY\s+)?(\S+)\s+ENABLE\s+ROW\s+LEVEL\s+SECURITY$", stmt, flags):
        row(m.group(1)).rls_on = True
        return True
    if m := re.match(r"ALTER\s+TABLE\s+(?:IF\s+EXISTS\s+)?(?:ONLY\s+)?(\S+)\s+(.*)$", stmt, flags):
        actions = alter_actions(m.group(2))
        if actions is None:
            return False
        target = row(m.group(1))
        kind(target, "alter")
        target.details.extend(actions)
        return True
    if m := re.match(r"DROP\s+TABLE\s+(?:IF\s+EXISTS\s+)?(.+?)(?:\s+(?:CASCADE|RESTRICT))?$", stmt, flags):
        for table in m.group(1).split(","):
            kind(row(table.strip()), "drop")
        return True
    if m := re.match(r'CREATE\s+POLICY\s+(?:"[^"]+"|\S+)\s+ON\s+(\S+)', stmt, flags):
        row(m.group(1)).policies += 1
        return True
    if m := re.match(r'DROP\s+POLICY\s+(?:IF\s+EXISTS\s+)?(?:"[^"]+"|\S+)\s+ON\s+(\S+)', stmt, flags):
        row(m.group(1)).dropped += 1
        return True
    return False


def cell(text: str) -> str:
    return text.replace("|", "\\|")


def rls_cell(target: Row) -> str:
    parts = []
    if target.rls_on:
        parts.append("on")
    if target.policies:
        parts.append("1 policy" if target.policies == 1 else f"{target.policies} policies")
    if target.dropped:
        parts.append(f"{target.dropped} dropped")
    return ", ".join(parts) or "—"


def render_database(items: list[Change]) -> list[str]:
    migrations = sorted((c for c in items if is_migration(c.path)), key=lambda c: c.path)
    if not migrations:
        return []
    rows: dict[str, Row] = {}
    others: dict[str, list[str]] = {}
    order: list[tuple[str, str]] = []
    has_down: dict[str, bool] = {}
    for change in migrations:
        if change.status == "D":
            order.append(("d", change.path))
            continue
        text = git("show", f"HEAD:{change.path}")
        if is_alembic(change.path):
            order.append(("o", change.path))
            others[change.path] = ["Alembic revision"]
            has_down[change.path] = has_downgrade(text)
            continue
        up, _ = split_up_down(text)
        has_down[change.path] = has_rollback(text)
        for stmt in statements(up):
            if apply(stmt, rows, order, change.path):
                continue
            words = " ".join(stmt.split()[:2]).upper()
            if ("o", change.path) not in order:
                order.append(("o", change.path))
                others[change.path] = []
            if words not in others[change.path]:
                others[change.path].append(words)
    mark = {True: "✔", False: "✘"}
    lines = ["### Database", "", "| Table | Change | Detail | RLS | Rollback |", "| --- | --- | --- | --- | --- |"]
    for key, value in order:
        if key == "d":
            lines.append(f"| — | other | {cell(value)}: deleted | — | — |")
        elif key == "o":
            detail = f"{value}: {', '.join(others[value])}"
            lines.append(f"| — | other | {cell(detail)} | — | {mark[has_down[value]]} |")
        else:
            target = rows[value]
            change_kind = ", ".join(k for k in target.kinds) or "rls"
            detail = ", ".join(target.details) or "—"
            rollback = mark[all(has_down[f] for f in target.files)]
            lines.append(f"| {cell(value)} | {change_kind} | {cell(detail)} | {rls_cell(target)} | {rollback} |")
    return lines


def render(base: str) -> str:
    items = changes(base)
    if not items:
        return ""
    sections = ["\n".join(["### Changed files", "", "```text", *render_tree(items), "```"])]
    database = render_database(items)
    if database:
        sections.append("\n".join(database))
    return "\n\n".join(sections)


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Print the PR body's changed-files tree and database table.")
    parser.add_argument("--base", required=True, help="the PR's base ref, e.g. origin/main")
    args = parser.parse_args(argv)
    try:
        text = render(args.base)
    except Refused as error:
        print(str(error), file=sys.stderr)
        return 2
    if text:
        print(text)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
