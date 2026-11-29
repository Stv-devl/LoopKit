#!/usr/bin/env python3
"""Interactive Claude supervisor: restarts on a saturated context, Codex on a usage limit."""
from __future__ import annotations

import json
import os
from pathlib import Path
import pty
import re
import select
import signal
import subprocess
import sys
import termios
import time
import tty

PROJECT = Path(__file__).resolve().parent
READY = PROJECT / ".claude" / ".restart-ready"
STOP_AGENTS = PROJECT / ".claude" / ".token-stop-agents"
WARNING = PROJECT / ".claude" / ".token-warning"
DELEGATE = PROJECT / ".claude" / ".token-delegate"
QUOTA_WARNING = PROJECT / ".claude" / ".quota-warning"
# `handoff-codex.md` is the name before 0.2, still read for one version.
HANDOFF_NAMES = ("handoff.md", "handoff-codex.md")
ANSI_RE = re.compile(rb"\x1b\[[0-?]*[ -/]*[@-~]")
# The number and the keyword must be ADJACENT — 15 characters of slack, not the
# 100/50 this used to allow.
#
# What the wide spans cost, measured rather than feared: this repo's own
# CLAUDE.md carries the line "continue in Codex at 97% or when Claude reports an
# usage limit". Twenty-seven characters of unrelated prose sit between the number
# and the word, and the old second alternative swallowed them — so it read the
# subscription as 97% consumed. Since 97 >= 95 also set `quota`, merely
# DISPLAYING that file in the terminal (a cat, a git diff, a grep with context)
# interrupted the session and relayed it to Codex. Proven end to end: the kit's
# constitution killed the supervisor that ships with it, and wrote a fabricated
# handoff.md on the way out. docs/Claude_Workflows.md did the same at 94%.
#
# A real CLI notice keeps the two together: "usage limit: 92%", "92% of your
# weekly quota". Prose does not.
DEFAULT_QUOTA_RE = (
    r"(?i)(?:usage|quota|limit)[^%\r\n]{0,15}?(\d{1,3})\s*%"
    r"|(\d{1,3})\s*%[^\r\n]{0,15}?(?:usage|quota|limit)"
)
REMAINING_RE = re.compile(
    r"(?i)(\d{1,3})\s*%\s*(?:remaining|left|restant)"
)
LIMIT_RE = re.compile(
    rb"(usage limit reached|rate limit exceeded|you.ve hit your limit|"
    rb"limit reached[^\r\n]{0,120}resets|out of tokens)",
    re.IGNORECASE,
)
# The CLI prefixes every API-level failure it surfaces (overload, 5xx, timeout)
# with this exact literal — Claude's own generated text is never prefixed this
# way, so it does not fire on ordinary conversation about errors, error
# handling or error messages. On its own this is INFORMATIONAL ONLY: the CLI
# retries a transient API error internally, so the first sighting does not mean
# Claude gave up — see RETRY_EXHAUSTED_RE below for the actual relay trigger.
API_ERROR_RE = re.compile(rb"API Error:", re.IGNORECASE)
# The CLI counts its own internal retries as "attempt N/M" (or "retry N/M"):
# relaying on the first API error would cut a session that was about to
# recover on attempt 2. The relay waits for the SAME pair the CLI itself
# prints on its last attempt (N == M) — the number and the keyword adjacent,
# same discipline as LIMIT_RE.
RETRY_EXHAUSTED_RE = re.compile(
    rb"(?i)(?:attempt|retry|essai|tentative)[^\r\n]{0,15}?(\d{1,2})\s*(?:/|of)\s*(\d{1,2})"
)


def fallback_artifact() -> str:
    """The artifact to resume: the one `.restart-ready` names, else the newest.

    The newest artifact of any kind decides the feature, and that folder's
    handoff stands for it when there is one. Preferring any handoff anywhere
    would resume a shipped feature whose handoff was left behind.
    """
    if READY.exists():
        value = READY.read_text().strip()
        if value and (PROJECT / value).is_file():
            return value
    roots = [PROJECT / "docs/work", PROJECT / "docs/stories", PROJECT / "docs/specs", PROJECT / "docs/prd"]
    files = [
        path for root in roots if root.is_dir()
        for path in root.rglob("*.md")
    ]
    if not files:
        raise RuntimeError("aucun artefact de workflow trouvé")
    newest = max(files, key=lambda path: path.stat().st_mtime)
    sibling = next((newest.parent / name for name in HANDOFF_NAMES if (newest.parent / name).is_file()), None)
    return str((sibling or newest).relative_to(PROJECT))


