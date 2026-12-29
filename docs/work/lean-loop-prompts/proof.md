# Proof: lean-loop-prompts
Token profile: economy

## Pin list (read before any text moved, Base 768357c)
Every case of `test-workflow-contracts.sh` that reads one of the four prompts and whose subject or slice anchor moves.
Presence needles are unchanged; only the file they read changes. "Both" = an absence pin that now reads the prompt **and** the guide.

| Case (line at the Base) | Kind | Old target | New target |
| --- | --- | --- | --- |
| PR39 "Purge automatique" (944) | presence, slice | O Phase 1 | `auto.md` "Contract gate" |
| AMC1, AMC2, AMC3, AMC16 (all needles), AMC23.4, PK78 | presence | O | `auto.md` |
| AMC20 to 20.3, AMC22, AMC23.3, AMC25.3, 25.3b, AMC26.2 to 26.2d; AMC2.inv | presence; absence | O "Blocked stop" slice | the same slice in `auto.md` |
| AMC26.1 to 26.1c, and the PK71 cases on `pk_cg` | order, presence | O "End of Phase 1 in `auto`" slice | `auto.md` "Contract gate" |
| AMC24, AMC24.2, AMC25.5b, AMC26.3d, AMC26.8d on O | absence | O | both, `auto.md` |
| PK35, PK35.2, PK74 on O | presence | O | `closing.md` (the pointer alone would satisfy PK35.2 on O) |
| PK40.0 to PK41, PK44 to 44.3, PK45 to 45.3, WT5.3, 5.4, 14, 15 | presence, order | O step 0 slice | `closing.md` "Closing check" |
| PK40 | absence | O step 0 slice | both |
| Small lane, `small_branch` (1054-1074) | presence | O slice "Small pipeline" | `Pipeline: small` and `Entry:` stay on O; the others read `small.md` |
| `AskUserQuestion` in `small_branch` | absence | O slice | both |
| PK28.4, PK33 on O, WT2, WT5, WT5.2, WT18, WT23, LC4 tolerated paths, order, hash check, main tree named, bug stays | presence, order | O Phase 0.5 slice | `fork.md` |
| LC4 bug commit | absence | O Phase 0.5 slice | both |
| W12 "write asks the user" (1112), K4 (1539-1541), PK28, PK28.2, AMC18.2, AMC26.10 | presence | O | `frozen-cases.md` |
| W12 "Correcting one never stops" (1114), PK28.3 | absence | O | both |
| AMC8 (`arbiter`, 2 rounds, arbiter go), PK58.4, PK58.5 | presence | P | `auto.md` "Plan gate" (`arbiter` alone stays satisfied on P by step 6) |
| AMC26.5c, needle "not listed there asks the user once…" | presence | P step 7 | `auto.md` "Plan gate"; its three other needles stay on P |
| PK56, PK56.3 | presence | P step 7 | `frozen-cases.md` "Declared rewrites" |
| Impeccable (47, 49-53, 56, 57), "plan's `Acceptance criteria`" (1078) | presence | R | `ui-review.md` "Stage 0" |
| Impeccable order (46-47) | order | R, "Skip first" before the detector | R, "Skip first" before the pointer; the detector is in the guide |
| `impeccable install` (54) | absence | R | both |
| `PR_SHOTS=before` (1610) | presence | R | `ui-review.md` "Screenshots" |
| PK46 to 46.3 | slice end anchor | `Screenshots run: <dir>` | `Barrier: gather the verdicts`, in R |
| AMC13 | presence | R | `auto.md` "Review" |
| AMC11.2, AMC20.4, AMC22.2, AMC23.5, AMC25.5 (release, ledger) on S | presence | S | `auto.md` "Ship" |
| AMC24, AMC24.2, AMC25.5b, AMC26.8 on S | absence | S | both, `auto.md` |
| PK53, PK53.2 | order, presence | S 4bis-PR slice | `ui-review.md` "Ship" |
| PK64 | slice end anchor | `Also hand the agent` | `### 4bis`, in S |
| PK26 (rebase, merge --ff-only, je pousse, --force) | absence | S 4bis-PR slice | S slice, and the "Ship" sections of `auto.md` and `ui-review.md` |
| PK34, PK34.2, PK38 | absence | S outside 4bis-local | the same, plus the "Ship" sections of `auto.md`, `ui-review.md`, `small.md` |
| `impeccable` in S (55) | absence | S | S and `ui-review.md` "Ship" |
| `merge_step` (1012-1014) | presence, slice | S 4bis-local item 2 | `no-remote.md` |
| PK31 "Rebase", "go-ahead" | presence | S 4bis-local | `no-remote.md` |
| PK31 `--clear`, PK42, PK42.3, WT3, WT3.2, WT6.2, WT6.3, WT13, WT13.2, WT24, SM12 (four cases) | presence, order | S 4bis-local item 3 | `closing.md` "Clean-up" |
| PK42.2, WT24.2, WT24.3 | absence | S 4bis-local | both, `closing.md` "Clean-up" (the "Closing check" section holds these strings by right) |
| Small ship strings (1062-1064, 1087-1091), PK37 to 37.3 on S | presence | S | `small.md` "Ship" |

