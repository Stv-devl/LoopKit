# Research: simpler PR body — changed files tree and database table   (entry: docs/specs/pr-human-body.md)
Token profile: economy

Base: main 64979a8 (PR #30 plan-control-view merged). One `explorer` map, spot-checked on the main thread.

## Pattern to follow
- Script: `.claude/hooks/kit-pr-assets.py`. It is a Python kit script that prints to stdout and reads git through a `git()` helper (:188-193), takes `changed_paths(base)` from `git -c core.quotePath=false diff --name-only` (:274-287), and has argparse subcommands with `--base` (`build_parser` :368-394).
- Its test: `.claude/hooks/test-pr-assets.sh`, a bash suite (no pytest in the kit). Env isolation sits near :11 (`GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1`), scratch is `mktemp -d` at :12, the fixture repo is built at :68-77, and synthetic commits at :96-106. A simpler `put()` + `add -A` + commit style is at `.claude/hooks/test-audit-surface.sh:40-51`.

## Wiring points
- PR template: `.claude/agents/github.md:64-94`. The current order is: summary :68 · `**Decided without you**` :70 · `**Contract contradiction**` :72 · `**Where to look**` :74 · `**Pour toi :**` :76 · `**Uncertain**` :78 · commit list `- \`<sha>\`` :80-81 · `**Screenshots** —` :83 · `**Guarded files touched**` :85 · `**Frozen cases**` :87 · `**Open questions**` :89 · `**Review**` :91 · `**Gates**` :93.
- Rules around it: github.md :55 ("a one-line summary, where to look, then one line per commit"), :96-107 (fixed order, empty blocks dropped) and :113-115 ("One line per commit … fifteen commits gets fifteen lines").
- Ship-side note: `.claude/commands/loop/ship.md:200-211`, step 2 of `### 4bis. Integrate`, where the main thread writes `docs/work/<slug>/pr-body.md`. It names the `**Pour toi :**` line, Frozen cases, Open questions, Review, Gates and Screenshots, plus the placement of the guarded block, Decided and Contract contradiction at :204-210. Screenshots are also at :185.
- Guarded block: `loop-record.py:720` `GUARDED_HEADER = "### Guarded files touched"`. The hook inserts the block verbatim, so the template's bold label at github.md:85 is only a placeholder for it.
- CI: `.github/workflows/kit-ci.yml`. A new test suite needs its own `run:` step (the existing ones are at :56-80).

## Reusable
- `git()` and the quotePath handling in `kit-pr-assets.py`. Do not reinvent the diff call.
- The `in_order` / `has_in` / `pk` helpers in `test-workflow-contracts.sh` (used at :1443, :1962).
- The fixture-repo builder pattern in `test-pr-assets.sh:68-77`.
- `/database:migration` file format, `.claude/commands/database/migration.md`: `YYYYMMDDHHMMSS_description.sql` (:26), one file holding `-- UP` / `BEGIN … COMMIT;` and then `-- DOWN` / `BEGIN; -- Rollback COMMIT;` (:33-45), "Always include the DOWN section" (:51). No `*.down.sql`.

## Blast radius
Checks that pin the current order or the commit list. All of them must move:
- `test-workflow-contracts.sh:1443` PK32 and `:1567` AMC10, identical: `in_order` over the whole github.md, first occurrences of Contract contradiction → Screenshots → Guarded files touched → Frozen cases → Open questions → Review → Gates. PK32.2 :1444 checks `--body-file`.
- `test-workflow-contracts.sh:962-969`, the template order loop between `'**Body**: in this order'` and `'### The rules that make it short'`. Its needles include `'**Uncertain**'` and `'- \`<sha>\`'`, so it fails once those are removed. That is intended.
- `:971` needs `'one line per commit'` (grep -F, satisfied today by github.md:55). It has to change along with the commit list.
- `:1962` PK71.9 checks `in_order` Where to look → `**Pour toi :**` → Uncertain. `:1963` PK71.9b checks ship.md for "the `**Pour toi :**` line". `:1964` PK71.17 checks the `docs/work/<slug>/plan.md in \`moi\`` text.
- `:765` plus `test-install.sh:991-992` pin the settings allow-list. They only matter if the new script gets an allow entry (`install.sh:392-393` pattern). `test-install.sh:110-111` asserts that kit-pr-assets has **no** allow entry.
- `kit-doctor.py:941-949` `NON_HOOKS`: a new `kit-*.py` under `.claude/hooks/` must be listed there, or the wiring check (~:1039-1044) reports it as muted. A file under `.claude/scripts/` is outside that scan.
- `install.sh:334` copies scripts by glob and `:904` chmods `scripts/*.sh` only. No list to update.
- Prose restatements (not checks): `README.md:93`, `:114`, `:117`; `docs/Claude_Workflows.md:353`; `.claude/commands/loop/orchestrate.md:61`, `:289`.
- New next ids: **PK72**, **AMC26** (highest used: PK71.17, AMC25.x).

## Live DB state
n/a. The kit repo has no database, and the script reads migration files in the diff only.

## External surface
n/a. Local git only, no third party.

## Écarts avec la vue
The spec has **no `## Pour toi` section**. It was written 2026-11-28, before PR #30 made that section mandatory in `auto` specs. There is no view line to confirm or refute. Contract-level gaps the probes found:
- majeur — the spec assumes `plan-control-view` is still in progress and that, if merged first, its line "becomes `**Plan**:` (English) and sits after `**Gates**`" (spec :60-65). It **is** merged: the line is `**Pour toi :**` at github.md:76, between Where to look and Uncertain, pinned by PK71.9/9b/17. The spec's "Visible" order (:48-50) does not list it.
- mineur — the spec's visible order puts `**Decided without you**` after `**Where to look**`. Today it is the first block after the summary (github.md:70), and ship.md:204-210 says Decided and Contract contradiction sit right after the summary.
- mineur — the spec writes `### Guarded files touched` and the template writes `**Guarded files touched**`. The real block is the `###` header (`loop-record.py:720`), so the spec is right and the template label is only a placeholder.

## Traps (points of vigilance for the review)
- `guarded_block_check` (`enforce-git-workflow.sh:2164-2187`) is a substring test (`[[ "$body" == *"$block"* ]]`, :2179, :2185) with no line or heading anchor. The block passes inside `<details>` only if its own bytes, newlines included, stay contiguous: no indent, no `>` quoting, no reflow. No test covers that case yet. Add a G22-family case to `test-hooks.sh` (existing G22 cases :7488-7518; `am_expected_block` :7058-7064).
- The ATTRIBUTION_RE check on `--body-file` (`enforce-git-workflow.sh:1982`, :2084-2090) still applies. The script output must never emit anything that matches it.
- PK32 and AMC10 use `in_order` on the **first** occurrence in the whole github.md. Any earlier mention of a label in prose (for example in the rules at :55) makes the check pass on the wrong occurrence, so scope the check to the template section the way :962 does.
- `<details>` in GitHub markdown needs a blank line after `</summary>`, or the folded markdown renders raw.
- Paths with spaces or non-ASCII characters need `core.quotePath=false`, as kit-pr-assets does. Renames need `--find-renames` with `--name-status`/`--numstat` (numstat prints `old => new`, or `{a => b}` in compact form, unless `-z` is used). Binary files show `-\t-` in numstat.
- `.claude/hooks/*.py` vs `.claude/scripts/`: the location decides the kit-doctor `NON_HOOKS` entry and the shellcheck/ruff coverage. kit-lint globs cover both.
- ruff and shellcheck are not installed locally. Run `uvx ruff@0.17.4` and `uvx --from shellcheck-py shellcheck` before ship. This is a lesson from PR #24.
- The kit's own writes to `.claude/hooks/*`, `.claude/scripts/*`, `.claude/agents/*` and suites are denied in `auto` (spec auto-mode V8), so EXECUTE is expected to blocked-stop. The user kept `auto` anyway (asked 2026-11-29).

## Open questions
1. Where does the `**Pour toi :**` line go now that #30 is merged? (a) Keep it as is, visible right after `**Where to look**`. (b) Apply the spec's fallback: rename it `**Plan**:` and move it after `**Gates**`. PK71.9/9b/17 follow either way.
2. Position of `**Decided without you**`: (a) after `**Where to look**`, as the spec says, or (b) first after the summary, as today?
3. Drop the `+ ~ -` marker and keep only `+N −M` (`deleted` for a removed file)? The spec leaves this to the plan gate.
4. Script location and language: `.claude/hooks/kit-pr-body.py` (Python, next to kit-pr-assets, needs a `NON_HOOKS` entry) or `.claude/scripts/pr-body.py`? Allow-list entry: none, following the kit-pr-assets precedent?
5. Prose restatements (`README.md:93,114,117`, `docs/Claude_Workflows.md:353`, `orchestrate.md:61,289`): update them in this pass, though the spec's Scope IN names only github.md, ship.md and the checks? Leaving them unchanged keeps the old order in the docs.
6. Rollback `✔` rule: does a `-- DOWN` section holding at least one SQL statement other than `BEGIN;`/`COMMIT;`/comments count, while an empty template counts `✘`?
7. "Under a `migrations/` directory": any path segment named `migrations`, wherever it is (there is no registered folder in this repo, `/database:migration`'s `## migrations` slot is unfilled)?