def quota_percentage(output: bytes) -> int | None:
    """Extract a quota percentage from a short CLI system warning."""
    text = ANSI_RE.sub(b"", output).decode("utf-8", errors="ignore")
    remaining = list(REMAINING_RE.finditer(text))
    if remaining:
        return 100 - int(remaining[-1].group(1))
    configured = os.environ.get("CLAUDE_WORKFLOW_QUOTA_WARNING_REGEX", DEFAULT_QUOTA_RE)
    try:
        matches = list(re.finditer(configured, text))
    except re.error:
        return None
    if not matches:
        return None
    groups = [value for value in matches[-1].groups() if value is not None]
    if not groups:
        return None
    value = int(groups[0])
    return value if 0 <= value <= 100 else None


MAX_RESTARTS = 2
FRONTMATTER_RE = re.compile(r"\A---\n((?:(?!---\n).*\n)*?)---\n")


def infer_phase(work: Path) -> str:
    """The phase a work folder stands in, from the artifacts it already has."""
    # plan.md alone does not say the plan gate was passed: resume at the gate,
    # which re-asks if the test plan was never approved.
    for name, phase in (("plan.md", "plan"), ("design.md", "plan"), ("research.md", "interface")):
        if (work / name).is_file():
            return phase
    return "research"


def read_frontmatter(text: str) -> dict[str, str]:
    block = FRONTMATTER_RE.match(text)
    fields: dict[str, str] = {}
    for line in (block.group(1).splitlines() if block else []):
        key, sep, value = line.partition(":")
        if sep:
            fields[key.strip()] = value.split("#", 1)[0].strip()
    return fields


def update_frontmatter(path: Path, updates: dict[str, str]) -> None:
    """Set fields in a handoff's frontmatter, adding the block if it has none."""
    text = path.read_text()
    block = FRONTMATTER_RE.match(text)
    lines = block.group(1).splitlines() if block else []
    times = path.stat()
    body = text[block.end():] if block else text
    for key, value in updates.items():
        found = [n for n, line in enumerate(lines) if line.split(":", 1)[0].strip() == key]
        if found:
            lines[found[0]] = f"{key}: {value}"
        else:
            lines.append(f"{key}: {value}")
    path.write_text("---\n" + "\n".join(lines) + "\n---\n" + body)
    # The age is the author's, not this rewrite's: codex-handoff.sh refuses a
    # handoff older than its plan or the last commit (E17).
    os.utime(path, ns=(times.st_atime_ns, times.st_mtime_ns))


def handoff_for(artifact: str) -> Path | None:
    source = PROJECT / artifact
    if source.relative_to(PROJECT).parts[:2] != ("docs", "work"):
        return None
    if source.name in HANDOFF_NAMES:
        return source
    return source.parent / "handoff.md"


def write_handoff_checkpoint(title: str, progress_line: str) -> Path | None:
    """Create the work folder's handoff, or refresh the fields of an existing one."""
    try:
        artifact = fallback_artifact()
    except RuntimeError:
        return None
    handoff = handoff_for(artifact)
    if handoff is None:
        return None
    if not handoff.exists():
        handoff.write_text(
            f"# Handoff: {title}\n"
            "Token profile: economy\n"
            f"Entry: {artifact}\n\n"
            "## In progress\n"
            f"- {progress_line}\n\n"
            "## Remaining\n"
            "1. Infer the next concrete action from artifacts, story status, and git status.\n\n"
            "## Verification\n"
            "- Treat unrecorded gates as NOT RUN.\n"
        )
    fields = read_frontmatter(handoff.read_text())
    updates = {"restarts": fields.get("restarts", "0"), "codex_safe": fields.get("codex_safe", "no")}
    if not fields.get("phase"):
        updates["phase"] = infer_phase(handoff.parent)
    update_frontmatter(handoff, {**{k: v for k, v in fields.items() if k not in updates}, **updates})
    return handoff


