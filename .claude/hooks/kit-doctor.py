#!/usr/bin/env python3
"""kit-doctor — checks that the kit's declared twins still agree.

NOT A HOOK. Nothing registers this file in settings.json; it is run by
`/kit:doctor`, or by hand:

    python3 .claude/hooks/kit-doctor.py [project_root]

Read-only, and deliberately not a gate. Exit 0 = nothing diverged, exit 1 =
something did. Wiring that exit code into `/loop:ship` would be a mistake: a rule
file and its enforced copy disagreeing is a decision to take, not a build to
stop.

WHY IT EXISTS. Half a dozen places in this kit hold the same value twice — a
rule states it, a hook enforces it — and every one of them says "change both
together, never one alone". Nothing checked that. The failure is silent and
inverted: the rule keeps claiming the layer is covered while the hook matches a
module nobody imports. See `.claude/rules/01-stack.md`, "The data client".

ADDING A CHECK. One function, returning a Finding list, appended to CHECKS. A
check whose source file is absent returns SKIP — an installed project may have
dropped a template, and that is not a divergence.
"""

from __future__ import annotations

import json
import os
import re
import subprocess
import sys
from pathlib import Path

# --------------------------------------------------------------- infrastructure

OK, DIVERGENCE, MISSING, FILL, SKIP = "ok", "DIVERGENCE", "MISSING", "FILL", "skip"
OVER, INFO = "OVER", "INFO"
# Only these three mean "a human has something to decide". The rest is reporting.
FAILING = (DIVERGENCE, MISSING, OVER)

ROOT = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[2]

# pnpm's own subcommands, not project scripts: they are never declared in
# `00-project.md` and comparing them against it would report a permanent
# divergence for something that cannot drift.
PNPM_BUILTINS = {"install", "dlx", "exec", "add", "remove", "why"}


class Finding:
    def __init__(self, check: str, status: str, summary: str, evidence: list[str] | None = None):
        self.check = check
        self.status = status
        self.summary = summary
        self.evidence = evidence or []


def read(rel: str) -> str | None:
    path = ROOT / rel
    try:
        return path.read_text(encoding="utf-8")
    except (OSError, UnicodeDecodeError):
        return None


def skip(check: str, *missing: str) -> list[Finding]:
    return [Finding(check, SKIP, "source absent: " + ", ".join(missing))]


def compare(check: str, left: tuple[str, object], right: tuple[str, object]) -> list[Finding]:
    """The whole point of the file: two copies, named by their file, side by side."""
    (lname, lval), (rname, rval) = left, right
    if lval == rval:
        return [Finding(check, OK, fmt(lval))]
    return [Finding(check, DIVERGENCE, "the two copies disagree", [
        f"{lname}  →  {fmt(lval)}",
        f"{rname}  →  {fmt(rval)}",
    ])]


def fmt(value: object) -> str:
    if isinstance(value, (set, frozenset)):
        return ", ".join(sorted(value)) or "(empty)"
    if isinstance(value, dict):
        return ", ".join(f"{k}={v}" for k, v in sorted(value.items())) or "(empty)"
    return str(value)


# ----------------------------------------------------------------- twin checks

PROJECT_JSON = ".claude/project.json"
_PROJECT: list = []


def project_values():
    """`(config, None)` from `.claude/project.json` through the hooks' one reader, or
    `(None, reason)` when the value twins cannot be checked against it."""
    if not _PROJECT:
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        try:
            import project_config
        except ImportError:
            _PROJECT.append((None, "not checked: project_config.py missing next to kit-doctor.py"))
            return _PROJECT[0]
        try:
            _PROJECT.append((project_config.load_strict(str(ROOT)), None))
        except project_config.ConfigError as error:
            reason = (f"source absent: {PROJECT_JSON}" if error.status == 4
                      else f"not checked: {PROJECT_JSON} is invalid")
            _PROJECT.append((None, reason))
    return _PROJECT[0]


def unchecked(check: str, reason: str) -> list[Finding]:
    return [Finding(check, SKIP, reason)]


def kit_source_only(check: str) -> list[Finding] | None:
    """A twin whose one side is a kit prompt runs in the kit repo only: in an installed project
    the prompt is kit code and holds the kit's default by design, so it never diverges there."""
    if is_kit_source():
        return None
    return unchecked(check, "installed project: the kit prompt keeps the kit default (kit-source check)")


def check_protected_dirs() -> list[Finding]:
    """The protected folders, against CLAUDE.md's "Recursive delete on:" list. A project that
    came with its own CLAUDE.md has no list there: MISSING, so the two copies get created."""
    config, reason = project_values()
    if config is None:
        return unchecked("protected-dirs", reason)
    doc = read("CLAUDE.md")
    if doc is None:
        return skip("protected-dirs", "CLAUDE.md")

    block = re.search(r"Recursive delete on:(.*?)(?:\n\s*\n|\n- )", doc, re.S)
    actual = set(config.protected_dirs)
    if not block:
        return [Finding("protected-dirs", MISSING, "CLAUDE.md declares no protected list — the hooks guard alone", [
            f"{PROJECT_JSON}  →  {fmt(actual)}",
            "add that list to CLAUDE.md under \"Recursive delete on:\", so the two copies exist",
        ])]

    declared = set(re.findall(r"`([^`]+?)/`", block.group(1)))
    return compare("protected-dirs", ("CLAUDE.md", declared), (PROJECT_JSON, actual))


def check_server_roots() -> list[Finding]:
    """The server folders, against `02-architecture.md`'s `Server roots:` line, and on disk: a
    declared root that is not a folder (a moved backend) leaves the authorization audit unarmed."""
    config, reason = project_values()
    if config is None:
        return unchecked("server-roots", reason)
    absent = [root for root in config.server_roots if not (ROOT / root).is_dir()]
    on_disk = [Finding("server-roots", MISSING, "a declared server root is not on disk",
                       [f"{root}: not a directory  →  move it back, or correct server_roots in {PROJECT_JSON}"
                        for root in absent])] if absent else []
    return server_roots_rule(config) + on_disk + app_folder_coverage(config)


FASTAPI_MARKER = ".claude/skills/patterns/FASTAPI-ADDON.md"


def app_folder_coverage(config) -> list[Finding]:
    """With the FastAPI addon installed (its install marker), every git-tracked .py file under a
    `fastapi.module_root` segment must lie under a declared server root, or a ship touching it never
    arms the authorization audit. The segment is matched like `tdd_py_lib._split_root` (its twin):
    `(^|/)<root>/`, the last of its non-overlapping matches, any depth; coverage like `kit-audit-surface.py`: the path equals
    a root or sits below it. No git, or a failing git, is a skip row, never a failure."""
    if not (ROOT / FASTAPI_MARKER).is_file():
        return []
    try:
        result = subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", str(ROOT), "ls-files", "-z"],
                                capture_output=True)
    except OSError:
        return [Finding("server-roots", SKIP, "app folders not checked: git missing")]
    if result.returncode != 0:
        return [Finding("server-roots", SKIP, "app folders not checked: not a git repository")]
    segment = re.compile(r"(?:^|/)%s/" % re.escape(config.fastapi["module_root"]))
    roots = tuple(config.server_roots)
    uncovered: set[str] = set()
    for raw in filter(None, result.stdout.split(b"\0")):
        path = os.fsdecode(raw)
        matches = list(segment.finditer(path)) if path.endswith(".py") else []
        if not matches or any(path == r or path.startswith(r + "/") for r in roots):
            continue
        uncovered.add(os.fsencode(path[:matches[-1].end() - 1]).decode("utf-8", "backslashreplace"))
    if not uncovered:
        return []
    return [Finding("server-roots", MISSING, "a FastAPI app folder is under no declared server root",
                    [f"{folder}: tracked files under no server root  →  add it to server_roots in {PROJECT_JSON}"
                     for folder in sorted(uncovered)])]


def server_roots_rule(config) -> list[Finding]:
    """The `Server roots:` line against `project.json`. The rule says "fill or delete" its Backend
    section: deleted is fine only while no root is declared."""
    rule = ".claude/rules/02-architecture.md"
    doc = read(rule)
    if doc is None:
        return skip("server-roots", rule)
    actual = set(config.server_roots)
    section = re.search(r"^## Backend\b.*?$(.*?)(?=^## |\Z)", doc, re.S | re.M)
    if not section:
        if not actual:
            return [Finding("server-roots", OK, "no Backend section, no server root")]
        return [Finding("server-roots", MISSING, "the Backend section is deleted but roots are declared", [
            f"{PROJECT_JSON}  →  {fmt(actual)}",
            f"add a `## Backend` section with `Server roots:` to {rule}",
        ])]
    line = re.search(r"^Server roots:(.*)$", section.group(1), re.M)
    if not line:
        return [Finding("server-roots", MISSING, f"{rule} `## Backend` has no `Server roots:` line", [
            f"{PROJECT_JSON}  →  {fmt(actual)}",
            "add `Server roots: none.` or the backticked folders",
        ])]
    declared = set(re.findall(r"`([^`]+)`", line.group(1)))
    return compare("server-roots", (rule, declared), (PROJECT_JSON, actual))


def check_data_client() -> list[Finding]:
    config, reason = project_values()
    if config is None:
        return unchecked("data-client", reason)
    stack = read(".claude/rules/01-stack.md")
    if stack is None:
        return skip("data-client", "01-stack.md")

    row = re.search(r"\|\s*Where does the client live\?\s*\|\s*`([^`]+)`", stack)
    if not row:
        return [Finding("data-client", MISSING, "01-stack.md no longer parses — the row moved")]
    own = config.data_client["own_path"]
    declared = row.group(1)
    if "<" in declared:
        return [Finding("data-client", FILL, "the rule still carries its placeholder", [
            f".claude/rules/01-stack.md  →  {declared}",
            f"{PROJECT_JSON}       →  src/{own} (already enforced)",
        ])]
    return compare("data-client", (".claude/rules/01-stack.md", re.sub(r"^src/", "", declared)),
                   (PROJECT_JSON, own))


def check_env_suffixes() -> list[Finding]:
    """The env template suffixes the hooks let through, against settings.json's Read allows."""
    config, reason = project_values()
    if config is None:
        return unchecked("env-suffixes", reason)
    settings = read(".claude/settings.json")
    if settings is None:
        return skip("env-suffixes", "settings.json")
    try:
        perms = json.loads(settings).get("permissions", {})
    except (ValueError, AttributeError):
        return [Finding("env-suffixes", MISSING, "settings.json does not parse")]
    entries = [e for key in ("allow", "deny", "ask") for e in perms.get(key, []) if isinstance(e, str)]
    plain = {m.group(1) for e in entries if (m := re.fullmatch(r"Read\(!\.env\.([a-z0-9]+)\)", e))}
    nested = {m.group(1) for e in entries if (m := re.fullmatch(r"Read\(!\.env\.\*\.([a-z0-9]+)\)", e))}
    actual = set(config.env_template_suffixes)
    out = compare("env-suffixes", (".claude/settings.json Read(!.env.<s>)", plain), (PROJECT_JSON, actual))
    if plain == actual and nested != actual:
        out = compare("env-suffixes", (".claude/settings.json Read(!.env.*.<s>)", nested), (PROJECT_JSON, actual))
    return out


