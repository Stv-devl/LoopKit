# Research: shorter loop prompts   (entry: docs/specs/lean-loop-prompts.md)
Token profile: economy

One `explorer`, 2026-12-29, read-only. O, P, R, S = `.claude/commands/loop/` `orchestrate.md`, `plan.md`, `review.md`, `ship.md`. Line numbers are those of main 768357c. TWC = `.claude/hooks/test-workflow-contracts.sh`.

## Pattern to follow
`docs/work/slim-rules/plan.md`: a coverage table per source file, each obligation marked kept, moved or deleted with its reason (:88-200); a write chain by groups, each with its cases seen red first (:204-214); files (:225-264). The only existing "read it before acting" pointer in the four prompts is O:297-298 (`guides/10-worktrees.md`).

## Wiring points
- **Home for moved text: `.claude/guides/`.** Copied in every profile, fresh and update (`install.sh:1001`), listed in the manifest (:475, :1126), kit-guarded (`hook-guarded.sh:73-78`), and `/kit:doctor` reports a `.claude/…` path that does not resolve (`kit-doctor.py:1195-1232`). No installer or doctor change needed.
- Not `commands/loop/`: each file there is a slash command, and TWC:63 pins 13 files. Not `skills/`: needs a `SKILL.md` and a router line. Not overlays: seeded once, not kit code.
- `guides/orchestrate.md` (149 lines) and `guides/ship.md` (87) already hold the reasons. `plan.md` and `review.md` have no guide of their own; `guides/review/*.md` belongs to the reviewers.

## Reusable
`section()` (TWC:925), `in_order`, `rp_has`, `lacks` for the pins; `guides/10-worktrees.md` for the fork text.

## Blast radius

### Strings read by a hook or a script: they do not change
| String | Reader | Prompt |
| --- | --- | --- |
| headers `Plan gate`, `Contract gate`, `Kit release`, `Release` | `loop-record.py:36-40` | P:175, O:344, O:370, O:250 |
| first lines `Plan go — …`, `Contract go — …` + `Validation: auto`, `Release — …` | `loop-record.py:40-43` | P:181, O:346, O:252 |
| `Frozen cases to amend:` rows, block ended by a blank line | `loop-record.py:50, 194-215` | P:183-208 |
| the `gh pr create …` form; `### Guarded files touched` | `loop-record.py:55-57, 785`; `enforce-git-workflow.sh:2410` | S:225-231 |
| `phase:`, `phase_restart:`, `Token profile:`, `## In progress`, `Next:` | `phase-restart.py`, `workflow.py:159-204`, `next-feature-on-clear.py:76` | O:96-131, 255-268 |
| route file names, fields and `next` values; `Base:`; `surviving blockers` (read by the loop only) | `kit-gate-route.py` | P:88-146, R:247-300 |
| first bash fence after `### 1. Gates`, first `pnpm audit` line | `kit-doctor.py:486-503, 629-699` | S:30-72 |
| `Skeleton (accepted as written by` + its JSON, in the prompt itself | `test-gate-route.sh:349`, `test-audit-surface.sh:426` | P:105, R:278, S:141 |
| overlay slots `extra-gates`, `background-full-set`, `deploy` | TWC:2900, 2990; `test-install.sh:897` | S:74-85, 174; R:84 |

### Pins
About 56 slices between two headings, plus ordering checks, in TWC. A moved or renamed anchor breaks them. Densest: O Phase 0 steps 0 to 4, Phase 0.5, "Blocked stop", "End of Phase 1 in `auto`", Phase 4, Phase 5; P steps 6 and 7; R stage 3 (3bis); S 4, 4bis-PR, 4bis-local, 5, small. TWC:302-304 wants the six `` `<phase>` → Phase `` arrows in O. TWC:1782 reads the first 15 lines of R.