def ensure_quota_checkpoint(percent: int) -> None:
    QUOTA_WARNING.write_text(f"{percent}\n")
    write_handoff_checkpoint(
        "Claude subscription checkpoint",
        f"Claude CLI reported approximately {percent}% subscription usage.",
    )


def ensure_error_checkpoint() -> None:
    write_handoff_checkpoint(
        "Claude API error checkpoint",
        "Claude CLI reported an API error mid-session (see its transcript for the exact message).",
    )


def run_claude(arguments: list[str]) -> tuple[int, bool, bool, bool]:
    claude_bin = os.environ.get("CLAUDE_WORKFLOW_CLAUDE_BIN", "claude")
    READY.unlink(missing_ok=True)
    STOP_AGENTS.unlink(missing_ok=True)
    WARNING.unlink(missing_ok=True)
    DELEGATE.unlink(missing_ok=True)
    QUOTA_WARNING.unlink(missing_ok=True)

    pid, master = pty.fork()
    if pid == 0:
        env = os.environ.copy()
        env["CLAUDE_PROJECT_DIR"] = str(PROJECT)
        os.execvpe(claude_bin, [claude_bin, *arguments], env)

    old_settings = None
    if sys.stdin.isatty():
        old_settings = termios.tcgetattr(sys.stdin)
        tty.setraw(sys.stdin.fileno())

    tail = b""
    threshold = False
    quota = False
    error = False
    api_error_announced = False
    quota_percent: int | None = None
    quota_announced = False
    interrupt_at: float | None = None
    status = 1
    try:
        while True:
            readable, _, _ = select.select([master, sys.stdin], [], [], 0.2)
            if master in readable:
                try:
                    chunk = os.read(master, 8192)
                except OSError:
                    chunk = b""
                if not chunk:
                    _, wait_status = os.waitpid(pid, 0)
                    status = os.waitstatus_to_exitcode(wait_status)
                    break
                os.write(sys.stdout.fileno(), chunk)
                tail = (tail + chunk)[-32768:]
                # THE TEXT-BASED RELAY TRIGGERS ARE ONLY THE UNAMBIGUOUS ONES.
                # Interrupting the session is destructive and cannot be undone
                # from here, so each is spelled out by the CLI itself ("usage
                # limit reached", "rate limit exceeded", its own last-attempt
                # counter) or it does not happen. A PARSED PERCENTAGE NEVER
                # RELAYS: it is inferred from free text scrolling past, and
                # free text includes whatever Claude printed - this repo's own
                # documentation among it. Likewise a single "API Error:" is
                # informational only — the CLI retries transient failures on
                # its own, so relaying on the first sighting would cut a
                # session that was about to recover.
                #
                # This is also what install.sh has always promised: a usage limit
                # DETECTED IN THE OUTPUT triggers the relay. A percentage is not
                # a limit being reached, it is an estimate about one.
                if LIMIT_RE.search(tail):
                    quota = True
                if not api_error_announced and API_ERROR_RE.search(tail):
                    api_error_announced = True
                    print(
                        "\n[workflow] Erreur API Claude détectée : le CLI "
                        "retente en interne, relais différé jusqu'à "
                        "épuisement de ses tentatives.\n",
                        flush=True,
                    )
                if not error:
                    retry_match = RETRY_EXHAUSTED_RE.search(tail)
                    if retry_match and int(retry_match.group(1)) >= int(retry_match.group(2)):
                        error = True
                        ensure_error_checkpoint()
                        print(
                            "\n[workflow] Tentatives Claude épuisées "
                            f"({retry_match.group(1).decode()}/"
                            f"{retry_match.group(2).decode()}) : relais Codex "
                            "déclenché.\n",
                            flush=True,
                        )
                detected = quota_percentage(tail)
                if detected is not None and (quota_percent is None or detected > quota_percent):
                    quota_percent = detected
                    # >= 90 arms a checkpoint: one file on disk, one line on
                    # screen. Both are cheap and both are reversible, which is
                    # why this side may keep a heuristic and the relay may not.
                    if detected >= 90:
                        ensure_quota_checkpoint(detected)
                        if not quota_announced:
                            print(
                                f"\n[workflow] Quota Claude ~{detected}% : checkpoint armé, "
                                "Claude continue. Le relais Codex n'est déclenché que par un "
                                "message explicite de limite atteinte.\n",
                                flush=True,
                            )
                            quota_announced = True
            if sys.stdin in readable:
                data = os.read(sys.stdin.fileno(), 1024)
                if data:
                    os.write(master, data)

            if READY.exists():
                threshold = True
            if (threshold or quota or error) and interrupt_at is None:
                interrupt_at = time.monotonic()
                os.write(master, b"\x03")
                os.write(master, b"/exit\r")
            elif interrupt_at is not None and time.monotonic() - interrupt_at > 8:
                try:
                    os.kill(pid, signal.SIGTERM)
                except ProcessLookupError:
                    pass

            finished, wait_status = os.waitpid(pid, os.WNOHANG)
            if finished:
                status = os.waitstatus_to_exitcode(wait_status)
                break
    finally:
        if old_settings is not None:
            termios.tcsetattr(sys.stdin, termios.TCSADRAIN, old_settings)
        os.close(master)
    return status, threshold, quota, error