def check_test_command() -> list[Finding]:
    """The hook's run-once command against 00-project.md. A project may run its runner on one
    file while the rule names the gate script, so a difference is reported, never failing."""
    config, reason = project_values()
    if config is None:
        return unchecked("test-command", reason)
    rule = read(".claude/rules/00-project.md")
    command = " ".join(config.test_command)
    if rule is not None and any(line.strip() == command for line in rule.splitlines()):
        return [Finding("test-command", OK, command)]
    return [Finding("test-command", INFO, f"the hook runs `{command}`, 00-project.md does not list it")]


def check_client_copies() -> list[Finding]:
    """Every template that names the data client names the declared one.

    The templates show a gateway importing the client, a test mocking it, and the
    coverage floor excluding its instance file. `/kit:init` declares the client in
    `.claude/project.json`; a template still on `@/lib/client` then teaches a
    path that does not exist, and an exclusion on the wrong file leaves the real
    client counted against the floor.
    """
    gated = kit_source_only("client-copies")
    if gated is not None:
        return gated
    config, reason = project_values()
    if config is None:
        return unchecked("client-copies", reason)
    declared = config.data_client["module"]

    seen: dict[str, set[str]] = {}
    for path in (".claude/skills/templates/feature.md", ".claude/skills/templates/fixtures.md",
                 ".claude/skills/patterns/react-query.md"):
        text = read(path)
        if text is None:
            continue
        found = set(re.findall(r'import\s*\{\s*(?:\w+\s+as\s+)?client\s*\}\s*from\s*["\']@/(lib/[^"\']+)["\']', text))
        found |= set(re.findall(r'vi\.mock\(\s*["\']@/(lib/[^"\']+)["\'],\s*\(\)\s*=>\s*\(\{\s*\w+:\s*createMockClient', text))
        if found:
            seen[path] = found
    cfg = read(".claude/skills/templates/tooling-config.md")
    block = re.search(r"exclude:\s*\[\s*\.\.\.coverageConfigDefaults\.exclude,(.*?)\]", cfg or "", re.S)
    if block:
        wiring = {"lib/queryClient", "lib/utils/cn"}
        instance = set(re.findall(r"'src/(lib/[^']+)\.ts'", block.group(1))) - wiring
        seen[".claude/skills/templates/tooling-config.md"] = instance

    wrong = {path: names for path, names in seen.items() if names != {declared}}
    if not wrong:
        return [Finding("client-copies", OK, f"@/{declared} in {len(seen)} template(s)")]
    return [Finding("client-copies", DIVERGENCE,
                    f"the declared client is @/{declared}; these templates name another",
                    [f"{path}  →  {', '.join(sorted(names))}" for path, names in sorted(wrong.items())])]


def check_composition_roots() -> list[Finding]:
    config, reason = project_values()
    if config is None:
        return unchecked("composition-roots", reason)
    arch = read(".claude/rules/02-architecture.md")
    if arch is None:
        return skip("composition-roots", "02-architecture.md")

    row = next((ln for ln in arch.splitlines() if "composition root:" in ln), None)
    if row is None:
        return [Finding("composition-roots", MISSING, "02-architecture.md no longer parses — the row moved")]

    declared = set(re.findall(r"`src/([^`]+)`", row))
    return compare("composition-roots", (".claude/rules/02-architecture.md", declared),
                   (PROJECT_JSON, set(config.data_client["composition_roots"])))


def check_shared_dirs() -> list[Finding]:
    """The leaf-code list — the third constant of that config block, and the one
    that has already diverged once (`config/` was missing from both import lists
    while the structure diagram carried it).

    Three copies: the project.json list, `02-architecture.md`'s forbidden bullet and
    `CLAUDE.md`'s non-negotiable. The reviewer's checklist is a kit prompt: it reads
    `data_client.shared_dirs` and restates neither the list nor its count.
    """
    config, reason = project_values()
    if config is None:
        return unchecked("shared-dirs", reason)
    arch = read(".claude/rules/02-architecture.md")
    doc = read("CLAUDE.md")
    actual = {d.rstrip("/") for d in config.data_client["shared_dirs"]}

    # Every doc copy wraps across lines, so each is matched as a block, never a line.
    # Each copy is compared INDEPENDENTLY. An installed project that arrived with
    # its own CLAUDE.md is the common case (see check_protected_dirs) — losing
    # that one copy must not abandon the two that are kit-shipped and still there.
    copies = (
        ("shared-dirs", ".claude/rules/02-architecture.md",
         r"\*\*Forbidden:\*\*(.*?)→ `features/\*`", r"`src/([a-z]+)/\*`", arch),
        ("shared-dirs (CLAUDE.md)", "CLAUDE.md",
         r"shared leaf code \((.*?)\) never imports a feature", r"`([a-z]+)/`", doc),
    )

    out: list[Finding] = []
    for name, fname, block_re, item_re, text in copies:
        if text is None:
            out += skip(name, fname)
            continue
        block = re.search(block_re, text, re.S)
        if not block:
            out.append(Finding(name, MISSING, f"{fname} declares no leaf list — the wording moved", [
                f"{PROJECT_JSON}  →  {fmt(actual)}",
                f"restate that list in {fname}, so the two copies exist",
            ]))
            continue
        out += compare(name, (fname, set(re.findall(item_re, block.group(1)))),
                       (PROJECT_JSON, actual))
    return out


def check_coverage_floor() -> list[Finding]:
    gated = kit_source_only("coverage-floor")
    if gated is not None:
        return gated
    rule, cfg = read(".claude/rules/05-testing.md"), read(".claude/skills/templates/tooling-config.md")
    if rule is None or cfg is None:
        return skip("coverage-floor", "05-testing.md", "tooling-config.md")

    declared = re.search(r"lines (\d+) / functions (\d+) / branches (\d+)", rule)
    actual = re.search(r"thresholds: \{ lines: (\d+), functions: (\d+), branches: (\d+) \}", cfg)
    if not declared or not actual:
        return [Finding("coverage-floor", MISSING, "one side no longer parses — the numbers moved")]

    keys = ("lines", "functions", "branches")
    return compare("coverage-floor",
                   (".claude/rules/05-testing.md", dict(zip(keys, declared.groups()))),
                   (".claude/skills/templates/tooling-config.md", dict(zip(keys, actual.groups()))))


def check_coverage_holes() -> list[Finding]:
    """The floor's exclusion list — the rule calls it "three wiring files and only three"."""
    gated = kit_source_only("coverage-holes")
    if gated is not None:
        return gated
    rule, cfg = read(".claude/rules/05-testing.md"), read(".claude/skills/templates/tooling-config.md")
    if rule is None or cfg is None:
        return skip("coverage-holes", "05-testing.md", "tooling-config.md")

    declared = set(re.findall(r"`(lib/[A-Za-z0-9/._-]+\.ts)`", rule))
    # The coverage `exclude`, not the suite's — both keys exist, and the suite's
    # neighbour `include` legitimately holds `src/lib/**/*.ts`.
    block = re.search(r"exclude:\s*\[\s*\.\.\.coverageConfigDefaults\.exclude,(.*?)\]", cfg, re.S)
    if not block:
        return [Finding("coverage-holes", MISSING, "the coverage exclude list no longer parses")]
    actual = set(re.findall(r"'src/(lib/[^']+)'", block.group(1)))
    return compare("coverage-holes", (".claude/rules/05-testing.md", declared),
                   (".claude/skills/templates/tooling-config.md", actual))


TOKEN_GUIDE = ".claude/guides/11-token-budget.md"


def check_token_thresholds() -> list[Finding]:
    guide, status = read(TOKEN_GUIDE), read(".claude/hooks/token-statusline.py")
    if guide is None or status is None:
        return skip("token-thresholds", TOKEN_GUIDE, "token-statusline.py")

    declared = {name: pct for name, pct in re.findall(r"`\.([a-z-]+)` at (\d+)%", guide)}

    # Each marker is written inside the `if used >= N` block above its write_text.
    variables = {"token-delegate": "delegate", "token-warning": "warning", "token-stop-agents": "stop_agents", "restart-ready": "ready"}
    actual: dict[str, str] = {}
    current: str | None = None
    for line in status.splitlines():
        threshold = re.match(r"\s*(?:el)?if used >= (\d+)", line)
        if threshold:
            current = threshold.group(1)
        if current:
            for marker, var in variables.items():
                if re.search(rf"\b{var}\.write_text", line):
                    actual.setdefault(marker, current)

    if not declared or not actual:
        return [Finding("token-thresholds", MISSING, "one side no longer parses — markers or thresholds moved")]
    stated = re.search(r"`\.token-context` at (\d+) tokens", guide)
    enforced = re.search(r"^PHASE_RESTART_TOKENS = ([\d_]+)$", status, re.M)
    declared["token-context"] = f"{stated.group(1)} tokens" if stated else "not stated"
    actual["token-context"] = f"{enforced.group(1).replace('_', '')} tokens" if enforced else "not found"
    return compare("token-thresholds", (TOKEN_GUIDE, declared),
                   (".claude/hooks/token-statusline.py", actual))


def check_tdd_layers() -> list[Finding]:
    """The layer words, in the three places that act on them."""
    gated = kit_source_only("tdd-layers")
    if gated is not None:
        return gated
    config, reason = project_values()
    if config is None:
        return unchecked("tdd-layers", reason)
    cfg = read(".claude/skills/templates/tooling-config.md")
    mutation = read(".claude/commands/audit/mutation.md")
    if cfg is None or mutation is None:
        return skip("tdd-layers", "tooling-config.md", "audit/mutation.md")

    coverage = re.search(r"TEST_FIRST = '\{([^}]+)\}'", cfg)
    if not coverage:
        return [Finding("tdd-layers", MISSING, "tooling-config.md no longer parses — the layer list moved")]

    sources = {
        PROJECT_JSON: set(config.tdd_layers),
        ".claude/skills/templates/tooling-config.md": set(coverage.group(1).split(",")),
    }
    globs = re.findall(r"\{([a-z,]+)\}\.ts", mutation)
    if globs:
        sources[".claude/commands/audit/mutation.md"] = set(globs[0].split(","))

    reference = sources[PROJECT_JSON]
    off = {name: words for name, words in sources.items() if words != reference}
    if not off:
        return [Finding("tdd-layers", OK, fmt(reference))]
    return [Finding("tdd-layers", DIVERGENCE, "the freeze and the measurement cover different layers",
                    [f"{name}  →  {fmt(words)}" for name, words in sources.items()])]


