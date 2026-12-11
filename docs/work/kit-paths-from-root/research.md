# Research: kit-paths-from-root   (entry: docs/specs/kit-paths-from-root.md)
Token profile: economy

## Pattern to follow
- Multi-call shell script with a stubbed gh: `.claude/scripts/loop-pr-state.sh` itself and its suite `test-hooks.sh:5782-5862` (`lp_pr_shim` fake gh with fixtures `repo.json`, `pr-<branch with / as _>.json`, `fail`, `pr-*.exit`; `lp_state <id> <shim> <want> <args…>` asserts exact stdout + exit 0; ids LP45, LP46-46.6 `--chain`, LP47-47.6).
- Git-root lookup in Python: `.claude/hooks/loop-record.py:103` (`git -C <cwd> rev-parse --show-toplevel`); `kit-track.py:66-80` `main_root()` is require-root (refuses subdir and worktrees) — not the shape wanted here.
- Gate-route suite: `.claude/hooks/test-gate-route.sh` (513 lines): scratch repo `:6-9`, `kgr()` `:14` = `env -C "$REPO" python3 -I "$ROUTE" "$@"`, `ok`/`refused` helpers `:15-25`, fixture `:65-87`, cases `G<n>`.

## Wiring points
- `loop-pr-state.sh`: arg parse `:19-27` (`--chain` only as `$1`; `$# -ne 1`, empty or `-*` → usage exit 2); gh/jq preflight `:29`; default branch once `:31-32`; `pr_fields` `:35-49`; hop loop `:51-86`, every outcome `exit 0` (`:58,62,63,65,68-69,72-73,76-77,81-82`).
- `kit-gate-route.py`: `main` `:596-613` (`snapshot <plan>`, `diff <plan> {fix|feature}`, `route <input>`); the only argument→Path conversion is `gate_dir` `:84-95` (refuses absolute, len≠4, not `docs/work`, `.`/`..`), used by `command_route` `:547-570`, `plan_argument` `:573-577`, `command_snapshot` `:580`, `command_diff` `:589`. Git calls `git()` `:104-110`, `snapshot_tree` `:113-121`, `resolve` `:124-133` all run in cwd; `diff_text` `:153-154` pathspec `-- . <excludes>`.
- Shell guard kit-cwd: cwd `GUARD_BASE` = input `.cwd` / `CLAUDE_PROJECT_DIR` / `$PWD` (`prevent-destructive-commands.sh:246-248`); `GUARD_AUTO_TREE` = toplevel of `GUARD_BASE` (`:257`); `GUARD_PROJECT_REAL` (`:593-595`); `GUARD_ASK_Q` set `:862`, truncated 200 chars `:867-868`; deny `:1111-1113`, text static except `$GUARD_ASK_Q`.
- Prompts: `--mode` without "alone": `plan.md:73`, `plan.md:156`, `review.md:298`, `interface.md:64`; `orchestrate.md:42` and `:216` say "alone" in another sense; `:434` (check fresh) has no "alone". Per-branch loop-pr-state: `orchestrate.md:145-146`, `tracks.md:23-24`.

## Reusable
- `lp_pr_shim` / `lp_state` test helpers (`test-hooks.sh:5782-5820`) — extend, do not rewrite.
- `loop-record.py:103` top-level lookup shape.
- `GUARD_BASE`, `GUARD_AUTO_TREE`, `GUARD_PROJECT_REAL` already computed in the guard.
- Allow globs `Bash(.claude/scripts/loop-pr-state.sh *)` (`install.sh:406`, `.claude/settings.json:57`) already match a multi-branch call: no settings change.

