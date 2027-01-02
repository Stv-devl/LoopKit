# Loop branch: `auto` mode, blocked stop included

Sent here by `.claude/commands/loop/orchestrate.md`, `.claude/commands/loop/plan.md`,
`.claude/commands/loop/review.md` and `.claude/commands/loop/ship.md`. Two `auto` rules live elsewhere:
the frozen cases (`.claude/guides/loop/frozen-cases.md`) and the exit 2 of
`kit-pr-assets.py ui` (`/loop:review`, PR screenshots).

## Every gate after the contract

| Gate after the contract | `moi` | `auto` |
| --- | --- | --- |
| Interface: pick a mock-up (UI only) | the user picks | the front-runner (economy, 2 alternatives) or the `designer` judge (`critical`); reasons in `design.md`; no canvas render |
| Contract question at the first gate (B3) | asked | already taken at the `Contract gate` |
| Plan-critic `interpretation` findings | the user | the `arbiter` |
| Open questions + test plan | the user | the `arbiter` |
| Frozen-test correction (plan or EXECUTE) | the user | the `arbiter` (`unfreeze` / `refuse`) |
| Commit, push, PR | the agent | the agent |
| Merge of the PR | the user | the user |

In `auto`, every gate after the contract goes to **one fresh `arbiter` per decision**,
never resumed, never the agent that asked; its verdict block is ledgered in the record
by a hook (`SubagentStop`), so the PR's `Decided without you` comes from the record.
The main thread and its agents **never issue a command that asks** (destructive git,
`gh pr merge`, a second push, a secret read, a whole-folder formatter); the kit's
guarded asks are denied in `auto` with a reason opening `auto mode — blocked stop:`.
The shell asks the hook keeps are blocked stops in `auto` (nobody answers them): never issue them either:
a snapshot update (`vitest -u`), a recursive delete (`rm -r`), a secret read, a command
the guard cannot parse or a failed guard, a whole-folder formatter, a TypeScript source
written from the shell, a deleted Vitest cache, an option off the safe list, a kit script
run from a nested folder, a write through a temporary-folder or fd path, a write outside the
project, a tool option aimed at a folder or file, and a codegen target.

**A contract contradicted mid-run:** never rewrite the contract. Continue on it as
written when something coherent can be built, and put the contradiction first in the PR
(`Contract contradiction`); when nothing coherent can be built → blocked stop.

**Blocked stop** (`auto` only). Its causes: a remaining ask (a deny opening
`auto mode — blocked stop:`), plan-critic `BLOCKED`, an attempts cap,
a red gate after the fix budget, an undecidable case,
a correction that changes an acceptance criterion's meaning (the `arbiter` answers `blocked`). It ends the run: handoff `blocked: <cause>`,
board line `BLOCKED` (main tree), local commits kept, **no push, no PR**, the record kept
and marked: the agent runs `python3 .claude/hooks/loop-record.py --block` (auto stays, the
record's own push and PR allow turns off) and never runs `loop-record.py --clear` to get past a
blocked stop (every later gate would become an ask nobody is there to answer). The run ends with
the turn, and the run that blocked never asks `Release` itself: the next `./workflow.sh` opens the
session that asks it. `./workflow.sh` never resumes a blocked record in `auto`:
only the user lifts it: only the user's `Release` yes or own `loop-record.py --release` does, keeping the verdicts and the guarded ledger for the
PR, and the pass resumes in `moi`. `--clear` deletes the record and its ledger: it ends a pass, never lifts a stop.
A V8 deny that says `released by your contract go` is not a blocked stop: the user's `Kit release` go
lifted it once, so `retry the same write` (it asks the user one click, as in `moi`). After it,
`loop-record.py --mode` prints `moi`, and every later gate is the user's. Never relay the shell guard's
`--release` deny text and never tell the user to type a command.

## Contract gate

**End of Phase 1 in `auto`: the one stop after the framing.** First print the full text
in the message, before the call: the spec's `## Pour toi` verbatim, then research's `majeur` gaps
(`## Écarts avec la vue`, one line each, or `Écarts majeurs : aucun`), then the spec's Objective,
Scope IN/OUT and Acceptance criteria verbatim under `Contract (validated by this go)` (full/BMAD: the
reviewed stories) and research's `Traps`, one line each. Then ask one
`AskUserQuestion`, header `Contract gate`, never pre-filled, whose text opens with
exactly these two lines (the record hook parses them; they stay first and adjacent):

```
Contract go — docs/work/<slug>/research.md
Validation: auto
```

The question holds only, after them and a blank line, a short view: the objective in 300 characters at most, the
touched areas in 300 at most, the `majeur` gaps in 500 at most (past it, `+ <n> autres`), the paths of the spec and of
`research.md`; last, unless `.claude/.token-context` says `supervised: yes`, the line
`Purge automatique : lance ./workflow.sh`. A question never passes 1,800 characters: the tool cuts it near 2,000, and
the user would approve a text they cannot read. Answers: `as written` (→ `kit-attempts.py pass` on `contract`;
the hook writes the auto record) or free text to amend (the "Contract amendment" rules
of `/loop:orchestrate` Phase 3). Right after `as written`, on the base branch run `git switch -c feat/<slug> <base>`
alone in its own Bash call (no `cd`, no `&&`, nothing before or after it: any other shape
prompts, auto mode included; `kit-attempts.py pass` and the record check are separate calls)
(the start point named: the record reads its base from it) before Phase 2 (main tree; a worktree pass already stands on it): auto mode holds only
on the record's own branch, never on its base. Then check the record: without `barrier: true` (`.claude/.loop-record.json`,
read-only) auto mode does not start — blocked stop before Phase 2.