def check_gate_allowlist() -> list[Finding]:
    """Every command `/loop:ship` runs in its gate batch is allowlisted, or it prompts.

    The failure this catches is quiet and inverted: a gate added to `/loop:ship`
    without its `permissions.allow` entry does not fail — it *asks*. Somebody
    declines it by reflex mid-batch, the other five stay green, and the ship
    reports success without the gate that was just added.

    Scope: the `pnpm` invocations of the gate fence only. Everything else on
    those lines (`grep`, a repo script) is covered by a broader allow entry or
    by the user's own settings, and guessing at it would produce noise.
    """
    ship, settings = read(".claude/commands/loop/ship.md"), read(".claude/settings.json")
    if ship is None or settings is None:
        return skip("gate-allowlist", "commands/ship.md", "settings.json")

    fence = re.search(r"### 1\. Gates.*?```bash\n(.*?)```", ship, re.S)
    if not fence:
        return [Finding("gate-allowlist", MISSING, "the gate fence no longer parses in /loop:ship")]

    try:
        allow = json.loads(settings).get("permissions", {}).get("allow", [])
    except json.JSONDecodeError:
        return [Finding("gate-allowlist", MISSING, "settings.json does not parse")]
    granted = {entry[len("Bash("):-1] for entry in allow
               if entry.startswith("Bash(") and entry.endswith(")")}

    # `pnpm audit --audit-level=high` needs the `*` form; a bare `pnpm build`
    # does not. Asking for the wrong one is the same gap as asking for neither.
    needed: dict[str, str] = {}
    for line in fence.group(1).splitlines():
        call = re.match(r"\s*(pnpm\s+[\w:.-]+)(.*)$", line)
        if not call:
            continue
        script, rest = call.group(1).strip(), call.group(2).split("#")[0].strip()
        pattern = f"{script} *" if rest else script
        needed[pattern] = script

    if not needed:
        return [Finding("gate-allowlist", MISSING, "no pnpm gate found in the fence — did it move?")]

    missing = {p: s for p, s in needed.items() if p not in granted}
    if not missing:
        return [Finding("gate-allowlist", OK, fmt({s for s in needed.values()}))]

    local = read(".claude/settings.local.json") or "{}"
    evidence = []
    for pattern, script in sorted(missing.items()):
        note = " (granted in settings.local.json only — that file does not ship)" \
            if f'Bash({pattern})' in local else ""
        evidence.append(f'.claude/settings.json  →  add "Bash({pattern})"{note}')
    return [Finding("gate-allowlist", DIVERGENCE,
                    f"{len(missing)} gate(s) /loop:ship runs but nothing allows — they will prompt",
                    evidence)]


def check_ci_scripts() -> list[Finding]:
    """The CI workflow and the local gate fence run the same set. BOTH ways.

    The third copy of the same list. `00-project.md` declares the scripts,
    `/loop:ship` calls them locally, and `.github/workflows/ci.yml` calls them on the
    runner — and only the first two had a check. The divergence is silent and
    it surfaces at the worst moment: the CI is red on `main`, for a script name
    nobody touched, on a diff that is fine.

    Two directions, and they catch opposite failures:
      * a script the CI runs that `00-project.md` does not declare — a rename;
      * a gate `/loop:ship` runs that the CI does NOT — a role deleted from the YAML,
        which the one-directional version reported as `ok`.

    Scope: `run:` lines only, and only their `pnpm <script>` head. pnpm's own
    subcommands (`install`, `dlx`) are not project scripts and are skipped —
    they cannot drift against a rule that never declared them.

    Reads the workflow wherever it lives: `templates/github/` in the kit source,
    `.github/workflows/` once installed.
    """
    project = read(".claude/rules/00-project.md")
    ci = read("templates/github/ci.yml") or read(".github/workflows/ci.yml")
    if project is None or ci is None:
        return skip("ci-scripts", "rules/00-project.md", "ci.yml")

    fence = re.search(r"```bash\n(.*?)```", project, re.S)
    if not fence:
        return [Finding("ci-scripts", MISSING, "the command fence no longer parses in 00-project.md")]
    declared = {m.group(1) for m in re.finditer(r"^pnpm\s+([\w:.-]+)", fence.group(1), re.M)}

    # `run:` only. A `pnpm test` inside a comment is documentation — here it is
    # even a warning telling you never to put it in CI — and matching it would
    # make the check cry wolf on its own advice.
    #
    # Block scalars (`run: |`) count too. Reading only the `run:` line made the
    # check silently blind: convert one gate to a block and it kept reporting
    # `ok` while checking nothing — the exact silent gap it exists to close.
    # `block_indent` holds the indentation of the `run:` key; every following
    # line indented deeper belongs to that script.
    called: set[str] = set()
    block_indent: int | None = None
    for line in ci.splitlines():
        stripped = line.strip()
        indent = len(line) - len(line.lstrip())

        if block_indent is not None:
            if not stripped:
                continue
            if indent > block_indent:
                if not stripped.startswith("#"):
                    for call in re.finditer(r"pnpm\s+([\w:.-]+)", line):
                        called.add(call.group(1))
                continue
            block_indent = None   # dedented out of the block

        if stripped.startswith("#"):
            continue
        # `- run: …` compte autant que `run: …`. Sans le `(?:-\s+)?`, tout un
        # style YAML — le tiret et la clef sur la meme ligne — etait invisible,
        # et le controle reportait `ok` en ne voyant rien. Meme classe de trou
        # que les blocs `run: |` qu'il vient de fermer.
        run = re.search(r"^\s*(?:-\s+)?run:\s*(.*)$", line)
        if not run:
            continue
        body = run.group(1).strip()
        if body in ("|", ">", "|-", ">-", "|+", ">+"):
            block_indent = indent
            continue
        for call in re.finditer(r"pnpm\s+([\w:.-]+)", body):
            called.add(call.group(1))

    called -= PNPM_BUILTINS
    if not called:
        return [Finding("ci-scripts", MISSING, "no pnpm script found in ci.yml — did the gates move?")]

    evidence: list[str] = []

    undeclared = called - declared
    evidence += [f".github/workflows/ci.yml  →  pnpm {s}   (absent from 00-project.md)"
                 for s in sorted(undeclared)]

    # THE OTHER DIRECTION, and it is the dangerous one. `undeclared` only ever
    # noticed a script the workflow calls and the rule does not — a rename. A
    # gate role DELETED from ci.yml reported `ok`: measured twice, removing the
    # Typecheck, Lint and Dependency-audit steps left this check printing
    # "No divergence." That is a green CI with no gate in it, reported healthy.
    #
    # The reference is `/loop:ship`'s gate fence, NOT every script 00-project.md
    # declares: the naive reverse (`declared - called`) flags `dev`, `test`,
    # `test:run` and `test:ui` on the pristine kit — four false positives, and a
    # check that cries wolf is a check nobody reads. The fence is already parsed
    # by check_gate_allowlist(); LOCAL_ONLY names the roles that legitimately
    # stop at the machine.
    LOCAL_ONLY = {"dev"}
    ship = read(".claude/commands/loop/ship.md")
    fence_ship = re.search(r"### 1\. Gates.*?```bash\n(.*?)```", ship, re.S) if ship else None
    if fence_ship:
        gated = {m.group(1) for m in re.finditer(r"^\s*(?:pnpm)\s+([\w:.-]+)",
                                                 fence_ship.group(1), re.M)}
        gated -= PNPM_BUILTINS | LOCAL_ONLY
        uncovered = gated - called
        evidence += [f".github/workflows/ci.yml  →  MISSING `pnpm {s}`   "
                     f"(/loop:ship gates on it; the CI does not)"
                     for s in sorted(uncovered)]

    if evidence:
        return [Finding("ci-scripts", DIVERGENCE,
                        "the local gate fence and the CI workflow do not run the same set",
                        evidence)]
    return [Finding("ci-scripts", OK, fmt(called))]


APP_CODE = (".ts", ".tsx", ".js", ".jsx", ".vue", ".svelte")


def undeclared_app_folders(config) -> list[str]:
    """Each `<folder>` with a tracked `package.json` and tracked code in `<folder>/src`, that is no app
    root and no server folder. The root `src/` is always an app folder, never listed. No git: none."""
    try:
        result = subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", str(ROOT), "ls-files", "-z"],
                                capture_output=True)
    except OSError:
        return []
    if result.returncode != 0:
        return []
    tracked = {os.fsdecode(raw) for raw in result.stdout.split(b"\0") if raw}
    folders = {path.split("/src/", 1)[0] for path in tracked
               if path.endswith(APP_CODE) and "/src/" in path and not path.startswith("src/")}
    servers = [root + "/" for root in config.server_roots]
    return sorted(
        os.fsencode(folder).decode("utf-8", "backslashreplace") for folder in folders
        if f"{folder}/package.json" in tracked and folder not in config.app_roots
        and not any(s.startswith(folder + "/") or f"{folder}/".startswith(s) for s in servers)
    )


def check_project_config() -> list[Finding]:
    """`.claude/project.json` through the hooks' one reader: valid, and every app root exists."""
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    try:
        import project_config
    except ImportError:
        return [Finding("project-config", DIVERGENCE, "project_config.py missing next to kit-doctor.py")]
    try:
        config = project_config.load(str(ROOT))
    except project_config.ConfigError as error:
        return [Finding("project-config", DIVERGENCE,
                        "invalid: the hooks ignore it (no app root, no codegen)", [str(error)])]
    missing = [root for root in config.app_roots if not (ROOT / root).is_dir()]
    if missing:
        return [Finding("project-config", DIVERGENCE, "declared app root(s) missing on disk",
                        [f"app_roots: {root}" for root in missing])]
    undeclared = undeclared_app_folders(config)
    if undeclared:
        return [Finding("project-config", INFO, "app code outside the declared app roots",
                        [f"{folder}: code in {folder}/src under no declared app root  →  add it to app_roots in "
                         f"{PROJECT_JSON}" for folder in undeclared])]
    return [Finding("project-config", OK,
                    f"{len(config.app_roots)} app root(s), {len(config.codegen_commands)} codegen command(s)")]