## Blast radius
- `loop-pr-state.sh` consumers parsing a single word: `small-dispatch-check.sh:64-68` (`merged_on_github`, exact `closable`/`stacked:*`, called per ticket `:140`), `ship.md:235`, `orchestrate.md`, `tracks.md`. Single-branch output must stay byte-identical.
- Prose pins on loop-pr-state wording: `test-workflow-contracts.sh:1472` (PK26), `:1495` (PK35), `:1548` (PK43), `:1829` (WT24.3).
- `--mode` pins: `test-workflow-contracts.sh:1620-1621` (AMC15 substring in orchestrate), `:1670` (AMC25 order in Phase 0 step 2), `:1728` (AMC26.10); allow strings `test-install.sh:1058`, `test-workflow-contracts.sh:801`. No test pins "alone". Keep the substring `python3 .claude/hooks/loop-record.py --mode` intact.
- PK51 (`test-workflow-contracts.sh:1856-1860`): no pipe into `.claude/(hooks|scripts)/` in prompts — the multi-branch example must not pipe.
- kit-cwd text: only the substring `kit-cwd` is pinned (fixtures `.claude/hooks/fixtures/_harness/shell-guard.jsonl`, 83 rows, `"reason":"kit-cwd"`, checked as substring `test-hooks.sh:96-111`, run `:962-1005`).
- Install: `install.sh:348` copies all hooks/scripts; nothing per-script. Doc mention `docs/Claude_Workflows.md:721`.
- Lint: shellcheck `-S warning` on hooks/scripts `.sh`; ruff `E4,E7,E9,F` on `.claude/hooks`, `.claude/scripts` (`kit-lint.sh`).

## Live DB state
n/a

## External surface
n/a

## Écarts avec la vue
- mineur — prompts `{plan,review,interface,orchestrate,tracks}.md` pour `--mode` → `tracks.md` n'a aucune mention de `--mode` (seulement `--clear` `:30`); les mentions sont dans plan/review/interface/orchestrate (`plan.md:73,156`, `review.md:298`, `interface.md:64`, `orchestrate.md:434`).
- mineur — tests « test-hooks.sh, test-gate-route.sh, hypothèse » → loop-pr-state dans `test-hooks.sh:5822-5862` (confirmé); le texte kit-cwd n'est pas testé dans test-hooks.sh mais par la fixture `shell-guard.jsonl` (substring `kit-cwd`).
- mineur — un troisième appelant par ticket existe: `small-dispatch-check.sh:140` (boucle shell interne, sortie un mot) — hors vue, inchangé si la sortie mono-branche reste identique.
- mineur — kit-gate-route: la vue parle de `route`; `snapshot` et `diff` passent aussi par `gate_dir` et lancent git dans le cwd (`:104-133`, `:153-154`).

Écarts majeurs : aucun.

## Traps (points of vigilance for the review)
- loop-pr-state single-branch output and exit codes must stay byte-identical (consumers `small-dispatch-check.sh:64-68`, LP45-LP47 cases).
- Moving the hop loop into a function: every `exit 0` becomes `return`; `hops` and `merged_at` reset per branch; the default branch is read once; usage must reject a `-*` argument at any position, not only the first.
- `--chain` stays a leading flag only; a later `--chain` is a branch-shaped usage error, not a flag.
- kit-gate-route from a subdirectory: resolving only the input path is not enough — `git add -A` (`:120`) is repo-wide while the diff pathspec `-- .` (`:153-154`) is cwd-limited; root resolution must make git run at the top level too (e.g. `git -C <root>` or chdir to root), or `snapshot`/`diff` drift.
- `gate_dir` allow check (`docs/work/<slug>/<file>`) must not loosen; absolute paths stay refused.
- kit-gate-route runs under `python3 -I` with no sibling imports: no import of `project_config`.
- kit-cwd deny: condition unchanged; keep the `kit-cwd:` prefix; the full reason feeds `.kit-health.jsonl` — keep it one deny string.
- Prompt edits must keep `python3 .claude/hooks/loop-record.py --mode` as an intact substring and the AMC25 order; no pipe into a kit script (PK51).

## Open questions
1. kit-gate-route root: when cwd is a subfolder of the work tree, should the script resolve every path and run every git call from the top level (chdir to `git rev-parse --show-toplevel` at start — fixes `route`, `snapshot` and `diff` alike), or only fall back for a `route` input missing from cwd as the spec words it? Research suggests the first: the spec's narrower form leaves `snapshot`/`diff` broken from a subfolder.
2. Multi-branch output when one branch's gh call fails: print `<branch> unknown` and continue with the next (exit 0), as each single call would — confirm.
3. Spec (d) names `tracks.md` for `--mode`: nothing there to change; only its per-branch loop-pr-state line (`tracks.md:23-24`) gets the multi-branch form — confirm.
