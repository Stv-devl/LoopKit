#!/usr/bin/env python3
# cwk-guard-api: 1
"""Run a full test set in the background at review, reuse its green result at ship.

  kit-fullset.py fingerprint            one sha256 line for the tree (index + worktree)
  kit-fullset.py run -- <cmd> [args]    run the command, record its result and fingerprints
  kit-fullset.py gate -- <cmd> [args]   reuse a green, fingerprint-equal record, else run

`run --base <rev> --surface <path>... -- <cmd>` starts nothing and writes no record when no file changed
since <rev> (untracked included) is under a surface; a base it cannot read starts the command.

The record lives in <root>/.claude/.fullset-record.json (gitignored), replaced atomically
under an flock on <root>/.claude/.fullset-record.lock. Plan: docs/work/test-speed/plan.md.
"""

from __future__ import annotations

import fcntl
import hashlib
import json
import os
import re
import signal
import subprocess
import sys
import tempfile
import time
import uuid
from contextlib import contextmanager
from datetime import datetime, timezone
from typing import Iterator

RECORD = ".claude/.fullset-record.json"
LOCK = ".claude/.fullset-record.lock"
RECORD_PREFIX = ".claude/.fullset-record."
EXCLUDED_PREFIXES = ("docs/work/", RECORD_PREFIX)
STOP_GRACE = 20.0
KILL_GRACE = 5.0
HEX64 = re.compile(r"^[0-9a-f]{64}$")
USAGE = ("usage: kit-fullset.py fingerprint | run [--base <rev> --surface <path>...] -- <cmd> [args...]"
         " | gate -- <cmd> [args...]")


class UsageError(Exception):
    pass


def usage(message: str | None = None) -> int:
    if message:
        print(f"kit-fullset: {message}", file=sys.stderr)
    print(USAGE, file=sys.stderr)
    return 2


def git_env(index_file: str | None = None) -> dict[str, str]:
    env = {k: v for k, v in os.environ.items() if k != "GIT_INDEX_FILE"}
    if index_file is not None:
        env["GIT_INDEX_FILE"] = index_file
    return env


def git(root: str, *args: str, env: dict[str, str] | None = None) -> bytes:
    done = subprocess.run(
        ["git", *args], cwd=root, env=env if env is not None else git_env(),
        capture_output=True, check=False,
    )
    if done.returncode != 0:
        raise RuntimeError(f"git {' '.join(args)} failed: {done.stderr.decode(errors='replace').strip()}")
    return done.stdout


def find_root() -> str | None:
    done = subprocess.run(
        ["git", "rev-parse", "--show-toplevel"], env=git_env(), capture_output=True, check=False,
    )
    if done.returncode != 0:
        return None
    root = done.stdout.decode().strip()
    return root or None


def kept_entries(listing: bytes) -> bytes:
    kept = []
    for entry in listing.split(b"\0"):
        if not entry:
            continue
        _, _, path = entry.partition(b"\t")
        name = path.decode("utf-8", "surrogateescape")
        if name.startswith(EXCLUDED_PREFIXES):
            continue
        kept.append(entry)
    return b"\0".join(kept)


def fingerprint(root: str) -> str:
    """sha256 of the real index listing and of a fresh worktree snapshot, minus docs/work/ and the record."""
    index_part = kept_entries(git(root, "ls-files", "--stage", "-z"))
    has_head = subprocess.run(
        ["git", "rev-parse", "--verify", "-q", "HEAD"], cwd=root, env=git_env(),
        capture_output=True, check=False,
    ).returncode == 0
    with tempfile.TemporaryDirectory(prefix="kit-fullset-") as scratch:
        env = git_env(os.path.join(scratch, "index"))
        git(root, "read-tree", *(["HEAD"] if has_head else ["--empty"]), env=env)
        git(root, "add", "-A", "--", ".", ":(exclude)docs/work",
            f":(exclude,glob){RECORD_PREFIX}*", env=env)
        worktree_part = kept_entries(git(root, "ls-files", "--stage", "-z", env=env))
    digest = hashlib.sha256()
    digest.update(b"index:\0" + index_part + b"\0worktree:\0" + worktree_part)
    return digest.hexdigest()


@contextmanager
def locked(root: str) -> Iterator[None]:
    path = os.path.join(root, LOCK)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd = os.open(path, os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW, 0o600)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        os.close(fd)


def write_record(root: str, record: dict[str, object]) -> None:
    target = os.path.join(root, RECORD)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(target), prefix=".fullset-record.", suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(record, handle, indent=1)
            handle.write("\n")
        os.replace(tmp, target)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def is_int(value: object) -> bool:
    return isinstance(value, int) and not isinstance(value, bool)


def is_hex64(value: object) -> bool:
    return isinstance(value, str) and HEX64.match(value) is not None


