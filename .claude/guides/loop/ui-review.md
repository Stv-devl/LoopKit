# Loop branch: a screen, a browser flow, PR screenshots

Sent here by `.claude/commands/loop/review.md` (stages 0 and 1) and
`.claude/commands/loop/ship.md` (step 4 and `4bis-PR`).

## Stage 0

The reviewers read code. Nobody in this pipeline has eyes, so a broken hierarchy,
an unreadable contrast or an overflow at 1280px passes every other gate. This
stage is the one place someone actually looks.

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

Findings from this stage enter the same severity scale, and they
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

## E2E

**In the same message**, add `e2e-tester` agents (`subagent_type: e2e-tester` —
the only command that launches this agent, and the one its own description points
at) only for flows a unit/integration test cannot prove. Economy permits 1 tester
for the highest-risk flow, standard 2, critical one per justified flow. Each
tester owns one spec file. Give each: the artifact path, its flow, and its spec
path.

E2E is slow and brittle relative to the unit runner — it earns
its place only where a unit test cannot reach.

> Whether the tester may mutate anything is decided by the `e2e-playwright`
> skill, not here. On a read-only surface a criterion that needs a mutation comes
> back as "not coverable" — that is a legitimate result, not a gap in the review.

## Screenshots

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

## Ship

Also hand the agent the `Screenshots run:` dir from `## Gate` (or `none`) and
`<base>`. The order, when a PR is opened: (a) the agent commits; (b) on a PR with
a recorded run, the agent runs Publish steps 1-5 (`github.md`, "PR screenshots on
`pr-assets`") and returns the `section` text; (c) the main thread then writes
`docs/work/<slug>/pr-body.md` with Write, `Screenshots` block included; (d) the
agent is called again to run `gh pr create ... --body-file`.

4. After `gh pr create` returns its URL, and only when a `Screenshots run:` is recorded in `plan.md`'s
   `## Gate`: the main thread runs `python3 .claude/hooks/kit-pr-assets.py prune-local --slug <slug> --keep <the
   plan's Screenshots run: dir>`, alone in its own Bash call. It deletes the PNGs of the slug's older
   run dirs under `.pr-shots/<slug>/` and their emptied dirs, keeps the shipped run, and refuses a
   `--keep` that is not a run dir of that slug (exit 2: report it, delete nothing by hand).