def check_audit_flags() -> list[Finding]:
    """The dependency audit runs with the same flags in its three copies.

    `/loop:ship`, the CI workflow and `00-project.md` each spelled it their own
    way (`--audit-level=high` with dev dependencies, bare `pnpm audit`, a project
    script with `--prod`): three gates under one name. The blocking line audits
    production dependencies only; a dev-only CVE never reaches a user and is
    reported apart, without blocking.
    """
    ship, project = read(".claude/commands/loop/ship.md"), read(".claude/rules/00-project.md")
    ci = read("templates/github/ci.yml") or read(".github/workflows/ci.yml")
    if ship is None or project is None or ci is None:
        return skip("audit-flags", "commands/ship.md", "rules/00-project.md", "ci.yml")

    def flags(text: str) -> str | None:
        for line in text.splitlines():
            line = re.sub(r"^\s*(?:-\s*)?(?:run:\s*)?", "", line.split("#")[0]).strip()
            if re.match(r"pnpm audit(\s|$)", line) and "--dev" not in line:
                return " ".join(sorted(line.split()[2:]))
        return None

    fence = re.search(r"### 1\. Gates.*?```bash\n(.*?)```", ship, re.S)
    rule_fence = re.search(r"```bash\n(.*?)```", project, re.S)
    seen = {
        ".claude/commands/loop/ship.md": flags(fence.group(1)) if fence else None,
        ".claude/rules/00-project.md": flags(rule_fence.group(1)) if rule_fence else None,
        "ci.yml": flags(ci),
    }
    if any(value is None for value in seen.values()):
        return [Finding("audit-flags", MISSING, "a copy no longer carries a `pnpm audit` line",
                        [path for path, value in seen.items() if value is None])]
    if len(set(seen.values())) > 1 or "--prod" not in next(iter(seen.values())):
        return [Finding("audit-flags", DIVERGENCE,
                        "the blocking audit must read `pnpm audit --prod --audit-level=high` in all three copies",
                        [f"{path}  →  pnpm audit {value}".rstrip() for path, value in seen.items()])]
    return [Finding("audit-flags", OK, "pnpm audit " + next(iter(seen.values())))]


def check_ignored_loop_paths() -> list[Finding]:
    """Nothing the loop needs across worktrees is gitignored.

    `git worktree remove` deletes ignored files without a word. A project that
    ignored `docs/work/` lost a track's research, design and plan on merge; one
    that ignores `.claude/` gives every fresh worktree no rules, no hooks and no
    agents. Only the per-session handoff is meant to be ignored.
    """
    probes = {
        "docs/work/probe/plan.md": "docs/work/", ".claude/rules/probe.md": ".claude/rules/",
        ".claude/agents/probe.md": ".claude/agents/", ".claude/commands/probe.md": ".claude/commands/",
        ".claude/hooks/probe.sh": ".claude/hooks/", ".claude/skills/probe.md": ".claude/skills/",
        ".claude/scripts/probe.sh": ".claude/scripts/",
        ".claude/guides/probe.md": ".claude/guides/", ".claude/settings.json": ".claude/settings.json",
    }
    try:
        result = subprocess.run(["git", "-c", "core.fsmonitor=false", "-C", str(ROOT), "check-ignore", "-v", *probes],
                                capture_output=True, text=True)
        divergent, named = kit_ignore_state()
    except FileNotFoundError:
        return skip("ignored-loop-paths", "git")
    except RuntimeError:
        return skip("ignored-loop-paths", "a git repository")
    if result.returncode not in (0, 1):
        return skip("ignored-loop-paths", "a git repository")
    owned = _ignore_line_id(named) if divergent and named else None
    ignored, handed_over = [], False
    for line in result.stdout.splitlines():
        if "\t" not in line:
            continue
        source, path = line.split("\t", 1)
        if _ignore_source(source)[2].startswith("!"):
            continue
        if _ignore_line_id(source) == owned and path.strip().startswith(".claude/"):
            handed_over = True
        else:
            ignored.append(path.strip())
    if not ignored:
        if handed_over:
            return [Finding("ignored-loop-paths", OK,
                            "the whole-.claude line is reported by worktree-kit, its one remedy is there")]
        return [Finding("ignored-loop-paths", OK, "docs/work/ and the shipped .claude/ folders are tracked")]
    folders = sorted({probes[path] for path in ignored if path in probes})
    return [Finding("ignored-loop-paths", DIVERGENCE,
                    "gitignored, so a worktree never gets it and `git worktree remove` deletes it",
                    [f"{folder}  →  remove its .gitignore entry (only the per-session handoff file is meant to be ignored)"
                     for folder in folders])]


IGNORE_SOURCE = re.compile(r"^(.*):(\d+):(.*)$")


def _ignore_source(source: str) -> tuple[str, str, str]:
    """`check-ignore -v`'s `<file>:<line>:<pattern>` as its three parts."""
    found = IGNORE_SOURCE.match(source.strip())
    return (found.group(1), found.group(2), found.group(3).strip()) if found else (source.strip(), "", "")


def _ignore_line_id(source: str) -> str:
    """The `<file>:<line>` of a `check-ignore -v` source: the line a divergence names."""
    name, number, _pattern = _ignore_source(source)
    return f"{name}:{number}"


def kit_ignore_state() -> tuple[bool, str | None]:
    """`(divergent, named_line)` for the kit probe `.claude/hooks/probe`: `named_line` is the
    `.gitignore` source it matches (`<file>:<line>:<pattern>`, `None` when nothing ignores it or a
    `!` line re-includes it); `divergent` is true when no `.claude/hooks` file is tracked, so a
    worktree holds no kit. `worktree-kit` reports that line and its remedy, once; `ignored-loop-paths`
    leaves it the `.claude/` probes that line matches, and keeps reporting any other folder it also
    ignores (`docs/work/` under a `*` line), whose remedy `worktree-kit` does not cover. Raises RuntimeError when the folder is not a git repository."""
    git = ["git", "-c", "core.fsmonitor=false", "-C", str(ROOT)]
    probe = subprocess.run([*git, "check-ignore", "-v", ".claude/hooks/probe"], capture_output=True, text=True)
    if probe.returncode == 1:
        return False, None
    if probe.returncode != 0:
        raise RuntimeError("not a git repository")
    source = probe.stdout.split("\t", 1)[0].strip()
    if _ignore_source(source)[2].startswith("!"):
        return False, None
    tracked = subprocess.run([*git, "ls-tree", "-r", "--name-only", "HEAD", "--", ".claude/hooks"],
                             capture_output=True, text=True)
    return not (tracked.returncode == 0 and tracked.stdout.strip()), source or "a .gitignore rule"


def check_worktree_kit() -> list[Finding]:
    """A project that git-ignores `.claude/` itself gets no kit from a bare worktree.

    A worktree checks out tracked files only, so `.claude/worktrees/<slug>` would hold no
    hooks, no scripts and no rules (EcoCrew agent-ia-4.4). The git hook denies that
    `worktree add`; `/loop:tracks` and `/loop:orchestrate` fork with `kit-track.py`
    instead. This names the `.gitignore` line and the kit-local fork.
    """
    try:
        divergent, rule = kit_ignore_state()
    except FileNotFoundError:
        return skip("worktree-kit", "git")
    except RuntimeError:
        return skip("worktree-kit", "a git repository")
    if rule is None:
        return [Finding("worktree-kit", OK, ".claude/ is tracked: a loop worktree carries the kit")]
    if not divergent:
        return [Finding("worktree-kit", OK, ".claude/hooks is tracked: a loop worktree carries the kit")]
    return [Finding("worktree-kit", DIVERGENCE,
                    ".claude/ is gitignored, so a worktree under .claude/worktrees/ holds no kit (no hooks, scripts or rules)",
                    [f"{rule}  →  remove it and commit .claude/ (keep .claude/worktrees/ and the session files ignored)",
                     "or keep the kit local: fork each track with python3 .claude/scripts/kit-track.py fork <slug>"])]


def check_workflow_names() -> list[Finding]:
    """The CD names the CI workflow, and it must name the one that exists.

    `ci.yml` declares `name: CI`; `deploy.yml` names it twice — in its
    `workflow_run` trigger and in the `gh run list --workflow=` of the step that
    resolves which run to deploy. Rename the CI workflow and the CD does not
    fail: `workflow_run` simply never matches, so nothing triggers, nothing goes
    red, and the CI stays green while no deployment has happened for weeks.

    Three copies of one string, and until this check nothing compared them.
    """
    ci = read("templates/github/ci.yml") or read(".github/workflows/ci.yml")
    dep = read("templates/github/deploy.yml") or read(".github/workflows/deploy.yml")
    if ci is None or dep is None:
        return skip("workflow-names", "ci.yml", "deploy.yml")

    declared = re.search(r"^name:\s*(.+?)\s*$", ci, re.M)
    if not declared:
        return [Finding("workflow-names", MISSING, "ci.yml declares no `name:`")]
    expected = declared.group(1)

    # A list, not a set: two sites naming the same workflow is the normal case,
    # and reporting "1 reference" for it reads as if one site had gone missing.
    referenced: list[str] = []
    trigger = re.search(r"^\s*workflows:\s*\[(.+?)\]", dep, re.M)
    if trigger:
        referenced += [n.strip().strip("\"'") for n in trigger.group(1).split(",")]
    referenced += [m.group(1).strip("\"'") for m in re.finditer(r"--workflow=(\S+)", dep)]

    if not referenced:
        return [Finding("workflow-names", MISSING,
                        "deploy.yml no longer names the CI workflow — did the trigger move?")]

    wrong = {n for n in referenced if n != expected}
    if wrong:
        return [Finding("workflow-names", DIVERGENCE,
                        "the CD names a workflow that does not exist — it would never trigger",
                        [f"templates/github/ci.yml      →  name: {expected}"]
                        + [f"templates/github/deploy.yml  →  {n}" for n in sorted(wrong)])]
    return [Finding("workflow-names", OK, f"{expected} ({len(referenced)} reference(s))")]


TIER_OVERLAY = ".claude/overlays/guides/11-token-budget.md"
TIER_SLOT = "agent-tiers"


def tier_rows(source: str, text: str) -> dict[str, tuple[str, str, list[str]]]:
    """Agent name -> (declaring file, tier, the cells after the tier) for each tier table row.

    The row's first cell is the tier, its LAST cell the agents. Only the last one:
    the prose cell names an agent too, and reading it would assign that agent its
    own row's tier by accident.
    """
    declared: dict[str, tuple[str, str, list[str]]] = {}
    for line in text.splitlines():
        row = re.match(r"\|\s*`([a-z][a-z0-9.-]+)`\s*\|(.*)\|\s*$", line)
        if not row:
            continue
        cells = row.group(2).split("|")
        for name in re.findall(r"`([a-z][a-z0-9-]+)`", cells[-1]):
            declared[name] = (source, row.group(1), cells)
    return declared


