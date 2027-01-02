#!/usr/bin/env python3
"""kit-track: fork or close a loop track, or a small ticket, when the project git-ignores the kit.

    python3 .claude/scripts/kit-track.py fork <slug>
    python3 .claude/scripts/kit-track.py fork small-<name> --spec <file>
    python3 .claude/scripts/kit-track.py close <slug> [--merged | --ejected]

A small ticket's spec is written into its worktree and, when git ignores it there, sealed: its
sha256 joins the snapshot. `--ejected` closes an unmerged small ticket that holds its marker.
Run from the main tree's root. Exit 0 done, 2 refused (stderr `kit-track: <reason>`).
A fork refusal creates nothing, or rolls back the worktree and branch it had created; a close
refusal before the copy-back writes nothing, and one during it names the copies that landed.
Guide: .claude/guides/10-worktrees.md.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from collections.abc import Iterable
from pathlib import Path
from typing import NoReturn

SLUG_RE = re.compile(r"[a-z0-9][a-z0-9.-]*")
SMALL_RE = re.compile(r"small-(?P<name>[a-z0-9][a-z0-9-]*)")
BASE_RE = re.compile(r"^Base: (.*)$", re.M)
STORY_RE = re.compile(r"(?P<feature>.+)-(?P<story>[0-9]+\.[0-9]+)")
SNAPSHOT = ".claude/.kit-snapshot"
OVERLAY = ".claude/overlays/guides/10-worktrees.md"
ENV_SLOT = "local-kit-env"
BOARD = "docs/product/backlog.md"

ROOT_FILES = ("CLAUDE.md", "AGENTS.md", "PRODUCT.md", "DESIGN.md", "workflow.py", "workflow.sh", "codex-handoff.sh")
DOC_DIRS = ("docs/stories", "docs/prd", "docs/architecture", "docs/product", "docs/work", "docs/specs",
            "docs/research-cache")
SKIP_DIRS = {"worktrees", "kit-backup", ".tdd-red", "__pycache__", ".ruff_cache"}
SKIP_NAMES = {".tdd-unfrozen", ".loop-record.json", ".loop-record.lock", ".fullset-record.json",
              ".fullset-record.lock",".restart-ready", ".codex-ready",
              ".quota-warning", ".kit-health.jsonl", ".hook-timings.log", "settings.local.json", ".kit-snapshot",
              "project.proposed.json", "project.snapshot.json"}
SKIP_PREFIXES = (".token-", ".eslint-queue", ".loop-record.")
SESSION_DOCS = {"handoff.md", "codex-last-message.txt", "pr-body.md"}
SECRET_RE = re.compile(r"^\.env(\..*)?$|\.pem$|\.key$|^\.?credentials(\.|$)")
HEX_RE = re.compile(r"[0-9a-f]{64}")
STRICT_TOPS = (".claude", *DOC_DIRS)


class Refused(Exception):
    """A precondition or a step failed; the message says what, if anything, was changed."""


class Parser(argparse.ArgumentParser):
    def error(self, message: str) -> NoReturn:
        raise Refused(message)


def git(root: Path, *args: str, stdin: str | None = None) -> subprocess.CompletedProcess[str]:
    return subprocess.run(["git", "-c", "core.quotePath=false", "-C", str(root), *args],
                          capture_output=True, text=True, input=stdin, check=False)


def git_out(root: Path, *args: str) -> str:
    result = git(root, *args)
    if result.returncode != 0:
        raise Refused(f"git {' '.join(args)}: {result.stderr.strip()}")
    return result.stdout.strip()


def main_root() -> Path:
    cwd = Path.cwd().resolve()
    top = git(cwd, "rev-parse", "--show-toplevel")
    if top.returncode != 0:
        raise Refused("not inside a git work tree")
    root = Path(top.stdout.strip()).resolve()
    if root != cwd:
        raise Refused(f"run from the project root ({root}), not {cwd}")
    common = Path(git_out(root, "rev-parse", "--path-format=absolute", "--git-common-dir")).resolve()
    if common != (root / ".git").resolve():
        raise Refused("run from the main tree, not from a worktree")
    return root


def kit_local(root: Path) -> bool:
    ignored = git(root, "check-ignore", "-q", ".claude/hooks/probe").returncode == 0
    tracked = git_out(root, "ls-tree", "-r", "--name-only", "HEAD", "--", ".claude/hooks")
    return ignored and not tracked


def check_slug(slug: str) -> None:
    if not SLUG_RE.fullmatch(slug) or ".." in slug:
        raise Refused(f"invalid slug {slug!r}: lowercase letters, digits, '.' and '-', starting with a letter or digit")


def unsafe_name(rel: str) -> bool:
    name = rel.rsplit("/", 1)[-1]
    return bool(SECRET_RE.search(name)) or name.endswith(".pyc")


def skipped(rel: str) -> bool:
    parts = rel.split("/")
    name = parts[-1]
    if unsafe_name(rel):
        return True
    if parts[0] == ".claude":
        if any(part in SKIP_DIRS for part in parts[1:-1]):
            return True
        return name in SKIP_NAMES or name.startswith(SKIP_PREFIXES)
    if parts[:2] == ["docs", "work"]:
        return name in SESSION_DOCS
    return False


def walk(root: Path, top: str) -> Iterable[tuple[str, bool]]:
    """Every file under `top` as (path, is_symlink); SKIP_DIRS and symlinked dirs are not descended."""
    start = root / top
    if start.is_symlink():
        yield top, True
        return
    if start.is_file():
        yield top, False
        return
    if not start.is_dir():
        return
    for current, dirs, files in os.walk(start):
        here = Path(current)
        kept = sorted(d for d in dirs if d not in SKIP_DIRS)
        for name in kept:
            if (here / name).is_symlink():
                yield (here / name).relative_to(root).as_posix(), True
        dirs[:] = [d for d in kept if not (here / d).is_symlink()]
        for name in sorted(files):
            yield (here / name).relative_to(root).as_posix(), (here / name).is_symlink()


def candidates(root: Path) -> list[tuple[str, bool]]:
    tops = [".claude", *ROOT_FILES, *DOC_DIRS]
    docs = root / "docs"
    if docs.is_dir():
        tops += sorted(f"docs/{p.name}" for p in docs.iterdir() if p.name.startswith("design-system"))
    found: list[tuple[str, bool]] = []
    for top in tops:
        if (top in STRICT_TOPS or top.startswith("docs/design-system")) and (root / top).is_symlink():
            raise Refused(f"symlink in the kit: {top}")
        found += [(rel, link) for rel, link in walk(root, top) if not skipped(rel)]
    return found


def kit_files(root: Path) -> list[str]:
    """The git-ignored kit files to copy; a symlink among them is refused, one filtered out is not."""
    found = candidates(root)
    keep = set(ignored_only(root, [rel for rel, _ in found]))
    for rel, link in found:
        if link and rel in keep:
            raise Refused(f"symlink in the kit: {rel}")
    return [rel for rel, _ in found if rel in keep]


def ignored_only(root: Path, paths: list[str]) -> list[str]:
    if not paths:
        return []
    result = git(root, "check-ignore", "--stdin", "-z", stdin="\0".join(paths) + "\0")
    if result.returncode not in (0, 1):
        raise Refused(f"git check-ignore: {result.stderr.strip()}")
    ignored = {p for p in result.stdout.split("\0") if p}
    return [p for p in paths if p in ignored]


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(65536), b""):
            digest.update(block)
    return digest.hexdigest()


def copy(src: Path, dst: Path) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(src, dst, follow_symlinks=False)
    shutil.copymode(src, dst, follow_symlinks=False)


def env_slot(root: Path) -> str:
    overlay = root / OVERLAY
    if not overlay.is_file():
        return f"{ENV_SLOT}: none declared ({OVERLAY} absent)"
    lines = overlay.read_text(encoding="utf-8").splitlines()
    try:
        start = lines.index(f"## {ENV_SLOT}") + 1
    except ValueError:
        return f"{ENV_SLOT}: none declared (no `## {ENV_SLOT}` in {OVERLAY})"
    body: list[str] = []
    for line in lines[start:]:
        if line.startswith("## "):
            break
        body.append(line)
    text = "\n".join(body).strip("\n")
    if not text.strip() or "FILL:" in text:
        return f"{ENV_SLOT}: none declared (still empty or FILL in {OVERLAY})"
    return f"{ENV_SLOT} (from {OVERLAY}):\n{text}"


def changed_paths(root: Path) -> list[tuple[str, bool]]:
    """Every (path, deleted) `git status` lists, untracked files one by one, a rename under both
    its names, the old one counted as deleted."""
    result = git(root, "status", "--porcelain", "-z", "--untracked-files=all")
    if result.returncode != 0:
        raise Refused(f"git status: {result.stderr.strip()}")
    paths: list[tuple[str, bool]] = []
    entries = iter(result.stdout.split("\0"))
    for entry in entries:
        if not entry:
            continue
        paths.append((entry[3:], "D" in entry[:2]))
        if set(entry[:2]) & {"R", "C"}:
            paths.append((next(entries), "R" in entry[:2]))
    return paths


def story_file(slug: str) -> list[str]:
    story = STORY_RE.fullmatch(slug)
    return [f"docs/stories/{story.group('feature')}/{story.group('story')}.md"] if story else []


def small_spec(slug: str) -> str | None:
    """The spec path of a small ticket's slug, None for a loop slug."""
    small = SMALL_RE.fullmatch(slug)
    return f"docs/specs/small/{small.group('name')}.md" if small else None


