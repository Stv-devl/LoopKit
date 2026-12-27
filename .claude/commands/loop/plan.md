---
description: PLAN step — merge research + design into an executable plan with an explicit parallelisation map
argument-hint: [path docs/work/<slug>/research.md or design.md]
---

# /loop:plan — the write order, decided once and written down

Third step of the loop. You merge the entry artifact + research + design (+ the
architecture, in the full pipeline) into **one executable plan**. This is where
the technical context finally lands on the story: the stories were written
functional on purpose, `/loop:plan` injects the paths, contracts and pitfalls at the
moment they are freshest.

You **do not write code here**.

## Process

1. Read, in this order: `docs/work/<slug>/research.md`, `docs/work/<slug>/design.md`
   (if it exists), the entry artifact (spec or story), and
   `docs/architecture/<feature>.md` if the full pipeline produced one.

   > **Two slugs, and they are not the same string.** `<slug>` above is the
   > **loop** slug, and for a story it carries the story number:
   > `docs/stories/inbox/1.2.md` → `inbox-1.2` (`/loop:research`, "The slug", the only
   > copy of the rule). The architecture is written **once per PRD**, so its file
   > is `docs/architecture/inbox.md` — the loop slug without its `-<epic>.<story>`
   > suffix. Look it up under the loop slug and you find nothing, and this step
   > plans the story **without its architecture, silently**. Same failure the loop
   > already guards for the research folder, one directory over.

   > From `design.md`, two columns are **obligations on this step**, not
   > decoration. `To build first?` marks a primitive the design system declares
   > but nobody has coded: it goes into the write chain **before** the screen that
   > consumes it, or that screen is planned against a component that does not
   > exist. `New?` marks a primitive being invented — check it was argued against
   > `docs/design-system.md` before you schedule it.
2. Build the **dependency graph**: DB → backend → front → wiring → tests. The
   test-first layers carry their tests *inside* their chain, not at the end, and
   each one is walked RED→GREEN before the next one starts — see the write chain
   below.

   > **Which layers those are depends on the repo, and there may be two sets.**
   > Front: `utils`, `mapper`, `repository`/`services` (`05-testing.md`).
   > Backend, when this repo carries the FastAPI addon: `app/services/**`
   > (`07-backend.md`) — a *separate* cycle, its own hooks, its own runner, and
   > `tests/` mirrors `app/` so the test path is derivable from the module path.
   > A plan that schedules the front legs and leaves the backend service as a
   > plain "write the service" line sends EXECUTE into a hook that will deny the
   > module: the RED was never scheduled, so it was never proved.

   > **`errors.ts` and `gateway.ts` are written before the first RED**, right
   > after the schemas. They are test-after layers (`.claude/rules/05-testing.md`)
   > but they are **imported by** the repository, so its test file cannot resolve
   > without them — the RED leg would then fail on a missing gateway instead of on
   > the behaviour it names, and `tdd-prove-red.sh` refuses that as
   > `unresolved-other`. Writing them early costs nothing: their own tests still
   > come later, in step 5.
3. Decide and **announce in one line each**:
   - what is **SKIP** (e.g. "Backend: NONE per the spec")
   - the **sequential write chain** (who writes what the next one reads)
   - the **parallelisable lots**: branches that write disjoint files. Two lots are
     parallel only if no file appears in both. Lots fork as agents in **this**
     tree — a lot never gets its own worktree (`.claude/guides/10-worktrees.md`).
   - the **shared foundations** this feature touches (migrations, `src/lib/*`,
     `shared/*`, router, providers, lockfile). They are what forbids another
     feature from running beside this one in parallel — name them, they are the
     input of the worktree decision.
