# Plan: restart on a fresh context at phase boundaries   (entry: docs/specs/phase-boundary-restart.md · research: docs/work/phase-boundary-restart/research.md · design: n/a)
Token profile: economy
Base: 40170cfff9f43e63b6bb18c7c326cc83e98b25fb

## Approach
1. The status line writes `.claude/.token-context` on every run: context tokens, whether they reach the threshold, whether the session is supervised, the session id. The loop text reads it; it never triggers anything by itself.
2. At a phase boundary the loop refreshes the handoff with the next `phase:` and `phase_restart: requested`, then ends its turn. It does so only when `.token-context` says `restart: yes` and `supervised: yes`.
3. A new `Stop` hook, `phase-restart.py`, decides. Accepted: it writes `.claude/.token-restart-request` with the handoff, the phase and the number of tasks still running. Refused: it sets `phase_restart: refused` in the handoff and answers `decision: block` with the reason, so the session goes on with the next phase in the same run and is never stranded.
4. The supervisor ends the session when the request says nothing is running. A task that finishes wakes the session, whose next `Stop` rewrites the request with a fresh count. After a bounded wait (900 s) it ends the session anyway and prints it.
5. A saturation (`.restart-ready`) takes the same path: the supervisor waits for a `Stop` request with nothing running, under the same bound.

Probed live on Claude Code 2.1.358 (2026-12-27, `claude -p` with a logging `Stop` hook): `background_tasks` is present, lists a running background shell with `status: running`, and is empty at the `Stop` that follows its end; a variable of the launching process reaches the hook; `context_window` carries only `context_window_size`, so the token count must come from the status line.

## Skips
- INTERFACE : SKIP — no user surface.
- DB, custom backend, front : SKIP — kit tooling only.
- Codex routing : SKIP — bash and Python kit code, its sandbox fails on this machine (bwrap); execution stays on Claude.

## Write chain (sequential)
Kit code is Python and bash: no TypeScript or `app/services` layer, so no TDD marker applies. Each group writes its suite cases first, runs them, sees them fail for the named reason, then writes the code.
1. G1 status line — cases PR1-PR7 → `token-statusline.py` (`.token-context`, profile of the fallback handoff).
2. G2 `Stop` hook — cases PR8-PR21, PR40-PR42, PR48-PR49 → `phase-restart.py`, then its registration in `.claude/settings.json`.
3. G3 supervisor — cases PR22-PR33, PR43-PR46, PR50-PR51 → `workflow.py`.
4. G4 lists and doctor — cases PR34-PR38, PR47 → `.gitignore`, `install.sh`, `kit-doctor.py`.
5. G5 loop text and docs — case PR39 → `orchestrate.md`, `plan.md` and `interface.md` commands, `kit/doctor.md`, handoff template, rule 11, its guide, `docs/Claude_Workflows.md`, `README.md`, `docs/RATIONALE.md`.
6. Live trial (below), then refactor under green suites.

## Parallel lots (inside this track, same tree)
none — fully sequential: G1 to G3 share `test-workflow-contracts.sh`.

## Track isolation
- Worktree: none, single track, branch `feat/phase-boundary-restart` in the main tree.
- Shared foundations touched: none of the application ones; `workflow.py`, `.claude/settings.json` and `install.sh` are kit-wide, so no other kit pass runs beside this one.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/phase-restart.py | Create | `Stop` hook: accepts or refuses a restart request |
| .claude/hooks/token-statusline.py | Edit | writes `.token-context`; fallback handoff keeps the profile |
| workflow.py | Edit | supervised flag, waits for running tasks, phase restart, fallback handoff keeps the profile |
| .claude/settings.json | Edit | registers the `Stop` hook |
| .claude/hooks/test-workflow-contracts.sh | Edit | PR1-PR33, PR39-PR46, PR48-PR51 |
| .claude/hooks/test-kit-doctor.sh | Edit | PR36-PR37 |
| .claude/hooks/test-install.sh | Edit | PR34-PR35, PR47 |
| .claude/hooks/test-kit-track.sh | Edit | PR38 |
| .claude/hooks/kit-doctor.py | Edit | token threshold compared; runtime paths |
| .gitignore | Edit | two runtime files |
| install.sh | Edit | two runtime files, in the fresh and older-install lists; `phase-restart.py` added to the `core` hook filter of `install_settings` |
| .claude/commands/loop/orchestrate.md | Edit | phase-boundary rule, Contract gate warning |
| .claude/commands/loop/plan.md | Edit | the `Contexte` question at the plan gate |
| .claude/commands/loop/interface.md | Edit | the `Contexte` question at the interface gate |
| .claude/commands/kit/doctor.md | Edit | the `token-thresholds` row names the token threshold |
| .claude/commands/handoff/codex.md | Edit | `phase_restart` and `phase_restarted` fields |
| .claude/rules/11-token-budget.md | Edit | threshold and rule |
| .claude/guides/11-token-budget.md | Edit | reason |
| docs/Claude_Workflows.md | Edit | restart description |
| README.md | Edit | restart description |
| docs/RATIONALE.md | Edit | restart description |