def read_spec(source: str, base: str) -> bytes:
    """The draft spec's bytes, refused unless it is a regular file whose `Base:` line is `base`."""
    path = Path(source)
    if path.is_symlink() or not path.is_file():
        raise Refused(f"--spec {source} is not a regular file")
    try:
        data = path.read_bytes()
        found = BASE_RE.search(data.decode("utf-8"))
    except (OSError, UnicodeDecodeError) as error:
        raise Refused(f"cannot read --spec {source}: {error}") from error
    if not found or found.group(1).strip() != base:
        raise Refused(f"the `Base:` line of {source} is not `{base}`, the main tree's branch and HEAD")
    return data


def fork(slug: str, spec: str | None) -> None:
    check_slug(slug)
    spec_rel = small_spec(slug)
    if spec_rel and spec is None:
        raise Refused(f"{slug} is a small ticket's slug: pass its draft spec with --spec <file>")
    if spec is not None and not spec_rel:
        raise Refused(f"--spec is for a small-<name> slug only, not {slug}")
    root = main_root()
    if not kit_local(root):
        raise Refused("not kit-local: .claude/ is versioned here, fork with git worktree add "
                      "(.claude/guides/10-worktrees.md)")
    base = git(root, "symbolic-ref", "--quiet", "--short", "HEAD")
    if base.returncode != 0:
        raise Refused("HEAD is detached: check out the base branch first")
    base_name = base.stdout.strip()
    dirty = changed_paths(root)
    contracts = [] if spec_rel else [f"docs/specs/{slug}.md", *story_file(slug)]
    blocking = [rel for rel, deleted in dirty if deleted or (rel != BOARD and rel not in contracts)]
    if blocking:
        raise Refused(f"the main tree is not clean: {blocking[0]}")
    rel_tree = f".claude/worktrees/{slug}"
    tree = root / rel_tree
    if os.path.lexists(tree):
        raise Refused(f"{rel_tree} already exists")
    if git(root, "rev-parse", "--quiet", "--verify", f"refs/heads/feat/{slug}").returncode == 0:
        raise Refused(f"branch feat/{slug} already exists")
    files = kit_files(root)
    base_sha = git_out(root, "rev-parse", "HEAD")
    spec_data = read_spec(spec, f"{base_name} {base_sha}") if spec is not None else b""
    sealed = bool(spec_rel and ignored_only(root, [spec_rel]))
    added = git(root, "worktree", "add", rel_tree, "-b", f"feat/{slug}", base_name)
    if added.returncode != 0:
        raise Refused(f"git worktree add: {added.stderr.strip()}")
    try:
        hashes: dict[str, str] = {}
        for rel in files:
            copy(root / rel, tree / rel)
            hashes[rel] = sha256(root / rel)
        if spec_rel and sealed:
            hashes[spec_rel] = hashlib.sha256(spec_data).hexdigest()
        snapshot = {"slug": slug, "base": base_name, "base_sha": base_sha, "files": hashes}
        (tree / SNAPSHOT).write_text(json.dumps(snapshot, indent=1, sort_keys=True) + "\n", encoding="utf-8")
        slot = env_slot(root)
        if spec_rel:
            (tree / spec_rel).parent.mkdir(parents=True, exist_ok=True)
            (tree / spec_rel).write_bytes(spec_data)
    except (OSError, ValueError) as error:
        rollback(root, rel_tree, slug, error)
    print(f"forked {rel_tree} on feat/{slug} from {base_name} ({len(files)} kit files copied, git-ignored there)")
    changed = {rel for rel, _ in dirty}
    for rel in contracts:
        if rel in changed and git(root, "cat-file", "-e", f"{base_sha}:{rel}").returncode != 0:
            print(f"not in {base_name}: {rel}; write it in {rel_tree}/ and commit it first, before the track starts")
    if spec_rel and not sealed:
        print(f"not in {base_name}: {spec_rel}; it is written in {rel_tree}/, commit it first, before the ticket starts")
    entry = spec_rel or "<entry>"
    print("next, by hand:")
    print(f"  1. copy your env file(s) (.env*) into {rel_tree}/ yourself: the kit never copies them")
    print(f"  2. install the project's dependencies inside {rel_tree}/")
    print(f"  3. start the track's own session: cd {rel_tree} && ./workflow.sh \"/loop:orchestrate {entry}\"")
    print("     (never EnterWorktree: the session must run the worktree's own kit)")
    print(slot)