4. **Write** `docs/work/<slug>/plan.md`. Take `<slug>` from the path you were
   handed — `/loop:research` already recorded it by creating that folder, so reading it
   off the path cannot disagree with it. Deriving it again from the entry artifact
   would.

   **`## Pour toi`, written in `moi` only** (`python3 .claude/hooks/loop-record.py --mode` alone in its own Bash call
   is not `auto`): the user's 3-minute view, in French, first after the header, so it
   is read before anything else. Write it last, once `## Files` is settled: its tree lists exactly the paths of `## Files`,
   no more, no less. Business language, one short note per line, no line starting
   `Base:`. In `auto` the view lives in the spec (`/loop:spec`) and the plan has none.
5. **If the entry artifact is a story**, fill its `## Plan` section with a
   condensed version (files, contracts, pitfalls) and a link to the full plan.
   This is where the architecture context finally lands on the story — the reason
   `/bmad:sm` deliberately left it empty. Skip for a `/loop:spec` entry (the spec has
   no such section).
6. **PLAN CRITIC GATE.** Launch one `plan-critic` with the plan path and its entry
   artifact. It returns `completeness` and `quality` as two independent scores;
   never average them. Hand every Critical/Major claim to a `verifier` using the
   same find-then-refute mechanics as `/loop:review`.

   **Route the survivors.** Write them with Write to
   `docs/work/<slug>/route-plan-<pass>.json`, an object `{"mode": "plan", "pass": <pass>,
   "findings": [...]}` (fields: `plan-critic.md` output plus
   `status`, `in_rewritten_section`, `hook`, `leg`, `test_path`), then run
   `python3 .claude/hooks/kit-gate-route.py route docs/work/<slug>/route-plan-<pass>.json`.
   The allowed values: `severity` is `Critical`, `Major` or `Minor`; `status` is `new` or
   `not-fixed` (a fixed finding is left out); `kind` is `demonstrated`, `interpretation` or
   `vigilance` (or `null`); `p1_class` is `a` to `d`, or `null` for a vigilance finding (a P1 finding is
   `demonstrated` or `interpretation`); `hook` is `require-red`, `freeze` or `null`; `leg` is
   `claude` or `codex`.

   Fill `leg` from `.claude/workflow-routing.yml`: the `provider` of the role that owns the
   finding's step (`execute-green` and `review-fixes` may be `codex`); `execute-red` is
   always `claude`. `hook` is the guard hook the finding names (`require-red` or `freeze`)
   and `test_path` the test file it concerns, both `null` when the finding names none.
   The skeleton below stays at column 0 so the contract tests can read it.

Skeleton (accepted as written by `kit-gate-route.py route`, a pass-1 file with one complete finding; copy it and change the values):

```json
{
  "mode": "plan",
  "pass": 1,
  "findings": [
    {
      "id": "F1",
      "severity": "Major",
      "claim": "the test plan has no case for an empty order",
      "p1_class": "c",
      "kind": "demonstrated",
      "status": "new",
      "in_rewritten_section": true,
      "closure": "the plan lists a case for an empty order",
      "hook": null,
      "leg": "claude",
      "test_path": null
    }
  ]
}
```

   The script decides the route; you apply it. First, whatever `next` is:
   - a `demonstrated` finding the verifier refuted is dropped before the route,
     never re-entered as `interpretation`;
   - every `vigilance` finding is appended to the plan's `## Vigilance` as a line
     the review must check, unless that line is already there;
   - every `hook-covered` finding (a missing RED leg or `.tdd-unfrozen` line on a
     leg a registered hook guards) is fixed in place, with no failed attempt.

   Then branch on `next`:
   - `write-closure`: write the `Closure:` of each `needs-closure` finding into the
     finding and the input file (Edit), and rerun the route with the same pass.
   - `rewrite`: rewrite the plan for the `rewrite` findings only. A finding inside
     a section a previous pass rewrote is answered first by narrowing that rewrite.
     Rerun the affected axis on the surviving findings and the
     rewritten sections only (`plan-critic.md`, "Rerun after a rewrite").
   - `arbitrate`: no rewrite; step 7 prints them under `Plan critic, open`. In `auto`, `arbitrate` goes to the `arbiter` (step 7, auto mode).
   - `blocked`: apply the loop's `BLOCKED` contract.
   - `clear`: the gate clears.

   `attempt.action` `fail` records a failed pass as gate `plan-critic` in
   `docs/work/<slug>/attempts.json` through `kit-attempts.py` with
   `attempt.reason`; `pass` records the pass; `none` records nothing. At the third
   failed pass, stop and apply the loop's `BLOCKED` contract; a fourth rewrite is
   never attempted. Persist the final two scores under `## Plan critic` in the
   plan. After each pass, rewrite the handoff state line (`/loop:orchestrate`,
   "Automatic checkpoints"); after the gate of step 7 too.
