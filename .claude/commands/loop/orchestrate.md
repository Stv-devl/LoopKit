---
description: Runs the whole feature loop — research → interface → plan → execute → review → ship. Each step is also callable alone.
argument-hint: [--economy|--standard|--critical] [--inline-execute] [path: spec, story, handoff, research/design/plan artifact]
---

# /loop:orchestrate — the feature loop, end to end

You receive an **entry artifact** and drive it to shipped:

```
RESEARCH → INTERFACE → PLAN → EXECUTE → REVIEW → SHIP → next feature
```

A `/loop:spec` contract (light) and a reviewed story (full) enter the same loop.
**You decide** what to skip, sequence or parallelise from the real dependencies:
parallelise reads, sequence writes. Reasons for every rule below:
`.claude/guides/orchestrate.md`.

The loop's artifacts live in `docs/work/<slug>/`. The slug is **derived from the
entry artifact's path** by the rule in `/loop:research` — the only copy. Every
phase reads it out of the path it was handed; Phase 0.5 applies the same rule
itself, before research has run.

**Kit scripts** (`.claude/hooks/kit-*.py`, `.claude/scripts/*`, `.claude/hooks/*.sh`),
run by their relative path, go first in their own Bash call or right after a lone
`cd <absolute project root> &&`: nothing else before them (no `grep`, no assignment,
no other kit script). Split anything else into separate calls; it prompts, auto mode included.

## Token profile

Select once in Phase 0 and persist `Token profile: <value>` in every
`docs/work/<slug>/` artifact. `economy` (default), `standard`, or `critical` for
the cases `11-token-budget.md` lists. A downstream command inherits it and never
silently upgrades it. Mechanical shell gates always run.

## Validation mode — `moi` or `auto`, chosen once

