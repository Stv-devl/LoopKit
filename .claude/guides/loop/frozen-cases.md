# Loop branch: an existing test case must change

Sent here by `.claude/commands/loop/orchestrate.md` (Phase 4) and
`.claude/commands/loop/plan.md` (step 7).

## A frozen case must change

A correction that no gate row covers is
the one step of EXECUTE that waits for the user:
the `.tdd-unfrozen` write asks the user (a guarded path), and a headless run cannot answer. The agent that hits the
freeze stops and reports; you **queue** it in `docs/work/<slug>/unfreeze-queue.md`
(case id, old and new case line, reason, hunk) and keep working on what does not
depend on it; the main thread stops once for the whole batch: print the queue,
then write `.claude/.tdd-unfrozen` citing the ids (`<path>  # U2: <reason>`,
several as `# U2, U5: …`) once the user approves the prompt — all the entries a gate needs go in one Edit,
and the chat never asks again what the hook's ask asks — make the edit yourself —
never through `implementer` or `test-writer`, whose contracts forbid rewriting a
frozen case — then rewrite each plan line with the same id and append
`amended <date> U2: <old> → <new>` to `## Gate` (create it if absent). The amended
cases are listed in the PR body (`Frozen cases`, `/loop:ship`). (Small: no correction, the ticket ejects.)
In `auto` (check it fresh with `python3 .claude/hooks/loop-record.py --mode`, alone in its own Bash call; `moi` → the user's queue gate above) nobody answers the prompt: each queued case carries its fenced `diff` hunk
against the current test file, and you launch one fresh `arbiter` per queued case id
with it; then one `.tdd-unfrozen` Edit for the `unfreeze` verdicts only (the hook lets
in a line only on a ledgered `unfreeze` verdict); a `refuse` keeps the case frozen and
the work bends to it; an `amended` line decided by the arbiter says so.

## Declared rewrites

A plan that rewrites existing cases of a test-after file (one the freeze does not cover,
hooks and components) lists each one in the same `Frozen cases to amend:` block, so the PR's
guarded block does not report it as an undeclared rewrite. The id is the first of these forms that applies:
1. a Python file where several `def test_` share the id → the full function name the guarded block
   reports (`test_b3_x`);
2. a title whose id has the letter U, M, R or B → that id, in capitals (`U2`);
3. any other Python test → the full function name (`test_s27_ac5_a`);
4. any other title → the next free `U` id of the plan, which the new title then starts with.

The hash is that of the new title. Known limit: an id with another letter that the guarded block reports
in short form (a TypeScript title `S27 …`) stays listed there, even ledgered.
Such a row writes no `.tdd-unfrozen` line: the file is not frozen.