Permission widening: none

## Contracts
- `.claude/.token-context`, plain lines: `session: <id>`, `tokens: <int>`, `restart: yes|no`, `supervised: yes|no`. Removed when the payload has no token count or a count of 0. Threshold: `PHASE_RESTART_TOKENS = 200_000` in `token-statusline.py`, the enforced value; the rule states `` `.token-context` at 200000 tokens`` and `/kit:doctor` compares both.
- Supervised means the environment variable `CLAUDE_WORKFLOW_SUPERVISED` is `1`; `workflow.py` sets it for its child.
- Handoff frontmatter: `phase_restart: none | requested | refused`, `phase_restarted: <phase of the last phase restart>`.
- `phase-restart.py` (`Stop`, stdin payload). It does nothing and prints nothing when no `docs/work/*/handoff.md` says `phase_restart: requested` and `.restart-ready` is absent. For a request it checks, in order, and refuses on the first failure: supervised; exactly one requesting handoff; no blocked loop record; `phase:` is `interface`, `plan`, `execute`, `review` or `ship`; `phase:` differs from `phase_restarted:`; the handoff is not older than `research.md`, `design.md` or `plan.md` beside it; `.token-context` exists for the same `session_id` and says `restart: yes`.
- Refusal output: `{"decision": "block", "reason": "phase restart refused: <reason>. Continue with the next phase in this session."}`. The handoff is set to `refused` before the output, so the next `Stop` is silent.
- **Amended in review round 1 (F1-F7), these win over the lines around them:**
  - The request file also holds `"session": "<id>"`. While it exists, a `Stop` from another session does nothing at all: no output, no change to the request file or to a handoff, on both branches and at the withdrawal.
  - A blocked loop record is checked before everything but that session rule, `supervised` included. It never blocks the stop: the request file is removed, each requesting handoff is set to `refused`, nothing is printed.
  - `workflow.py` leaves no `phase_restart: requested` behind: it sets it to `none`, keeping the file's date, before a child starts and on every exit that is not a boundary restart (user exit, usage limit or exhausted retries before the Codex relay, blocked record).
  - Limit kept: before the requester's own first `Stop` writes the file, another session's `Stop` can still refuse the request.
  - **Round 2 (N1-N4):** `/clear` gives the same process a new session id. The `SessionStart` hook on `clear`, `next-feature-on-clear.py`, removes the request file and sets a requesting handoff to `none` (date kept), only when `CLAUDE_WORKFLOW_SUPERVISED` is `1`. `workflow.py` also removes the request file on every exit that is not a boundary restart. A blocked record with `.restart-ready` in a supervised session still writes the saturation request.
  - `restart_arguments` carries every value of the variadic flags and every flag that restricts a session, in both spellings, and no variadic flag stands right before the prompt.
