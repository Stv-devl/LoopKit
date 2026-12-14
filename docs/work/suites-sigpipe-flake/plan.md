# Plan: suites-sigpipe-flake   (entry: docs/specs/suites-sigpipe-flake.md · research: docs/work/suites-sigpipe-flake/research.md · design: n/a)
Token profile: economy
Base: 5ef0f0b

## Skips
- DB : SKIP — no database.
- Backend : SKIP — kit shell scripts only.
- Interface : SKIP — no user surface.
- Test-first layers : none (no utils/mapper/repository/services file); kit suites are test-after, the
  reproduction case is still written and observed red first.

## Write chain (sequential)
1. Reproduction — test-kit-lint.sh KL12 (a scratch kit with a pipefail script holding
   `printf x | grep -q x` must make kit-lint exit 1 and name `<file>:<line>`). Run it: observed RED
   (no step refuses it today).
2. kit-lint.sh — new step `pipe-grep` (awk, no uvx, no `probe`), run after the existing steps, through
   `report`. Plus `--only pipe-grep`: runs that step alone (no uvx probe, no MISSING line), for CI.
   Header updated: the step is kit-ci's too (step 5). KL12 goes GREEN; KL13-KL16 added; KL6 amended
   (declared rewrite) to exempt `pipe-grep`; `green (N cases)` literal updated.
3. Rewrites — the 64 lines of research's Blast radius, one file at a time, smallest first:
   small-dispatch-check.sh, test-fullset, test-pr-assets, test-kit-track, test-small-lane,
   test-kit-suites, test-install, test-kit-doctor, test-workflow-contracts. After each file: run that
   suite alone, green before the next. Forms allowed: `grep -q <pat> <file>`, `grep -q <pat> <<<"$out"`
   with `out="$(producer)"` captured first (status kept: top-level under set -e, or an explicit
   `|| fail …` inside `if`/`||`). No pipe into `grep -q` anywhere, even in `bash -c` bodies.
   Red-path check per file (F1), recorded in `docs/work/suites-sigpipe-flake/redpath.md` before the next
   file: (a) form check — every rewritten line keeps the same pattern string, the same producer command
   and the same polarity (`if`/`!`/`&&`/`||` unchanged), listed old → new; (b) mutation check — in that
   suite, one positive and one negative rewritten assertion are temporarily broken (pattern replaced by a
   string that cannot match / negative check fed a matching line), the suite is run and seen to FAIL on
   that case, then the edit is reverted byte for byte and the suite is green again. Files with one
   rewritten line run the check on that line only.
4. kit-lint on the real kit → `pipe-grep ok` (criterion 1).
5. kit-ci.yml `lint` job — one step `run: .claude/scripts/kit-lint.sh --only pipe-grep`.
6. Tests — test-kit-lint.sh, each rewritten suite, test-workflow-contracts (pins on kit-ci.yml); the full
   set runs once, at ship (background-full-set).
7. Refactor — none expected beyond the rewrites; no assertion changes meaning.

## Parallel lots (inside this track, same tree)
none — fully sequential (one implementer batch per step 3 file group, in order).

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: none (kit suites, kit-lint, kit-ci lint job).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/scripts/kit-lint.sh | Edit | `pipe-grep` step + `--only pipe-grep`; header |
| .claude/hooks/test-kit-lint.sh | Edit | KL12 (repro) … KL16; KL6 exemption; case count |
| .claude/scripts/small-dispatch-check.sh | Edit | 1 line rewritten |
| .claude/hooks/test-fullset.sh | Edit | 1 line |
| .claude/hooks/test-pr-assets.sh | Edit | 1 line |
| .claude/hooks/test-kit-track.sh | Edit | 2 lines |
| .claude/hooks/test-small-lane.sh | Edit | 4 lines |
| .claude/hooks/test-kit-suites.sh | Edit | 4 lines |
| .claude/hooks/test-install.sh | Edit | 10 lines |
| .claude/hooks/test-kit-doctor.sh | Edit | 11 lines |
| .claude/hooks/test-workflow-contracts.sh | Edit | 30 lines |
| .github/workflows/kit-ci.yml | Edit | lint job: `kit-lint.sh --only pipe-grep` |
| docs/work/suites-sigpipe-flake/redpath.md | Create | red-path record per rewritten file (F1) |

Permission widening: none

## Contracts
- `kit-lint.sh` (unchanged exit contract: 0 all ok, 1 a FAIL/MISSING, 2 outside the kit source).
  New line `kit-lint: pipe-grep ok | FAIL`; on FAIL, one line per hit above it:
  `<path>:<line>: pipe into grep -q under pipefail`.
- `kit-lint.sh --only pipe-grep`: runs only that step; exit 0/1/2 as above; any other `--only` value → exit 2
  with a usage line.
