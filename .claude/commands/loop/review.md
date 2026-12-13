---
description: Review gate — parallel adversarial reviewers, then a parallel refutation pass on every finding
argument-hint: [path docs/work/<slug>/plan.md, docs/specs/<x>.md or a story]
---

# /loop:review — adversarial review gate, two stages

Confront the written code with the project rules and the acceptance criteria.

This is gate `review` under `/loop:orchestrate`'s attempt protocol. A pass clears
that key. What records a failed attempt is the route `kit-gate-route.py` gives the
surviving findings (stage 3); the third failure returns the board line as
`BLOCKED` before another fix/review cycle begins.

Two stages, because a reviewer's job is to be suspicious and a suspicious reviewer
produces false positives. Stage 1 finds, stage 2 refutes. Only what survives
refutation is worth an edit.

## Process

### Stage 0 — LOOK (UI features only, on the main thread)

The reviewers read code. Nobody in this pipeline has eyes, so a broken hierarchy,
an unreadable contrast or an overflow at 1280px passes every other gate. This
stage is the one place someone actually looks.

**You** do this — not a subagent: browser control lives on the main thread.

**Skip first.** Decide the skip (paragraph below) before anything else: a diff
with no user surface invokes nothing here, Impeccable included.

1. Launch the app with the **`run` skill**. If it won't start, that is a
   **blocking finding**, not a reason to skip the stage.
1bis. **Impeccable detector** (deterministic, before the eye pass). List the
   diff's changed UI files (`.tsx`, `.jsx`, `.css`, `.html`) and run
   `pnpm dlx impeccable detect --json` on those files, passed explicitly: an unknown
   path exits 1, but a directory with nothing scannable exits 0 with `[]`.
   Rule: an exit 0 that scanned nothing is not clean. Exit 0 on a non-empty file list is
   clean, exit 2 is findings (file:line, mapped onto the severity scale below,
   reported under `### Visual (stage 0)`). A URL target (the running app) is an
   optional extra for rendered layout. Rule: any exit other than 0 or 2 is a gap.
   Then run `/impeccable critique` on the captured screens (step 2), and
   `/impeccable audit` when the diff touches layout or a11y. They read root
   `PRODUCT.md` / `DESIGN.md`, which point at `docs/product/brief.md` and
   `docs/design-system.md`; never run `impeccable init` over them.
2. Navigate to the delivered screen and capture:
   - the **nominal** state, with real data
   - the **empty** state (no rows) and the **error** state, if reachable — these
     are the ones shipped broken, because nobody looks at them
   - a **narrow viewport** (~1280px, and mobile if the screen is meant to be)
3. Compare against `docs/work/<slug>/design.md`: screens, states, edge cases,
   user-facing copy. Divergence from the validated design is a **Major**
   (Critical if it drops an acceptance criterion). **The document is the
   reference, not the canvas it links to** — an artboard edited after the gate
   was validated by nobody (`/loop:interface`, "The canvas").
   When there is no `design.md`, compare against the plan's `Acceptance criteria`.
4. Look for what only the eye catches: hierarchy, alignment, contrast, overflow,
   truncation, loading flicker, layout shift when data lands.

Skip only when the diff has no user surface — and **announce the skip with its
reason**. Findings from this stage enter the same severity scale, and they
**bypass stage 2**: a screenshot is stronger evidence than a refutation argued
from code. Impeccable findings bypass stage 2 for the same reason.

> **Impeccable missing, or the detector cannot run?** Not installed, Node below
> 22.18, an empty file list, or critique/audit not runnable without
> a human: say exactly that in the verdict, because
> an Impeccable failure is a gap in the gate, never clean, and never a silent skip.
> Acceptance criteria that depended on that check come back as **not observed**,
> never as met.
>
> Impeccable is never a ship gate.
> It does not replace the a11y pattern (`patterns/a11y.md`).
> Playwright stays the flow proof; Impeccable judges design quality.

> **No browser tooling on this machine?** Then say exactly that, in the verdict,
> as a gap in the gate — not as a skip. This stage is the only one with eyes, so
> its absence means the review shipped a screen nobody looked at. It is a finding
> about the setup (`docs/ADAPTATION.md`, §13), and the acceptance criteria that
> depended on seeing the screen come back as **not observed**, never as met.

### Stage 0bis — the full set in the background