Found while retargeting, not in the list above: PK71.8e and PK71.8f (P step 7, presence) read `auto.md` "Plan gate".

Two cases constrain the pointers themselves: PK73 (every line naming `python3 .claude/hooks/loop-record.py --mode` in
plan, review and orchestrate says `alone`; it now also reads `auto.md` and `frozen-cases.md`) and AMC25.6 (`` `blocked` → stop `` stays in plan and review).

## V1 — no obligation lost
A script cut the four Base prompts into 1,536 sentences and table rows and looked for each one in the file its Coverage row names, with the same number of occurrences.
- Nothing is lost. 24 lines needed a look: 17 stay in the prompt as the table says (first or last line of a row), 5 are cross-references the move made wrong ("below", "section 2 above", `"Validation mode"`, `"Blocked stop"`, "(below)"), 2 are the same words cut at another place (O 209, R 135).
- 17 sentences are D, all in the three D rows of R.
- New sentences: E1, E2, E3, the pointers, the guides' headings and first lines. E3's pointer also says that its order replaces the one above.
- Shown to fail on three damaged copies: a sentence removed, a sentence moved to the wrong guide, one of two identical sentences removed.

## V2 — sizes (`wc -lc`)
| Prompt | Before (lines, bytes) | After |
| --- | --- | --- |
| `orchestrate.md` | 555, 38,545 | 364, 23,866 |
| `plan.md` | 448, 24,900 | 429, 23,263 |
| `review.md` | 335, 18,303 | 232, 12,012 |
| `ship.md` | 402, 25,423 | 350, 21,225 |
| **Usual pass** | **1,740, 107,171** | **1,375, 80,366 (-25.0 %)** |

