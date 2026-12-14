# Red path: suites-sigpipe-flake (F1)
Token profile: economy

Per rewritten file: (a) form check, old → new (same pattern, same producer, same polarity);
(b) mutation check, the suite was seen to FAIL, then the edit was reverted byte for byte and the suite went green again.

## small-dispatch-check.sh (run by test-small-lane)
(a) :170 `printf '%s\n' "${files[@]}" | grep -Fxqf <(small_test_of "$path") || refuse …`
→ `grep -Fxqf <(small_test_of "$path") <<<"$(printf '%s\n' "${files[@]}")" || refuse …`. Positive, `||` unchanged; printf cannot fail.
(b) F5: D8, D15, D16 and SL1 reach the line. Mutant: the test path fed into the here-string (always matches) →
FAIL D8, D15, D16, SL1 (`got [ok] rc 0`). Reverted → `111 case(s), all green`.

## test-fullset.sh
(a) :461 `git -C "$REPO" status --porcelain -uall | grep -qF '?? .claude/.fullset-record.json' || fail FS21 …`
→ `fs21_st="$(git … status --porcelain -uall)" || fail FS21 "setup: git status failed"` then `grep -qF '…' <<<"$fs21_st" || fail FS21 …`.
Positive; git status is now checked (strengthening: a failing git status fails FS21 by name).
(b) One line. Mutant: pattern `.MUTANT-record.json` → `FS21 failed`. Reverted → `24 cases ok`.

## test-pr-assets.sh
(a) :265 `tree_of "$CWD" | grep -q '^feat/x/abc1234/' && fail "$K19" …`
→ `k19_tree="$(tree_of "$CWD")" || fail "$K19" "the pr-assets branch is gone (other folders must stay)"` then
`if grep -q '^feat/x/abc1234/' <<<"$k19_tree"; then fail "$K19" …; fi`. Negative, polarity kept.
Strengthening named: before, a failing `ls-tree` (branch gone) made the pipeline false and the case passed silently;
now it fails K19 (the fixture keeps `other/keep`, `feat/x/9999999`, … so the branch must survive the drop).
(b) One line. Mutant: negative check fed a matching line (pattern `^feat/x/9999999/`, present) → `FAIL K19 … still there`.
Reverted → `50 case(s), all green`.

## test-kit-track.sh
(a) :139 `git -C "$R" worktree list --porcelain | grep -Fqx "worktree $WT" || fail KT1 …`
→ `kt1_wl="$(git … worktree list --porcelain)" || fail KT1 "git worktree list failed"` then `grep -Fqx "worktree $WT" <<<"$kt1_wl" || fail KT1 …`. Positive.
:277 `registered()` `git -C "$1" worktree list --porcelain | grep -Fqx "worktree $1/.claude/worktrees/demo-1.1"`
→ `local wl; wl="$(git … )" || return 1; grep -Fqx "…" <<<"$wl"`. Used positive (KT21, KT22, KT24, KT25, KT27) and negative
(`! registered` KT14, KT22): a failing git still returns 1, as the pipefail pipeline did (unchanged).
(b) Positive mutant KT1 pattern `$WT-MUTANT` → `FAIL KT1`. Negative mutant `registered()` pattern `worktree $1`
(the main tree line, always present) → `FAIL KT14`, `FAIL KT22`. Both reverted → `green (51 cases)`.

## test-small-lane.sh
(a) :207-208 two `sed -n '/^## Skips/,/^## /p' "$plan" | grep -qi '<word>' || ok=0` (interface, plan-critic)
→ `skips="$(sed …)" || ok=0` then `grep -qi '<word>' <<<"$skips" || ok=0`.
:247-248 the same for `## Acceptance criteria` / `## Vigilance` with `grep -Fxq -- '<line>'` → `criteria=…`, `vigilance=…`.
All positive, `|| ok=0` kept; a failing sed sets `ok=0` (as the pipefail pipeline did).
(b) Positive mutant `'MUTANTWORD'` for `'interface'` → `FAIL small-plan / Q1 skips`. No negative rewritten assertion in this
file. Reverted → `111 case(s), all green`.