### Rare branches, from the record of 78 past plans (counted with grep, approximate)
| Branch | Passages (bytes) | Past passes |
| --- | --- | --- |
| Small ticket | O:206-237 (2,314), O:548-553, S:351-367 (1,224), S:386-389 | 1 |
| `auto`, blocked stop, release | O:59-91 (2,800), O:249-252, O:343-373 (~2,300), O:491-497 (718), P:155-173 (1,621), R:306-311 (447), S:238-240 (555) | 16 specs `auto`, 37 `moi` |
| Fork, kit-local, contract copy | O:289-337 (3,917), O:539-546, S:18-29 in part | few; 1 handoff names kit-local |
| No remote | S:253-300 (3,611) | 1 |
| UI stages and screenshots | R:34-81 (~3,100), R:146-194 (~3,000), S:194-200, 232-236, 323-329 (~1,450), O:505-507 | 18 plans list `.tsx`; 2 recorded a run |
| Contract amendment | O:398-407 (785) | 8 |
| Codex | O:419-427 (451), O:524-526 | 5 |
| Frozen case correction, test-after rows | O:476-497, P:190-208 (~970) | 5 gate blocks, 25 `amended` lines |
| Closing check of a merged pass | O:171-205 (3,129) | every pass, once, when a handoff waits |
| `critical` (ship audit, shadow areas) | S:102-140 (2,547), R:212-227 (978) | 44 of 78: **not rare**, stays |

Sum of the rare passages: about 30 % of the 107,171 bytes (explorer's estimate).

### Citers
35 places cite a section or a step of the four prompts, among them `agents/github.md:141, 268`, `agents/implementer.md:47`, `agents/plan-critic.md:82`, `commands/loop/{review,interface,spec,research,product}.md`, `commands/bmad/sm.md:104`, `commands/audit/security.md:17`, `docs/Claude_Workflows.md`, `AGENTS.md:10-15`, and one deny text, `addons/fastapi/hooks/tdd-freeze-tests-py.py:440` ("Phase 4"). Keeping every numbered step and heading, with its pointer under it, leaves them all right.

### Duplicates
| Passage | Already said |
| --- | --- |
| O:24-27, 162-169 shell discipline | `CLAUDE.md:49-53`, always loaded; O adds the subshell form and `pnpm --dir` |
| O:462-467 never batch RED then GREEN | `rules/05-testing.md:9-15`; same |
| R:111-115 no polling | `rules/11-token-budget.md:17`; same |
| P:155-173, R:306-311, O:59-70, S:238-240 the `auto` gates | four copies of one rule set, plus `agents/arbiter.md:66-70` |
| P:258-263 and O:129-131 question `Contexte` | same question twice |
| R:116-145 what the tests reviewer checks | `guides/review/tests.md:61-65`, longer there |
| O:151-153 and S:11-14 third failure | same string; only O is pinned |
| R:34-80, P:440-442, O:505-507 Impeccable | three times |

L-20, L-21 and L-22 have no detail anywhere beyond "trims of duplicated prose": this table replaces them.

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- An edit to a string of the first table breaks `auto` or a hook in silence: no suite reads it from the prompt.
- Text nobody pins can be cut without a red suite: O:88-91, R:111-114, S:11-14, the `Rules` lists of P and S. Only the coverage table protects it.
- A pointer whose condition is unclear is worse than the text it replaces: the reader does not know they skipped it.
- `auto` is one branch across four prompts: one file must hold it whole, or a pass reads four.
- In `auto`, the reader learns the mode at a moment (`loop-record.py --mode`, or the spec line before the Contract gate): the pointer must stand at both.
- `critical` is not rare here.
- The closing check runs before anything else: its pointer needs a condition that a cheap command answers.
- No second bash fence before the gate fence of S; no bash fence moved out of it.
- The three skeletons stay in their prompts.
- Pins that follow a moved text must read the new file, not the union of both files.
- `/kit:doctor` checks that a pointed file exists, not that the pointer is still there: a new case must.

## Open questions
- Does the closing check (3,129 bytes, run by the pass that follows a merge) leave the prompt? It is used once per pass, but only when a handoff waits.
- Two thirds of the specs with a mode are `moi`: is `auto` rare enough to leave the prompts? The spec lists it as a candidate.
- The 25 % target: the rare passages are about 30 % by estimate, before the pointer lines are added back. Is it a floor or a goal?