When ship's overlay holds a `background-full-set` command (`/loop:ship`, slot `background-full-set`),
start it now, before the stage 1 launch: `python3 .claude/hooks/kit-fullset.py run -- <command>` with
`run_in_background`, alone in its own Bash call. Never wait on it, never poll it, ignore its
notification: ship reads its record and reuses a green result on the same tree. No such section →
nothing to start.

### Stage 1 — FIND (parallel fan-out)

Every agent below is launched with `Agent` and an explicit
**`subagent_type: reviewer`** (stage 1), `e2e-tester` (the E2E half) or
`verifier` (stage 2). Never a bare `general-purpose`: the typed agents carry the
dimension checklists, the read-only contract and the model tier the token profile
is costed against — an untyped one carries none of it and silently costs more.

Read the token profile carried by the artifact (`economy` by default), skip
irrelevant dimensions first, then group the remaining dimensions:

- **economy:** at most 2 `reviewer` agents: `correctness + tests`, and
  `security + db + ui`.
- **standard:** at most 3 `reviewer` agents: `correctness`, `tests`, and
  `security + db + ui`.
- **critical:** one `reviewer` per applicable dimension, for the cases
  `11-token-budget.md` reserves `critical` for — that list is the only copy.

A reviewer may receive several dimensions and must return separate findings
under each heading. Grouping reuses the same diff, artifact and research context.

> **While they run, do not poll and do not `sleep`.** You are re-invoked when
> each one finishes. A turn spent waiting is billed twice, in tokens and in
> wall-clock, and the transcript looks busy the whole time
> (`.claude/rules/11-token-budget.md`).

Pass each: the artifact path, **and the vigilance points** as targeted criteria —
from `plan.md`'s `Vigilance` section when the artifact is a plan, since that is
research's `Traps` already restated as something checkable against this diff.
Falling back to research's raw `Traps` is correct only when there is no plan;
doing it anyway throws away the restatement `/loop:plan` was asked to produce.
A skipped dimension is **announced with its reason**, never dropped silently.

> **`tests` carries one extra check.** The test-first files — front:
> `utils` / `mapper` / `repository`-`services`; backend, when this repo carries
> the FastAPI addon: `tests/services/test_*.py` (`07-backend.md`) — were
> validated at the `/loop:plan` gate and frozen. So the dimension compares them
> against `plan.md`'s `Test plan`
> and reports any case that was **dropped, weakened or renamed** — an assertion
> that migrated toward what the code happens to do is a **Major**, even with the
> suite green. A test edited without a matching entry in `.claude/.tdd-unfrozen`
> is a **Critical**: the freeze was worked around. A correction recorded as a
> `## Gate` amendment for its case id is reported in one line and flagged for the
> merge; the matching rules live in `.claude/guides/review/tests.md`.
>
> A case **added** beyond the plan is the one legitimate divergence — the test
> list stays alive. It is still reported, in one line each, so the gate says what
> grew: unexplained, it is a **Minor**; explained by a behaviour the plan missed,
> it is a good sign and gets named as such.
>
> The dimension also checks that `.claude/.tdd-red/` holds a marker for each of
> those files. No marker means the RED phase was never observed — either the
> hooks are not wired in this tree, or the module was written first and the gate
> was bypassed. Say which; an unwired hook is a finding about the repo, not about
> the diff.

**In the same message**, add `e2e-tester` agents (`subagent_type: e2e-tester` —
the only command that launches this agent, and the one its own description points
at) only for flows a unit/integration test cannot prove. Economy permits 1 tester
for the highest-risk flow, standard 2, critical one per justified flow. Each
tester owns one spec file. Give each: the artifact path, its flow, and its spec
path.

Launch a tester only when the diff has a user flow that crosses screens or
depends on a guard. A pure migration, a scheduled job, an isolated component:
skip and say so. E2E is slow and brittle relative to the unit runner — it earns
its place only where a unit test cannot reach.

> Whether the tester may mutate anything is decided by the `e2e-playwright`
> skill, not here. On a read-only surface a criterion that needs a mutation comes
> back as "not coverable" — that is a legitimate result, not a gap in the review.

**PR screenshots (decided on the main thread, before the launch).** `<base>` is
`git merge-base HEAD <plan Base:, else the default branch>`. The decision reads
the working tree, untracked files included, never `<base>...HEAD`: before the
ship commit, that range is empty.

```bash
python3 .claude/hooks/kit-pr-assets.py ui --base <base>
```