The framing asks `Validation : moi | auto` (`/loop:spec` step 1; a full/BMAD entry is
asked at Phase 0 step 2, `AskUserQuestion`), never again in the pass. Two sources, one
job each: the spec's `Validation:` line (or that Phase 0 answer, copied into the
handoff) only opens the `Contract gate` at the end of Phase 1 and grants nothing; from
the contract go on, `python3 .claude/hooks/loop-record.py --mode` alone decides: `auto`, `moi`, or
`blocked` (a blocked stop's record, on any branch). A
restart in phase `research` re-reads the spec line;
a restart after `research` reads `--mode`, and `moi` there (no record, cleared, released,
mismatched) continues in `moi`. A blocked record stops a resume (Phase 0 step 2): the user's
`Release` yes (or the user's own `loop-record.py --release`) is the only lift, and the pass resumes in `moi`.

In `moi`, every gate after the contract is the user's: the mock-up, the contract at the
first gate, the plan-critic's `interpretation` findings, the open questions and the test
plan, a frozen-test correction. In both modes the agent commits, pushes and opens the PR;
the user merges.

**The user's choice is `auto` (the spec's `Validation:` line, or, for a full entry, the Phase 0 answer copied into the handoff), or `loop-record.py --mode` prints `auto` or `blocked`** → `.claude/guides/loop/auto.md`, "Every gate after the contract", adds to what follows here. Read the file in full first, unless it is still in your context.

## Automatic checkpoints

Maintain `docs/work/<slug>/handoff.md` inline, without a subagent, from the
`/handoff:codex` template (its frontmatter `phase:` is what a restart resumes):
create it once `docs/work/<slug>/` exists; refresh it after interface, plan, each
RED→GREEN layer, review fixes and ship gates, and on a contract amendment
re-entry. At every passed gate — the Contract gate, each plan-critic pass,
the test-plan gate, each review round — rewrite its state line (`phase:` and the
`## In progress` / `Next:` line), never append under a stale one: a resume reads
it as the truth. Store only state, changed paths,
decisions/traps and last deterministic results; link, never copy.

Before launching any agent, check `.claude/.token-stop-agents`: if present,
launch none, finish the atomic write/test, refresh the checkpoint, yield. When
`.claude/.restart-ready` exists, start no phase: finish the atomic operation, refresh
the handoff, end the turn. `workflow.sh` waits for the running agents (15 minutes at
most), then starts a fresh session on `/loop:orchestrate docs/work/<slug>/handoff.md`. Two
such restarts per feature, then it stops: the phase goes back to the plan to be split.

## Phase boundaries — a fresh session on a large context

The boundaries: Contract gate passed, interface passed, plan gate passed, EXECUTE done,
review passed. At each one, first make the handoff name the **next** phase (`phase:` and
`Next:`), after every other artifact of the phase is written: a handoff older than
`research.md`, `design.md` or `plan.md` is refused. Then read `.claude/.token-context`
(the status line writes it: `tokens`, `restart`, `supervised`) and take the one case that applies:

- **Supervised (`supervised: yes`), `moi` or `auto`, `restart: yes`**, once no agent is needed
  any more for the phase: rewrite the handoff's state lines and `phase_restart: requested` in the same Edit,
  then end the turn, nothing after it. The supervisor opens a fresh
  session on the handoff, and no passed gate is asked again. A refusal comes back as
  `phase restart refused: <reason>`: print that reason and continue with the next phase at once.
- **Supervised, any other case**: print one line, `Pas de redémarrage : <raison>` (below the
  threshold, with the token count; size unknown; no handoff; entered a worktree), and continue in
  the same turn. A session that entered a worktree (`EnterWorktree`) never requests: the
  supervisor watches the main tree. One launched with `./workflow.sh` from the worktree does.
- **Not supervised, `moi`**, `restart: yes`: the plan gate and the interface gate carry one more
  question, header `Contexte` (`/loop:plan` step 7, `/loop:interface` step 5). No question is
  added where the user is not already asked something.
- **Not supervised, `auto`: never request, never stop.** One exception: the Contract gate, where the user
  is still asked, carries the same `Contexte` question (`.claude/guides/loop/auto.md`, "Contract gate").

After the Contract gate, the branch switch and the record check come first, then the request:
the fresh session must find the branch and the record that hold `auto`. These restarts do not
count toward the two above; two in a row on one `phase:` are refused.

## Gate attempt ceiling

Every retryable gate owns one key in `docs/work/<slug>/attempts.json`:
`interface`, `contract` (light only: one failure per contract amendment, `pass` on
`as written`), `plan-critic`, `test-plan`, each `red:<layer>`, `review`, and each
ship gate (`typecheck`, `lint`, `test`, `coverage`, `build`, `audit`, `security`).
On failure run:

```bash
python3 .claude/hooks/kit-attempts.py fail docs/work/<slug>/plan.md <gate> "<last failure>" \
  --board docs/product/backlog.md --unit "<the line's Entry artifact path>"
```

`--unit` also takes the exact `Feature / story` cell. On success use action `pass` and
omit the reason. Exit 3 is the third failure: the script writes
`BLOCKED — <gate> failed 3x : <reason>` into that line's state cell, so
never start a fourth attempt. In a worktree omit `--board/--unit`, report
that exact main-tree edit and stop. Return a story to `Approved` when blocking.
A new session does not reset the counter; a successful gate does. (Small: exit 3 ejects, step 1 of Phase 0.)

---

## Phase 0 — Read & decide

Shell discipline for the whole pass:
- kit scripts run from the project root by relative path, never behind `cd x;` (`cd <absolute root> && …` at most);
- the session cwd stays at the project root: a subfolder tool runs as `pnpm --dir <sub> …`, `git -C <tree> …`
  or one `(cd <sub> && …)` subshell, never a bare `cd <sub> && …`, which persists and leaves every later
  command and agent in the subfolder (EcoCrew 2.2: the pass's push asked from `frontend/`);
- work artifacts are written with Write/Edit, never from the shell (`plan.md`, `handoff.md`, `design.md`; appending `## Gate` is an Edit);
- git in another directory is `git -C <abs> …`, never `cd … && git …`;
- no `sed -i`/`perl -i` (Edit instead), no `python3 -`/`-c` (Read/Grep or a kit script instead).

0. **Closing check**, before anything else.

   **`grep -rls --include=handoff.md --exclude-dir=node_modules '^phase: awaiting-merge' docs/work .claude/worktrees` prints a path** → `.claude/guides/loop/closing.md`, "Closing check", adds to what follows here. Read the file in full first, unless it is still in your context.

1. **Small pipeline**, picked before anything else, so before the resume
   branching of step 2. Select it when the entry is under `docs/specs/small/`, the
   plan header says `Pipeline: small`, or a resumed handoff body has `Entry:`
   naming a small spec.

   **Selected** → `.claude/guides/loop/small.md`, "Pipeline", adds to what follows here: the file says which steps are skipped or replaced. Read the file in full first, unless it is still in your context.
2. Parse the optional profile flag (default `economy`; an entry that carries a
   profile is inherited unless the user overrides) and `--inline-execute` (keeps
   EXECUTE and review fixes on Claude whatever the routing file says). Read the
   entry in full. A spec or story without its `Token profile:` line: say so. A resumed
   handoff that says `Token profile: unknown` (an automatic checkpoint found none): the
   entry's own line decides and is written back to the handoff; without one, say so,
   never `economy` in silence.

   **A `docs/work/<slug>/handoff.md`**
   (outside the small pipeline above; or `handoff-codex.md`, its name before 0.2) is a resume: first run
   `python3 .claude/hooks/loop-record.py --mode` alone, before step 0 (the closing check) and before the
   small pipeline's step 1, whenever it prints `blocked`; `blocked` → stop before any phase and write nothing.
   Ask one question, header `Release`, options `yes` / `no`, whose text opens with exactly
   `Release — docs/work/<slug>/handoff.md`. The user's `yes` releases the record as
   `loop-record.py --release` would (a hook reads the answer), and the pass resumes in `moi`; a `no` ends the
   turn. Never tell the user to type a command, and never relay the shell guard's `--release` deny text.
   Otherwise read its frontmatter, then the artifacts it links, and
   branch on `phase:`. `research` → Phase 1, keeping whatever `research.md`
   already holds (after a contract amendment the stale one was already deleted,
   "Contract amendment" below); `interface` → Phase 2;
   `plan` → Phase 3 — a `plan.md` with `## Gate` present goes to Phase 4 without
   asking; without it, if `plan.md` exists and its `## Plan critic` reads
   `surviving blockers: none`, only `/loop:plan` step 7 is asked, on `plan.md` as it
   stands; otherwise (no plan yet, or the critic not cleared — a contract
   amendment re-entry interrupted) `/loop:plan` reruns in full; `execute` → Phase 4,
   from the layer `## In progress` names (`execute_status: done` → Phase 5);
   `review` → Phase 5 (`review_status: fixes-handed-to-codex` → re-run only the
   dimensions those fixes came from, on the fix diff, never a fresh judgment pass);
   `ship` → Phase 6; `awaiting-merge` → print this pass's closing-check result
   (step 0 already ran it) and **stop**: no phase runs, `closable` already closed
   it; `shipped` → say the pass is closed and **stop**. Nothing completed is redone. A `plan.md` with no sibling handoff
   jumps to Phase 4; with one, the handoff decides.
3. **FEATURE READY check**. A story whose `Status` is `Draft`, `Done` or `Dropped` stops and asks, board or not: `Draft` has
   not passed `/stories:review`, the two others are closed. Then, if `docs/product/backlog.md` exists: not listed → add
   the line as `READY` **at the end** of the table (`Entry artifact` = the path,
   `Pipeline` = `light` for a spec, `full` for a story, `BUG` for `debug.md`) and
   say so. `DRAFT` → stop and ask. `BLOCKED` → name its reason, stop if it still
   holds, else take it back, unless the tree's record is blocked (`--mode` prints `blocked`: stop, step 2). `DROPPED` or `SHIPPED` → stop. No board → skip in one
   line. States and transitions: `/loop:product`, "The board's state machine".
   In a worktree the board is a snapshot of the base: never write it there, and its state never stops the pass.
4. **Take the entry**, in one line: a story's `Status` → `InProgress`, written once Phase 0.5 has
   decided: without a fork, in the main tree; on a fork, in the track's copy, by the session that runs there,
   never in the main tree (the PR changes that story, and a local edit would block the closing sync); the
   board line → `IN LOOP`, **only from the main tree**. In a worktree, say so and
   leave the board alone: `/loop:ship` moves the line after the merge. Any exit other than `/loop:ship` step 5 gives it
   back: the line → `BLOCKED` with its reason, from the main tree, and the story's
   `Status` → `Approved`. A kit-local hand-over (Phase 0.5) is not an exit: the line stays
   `IN LOOP`, owned by the track session.
5. Announce each **SKIP** and why. No user surface (migration, job, backend-only,
   refactor) → INTERFACE SKIP. RESEARCH is **never** skipped (small: done inline at dispatch, `/loop:small` step 2).

## Phase 0.5 — Track isolation (worktree or not)

Decide **once**, announce in one line, never revisit mid-loop.

**`git worktree list` prints more than one tree, or the board has an `IN LOOP` line that is not this pass's, or a `docs/work/*/handoff.md` of another pass has a `phase:` other than `shipped`, or the user asked for this pass in the background** → `.claude/guides/loop/fork.md`, adds to what follows here: the file decides whether to fork. Read the file in full first, unless it is still in your context.

Otherwise: "single track, no worktree".

## Phase 1 — RESEARCH

`/loop:research <entry>` → `docs/work/<slug>/research.md`. Barrier: the file
exists before designing. Retain its `Traps`: Phase 3 restates them as `Vigilance`.

**End of Phase 1 in `auto`:**

**Research is written and the user's choice is `auto` (the spec's `Validation:` line, or, for a full entry, the Phase 0 answer copied into the handoff)** → `.claude/guides/loop/auto.md`, "Contract gate", adds to what follows here: that gate comes before Phase 2. Read the file in full first, unless it is still in your context.

## Phase 2 — INTERFACE (skippable)

`/loop:interface docs/work/<slug>/research.md` → `docs/work/<slug>/design.md`.
Arity is the profile's call, declared in `/loop:interface`. The retained proposal
is rendered on the `/design` canvas before the gate. **Human gate**: the user
picks, edits or grafts, 3 rounds at most; do not enter Phase 3 on silence in `moi`. A
canvas edited after the gate reopens it. In `auto` there is no canvas and no gate
(`/loop:interface`, auto mode).

## Phase 3 — PLAN

`/loop:plan …` → `docs/work/<slug>/plan.md`. It runs `plan-critic`, refutes its
Critical/Major claims, rewrites until completeness and quality clear (scores kept
separate) or the ceiling blocks. **Human gate**: it prints the `Test plan` and
waits for an explicit go — the go freezes the test-first files
(`.claude/rules/05-testing.md`). Do not enter Phase 4 on silence in `moi`; in `auto`
the `arbiter` takes the gate (`/loop:plan` step 7).

**Light pass: the contract is validated at the first gate.** `/loop:spec` chains
straight into this command, so the user has not yet re-read the written contract:
`/loop:interface` asks it when there is a screen, else `/loop:plan` step 7, as its own
question in the gate's call. The go is recorded in `plan.md`'s `## Gate`.

**Contract amendment.** An amended contract re-enters at the earliest phase the
edit invalidates: `Scope`, `Data model` or `Custom backend` → Phase 1; `Pour toi` → Phase 1
(research re-derives `## Écarts avec la vue`); `Front
surface` → Phase 2 (reopening the INTERFACE SKIP decision); `Acceptance criteria`
or `Business logic to cover` → Phase 3. Before re-entering, delete the artifacts
the rerun replaces — `research.md`, `design.md`, `plan.md` from that phase on, each
by its exact path — and write the handoff's `phase:` to the re-entered phase. Then
rerun that phase and every phase after it, `plan-critic` included; Phase 1 writes
`research.md` from scratch. The gate that took the amendment already recorded its
failure on `contract`; do not record it again here.

## Phase 4 — EXECUTE (sequential, on the main thread)

**Routing first.** Read `.claude/workflow-routing.yml`, role `execute-green`.
Absent, `provider: claude`, `codex --version` failing, or `--inline-execute` →
everything stays on Claude (inline, or `implementer` past 70%).

**The role says `provider: codex`, `codex --version` succeeds and `--inline-execute` was not given** → `.claude/guides/loop/codex.md`, "EXECUTE", adds to what follows here. Read the file in full first, unless it is still in your context.

Implement **yourself**, in the plan's order. Three exceptions, and only these: the
RED legs (`test-writer`), GREEN past 70% (`implementer`), and the plan's parallel
lots:

```
1. DB       → /database:migration        (schema + authorization + triggers)
2. Backend  → handlers, if the plan asks for one
3. Front    → types → schemas → errors → gateway
              then ONE LAYER AT A TIME, in dependency order:
              ├─ utils        RED → GREEN
              ├─ mapper       RED → GREEN
              ├─ repository   RED → GREEN
              └─ then  : hooks → store → components → forms
4. Wiring   → router + guards
5. Tests    → hooks.ts + the rest of the test plan (gateway, UI) — MANDATORY,
              one `test-writer` launched in its mode "after the code" per file;
              run only the suites the diff touches — the full set runs once, at ship
6. REFACTOR → clean the logic with the suite green. No new behaviour, no test
              edited. This is the third leg of the cycle, not an optional tidy-up.
```

For each test-first layer the plan has:

- **RED** — one `test-writer` per feature: launch it on the first layer (test file
  path, plan path, layer), then continue the same agent with `SendMessage` for
  each next layer (no `SendMessage` in this Claude Code → launch it per layer). It writes that one file, runs it, returns the failure output,
  and never reads the module under test. `Blocked on` a contract ambiguity → the
  user decides, never you writing the test.
- **GREEN** — you, inline: just enough code in that one module. The test does not
  move. When `.claude/.token-delegate` exists (context past 70%), hand the layer to
  one `implementer` instead — test path, module path, plan — and check its proof
  run yourself.

Then the next layer. **Never batch the REDs then the GREENs.** `errors.ts` and
`gateway.ts` come right after the schemas, before the first RED: the repository
test imports them.

The RED is proved, not declared: `tdd-prove-red.sh` leaves a marker on a genuine
red, and `tdd-require-red.sh` denies the module until it exists. Denied → the test
came after the code or never failed; never work around it. One benign case: the
`test-writer` reported a real red but no marker landed — re-save the test file
**byte for byte identical** and read the verdict; anything but `RED confirmed`
means the denial was right. Once green, adding a case to a frozen file is a pure
insertion (say what it covers) with the next free id of its letter; whoever wrote
it, you append its plan line — an `implementer` reproduction case included, from
the id it reports. A case the plan gate recorded as a row (`Frozen cases to
amend:`) is not a correction: its `.tdd-unfrozen` line is written with no prompt and
the freeze hook checks each edited case against its row. A row for a test-after file (a declared
rewrite, not frozen) writes no `.tdd-unfrozen` line at all: it only lifts the PR's guarded-block
report for that case.

**A frozen case must change and no gate row covers it** → `.claude/guides/loop/frozen-cases.md`, "A frozen case must change", adds to what follows here. Read the file in full first, unless it is still in your context.

On a Python service layer the `-py` hooks
play the same roles (`.claude/guides/07-backend.md`, shipped with the FastAPI addon); hand
the `test-writer` the `.py` path. Read `.claude/rules/07-backend.md` before the first Python
file you create: it loads by itself only after that write.

Load what you need from `.claude/skills/patterns/` and `templates/`.

**A planned permission widening** is written as the exact entry the plan gate recorded (`widening <entry> → go`),
citing it. If Claude Code refuses the edit, ask one yes/no (`AskUserQuestion`, header `Widening`); on yes, make the
same Edit again: never a shell command handed back.

Impeccable applies only on a UI feature: its review stage 0 findings are advisory
input when fixing the screen, never a replacement for `design.md` or
`patterns/a11y.md`.

**Parallel lots** may fork only when their file sets are disjoint, as agents in
this track's tree, never as extra worktrees.

## Phase 5 — REVIEW

`/loop:review docs/work/<slug>/plan.md`, handing it the plan's **`Vigilance`**
section. Claude keeps the verdict. `kit-gate-route.py` routes the survivors (review stage 3)
and writes Minors and out-of-scope findings to `docs/work/<slug>/follow-ups.md`. On
`write-closure`, close those findings and rerun the route before anything else.

On `fix-batch`, the `blocking` findings always leave the main thread, in three steps:
1. The route already writes `fix-base` on `fix-batch` (the tree before this batch) when none
   exists for the round. Still run `python3 .claude/hooks/kit-gate-route.py snapshot docs/work/<slug>/plan.md`
   first: it re-records the batch's base in `fix-base`, and stays mandatory.
2. Hand off the batch:
   - **`.claude/workflow-routing.yml` says `provider: codex` for `review-fixes`, `codex --version` succeeds and `--inline-execute` was not given** → `.claude/guides/loop/codex.md`, "Review fixes", replaces the `implementer` bullet, never both. Read the file in full first, unless it is still in your context.
   - otherwise → one `implementer`, the findings as its fix batch, `fix-introduced` ones first.
     Print its `Growth:` line.
   - An e2e spec the change broke → `e2e-tester` in repair mode.
   - Once the batch has landed, when ship's overlay holds a `background-full-set` command, start
     `python3 .claude/hooks/kit-fullset.py run -- <command>` again with `run_in_background`, alone in its
     own Bash call (it stops the previous live run first), as `/loop:review` does at its start. With a `Surface:` line:
     `python3 .claude/hooks/kit-fullset.py run --base <the plan's Base> --surface <path> -- <command>`,
     one `--surface` per listed path.
3. Re-run only the affected dimensions, round + 1, on the fix diff.
   - Each reviewer gets the confirmed findings with their `Closure:`, plus
     `kit-gate-route.py diff docs/work/<slug>/plan.md fix` and `… feature`.
   - The verifier gets `fix-base` and the fix diff.
   - The route then tags `fix-introduced` and keeps only admissible findings blocking.

## Phase 6 — SHIP

`/loop:ship docs/work/<slug>/plan.md`: gates, acceptance criteria one by one,
commit via the `github` agent, board advanced, next feature named. A `critical`
profile also arms one `security-auditor` on the surfaces the diff touches before
the commit (step 1bis). On
a forked track the gates run in its worktree and the merge is `/loop:ship`'s last,
user-gated step.

## Conclusion (mandatory)

Close with: criteria met, what was SKIP and why, what stays OUT, what needs
deploying, and the next feature. If the track forked: the branch, and whether it
is merged, awaiting your go-ahead, or still open.

## Task: $ARGUMENTS
