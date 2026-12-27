#!/usr/bin/env python3
"""Stop hook: accepts or refuses the restart the loop asks for at a phase boundary.

The loop writes `phase_restart: requested` in its handoff and ends the turn. An
accepted request goes to `.claude/.token-restart-request`, which workflow.py
reads; it ends the session once nothing is running. A refused one is set to
`refused` and blocks the stop, so the session continues with the next phase and
is never stranded. A saturated session (`.restart-ready`) takes the same path.
A Stop that writes no request removes an earlier one: it no longer holds. While
a request exists, a Stop from another session does nothing. On a blocked loop
record a request is refused without blocking the stop.
"""
from __future__ import annotations

import json
import os
from pathlib import Path
import re
import sys
import time

FRONTMATTER_RE = re.compile(r"\A---\n((?:(?!---\n).*\n)*?)---\n")
REQUEST_LINE_RE = re.compile(r"^phase_restart[ \t]*:.*$", re.M)
RESTART_PHASES = ("interface", "plan", "execute", "review", "ship")
ENDED = ("completed", "failed", "killed", "stopped")


def frontmatter(path: Path) -> dict[str, str]:
    """A handoff's frontmatter fields, comments dropped; empty when unreadable."""
    try:
        block = FRONTMATTER_RE.match(path.read_text(encoding="utf-8", errors="replace"))
    except OSError:
        return {}
    fields: dict[str, str] = {}
    for line in (block.group(1).splitlines() if block else []):
        key, sep, value = line.partition(":")
        if sep:
            fields[key.strip()] = value.split("#", 1)[0].strip()
    return fields


def mark_refused(path: Path) -> None:
    """Set the request to `refused`, keeping the file's date: its age is the author's."""
    times = path.stat()
    text = path.read_text(encoding="utf-8", errors="surrogateescape")
    block = FRONTMATTER_RE.match(text)
    end = block.end() if block else 0
    head = REQUEST_LINE_RE.sub("phase_restart: refused", text[:end])
    path.write_text(head + text[end:], encoding="utf-8", errors="surrogateescape")
    os.utime(path, ns=(times.st_atime_ns, times.st_mtime_ns))


def read_json(path: Path) -> dict[str, object]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return value if isinstance(value, dict) else {}


def context_refusal(project: Path, session: object) -> str | None:
    """Why the recorded context size does not allow a restart, or None."""
    try:
        text = (project / ".claude" / ".token-context").read_text(encoding="utf-8", errors="replace")
    except OSError:
        return "context size unknown"
    fields = dict(line.split(": ", 1) for line in text.splitlines() if ": " in line)
    if not isinstance(session, str) or fields.get("session") != session:
        return "context size unknown for this session"
    if fields.get("restart") != "yes":
        return f"context below the threshold ({fields.get('tokens', '?')} tokens)"
    return None


def refusal(project: Path, requesting: list[Path], payload: dict[str, object]) -> str | None:
    """The first reason to refuse the request, or None when it is accepted."""
    if os.environ.get("CLAUDE_WORKFLOW_SUPERVISED") != "1":
        return "the session does not run under ./workflow.sh"
    cwd = payload.get("cwd")
    if isinstance(cwd, str) and Path(cwd).resolve().is_relative_to(project / ".claude" / "worktrees"):
        return "the session entered a worktree"
    if len(requesting) > 1:
        return "several handoffs request it: " + ", ".join(str(path.relative_to(project)) for path in requesting)
    handoff = requesting[0]
    fields = frontmatter(handoff)
    phase = fields.get("phase", "")
    if phase not in RESTART_PHASES:
        return f"no restart into phase `{phase}`"
    if phase == fields.get("phase_restarted"):
        return f"phase `{phase}` was already restarted once"
    for name in ("research.md", "design.md", "plan.md"):
        artifact = handoff.parent / name
        if artifact.is_file() and artifact.stat().st_mtime_ns > handoff.stat().st_mtime_ns:
            return f"the handoff is older than {name}"
    return context_refusal(project, payload.get("session_id"))


def running_tasks(payload: dict[str, object]) -> int | None:
    """Tasks not in a known end state; None when the payload does not list them."""
    tasks = payload.get("background_tasks")
    if not isinstance(tasks, list):
        return None
    return sum(1 for task in tasks if not (isinstance(task, dict) and task.get("status") in ENDED))


def write_request(path: Path, kind: str, handoff: str | None, phase: str | None,
                  payload: dict[str, object]) -> None:
    """Write the request in one move: the supervisor polls this file."""
    since = read_json(path).get("since")
    if not isinstance(since, (int, float)) or isinstance(since, bool):
        since = int(time.time())
    request = {"kind": kind, "handoff": handoff, "phase": phase, "running": running_tasks(payload),
               "since": since, "session": payload.get("session_id")}
    draft = path.with_name(path.name + ".tmp")
    draft.write_text(json.dumps(request) + "\n", encoding="utf-8")
    os.replace(draft, path)


def main() -> int:
    try:
        payload = json.load(sys.stdin)
    except (OSError, ValueError):
        return 0
    if not isinstance(payload, dict):
        return 0
    project = Path(os.environ.get("CLAUDE_PROJECT_DIR") or payload.get("cwd") or os.getcwd()).resolve()
    request = project / ".claude" / ".token-restart-request"
    held = read_json(request)
    if "session" in held and held["session"] != payload.get("session_id"):
        return 0
    requesting = [path for path in sorted(project.glob("docs/work/*/handoff.md"))
                  if frontmatter(path).get("phase_restart") == "requested"]
    if requesting:
        record = read_json(project / ".claude" / ".loop-record.json")
        blocked = record.get("version") == 1 and record.get("blocked") is True
        reason = None if blocked else refusal(project, requesting, payload)
        if not blocked and reason is None:
            handoff = requesting[0]
            write_request(request, "phase", str(handoff.relative_to(project)),
                          frontmatter(handoff).get("phase"), payload)
            return 0
        for path in requesting:
            mark_refused(path)
        if reason is not None:
            request.unlink(missing_ok=True)
            print(json.dumps({
                "decision": "block",
                "reason": f"phase restart refused: {reason}. Continue with the next phase in this session.",
            }))
            return 0
    supervised = os.environ.get("CLAUDE_WORKFLOW_SUPERVISED") == "1"
    if supervised and (project / ".claude" / ".restart-ready").exists():
        write_request(request, "saturation", None, None, payload)
        return 0
    request.unlink(missing_ok=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