Run it alone, in its own Bash call, from the project root: the shell guard refuses a pipe or a
chain around a kit script. The script lists the changes itself (`git diff --name-only <base>`
plus `git ls-files --others --exclude-standard`, so untracked files count) and reads `app_roots`
from `.claude/project.json`: `<root>/src/` counts as `src/`.
- exit 2 (an invalid `.claude/project.json`) → report the refusal and stop this leg; in `auto`, a
  blocked stop. Never guess `none`.
- `none`, but the diff plainly holds `*.tsx` under `src/` or an app root's `src/` → decide `ui` anyway.
- `none` → no capture, and no `Screenshots run:` line.
- `ui` → launch the tester with `PR_SHOTS=after` and a fresh
  `PR_SHOTS_DIR=.pr-shots/<slug>/<run-id>/` (UTC `YYYYMMDDTHHMMSS`). Even when no
  flow earned a tester, launch one for the changed screen. Then record
  `Screenshots run: <dir>` in `plan.md`'s `## Gate`, **replacing** any earlier
  `Screenshots run:` line: a re-review after fixes captures again, and the last
  run is the one shipped. Older run dirs stay on disk, git-ignored, and are
  never published.
- `ui` on a bugfix pass (a `BUG` entry or a `debug.md` entry): the tester runs
  first with `PR_SHOTS=after` and writes its spec and the after images. Then the
  MAIN THREAD runs `git worktree add .claude/worktrees/<slug>-base <base>`,
  installs, serves it on a free port, and runs that tester's spec file itself
  with `PR_SHOTS=before PW_BASE_URL=<that url>` into the same `PR_SHOTS_DIR`. Its
  failing exit is expected and is not a finding. Stop that server, then `git worktree remove
  .claude/worktrees/<slug>-base`. If `git worktree add` or `remove` refuses,
  stop and report: never `--force`, never `rm`.

Barrier: gather the verdicts and the run outputs.

### Stage 2 — REFUTE (parallel fan-out)

Group arguable Critical/Major findings by reviewer dimension. Launch at most
one `verifier` per dimension, each receiving a bounded batch. Economy permits
2 verifier batches, standard 3, critical one per applicable dimension. Literal,
directly proven violations bypass refutation.

- `refuted: true` → drop the finding, note it in the synthesis
- `refuted: false` → the finding is confirmed, it carries a failure scenario now

Minor findings skip stage 2 — refuting them costs more than reading them.

> Don't run stage 2 on findings you already know are real (a missing test file, a
> literal `any`). Refutation is for the arguable ones.

### Stage 2.5 — SHADOW AREAS (standard and critical only)

On `economy`, stay silent: no heading and no skipped report. On `standard` or
`critical`, launch one final read-only `reviewer`. Ask which behaviour outside
the changed files can break through a shared contract, generated consumer,
configuration twin, cache/invalidation key, route registration, migration
supersession, or caller the main dimensions did not inspect.

Return at most **3** items ordered by plausible user impact. Each needs
`path:line`, the changed dependency it shadows and a concrete failure scenario.
Each item carries the `dimension` of the surface the shadowed dependency belongs
to, one of `correctness, tests, db, security, ui`, never `shadow`.
Omit anything already covered by a normal finding. Refute Critical/Major items
with `verifier`; report Minors. Zero items is `Shadow areas: none found.` This
belongs to the same `review` attempt and never creates a sixth permanent review
dimension.

### Stage 3 — SYNTHESIS

1. Aggregate the **surviving** findings: Critical / Major / Minor.
1bis. **Log every finding, survivor or refuted**, one JSON line each, to
   `.claude/.kit-health.jsonl` (gitignored, local-only —
   its reader is `kit-doctor.py` `check_kit_health`; the hooks write there too, one
   line per deny and per ask they print). `reviewer`/`verifier`
   are read-only, so this runs here, on the main thread, once their verdicts are
   in — not inside either agent, and never a shell write into the project:
   ```bash
   python3 .claude/hooks/kit-health.py finding --dim <dimension> --verdict confirmed|refuted|minor --summary "<one line>"
   ```
   Run it alone, in its own Bash call (no pipe, no chain). One call per finding. A missing `.claude/` write permission is not a review
   failure — best-effort, same as every other emitter of this probe.
2. Walk the acceptance criteria — an uncovered criterion is a Critical regardless
   of what the reviewers said.