- Withdrawal: every `Stop` that does not write a request removes `.claude/.token-restart-request` when it exists: on a refusal, and when no handoff requests and `.restart-ready` is absent. The supervisor holds no memory of its own beyond the wait: when both the request file and `.restart-ready` are gone, it drops the wait and the pending restart, and a later request starts a new wait. For a phase request it re-reads the handoff before it ends the session: `phase_restart` no longer `requested` drops it too. Once `/exit` is sent the decision is final.
- Worktree limit: a session that entered a worktree (`EnterWorktree`, its shell cwd under `.claude/worktrees/`) never requests a restart and continues in the same turn, because the hook, the markers and the supervisor belong to the main root. A session launched with `./workflow.sh` from the worktree itself is not concerned: its project is that worktree. When the payload's `cwd` is under `<project>/.claude/worktrees/`, the hook treats a request as not supported and refuses it, so a mistaken one in the main root still continues.
- `.claude/.token-restart-request`, JSON: `{"kind": "phase"|"saturation", "handoff": "<path>"|null, "phase": "<phase>"|null, "running": <int>|null, "since": <epoch seconds of the first request of this session>}`. `running` counts `background_tasks` entries whose status is not a known end state (`completed`, `failed`, `killed`, `stopped`); `null` when the key is absent, which means unknown and is never read as zero.
- `workflow.py`: a request with `running: 0` ends the session; `running` above zero or `null`, or a saturation without a request yet, waits until `CLAUDE_WORKFLOW_RESTART_WAIT` seconds (default 900) after it was first seen, then prints the timeout and ends the session. A usage limit or exhausted retries interrupt at once, as today. The request file is removed at every launch.
- Session opened on a blocked record (`open_release_session`): when the user released it during the session (the record is no longer blocked) and a phase request ended it, `workflow.py` enters the normal restart loop and opens the next session on that handoff. Everything else keeps today's behaviour there: still blocked, saturation, usage limit → that one session only, its status returned.
- After a phase restart: `phase_restart: none`, `phase_restarted: <phase>`; `restarts` is untouched. The handoff path is accepted only when it matches `docs/work/<slug>/handoff.md` and the file exists.
- Fallback profile: the first `Token profile: economy|standard|critical` line found in the folder's `plan.md`, `design.md`, `research.md`, then in the file the `(entry: …)` header of one of them names, then in the artifact itself; otherwise `unknown`. The function exists in both scripts, like the artifact choice today: `workflow.py` is a root file with no import from `.claude/`. PR6 and PR32 run the same table on both.
- A resumed handoff that says `Token profile: unknown` follows Phase 0 step 2: the entry's own line decides, and its absence is said.

### Loop text
- Boundaries: Contract gate passed, interface passed, plan gate passed, EXECUTE done, review passed. At each one the handoff names the **next** phase before anything else.
- Supervised (`moi` or `auto`) and `restart: yes`, once no agent is needed any more for the phase: in one edit, rewrite the handoff's state lines and `phase_restart: requested`, then end the turn, nothing after it. Otherwise continue in the same turn, after one printed line: `Pas de redémarrage : <raison>` (below the threshold with the token count, size unknown, no handoff, entered worktree).
- After the Contract gate, the branch switch and the record check come first, then the request.
- Not supervised, `moi`, `restart: yes`: the plan gate and the interface gate carry one more question, header `Contexte`, with `continuer` and `/clear puis go`. On the second, refresh the handoff after the go and end the turn with those two words to type; without an `IN LOOP` board line for the pass, `go` is replaced by the full `/loop:orchestrate <handoff>` command. No question is added where the user is not already asked something.
- Not supervised, `auto`: never request, never stop. The Contract gate text carries one line: `Purge automatique : lance ./workflow.sh`. Supervised: no line.
- `.restart-ready` present: finish the atomic operation, refresh the handoff, end the turn.

## Test plan (gate — validated by the user before EXECUTE)
Shell suites, not frozen files. Expected values are literals written by hand. PR6 and PR32 reproduce B1, PR30 and PR31 reproduce B2, on the current code.

### .claude/hooks/test-workflow-contracts.sh — status line (G1)
- [ ] PR1 a payload of 200000 tokens writes `restart: yes`, its session id and its token count
- [ ] PR2 a payload of 199999 tokens writes `restart: no`
- [ ] PR3 `supervised: yes` when `CLAUDE_WORKFLOW_SUPERVISED=1`, `supervised: no` without it
- [ ] PR4 a payload with no token count, or 0, removes an existing `.token-context`
- [ ] PR5 the count drops below the threshold after a compaction: `restart: no` replaces `restart: yes`
- [ ] PR6 **Reproduction (B1)** at 90%, the fallback handoff of a folder whose `plan.md` says `critical` says `Token profile: critical`; table: profile in plan, in research, in the entry spec only, nowhere (`unknown`)
- [ ] PR7 an existing handoff is never rewritten at 90%

