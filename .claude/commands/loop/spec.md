---
description: Spec-first — interview then write a feature's contract in docs/specs/<x>.md
argument-hint: [feature description]
---

# /loop:spec — write the contract before coding

Produce a **spec on disk** that will serve as the single source of truth for
`/loop:orchestrate` and the subagents (they don't have access to this conversation).

## Process

1. **Frame — `AskUserQuestion`, 3-4 questions max.** Only ask questions whose
   answer changes the implementation: in/out scope, data model, edge function
   need, front surface, acceptance criteria. Propose reasonable defaults, don't
   overwhelm.

   **The validation mode is one of those questions, in the same call:**
   `Validation : moi | auto` — `moi` (you validate each gate) or `auto` (you validate
   the contract after research, then agents take every gate until the PR; you merge).
   Write the answer as `Validation: <mode>` in the spec header. That line only opens the
   `Contract gate` at the end of research; the mode itself lives in the hook-written
   record (`/loop:orchestrate`, "Validation mode").

   **The token profile is inferred, then printed, not asked** — unless the spec
   touches payment, authorization, a destructive data change, or
   loosens a kit guard / widens what runs without a prompt. On one of those, ask it alone in its
   own `AskUserQuestion` call, two answers spelled out: does it need `critical`?
   Otherwise print `Token profile: economy` in the summary the user validates.
   `11-token-budget.md` holds the only copy of the `critical` list (the user asking
   outright is the fourth trigger), and `/loop:ship` reads the profile off this
   file to arm one `security-auditor` on the surfaces the diff touches (none if none) before the commit. This interview is
   the only moment the fact is known — nothing downstream can re-derive it, so a
   trigger is never answered by a default.
2. **Read `docs/product/brief.md` if it exists**, before anything else — the
   product frame `/loop:product` wrote: `Current surface` says what already exists,
   `Out of product` is the boundary this spec may not cross, and `Product
   invariants` are rules it may not contradict. It is cheaper than re-deriving any
   of it. Then **investigate read-only if useful** (read existing code, don't
   write) — only what the brief does not already answer.

   **On `Validation: auto`, the user's view.** In `auto` the Contract gate is the
   user's last stop before the PR and the plan does not exist yet, so the spec
   carries `## Pour toi (lecture 3 min)`, written on `Validation: auto` only (in `moi`
   the plan carries it, `/loop:plan` step 4). Coarse on purpose: areas (feature folders), tables/columns, routes,
   dependencies, destructive migration — not every file. Each line ends `vérifié` (you read the file: give the path) or
   `hypothèse` (deduced). A bounded read-only look at the touched code backs the
   `vérifié` lines: the one read this command does beyond the brief, never a
   research pass — `/loop:research` then lists each refuted `hypothèse` under
   `## Écarts avec la vue`, and the Contract gate shows the `majeur` ones.

   **Both sections are checked here, and here is where the checking stops.** The
   full pipeline hands them to `story-critic`, which is adversarial and reads the
   slice with fresh eyes; this path has you, writing the contract and checking it
   at the same time. Downstream, `/loop:review`'s `correctness` replays the
   **invariants** against the diff — and nothing, anywhere, replays `Out of
   product`. So do it explicitly rather than by feel: quote the excluded line or
   the invariant you are about to cross, and **stop to ask** — move the boundary in
   the brief, or narrow the feature. Deciding it yourself, inside the contract, is
   the one product decision this command is not allowed to take. And you do not
   edit the brief to record the answer: those two sections have one writer,
   `/loop:product`, where the user chooses them outright — "move the boundary" means a
   `/loop:product` refresh first, then this spec.
3. **Write** `docs/specs/<slug>.md` with the template below (slug in kebab-case).
4. **Register it** in `docs/product/backlog.md` as a `READY` line (light pipeline).
   That board is the FEATURE READY gate `/loop:orchestrate` checks. If the file doesn't
   exist, skip this in one line — don't create a board for a single spec.

   **Look for the line before you write one.** `/loop:product` opens a `DRAFT` line the
   day a feature is named; yours is the contract it was waiting for, so you *move*
   that line to `READY` and fill its `Entry artifact` with the spec path. The key
   is the `Feature / story` cell, never the artifact — that cell is `—` on a
   `DRAFT` line by construction. Appending a second line leaves the `DRAFT` orphan
   on the board forever and the gate keeps refusing a spec that exists. Columns,
   states and transitions: `/loop:product`, "The board's state machine" — the only copy.

   **The line does not move rank, only state.** The row order is the priority and
   `/loop:ship` takes the topmost `READY`; a line you re-rank while framing it promotes
   the feature you happen to be holding. Genuinely new — nothing on the board names
   it — goes at the **end** of the table, `READY`. Reordering is `/loop:product`'s, and
   the user's.
5. **Don't implement — chain into the loop.** Once the spec is written and
   registered, run `/loop:orchestrate docs/specs/<slug>.md` in this session,
   without asking (research → interface → plan → execute → review → ship), and say
   so in one line:
   `Spec written. Running the loop: you will validate the contract with research in hand at the first gate.`
   The contract is asked there, as its
   own question, by `/loop:interface` or `/loop:plan`; nothing proceeds on silence in `moi`.
   In `auto` the line is
   `Spec written. Running the loop in auto: you validate the contract after research, then agents take every gate until the PR.`

   Two exceptions, where you propose the command instead of running it: the user
   asked to stop after the spec; `.claude/.token-warning` exists (context ≥ 90%) —
   then propose `./workflow.sh "/loop:orchestrate docs/specs/<slug>.md"`, never a
   bare fresh session or `/clear` then `go`, which take the topmost `READY` line,
   not necessarily this one. Everything else is `/loop:orchestrate`'s: its FEATURE
   READY check and its Phase 0.5 hand-over stop as they always did.

> This is the **light entry** into the shared loop. Don't do the research here:
> `/loop:research` does it in parallel, with the live DB and blast-radius probes this
> interview can't run. Frame the contract, then hand it to the loop. The `auto`
> view's bounded look (step 2) is the one read this command does, and research
> checks it rather than trusting it.

> **Why this path has no adversarial gate, and that is a decision.** The full
> pipeline puts `/stories:review` — two stages, adversarial critics — between the
> slice and the architecture. Here there is one small feature and no slice to get
> wrong, so the equivalent spend would buy a critic re-reading a contract the user
> just dictated. What replaces it is downstream and human: the user validates the
> contract at the first gate of the pass, with research in hand (`/loop:interface`
> when there is a screen, else `/loop:plan`); `/loop:interface` gates the screen and
> `/loop:plan` gates the test plan — and it is the **test plan**, not this file, that
> the frozen tests are written from. What nothing catches on this path is the
> **product** half: a spec contradicting a `Product invariant` is caught later, by
> the reviewer's `correctness` dimension, against code already written — and a
> spec crossing `Out of product` is caught by nobody at all. Step 2 is that check,
> and it is the reason it is written as a stop-and-ask rather than a reading.

## Template `docs/specs/<slug>.md`

```markdown
# Spec: <title>
Token profile: <economy | standard | critical>
Validation: <moi | auto>

## Pour toi (lecture 3 min)
<`auto` only — omit the whole section in `moi`. Each line ends `vérifié (<path>)` or `hypothèse`.>
Taille : petite | moyenne | grosse · Migration destructive : oui | non | aucune migration

### Objectif
<2 phrases, langage métier>

### Ce que ça touche
~~~
<repo>/
└── <zone (dossier de feature)>/   (+) | (~) | (-) <ce qui change> — vérifié (<path>) | hypothèse
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
| Table | Colonne | Statut | Vérifié ? |
| --- | --- | --- | --- |
| <table> | <PK, FK, colonne changée ou lue> | + ajout · ~ modif (avant : …) · - suppression · lu | vérifié (<path>) · hypothèse |
<une ligne : ce qui arrive aux données existantes — or « Aucune modification, tables lues : … »>

### Pourquoi chaque ajout
- <table, colonne, route ou dépendance nouvelle> : <le critère d'acceptation qui l'exige>
- Alternative écartée : <l'option plus lourde, et pourquoi> <only when one was tempting>

### Comment tu testes
1. <action dans l'appli> → <résultat attendu>

## Objective
<one sentence: the expected result>

## Scope
- IN  : <what is done>
- OUT : <what is explicitly deferred>

## Data model
<tables/columns/RLS/triggers involved, or "none">

## Custom backend
<backend handlers/endpoints needed, or "NONE — <why>">

## Front surface
<features/<x> : services, hooks, store, forms, pages, routes, guards>
Motion: gsap - <reason>   (optional line; absent means CSS or Motion only)

## Acceptance criteria
- [ ] <observable, testable>
- [ ] ...

## Business logic to cover
<the behaviours that must end up tested — services/repository, mapper, utils,
hooks. Behaviours in plain words, not files and not cases. UI optional.>
```

> **This is not the test plan.** The test plan is written by `/loop:plan`, from real
> research, and it is the one the user validates at the gate, the `test-writer`
> reads, and `/loop:review` compares the frozen files against
> (`.claude/rules/05-testing.md`). A second list of cases here would sit in a file
> nobody re-reads and drift from the only one that binds. Name the behaviours,
> stop there.

## Rules

- Acceptance criteria must be **observable and testable** (this is the final gate).
- The `Token profile` line is not decoration: `/loop:orchestrate` Phase 0 inherits it
  instead of defaulting to `economy`, and `/loop:ship` step 1bis arms its security
  audit on it. Write it even when the answer is `economy`.
- Explicitly mark what is OUT (avoids agents' scope creep).
- Animation: GSAP is on demand. Ask for it only with the `Motion:` line under
  `Front surface`; without it, CSS or Motion (`.claude/skills/patterns/motion.md`).
  A feature that animates copies the criteria block from that pattern.
- Respect the repo conventions (`.claude/rules/`, `.claude/skills/templates/feature.md`).

## Task: $ARGUMENTS
