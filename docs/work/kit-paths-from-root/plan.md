# Plan: kit scripts work from a subfolder and over several branches   (entry: docs/specs/kit-paths-from-root.md · research: docs/work/kit-paths-from-root/research.md · design: n/a)
Token profile: economy
Base: d2713ee

## Skips
- DB, Backend, Front, Wiring: SKIP — kit scripts, one guard text and prompts; install copies hooks/scripts wholesale (`install.sh:348`), allow globs already match a multi-branch call (`install.sh:406`, `.claude/settings.json:57`).
- INTERFACE: SKIP — no screen.
- test-writer: SKIP — its guard refuses kit shell suites (same as the previous kit passes); the main thread writes each RED, runs it, observes the failure, then the GREEN.

## Write chain (sequential)
One surface at a time, RED (cases added, suite run, failure observed) → GREEN (code) → suite green, then the next surface:
1. loop-pr-state multi-branch — RED: MPS1-MPS5 in `test-hooks.sh` (new `run_pr_state_multi_cases`, called right after `run_loop_to_pr_step6_cases` wherever that one is dispatched, `--lp-only` included); run `bash .claude/hooks/test-hooks.sh --lp-only` → MPS1 fails (usage exit 2 today). GREEN: `.claude/scripts/loop-pr-state.sh`.
2. kit-gate-route root — RED: G51-G56 appended to `test-gate-route.sh` before the final `echo`; run it → G51 fails (`cannot read` / path refusal from a subfolder). GREEN: `.claude/hooks/kit-gate-route.py`.
3. kit-cwd text — RED: fixture rows X24.485, X24.486 in `.claude/hooks/fixtures/_harness/shell-guard.jsonl`; run `bash .claude/hooks/test-hooks.sh --sg-only '^X24\.48[56]$'` (`test-hooks.sh:9077-9078`; a bare `SG_FILTER=` is reset at `:11`) → both fail on `_expect_reason`. GREEN: deny text in `prevent-destructive-commands.sh:1113`.
4. Prompts — RED: PK73, PK74 in `test-workflow-contracts.sh` after the PK72 block; run it → both fail. GREEN: the prompt lines, plus `docs/Claude_Workflows.md:721` if it describes the single-branch usage as the only form.
5. Tests: `test-hooks.sh` (full), `test-gate-route.sh`, `test-workflow-contracts.sh`, `test-install.sh`, `.claude/scripts/kit-lint.sh` at ship.
6. Refactor: none planned beyond the per-branch function.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: the shell guard (`prevent-destructive-commands.sh`) — text only.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/scripts/loop-pr-state.sh` | Edit | N branches; per-branch function; usage update |
| `.claude/hooks/kit-gate-route.py` | Edit | move to the git top level when the slug dir is missing from cwd |
| `.claude/hooks/prevent-destructive-commands.sh` | Edit | kit-cwd deny appends cwd and root |
| `.claude/commands/loop/plan.md` | Edit | `--mode` lines `:73`, `:156` say alone |
| `.claude/commands/loop/review.md` | Edit | `--mode` line `:298` says alone |
| `.claude/commands/loop/interface.md` | Edit | `--mode` line `:64` says alone |
| `.claude/commands/loop/orchestrate.md` | Edit | `--mode` line `:434` says alone; `:145-146` multi-branch form |
| `.claude/commands/loop/tracks.md` | Edit | `:23-24` multi-branch form |
| `docs/Claude_Workflows.md` | Edit (only if `:721` states single-branch usage) | usage line |
| `.claude/hooks/test-hooks.sh` | Edit | MPS1-MPS5 |
| `.claude/hooks/test-gate-route.sh` | Edit | G51-G56 |
| `.claude/hooks/fixtures/_harness/shell-guard.jsonl` | Edit | X24.485, X24.486 |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | PK73, PK74 |

Permission widening: none

## Contracts
- `loop-pr-state.sh [--chain] <branch> [<branch>…]`
  - `--chain` is recognised only as `$1`. Usage (stderr `usage: loop-pr-state.sh [--chain] <branch> [<branch>…]`, stdout empty, exit 2) when no branch is left, or any remaining argument is empty or starts with `-`.
  - gh/jq preflight and the default-branch read happen once. When either fails, every branch reports `unknown`.
  - One branch: stdout exactly the single word printed today (byte-identical, `small-dispatch-check.sh:64-68` parses it).
  - Two or more: one line per branch, in argument order, `<branch> <word>`, where `<word>` is what the single-branch call would print for it. Exit 0.
  - The hop loop becomes a function printing the word; `hops` and `merged_at` start fresh for each branch; every former `exit 0` inside it is a `return`.
- `kit-gate-route.py` — root rule, applied in `main()` to the path argument of `route`, `snapshot` and `diff`, after `gate_dir`'s shape check (which is unchanged, still refuses absolute, `..`, not `docs/work/<slug>/<file>`):
  - if `docs/work/<slug>` is an existing directory from cwd → nothing changes (today's behaviour);
  - else, `git rev-parse --show-toplevel` from cwd; on success and when it differs from cwd → `os.chdir` to it, so the path is read and every git call (snapshot `add -A`, diff `-- .`) runs at the top level of the work tree containing cwd (a linked worktree's top level is itself);
  - git failing (not a repo) → nothing changes, the command then fails as today (`cannot read …`, exit 2).
  - No import beyond the standard library (`python3 -I`).
- kit-cwd deny (`prevent-destructive-commands.sh:1113`): same condition, same `kit-cwd:` opening and existing text; appended, when a root is known: `\n\nThe shell is in '<cwd>'; the root to aim at is '<root>'.`, where `<cwd>` is `GUARD_BASE` and `<root>` is `GUARD_AUTO_TREE` when non-empty, else `GUARD_PROJECT_REAL` when non-empty; with neither, nothing is appended.
- Prompts: every line holding `python3 .claude/hooks/loop-record.py --mode` in `plan.md`, `review.md`, `interface.md`, `orchestrate.md` also holds the word `alone` (for the parenthesised forms: `` (`python3 .claude/hooks/loop-record.py --mode`, alone in its own Bash call, prints `auto` ``); the substring and the AMC25 order are kept. `orchestrate.md` and `tracks.md` closing checks keep `loop-pr-state.sh --chain <its branch>` and add: several handoffs → one call, `.claude/scripts/loop-pr-state.sh --chain <branch> <branch>…`, one `<branch> <word>` line each. No pipe into a kit script (PK51).

## Test plan (gate — validated before EXECUTE)
No layer matches the test-first matcher (kit files, not `src/`/`shared/`); the cases below are still written and observed failing before their code, as in the previous kit passes. Expected values are literals.

### `.claude/hooks/test-hooks.sh` — `run_pr_state_multi_cases` (reuses `lp_pr_shim`, `lp_pr`, `lp_state`)
**Core behaviour**
- [ ] MPS1 `--chain feat/s1 feat/s2`, s1 MERGED into feat/a then feat/a MERGED into main later, s2 OPEN into main → stdout `feat/s1 closable` newline `feat/s2 open`, exit 0.
- [ ] MPS2 arguments in the other order without `--chain`, `feat/s2 feat/s1` → `feat/s2 open` newline `feat/s1 stacked:feat/a` (order follows the arguments; no chain hop).
**Business rules**
- [ ] MPS3 per-branch reset: `--chain feat/s1 feat/s9`, s1 as in MPS1 (one hop), s9 with no PR → `feat/s1 closable` newline `feat/s9 none` (a hop count carried over would print `stacked:feat/s9`).
- [ ] MPS4 gh failing (`fail` file) with `feat/s1 feat/s2` → `feat/s1 unknown` newline `feat/s2 unknown`, exit 0.
- [ ] MPS4.2 one branch's `gh pr view` fails (`pr-feat_s1.exit` = 4 with an auth error on stderr), preflight fine, `feat/s1 feat/s2` with s2 OPEN → `feat/s1 unknown` newline `feat/s2 open`, exit 0.
**Edge cases**
- [ ] MPS5 usage: `feat/s1 -x` → exit 2 and empty stdout; `--chain feat/s1 --chain` → exit 2 and empty stdout; `--chain` alone → exit 2.
Single-branch output stays covered by LP45-LP47.6, unchanged.

### `.claude/hooks/test-gate-route.sh` — appended before `echo 'gate route fixtures: green.'`
`fix-base` is copied before G53 and restored after it, so the file ends as it was.
**Core behaviour**
- [ ] G51 `route docs/work/t/<plan-mode file>` run with cwd `$REPO/sub` (new empty dir) → exit 0, JSON `.mode == "plan"`, and `$REPO/sub/docs` does not exist.
- [ ] G52 `diff docs/work/t/plan.md feature` from `$REPO/sub` → stdout identical to the same call from `$REPO`, non-empty, and contains `a.ts` (a file outside `sub`).
**Business rules**
- [ ] G53 `snapshot docs/work/t/plan.md`: save `fix-base` (and `fix-base.round` if present) to `$SCRATCH`; call it from `$REPO`, keep the printed sha; restore the saved copies; call it from `$REPO/sub` → prints the same sha, `$REPO/docs/work/t/fix-base` holds that sha, and `$REPO/sub/docs` does not exist; then restore the saved copies again. (The restore between the two calls is required: `git add -A` puts the untracked `fix-base` into the snapshot tree, so a rewritten `fix-base` changes the sha.)
- [ ] G54 linked worktree: `git -C "$REPO" worktree add -q "$SCRATCH/wt" HEAD`, a plan-mode input only at `$SCRATCH/wt/docs/work/t/w.json`, cwd `$SCRATCH/wt/sub` → exit 0, `.mode == "plan"` (read from the worktree, `$REPO` has no `w.json`).
**Edge cases**
- [ ] G55 from `$REPO/sub`, `route docs/work/t/absent.json` (missing everywhere) → exit 2, stderr contains `cannot read`.
- [ ] G56 cwd `$REPO/nest` holding its own `docs/work/t/n.json` (review mode), no `n.json` at `$REPO` → exit 0, `.mode == "review"` (an existing relative slug dir is used as today).

### `.claude/hooks/fixtures/_harness/shell-guard.jsonl`
- [ ] X24.485 deny, cwd `__PROJECT_ROOT__/docs/x` (absent dir), `bash .claude/hooks/test-hooks.sh`, `_expect_reason` via `reason`: `The shell is in '__PROJECT_ROOT__/docs/x'; the root to aim at is '__PROJECT_ROOT__'.`
- [ ] X24.486 deny, cwd `__PROJECT_ROOT__/docs` (existing dir), `.claude/scripts/loop-pr-state.sh --chain feat/a`, reason `The shell is in '__PROJECT_ROOT__/docs'; the root to aim at is '__PROJECT_ROOT__'.`
The 83 existing `kit-cwd` rows keep their verdicts (substring `kit-cwd` still in the reason).

### `.claude/hooks/test-workflow-contracts.sh`
- [ ] PK73 in `plan.md`, `review.md`, `interface.md`, `orchestrate.md`, every line containing `python3 .claude/hooks/loop-record.py --mode` also contains `alone`; at least one such line per file.
- [ ] PK74 `orchestrate.md` and `tracks.md` each contain `loop-pr-state.sh --chain <branch> <branch>…`.

## Vigilance (carried from research)
- Single-branch output and exit codes byte-identical (LP45-LP47.6, `small-dispatch-check.sh:64-68`).
- Inside the per-branch function no `exit` remains; `hops`/`merged_at` reset per branch; default branch read once; `-*` refused at any position; `--chain` only as `$1`.
- kit-gate-route: git must run at the top level too, not only the path read (`git add -A` `:120` vs `-- .` `:153-154`); `gate_dir` never loosens; absolute paths still refused; stdlib only under `python3 -I`.
- kit-cwd: condition unchanged; `kit-cwd:` prefix kept; one deny string.
- Prompts: `python3 .claude/hooks/loop-record.py --mode` substring and AMC25 order kept; PK26/PK35/PK43/WT24.3 substrings kept; no pipe into a kit script (PK51).
- G53 must restore `fix-base` between its two calls and after it, so no later case depends on the new sha; the worktree of G54 lives under `$SCRATCH` (removed by the trap).
- Plan critic F1: a per-branch gh failure must `return`, never `exit`, so the next branches still print (MPS4.2).
- Plan critic F2 (interpretation): the root trigger is the slug dir `docs/work/<slug>` missing from cwd, not the file; a stray slug dir under a subfolder without the file fails with `cannot read` (open question 1 at the gate).
- Plan critic F4: the shell-guard RED runs with `--sg-only`, not `SG_FILTER=`.
- Plan critic F5: X24.485/486 expect the logical `__PROJECT_ROOT__`; the guard prints physical paths (`git rev-parse`, `cwk_real_path`), equal on a checkout path without symlinks — the CI and local paths have none.

## Acceptance criteria (carried from the entry artifact)
- [ ] `loop-pr-state.sh --chain <one branch>` prints exactly what it prints today (single word); usage errors unchanged (no branch, a branch starting with `-` → exit 2).
- [ ] `loop-pr-state.sh --chain b1 b2` with stubbed `gh` prints `b1 <word>` then `b2 <word>`, each word computed as the single-branch call would; a `-x` argument anywhere → usage, exit 2.
- [ ] `kit-gate-route.py route docs/work/<slug>/route-plan-1.json` run from a subfolder of the repo reads the file at the git top level; from a worktree subfolder it reads the worktree's file; a path missing at both places still fails with `cannot read`.
- [ ] The kit-cwd deny, for a relative kit script run from a subfolder, contains the current directory and the project root; every existing kit-cwd allow/deny case in `test-hooks.sh` keeps its verdict.
- [ ] `grep` over the five prompts finds no `loop-record.py --mode` mention without "alone"; `test-workflow-contracts.sh` and the whole hook suite stay green.

## Open questions (research) — proposed answers, for the gate
1. Root for `route` only, or `route`/`snapshot`/`diff`? → all three, triggered when `docs/work/<slug>` is missing from cwd (G52, G53). The spec's "missing from cwd" condition is kept; the extension makes git run at the top level, without which `diff` from a subfolder is silently truncated.
2. One branch's gh failure in a multi call → `<branch> unknown`, continue, exit 0 (MPS4 covers the global failure; per-branch failure follows the same single-call word).
3. `tracks.md` has no `--mode` line → only its loop-pr-state line changes (PK74); PK73 covers the four files that have one.

## Plan critic
- completeness: 95
- quality: 92
- surviving blockers: none
- Pass 1: F3 Major (G53 could not pass: fix-base rewritten between the two snapshot calls), confirmed by the verifier, rewritten; F1, F2, F4, F5 → Vigilance; MPS4.2 added for F1.
- Pass 2: clear.

## Gate
- 2026-12-11 arbiter go (test plan gate, auto). Frozen cases to amend: none. Permission widening: none.
- Contract: as written (Contract gate, user, 2026-12-11).
- Open question 1, root scope → `route`/`snapshot`/`diff`, triggered by `docs/work/<slug>` missing from cwd.
- Open question 2, per-branch gh failure → `<branch> unknown`, continue, exit 0 (MPS4.2).
- Open question 3, tracks.md → only its loop-pr-state line (PK74); PK73 covers the four files with a `--mode` line.
- The test-writer is skipped (its guard refuses kit shell suites); the main thread writes each RED.