## test-kit-suites.sh
(a) :166 `printf '%s\n' "$SH_OUT" | grep -qxF run_fixture_sweep || { bad …; }` → `grep -qxF run_fixture_sweep <<<"$SH_OUT" || { bad …; }` (printf cannot fail).
:393 (KS7), :410 (KS8), :444 (KS10) `grep -An -E '<red line>' <<<"$R_OUT" | grep -qF '<text>' || { bad …; }`
→ `local blk; blk="$(grep -An -E '<red line>' <<<"$R_OUT")" && grep -qF '<text>' <<<"$blk" || { bad …; }`.
All positive; a missing red line still fails the case (the `&&` carries the producer's status, as pipefail did).
(b) Positive mutants KS3 `run_MUTANT_sweep` and KS10 `MUTANT words before the kill` → `FAIL KS3`, `FAIL KS10`. No negative
rewritten assertion in this file. Reverted → `18 case(s), all green`.

## test-install.sh
(a) :26 `python3 kit-doctor.py | grep -Fq 'No divergence.'` (top level) → `in_doc="$(python3 …)"` then `grep -Fq … <<<"$in_doc"`;
a failing kit-doctor still stops the suite (set -e on the assignment).
:532 (IN13, negative) `if python3 -I -B kit-doctor.py "$IN13" 2>&1 | grep -q 'DIVERGENCE  client-copies'; then …exit 1`
→ `in13_rc=0; in13_doc="$(… 2>&1)" || in13_rc=$?` then `if grep -q '…' <<<"$in13_doc"; then echo "… (kit-doctor exit $in13_rc)"; exit 1`.
**Strengthening named:** kit-doctor exits 1 on any divergence, so under pipefail the old pipeline was false exactly when the
line it looks for was printed: IN13 could never fire. It now fires on the line whatever the exit, and prints the exit.
:978 (IN58, negative) `… && grep -A20 'prompts adaptés' <<<"$IN58_OUT" | grep -Fq "$MIG" && fail_in …`
→ `… && in58_blk="$(grep -A20 …)" && grep -Fq "$MIG" <<<"$in58_blk" && fail_in …` (unchanged).
:1150 (IN77), :1241 (IN90) `python3 kit-doctor.py … | grep -Fq 'No divergence.' || fail_in …` → `inNN_doc="$(python3 …)" && grep -Fq … <<<"$inNN_doc" || fail_in …` (unchanged).
:1157, :1159, :1161 (IN78), :1217 (IN83) `grep -F '<a>' <file> | grep -Fq '<b>' || fail_in …` → `inNN_l="$(grep -F '<a>' <file>)" && grep -Fq '<b>' <<<"$inNN_l" || fail_in …` (unchanged).
:1206 (IN83, negative) `sed -n '/^## Backend/,/^## Router/p' "$NX_ARCH" | grep -Fq 'front-end only' && fail_in …`
→ `in83_be="$(sed …)" || fail_in 'IN83: 02-architecture is unreadable'` then `grep -Fq 'front-end only' <<<"$in83_be" && fail_in …`.
Strengthening named: a failing sed (file gone) used to pass silently; it now fails IN83.
(b) Positive mutant IN78 `MUTANTrepository` → `IN78: 04-state has no line with Server Component and repository`.
Negative mutant IN83 fed a matching line (`'## Backend'`, present in the section) → `IN83: the 02 Backend section still says front-end only`.
Reverted → `install fixtures: green.`

## test-kit-doctor.sh
(a) :49 (DW1/DW3), :53 (DW6), :113 (DW13), :651 (KD16), :658 (KD18), :705 (KD27)
`grep -An '<head>' <<<"$X" | grep -q '<text>' || { …exit 1; }` → `kd_blk="$(grep -An '<head>' <<<"$X")" && grep -q '<text>' <<<"$kd_blk" || { …; }` (positive, unchanged).
:366 (KD12, top level) → `kd_blk="$(grep -A1 'DIVERGENCE  stamp' <<<"$KD_OUT")"` then `grep -q 'install.sh' <<<"$kd_blk"` (set -e on both, unchanged).
:446 (KD31, inside an `&&` chain ending `|| KD_FAIL+=(KD31)`) → `&& kd_blk="$(grep -F …)" && grep -Fq '…' <<<"$kd_blk"` (unchanged).
:684 (KD23, negative `if`), :695 (KD27, negative `if` in the loop) → `if kd_blk="$(grep -An …)" && grep -Eq|-q … <<<"$kd_blk"; then` (unchanged: an absent head still skips the failure).
:691 (KD23) `python3 kit-doctor.py | grep -Fq 'No divergence.' || {…}` → `kd_doc="$(python3 …)" && grep -Fq … <<<"$kd_doc" || {…}` (unchanged).
(b) Positive mutant KD18 `MUTANT.sh` → `KD18: absent manifest not reported`. Negative mutant KD23 fed a matching block
(`MISSING     shipped-paths` + `.claude/recipes/x` appended to the input) → `KD23: kit source reports an overlay, recipe or manifest path missing`.
Reverted → `kit-doctor version fixtures: green.`

## test-workflow-contracts.sh
(a) Form: `<producer> | grep -q <pat>` → `<var>="$(<producer>)"` then `grep -q <pat> <<<"$<var>"`, or `<var>="$(…)" && grep … <<<"$<var>" || {…}` inside an `||` list; patterns and polarity unchanged.
- :182, :200, :207 `sed -n 2p claude-calls | grep -q …` → `wf_call2=…` (top level, unchanged).
- :315, :322, :325, :327, :331, :333, :334, :337, :340 `next_ctx clear | grep -q …` → `nx_out="$(next_ctx clear)"` + here-string, one capture per old call (top level; a failing hook still stops the suite).
- :316, :336 (negative `if next_ctx clear | grep -q …; then exit 1`) → capture at top level, then `if grep -q … <<<"$nx_out"`.
  **Strengthening named:** a failing next-feature-on-clear.py used to make the condition false and pass; it now stops the suite (set -e on the capture).
- :521 (loop, top level) `section … | grep -Fq -- "$needle"` → `ad_sec=…` (unchanged: `section` failing still stops the suite).
- :713 (negative) `if grep -vE '^…#' "$CD_SSH" | grep -Fq ssh-keyscan; then exit 1` → `cd_active="$(grep -vE …)"` top level, then `if grep -Fq … <<<"$cd_active"`.
  **Strengthening named:** a missing or all-comment file used to pass; it now stops the suite.
- :929 (K4c) `sed -n '/^## extra-gates$/,…' | grep -Fq …` → `k4_extra=…` (unchanged).
- :997 (negative, multi-grep `if`) → the whole condition as an `&&` chain of captures, `if pc_lines="$(grep -n …)" && pc_lines="$(grep -v …)" && pc_lines="$(grep 'roots\|check' …)" && grep -qv 'python3 -I' <<<"$pc_lines"; then` (unchanged: any empty stage makes it false, as the pipefail pipeline did).
- :1315 (PK17, negative `if`), :1345 (PK19, three greps), :2135 (PK75 function), :2218 (NC5), :2241 (TS1), :2325, :2327, :2340 (TS6) → `&&` chains of captures (unchanged).
- :2243 (TS1, negative `if`) → `if ts_sec="$(sed …)" && grep -Eiq … <<<"$ts_sec"; then` (unchanged: the positive :2241 on the same file already fails when sed fails).
- :2126 (PK73, `!` pipeline) → `rest="$(grep -vF -- 'alone' <<<"$lines")"` then `! grep -q . <<<"$rest"` (unchanged: no line without `alone` → empty → pass).
- :1502 (PK36.5, `bash -c`) → `l="$(grep "gh pr create" "$1")"; ! { [[ -n "$l" ]] && grep -vq -- "--repo" <<<"$l"; }`. The `-n` guard keeps the old
  result on a file with no `gh pr create` line (a here-string of an empty value is one empty line, which `grep -v` would match).
- :1901 (PK55, `bash -c`) → `l="$(grep -E … | grep -v -- "<scratchpad>")"; ! grep -q . <<<"$l"` (unchanged; the remaining pipe feeds `grep -v`, not `grep -q`).
(b) Positive mutant `'MUTANT board'` for `'No board'` → the suite stops on that line (exit 1, no green line). Negative mutant PK73 fed a line
without `alone` (`$'\nmutant line'` appended) → `PK73 plan.md/review.md/interface.md/orchestrate.md: failed`. Reverted → green (see below).

## test-kit-lint.sh
Not a rewrite: KL12-KL16 written for the new step (KL12 observed RED first), KL6 declared rewrite → `green (16 cases)`.