- Detector rules: files = `.claude/hooks/*.sh .claude/scripts/*.sh ./*.sh addons/*/hooks/*.sh` under ROOT;
  a file is in scope when a line matches `^[[:space:]]*set[[:space:]]+-[a-zA-Z]*o[[:space:]]+pipefail`;
  `\`-continued lines are joined (hit reported at the first physical line); comment lines skipped;
  a hit = a single `|` (not `||`) followed by `grep` whose options include a single-dash cluster
  containing `q` or `--quiet`/`--silent`.

## Test plan (gate)

### Test-first
none — no test-first layer in this pass.

### Test-after — .claude/hooks/test-kit-lint.sh
Fixture rule (F2): test-kit-lint.sh is itself a scanned pipefail script, so no fixture line holds a
literal pipe into grep. Every planted line is assembled at runtime with the pipe held in a variable
(`P='|'; printf '%s\n' "printf x $P grep -q x"`), so the real kit stays `pipe-grep ok` with KL12-KL16
present; step 4 runs after KL12-KL16 are written.

**Reproduction**
- [ ] KL12 a pipefail script holding `printf x | grep -q x` makes kit-lint exit 1, print `kit-lint: pipe-grep FAIL` and `<path>:<line>` of that line (fails today: no such step).
**Core behaviour**
- [ ] KL13 the same line in a script without pipefail → `pipe-grep ok`, exit 0.
- [ ] KL14 no false hit: `grep -q x file`, `grep -q x <<<"$v"`, `a || grep -q x f`, `[ "$n" -eq 1 ]`, `grep -c x | wc`, a commented `# printf x | grep -q x` → `pipe-grep ok`.
- [ ] KL15 each variant is caught with its line: `|grep -Fq`, `| grep -qE`, `| grep --quiet`, `| grep -v a | grep -q b`, a pipe continued with `\` onto the `grep -q` line.
- [ ] KL16 `--only pipe-grep` with no uvx on PATH prints only the pipe-grep line (no MISSING) and exits 0 on a clean tree, 1 on a planted hit; `--only bogus` exits 2.
**Declared rewrite**
- [ ] KL6 keeps refusing an `ok` line without uvx for every uvx step, and exempts `pipe-grep` (it needs no runner).

### Test-after — the rewritten suites
- [ ] Red path kept (F1): per rewritten file, `redpath.md` lists every rewritten line old → new (same pattern, producer, polarity) and records one positive and one negative rewritten assertion temporarily broken, the suite seen FAIL on it, then reverted and green.
- [ ] Each of the 8 suites and small-dispatch-check's suite (test-small-lane) passes unchanged in meaning; for each negative check whose producer can fail (research Traps list), the rewrite says in its commit hunk whether a failing producer now fails the case (strengthening) or keeps passing (unchanged).
- [ ] kit-lint on the real kit prints `pipe-grep ok`.

Frozen cases to amend: test-kit-lint.sh | KL6 (declared rewrite, test-after file).

## Vigilance (carried from research)
- Producer status kept for python3 kit-doctor.py (install:26,532,1150,1241; kit-doctor:691), git (kit-track:139,277; fullset:461) and function producers (workflow-contracts:315-340,521,2135,2325; pr-assets:265): output captured with the status checked, never `out=$(…) || true` silently.
- Negative checks where a failing producer passed silently (workflow-contracts:316,336,713,1315,2126,2243; pr-assets:265): semantics kept or the strengthening named.
- `!` pipeline (workflow-contracts:2126) and multi-grep `if` (:998) rewritten as a whole condition.
- Inside `if`/`||`/`&&`, `set -e` is off: a captured producer failure must be checked explicitly.
- Detector: top-level pipefail line only in intent; heredoc `set -euo pipefail` (workflow-contracts:649,691) sits in an already-pipefail file — a non-pipefail file with such a heredoc would be a false positive (accepted, KL not needed); `-eq` and `||` never match.
- The kit-lint.sh source itself must not trip its own detector (its awk regex text), nor test-kit-lint.sh's fixtures (pipe held in a variable, F2).
- The detector regex is POSIX awk (`[[:space:]]`, no `\s`): local awk is mawk 1.3.4, CI's ubuntu awk is mawk too (F3).
- small-dispatch-check.sh:170's mutation check needs a test-small-lane case that reaches that line; if none does, say so in redpath.md and prove the line's red path with a direct run of the script on a crafted input (F5).
- `--only <bogus>` exits 2 with a usage line that names the unknown step, distinct from the outside-kit message (F4).
- KL6 still refuses an uvx step's ok line without uvx.
- kit-lint.sh header "local twin of kit-ci" stays true (step 5).
- test-workflow-contracts K4a-K4g still green after the kit-ci.yml step.

## Acceptance criteria (carried from the entry artifact)
- [ ] No kit shell script under `pipefail` holds a `| grep -q` (any flag cluster with `q`) line: the new kit-lint step reports none on the kit.
- [ ] Adding one such line to a script under `pipefail` makes `kit-lint.sh` exit non-zero, naming the file and line; the same line in a script without `pipefail` does not.
- [ ] Every rewritten suite still asserts the same thing: the 9 suites and kit-lint pass locally, and the PR's CI is green.
- [ ] The rewrite never reintroduces a pipe into `grep -q` (here-string or file argument only).

## Plan critic
- completeness: 94
- quality: 90
- surviving blockers: none (pass 1 F1/F2 fixed in pass 2; F3/F4/F5 vigilance)

## Gate
- 2026-12-13 arbiter go (test plan, auto mode)
- Contract: as written (Contract gate, user, 2026-12-13); Kit release: go (user)
- Q1 detector → awk inline in kit-lint.sh (no new shipped file)
- Q2 kit-ci.yml → lint job runs `kit-lint.sh --only pipe-grep`
- Q3 KL6 → declared rewrite, arbiter accept (exemption names `pipe-grep` exactly)
- Arbiter notes for review: `--silent` has no KL15 variant; no case for `pipefail` inside a string in a non-pipefail script.