### .claude/hooks/test-workflow-contracts.sh — Stop hook (G2)
- [ ] PR8 a valid request with no running task writes a `phase` request with its handoff, its phase and `running: 0`, and prints nothing
- [ ] PR9 the same request with one running subagent writes `running: 1`; the next `Stop` with an empty list writes `running: 0` and keeps `since`
- [ ] PR10 an absent `background_tasks` writes `running: null`
- [ ] PR11 no request and no `.restart-ready`: no file, no output
- [ ] PR12 not supervised: refused with `block`, handoff set to `refused`, no request file
- [ ] PR13 `restart: no`: refused, the reason names the token count
- [ ] PR14 `.token-context` missing, or from another session: refused as unknown
- [ ] PR15 `phase:` equal to `phase_restarted:`: refused
- [ ] PR16 a handoff older than its folder's artifact is refused as stale; table: `research.md` alone, `design.md`, `plan.md`
- [ ] PR17 `phase: research`, `awaiting-merge` and `shipped`: refused
- [ ] PR18 a blocked loop record: refused
- [ ] PR19 two requesting handoffs: refused, both set to `refused`
- [ ] PR20 after a refusal, the next `Stop` prints nothing
- [ ] PR21 `.restart-ready` present and supervised, no phase request: a `saturation` request is written; malformed stdin exits 0 with no file
- [ ] PR40 a request file with `running: 1` exists and the same boundary is now refused: the file is gone
- [ ] PR41 a request file exists, no handoff requests any more and `.restart-ready` is absent: the file is gone, no output
- [ ] PR42 the payload's `cwd` is under `.claude/worktrees/`: a request is refused, the reason names the worktree
- [ ] PR48 the project itself lives under another repo's `.claude/worktrees/` and the payload's `cwd` is that project: the request is accepted
- [ ] PR49 a task with an unlisted status counts as running, a `completed` one does not
- [ ] PR52 (review 1, F1) the request holds its session; a `Stop` from another session, supervised or not, prints nothing and leaves the request and the handoff byte-identical; the requester's next `Stop` writes `running: 0` and keeps `since`
- [ ] PR53 (review 1, F6) the same on a saturation request, with `.restart-ready` present and at the withdrawal
- [ ] PR62 (review 2, N1/N4) a supervised `SessionStart` `clear`, with no board, removes the request file and sets the requesting handoff to `none`, date kept, and still prints its context
- [ ] PR63 (review 2, N1) an unsupervised `clear`, and a supervised `startup` or `resume`, change neither
- [ ] PR64 (review 2, N1) a board with no `READY` line and an unreadable handoff: the others are cleared and the context is printed
- [ ] PR65 (review 2, N1) after that `clear`, a `Stop` from the new session id prints nothing and leaves no request
- [ ] PR66 (review 2, N3) a blocked record with a requesting handoff and `.restart-ready`, supervised: a `saturation` request, the handoff `refused`, no output