7. **TEST PLAN GATE — stop and ask the user** (`moi`). **In `auto`**
   (`python3 .claude/hooks/loop-record.py --mode`, alone in its own Bash call, prints `auto`; `blocked` → stop, `/loop:orchestrate`
   Phase 0 step 2) nobody is asked: one fresh
   `arbiter` takes the whole gate — the test plan against the spec's Acceptance criteria
   and Business logic, the expected values' sources and the order, the open questions
   with their proposed answers, and `Plan critic, open`. Before it, one fresh `arbiter` per `Hors vue :` line
   of `## Vigilance` (plan-critic's out-of-view additions, `auto` only), each handed
   the line, the spec's `## Pour toi` and research's `## Écarts avec la vue`: its
   `kind: decision` verdict is `accept` (an acceptance criterion requires the
   addition) or `refuse` (none does: the plan is rewritten inside the view before
   the test-plan `arbiter` runs — that rewrite is this gate's first round). Its `go` or numbered corrections;
   **2 rounds** at most (rewrite, a second fresh `arbiter`), then a blocked stop.
   `## Gate` records `arbiter go`, never a user go: the record keeps no plan rows from it,
   and each frozen case the plan amends needs its own `kind: frozen-case` verdict
   (`/loop:orchestrate` Phase 4, auto mode) before its `.tdd-unfrozen` line. Each declared
   rewrite of a test-after file (below) goes to one fresh `arbiter` per declared rewrite, its
   verdict `kind: declared-rewrite` (`accept` or `refuse`; it never unfreezes anything). The rest of
   this step is the `moi` gate. Print the `Test plan` section in
   full and wait for an explicit go.

   **The go is asked through `AskUserQuestion`, in every pipeline** (`light`,
   `full`, `BUG`): one question with header `Plan gate`, options `go` and `amend`,
   never pre-filled (`answers` is the user's; the hook denies it). Its text opens with
   exactly these lines, which `loop-record.py` parses on the user's `go` to write the
   loop record the pass's own push and PR rely on (`/loop:ship` `4bis-PR`):

   ```
   Plan go — docs/work/<slug>/plan.md
   Frozen cases to amend:
   <test path> | <case id> | <sha256 of the new title>

   Permission widening:
   <none | one exact allow entry per line>
   ```

   or `Frozen cases to amend:` then `none`. The `Permission widening:` lines come after a blank line, from the
   plan's own `Permission widening:` line under `## Files`; `loop-record.py` reads only the lines above it. When
   that block is not `none`, the same call carries a second question, header `Widening`, options `go` / `refuse`,
   never pre-filled; its answer is recorded in `## Gate` as `widening <entry> → go|refuse`. In `auto`, a widening
   is never the arbiter's: one listed in the Contract gate's `Kit release` text is covered by that go;
   one not listed there asks the user once in moi after a `Kit release` go, and is a blocked stop without one. A row is a frozen case this plan
   corrects; print first its old line, its new title and the reason, so the user
   reads the title the hash stands for, then compute the digest with
   `.claude/scripts/case-hash.sh '<new case title>'` (single quotes; a title holding
   `'`, an escape or a template literal is refused by the freeze hook). On the go,
   each row's `.tdd-unfrozen` line is written with no second ask, and an `amended`
   line goes to `## Gate`.

   A plan that rewrites existing cases of a test-after file (one the freeze does not cover,
   hooks and components) lists each one in the same `Frozen cases to amend:` block, so the PR's
   guarded block does not report it as an undeclared rewrite. The id is the case id (`U2`) or,
   in a Python file where several `def test_` share an id, the full function name the guarded
   block reports (`test_s27_ac5_a`); the hash is that of the new title.
   Such a row writes no `.tdd-unfrozen` line: the file is not frozen.

   **The user's view comes first.** The question prints `## Pour toi` verbatim after the parsed block and a blank line,
   above everything else it prints (contract, open questions, test plan): the
   parsed lines stay first for `loop-record.py`, the view is the first thing the
   user reads. The view is the plan's own `## Pour toi`, written in `moi` only.

   **First, clear research's `Open questions`.** That section holds what no probe
   could settle, and this gate is the last moment it is free to settle them: after
   the go, those cases are frozen. Print each open question with what would settle
   it, and either answer it from the work done since, or put it to the user
   alongside the three questions below. An open question carried past this point
   silently becomes an assumption baked into a frozen test — which is exactly the
   failure this gate exists to prevent. If research left none, say so in one line.
   During `/loop:plan`, `research.md` is read-only: a question is answered at this
   gate, never cleared by editing research.

   **On a light pass** (research's `(entry: …)` names `docs/specs/<x>.md`), the
   gate does three things more:
   - **The contract, unless the interface already took it.** Ask it when
     `design.md` is absent, or when its `Contract:` line reads `amended:` — then
     print the amended sections first, so the user checks your rewrite of their
     words. An amendment that is
     exactly the user's own words is recorded, not asked again (`amended: … (user's own)`): the go already covers it. Print the spec's `Objective`, `Scope` IN/OUT and `Acceptance criteria`
     verbatim under `Contract (validated by this go)`, research's `Traps` one line
     each, and ask it as its own question in the same `AskUserQuestion` call as
     the test plan: `as written` (→ `kit-attempts.py pass` on `contract`) or free
     text to amend (→ edit the spec, record a failure on `contract`, hand back to
     `/loop:orchestrate`, "Contract amendment"). Never edit research from here.
   - **A proposed answer per open question**, with the case id(s) it decides, and
     that answer already written into the printed `Test plan`: `go` accepts the
     test plan and every proposed answer exactly as printed. Any other reply
     amends the plan and asks step 7 again, on the amended plan; only a `go` is
     recorded.
   - **The go is recorded.** Append `## Gate` to the plan: date, `go`, the
     contract line (copied from `design.md` when the interface took it;
     append each further amendment made here, never replace the earlier
     one), each open
     question with the answer taken. A later rewrite of `## Test plan` inside this
     command, before EXECUTE, deletes `## Gate`; a frozen-test amendment during
     EXECUTE appends to it, creating it if absent (`orchestrate.md`, Phase 4).

   **`Plan critic, open`**, when step 6 routed `arbitrate` (pass 2, every
   surviving Major an `interpretation`): print each one with the critic's claim
   and a proposed answer, that answer already written into the printed plan, in
   the same `AskUserQuestion` call as the test plan. `go` accepts them as printed
   and clears the gate (`kit-attempts.py pass` on `plan-critic`); any other reply
   amends and asks step 7 again. Every pipeline takes this, `full` and `BUG`
   included.

   **A large context, not supervised** (`moi` only). When `.claude/.token-context` says
   `restart: yes` and `supervised: no`, the same call carries one more question, header
   `Contexte`, options `continuer` and `/clear puis go`; drop it when the call already holds four
   questions. On `/clear puis go`, once the go is recorded, refresh the handoff
   (`phase: execute`) and end the turn with those two words to type. `go` finds the pass by its
   `IN LOOP` board line: without one, give the full `/loop:orchestrate <handoff>` command in its place.

   `full` and `BUG` keep this step exactly as written, contract and proposed
   answers aside; `## Gate` is still written on their go.

   **And if this plan corrects a defect** — a bug report, a `/loop:review` finding, a
   regression — check that the `Test plan` opens with the case that **reproduces
   it**, at whatever layer the defect lives, component included
   (`.claude/rules/05-testing.md`, "A bugfix opens with the test that reproduces
   the bug"). If it is missing, add it before printing: it is not an edge case
   appended at the end, it is the first case, and the bug report is its
   specification. A fix planned without it is a fix nobody can prove — and if the
   file is already frozen, the case is a pure insertion, so nothing about the
   freeze excuses its absence. Say in one line which case reproduces the defect,
   or say the plan corrects nothing.

   Then ask exactly three questions:
   1. Is this the right definition of "correct"? A missing case here becomes a
      bug that passes every downstream gate.
   2. Is the order right — core business behaviour before edge cases?
   3. Is any case simply wrong?

   This is the **last moment where fixing is free**: after the go, those files are
   frozen (`.claude/rules/05-testing.md`) and the implementation is written
   against them. Amend the plan from the answer, then continue. Do not start
   EXECUTE on silence in `moi`.

8. **Stop.** Suggest `/loop:orchestrate docs/work/<slug>/plan.md` (which executes,
   reviews and ships), or execute inline if the caller already asked for it.

## Template `docs/work/<slug>/plan.md`

```markdown
# Plan: <feature>   (entry: <path> · research: <path> · design: <path|n/a>)
Token profile: economy | standard | critical
Base: <sha>   <the merge-base of the branch: `kit-gate-route.py` diffs the feature from it>

## Pour toi (lecture 3 min)
<`moi` only — omit the whole section in `auto`>
Taille : petite | moyenne | grosse · Migration destructive : oui | non | aucune migration

### Objectif
<2 phrases, langage métier>

### Ce que ça touche
~~~
<repo>/
└── <dossier>/
    ├── <fichier>     (+) <ce qu'il fait>
    └── <fichier>     (~) <ce qui change>
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
| Table | Colonne | Statut |
| --- | --- | --- |
| <table> | <PK, FK, colonne changée ou lue> | + ajout · ~ modif (avant : …) · - suppression · lu |
<une ligne : ce qui arrive aux données existantes — or « Aucune modification, tables lues : … »>

### Pourquoi chaque ajout
- <table, colonne, route, dépendance ou composant nouveau> : <le critère d'acceptation qui l'exige>
- Alternative écartée : <l'option plus lourde, et pourquoi> <only when one was tempting>

### Comment tu testes
1. <action dans l'appli> → <résultat attendu>

## Skips
- <step> : SKIP — <why>

## Write chain (sequential)
1. DB — <migration via /database:migration, objects touched> | SKIP
2. Backend — models → schemas → **[services RED→GREEN]** → api routes →
   registration | SKIP
   <The RED→GREEN leg is there only if this repo carries a backend whose service
   layer is test-first — with the FastAPI addon it is `app/services/**`
   (`.claude/rules/07-backend.md`). On a backend without that cycle, drop the
   brackets and say so: "test-after, per <rule>".>
3. Front — types → schemas → **errors → gateway** → then one layer at a time,
   never batched:
   **[utils RED→GREEN]** → **[mapper RED→GREEN]** → **[repository RED→GREEN]**
   → hooks → store → components → forms
4. Wiring — routes, guards, providers
5. Tests — <the test-after layers: hooks, gateway if needed, UI if any>; run only the
   suites the diff touches — the full set runs once, at ship
6. Refactor — <clean the logic under a green suite, no test edited>

## Parallel lots (inside this track, same tree)
| Lot | Files owned | Depends on |
| --- | --- | --- |
<disjoint file sets only. If nothing is disjoint, write "none — fully sequential".>

## Track isolation
- Worktree: <`.claude/worktrees/<slug>` on `feat/<slug>` — because N tracks in flight | none, single track>
- Shared foundations touched: <migrations / src/lib / shared / router / lockfile / none>
  <If any: no other feature runs in parallel with this one until they are merged.>

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |

Permission widening: <none | one exact allow entry per line>

## Contracts
<repository signatures returning Result<T>, query keys, routes, Zod types,
backend request/response shape>

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — front: `utils.ts`, `mapper.ts`, `repository.ts`/`services.ts`
###              backend (if the addon is installed): `tests/services/test_*.py`
<One block per test file. Inside each block, ordered: main business behaviour
first, business rules next, edge cases last. Every case is a sentence that could
be the case name verbatim — an `it()` on the front, a `def test_…` on the
backend. Every `Result<T>` has both branches; every backend service that takes an
isolation key has its cross-tenant case, because nothing else enforces isolation
and the file freezes after this gate.>

<Every test-first case carries an id: `U` utils, `M` mapper, `R`
repository/`services.ts`, `B` `tests/services/test_*.py`, numbered per letter
across the plan in plan order, never reused. A case added after the go (EXECUTE,
a review fix's reproduction case, a debug plan) takes the next free id of its
letter. The test title starts with the id (`test-writer`), and `/loop:review`
matches frozen tests to these lines by id. Test-after cases carry none.>

<If this plan corrects a defect, the **Reproduction** block below is mandatory and
comes first — in the block of whatever file owns the defect, test-first or
test-after. One case, phrased as the bug: it must fail on the current code.
Delete the block when the work introduces new behaviour only.>

#### <path/to/x.repository.test.ts>
**Reproduction** <only when this plan fixes something>
- [ ] R1 <the case that fails on the pre-fix code>
**Core behaviour**
- [ ] R2 <case>
**Business rules**
- [ ] R3 <case>
**Edge cases**
- [ ] R4 <case>

#### <path/to/x.utils.test.ts>
**Core behaviour**
- [ ] U1 <case>

### Test-after — hooks, gateway, UI
<*.test.ts(x) files + the cases that must exist. A defect living here gets its
**Reproduction** case too — no hook proves it, which is why it is planned.>

<Business logic without a test = FAIL, cf. .claude/rules/05-testing.md>

## Vigilance (carried from research)
- <each trap from research.md, restated as something the review must check>

## Acceptance criteria (carried from the entry artifact)
- [ ] <verbatim, they are the final gate>

## Plan critic
- completeness: <0-100>
- quality: <0-100>
- surviving blockers: none

## Gate
<written on the go, step 7 — never before>
- <date> go
- Contract: as written | amended: <one line per edit>   (light only)
- <open question> → <answer taken>
- amended <date> U2: <old case line> → <new case line>   (frozen-test correction, EXECUTE)
```

## Rules

- The plan must be executable by someone who never read this conversation.
- **No parallel lot that shares a file.** When in doubt, sequential — a merge
  conflict inside a feature costs more than the wait.
- A worktree isolates a **track** (this whole plan), never a lot. Declaring one
  is `/loop:orchestrate`'s Phase 0.5 call; the plan only records it.
- No manual SQL: any migration goes through `/database:migration`.
- Copy the acceptance criteria **verbatim**; do not rephrase them softer.
- Impeccable applies only on a UI feature: note in the plan that EXECUTE fixes
  the screen using the Impeccable findings from review stage 0. Nothing is added
  for a feature with no UI.
- The test plan's **test-first** block is the deliverable the user actually
  validates. Write its cases as `it()` sentences, ordered business-value first —
  not as a list of filenames. It is the spec the implementation is generated
  against (`.claude/rules/05-testing.md`).

## Task: $ARGUMENTS
