# Research: plan-control-view   (entry: docs/specs/plan-control-view.md)
Token profile: economy

Re-run 2026-11-28 after the contract amendment (`/loop:small` mini-view added). The
first map (one explorer, at 70b42c7) still holds; the small lane was probed inline.

## Pattern to follow
- Linked-not-copied artifact in the PR: github.md:94 links the test plan by path;
  `Pour toi : <path>` follows the same rule.
- Auto-only spec behaviour keyed on the `Validation:` answer: spec.md:18-22 (mode
  asked in step 1, known before the template is written, spec.md:109-138).
- New prompt assertions: test-workflow-contracts.sh PK blocks (`pk`/`has`/`in_order`
  helpers L1412-1417, `section` L328), last id PK70 (L1900-1902), block closed by its
  PK_FAIL check L1912, final echo L1914. Next id: PK71. Small command variable:
  `SMALL_CMD` L1410 (also `SMALL` L11).

## Wiring points
- spec.md: step 1 `Validation : moi | auto` L19 (asserted AMC7, test L1563 — keep);
  step 2 read-only look L39-40; "Don't do the research here" L89; template L109-138.
- research.md: template L175-206 (Pattern … Traps L199, Open questions L202);
  "Map only" L212; "Read the entry artifact (scope only)" L45.
- orchestrate.md: auto decider table L48-56; Contract gate L280-299, parsed lines
  L284-287, contract print L289-292; Contract amendment L323-331 (no `Pour toi` row).
- plan.md: step 7 L149-257 — auto branch L149-162 (arbiter takes the gate, inputs
  L151-155), moi `Plan gate` L164-176, light contract L201-212; skeleton fence L264,
  `# Plan:` L265, `Token profile` L266, `Base:` L267, `## Skips` L269, `## Files` L298.
- plan-critic.md: inputs L8-14 (entry, plan, cited design; not research.md);
  blocking classes a-d L51-58; vigilance capped at Minor L70-72.
- arbiter.md: one decision per launch L10; decision table L22-30 (interpretation
  inputs L27); never-decide L59-63; verdict blocks L65-104 (`kind: decision` L99-103).
- ship.md: pr-body written 4bis-PR step 2 L200-209; github.md template L60-92,
  "in this order, and nothing else" L65, `Where to look` L74.
- small.md: step 5 single `AskUserQuestion` (go / edit / route) L14; the spec is
  drafted in session (step 4, L13), written to disk at step 7b (L16); template
  L31-64 (`# Small:`, `Pipeline:`, `Token profile:`, `Base:` L34-37, then
  `## Objective` L39 … `## Verify` L62); rules L66-73.

## Reusable
- loop-record.py reads only lines 0-1 of the Contract gate (L35-36, L372-377);
  test-hooks.sh:6414 already feeds trailing text → the view can be printed below.
- Contract amendment machinery (orchestrate.md L323-331) — extend, do not duplicate.
- kit-gate-route.py:324-342: a Minor `vigilance` finding routes to `vigilance`
  (no rewrite, no attempt) — the path for out-of-view additions; a `demonstrated`
  class (a)-(d) finding never reaches the arbiter (rewrite, rewrite, blocked).
- loop-record.py:476-477 ledgers only `frozen-case`, `declared-rewrite` and
  `decision` verdict kinds.

## Blast radius
- Prompt files only: commands/loop/{spec,research,orchestrate,plan,ship,small}.md,
  agents/{plan-critic,arbiter,github}.md, hooks/test-workflow-contracts.sh.
- No other copies (addons/, templates/overlays hold slots only).
- Small scripts read the small spec by exact heading and ignore the rest:
  `small_section` (small-lib.sh:33-36) prints one `## <heading>` body up to the next
  `## `; `small_spec_files` reads `## Files` `- ` lines only (L39-41);
  small-dispatch-check.sh:91 reads `## Files`; small-plan.sh `sections`/`body`
  (L73-110) key by heading (`Contracts`, `Test cases`, `Vigilance`, `Done when`),
  `body` matching `heading` or `heading + " "` — `Pour toi (lecture 3 min)` collides
  with none. `Base:` read by `sed -n 's/^Base: //p' | head -n1` (small-lib.sh:44).
- test-small-lane.sh builds its own spec fixtures (L143) and asserts no template
  section list; test-workflow-contracts.sh reads small.md's `## Status` → `## Template`
  section only (L1503).
- No parser reads plan/spec headings in order. Position-sensitive: `Base:` first
  match anywhere (kit-gate-route.py:42,147; small-lib.sh:44) — no view line starts
  `Base:`; `Plan go —` must be the question's first line (loop-record.py:341);
  `parse_rows` reads the block after `Frozen cases to amend:` until a blank line
  (L184-204).
- PR body order assertions PK32 (test L1443), AMC10 (L1567): a new key outside
  their list does not break them; the guarded block is byte-checked (github.md L83)
  → the line stays outside it.
- test L63 asserts 13 command files: no new command allowed (none planned).
- No line budget on commands/agents (test + kit-doctor: nothing found).

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- The moi Plan gate text still opens with `Plan go —`; nothing between it and the
  `Frozen cases to amend:` rows block.
- The Contract gate's two parsed lines stay byte-identical and adjacent
  (`Contract go — …`, `Validation: auto`); the view goes below them.
- The plan's view tree must equal `## Files` paths: write the view after `## Files`
  is settled, even though it is printed first. Same for the small view and the
  small spec's `## Files`.
- No line in any view starts with `Base:`.
- An out-of-view addition must reach the arbiter: a `demonstrated` class (a)-(d)
  finding never does; a Minor `vigilance` line does, through step 7.
- The arbiter's verdict for it must be a ledgered kind (`decision`), one launch per
  decision.
- spec.md L89 "Don't do the research here" contradicts the auto view's bounded look
  unless carved out explicitly.
- `Pour toi : <path>` stays outside the guarded block, does not reorder the
  asserted PR keys, and carries a real path.
- The small mini-view stays outside `## Files` (no `- ` line leaks into the path
  list) and adds no `Tables`/`Pourquoi` part.
- moi: no view in the spec; auto: no view in the plan (spec OUT).

## Open questions
1. Which plan-critic slot handles an auto addition absent from the validated view?
   Proposed: `kind: vigilance`, Minor, claim opening `Hors vue :` (never a class
   (a)-(d) finding); plan step 7 auto hands each such line to one fresh arbiter,
   `kind: decision`, `accept` / `refuse`.
2. Where does the moi Plan gate show the view, given `Plan go —` must open the
   question? Proposed: in the question text after the parsed block and a blank line,
   before the contract and the test plan.
3. Which Contract amendment re-entry for an edit to `## Pour toi`? Proposed: Phase 1
   (research re-derives the gaps), like `Scope`.
4. PR body line cap: none in the kit (the 8-line cap is the user's memory only).
   Proposed: one line `**Pour toi**: <path>` right after `**Where to look**`.
5. Where does the small mini-view sit in the small spec, and how does step 5 show
   it? Proposed: right after the header lines (`Base:`), before `## Objective`;
   step 5's question prints it first, above the rest of the draft.
