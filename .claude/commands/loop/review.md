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

**You** do this — not a subagent: browser control lives on the main thread.

**Skip first.** Decide the skip (paragraph below) before anything else: a diff
with no user surface invokes nothing here, Impeccable included.

Skip only when the diff has no user surface — and **announce the skip with its
reason**.

**The diff holds a `.tsx`, `.jsx`, `.css` or `.html` file, or changes what a user sees** → `.claude/guides/loop/ui-review.md`, "Stage 0", adds to what follows here. Read the file in full first, unless it is still in your context.

### Stage 0bis — the full set in the background

When ship's overlay holds a `background-full-set` command (`/loop:ship`, slot `background-full-set`),
start it now, before the stage 1 launch: `python3 .claude/hooks/kit-fullset.py run -- <command>` with
`run_in_background`, alone in its own Bash call. When the section also holds a `Surface:` line, the form is
`python3 .claude/hooks/kit-fullset.py run --base <the plan's Base> --surface <path> -- <command>`, one `--surface`
per listed path: the script starts nothing when the diff touches none of them. Never wait on it, never poll it, ignore its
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

Pass each: the artifact path, **and the vigilance points** as targeted criteria —
from `plan.md`'s `Vigilance` section when the artifact is a plan, since that is
research's `Traps` already restated as something checkable against this diff.
Falling back to research's raw `Traps` is correct only when there is no plan;
doing it anyway throws away the restatement `/loop:plan` was asked to produce.
A skipped dimension is **announced with its reason**, never dropped silently.

Launch a tester only when the diff has a user flow that crosses screens or
depends on a guard. A pure migration, a scheduled job, an isolated component:
skip and say so.

**The diff has a user flow that crosses screens or depends on a guard** → `.claude/guides/loop/ui-review.md`, "E2E", adds to what follows here. Read the file in full first, unless it is still in your context.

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

**The script prints `ui`, or its `none` was overruled** → `.claude/guides/loop/ui-review.md`, "Screenshots", adds to what follows here. Read the file in full first, unless it is still in your context.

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
   (e.g. `/loop:orchestrate` Phase 5) already asked for it.

   **`python3 .claude/hooks/loop-record.py --mode`, alone in its own Bash call, prints `auto` (`blocked` → stop, `/loop:orchestrate` Phase 0 step 2)** → `.claude/guides/loop/auto.md`, "Review", replaces this step. Read the file in full first, unless it is still in your context.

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
