# Spec: seven more agents start without the project instruction block
Token profile: economy
Validation: moi

Source: lever C2 of `docs/measurements/token-context-audit-2026-12-21.md`, second part. The trial on `arbiter` is `docs/specs/arbiter-lean-context.md` (PR #74). The user added `reviewer` on 2026-12-29, after the measurement below.

## Objective
`verifier`, `plan-critic`, `github`, `reviewer`, `e2e-tester`, `story-critic` and `story-writer` start without `CLAUDE.md`, the rules and `MEMORY.md`, and still work by the same rules.

## Known facts (measured 2026-12-29 with `kit-measure.py`)
| Agent | LoopKit since 2026-12-15 (33 sessions): launches, share of cost | EcoCrew since 2026-12-01 (51 sessions): launches, share of cost |
| --- | --- | --- |
| `reviewer` | 97, 25 % | 227, 15 % |
| `verifier` | 37, 7 % | 99, 3 % |
| `plan-critic` | 20, 6 % | 76, 5 % |
| `github` | 32, 1 % | 90, 1 % |
| `e2e-tester` | none | 48, 2 % |
| `story-critic` | none | 12, 1 % |
| `story-writer` | none | 13, under 1 % |

- On `arbiter`, the option took the first turn from 15,920 to 7,230 tokens.
- Estimated gain: 2 to 3 % of the total cost, about half of it from `reviewer`. This is a calculation, not a measurement. The audit's "~5 %" is out of date: it counted `arbiter` and rules that were longer then.
- `reviewer` already tells itself to load its own context and only the rule files its checklists name.

## Scope
- IN  : `omitClaudeMd: true` on the seven agents; the bans and rules each one depends on, carried into its prompt in as few lines as possible or named as a file to read; suite checks that hold both; the kit docs that describe what an agent loads, where they become wrong; the C2 line of the audit, its estimate included.
- Order: `verifier`, `plan-critic`, `github`, then `reviewer`, then `e2e-tester`, `story-critic`, `story-writer`. An agent that fails its comparison keeps today's loading, and the others go on.
- OUT : the agents that write code or tests, or that explore and design (`implementer`, `test-writer`, `designer`, `explorer`, `doc-researcher`, `security-auditor`); any change to what an agent decides, to its output format, model or effort; the number of reviewers or their turns (lever L6); levers L0, L2, L4, C4 and C5; the three installed projects, updated later on the user's go.

## Data model
none

## Custom backend
NONE — kit text and suites only.

## Front surface
none

## Acceptance criteria
- [ ] 1. Each of the seven agents, launched from this repo, starts without `CLAUDE.md`, without any `.claude/rules/` file and without `MEMORY.md`. Its first-turn context is measured before and after with the same method, and both figures are reported.
- [ ] 2. A table in the plan lists, for each agent, every obligation of `CLAUDE.md` and the loaded rules that can affect its decisions or tool calls, with its destination: already in its prompt, added to its prompt, read on demand (path named in the prompt), enforced by a hook (path), or not applicable (reason).
- [ ] 3. Each prompt states by itself the secret files the agent never reads and its limits on writing files; `github` also keeps every Git ban it applies today.
- [ ] 4. No prompt assumes that a rule is already loaded. Where an agent needs a project value (coverage, layers, language, the project's overlay), the prompt names the file to read. This holds in an installed project too, FastAPI and Supabase addons included.
- [ ] 5. `reviewer`, `verifier` and `plan-critic` are each run before and after on the same real cases, already judged in past passes. No confirmed Critical or Major found before is missed after. The cases, both results and the number of runs are in the proof.
- [ ] 6. The output blocks of the seven agents are unchanged, and the hooks and scripts that read them still accept them.
- [ ] 7. A kit suite fails if the option is removed from one of the seven, if it appears on an agent that is OUT, or if a carried ban leaves a prompt.
- [ ] 8. The measured saving is reported per agent. An agent whose added text and extra reads cost more than the block removed keeps today's loading, and the report says so.
- [ ] 9. All kit suites and kit-lint are green.

## Business logic to cover
- The option present on the seven agents and on `arbiter`, absent from the others.
- Each carried ban present in each prompt that needs it.
- The existing contract checks of the seven agents still pass.

## Open questions for research
- Why did the arbiter pass keep `reviewer` out, and does a suite case pin that choice?
- Which rules do past findings of `reviewer`, `verifier` and `plan-critic` cite, beyond their prompts and checklists?
- Do the review checklists name a rule file for each rule they judge, addon rules included?
- Do installed projects give these agents local rules only through `CLAUDE.md` or the overlays?
- Which past diffs and plans can still be replayed for criterion 5, and at what cost?

## After the merge
The gain is judged with `kit-measure.py` on the next real passes. The three projects are updated once, at the end of the token work.
