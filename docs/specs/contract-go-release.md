# Spec: the contract go lifts a V8 stop, and a permission widening is asked once
Token profile: critical
Validation: moi

## Objective
Two frictions from the pr-human-body pass (docs/work/pr-human-body/follow-ups.md K1 and K2) stop handing the user something to type:
- K1: an `auto` pass whose contract go covered kit code no longer ends in a blocked stop on its first kit write.
- K2: a planned allow-entry widening is asked once, as a yes/no, and is never handed back as a command.

## Scope
- IN, K1 (go stands for the release):
  - At the auto `Contract gate`, when the spec or research names kit paths, the gate text says the go also lifts the V8 stop. Kit paths are `.claude/hooks/*`, `.claude/scripts/*`, `addons/*/hooks/*`, the kit suites, and every path V8 denies in auto.
  - The record hook parses that line in the user's answer and stores the pre-authorisation in the record.
  - On the first V8 deny, the record turns into a released `moi` record, exactly as `--release` would: the ledger is kept and `released_at` is set. The deny text tells the agent to retry the same write, and the pass continues in `moi`.
- IN, K1 (blocked stops left after this pass): a blocked stop without that pre-authorisation still ends the run. Its message asks one yes/no in a fresh session, never a command to type, and `--release` stays as it is.
- IN, K2 (plan gate):
  - `plan.md` carries a `Permission widening:` block, one exact allow entry per line, or `none`.
  - The `moi` test-plan gate prints it and asks it as its own question in the same `AskUserQuestion`, with `go` / `refuse`.
  - In `auto`, a widening is the user's and never the arbiter's: it is listed in the Contract gate text, and the go covers it only if it is listed there.
  - The answer is recorded in `## Gate`.
- IN, K2 (EXECUTE):
  - The agent writes the entry, citing the recorded go.
  - If Claude Code's classifier still refuses the edit, the agent asks one yes/no and retries the edit on a yes. It never hands back a shell command.
  - The PR names every widening under `Where to look`.
- IN: the hook fixtures and contract checks that pin all of the above, with the docs updated (README, Claude_Workflows).
- OUT:
  - Any other blocked-stop cause: attempts cap, plan-critic BLOCKED, a remaining ask, a red gate.
  - K3 (the shell guard and quoted text) and K4 (kit-cwd).
  - A widening that was not planned. The classifier itself.

## Data model
none

## Custom backend
NONE — kit tooling (hooks, prompts, suites)

## Front surface
none

## Acceptance criteria
- [ ] With an auto record whose contract go carried the kit-code line, a V8-denied Write produces two results:
  - the deny text says the stop is lifted by the contract go;
  - `loop-record.py --mode` then prints `moi`, the record holds `released_at`, and the ledger is unchanged.
- [ ] The same V8 deny with an auto record without that line leaves the record blocked-eligible exactly as today. Its deny text asks one yes/no and names no command to type.
- [ ] The pre-authorisation is written only from the user's answer to a main-thread `Contract gate`, never from a pre-filled answer, a subagent or a Bash call. A forged record key alone is not enough (the hook checks it the way it checks the contract go).
- [ ] The release is single-use and V8-only: any other blocked-stop cause on the same record behaves as today.
- [ ] `plan.md`'s template and `/loop:plan` step 7 carry `Permission widening:`. The moi gate asks it as its own question, and contract checks pin the wording and its place.
- [ ] orchestrate (EXECUTE) and the github PR template say that a refused widening is asked as a yes/no and never handed back as a command, and that the PR names it. Contract checks pin both.
- [ ] Kit gates are green: kit-lint, test-hooks, workflow contracts, test-install, kit-doctor, rules floor.

## Business logic to cover
- Parsing of the Contract gate line that pre-authorises the release, and storing it in the record.
- The V8 deny path:
  - pre-authorised: released moi record, ledger kept, single use;
  - not pre-authorised: unchanged.
- Refusal of a pre-authorisation that does not come from the user's answer.
- The `--mode` output after an automatic release.
- Prompt contracts for the plan gate's widening question and the EXECUTE / PR rules.