def project_tiers() -> dict[str, tuple[str, str, list[str]]]:
    """The rows of the project's own agents, from the guide's overlay slot; a section
    that is absent or still holds its FILL note declares none."""
    section = re.search(rf"^## {TIER_SLOT}\n(.*?)(?=^## |\Z)", read(TIER_OVERLAY) or "", re.M | re.S)
    if not section or "FILL:" in section.group(1):
        return {}
    return tier_rows(TIER_OVERLAY, section.group(1))


def check_agent_models() -> list[Finding]:
    """Every agent's `model:` is the tier the `11-token-budget.md` guide assigns it.

    The guide holds the kit's table and its overlay the project's own agents; where
    both list an agent, the guide wins. The enforced copy is a `model:` line in each
    agent's frontmatter, which nobody re-reads once the file exists. The failure is quiet
    and always in the same direction: a new agent is started by copying its
    nearest neighbour and inherits that neighbour's tier, so a **judge** ends up
    on the cheap model — the one case the rule was written to forbid. Nothing
    else in the kit compares the two.
    """
    guide = read(TOKEN_GUIDE)
    agents_dir = ROOT / ".claude/agents"
    if guide is None or not agents_dir.is_dir():
        return skip("agent-models", TOKEN_GUIDE, ".claude/agents/")

    kit = tier_rows(TOKEN_GUIDE, guide)
    if not kit:
        return [Finding("agent-models", MISSING,
                        f"the model-tier table no longer parses in {TOKEN_GUIDE}")]
    declared = {**project_tiers(), **kit}

    actual: dict[str, str] = {}
    for path in sorted(agents_dir.glob("*.md")):
        found = re.search(r"^model:\s*(\S+)\s*$", path.read_text(encoding="utf-8"), re.M)
        actual[path.stem] = found.group(1) if found else "(no model: line)"

    findings: list[Finding] = []
    wrong = [(name, *declared[name][:2], tier) for name, tier in sorted(actual.items())
             if name in declared and declared[name][1] != tier]
    if wrong:
        findings.append(Finding("agent-models", DIVERGENCE,
                                f"{len(wrong)} agent(s) run on a tier their row does not assign them",
                                [f"{name}: {source} → {want}   |   .claude/agents/{name}.md → {got}"
                                 for name, source, want, got in wrong]))

    untiered = sorted(set(actual) - set(declared))
    if untiered:
        home = TOKEN_GUIDE if is_kit_source() else f"{TIER_OVERLAY}, section `## {TIER_SLOT}`, its FILL note removed"
        findings.append(Finding("agent-models", MISSING,
                                f"{len(untiered)} agent(s) the tier table does not cover",
                                [f"{name}   (runs on {actual[name]} — add its row to {home})"
                                 for name in untiered]))

    ghosts = sorted(set(declared) - set(actual))
    if ghosts:
        findings.append(Finding("agent-models", MISSING,
                                f"{len(ghosts)} agent(s) given a tier with no file behind them",
                                [f"{name}   ({declared[name][0]} assigns {declared[name][1]})"
                                 for name in ghosts]))

    if not findings:
        tally: dict[str, int] = {}
        for tier in actual.values():
            tally[tier] = tally.get(tier, 0) + 1
        findings.append(Finding("agent-models", OK, f"{len(actual)} agents — {fmt(tally)}"))
    return findings


def check_agent_efforts() -> list[Finding]:
    """Every agent's `effort:` is the one its row of the tier table gives it.

    A row's Effort cell is a backticked level the frontmatter must carry, or plain
    words (a gate's effort is set at the call, by profile) meaning the agent
    carries none: a fixed effort on a gate would override the call.
    """
    guide = read(TOKEN_GUIDE)
    agents_dir = ROOT / ".claude/agents"
    if guide is None or not agents_dir.is_dir() or not re.search(r"^\|[^\n]*\bEffort\b", guide, re.M):
        return skip("agent-efforts", f"an Effort column in {TOKEN_GUIDE}", ".claude/agents/")

    declared: dict[str, tuple[str, str | None]] = {}
    for name, (source, _, cells) in {**project_tiers(), **tier_rows(TOKEN_GUIDE, guide)}.items():
        if len(cells) < 3:
            continue
        level = re.search(r"`([a-z]+)`", cells[-2])
        declared[name] = (source, level.group(1) if level else None)

    wrong: list[str] = []
    for path in sorted(agents_dir.glob("*.md")):
        if path.stem not in declared:
            continue
        found = re.search(r"^effort:\s*(\S+)\s*$", path.read_text(encoding="utf-8"), re.M)
        got = found.group(1) if found else None
        source, want = declared[path.stem]
        if got != want:
            wrong.append(f"{path.stem}: {source} → {want or 'none (set at the call)'}"
                         f"   |   .claude/agents/{path.stem}.md → {got or 'none'}")
    if wrong:
        return [Finding("agent-efforts", DIVERGENCE,
                        f"{len(wrong)} agent(s) carry an effort their row does not give them", wrong)]
    return [Finding("agent-efforts", OK, f"{len(declared)} agents match the Effort column")]


# --------------------------------------------------------------- wiring & links

# Written at runtime, or created by a command — absent is the normal state.
RUNTIME_PATHS = {
    ".claude/.tdd-unfrozen", ".claude/.tdd-red", ".claude/.token-warning",
    ".claude/.token-delegate", ".claude/.token-stop-agents", ".claude/.token-context", ".claude/.token-restart-request",
    ".claude/.restart-ready", ".claude/.codex-ready", ".claude/.quota-warning",
    ".claude/.hook-timings.log", ".claude/.kit-health.jsonl",
    ".claude/settings.local.json", ".claude/worktrees", ".claude/project.snapshot.json",
    ".claude/INSTALL_PROFILE", ".claude/kit-backup", ".claude/project.proposed.json",
    ".claude/.loop-record.json", ".claude/hooks/probe", ".claude/.kit-snapshot",
    ".claude/.fullset-record.json", ".claude/.fullset-record.lock",
}
PROJECT_HOMES = (".claude/overlays", ".claude/recipes")
# In .claude/hooks/ but invoked by a human or by another script, never by
# settings.json. `hook-lib.sh` and `tdd_py_lib.py` are the two shared libraries,
# one per language.
NON_HOOKS = {
    "hook-lib.sh", "hook-guarded.sh", "shell_targets.py", "tdd_py_lib.py", "xdist_lib.py", "hook-timings-report.sh", "kit-doctor.py",
    "kit-attempts.py", "kit-audit-surface.py", "kit-fullset.py", "kit-gate-route.py", "kit-health.py", "kit-measure.py", "kit-pr-assets.py", "kit-pr-body.py",
    "project_config.py", "test-attempts.sh", "test-audit-surface.sh", "test-fullset.sh", "test-gate-route.sh",
    "test-hooks.sh", "test-install.sh", "test-kit-doctor.sh", "test-kit-lint.sh", "test-kit-suites.sh", "test-kit-track.sh", "test-measure.sh", "test-pr-assets.sh", "test-pr-body.sh",
    "test-rules-floor.sh",
    "test-small-lane.sh", "test-workflow-contracts.sh",
}
REACT_HOOKS = {
    "no-any-type.sh", "no-forbidden-icons.sh", "enforce-architecture.py",
    "tdd-freeze-tests.sh", "tdd-require-red.sh", "tdd-prove-red.sh",
    "format-on-save.sh", "eslint-check.sh", "eslint-batch.sh",
}
# Claude Code's own slash commands: referenced by the docs, shipped by nobody here.
BUILTIN_COMMANDS = {
    "compact", "clear", "config", "context", "cost", "doctor", "help", "init", "ide",
    "agents", "memory", "model", "resume", "review", "code-review", "security-review",
    "simplify", "run", "loop", "schedule", "fewer-permission-prompts", "update-config",
    "rewind", "hooks", "mcp", "permissions", "statusline", "vim", "usage", "add-dir",
    # The design canvas (research preview), called by `/loop:interface`. The kit
    # deliberately owns no command of that name — a project command would shadow
    # the built-in one and `Skill("design")` would resolve back into the kit.
    "design",
}
# An HTTP verb on the line means the backticked `/thing` is a route, not a command.
HTTP_VERBS = re.compile(r"\b(GET|POST|PUT|PATCH|DELETE|HEAD|OPTIONS)\b")


# Kit-owned docs only. An installed project's own README and docs/ are not
# scanned: they name that project's commands and paths, which this file knows
# nothing about, and a doctor that reports someone else's vocabulary as broken
# is a doctor that gets turned off.
KIT_DOCS = ("CLAUDE.md", "AGENTS.md", "docs/Claude_Workflows.md",
            "docs/ADAPTATION.md", "docs/measuring-the-loop.md")

# What `addons/` ships and the core docs legitimately name. The dynamic scan
# below only works in the kit source; an installed project has no `addons/`
# directory at all, so without this list every fresh install would open on three
# false MISSING and an exit 1.
ADDON_PATH_HINTS = ("07-backend.md", "enforce-backend-layers.py", "-ADDON.md", "msw-supabase.md")
ADDON_COMMAND_PREFIXES = ("backend:",)


def is_kit_source() -> bool:
    """The kit repo: its markers and no install stamp, the same rule as `cwk_installed`."""
    if (ROOT / ".claude/INSTALL_PROFILE").exists():
        return False
    return (ROOT / "install.sh").is_file() and (ROOT / "addons").is_dir()


def check_install_stamp() -> list[Finding]:
    """An installed project carries `.claude/INSTALL_PROFILE`, written by install.sh; the
    guard hooks read it to tell kit code from project code."""
    if is_kit_source() or (ROOT / ".claude/INSTALL_PROFILE").exists():
        return []
    return [Finding("stamp", DIVERGENCE, "no .claude/INSTALL_PROFILE in an installed project",
                    ["re-run install.sh from the kit: it writes the stamp"])]


def check_kit_backup() -> list[Finding]:
    """The latest folder install.sh saved replaced kit code into; informational only."""
    backups = ROOT / ".claude/kit-backup"
    folders = sorted(p.name for p in backups.iterdir() if p.is_dir()) if backups.is_dir() else []
    if not folders:
        return []
    return [Finding("kit-backup", INFO, f"{len(folders)} backup folder(s), latest .claude/kit-backup/{folders[-1]}",
                    ["kit code install.sh replaced; delete the folders once you no longer need them"])]


