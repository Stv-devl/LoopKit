# Spec: arbiter starts without the project instruction block
Token profile: economy
Validation: moi

Source: lever C2 of `docs/measurements/token-context-audit-2026-12-21.md`, trial on `arbiter` only (user's choice, 2026-12-28).

## Objective
Each `arbiter` launch stops loading `CLAUDE.md`, the rules and `MEMORY.md`, and still decides by the same rules.

## Known facts (measured 2026-12-28, Claude Code 2.1.358)
Two throwaway agents with the same prompt, launched in this repo through `--agents`, on Haiku:
- without the option: first turn 12,233 cache-write tokens; the agent quotes `CLAUDE.md`, `05-testing.md` and `MEMORY.md`;
- with `omitClaudeMd: true`: 2,449 tokens; none of the three is present, the git status snapshot still is.

The official sub-agents page requires Claude Code 2.1.271 or later. It names only the CLAUDE.md files as removed; the removal of rules and `MEMORY.md` is our measurement, not a documented promise.

## Scope
- IN  : `omitClaudeMd: true` in `.claude/agents/arbiter.md`; the bans and rules `arbiter` depends on, carried into its prompt in as few lines as possible; suite checks that hold both; the kit docs that describe what an agent loads, where they become wrong; the C2 line of the audit.
- OUT : the six other agents of C2 (`verifier`, `github`, `plan-critic`, `e2e-tester`, `story-critic`, `story-writer`); any change to what `arbiter` may decide, to its verdict blocks or to the hooks that read them; its model or effort; levers L0, L2 to L6, C4 and C5; reinstalling the kit in the three projects (after the merge, on the user's go).

## Data model
none

## Custom backend
NONE — kit text and suites only.

## Front surface
none

## Acceptance criteria
- [ ] 1. An `arbiter` launched from this repo starts without `CLAUDE.md`, without any `.claude/rules/` file and without `MEMORY.md`; its first-turn context is measured before and after with the same method, and both figures are reported.
- [ ] 2. A table in the plan lists every obligation of `CLAUDE.md` and the loaded rules that can affect an `arbiter` decision or tool call, each with its destination: already in its prompt, added to its prompt, read on demand (path named in the prompt), enforced by a hook (path), or not applicable (reason).
- [ ] 3. The prompt states by itself: the secret files it never reads, no file written from the shell, and the testing rules it judges a frozen case or a test plan by.
- [ ] 4. The prompt does not assume that a rule is already loaded; where it needs a project value (coverage, layers, the project's overlay), it names the file to read.
- [ ] 5. The verdict blocks are unchanged, and the hooks that ledger them still accept them.
- [ ] 6. A kit suite fails if the option is removed from `arbiter`, or if one of the carried bans leaves its prompt.
- [ ] 7. On a Claude Code older than 2.1.271, the behaviour is stated: what happens to the unknown field, or that it could not be checked.
- [ ] 8. All kit suites and kit-lint are green.

## Business logic to cover
- The option present on `arbiter`, and absent from the agents that write or review code.
- Each carried ban present in the prompt.
- The existing `arbiter` contract checks still pass.

## Open questions for research
- Which rules has `arbiter` relied on in past verdicts, beyond its own prompt?
- Do installed projects reach `arbiter` with local rules only through `CLAUDE.md` or the overlays, and does its prompt lead it to them?
- Does any hook, script or doctor check parse agent frontmatter in a way the new field breaks?

## After the merge
The trial is judged on the first real `auto` passes: refused or malformed verdicts, and verdicts the user would have reversed. The six other agents wait for that.
