# Research: small token pass   (entry: docs/specs/small-token-pass.md)
Token profile: economy

Sources: one `explorer` map (2026-12-30), and live probes on Claude Code 2.1.358 with Sonnet, in throwaway projects.

## Pattern to follow
- Pointer line + guide: PR #76. Shape of a pointer: condition → `path`, "section", adds to / replaces, read in full first (`ship.md:253`). Suite helpers `ll_ptr`, `ll_guide`, `ll_moved` (`test-workflow-contracts.sh:4876-4970`).
- Path-scoped rule: none in the kit yet.

## Wiring points
### Backend rule
- Copied by `install.sh:1078` (`copy_file`: an existing file is kept, the kit's goes to `.new`). `@` line written by `install.sh:702-705`, only when this run installed `CLAUDE.md`. Texts: `install.sh:641`, `1303-1307`; `addons/fastapi/README.md:47`; `docs/ADAPTATION.md:344`; `docs/Claude_Workflows.md:563`.
- On an update, `CLAUDE.md` and the rule are both kept (SR17, `test-install.sh:1903-1925`). The only precedent that tells a user to remove an `@` line is the retired-rule message, `install.sh:1176-1181`.
- `kit-doctor.py`: `check_rules_loaded` (1501-1534) treats every rule with no `@` line as never loaded. `check_rules_budget` (1547, 1564) wants the budget comment at the very start of the file.
- Suites: `sr_rules_match` compares the `@` list with the files on disk (`test-install.sh:1869-1872`); `test-rules-floor.sh:8-9` reads the budget on line 1; RP6 and SM11 cap the rule at 145 lines (`test-workflow-contracts.sh:4158`, `4395`), and it has exactly 145.

### Launcher
- `workflow.py:460-475` pins `--effort high` under `--critical`. An explicit `--effort` already wins. `restart_arguments` (485-510) receives the pinned list. Messages are `print("[workflow] …", flush=True)`.
- Pins: `test-workflow-contracts.sh:127-130`, `4499`. Docs: `.claude/guides/11-token-budget.md:21`, `docs/research-cache/settled.md:58`. `docs/refonte-loopkit.md` is a historic plan.

### `github` agent
- 19,871 bytes. "PR screenshots on `pr-assets`" is 2,267 bytes, "Merging a track back" 1,945: at most 4,212 bytes move, about 21 %, minus the pointer lines.
- Pins inside the moved text: PK52 (2501-2504), LA3 (2880-2882), CW4 (2396-2401), 1098-1103, PK37 (2126-2128). Cited by name in `.claude/guides/loop/ui-review.md:99`.
- Guides are delivered with no list to update (`install.sh:466-478`, manifest 317-332); a guide named but missing is reported by `check_shipped_paths`. `LL2 eight guides` (4959) counts `.claude/guides/loop/`: a new file there breaks it, and that folder is for the four loop prompts.

### Forced worktree removal
- `prevent-destructive-commands.sh:114-119` matches `git\s+worktree\s+remove` only, so global options between `git` and `worktree` escape. No suite tests the rule at all.

## Reusable
- `ll_ptr`, `ll_guide`, `ll_moved` for the new pointers; the retired-rule message for the update.

## Blast radius
### The false statement "no `@` line, never loaded"
`CLAUDE.md:133`; `.claude/guides/rules-index.md:6-10`; `.claude/commands/kit/doctor.md:113-116`; `docs/RATIONALE.md:239-242`; `kit-doctor.py:1502-1510`, `1528`; `test-kit-doctor.sh:205-222` (SR8 pins the message).

### Readers of `07-backend.md`
- Told to read it: `arbiter`, `plan-critic`, `reviewer`, `verifier`, `test-writer`, `security-auditor`, `/loop:plan`, `/refactor:split`, the addon's commands and patterns.
- Relies on it being loaded, with no instruction: `implementer` (`implementer.md:50`), and the main session in EXECUTE.

### Follow-ups, PR #76
| # | Where today | State |
| --- | --- | --- |
| 1 | `ship.md:197` | open: `<base>` not handed over |
| 2 | `ship.md:253-255`; `small.md:49-55` cites 4bis.1 to 4bis.3 | open |
| 3 | `frozen-cases.md:8` | open |
| 4 | `orchestrate.md:54`, same clause in `ship.md` and `review.md` | open, see Compaction |
| 5 | LL1 rows 6, 9 before the commit, 15 twice (`4908`, `4928`, `4934-4935`) | open |
| 6 | LL3 has no row for `guides/review/tests.md` (`4966-5010`) | open |
| 7 | PK33, PK35 labels (`2113`) | open |
| 8 | `closing.md:45`, several doubts in one line | open; no `phase: shipped` with no worktree is confirmed, the others are not yet located |

### Follow-ups, PR #77
| # | Where today | State |
| --- | --- | --- |
| 1 | `ship.md:257`, `closing.md:49-51` | open |
| 4 | `github.md:234`, "alone in its Bash call" | open |
| 5 | `reviewer.md:55-59`, missing keys; same table in `plan-critic`, `verifier` | open |
| 7 | `README.md:169`, `rules-index.md:18`, `RATIONALE.md:246` | open; the fourth doc was not found |
| 8 | LA8, LA3, LA4 (`2883-2911`) | open |
| 9 | the hook above | open |
| 10 | overlays of `verifier`, `plan-critic`, `reviewer`, line 5 | open |
| 11 | overlay bullet, `github.md:26-28` and six others | open |
| 12 | `e2e-tester.md:21`, `story-writer.md` | open |
| 2, 3, 6, 13, 14, 15 | old `plan.md`, `proof.md` | archive; the handoff says corrected before the merge |

## Live DB state
n/a

## External surface
### Path-scoped rules
- A rule without `paths:` loads at launch with no `@` line; one with `paths:` loads on matching files; the frontmatter is removed from the context; `paths` is the only key read. [fetched] https://code.claude.com/docs/en/memory
- Measured, one run per case unless said:

| Case | Rule in context |
| --- | --- |
| no backend file touched | no |
| Read, or Bash `cat`, of a matching file | yes |
| Write of a new file, nothing read before | yes, attached **after** the tool result |
| subagent, with and without `omitClaudeMd`, Read or Write | yes |
| `paths:` plus an `@` line | yes, at launch |
| neither | yes, at launch (one run answered no, two repeats and the transcript say yes) |

- The list `**/*.py`, `**/alembic.ini` matched `app/…`, `backend/app/…`, `backend/tests/…`, `alembic/versions/…`, `main.py` and `backend/alembic.ini`, and did not match `src/app/page.tsx` or `README.md`.
- Probes run under `/tmp` loaded no instruction file at all, controls included; the same cases inside this repo did. Cause not found.

### Compaction of an invoked command
- Documented: first 5,000 tokens of each skill, 25,000 in total, most recent first. [fetched] https://code.claude.com/docs/en/skills
- Observed in this machine's transcripts: long commands cut at 20,000 characters up to 2.1.341, in full from 2.1.345 (some versions from 2.1.334 show both).
- Probe on 2.1.358, one process, manual `/compact`: 66 markers of 66 still visible, 6 in the summary. With `claude -p --resume` in a new process before `/compact`: nothing re-attached.
- So follow-up 4 of PR #76 is not a live defect for a prompt. A guide read with Read is a different case: not probed.

## Traps (points of vigilance for the review)
- A new backend file is written **before** the rule arrives. Whoever creates one must be told to read the rule first: `implementer` and the EXECUTE phase.
- The `@` line cancels `paths:` in silence. An updated project keeps its old `@` line, and a customised rule keeps its old header: both must be told to the user, never edited.
- Frontmatter ahead of the budget comment breaks `check_rules_budget`, `test-rules-floor.sh` and the 145-line caps. A cap must not be loosened for the rule's own text.
- The four loop prompts total 80,377 bytes for a floor of 80,378.25: any addition to them needs an equal removal.
- `github.md`: the validation gate and "Keeping local in sync" stay in the prompt. The one redirection allowed is that of `Clean up`, which moves: the ban must still name it.
- Pins follow the moved text; none is dropped.
- The hook change may only add refusals: `git -C <root> worktree remove` without force must still pass.

## Open questions
- Does the doctor accept a rule with neither `@` nor `paths:`? It does load. Proposed: accept it, and say it loads at launch.
- Where do the two new guides live? Proposed: `.claude/guides/github/`.