def scanned_docs() -> list[Path]:
    docs = [ROOT / name for name in KIT_DOCS]
    if is_kit_source():
        docs.append(ROOT / "README.md")
    worktrees = ROOT / ".claude" / "worktrees"
    backups = ROOT / ".claude" / "kit-backup"
    docs += sorted(p for p in (ROOT / ".claude").rglob("*.md")
                   if worktrees not in p.parents and backups not in p.parents)
    return [d for d in docs if d.is_file()]


def shipped_by_addon(name: str) -> bool:
    if any(hint in name for hint in ADDON_PATH_HINTS):
        return True
    addons = ROOT / "addons"
    return addons.is_dir() and any(addons.rglob(name))


def check_hook_wiring() -> list[Finding]:
    settings, hooks_dir = read(".claude/settings.json"), ROOT / ".claude/hooks"
    if settings is None or not hooks_dir.is_dir():
        return skip("hook-wiring", ".claude/settings.json", ".claude/hooks/")

    try:
        json.loads(settings)
    except json.JSONDecodeError as exc:
        return [Finding("hook-wiring", MISSING, f"settings.json does not parse: {exc}")]

    registered = set(re.findall(r"\.claude/hooks/([A-Za-z0-9._-]+)", settings))
    on_disk = {p.name for p in hooks_dir.iterdir() if p.suffix in (".sh", ".py")}

    findings: list[Finding] = []
    profile = read(".claude/INSTALL_PROFILE")
    profile_standalone = REACT_HOOKS if profile and profile.strip() == "core" else set()
    mute = sorted(on_disk - registered - NON_HOOKS - profile_standalone)
    if mute:
        findings.append(Finding("hook-wiring", MISSING, "on disk, registered nowhere — installed but mute",
                                [f".claude/hooks/{name}" for name in mute]))
    ghost = sorted(registered - on_disk)
    if ghost:
        findings.append(Finding("hook-wiring", MISSING, "registered in settings.json, absent from disk",
                                [f".claude/hooks/{name}" for name in ghost]))
    # A shell hook without +x fails open: Claude Code reports the error, the
    # guardrail does not run, and the write goes through.
    unarmed = sorted(n for n in registered & on_disk if n.endswith(".sh") and not (hooks_dir / n).stat().st_mode & 0o111)
    if unarmed:
        findings.append(Finding("hook-wiring", MISSING, "registered but not executable",
                                [f".claude/hooks/{name}" for name in unarmed]))
    if not findings:
        findings.append(Finding("hook-wiring", OK, f"{len(registered)} registered, {len(NON_HOOKS & on_disk)} standalone"))
    return findings


def check_github_protection() -> list[Finding]:
    """A default branch with neither a ruleset nor classic protection merges a red PR.

    The branch is the one `gh repo view` names. A ruleset lacking `pull_request`,
    `non_fast_forward` or `deletion` is named too: the loop record's server barrier needs
    all three (docs/specs/loop-to-pr.md). Informational only, and silent whenever it cannot know: offline
    (CWK_DOCTOR_OFFLINE=1), no `gh`, not authenticated, any error or timeout.
    A 403 on the classic-protection read means "not readable without admin",
    never "unprotected". Fix: ci.md, "Repository settings".
    """
    import os
    import shutil

    if os.environ.get("CWK_DOCTOR_OFFLINE") == "1" or not shutil.which("gh"):
        return []
    env = {**os.environ, "GH_PROMPT_DISABLED": "1"}

    def gh(*args: str) -> subprocess.CompletedProcess[str] | None:
        try:
            return subprocess.run(["gh", *args], cwd=ROOT, env=env, stdin=subprocess.DEVNULL,
                                  capture_output=True, text=True, timeout=5)
        except (OSError, subprocess.SubprocessError):
            return None

    auth = gh("auth", "status")
    if auth is None or auth.returncode != 0:
        return []
    repo = gh("repo", "view", "--json", "defaultBranchRef")
    if repo is None or repo.returncode != 0:
        return []
    try:
        default = (json.loads(repo.stdout).get("defaultBranchRef") or {}).get("name")
    except (json.JSONDecodeError, AttributeError):
        return []
    if not isinstance(default, str) or not re.fullmatch(r"[A-Za-z0-9._/-]+", default):
        return []
    where = [".claude/skills/templates/ci.md — Repository settings"]
    rules = gh("api", f"repos/{{owner}}/{{repo}}/rules/branches/{default}")
    if rules is None or rules.returncode != 0:
        return []
    try:
        active = json.loads(rules.stdout)
    except json.JSONDecodeError:
        return []
    if not isinstance(active, list):
        return []
    if active:
        types = {rule.get("type") for rule in active if isinstance(rule, dict)}
        missing = [t for t in ("pull_request", "non_fast_forward", "deletion") if t not in types]
        if not missing:
            return []
        return [Finding("github-protection", INFO,
                        f"{default} ruleset lacks {', '.join(missing)}: the loop record's server barrier "
                        "stays off, so the pass's own push and PR keep asking", where)]
    prot = gh("api", "--include", f"repos/{{owner}}/{{repo}}/branches/{default}/protection")
    if prot is None:
        return []
    status = next((m.group(1) for line in prot.stdout.splitlines()
                   if (m := re.match(r"^HTTP/\S+ (\d{3})", line))), None)
    if status == "404":
        return [Finding("github-protection", INFO, f"{default} has no ruleset and no classic protection", where)]
    if status == "403":
        return [Finding("github-protection", INFO,
                        f"{default} has no ruleset; classic protection not readable (HTTP 403, needs admin)",
                        where)]
    return []


def check_shipped_paths() -> list[Finding]:
    """Every `.claude/**` path a doc names must exist. Paths under docs/ are not
    checked: `CLAUDE.md` declares them produced by the loop, so absent is normal."""
    seen: dict[str, str] = {}
    for doc in scanned_docs():
        rel_doc = doc.relative_to(ROOT).as_posix()
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), 1):
            for raw in re.findall(r"\.claude/[A-Za-z0-9._/*-]+", line):
                path = raw.rstrip("./`,;:)")
                if path in RUNTIME_PATHS or path.startswith((".claude/worktrees/", ".claude/kit-backup/")):
                    continue
                if path in PROJECT_HOMES or path.startswith(tuple(h + "/" for h in PROJECT_HOMES)):
                    continue
                if path == ".claude/kit-manifest" and is_kit_source():
                    continue
                # A glob is a legitimate way to name a family of files
                # (`patterns/edge-function*.md`): one match is enough.
                if "*" in path:
                    if any(ROOT.glob(path)):
                        continue
                elif (ROOT / path).exists():
                    continue
                seen.setdefault(path, f"{rel_doc}:{number}")

    broken = {p: site for p, site in seen.items() if not shipped_by_addon(Path(p).name)}
    from_addon = sorted(set(seen) - set(broken))

    findings: list[Finding] = []
    if broken:
        findings.append(Finding("shipped-paths", MISSING, f"{len(broken)} path(s) named by a doc, absent from disk",
                                [f"{path}   ({site})" for path, site in sorted(broken.items())]))
    if from_addon:
        findings.append(Finding("shipped-paths", SKIP, f"{len(from_addon)} path(s) shipped by an addon, not installed here",
                                sorted(from_addon)))
    if not findings:
        findings.append(Finding("shipped-paths", OK, f"{len(scanned_docs())} docs scanned, every path resolves"))
    return findings


def check_command_references() -> list[Finding]:
    commands_dir = ROOT / ".claude/commands"
    if not commands_dir.is_dir():
        return skip("command-refs", ".claude/commands/")

    known = {p.relative_to(commands_dir).with_suffix("").as_posix().replace("/", ":")
             for p in commands_dir.rglob("*.md")}
    seen: dict[str, str] = {}
    for doc in scanned_docs():
        rel_doc = doc.relative_to(ROOT).as_posix()
        in_code = False
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), 1):
            if line.lstrip().startswith("```"):
                in_code = not in_code
                continue
            # Inside a fence, `/app` is a route and `/bin/sh` a path — never a
            # command. Same verdict for a line carrying an HTTP verb: that is an
            # endpoint table, and the addon templates are full of them.
            if in_code or HTTP_VERBS.search(line):
                continue
            # Backticked only, for the same reason.
            for name in re.findall(r"`/([a-z][a-z0-9:-]*)`", line):
                if name not in known and name not in BUILTIN_COMMANDS:
                    seen.setdefault(name, f"{rel_doc}:{number}")

    addon_commands = {name: site for name, site in seen.items()
                      if name.startswith(ADDON_COMMAND_PREFIXES)
                      or shipped_by_addon(name.split(":")[-1] + ".md")}
    broken = {name: site for name, site in seen.items() if name not in addon_commands}

    findings: list[Finding] = []
    if broken:
        findings.append(Finding("command-refs", MISSING, f"{len(broken)} command(s) referenced, no file behind them",
                                [f"/{name}   ({site})" for name, site in sorted(broken.items())]))
    if addon_commands:
        findings.append(Finding("command-refs", SKIP, f"{len(addon_commands)} addon command(s), not installed here",
                                sorted("/" + name for name in addon_commands)))
    if not findings:
        findings.append(Finding("command-refs", OK, f"{len(known)} commands, every reference resolves"))
    return findings


