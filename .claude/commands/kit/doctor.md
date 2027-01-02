---
description: Kit doctor — checks that the values declared twice (rule + enforced copy) still agree, and that every shipped path, hook and command resolves
argument-hint: [nothing, or a project root to check instead of this one]
---

# /kit:doctor — do the two copies still agree?

Out of the loop, read-only, on the repository **as it stands**. Zero subagents:
everything here is deterministic, so it costs compute and not context
(`11-token-budget.md`).

**Never a gate.** Do not wire the exit code into `/loop:ship`. A rule and its enforced
copy disagreeing is a decision to take — which of the two is right — and a build
is the wrong place to take it.

## Why this exists and the other guardrails do not replace it

Half a dozen values in this kit are written **twice**: a rule states them, a hook
enforces them. Every one of those places says "change both together, never one
alone" — and nothing checked it. The failure mode is the one `01-stack.md` names
itself: *a hook matching a module nobody imports is no guardrail at all,
silently, while the table says the layer is covered.*

| What already exists | What it proves |
| --- | --- |
| The hooks | the rule they carry is applied |
| `/loop:review`, `/audit:security` | the **code** obeys the rules |
| **`/kit:doctor`** | **the rules and the hooks are still talking about the same thing** |

Nothing else in the kit reads a rule file and a hook file in the same pass.

## Run it

```bash
python3 .claude/hooks/kit-doctor.py          # this repo
python3 .claude/hooks/kit-doctor.py /path    # another checkout, after ./install.sh
```

`$ARGUMENTS`, when present, is that root. The script is in `.claude/hooks/`
because that directory ships with `install.sh`; it is **not a hook** and nothing
registers it in `settings.json` (same status as `hook-timings-report.sh`).

Exit 0 = no divergence. Exit 1 = at least one.

## What it checks

**Twins** — one value, two files, compared field by field:

| Check | The rule | The enforced copy |
| --- | --- | --- |
| `protected-dirs` | `CLAUDE.md`, "Recursive delete on" | `protected_dirs` in `.claude/project.json` |
| `data-client` | `01-stack.md`, "Where does the client live?" | `data_client.module` / `own_path` in `.claude/project.json` |
| `client-copies` | `data_client.module` in `.claude/project.json` | the client imports and mocks of `templates/feature.md`, `fixtures.md`, `patterns/react-query.md`, and the instance file excluded in `tooling-config.md` |
| `project-config` | `.claude/project.json`, read by `project_config.py` | every declared `app_roots` folder exists; an invalid file is reported, since the hooks then ignore it; tracked app code in `<folder>/src` (with a `<folder>/package.json`) that no root declares is an `INFO` naming `app_roots`, never a failure |
| `server-roots` | `02-architecture.md`, the `Server roots:` line of `## Backend` (`none` = no root; a deleted section is fine with no root) | `server_roots` in `.claude/project.json`, which aims the ship audit's `authz`; each declared root must also be a folder on disk (`MISSING` names an absent one) |
| `composition-roots` | `02-architecture.md`, the composition-root row | `data_client.composition_roots` in `.claude/project.json` |
| `shared-dirs` | `02-architecture.md`'s **Forbidden** list, plus `CLAUDE.md` | `data_client.shared_dirs` in `.claude/project.json`. One line per copy; the reviewer checklist reads the project.json list and restates neither it nor its count; the "Allowed from anywhere" list of `02-architecture.md` stays manual |
| `coverage-floor` | `05-testing.md`, lines/functions/branches | `thresholds` in `templates/tooling-config.md` |
| `coverage-holes` | `05-testing.md`, "three wiring files and only three" | the coverage `exclude` array in `tooling-config.md` |
| `token-thresholds` | `guides/11-token-budget.md`, the context markers in percent and `.token-context` in tokens | the `used >=` blocks and `PHASE_RESTART_TOKENS` in `token-statusline.py` |
| `tdd-layers` | — | `tdd_layers` in `.claude/project.json`, `TEST_FIRST`, the `mutate` globs of `/audit:mutation` |
| `gate-allowlist` | the `pnpm` calls in `/loop:ship`'s gate fence | `permissions.allow` in `settings.json` |
| `ci-scripts` | `00-project.md`, the command fence | the `run:` lines of `.github/workflows/ci.yml` |
| `ignored-loop-paths` | `docs/work/` and the shipped `.claude/` folders are versioned | `git check-ignore` on one probe path per folder; only the per-session handoff may be ignored. The ignore line `worktree-kit` names (the one matching `.claude/hooks/probe` over an untracked kit) is left to it for its `.claude/` probes only, and a `!` re-include is not an ignore, so each folder gets one remedy: a broad line (`*`) that also ignores `docs/work/` is reported here for that folder |
| `worktree-kit` | `.claude/` itself is not gitignored, so a loop worktree carries the kit | `git check-ignore -q .claude/hooks/probe` with nothing tracked under `.claude/hooks` (the probe `/loop:tracks`, `/loop:orchestrate` and the git hook share); names the ignoring line and the kit-local fork, `kit-track.py fork <slug>` |
| `audit-flags` | the `pnpm audit` line of `/loop:ship`'s gate fence | the same line in `00-project.md` and `ci.yml`, all `--prod --audit-level=high` (dev CVEs are reported apart) |
| `workflow-names` | `ci.yml`'s `name:` | the `workflow_run` trigger and `--workflow=` of `deploy.yml` |
| `agent-models` | `guides/11-token-budget.md`, the model-tier table, plus the `agent-tiers` section of its overlay for the project's own agents (the guide wins) | the `model:` line of every `.claude/agents/*.md` |
| `agent-efforts` | the Effort column of the same rows | the `effort:` line of every `.claude/agents/*.md`; a gate carries none, its effort is set at the call |
| `env-suffixes` | the `Read(!.env.<suffix>)` entries of `settings.json` | the env template suffixes of `.claude/project.json`, which the hooks let through |
| `test-command` | `00-project.md`, the command fence | the run-once test command of `.claude/project.json`; a difference is `INFO`, a project may run one file with another command |
| `settled-ledger` | `01-stack.md` names `docs/research-cache/settled.md` | that no rule file, core or addon, grew a dated table back |

