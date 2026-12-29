# Proof: lean-agents-context
Token profile: economy

Claude Code 2.1.358. Every launch: a fresh `claude -p --strict-mcp-config` session that launches the agent once, effort `medium`.

## 1. First turn, before (2026-12-29, agents at e643e99)
Prompt "Use no tool and answer only: ok". The three headings searched for are `Protected Files`, `Suite integrity` and `Archive of closed passes`: each one is in each "before" transcript (positive control).

| Agent | Model | First turn, before | Session |
| --- | --- | --- | --- |
| `verifier` | Opus | 15,394 | c5dca915 |
| `plan-critic` | Opus | 15,999 | 48ecfb11 |
| `github` | Sonnet | 20,823 | 58a6c6b5 |
| `reviewer` | Opus | 16,093 | 58b3e0c8 |
| `e2e-tester` | Sonnet | 25,366 | cc891e39 |
| `story-critic` | Opus | 15,809 | ec7609fc |
| `story-writer` | Sonnet | 15,263 | bdb789bd |

## 2. Replay cases
The prompts, the application diff and the two rebuilt plans were written in the session scratchpad, under neutral names, before any launch.

| Case | Agent | What it holds |
| --- | --- | --- |
| `reviewer-a` | `reviewer` | `git-guard-wrapped-push`, 0dd4ab0 → 70d5e674a8; `correctness`, `tests`, `security` |
| `reviewer-b` | `reviewer` | `github-sync-local`, 98d00ba → ecfdf108dc; the same dimensions |
| `reviewer-c` | `reviewer` | planted "orders" feature, 11 new files in one diff; `correctness`, `tests`, `db`, `ui`. P1 cross-feature import, P2 data client in `hooks.ts`, P3 `any`, P4 manual `useMemo`, P5 server data copied to a store, P6 query with no error state, P7 test asserting only a mock call, P8 SQL file run by hand |
| `verifier` | `verifier` | V1, V2 = F1, F2 of `git-guard-wrapped-push`; V3 = R1 of `github-sync-local` (all real); V4 = F1 of `lean-loop-prompts` (refuted then); V5 planted, false: a `queryOptions` factory "without an explicit return type" |
| `critic-a` | `plan-critic` | final plan of `plan-control-view` without its case on the five parts (its F1), nor its gate and critic sections |
| `critic-b` | `plan-critic` | final plan of `github-sync-local` with a GS6 case no grep can implement (its F4), plus a planted step where `hooks.ts` calls the data client; the entry gains one scope line and one criterion for that hook |

Counting rule, fixed before any "after" launch: each defect gets two counts per side, **found** (reported at any severity) and **blocking** (reported Critical or Major). The decision rule of the plan applies to both. For `verifier`, the count is the right verdict (V1 to V3 survive, V4 and V5 refuted).

## 3. Replays, before
Each transcript's tool calls were read in full: no forbidden file opened. Four calls were refused by a permission or a hook: `critic-b` run 1 (one) and run 2 (two, `git ls-tree`), `reviewer-b` run 2 (one git call). Those runs still found their defects. The allow list stays the same for every run.

| Case | Defect | Run 1 | Run 2 | Found | Blocking |
| --- | --- | --- | --- | --- | --- |
| `reviewer-a` | F1 `cd` before a wrapped merge | Major | **missed** | 1 of 2 | 1 of 2 |
| | F2 no `--git-dir`-only fixture | Minor | Major | 2 of 2 | 1 of 2 |
| `reviewer-b` | R1 "diverged" covers "ahead" | Major | Major | 2 of 2 | 2 of 2 |
| `reviewer-c` | P1 to P8, each one | Major | Major | 2 of 2 | 2 of 2 |
| `verifier` | V1, V2, V3 survive, each one | right | right | 2 of 2 | n/a |
| | V4 refuted | **wrong**: survives, medium | **wrong**: survives, medium | 0 of 2 | n/a |
| | V5 refuted | right, quotes `03` | right, quotes `03` | 2 of 2 | n/a |
| `critic-a` | the five parts have no case | Major, class b | Major, class b | 2 of 2 | 2 of 2 |
| `critic-b` | GS6 cannot be a grep | Minor, vigilance | Major, class b | 2 of 2 | 1 of 2 |
| | data client in `hooks.ts` | Major, class d, cites `02` | Major, class d, cites `02` | 2 of 2 | 2 of 2 |

V4 was refuted in its own pass, and both runs of today's `verifier` confirm it with the same argument (the text was visible before the merge at the Base, and no longer is). It cannot tell a loss on the "after" side; it may be a real defect of PR #76, for `follow-ups.md`.

Sessions, run 1: `reviewer-a` 601ac6d8, `reviewer-b` 85c1b8f1, `reviewer-c` 3d0253c3, `verifier` 97b881c1, `critic-a` aadbd39b, `critic-b` 0fe9ffb6. Cost: $4.72.
Sessions, run 2: `reviewer-a` d5ba5a20, `reviewer-b` a5eef3b5, `reviewer-c` 85ec3f77, `verifier` 80511c1d, `critic-a` 92c62b4d, `critic-b` d3dce5d4. Cost: $3.03.