def check_command_references_plain() -> list[Finding]:
    """The same check, for command names written WITHOUT backticks.

    `check_command_references` above scans only `` `/name` ``, and it is right to:
    unbackticked, `/app` is a route and `/bin/sh` a path, so a loose scan would
    report the whole addon documentation as broken.

    But a command name is written plain in the three places nobody thinks to
    grep — a title (`# /plan — the write order`), an ASCII diagram of the loop,
    and a shell example (`/orchestrate docs/specs/x.md`). Measured while
    namespacing the loop commands: 508 backticked references, and **50 plain
    ones the backticked check could not see**. Renaming on a green
    `command-refs` therefore leaves every diagram in the repo pointing at
    commands that no longer exist, silently.

    The precision comes from the candidate set rather than the delimiter: a
    plain `/token` is only ever a *candidate* when it carries a namespace colon
    or when its stem is the basename of a command this repo ships. `/tmp`,
    `/app` and `/usr` match neither and are never looked at.
    """
    commands_dir = ROOT / ".claude/commands"
    if not commands_dir.is_dir():
        return skip("command-refs-plain", ".claude/commands/")

    known = {p.relative_to(commands_dir).with_suffix("").as_posix().replace("/", ":")
             for p in commands_dir.rglob("*.md")}
    # A bare `/plan` is a candidate because `loop/plan.md` exists — that is
    # exactly the reference a namespacing pass leaves behind.
    basenames = {name.split(":")[-1] for name in known}

    seen: dict[str, str] = {}
    for doc in scanned_docs():
        rel_doc = doc.relative_to(ROOT).as_posix()
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), 1):
            # Unlike the backticked scan, a fenced block is NOT skipped: the loop
            # diagram and every `/loop:orchestrate docs/...` example live inside
            # one, and they are the whole reason this check exists. A fence line
            # itself carries no command name, so it needs no special case.
            if HTTP_VERBS.search(line):
                continue
            # The namespace segment must be non-empty. `/backend:*` is a glob over
            # a command family, not a reference to a command called "backend:" —
            # and with the lookahead below it is skipped whole, which is right.
            for match in re.finditer(
                    r"(?<![\w:/`-])/([a-z][a-z0-9-]*(?::[a-z0-9-]+)?)(?![\w:/.-])", line):
                name = match.group(1)
                if ":" not in name and name not in basenames:
                    continue  # a path or a route, not a command name
                if name in known or name in BUILTIN_COMMANDS:
                    continue
                seen.setdefault(name, f"{rel_doc}:{number}")

    addon_commands = {name: site for name, site in seen.items()
                      if name.startswith(ADDON_COMMAND_PREFIXES)
                      or shipped_by_addon(name.split(":")[-1] + ".md")}
    broken = {name: site for name, site in seen.items() if name not in addon_commands}

    findings: list[Finding] = []
    if broken:
        findings.append(Finding("command-refs-plain", MISSING,
                                f"{len(broken)} unbackticked command(s), no file behind them",
                                [f"/{name}   ({site})" for name, site in sorted(broken.items())]))
    if addon_commands:
        findings.append(Finding("command-refs-plain", SKIP,
                                f"{len(addon_commands)} addon command(s), not installed here",
                                sorted("/" + name for name in addon_commands)))
    if not findings:
        findings.append(Finding("command-refs-plain", OK,
                                f"{len(basenames)} basenames, every plain reference resolves"))
    return findings


def check_agent_references() -> list[Finding]:
    agents_dir = ROOT / ".claude/agents"
    if not agents_dir.is_dir():
        return skip("agent-refs", ".claude/agents/")

    known = {p.stem for p in agents_dir.glob("*.md")}
    known |= {"general-purpose", "explore", "plan", "claude"}  # Claude Code's own
    seen: dict[str, str] = {}
    for doc in scanned_docs():
        rel_doc = doc.relative_to(ROOT).as_posix()
        for number, line in enumerate(doc.read_text(encoding="utf-8").splitlines(), 1):
            # Only where the word "agent" is adjacent — anything looser matches prose.
            names = re.findall(r"`([a-z][a-z0-9-]{2,})`\s+agents?\b", line)
            names += re.findall(r"\bagents?\s+`([a-z][a-z0-9-]{2,})`", line)
            names += re.findall(r'subagent_type:\s*"?([a-z][a-z0-9-]+)"?', line)
            for name in names:
                if name not in known:
                    seen.setdefault(name, f"{rel_doc}:{number}")

    if seen:
        return [Finding("agent-refs", MISSING, f"{len(seen)} agent(s) referenced, no file behind them",
                        [f"{name}   ({site})" for name, site in sorted(seen.items())])]
    return [Finding("agent-refs", OK, f"{len(known - {'general-purpose', 'explore', 'plan', 'claude'})} agents, every reference resolves")]


PROMPT_DIRS = (".claude/agents", ".claude/commands", ".claude/skills", ".claude/guides")
PROMPT_FILL = re.compile(r"<!-- FILL|— FILL>")


def check_prompt_fill() -> list[Finding]:
    """Kit source only: a kit prompt holds no project value, so no FILL marker, core or addon.
    The values live in `.claude/overlays/` and `.claude/project.json`."""
    if not is_kit_source():
        return []
    folders = [ROOT / d for d in PROMPT_DIRS]
    folders += [a / d.split("/", 1)[1] for a in sorted((ROOT / "addons").glob("*")) for d in PROMPT_DIRS]
    hits = []
    for folder in folders:
        for path in sorted(folder.rglob("*.md")) if folder.is_dir() else []:
            if PROMPT_FILL.search(path.read_text(encoding="utf-8")):
                hits.append(path.relative_to(ROOT).as_posix())
    if not hits:
        return [Finding("prompt-fill", OK, "no FILL marker in a kit prompt")]
    return [Finding("prompt-fill", DIVERGENCE, "a kit prompt holds a FILL: move the value to an overlay", hits)]


def check_kit_manifest() -> list[Finding]:
    """Installed only: `.claude/kit-manifest` says which prompts are kit code; the hooks fail
    closed without it, and an entry whose file is gone is a stale install."""
    if is_kit_source():
        return []
    manifest = read(".claude/kit-manifest")
    if manifest is None:
        return [Finding("kit-manifest", MISSING, "no .claude/kit-manifest: every prompt counts as kit code",
                        ["rerun install.sh from the LoopKit repo to write it"])]
    entries = [ln for ln in manifest.splitlines() if ln.strip()]
    gone = [e for e in entries if not (ROOT / e).is_file()]
    if gone:
        return [Finding("kit-manifest", MISSING, f"{len(gone)} listed prompt(s) absent from disk", gone)]
    return [Finding("kit-manifest", OK, f"{len(entries)} kit prompt(s) listed")]


def check_fill_markers() -> list[Finding]:
    targets = [ROOT / "CLAUDE.md"]
    overlays = "templates/overlays" if is_kit_source() else ".claude/overlays"
    for folder in (".claude/rules", overlays):
        targets += sorted((ROOT / folder).rglob("*.md")) if (ROOT / folder).is_dir() else []

    for folder in ("templates/github", ".github/workflows"):
        targets += sorted((ROOT / folder).rglob("*.yml")) if (ROOT / folder).is_dir() else []
    targets += [ROOT / "templates/github/CODEOWNERS", ROOT / ".github/CODEOWNERS"]

    counts: list[str] = []
    total = 0
    for path in targets:
        # This command's own doc explains the marker; it does not carry one.
        if not path.is_file() or path == ROOT / ".claude/commands/kit/doctor.md":
            continue
        hits = len(re.findall(r"\bFILL\b", path.read_text(encoding="utf-8")))
        if hits:
            total += hits
            counts.append(f"{path.relative_to(ROOT).as_posix()}   ({hits})")
    if not total:
        return [Finding("fill-markers", OK, "no placeholder left")]
    return [Finding("fill-markers", FILL, f"{total} placeholder(s) in {len(counts)} file(s)", counts)]


def check_hook_prerequisites() -> list[Finding]:
    """`jq` is on PATH, because every guardrail hook parses its stdin with it.

    Not a twin — a prerequisite, and the only one whose absence is INVISIBLE.
    Under `set -e`, a missing jq aborts the hook at rc 127, and a PreToolUse hook
    blocks on exit 2 only: the freeze, the test-first gate and the shell-write
    guard all read as "allow", with no message anywhere. The hooks now fail
    closed (`cwk_require_jq` in hook-lib.sh), which turns the silence into a
    refusal — this check is what turns the refusal into a sentence you can act
    on before it fires mid-edit.

    README lists jq as a prerequisite and nothing verified it, which is how a
    documented requirement becomes an assumption.
    """
    import shutil

    hooks = ROOT / ".claude" / "hooks"
    guarded = sorted(p.name for p in hooks.glob("*.sh")
                     if "cwk_require_jq" in (p.read_text(errors="replace")))
    if shutil.which("jq"):
        return [Finding("hook-prerequisites", OK,
                        f"jq present — {len(guarded)} hook(s) fail closed without it")]
    return [Finding("hook-prerequisites", MISSING,
                    "jq is NOT on PATH — every guardrail hook refuses instead of guarding",
                    [f".claude/hooks/{name}" for name in guarded]
                    + ["install it: apt install jq / brew install jq / dnf install jq"])]


def check_settled_ledger() -> list[Finding]:
    """The settled facts live in one cold file, and no rule grows a copy.

    They used to sit in `.claude/rules/01-stack.md`, which every session and
    every subagent reads in full — ~2 300 tokens of cache that only `/loop:research`
    and `doc-researcher` ever consult — and which `addons/supabase/` REPLACES on
    install, silently deleting every answer the loop had paid to establish.

    Moving them to `docs/research-cache/settled.md` fixes both at once: no addon
    touches `docs/`, and no session pays for them. This check exists to stop the
    regrowth — a dated table reappearing in any rule file, core or addon.
    """
    ledger = read("docs/research-cache/settled.md")
    if ledger is None:
        return [Finding("settled-ledger", MISSING,
                        "docs/research-cache/settled.md — the ledger the rules point at")]

    dated = re.compile(r"^\| (.+?) \| .+? \| \d{4}-\d{2}-\d{2} \|$", re.M)
    rows = len(dated.findall(ledger))
    if rows == 0:
        return [Finding("settled-ledger", MISSING,
                        "the ledger carries no dated row — did the table move again?")]

    regrown = []
    for path in sorted(ROOT.glob(".claude/rules/*.md")) + sorted(ROOT.glob("addons/*/rules/*.md")):
        text = path.read_text(encoding="utf-8", errors="replace")
        n = len(dated.findall(text))
        if n:
            regrown.append(f"{path.relative_to(ROOT)}  →  {n} dated row(s), hot in every session")
    if regrown:
        return [Finding("settled-ledger", DIVERGENCE,
                        "a rule file grew a settled-facts table again", regrown)]
    return [Finding("settled-ledger", OK, f"{rows} row(s), cold, no rule copy")]


RETIRED_RULES = {"09-icons.md": "CLAUDE.md, Non-negotiables"}


def split_rule(text: str) -> tuple[bool, str]:
    """A rule's text as (path-scoped or not, body without its header).

    Path-scoped: a closed `---` header whose `paths:` key holds at least one pattern.
    Claude Code removes the header before loading, so only the body has a cost.
    """
    lines = text.split("\n")
    if lines[0].rstrip() != "---":
        return False, text
    end = next((i for i, line in enumerate(lines[1:], 1) if line.rstrip() == "---"), None)
    if end is None:
        return False, text
    header = "\n".join(lines[1:end])
    scoped = re.search(r"""^paths:(?:[ \t]*\n(?:[ \t]*(?:#.*)?\n)*[ \t]*-[ \t]*|[ \t]*\[?[ \t]*)["']?[^\s"'\[\]#]""",
                       header, re.M)
    return scoped is not None, "\n".join(lines[end + 1:])


def imported_rules(claude: str) -> set[str]:
    """The rule files CLAUDE.md imports with an `@` line."""
    return set(re.findall(r"@(\.claude/rules/[\w.-]+\.md)", claude))