### .claude/hooks/test-workflow-contracts.sh — supervisor (G3)
The existing harness runs with `CLAUDE_WORKFLOW_RESTART_WAIT=0`, so every existing restart case keeps its assertions unchanged. Cases about waiting set their own non-zero wait: PR30 and PR31 clearly longer than the fake task (20 s for a task of about 1 s), PR33, PR43, PR44 and PR50 shorter than the fake session (1 s for a session of about 3 s).
- [ ] PR22 a phase request with `running: 0`: a second session opens on `/loop:orchestrate <that handoff>` with the same model, effort and permission flags; an `auto` `.claude/.loop-record.json` present before the restart is byte-identical when the second session starts
- [ ] PR23 after it, `restarts` is unchanged, `phase_restarted` holds the phase, `phase_restart` is `none`
- [ ] PR24 a phase restart is still accepted when `restarts: 2`
- [ ] PR25 a request naming a path outside `docs/work/<slug>/handoff.md`, or a missing file: no restart, a message on stderr
- [ ] PR26 a malformed request file is ignored and the session goes on
- [ ] PR27 a request left by an earlier session is removed at launch
- [ ] PR28 a blocked record written during the session: no restart, exit 2
- [ ] PR29 a usage limit seen with a request present: no second Claude session
- [ ] PR30 **Reproduction (B2)** `.restart-ready` appears while a task runs: the session is not interrupted before a request with `running: 0`; the fake session logs that its work finished
- [ ] PR31 **Reproduction (B2)** a request with `running: 1` waits, then a request with `running: 0` ends the session
- [ ] PR32 **Reproduction (B1)** the fallback handoff of `workflow.py` follows the same profile table as PR6
- [ ] PR33 with a wait of 1 second, the session is still alive before the bound, then ended after it with the timeout printed; table: a request with `running: 1`, a request with `running: null`, `.restart-ready` with no request; the child sees `CLAUDE_WORKFLOW_SUPERVISED=1`
- [ ] PR43 a request with `running: 1` appears then disappears: the session outlives the bound and ends by itself, with no second session
- [ ] PR44 `.restart-ready` appears then disappears before any `running: 0`: same result
- [ ] PR45 a session opened on a blocked record, released during it, then a phase request with `running: 0`: a second session opens on the handoff
- [ ] PR46 the same session still blocked when the request arrives: one session only; WF-B6 and WF-B7 keep their assertions
- [ ] PR50 a phase request with `running: 1` whose handoff no longer says `requested` at the bound: the session is not ended
- [ ] PR51 a marker that disappears after `/exit` was sent does not cancel the restart: the second session opens
- [ ] PR54 (review 1, F3) a leftover `requested` is `none` when the child starts, its date kept; an unreadable handoff does not stop the supervisor
- [ ] PR55 (review 1, F3) a user exit while a request waits leaves no `requested`, date kept
- [ ] PR56 (review 1, F3) a usage limit: cleared before the Codex relay
- [ ] PR57 (review 1, F3) a blocked record written during the session: exit 2, no `requested`
- [ ] PR58 (review 1, F3) a blocked record with no handoff of its own: refused, no `requested`
- [ ] PR59 (review 1, F4) a restart carries every value of the variadic flags and every restricting flag, in both spellings
- [ ] PR60 (review 1, F5) each variadic flag passed last: its value is not followed directly by the prompt
- [ ] PR61 (review 1, F5) a second restart does not carry or duplicate the previous prompt

### Lists, doctor, text (G4, G5)
- [ ] PR34 (test-install.sh) a fresh install ignores both files, and an older block gets both added once
- [ ] PR35 (test-install.sh) neither file is copied by an install; with `--react-ts`, the installed `settings.json` has one `phase-restart.py` entry under `Stop`, beside `eslint-batch.sh`, after two installs
- [ ] PR47 (test-install.sh) a core install (no `--react-ts`) has exactly one `phase-restart.py` entry under `Stop` after two installs, and no `eslint-batch.sh`
- [ ] PR36 (test-kit-doctor.sh) a token threshold that differs between the rule and the script is a `DIVERGENCE  token-thresholds`
- [ ] PR37 (test-kit-doctor.sh) equal thresholds read `ok`; a rule that no longer states the token threshold is reported, not ignored
- [ ] PR38 (test-kit-track.sh) neither file is copied to a forked track
- [ ] PR39 (test-workflow-contracts.sh) `orchestrate.md` states the request, the end of turn, the two unsupervised behaviours, the worktree limit, the order after the Contract gate, the printed reason and the `Token profile: unknown` rule; `plan.md` and `interface.md` state the `Contexte` question in their gate section

### Live trial (once, after G5)
A scratch project, `./workflow.sh` on a real `claude` in a pseudo-terminal, threshold lowered through the scratch copy of the script. Proves what the fake cannot: an idle session ends cleanly, and the second one opens on the handoff. The result goes to `docs/work/phase-boundary-restart/proof.md`; a failure sends G3 back.