**A second question when the run will need a V8 `denied` path.** When research names a path of the V8 `denied`
class (`cwk_auto_class`: every `CWK_AUTO_DENIED` path and, in the LoopKit repo, all kit code; in an installed project installed kit code does not trigger the question, it is never released), or the spec
or research names a permission widening, the same `AskUserQuestion` carries a second question, header `Kit release`,
options `go` / `no`, never pre-filled. Its text opens with exactly `Kit release — docs/work/<slug>/research.md`, then
each widening the spec or research names, one exact entry per line, then one line saying the go lifts the first V8
stop once and the pass then continues in `moi`, each later kit write asking one click. Only the user's `go` counts.

**A large context, not supervised.** This gate is the user's last stop before `auto`. When `.claude/.token-context` says
`restart: yes` and `supervised: no`, the same call carries one more question, header `Contexte`, options
`continuer` and `/clear puis go`; drop it when the call already holds four questions, and never add it on
an unknown size, below the threshold or when supervised. The answer counts only with `as written`; an amendment ignores it.
On `/clear puis go`, in this order: the branch, `kit-attempts.py pass`, the record check (each as above), then
the handoff on the next phase (`phase: interface`, or `plan` when the interface is skipped), then end the turn with
those two words to type. A fresh session resumes the pass in `auto` and asks no passed gate again.
`go` finds the pass by its board line. Without an `IN LOOP` board line, or in a worktree, give the full
`/loop:orchestrate <handoff>` command in its place. A missing `barrier: true` stays a blocked stop, whatever the answer.

## Plan gate

`/loop:plan` step 7. **In `auto`**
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
rewrite of a test-after file (`.claude/guides/loop/frozen-cases.md`, "Declared rewrites") goes to one fresh `arbiter` per declared rewrite, its
verdict `kind: declared-rewrite` (`accept` or `refuse`; it never unfreezes anything).

In `auto`, a widening
is never the arbiter's: one listed in the Contract gate's `Kit release` text is covered by that go;
one not listed there asks the user once in moi after a `Kit release` go, and is a blocked stop without one.

## Review

`/loop:review` stage 3, step 5. In `auto`
(`python3 .claude/hooks/loop-record.py --mode`, alone in its own Bash call, prints `auto`; `blocked` → stop, `/loop:orchestrate`
Phase 0 step 2) the fix batch runs
without asking; any choice the route leaves to the user (record the failure or fix, a fix's
design, fix now or follow-up) goes to one fresh `arbiter`; two consecutive rounds each
bringing a new confirmed fix-introduced Major in the same mechanism → blocked stop.

## Ship

`/loop:ship` `4bis-PR`. In `auto`, a red gate after its fix budget, or any other blocked-stop cause
("Every gate after the contract", above), ends here: a blocked stop pushes nothing and
opens no PR; the commits stay local and the record is kept, marked by `python3 .claude/hooks/loop-record.py --block` ("Blocked stop", above). The record allow does not hold on a blocked record; the user lifts it, by the `Release` yes or by the user's own `python3 .claude/hooks/loop-record.py --release` (the pass resumes in `moi`); `--clear` deletes the record and its ledger.
