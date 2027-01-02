# Research: trial-false-signals   (entry: docs/specs/trial-false-signals.md)
Token profile: economy

## Pattern to follow
- Undeclared folder found by the doctor: `app_folder_coverage`, `.claude/hooks/kit-doctor.py:163-192`, cases KD31-KD39 in `test-kit-doctor.sh:585-660`.
- PR state fixtures: `lp_pr_shim`, `lp_pr`, `lp_state`, `.claude/hooks/test-hooks.sh:5910-5965`.
- A prompt block run for real under a fake `pnpm`: TS3, `test-workflow-contracts.sh:3089-3111`.
- Plan of a kit pass (suite ids instead of U/M/R/B ids, no freeze on bash suites): `docs/work/small-anywhere/plan.md`.

## Wiring points
1. **`orphaned`** — `.claude/scripts/loop-pr-state.sh:86-89` compares merge dates only. The only gh call is `gh pr view --json state,baseRefName,mergedAt,number` (:57): no head commit. The script makes no git call and runs in the caller's cwd. Prose: `.claude/guides/loop/closing.md` (closing check), `ship.md:244-248`, `tracks.md:24-37`.
2. **Gate text** — `.claude/guides/loop/auto.md:54-72` puts the view, the gaps, the full contract and the traps in the question. `.claude/commands/loop/plan.md` step 7 puts `## Pour toi`, the contract and the traps in the questions. `interface.md:88-97` already prints the contract before the call.
   `loop-record.py:379-395` reads only the first two lines of `Contract gate` and the exact answer `as written`; `:343-356` reads the first line of `Plan gate`, then the rows down to the first blank line.
3. **Coverage** — `ship.md:46-51`: a jq probe on the root script string wants `vitest run` and `--coverage`. A relay has neither, so `test:run` runs. Nothing in the kit resolves a workspace package.
4. **Declared rewrite** — `plan.md` template: "Test-after cases carry none" (no id). `frozen-cases.md`, "Declared rewrites", `arbiter.md` and `loop-record.py:51-52` all need an id `[UMRB][0-9]+` or a `test_…` name.
5. **Background set** — `review.md:33-40` starts the command at every review, and `orchestrate.md:342` after each fix batch. `kit-fullset.py` knows nothing of the diff. Ship decides by prose ("when the diff touches its surface", `ship.md`, slot `extra-gates`).
6. **Doctor** — `kit-doctor.py:654-671`: `ok` with `0 app root(s)`. Levels are `ok`, `DIVERGENCE`, `MISSING`, `OVER` (the last three fail), `FILL`, `skip` and `INFO` (not failing). There is no warning level: `INFO` is the non-failing one.

## Reusable
- `case-hash.sh`, `loop-record.py` ledger and `ROW_RE`: no code change is needed for item 4 once the template prescribes an accepted id.
- `project_config.load` for `app_roots` and `server_roots`.
- `kit-gate-route.py` already reads the plan's `Base:` line: the same value is the base of the background set.

## Blast radius
- `closable` is also read by `small-lib.sh:202-206` (`closable` or `stacked:*`, without `--chain`): not touched, the new check runs only under `--chain` and only where `orphaned` was printed.
- `install.sh` copies `.claude/scripts/*` as a whole: a new script ships with no list to edit.
- Allow entries: `settings.json:89-90` and `install.sh:532-533` hold the exact `run --`/`gate -- .claude/scripts/kit-suites.sh` forms. The kit repo declares no surface, so its command does not change and no entry is added.

## Live DB state
n/a

## External surface
- Question length: about 2,000 characters, from three passes (`docs/work/lean-loop-prompts/handoff.md:53`, `addon-security-majors/handoff.md:53`, `arbiter-lean-context/handoff.md:42`). Measured, never documented: not in `settled.md`.
- Longest spec: `docs/specs/fast-lane.md`, 56,875 characters (Scope 34,705; Acceptance 5,518; Objective 1,322).

## Traps (points of vigilance for the review)
- The default branch known locally can be stale right after a merge: the check then says "not in", never a wrong `closable`. The closing prose must fetch once before it concludes.
- The commit to look for is the head of the PR of the pass's own branch, not the head of a later hop.
- `gate_answer` keys the answer by the full question text; the two parsed lines stay first and adjacent.
- TS3 extracts ship's block from its first line to `^fi$`: that line keeps its exact shape.
- A skipped background set must leave no record that ship could take for a green one.
- A base that cannot be read, or a failing git, starts the suite: never skip on doubt.
- `test-fullset.sh` asserts its exact number of cases (24).
- No `… | grep -q` under `pipefail` (`kit-lint.sh`); shellcheck `-S warning` on every script; no network in the suites.
- `wc -m` and `${#x}` count characters only under a UTF-8 locale.

## Open questions
- Which level does the doctor use for an undeclared app folder: `INFO` (reported, exit unchanged) or `MISSING` (the doctor fails, as for a FastAPI folder)? The spec says "warns". Settled by the user.
- How does a project say which folders its background command covers? `server_roots` of EcoCrew is `backend/app` and `backend/alembic`, without `backend/tests`. Settled by the user.
- Which id does a rewritten case take when its title has none? Settled by the user.