## Vigilance (carried from research)
- `docs/Claude_Workflows.md` must describe what `workflow.py` really does.
- After the contract go, the handoff names the next phase before any restart, never `research`.
- The supervisor does not send `/exit` while a task runs, except after the bound.
- In `auto`, a turn ends at a boundary only through a request; a refused request always continues the session.
- An absent `background_tasks` is unknown, never "nothing running".
- `codex-handoff.sh --auto` and `kit-fullset.py run` in background count as running tasks.
- `.token-context` is checked against the session id, and `restart` goes back to `no` after a compaction.
- `phase_restarted` refuses two restarts in a row on one phase; `restarts` still counts saturations only.
- A blocked record and a usage limit keep priority.
- The profile is read from the artifacts, `unknown` is never written as `economy`.
- `--critical` is dropped at a restart as today, its `--effort high` survives.
- `workflow.py` and the hook resolve the project from different sources; both must agree for a session started at the project root.
- The missing rule for a `fixes-done` review resume stays out: no boundary restart happens inside a review.
- Two sessions in the same tree share the marker files: the session id check must prevent a restart asked by the other one.
- F2: the `Contexte` question is really asked at the interface gate, not only at the plan gate.
- F4: a supervised boundary that does not restart prints its reason, below the threshold and without a handoff included.
- F5: a session resumed on `Token profile: unknown` reads the entry's line and never falls back to `economy` in silence.
- F6: the `/kit:doctor` text describes the token threshold.
- F9: `.restart-ready` can appear just after the last `Stop` of a turn; the idle session then waits for the whole bound.
- F10: writing `phase_restart: requested` refreshes the handoff's own date, so the file dates do not prove that its state lines were rewritten: the loop text must require both in the same edit.
- F11: after the Contract gate, the branch switch and the record check come before the request, else the new session loses `auto`.
- F12: a task status that is neither `running` nor `pending` must not be read as finished unless it is a known end state.
- F13: `/clear` then `go` resumes the pass only through its `IN LOOP` board line; without one the question must give the full command instead.

## Acceptance criteria (carried from the entry artifact)
- [ ] 1. Under `./workflow.sh`, when a phase has passed its gate, its handoff has just been refreshed and the context is above the threshold, the session ends and a fresh one opens on that handoff, in `moi` and in `auto`, with nothing typed by the user.
- [ ] 2. Below the threshold, or with a missing or stale handoff, no phase-boundary restart happens, and the reason is printed.
- [ ] 3. The restarted session resumes at the recorded phase with the same model, effort, permission flags and validation mode; no gate already passed is asked again.
- [ ] 4. Phase-boundary restarts do not count toward the limit of two saturation restarts. Two in a row on the same handoff phase never happen: the second is refused, so a pass cannot restart in a loop.
- [ ] 5. Without the supervisor, in `moi`: above the threshold, at a gate where the user already answers, the loop proposes `/clear` then `go`. It never adds a stop of its own.
- [ ] 6. Without the supervisor, in `auto`: the loop never stops for this. The Contract gate says once that the automatic purge needs `./workflow.sh`.
- [ ] 7. B1: a fallback handoff written by `workflow.py` or `token-statusline.py` carries the profile recorded in the pass's own artifacts. A `critical` pass still arms its security audit after such a restart. With no recorded profile, the handoff says it is unknown instead of `economy`.
- [ ] 8. B2: on a context restart (phase boundary or saturation), the supervisor waits for running subagents to finish before it ends the session. The wait is bounded, and a timeout is printed.
- [ ] 9. A blocked loop record still prevents any restart, and a usage limit still never restarts Claude.
- [ ] 10. The threshold is declared in one place, or `/kit:doctor` checks that its copies agree. New runtime markers are git-ignored and never installed or copied to a worktree.

## Open questions answered
- Is `background_tasks` present in the installed version? → yes, probed on 2.1.358 (see Approach).
- What does the restart do when the key is absent? → it waits for the bound, then restarts (PR10, PR33).
- Does a real supervised session end cleanly from an idle prompt? → proposed: decided by the live trial, before review.

## Plan critic
- completeness: 94 (pass 1: 74)
- quality: 92 (pass 1: 72)
- surviving blockers: none
- After pass 2, cases PR48 to PR51 and three sentences were added for its Minors F10, F13 to F17.

## Gate
- 2026-12-27 arbiter go (round 2 of 2; round 1 asked four corrections to the test plan: PR16, PR22, PR33 and the wait values, applied)
- Contract: as written (user, Contract gate, 2026-12-27); Kit release: go (user)
- Is `background_tasks` present in the installed version? → yes, probed on 2.1.358
- What does the restart do when the key is absent? → it waits for the bound, then restarts
- Does a real supervised session end cleanly from an idle prompt? → decided by the live trial, before review