3. Global verdict: **FAIL** if ≥1 Critical or an uncovered criterion, **CONCERNS**
   if only Major/Minor, else **PASS**.
3bis. **Route the survivors.** Write them with Write to
   `docs/work/<slug>/route-review-<round>.json`, an object `{"mode": "review", "round": <round>,
   "findings": [...]}`. Each one carries `id`, `severity` (`Critical`, `Major` or `Minor`), `dimension`
   (one of `correctness, tests, db, security, ui`; a Stage 2.5 item takes the dimension of the
   dependency it shadows), `class` (one of `security, correctness, data-integrity, architecture,
   test-quality, maintainability, other`, on every finding, Minor included), `path`, `line`,
   `problem`, `scenario`, `regression`, `status` and `closure`. `status` is `new` or `not-fixed`:
   a finding the re-review answered `fixed`, or the verifier refuted, is dropped before the route.
   Round 1 is the first review: a fresh `/loop:review` is round 1, and only
   `orchestrate.md` Phase 5 step 3 increments the round. A prior finding the re-review
   answered `not fixed` enters the file again with `status: not-fixed`. The findings the
   main thread raised itself (stage 0, Impeccable, the acceptance walk) have no verifier
   to write their `Closure:`: the main thread writes it before the route. Then run
   `python3 .claude/hooks/kit-gate-route.py route docs/work/<slug>/route-review-<round>.json`.
   The script appends every Minor and every out-of-scope finding to
   `docs/work/<slug>/follow-ups.md`, never twice. Its `attempt` is the one `review` records:
   - `fail` → `kit-attempts.py fail … review "<attempt.reason>"`;
   - `pass` → `kit-attempts.py pass … review`;
   - `none` → nothing.

   Branch on `next`:
   - `write-closure`: write the `Closure:` of each `needs-closure` finding, Edit the input
     file, and rerun with the same round.
   - `fix-batch`: the `blocking` findings are the batch (`orchestrate.md` Phase 5).
   - `clear`: the gate clears. A Minor never starts a fix batch.

   Whatever `next` is, rewrite the handoff state line for this round (`review_status` in the
   frontmatter, the round and its verdict on the `## In progress` `Next:` line:
   `/loop:orchestrate`, "Automatic checkpoints") before the next step.
   The skeleton below stays at column 0 so the contract tests can read it.

Skeleton (accepted as written by `kit-gate-route.py route`, a round-1 file with one complete finding; copy it and change the values):

```json
{
  "mode": "review",
  "round": 1,
  "findings": [
    {
      "id": "F1",
      "severity": "Major",
      "dimension": "correctness",
      "class": "correctness",
      "path": "src/features/orders/orders.utils.ts",
      "line": 12,
      "problem": "total() drops the last line item",
      "scenario": "total([a, b]) returns a.price, expected a.price + b.price",
      "regression": false,
      "status": "new",
      "closure": "the case total sums every line item passes"
    }
  ]
}
```

4. Report the refuted findings in one line each — they are the proof the gate
   isn't rubber-stamping.
5. Propose the fixes. Don't apply them without agreement, unless the caller
   (e.g. `/loop:orchestrate` Phase 5) already asked for it. In `auto`
   (`python3 .claude/hooks/loop-record.py --mode`, alone in its own Bash call, prints `auto`; `blocked` → stop, `/loop:orchestrate`
   Phase 0 step 2) the fix batch runs
   without asking; any choice the route leaves to the user (record the failure or fix, a fix's
   design, fix now or follow-up) goes to one fresh `arbiter`; two consecutive rounds each
   bringing a new confirmed fix-introduced Major in the same mechanism → blocked stop.

## Output

```
## Review verdict: PASS | CONCERNS | FAIL
### Visual (stage 0)
- <screen/state> — what was seen vs what design.md says   (or "skipped — no UI")
### E2E
- <flow> — <n> passed / <n> failed, spec at <path>   (or "skipped — <reason>")
- Not coverable: <criterion> — <why>
### Confirmed — Critical
- path:line — problem + failure scenario
### Confirmed — Major / Minor
- path:line — problem
### Refuted (dropped)
- <finding> — <why it doesn't hold>
### Criteria
- <n>/<n> covered — <the uncovered ones>
### Skipped dimensions
- <dimension> — <reason>
```

> Alternative: native `/code-review` for a generalist off-artifact review.

## Task: $ARGUMENTS