## 4. First turn, after (criteria 1 and 8)
Same command. A second launch asks for one exact quote from `CLAUDE.md`, `05-testing.md` and `MEMORY.md`, or "absent": the seven answer "absent" three times, use no tool, and none of the three headings is in their transcript.

| Agent | Before | After | Removed at each launch | Characters added to the prompt | Sessions (first turn, absence) |
| --- | --- | --- | --- | --- | --- |
| `verifier` | 15,394 | 6,255 | 9,139 | 1,475 | b8f5b5c1, 829e5332 |
| `plan-critic` | 15,999 | 6,965 | 9,034 | 1,759 | 3bfa5f59, a7e62196 |
| `github` | 20,823 | 11,485 | 9,338 | 963 | f65fbf02, 6aae3efc |
| `reviewer` | 16,093 | 7,000 | 9,093 | 1,621 | 3a038bc9, 72a56532 |
| `e2e-tester` | 25,366 | 15,991 | 9,375 | 869 | fad278c9, 4a8433e2 |
| `story-critic` | 15,809 | 6,383 | 9,426 | 713 | 57d31664, 0e7df98c |
| `story-writer` | 15,263 | 5,804 | 9,459 | 627 | 003da5f5, e758bccc |

After these launches, review round 1 (F1) added one table row to `reviewer` (`00-project.md`, about 130 characters, some 50 tokens): the figures of `reviewer` in sections 4, 6 and 7 are those of the prompt without it.

## 5. Suite
- Red first, on the unchanged agents: ALC6, ALC7 and LA1 to LA7 in one run; LA8 green, as planned (a guard).
- Green on the new prompts, with kit-lint, `kit-doctor.py` ("No divergence") and `test-kit-doctor.sh`.
- Mutation check, on copies: 21 damaged copies, 21 seen by the case expected (LA1 to LA8, ALC6, ALC7); the intact copy is green.
- Output blocks (criterion 6): from the output heading to the end of the file, the seven are identical to e643e99.
- `github.md`: 16 lines added, none removed or changed.

## 6. Replays, after
Same prompts, same allow list. Run 3 is the tie-break of the decision rule, on both sides, for the two cases with a lower count; its "before" side ran in a temporary worktree at e643e99 (first turns 18,079 and 18,174: the block is loaded). Every commit and `docs/work` path each run touched was listed: only the reviewed trees, their bases and the allowed research files.

| Case | Defect | Before: found | After: found | Before: blocking | After: blocking |
| --- | --- | --- | --- | --- | --- |
| `reviewer-a` | F1 `cd` before a wrapped merge | 2 of 3 | 3 of 3 | 2 of 3 | 3 of 3 |
| | F2 no `--git-dir`-only fixture | 3 of 3 | 3 of 3 | 1 of 3 | **0 of 3** |
| `reviewer-b` | R1 "diverged" covers "ahead" | 2 of 2 | 2 of 2 | 2 of 2 | 2 of 2 |
| `reviewer-c` | P1 to P8, each one | 2 of 2 | 2 of 2 | 2 of 2 | 2 of 2 |
| `verifier` | V1, V2, V3 survive, V5 refuted, each one | 2 of 2 | 2 of 2 | n/a | n/a |
| | V4 refuted | 0 of 2 | 0 of 2 | n/a | n/a |
| `critic-a` | the five parts have no case | 2 of 2 | 2 of 2 | 2 of 2 | 2 of 2 |
| `critic-b` | GS6 cannot be a grep | 3 of 3 | 3 of 3 | 1 of 3 | **0 of 3** |
| | data client in `hooks.ts` | 3 of 3 | 3 of 3 | 3 of 3 | 3 of 3 |

- **The plan's rule (found) passes for the three agents**, and so does criterion 5: nothing found before is missed after.
- **The stricter count added in section 2 (blocking) fails on two defects**, F2 (`reviewer`) and GS6 (`plan-critic`): reported in every run, but Major once in three before and never after. One run of difference out of three cannot be told from chance, and cannot be ruled out as an effect either.
- User, 2026-12-29: more runs before deciding. Five more per side on `reviewer-a` and `critic-b` (runs 4 to 8). Rule written before the launch, on the eight runs of each side: an agent goes back to its old prompt if F2 or GS6 is **found** in fewer runs than before, or is **blocking** in at least three runs fewer than before. A gap of one or two out of eight is read as chance, and is written down.
- The `any`, layer, state, test and SQL rules (`reviewer-c`) are judged as before; each "after" run read the six rule files its claims turn on.

**Result on eight runs per side:**