`gate-allowlist` is the only twin whose divergence is **not** silent — it
interrupts. That is exactly why it belongs here: a gate added to `/loop:ship` without
its allow entry does not fail, it **asks**, someone declines it by reflex in the
middle of the batch, the other gates stay green and the ship reports success
without the check that was just added. The form matters too: a call carrying
flags (`pnpm audit --prod --audit-level=high`) needs the `Bash(pnpm audit *)` entry, and
the bare one does not cover it. A grant living only in `settings.local.json` is
reported as missing, with a note — that file does not ship, so the next checkout
has the gap back.

`agent-models` reports three different things, and only the first is a
divergence: an agent whose `model:` contradicts its row; an agent **no row
covers** (add the row: a project's own agent goes in `## agent-tiers` of
`.claude/overlays/guides/11-token-budget.md`, also where a row of an adapted
`11-token-budget.md` rule moves to; an agent nobody priced is the gap the tier
rule exists for); and a row naming an agent that has no file. It reads the row's **last** cell only — the prose cell names an agent
too, and reading it would price that agent by accident. The direction of the
failure is always the same: a new agent is started by copying its nearest
neighbour, inherits that neighbour's tier, and a **judge** ends up on the cheap
model — which is the one thing `11-token-budget.md` forbids outright.

`client-copies`, `coverage-floor`, `coverage-holes` and `tdd-layers` compare a kit
prompt (`templates/*.md`, `audit/mutation.md`) and run in the kit source only: in an
installed project the prompt is kit code that keeps the kit default, so they print
`skip` with the reason. Their project side lives in `.claude/project.json` and the
overlays.

`tdd-layers` has no rule side on purpose: the four layer words appear in
`05-testing.md` as prose among a dozen other filenames, and a parser guessing
which ones are the layers would be the least reliable check in the file. The
three **mechanical** copies are compared instead — the freeze, the coverage
floor and the mutation scope must cover the same set, or a layer is frozen and
unmeasured, which `guides/05-testing.md` calls the worst combination available.

**Budget** — the cost nothing else measures. `CLAUDE.md` and `.claude/rules/**`
are re-read in full by every session **and by the agents not marked `omitClaudeMd`**
(the agents marked `omitClaudeMd` load none of them), so a paragraph added there is a paragraph multiplied by the whole fan-out of the loop. Two
checks and one number:

- `rules-loaded` — the `@` lines of `CLAUDE.md` are the index of what every session
  loads. A rule on disk with neither an `@` line nor a `paths:` header loads at launch
  all the same: reported, because nobody priced it. One with a `paths:` header loads on
  demand and needs no `@` line; with both, the `@` line wins in silence: reported,
  remove only that import. A rule the kit
  retired (`RETIRED_RULES` in `kit-doctor.py`) is reported as such instead: carry
  over what the project changed, then delete the file.
- `rules-budget` — every loaded file declares `<!-- budget: N lines -->` on its
  first line, after the `paths:` header if any, and stays under it. A rule loaded on
  demand is held to its budget but left out of the session floor. `OVER` is a **decision**, not a defect: raise
  the number in the same commit and say what it bought, or move the overflow.
  A file with no budget line is the same gap as an agent with no model row —
  nobody priced it.

The `ok` line prints the **session floor**: total lines, characters and the
token order of magnitude paid unconditionally, per session and per subagent that loads them.
Watch that number, not the individual budgets.

**Where the overflow goes**, in this order: a hook's deny text already says it
(delete — the deny fires at the exact moment and prints the way out); a pattern
or template is read when it applies (move it there); it is a retrospective
(`.claude/guides/`). What stays is a **trap**: something that changes what an
agent does when it has never met it.

