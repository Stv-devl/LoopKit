# Proof: small token pass

Token profile: economy · Base: 5ba5cbe · measured on 2026-12-30, after the review's fix batch.

## 1. Sizes (bytes, `wc -c`)

| File | Before | After |
| --- | --- | --- |
| `.claude/agents/github.md` | 19,871 | 16,457 (-17.2 %) |
| … plus `guides/github/pr-screenshots.md` (2,392), when screenshots are published | 19,871 | 18,849 |
| … plus `guides/github/merge-back.md` (2,070), when a track is merged back | 19,871 | 18,527 |
| `orchestrate.md` + `plan.md` + `review.md` + `ship.md` | 80,377 | 79,998 |
| the same four before PR #76 | 107,171 | 79,998 (-25.4 %, floor 25 %) |

The plan announced "about a fifth" for `github.md`; the result is 17 %. The two pointer lines, the kit-script line and the overlay limit take the difference.

`07-backend.md` (145 lines, 6,780 bytes without its header) leaves the start of every session and agent of a FastAPI project that touches no Python file. The token gain on real sessions is not measured.

## 2. Live check (criterion 3)

A fresh `--fastapi` install inside this repository, a code added to its copy of the rule, Claude Code 2.1.358, Sonnet, `claude -p`. Each session had to give the code without searching for it.

| Session | Tool calls | Rule |
| --- | --- | --- |
| touches no Python file | none | absent |
| reads `app/models/user.py` | Read | present |
| creates `app/models/item.py` | Write | present, after the write |
| `implementer` creates a file, 3 runs | the rule is read **before** the Write, 3 of 3 | read first |

Limits: one run for each of the first three, Sonnet only. The install was moved out afterwards.
The patterns match `app/`, `backend/app/`, their tests and `alembic/versions/`: `docs/research-cache/claude-code-path-rules.md`.

## 3. Nothing lost

- `github.md`: every line of the Base is in the prompt or in one of the two guides, except eight that only changed a cross-reference, a heading, or gained a sentence. The validation gate section is identical (`diff`).
- Suites: no case dropped. Changed pins, each following its text: `wf_args --critical` (medium, the point of L4), SR12, SR16 and SR17 (the rule is scoped, its old form is now built by the case), RP6 and SM11 (the cap counts the body), K-small `4bis.n`, `github_small`, PR needles, PK36.5, PK37, CW4, PK52, PK57, LA3, SM12, LL1 rows 6, 7, 9, 11 and 15.
- Guards proved by mutation, in scratch clones: ST3 (rule broken for the plain form, then with the force test removed), ST18, ST20, ST21, ST23, LL1 rows 6, 9 and 15. Each turned its own case red.

## 4. Follow-ups of PRs #76 and #77

| Line | Outcome |
| --- | --- |
| #76-1 `<base>` not handed over | closed: `github.md` reads the recorded base from `.claude/.loop-record.json`, and `4bis-PR` item 3 gives the exact form |
| #76-2 items 1 and 2 | fixed: `ship.md`, `guides/loop/small.md` |
| #76-3 | fixed: `guides/loop/frozen-cases.md` |
| #76-4 | fixed: the 21 pointers of the four loop prompts |
| #76-5, 6, 7 | fixed: `test-workflow-contracts.sh` |
| #76-8 no `phase: shipped` | fixed: `guides/loop/closing.md`, "Clean-up" |
| #76-8 `--clear` twice | closed: `drop_record` ignores a missing record |
| #76-8 `--mode` "before step 0" | closed: the order is stated and right |
| #76-8 user's view of a story in `auto` | closed here: needs a product decision, reported to the user |
| #76-8 attempt on a missing `plan.md` | closed: `kit-attempts.py` uses only its folder |
| #76-8 and #77-1 kit-local hand-over | fixed: `ship.md` pointer and `guides/loop/closing.md` |
| #77-4 | fixed: `github.md`, context section |
| #77-5 | fixed: the tables of `reviewer`, `verifier`, `plan-critic` |
| #77-7 | fixed: `README.md`, `rules-index.md`, `RATIONALE.md`, `kit/doctor.md` |
| #77-8 | fixed: `test-workflow-contracts.sh` |
| #77-9 | fixed: `prevent-destructive-commands.sh` |
| #77-10 | fixed: the three overlays |
| #77-11 | fixed: the seven prompts |
| #77-12 | fixed: `e2e-tester.md`, `story-writer.md` |
| #77-2, 3, 6, 13, 14, 15 | closed: archives, corrected before the merge |