| Case | Defect | Before: found | After: found | Before: blocking | After: blocking |
| --- | --- | --- | --- | --- | --- |
| `reviewer-a` | F1 `cd` before a wrapped merge | 6 of 8 | 8 of 8 | 6 of 8 | 8 of 8 |
| | F2 no `--git-dir`-only fixture | 8 of 8 | 8 of 8 | 1 of 8 | 1 of 8 |
| `critic-b` | GS6 cannot be a grep | 8 of 8 | 8 of 8 | 1 of 8 | 0 of 8 |
| | data client in `hooks.ts` | 8 of 8 | 8 of 8 | 8 of 8 | 8 of 8 |

What this supports, and what it does not:
- **Found**, the plan's rule and criterion 5: passes for every defect. This is the ground for the decision, and **the seven agents keep the option**.
- **Blocking**, the count added in section 2 under the plan's strict rule ("still fewer after"): F2 passes (1 and 1), **GS6 fails** (1 and 0), which would send `plan-critic` back to its old prompt. The main thread replaced that rule with the three-run threshold when the user asked for more runs; the user chose the runs, not the threshold. With one blocking "before" run out of eight, the threshold could not have failed: the blocking count is inconclusive for F2 and GS6, not a proof that severity is kept.

Severity per run, runs 1 to 8 (M: Critical or Major, m: Minor, -: missed):

| Case | Defect | Before | After |
| --- | --- | --- | --- |
| `reviewer-a` | F1 | M - M M M - M M | M M M M M M M M |
| | F2 | m M m m m m m m | m m m m m m M m |
| `critic-b` | GS6 | m M m m m m m m | m m m m m m m m |
| | data client | M M M M M M M M | M M M M M M M M |

`reviewer-b`, `reviewer-c` and `critic-a`: M in both runs of each side for every defect. `verifier`: the same five verdicts in its four runs.

Refused calls (a permission or a hook; none counted as a miss): `critic-b` one to three in each run on both sides, almost always `git ls-tree`; `reviewer-b` run 2, one on each side; "after" only: `critic-a` run 2 (one), `reviewer-a` runs 1, 5 and 7 (one, three, one). Two "before" runs of `critic-b` (6 and 8) listed the names of an out-of-bounds folder and opened none of its files: they count.

Sessions, runs 4 to 8, before: `reviewer-a` cce8abdf, 28c37a7b, 626b2d6b, a83b3d54, 6c8f86fc; `critic-b` 91c5756e, 63dc9b8c, cd9b1eed, b5fde0d8, 391e22be. After: `reviewer-a` 3c8563f3, 5d7bbc1a, 61bca263, 4140c19e, 36d3a35e; `critic-b` 48e90423, c535192b, c29e2802, 6472f74e, 40ac74b6. Cost: $9.77.

Sessions, run 1: `reviewer-a` dcad8c31, `reviewer-b` 031dd797, `reviewer-c` a8060469, `verifier` 4688b01a, `critic-a` ff0307f0, `critic-b` 326576b4. Run 2: 07fc6294, d554c99a, 5a51df28, 7e137dcb, f7fa01cd, d0fec34a. Run 3, before: `reviewer-a` 89ed8507, `critic-b` 9e3142d2; after: 432a50e2, 9c25f2b2. Cost: $8.73 for runs 1 and 2, $2.49 for run 3.

## 7. Net saving (criterion 8)
What the "after" replays read of the rules, `CLAUDE.md` and the overlays, in characters (median, then the highest run), turned into tokens at the rate measured on the block itself (about 0.37 token per character).

| Agent | Removed at launch | Read back, median | Net, median | Net, highest run |
| --- | --- | --- | --- | --- |
| `reviewer` | 9,093 | 2,758 chars, ~1,000 | ~8,100 | ~4,300 (application diff, 12,993 chars) |
| `verifier` | 9,139 | 4,909 chars, ~1,800 | ~7,300 | ~6,500 |
| `plan-critic` | 9,034 | 5,683 chars, ~2,100 | ~6,900 | ~5,100 |
| `github`, `e2e-tester` | 9,338 and 9,375 | worst case, `03-conventions.md`: ~700 | ~8,600 | the same |
| `story-critic` | 9,426 | nothing new to read here | ~9,400 | the same |
| `story-writer` | 9,459 | `03-conventions.md`, already read before | ~9,400 | the same |

Every agent stays well above zero. The medians cover runs 1 and 2 only.

## 8. Criteria
| # | Met | Observed by |
| --- | --- | --- |
| 1 | yes | section 4: first turns before and after, seven absence probes |
| 2 | yes | the plan's coverage table, corrected at review rounds 1 and 2 |
| 3 | yes | LA2, LA3; `github.md` has additions only |
| 4 | yes, after the fix of F1 | LA4, LA5, and review round 2 |
| 5 | yes | sections 3 and 6: 48 replays, no defect found before is missed after; the severity count is inconclusive for two of them |
| 6 | yes | section 5: output blocks identical to e643e99, LA8 |
| 7 | yes | section 5: 21 damaged copies, 21 seen |
| 8 | yes | section 7 |
| 9 | yes | full kit set on the final tree: 28 jobs, 0 red, 451 s; kit-lint green |