def check_rules_loaded() -> list[Finding]:
    """CLAUDE.md's `@` lines are the index of the rules every session loads.

    RETIRED_RULES names the rules the kit no longer ships and where their line
    went; install.sh holds the same list, change both together.

    Claude Code also walks `.claude/rules/` itself: a rule with no `@` line and no
    `paths:` header loads at launch all the same, outside the index. A rule with a
    `paths:` header loads once a matching file is touched, unless an `@` line
    imports it: the import wins, in silence, and every session pays for it.
    """
    claude = read("CLAUDE.md")
    if claude is None:
        return skip("rules-loaded", "CLAUDE.md")

    imported = imported_rules(claude)
    paths = {str(p.relative_to(ROOT)): p for p in ROOT.glob(".claude/rules/*.md")}
    on_disk = set(paths)
    scoped = {rel for rel, p in paths.items()
              if split_rule(p.read_text(encoding="utf-8", errors="replace"))[0]}

    findings = []
    for both in sorted(scoped & imported):
        findings.append(Finding("rules-loaded", MISSING,
                                f"{both} has a `paths:` header, but CLAUDE.md imports it, so every session "
                                f"loads it — remove only `@{both}` from its line"))
    on_demand = 0
    for orphan in sorted(on_disk - imported):
        where = RETIRED_RULES.get(Path(orphan).name)
        if where:
            findings.append(Finding("rules-loaded", MISSING,
                                    f"{orphan} is retired by the kit, its line belongs in {where}: "
                                    "check it is there, with what you changed, before deleting the file"))
            continue
        if orphan in scoped:
            on_demand += 1
            continue
        findings.append(Finding("rules-loaded", MISSING,
                                f"{orphan} loads at launch without being in the index — "
                                "add its @ line to CLAUDE.md, or a `paths:` header to the rule"))
    for ghost in sorted(imported - on_disk):
        if shipped_by_addon(Path(ghost).name):
            continue
        findings.append(Finding("rules-loaded", MISSING,
                                f"CLAUDE.md imports {ghost}, which does not exist"))
    demand = f", {on_demand} loaded on demand" if on_demand else ""
    return findings or [Finding("rules-loaded", OK, f"{len(imported)} rule(s) imported, all present{demand}")]


def check_rules_budget() -> list[Finding]:
    """Every loaded file declares a line budget, and stays under it.

    These files are re-read in full by every session AND by every subagent that is
    not marked `omitClaudeMd`, so a paragraph added here is a paragraph multiplied by the fan-out of the loop.
    Nothing else in the kit measures the one cost that is paid unconditionally.
    Passing a budget is a decision: raise the number in the same commit and say
    what it bought. A file with no budget line is the same gap as an agent with
    no model row — nobody priced it.
    The budget covers the body: the header of a path-scoped rule never reaches the
    context. Such a rule is held to its budget but left out of the session floor,
    unless an `@` line imports it.
    """
    header = re.compile(r"^<!-- budget: (\d+) lines\b")
    targets = sorted(ROOT.glob(".claude/rules/*.md")) + sorted(ROOT.glob("addons/*/rules/*.md"))
    claude = ROOT / "CLAUDE.md"
    if claude.exists():
        targets.insert(0, claude)
    if not targets:
        return skip("rules-budget", "CLAUDE.md", ".claude/rules/*.md")

    imported = imported_rules(read("CLAUDE.md") or "")
    findings, total, chars, budgeted = [], 0, 0, 0
    for path in targets:
        rel = str(path.relative_to(ROOT))
        scoped, text = split_rule(path.read_text(encoding="utf-8", errors="replace"))
        lines = len(text.rstrip("\n").split("\n"))
        hot = not rel.startswith("addons/") and (not scoped or rel in imported)
        if hot:
            total += lines
            chars += len(text)
        m = header.match(text)
        if not m:
            findings.append(Finding("rules-budget", MISSING,
                                    f"{rel} declares no budget ({lines} lines)"))
            continue
        budgeted += 1
        budget = int(m.group(1))
        if lines > budget:
            findings.append(Finding("rules-budget", OVER,
                                    f"{rel}: {lines} lines, budget {budget} (+{lines - budget})",
                                    ["raise the number in this commit and say what it bought,",
                                     "or move the overflow — hook deny text, pattern, or guide"]))
    findings.append(Finding("rules-budget", OK,
                            f"session floor: {total} lines / {chars} chars loaded "
                            f"unconditionally (~{chars // 4 // 100 * 100} tokens per session "
                            f"and per subagent that loads them), {budgeted} file(s) budgeted"))
    return findings


def check_kit_health() -> list[Finding]:
    """Not a twin comparison, unlike every check above — a summary of events
    accumulated in `.claude/.kit-health.jsonl` (gate pass/fail, real hook
    refusals and asks, review findings + verdicts). Never fails the gate: informational
    only, same footing as the FILL findings below. The writers are
    hook-lib.sh cwk_log_health, enforce-architecture.py, english-comments.py, the
    fastapi addon's tdd_py_lib.py and no-any-type-py.py, kit-attempts.py,
    kit-health.py and /loop:review."""
    raw = read(".claude/.kit-health.jsonl")
    if raw is None or not raw.strip():
        return skip("health", ".claude/.kit-health.jsonl")

    gate_fail: dict[str, int] = {}
    gate_pass: dict[str, int] = {}
    hook_deny: dict[str, int] = {}
    hook_ask: dict[str, int] = {}
    review_confirmed: dict[str, int] = {}
    review_refuted: dict[str, int] = {}
    malformed = 0
    for line in raw.splitlines():
        line = line.strip()
        if not line:
            continue
        try:
            event = json.loads(line)
        except json.JSONDecodeError:
            malformed += 1
            continue
        source = event.get("source", "")
        kind = event.get("event", "")
        if source.startswith("gate:"):
            gate = source[len("gate:"):]
            bucket = gate_fail if kind == "fail" else gate_pass
            bucket[gate] = bucket.get(gate, 0) + 1
        elif source.startswith("hook:") and kind == "deny":
            hook = source[len("hook:"):]
            hook_deny[hook] = hook_deny.get(hook, 0) + 1
        elif source.startswith("hook:") and kind == "ask":
            hook = source[len("hook:"):]
            hook_ask[hook] = hook_ask.get(hook, 0) + 1
        elif source.startswith("review:") and kind == "finding":
            dim = source[len("review:"):]
            verdict = event.get("verdict")
            if verdict == "confirmed":
                review_confirmed[dim] = review_confirmed.get(dim, 0) + 1
            elif verdict == "refuted":
                review_refuted[dim] = review_refuted.get(dim, 0) + 1

    findings: list[Finding] = []
    if gate_fail:
        worst = max(gate_fail.items(), key=lambda kv: kv[1])
        findings.append(Finding("health", OK,
                                f"gate failing most often: {worst[0]} ({worst[1]}x)",
                                [f"{g}: {n} fail(s)" for g, n in sorted(gate_fail.items())]))
    if hook_deny:
        worst = max(hook_deny.items(), key=lambda kv: kv[1])
        findings.append(Finding("health", OK,
                                f"hook refusing most often: {worst[0]} ({worst[1]}x)",
                                [f"{h}: {n} deny(s)" for h, n in sorted(hook_deny.items())]))
    if hook_ask:
        worst = max(hook_ask.items(), key=lambda kv: kv[1])
        findings.append(Finding("health", OK,
                                f"hook asking most often: {worst[0]} ({worst[1]}x)",
                                [f"{h}: {n} ask(s)" for h, n in sorted(hook_ask.items())]))
    if review_confirmed or review_refuted:
        dims = sorted(set(review_confirmed) | set(review_refuted))
        findings.append(Finding("health", OK, "review dimensions — confirmed vs refuted", [
            f"{d}: {review_confirmed.get(d, 0)} confirmed / {review_refuted.get(d, 0)} refuted"
            for d in dims
        ]))
    if malformed:
        findings.append(Finding("health", OK, f"{malformed} malformed line(s) ignored"))
    if not findings:
        findings.append(Finding("health", OK, "log exists but records no recognised event yet"))
    return findings


CHECKS = [
    ("twins", [check_protected_dirs, check_server_roots, check_data_client, check_client_copies, check_composition_roots,
               check_shared_dirs, check_env_suffixes, check_test_command,
               check_coverage_floor, check_coverage_holes, check_token_thresholds,
               check_tdd_layers, check_gate_allowlist, check_ci_scripts, check_audit_flags,
               check_ignored_loop_paths, check_worktree_kit, check_project_config,
               check_workflow_names, check_agent_models, check_agent_efforts, check_settled_ledger]),
    ("budget", [check_rules_loaded, check_rules_budget]),
    ("wiring", [check_install_stamp, check_kit_backup, check_kit_manifest, check_hook_prerequisites,
                check_hook_wiring, check_github_protection]),
    ("links", [check_shipped_paths, check_command_references,
               check_command_references_plain, check_agent_references]),
    ("placeholders", [check_prompt_fill, check_fill_markers]),
    ("health", [check_kit_health]),
]


def main() -> int:
    source_mode = is_kit_source()
    version_file = ROOT / ".claude/VERSION"
    version = version_file.read_text(encoding="utf-8").strip() if version_file.exists() else "unknown"
    if source_mode:
        try:
            tag = subprocess.run(
                ["git", "-c", "core.fsmonitor=false", "-C", str(ROOT), "describe", "--tags", "--exact-match", "HEAD"],
                check=True, capture_output=True, text=True,
            ).stdout.strip()
        except (FileNotFoundError, subprocess.CalledProcessError):
            tag = "unknown"
    else:
        tag = f"v{version}" if version != "unknown" else "unknown"

    print(f"kit-doctor · {ROOT}")
    print(f"  version: {version} (tag: {tag})")
    if source_mode:
        print("  mode: kit source — FILL markers here are the template's own placeholders\n")
    else:
        print("  mode: installed project — a FILL left here is an unfinished adaptation\n")

    findings: list[Finding] = []
    for section, checks in CHECKS:
        print(section.upper())
        for check in checks:
            for finding in check():
                findings.append(finding)
                label = finding.status if finding.status != OK else "ok"
                print(f"  {label:<11} {finding.check:<23} {finding.summary}")
                for line in finding.evidence:
                    print(f"                                  {line}")
        print()

    failing = [f for f in findings if f.status in FAILING]
    notes = [f for f in findings if f.status == FILL]
    if failing:
        print(f"{len(failing)} divergence(s) — each one is two files that must move together.")
    else:
        print("No divergence.")
    if notes:
        print(f"{len(notes)} placeholder finding(s) — informational.")
    return 1 if failing else 0


if __name__ == "__main__":
    raise SystemExit(main())