def run_codex(artifact: str) -> int:
    if Path(artifact).name not in HANDOFF_NAMES:
        print(
            f"\n[workflow] Pas de handoff pour {artifact} : Codex ne reçoit qu'une étape "
            "déclarée sûre hors réseau. Reprends avec Claude.\n",
            file=sys.stderr,
        )
        return 1
    launcher = PROJECT / "codex-handoff.sh"
    print(f"\n[workflow] Relais vers Codex depuis {artifact}\n", flush=True)
    return subprocess.call([str(launcher), artifact], cwd=PROJECT)


def session_arguments(arguments: list[str]) -> list[str]:
    """Pin the session to Opus at medium effort, high under `--critical`.

    Nothing else sets the main session's model or effort, and it carries most of
    the spend. A `--model` or `--effort` the caller passed wins; `--critical` is
    this launcher's flag and is not forwarded.
    """
    critical = "--critical" in arguments
    rest = [a for a in arguments if a != "--critical"]
    given = {a.split("=", 1)[0] for a in rest}
    pinned: list[str] = []
    if "--model" not in given:
        pinned += ["--model", "opus"]
    if "--effort" not in given:
        pinned += ["--effort", "high" if critical else "medium"]
    return [*pinned, *rest]


# Carried into a restart: what shapes the session's environment. A prompt,
# `-c`/`--resume` and anything unknown are not: the restart is a fresh session
# whose only input is the handoff.
RESTART_VALUE_FLAGS = ("--model", "--effort", "--add-dir", "--mcp-config", "--settings",
                       "--permission-mode", "--allowedTools", "--disallowedTools")
RESTART_SWITCHES = ("--dangerously-skip-permissions", "--verbose")


def restart_arguments(arguments: list[str], handoff: Path) -> list[str]:
    """The saturated session's environment, resumed on its handoff."""
    kept: list[str] = []
    index = 0
    while index < len(arguments):
        argument = arguments[index]
        name = argument.split("=", 1)[0]
        if argument in RESTART_SWITCHES or (name in RESTART_VALUE_FLAGS and "=" in argument):
            kept.append(argument)
        elif name in RESTART_VALUE_FLAGS and index + 1 < len(arguments):
            kept += [argument, arguments[index + 1]]
            index += 1
        index += 1
    return [*kept, f"/loop:orchestrate {handoff.relative_to(PROJECT)}"]