**Wiring** — `hook-wiring`: every script in `.claude/hooks/` is registered in
`settings.json`, every registered path exists, every registered `.sh` is
executable. The scripts that are not hooks (libraries, `kit-*.py` tools, test suites)
are listed in `NON_HOOKS`, in `kit-doctor.py`, and not reported. A shell
hook without `+x` **fails open**: the guardrail does not run and the write goes
through. `hook-prerequisites` is `MISSING` when `jq` is not on `PATH`: every guardrail
hook reads its input with it, and refuses everything without it. `github-protection` prints `INFO` when `gh` is authenticated and the
default branch `gh repo view` names has neither a ruleset nor classic protection
(or the latter is unreadable, HTTP 403), or has a ruleset lacking one of
`pull_request`, `non_fast_forward`, `deletion` (named; the loop record's server
barrier needs all three): informational, never a divergence, silent offline or without `gh`. The fix
is `.claude/skills/templates/ci.md`, "Repository settings". `stamp` is a
divergence when an installed project has no `.claude/INSTALL_PROFILE` (the guard
hooks read it to deny kit code): re-run `install.sh`. `kit-backup` is `INFO` naming
the latest `.claude/kit-backup/` folder `install.sh` saved replaced kit code into.
`kit-manifest` (installed only) is `MISSING` when `.claude/kit-manifest` is absent
(the hooks then treat every prompt as kit code) or lists a prompt gone from disk:
re-run `install.sh`.

**Links** — `shipped-paths`, `command-refs`, `agent-refs`: every `.claude/**`
path, every backticked slash-command and every `` `x` agent `` named by a doc has a
file behind it. `command-refs-plain` does the same for a command name written without
backticks, in a title, a diagram or a shell example. A glob (`patterns/edge-function*.md`) is satisfied by one match.
Paths under `docs/work|product|prd|stories|architecture|specs` are **not**
checked — `CLAUDE.md` declares them produced by the loop, so absent is their
normal state. Nor are `.claude/overlays/**` and `.claude/recipes/**`: the project
writes them, and `.claude/kit-manifest` in the kit source, where install.sh never ran.

**Only kit-owned docs are scanned** — `CLAUDE.md`, `AGENTS.md`, `.claude/**` and
the three scanned `docs/` files the installer ships (`docs/Claude_Workflows.md`,
`docs/ADAPTATION.md`, `docs/measuring-the-loop.md`). An installed project's own README and
docs name that project's commands and paths, which this file knows nothing
about, and a doctor reporting someone else's vocabulary as broken is a doctor
that gets turned off. Same reason a backticked slash-token on a line carrying an
HTTP verb is read as a route, not a command.

**Placeholders** — `prompt-fill` (kit source only): a FILL marker in a kit prompt,
core or addon, is a `DIVERGENCE`: the value belongs in an overlay. `fill-markers`
scans `CLAUDE.md`, the rules and the overlays: counted, never a failure. The script says
which mode it is in, and that changes what the count means: in the kit source
they are the overlay templates' own notes, in an installed project they are an
unfinished adaptation.

**History** — `health` sums up `.claude/.kit-health.jsonl`: gate passes and failures, what
the hooks refused or asked, review findings confirmed or refuted. Never a failure.

## Reading the output

| Status | Meaning | What you do |
| --- | --- | --- |
| `DIVERGENCE` | two copies of one value disagree | decide which side is right, fix **both** |
| `MISSING` | a path, hook or command named by a doc has nothing behind it | fix the link, or ship the file |
| `OVER` | a loaded file passed its declared line budget | move the overflow, or raise the number **and say what it bought** |
| `FILL` | a placeholder | informational |
| `skip` | source file absent, or shipped by an addon that is not installed | nothing |

## Your job, after the script

The script says the two files disagree. **It cannot say which one is right** —
that is the whole reason this is a command and not a hook.

1. For each `DIVERGENCE`, open both sides and decide. The default reading:
   **the hook is what actually runs, the rule is what everyone believes.** So a
   divergence is usually the rule being wrong in the reader's head and right on
   disk, or the reverse — say which, in one line, before touching anything.
2. **Both sides move together, in the same edit.** Fixing only the file that
   looked wrong is how the pair drifted in the first place.
3. A `MISSING` link is either a rename that missed a reference (fix the
   reference) or a file that was planned and never written (say so — do not
   invent it).
4. Then ask before writing. This command reports; the fixes are yours to
   approve, like every `/audit:*`.

Do **not** paste the raw output back as the answer. Report the divergences, the
decision each one needs, and nothing else — a clean run is one line.

## What it deliberately does not check

- **Prose that contradicts prose.** Two rules disagreeing in words is a
  `/loop:review` matter, not a parser's.
- **The addon wiring beyond file presence** — `fastapi.external_clients`, the backend
  gates in the `extra-gates` section of `.claude/overlays/commands/loop/ship.md`, `07-backend.md` in the reviewer's dimensions. The
  addon README lists them; they are prose edits inside larger files, and a false
  positive there would cost more than the check is worth.
- **`package.json` scripts against `00-project.md`.** Worth adding the day this
  kit is checked inside a real app rather than as a template.

## Adding a twin

One function returning a `Finding` list, appended to `CHECKS` in
`kit-doctor.py`. Use `compare()` so the output keeps naming **both files** — a
finding that names one side is a finding nobody can act on. A check whose source
file is absent returns `skip`, never a failure: an installed project may have
dropped a template on purpose.