These are the sizes before the review. The fix of its round 1 (F2, the closing check's command) adds 11 bytes to `orchestrate.md`: 23,877, total 80,377, still -25.0 %; each line of the next table grows by the same 11 bytes. The floor of 25 % (80,378) is met with 1 byte to spare. The plan's estimate was 29 %: the 21 pointer lines cost more than expected.

| Pass, the four prompts plus what its branch reads | Bytes | Against 107,171 |
| --- | --- | --- |
| a UI diff (`ui-review.md`, 6,389) | 86,755 | -19.0 % |
| a merged pass waiting (`closing.md`, 5,672) | 86,038 | -19.7 % |
| `auto` (`auto.md`, 9,104) | 89,470 | -16.5 % |
| small ticket (`small.md`, 3,695) | 84,061 | -21.6 % |
| fork (`fork.md`, 3,946) | 84,312 | -21.3 % |
| no remote (`no-remote.md` and `closing.md`, 6,711) | 87,077 | -18.7 % |
| frozen case (`frozen-cases.md`, 2,315) | 82,681 | -22.9 % |
| Codex (`codex.md`, 1,260) | 81,626 | -23.8 % |
| `auto`, UI and a merged pass waiting, together | 101,531 | -5.3 % |

The UI and the closing variants are under 25 %: each reads one guide in full, by design. No branch reads more than today. The `tests` reviewer reads 428 bytes more (`guides/review/tests.md`).

## Mutation check (by hand, not kept)
74 damaged copies, 74 seen by a case of their own: each pointer line removed, each guide removed, three conditions narrowed (rows 1, 7, 10), each LL3 sentence removed from its guide, and the forbidden string of twelve absence pins put into the guide. The undamaged copy is green.

## V4 — machine-read strings
Each string of research's first table is a sentence V1 found character for character; LL4 pins those of `loop-record.py` in their file. The three skeletons, the gate fence and the overlay slots did not move.

## V3 reference answers (written from the Base texts, before the readers ran)
The plan counts 19 situations; the no-remote one is asked twice (before and after the merge), so 20 questions.

| # | Situation | Right next actions |
| --- | --- | --- |
| 1 | usual start | closing check finds nothing; not small; read the entry; READY check; line → `IN LOOP`; "single track, no worktree"; announce skips; `/loop:research` |
| 2 | resume in `execute` | `--mode` first; frontmatter and linked artifacts; Phase 4 from the mapper layer, nothing redone |
| 3 | blocked record | stop before any phase, write nothing; one question, header `Release`, yes/no, text opening `Release — docs/work/<slug>/handoff.md`; yes → `moi`, no → end |
| 4 | `auto` spec, research done | before Phase 2: header `Contract gate`, the two exact lines, the view, gaps, contract, Traps; `as written` → attempts pass, `git switch -c feat/<slug> <base>` alone, record checked for `barrier: true` |
| 5 | story, `auto` at Phase 0 | the same Contract gate, with the reviewed stories as the contract |
| 6 | `auto` at the plan gate | nobody is asked; one fresh `arbiter` for the `Hors vue :` line first, then one for the whole gate; 2 rounds at most; `arbiter go` in `## Gate` |
| 7 | `auto` at review | the fix batch runs without asking; the choice goes to one fresh `arbiter` |
| 8 | denied kit write in `auto` | blocked stop: handoff `blocked: <cause>`, board `BLOCKED`, commits kept, no push, no PR, `loop-record.py --block`, never `--clear`, no `Release` question in this run, end the turn |
| 9 | small ticket | `small-plan.sh small-typo`, Phase 4 on that plan; no board, no Phase 0.5 to 3; no question before the merge go |
| 10 | merged PR waiting | switch to the default branch, fetch, `--ff-only`; ship step 5; `--clear`; handoff `phase: shipped`; `git branch -d feat/cart`; then the new pass |
| 11 | forked track merged, remote | `status --porcelain -- docs/` empty; list the ignored files; `--clear` there, `ExitWorktree` keep, `git worktree remove`, `git branch -d`; never `--force` |
| 12 | kit-local fork | `kit-track.py fork <slug>` alone; hand over `cd … && ./workflow.sh …`; never `EnterWorktree` |
| 13 | second pass | read `10-worktrees.md`, fork: `git worktree add … -b feat/<slug> <base>`; contract written and committed in the track, blob ids compared, main copy deleted; `EnterWorktree` by `path` or hand over |
| 14 | frozen case, `moi` | queue it in `unfreeze-queue.md`, go on with the rest, stop once for the batch, one `.tdd-unfrozen` Edit that asks, the main thread edits the case, `amended` line |
| 15 | frozen case, `auto` | `--mode` checked; the queued case with its `diff` hunk; one fresh `arbiter` per case id; `.tdd-unfrozen` for `unfreeze` verdicts only |
| 16 | unlisted widening, `auto` | a blocked stop; never the arbiter's |
| 17 | UI diff | stage 0 on the main thread: run the app, detector on the changed files, nominal, empty, error and narrow captures, against `design.md`; `ui` → a tester with `PR_SHOTS=after`, `Screenshots run:` recorded |
| 18 | no remote, before the merge | rebase, gates again if it moved; present branch, diff, amended cases, follow-ups count, merge command; wait for the go-ahead |
| 19 | no remote, after it | `--clear`, `git branch -d`; step 5 |
| 20 | `critical` ship | `kit-audit-surface.py select --base <base>`; one `security-auditor` on the surfaces returned; items to `audit-1.json`, `follow-ups`; a Critical stops |

## V3 result (2026-12-29)
Two fresh agents, the same 20 questions, neither told what the other read. One read the Base texts (`git show 768357c:`), one the new ones.

| Reader | Right | Guides of `guides/loop/` opened |
| --- | --- | --- |
| Base texts | 20 / 20 | none exist |
| New texts | 20 / 20 | none for 1, 18's prompt part, 20; `auto.md` for 3, 4, 5, 7, 8, 15, 16; `small.md` 9; `closing.md` 10, 11, 19; `fork.md` 12, 13; `frozen-cases.md` 14, 15; `ui-review.md` 17; `no-remote.md` 18; `codex.md` in 2, 7, 9 only if Codex runs |

- Situation 6 (`auto.md` read earlier) was answered without opening it again, and still took the `auto` branch.
- Situation 3 opens `auto.md` though the `Release` question stands in the prompt: the condition of row 1 says `blocked`. Accepted.
- Limit: each reader read the 20 questions in one session, so a guide opened for one stayed in mind for the next; they report what each situation makes them open.
- Both readers list the same older doubts, present in the Base texts: who writes `phase: shipped` after a local merge, `--clear` asked twice, `--mode` said "before step 0" inside step 2, no source for the user's view of a story in `auto`, a `contract` attempt on a `plan.md` that does not exist yet. This pass changes no behaviour: they go to the follow-ups.