def complete(record: dict[str, object]) -> bool:
    """True when the record has version 1 and every field its state needs, typed."""
    if not is_int(record.get("version")) or record.get("version") != 1:
        return False
    cmd = record.get("cmd")
    if not (isinstance(cmd, list) and cmd and all(isinstance(part, str) for part in cmd)):
        return False
    if not (isinstance(record.get("run_id"), str) and is_int(record.get("pid"))
            and is_int(record.get("pid_start")) and is_hex64(record.get("start"))
            and isinstance(record.get("started"), str)):
        return False
    state = record.get("state")
    if state == "running":
        return True
    if state == "stopped":
        return is_int(record.get("exit"))
    if state == "done":
        return (is_int(record.get("exit")) and is_hex64(record.get("end"))
                and isinstance(record.get("ended"), str))
    return False


def read_record(root: str) -> tuple[str | None, dict[str, object] | None]:
    """(problem, record): problem is 'no record', 'unreadable record', 'partial record' or None."""
    path = os.path.join(root, RECORD)
    try:
        with open(path, encoding="utf-8") as handle:
            text = handle.read()
    except FileNotFoundError:
        return "no record", None
    except OSError:
        return "unreadable record", None
    try:
        record = json.loads(text)
    except ValueError:
        return "unreadable record", None
    if not isinstance(record, dict):
        return "unreadable record", None
    if not complete(record):
        return "partial record", record
    return None, record


def proc_start(pid: int) -> int | None:
    """Start time of pid (field 22 of /proc/<pid>/stat), or None when unreadable."""
    try:
        with open(f"/proc/{pid}/stat", encoding="utf-8", errors="replace") as handle:
            stat = handle.read()
    except OSError:
        return None
    fields = stat.rpartition(")")[2].split()
    try:
        return int(fields[19])
    except (IndexError, ValueError):
        return None


def live_ours(record: dict[str, object] | None) -> int | None:
    """The process-group id of the record's run when it is running, alive and ours, else None."""
    if not record or not complete(record) or record.get("state") != "running":
        return None
    pid, started = record["pid"], record["pid_start"]
    if not (is_int(pid) and is_int(started)) or pid <= 1 or started <= 0:
        return None
    if proc_start(pid) != started:
        return None
    return pid


def group_alive(pgid: int) -> bool:
    try:
        os.killpg(pgid, 0)
    except ProcessLookupError:
        return False
    except PermissionError:
        return True
    return True


def signal_group(pgid: int, signum: int) -> None:
    try:
        os.killpg(pgid, signum)
    except (ProcessLookupError, PermissionError):
        pass


def wait_group_gone(pgid: int, seconds: float) -> bool:
    deadline = time.monotonic() + seconds
    while time.monotonic() < deadline:
        if not group_alive(pgid):
            return True
        time.sleep(0.1)
    return not group_alive(pgid)


def stop_group(pgid: int) -> None:
    """TERM the group, up to STOP_GRACE, then KILL."""
    signal_group(pgid, signal.SIGTERM)
    if not wait_group_gone(pgid, STOP_GRACE):
        signal_group(pgid, signal.SIGKILL)
        wait_group_gone(pgid, KILL_GRACE)


def stop_previous(root: str) -> None:
    with locked(root):
        _, record = read_record(root)
        pgid = live_ours(record)
    if pgid is not None:
        stop_group(pgid)


def now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def execute(root: str, cmd: list[str]) -> int:
    """Run cmd in its own session at root, record it, return its exit code (128+N on a signal)."""
    stop_previous(root)
    start = fingerprint(root)
    run_id = str(uuid.uuid4())
    received: list[int] = []

    def on_signal(signum: int, _frame: object) -> None:
        if not received:
            received.append(signum)

    previous = {s: signal.signal(s, on_signal) for s in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP)}
    try:
        try:
            child = subprocess.Popen(cmd, cwd=root, start_new_session=True)
        except OSError as error:
            print(f"kit-fullset: cannot run {cmd[0]}: {error}", file=sys.stderr)
            return 127
        pid_start = proc_start(child.pid) or 0
        with locked(root):
            write_record(root, {
                "version": 1, "run_id": run_id, "cmd": cmd, "state": "running",
                "pid": child.pid, "pid_start": pid_start, "start": start, "started": now(),
            })
        termed_at: float | None = None
        killed = False
        while True:
            try:
                returncode = child.wait(timeout=0.2)
                break
            except subprocess.TimeoutExpired:
                pass
            if received and termed_at is None:
                signal_group(child.pid, signal.SIGTERM)
                termed_at = time.monotonic()
            elif termed_at is not None and not killed and time.monotonic() - termed_at > STOP_GRACE:
                signal_group(child.pid, signal.SIGKILL)
                killed = True
        if received or returncode < 0:
            if group_alive(child.pid):
                stop_group(child.pid)
        if received:
            exit_code = 128 + received[0]
        elif returncode < 0:
            exit_code = 128 - returncode
        else:
            exit_code = returncode
        stopped = bool(received) or returncode < 0
        end = None if stopped else fingerprint(root)
        with locked(root):
            _, current = read_record(root)
            if current is not None and current.get("run_id") == run_id:
                final: dict[str, object] = {
                    "version": 1, "run_id": run_id, "cmd": cmd, "pid": child.pid,
                    "pid_start": pid_start, "start": start, "started": current.get("started", now()),
                    "exit": exit_code,
                }
                if stopped:
                    final["state"] = "stopped"
                else:
                    final.update({"state": "done", "end": end, "ended": now()})
                write_record(root, final)
        return exit_code
    finally:
        for signum, handler in previous.items():
            signal.signal(signum, handler)


