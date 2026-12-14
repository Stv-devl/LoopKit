# Research: suites-sigpipe-flake   (entry: docs/specs/suites-sigpipe-flake.md)
Token profile: economy

One `explorer` map (regex over `git ls-files '*.sh'`, 49 files), spot-checked on the main thread.

## Pattern to follow
- kit-lint step shape: `report <step> <rc> <output>` (.claude/scripts/kit-lint.sh:47) prints
  `kit-lint: <step> ok` or the output then `FAIL`, sets STATUS=1. A pure-grep step needs no `probe`
  (no uvx runner). Steps: shellcheck :59, ruff :67, actionlint :76, actionlint-targets :85…; exit :114.
- kit-lint suite: .claude/hooks/test-kit-lint.sh (KL1-KL11, `# KL<n>` comments, stub `uvx` on PATH
  :30-50, `run_gate` with `KIT_LINT_ROOT` :61-67, last line :175 `green (11 cases)` hard-coded).
- Negative-check style already settled in the kit: `if grep …; then exit 1; fi`
  (docs/work/harness-cd/plan.md:21).

## Wiring points
- kit-lint.sh runs from ship's `extra-gates` (.claude/overlays/commands/loop/ship.md:11) and its suite
  runs in kit-ci `suites` (kit-ci.yml:83-84). kit-ci.yml's `lint` job runs its own steps (:35-58),
  not kit-lint.sh.
- Full set: .claude/scripts/kit-suites.sh (~12 min); each suite runs alone from the root.

## Reusable
- `report` in kit-lint.sh; the KL harness (scratch tree + `KIT_LINT_ROOT`) for the new detector cases.

## Blast radius
In scope: 64 `| grep -q` lines (flag cluster with q, `|grep`, `--quiet`) in scripts under top-level
`set -…o pipefail`:

| File | Lines |
| --- | --- |
| .claude/hooks/test-workflow-contracts.sh (30) | 182,200,207,315,316,322,325,327,331,333,334,336,337,340,521,713,929,998,1315,1345,1502,1901,2126,2135,2218,2241,2243,2325,2327,2341 |
| .claude/hooks/test-kit-doctor.sh (11) | 49,53,113,366,448,651,658,684,691,695,705 |
| .claude/hooks/test-install.sh (10) | 26,532,978,1150,1157,1159,1161,1206,1217,1241 |
| .claude/hooks/test-kit-suites.sh (4) | 166,393,410,444 |
| .claude/hooks/test-small-lane.sh (4) | 207,208,247,248 |
| .claude/hooks/test-kit-track.sh (2) | 139,277 |
| .claude/hooks/test-pr-assets.sh (1) | 265 |
| .claude/hooks/test-fullset.sh (1) | 461 |
| .claude/scripts/small-dispatch-check.sh (1) | 170 |

Spec reconciliation: test-hooks.sh has 0 (its :3936 is `|| grep -q file`, not a pipe), pr-assets 1 not 2,
kit-track :239 is a false positive (`-eq`). Out of scope (no pipefail): 49 lines in the guard hooks
(enforce-git-workflow 12, prevent-destructive-commands 23, tdd-* 11, no-forbidden-icons 2, no-any-type 1).
Other early-exit consumers under pipefail (`| head`, `| grep -m`, `| sed q`, `| awk exit`): ~35 lines,
OUT → follow-ups.

No pin forces a kit-ci.yml twin for a new kit-lint step: K4a compares tool versions, K4b a fixed list of
arguments (test-workflow-contracts.sh:906-926). No suite greps the literal `| grep -q`; no contract greps
kit-lint's step list.

## Live DB state
n/a

## External surface
n/a — GitHub runners start steps with SIGPIPE ignored (docs/specs/harness-kit-ci.md:5): the producer then
gets EPIPE instead of a signal, and pipefail still fails the line [cache: kit doc].

## Écarts avec la vue
- mineur — « 9 suites … hooks 1, pr-assets 2 » → 8 suites + 1 script, 64 lines (hooks 0, pr-assets 1).
- mineur — « kit-ci.yml peut-être » → no pin requires it; kit-ci.yml untouched unless the plan decides to.

## Traps (points of vigilance for the review)
- A rewrite must keep the producer's own failure: python3 kit-doctor.py (install:26,532,1150,1241;
  kit-doctor:691), git (kit-track:139,277; fullset:461), functions (workflow-contracts:315-340,521,2135,2325;
  pr-assets:265). Capture `out="$(producer)"` at top level under set -e; inside `if`/`||` set -e is off:
  check the status explicitly.
- Negative checks (`if producer | grep -q; then fail`) where a failing producer makes the check pass silently
  today: workflow-contracts:316,336,713,1315,2126,2243; pr-assets:265. Do not change their semantics
  without saying so; a rewrite that makes a missing file fail loudly is a strengthening, to name per line.
- `!` pipeline at workflow-contracts:2126 and the multi-grep `if` at :998: rewrite the whole condition.
- `bash -c '…'` cases (workflow-contracts:1502,1901) run without pipefail in the child: still rewritten
  (the detector cannot tell), behaviour unchanged.
- Detector: anchor pipefail on a top-level `set -…o pipefail` line, not on strings (test-hooks:4758) or
  heredoc bodies (workflow-contracts:649,691); catch `|grep`, `--quiet`, a `\`-continued pipe; do not match
  `-eq`/`-c`.
- KL6 (test-kit-lint.sh:118-125) fails if any `kit-lint: <step> ok` line prints without uvx: a pure-grep step
  prints ok without uvx, so KL6 must exempt it (declared rewrite). The `green (11 cases)` literal must follow.
- kit-lint.sh's header calls it the "local twin" of kit-ci.yml lint: a step CI does not run makes that claim
  false unless the header says so (or kit-ci.yml gains the step).
- Every suite still green afterwards, each assertion unchanged in meaning.

## Open questions
1. Detector implementation: awk inside kit-lint.sh, or a small Python helper under .claude/scripts/
   (testable alone, ruff-linted)? Proposed: Python helper `kit-pipe-grep.py`, called by kit-lint.sh.
2. Should kit-ci.yml's `lint` job also run the detector (keep the "twin" claim true)? Proposed: yes, one
   step calling the helper, so CI refuses a new line even when ship was skipped.
3. KL6: amend it to exempt the new step (it needs no uvx), as a declared rewrite. Proposed: yes.