def rollback(root: Path, rel_tree: str, slug: str, error: Exception) -> NoReturn:
    """Undo a fork that failed after `git worktree add`: the tree, then the branch, never forced."""
    branch = f"feat/{slug}"
    if git(root, "worktree", "remove", rel_tree).returncode == 0 \
            and git(root, "branch", "-d", branch).returncode == 0:
        raise Refused(f"fork failed after the worktree was created: {error}; rolled back")
    raise Refused(f"fork failed: {error}; rollback incomplete, run: git worktree remove {rel_tree} "
                  f"&& git branch -d {branch}")


def read_manifest(snap: Path) -> dict[str, str]:
    """The `files` map of a `.kit-snapshot`, refused unless it maps paths to sha256 hex digests."""
    try:
        data = json.loads(snap.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise Refused(f"malformed .kit-snapshot: {error}") from error
    if not isinstance(data, dict):
        raise Refused("malformed .kit-snapshot: not a JSON object")
    files = data.get("files")
    if not isinstance(files, dict):
        raise Refused("malformed .kit-snapshot: `files` is not an object")
    for rel, digest in files.items():
        if not isinstance(digest, str) or not HEX_RE.fullmatch(digest):
            raise Refused(f"malformed .kit-snapshot: {rel} does not map to a sha256 digest")
    return files


def small_base(snap: Path) -> str:
    """The base branch a small ticket's snapshot names, its manifest already validated."""
    base = json.loads(snap.read_text(encoding="utf-8")).get("base")
    if not isinstance(base, str) or not base:
        raise Refused("malformed .kit-snapshot: `base` is not a branch name")
    return base


def merged_into(root: Path, branch: str, base: str | None) -> bool:
    """Whether `branch` is an ancestor of the main tree's HEAD or, for a small ticket, of its
    base branch: the main tree may sit on a branch cut before the merge."""
    refs = ["HEAD", *([f"refs/heads/{base}"] if base else [])]
    return any(git(root, "merge-base", "--is-ancestor", branch, ref).returncode == 0 for ref in refs)


def registered(root: Path, tree: Path) -> bool:
    listing = git_out(root, "worktree", "list", "--porcelain")
    return any(Path(line[len("worktree "):]).resolve() == tree.resolve()
               for line in listing.splitlines() if line.startswith("worktree "))


def owned_roots(slug: str) -> list[str]:
    return [f"docs/work/{slug}", *story_file(slug)]


def plan_hash(path: Path, rel: str) -> str:
    """sha256 for the planning phase: an unreadable file is a refusal, before anything is written."""
    try:
        return sha256(path)
    except OSError as error:
        raise Refused(f"cannot read {rel}: {error.strerror or error}; nothing written") from error


def hash_or_none(path: Path, rel: str) -> str | None:
    return plan_hash(path, rel) if path.is_file() and not path.is_symlink() else None


def symlink_in(root: Path, rel: str) -> str | None:
    """The first prefix of `rel` below `root` that is a symlink, or None."""
    parts = rel.split("/")
    for end in range(1, len(parts) + 1):
        prefix = "/".join(parts[:end])
        if (root / prefix).is_symlink():
            return prefix
    return None


class Closing:
    """The copy-back and report plan of one `close`, computed before anything is written."""

    def __init__(self, root: Path, tree: Path, slug: str, manifest: dict[str, str]) -> None:
        self.root, self.tree, self.slug, self.manifest = root, tree, slug, manifest
        self.copies: list[tuple[str, str, str]] = []
        self.reports: list[str] = []

    def place(self, rel: str, track: str) -> None:
        main = hash_or_none(self.root / rel, rel)
        if main == track:
            return
        if (main is None and not os.path.lexists(self.root / rel)) or main == self.manifest.get(rel):
            self.copies.append((rel, rel, f"copied {rel}"))
            return
        side = f"{rel}.from-{self.slug}"
        self.copies.append((rel, side, f"conflict {rel} → {side}"))

    def owned(self, rel: str) -> None:
        track = plan_hash(self.tree / rel, rel)
        if self.manifest.get(rel) != track:
            self.place(rel, track)

    def research(self, rel: str) -> None:
        track = plan_hash(self.tree / rel, rel)
        known = self.manifest.get(rel)
        if known is None:
            self.place(rel, track)
        elif known != track:
            side = f"{rel}.from-{self.slug}"
            self.copies.append((rel, side, f"research-cache modified {rel} → {side}"))

    def snapshot(self, rel: str) -> None:
        if self.manifest.get(rel) != plan_hash(self.tree / rel, rel):
            self.reports.append(f"snapshot change ignored {rel}")

    def drift(self, track_files: list[str]) -> None:
        kit = [rel for rel in self.manifest if rel.startswith(".claude/") or rel in ROOT_FILES]
        for rel in sorted(set(kit) | {f for f in track_files if f.startswith(".claude/") or f in ROOT_FILES}):
            known = self.manifest.get(rel)
            if hash_or_none(self.tree / rel, rel) != known:
                self.reports.append(f"kit drift track-changed {rel}")
            if known is not None and hash_or_none(self.root / rel, rel) != known:
                self.reports.append(f"kit drift main-changed {rel}")


def land(root: Path, tree: Path, src: str, dst: str, line: str, landed: int) -> None:
    """Copy one file back, verify it, then print its report line at once, so a later failure
    leaves every copy that landed already reported. Both failure kinds take the same refusal."""
    before = "earlier copies landed, listed above; rerun close" if landed else "nothing copied yet"
    try:
        copy(tree / src, root / dst)
        verified = sha256(root / dst) == sha256(tree / src)
    except OSError as error:
        raise Refused(f"copy-back of {src} to {dst} failed ({error}); {before}") from error
    if not verified:
        raise Refused(f"copy-back of {src} to {dst} did not verify; {before}")
    print(line, flush=True)


def close(slug: str, merged: bool, ejected: bool) -> None:
    check_slug(slug)
    spec_rel = small_spec(slug)
    if ejected and not spec_rel:
        raise Refused(f"--ejected is for a small-<name> slug only, not {slug}")
    root = main_root()
    rel_tree = f".claude/worktrees/{slug}"
    tree = root / rel_tree
    if not tree.is_dir() or not registered(root, tree):
        raise Refused(f"{rel_tree} is not a registered worktree")
    snap = tree / SNAPSHOT
    if not snap.is_file():
        raise Refused(f"{rel_tree} has no {SNAPSHOT}: it was not forked by kit-track")
    manifest = read_manifest(snap)
    base = small_base(snap) if spec_rel else None
    branch = f"feat/{slug}"
    marker = f"docs/work/{slug}/ejected"
    if ejected and not (tree / marker).is_file():
        raise Refused(f"{rel_tree} has no {marker}: the ticket was not ejected")
    if not ejected and not merged and not merged_into(root, branch, base):
        raise Refused(f"{branch} is not merged into the main tree's HEAD; pass --merged once its PR reads MERGED")
    dirty = git_out(tree, "status", "--porcelain", "--untracked-files=normal")
    if dirty:
        raise Refused(f"{rel_tree} has uncommitted changes: {dirty.splitlines()[0]}")
    track_files = [rel for rel in kit_files(tree) if rel != SNAPSHOT]
    tops = [*owned_roots(slug), *([spec_rel] if spec_rel else [])]
    owned_walk = [(rel, link) for top in tops for rel, link in walk(tree, top) if not unsafe_name(rel)]
    for rel, link in owned_walk:
        if link:
            raise Refused(f"symlink in the kit: {rel}")
    owned_files = ignored_only(tree, [rel for rel, _ in owned_walk])
    plan = Closing(root, tree, slug, manifest)
    owned_set = set(owned_files)
    for rel in owned_files:
        if rel == spec_rel:
            plan.place(rel, plan_hash(tree / rel, rel))
        else:
            plan.owned(rel)
    for rel in track_files:
        if rel in owned_set or rel.startswith(".claude/") or rel in ROOT_FILES:
            continue
        if rel.startswith("docs/research-cache/"):
            plan.research(rel)
        else:
            plan.snapshot(rel)
    plan.drift(track_files)
    targets = [dst for _, dst, _ in plan.copies]
    for dst in targets:
        link = symlink_in(root, dst)
        if link:
            raise Refused(f"copy-back target goes through a symlink in the main tree: {link}; nothing written")
    tracked = git_out(root, "ls-files", "--", *targets) if targets else ""
    if tracked:
        raise Refused(f"copy-back target tracked in the main tree: {tracked.splitlines()[0]}; it travels with the "
                      "merge, resolve it by hand")
    for landed, (src, dst, line) in enumerate(plan.copies):
        land(root, tree, src, dst, line, landed)
    for line in plan.reports:
        print(line)
    removed = git(root, "worktree", "remove", rel_tree)
    if removed.returncode != 0:
        raise Refused(f"git worktree remove: {removed.stderr.strip()} (copies landed; rerun close once it is clean)")
    print(f"closed {rel_tree}")
    if ejected:
        print(f"{branch} is kept as a reference")
    elif spec_rel:
        print(f"delete its branch from {base}, never with -D:")
        print(f"next: git branch -d {branch}")
    else:
        print(f"next: /loop:ship step 5, main-tree handoff → phase: shipped, then git branch -d {branch}")


def build_parser() -> Parser:
    parser = Parser(prog="kit-track", description="fork or close a kit-local loop track")
    commands = parser.add_subparsers(dest="command", required=True, parser_class=Parser)
    forking = commands.add_parser("fork", help="create the worktree and copy the kit into it")
    forking.add_argument("slug")
    forking.add_argument("--spec", help="the draft spec of a small-<name> ticket, written into its worktree")
    closing = commands.add_parser("close", help="copy the track's docs back, report drift, remove the worktree")
    closing.add_argument("slug")
    how = closing.add_mutually_exclusive_group()
    how.add_argument("--merged", action="store_true", help="the branch's PR reads MERGED (squash merge)")
    how.add_argument("--ejected", action="store_true", help="a small ticket that holds its ejection marker")
    return parser


def run(argv: list[str]) -> None:
    args = build_parser().parse_args(argv)
    if args.command == "fork":
        fork(args.slug, args.spec)
    else:
        close(args.slug, args.merged, args.ejected)


def main(argv: list[str] | None = None) -> int:
    try:
        run(sys.argv[1:] if argv is None else argv)
    except Refused as refusal:
        print(f"kit-track: {refusal}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