def restart_after_saturation() -> Path | None:
    """Count one restart on the handoff, or None once the feature used its two."""
    handoff = write_handoff_checkpoint(
        "automatic context checkpoint",
        "The context window reached its threshold; resume from this handoff.",
    )
    if handoff is None:
        print("\n[workflow] Contexte saturé hors de docs/work : pas de reprise automatique.\n",
              file=sys.stderr)
        return None
    recorded = read_frontmatter(handoff.read_text()).get("restarts", "0") or "0"
    restarts = int(recorded) if recorded.isdigit() else MAX_RESTARTS
    if restarts >= MAX_RESTARTS:
        print(
            f"\n[workflow] {handoff.relative_to(PROJECT)} : {restarts} reprises déjà, "
            "phase trop grosse, à redécouper dans le plan.\n",
            file=sys.stderr,
        )
        return None
    update_frontmatter(handoff, {"restarts": str(restarts + 1)})
    return handoff


LOOP_RECORD = PROJECT / ".claude" / ".loop-record.json"
BLOCKED_EXIT = 2


def blocked_record() -> str | None:
    """The `blocked_at` of this tree's loop record when an auto pass ended in a blocked stop, else None.
    Read straight from the file (no git, no loop-record.py): absent, unreadable or invalid → None."""
    try:
        record = json.loads(LOOP_RECORD.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    if not isinstance(record, dict) or record.get("version") != 1 or record.get("blocked") is not True:
        return None
    at = record.get("blocked_at")
    return at if isinstance(at, str) else "unknown time"


SLUG_RE = re.compile(r"^[a-z0-9][a-z0-9.-]*$")


def blocked_handoff() -> Path | None:
    """The handoff of the blocked record's own pass, or None: no safe slug, or no handoff file.
    The slug is the record's string `slug`, restricted to a plain folder name."""
    try:
        record = json.loads(LOOP_RECORD.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    slug = record.get("slug") if isinstance(record, dict) else None
    if not isinstance(slug, str) or not SLUG_RE.fullmatch(slug):
        return None
    return next((PROJECT / "docs" / "work" / slug / name
                 for name in HANDOFF_NAMES if (PROJECT / "docs" / "work" / slug / name).is_file()), None)


def refuse_if_blocked() -> bool:
    """Prints the refusal and returns True when the loop record is blocked: no session may start on it.
    Used once a session already ran: the next `./workflow.sh` opens the one that asks `Release`."""
    at = blocked_record()
    if at is None:
        return False
    print(
        f"\n[workflow] loop record blocked ({at}): an auto pass ended in a blocked stop. "
        "Run ./workflow.sh again: the new session asks you one yes/no (Release).\n",
        file=sys.stderr,
    )
    return True


def open_release_session(at: str, arguments: list[str]) -> int:
    """First launch on a blocked record: one session on its handoff, which asks `Release`; no restart, no relay."""
    handoff = blocked_handoff()
    if handoff is None:
        print(
            f"\n[workflow] loop record blocked ({at}): an auto pass ended in a blocked stop. "
            "No handoff to open, so no session can ask you one yes/no (Release): lift it yourself with python3 .claude/hooks/loop-record.py --release.\n",
            file=sys.stderr,
        )
        return BLOCKED_EXIT
    relative = handoff.relative_to(PROJECT)
    print(
        f"\n[workflow] loop record blocked ({at}): the session opens on {relative} "
        "and asks you one yes/no (Release).\n",
        file=sys.stderr,
    )
    return run_claude(restart_arguments(arguments, handoff))[0]


def main() -> int:
    at = blocked_record()
    if at is not None:
        return open_release_session(at, session_arguments(sys.argv[1:]))
    arguments = session_arguments(sys.argv[1:])
    status, threshold, quota, error = run_claude(arguments)
    while threshold and not (quota or error):
        if refuse_if_blocked():
            return BLOCKED_EXIT
        handoff = restart_after_saturation()
        if handoff is None:
            return status or 1
        print(f"\n[workflow] Contexte saturé : nouvelle session Claude sur {handoff.relative_to(PROJECT)}\n",
              flush=True)
        arguments = restart_arguments(arguments, handoff)
        status, threshold, quota, error = run_claude(arguments)
    if quota or error:
        if refuse_if_blocked():
            return BLOCKED_EXIT
        try:
            artifact = fallback_artifact()
        except RuntimeError as exc:
            print(f"\n[workflow] {exc}", file=sys.stderr)
            return status or 1
        return run_codex(artifact)
    return status


if __name__ == "__main__":
    raise SystemExit(main())