def reuse_reason(root: str, cmd: list[str]) -> tuple[str | None, str]:
    """(reason to run, current fingerprint); reason None means the record is reusable."""
    with locked(root):
        problem, record = read_record(root)
    current = fingerprint(root)
    if problem is not None or record is None:
        return problem or "no record", current
    if record["cmd"] != cmd:
        return "other command", current
    state = record["state"]
    if state == "running":
        return "still running", current
    if state == "stopped":
        return "stopped", current
    if record["exit"] != 0:
        return f"red (exit {record['exit']})", current
    if record["start"] != record["end"]:
        return "tree moved during the run", current
    if record["end"] != current:
        return "fingerprint changed", current
    return None, current


def changed_since(root: str, base: str) -> list[str]:
    """Every path that differs between base and the work tree, both sides of a move, untracked included."""
    sha = git(root, "rev-parse", "--verify", "--end-of-options", f"{base}^{{commit}}").decode().strip()
    tracked = git(root, "diff", "--name-only", "--no-renames", "--no-ext-diff", "-z", sha, "--")
    untracked = git(root, "ls-files", "--others", "--exclude-standard", "-z")
    return [os.fsdecode(raw) for raw in (tracked + untracked).split(b"\0") if raw]


def untouched(root: str, base: str, surfaces: list[str]) -> bool:
    """True only when the diff since base is known and holds no path under a surface."""
    try:
        paths = changed_since(root, base)
    except RuntimeError as error:
        print(f"kit-fullset: base {base} not read, the command starts: {error}", file=sys.stderr)
        return False
    return not any(path == s or path.startswith(s + "/") for path in paths for s in surfaces)


def surface_of(value: str) -> str:
    """A repo-relative folder or file, without its trailing slash."""
    path = value.rstrip("/")
    if not path or value.startswith(("/", "-")) or any(part in ("", ".", "..") for part in path.split("/")):
        raise UsageError(f"--surface needs a path inside the project, got {value!r}")
    return path


def parse_scope(rest: list[str]) -> tuple[str | None, list[str], list[str]]:
    """(base, surfaces, what follows) of `run`'s options; both are given, or neither."""
    base: str | None = None
    surfaces: list[str] = []
    while rest and rest[0] in ("--base", "--surface"):
        if len(rest) < 2 or rest[1] == "--":
            raise UsageError(f"{rest[0]} needs a value")
        if rest[0] == "--surface":
            surfaces.append(surface_of(rest[1]))
        elif base is None:
            base = rest[1]
        else:
            raise UsageError("--base is given twice")
        rest = rest[2:]
    if (base is None) != (not surfaces):
        raise UsageError("--base and --surface go together")
    return base, surfaces, rest


def parse(argv: list[str]) -> tuple[str, list[str]]:
    if not argv:
        raise UsageError("no subcommand")
    sub, rest = argv[0], argv[1:]
    if sub == "fingerprint":
        if rest:
            raise UsageError("fingerprint takes no argument")
        return sub, []
    if sub in ("run", "gate"):
        if not rest or rest[0] != "--":
            raise UsageError(f"{sub} needs -- before the command")
        if len(rest) < 2:
            raise UsageError(f"{sub} needs a command after --")
        return sub, rest[1:]
    raise UsageError(f"unknown subcommand {sub!r}")


def main(argv: list[str]) -> int:
    base: str | None = None
    surfaces: list[str] = []
    try:
        if argv[:1] == ["run"]:
            base, surfaces, rest = parse_scope(argv[1:])
            argv = ["run", *rest]
        sub, cmd = parse(argv)
    except UsageError as error:
        return usage(str(error))
    root = find_root()
    if root is None:
        return usage("not inside a git work tree")
    try:
        if sub == "fingerprint":
            print(fingerprint(root))
            return 0
        if sub == "run":
            if base is not None and untouched(root, base, surfaces):
                print(f"kit-fullset: not started (no change under {', '.join(surfaces)})", flush=True)
                return 0
            return execute(root, cmd)
        reason, current = reuse_reason(root, cmd)
        if reason is None:
            print(f"kit-fullset: reused ({current[:12]})", flush=True)
            return 0
        sys.stdout.flush()
        code = execute(root, cmd)
        print(f"kit-fullset: ran ({reason}) — exit {code}", flush=True)
        return code
    except RuntimeError as error:
        print(f"kit-fullset: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
