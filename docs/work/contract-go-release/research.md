# Research: the contract go lifts a V8 stop, a widening is asked once   (entry: docs/specs/contract-go-release.md)
Token profile: critical

## Pattern to follow
- Record writes from a user answer: `post_contract_go` (.claude/hooks/loop-record.py:369-393) and `post_plan_go` (:334-366). Both are PostToolUse AskUserQuestion hooks (settings.json:219-223).
  - The main thread is proved by `gate_answer` (:299-319), which returns None when there is an `agent_id` or `agent_type`.
  - A pre-filled answer is denied by `pre_ask` (:110-128), only for the `Plan gate` and `Contract gate` headers.
- Hook-side record mutation from a PreToolUse deny: `pf_ledger` (protect-files.sh:237-242) pipes `{"loop_record_op": "guarded"}` into loop-record.py, and it is dispatched in `main` (:893-897). The shell twin is prevent-destructive-commands.sh:1079-1084. This is the only stdin op today.
- The release shape: `release_record` (:687-713) pops `blocked`/`blocked_at`, sets `mode: moi` and `released_at`, and keeps every other key. AM63 pins that nothing else changes.

## Wiring points
- V8 deny:
  - Write/Edit: protect-files.sh:243-250. The class comes from `cwk_auto_class` (hook-guarded.sh:575-585). `denied` = `CWK_AUTO_DENIED` (:212-213: settings.json, settings.local.json, .github/workflows|actions|CODEOWNERS) or `cwk_is_kit_code` (:54-67, :151-165).
  - Shell: `GUARD_AUTO_DENY` (prevent-destructive-commands.sh:~652-657).
  - Deny text: protect-files.sh:249, `auto mode — blocked stop: $REL is not written in auto mode (docs/specs/auto-mode.md V8); a pass that needs it ends in a blocked stop.`
- Auto read: `cwk_auto_mode` (hook-guarded.sh:590-603, jq) and `auto_mode` (loop-record.py:157-168). Neither checks `blocked`.
- `--release` from the agent (prevent-destructive-commands.sh:975-979):
  - deny in auto, blocked or not ("the user runs … in their own terminal");
  - ask in moi;
  - any other form denied (:981-999).
  - Pinned by AM18.r, r1, r2, r3, r4 (test-hooks.sh:6602-6616).
- Hand-back prose: orchestrate.md:47, :85, :212; ship.md:225; github.md:110-111; README.md:119-122; docs/specs/auto-mode.md:36, :64, :70; workflow.py:435 (stderr "Run python3 .claude/hooks/loop-record.py --release to resume in moi.").
- Contract gate prompt: orchestrate.md:280-301 (parsed lines :284-287). Plan gate prompt: plan.md step 7 :155-251 (parsed block :181-187); template `## Files` :343, `## Gate` :405.
- Phase 4 EXECUTE: orchestrate.md:337-355. Nothing there today about permissions or widening.
- PR template: github.md:65-97 (`Where to look` :70). ship.md 4bis-PR step 2 :200-215.

## Reusable
- `gate_answer`, `pre_ask`, `locked`, `read_record`/`write_record`, `now()`, the `loop_record_op` dispatch.
- Test helpers:
  - test-hooks.sh: `am_tree` (:6278), `am_released` (:7606), `am_class`/`am_mode`, `lp_ask` (:4977), `pf_probe` (:3072), `pd_probe` (:3080).
  - Contract helpers: `has`, `lacks`, `has_in`, `in_order`, `next_line_is` (test-workflow-contracts.sh:1416-1421, :1920).

## Blast radius
- loop-record.py: new answer parsing on the Contract gate, a new stdin op, and `--mode` unchanged in shape.
- protect-files.sh: the V8 deny branch. prevent-destructive-commands.sh: the V8 shell twin, and the `--release` rule if K1's leftover stops change.
- workflow.py:435 stderr, pinned by test-workflow-contracts.sh:234, 247, 255.
- Prompts: orchestrate.md (Contract gate, Blocked stop, Phase 0 step 2, Phase 4), plan.md (step 7, template), github.md, ship.md. Docs: README, auto-mode.md.
- Contract pins to keep or update together (test-workflow-contracts.sh): AMC3 :1549, PK71.6/6b :1946-1947, AMC20.3 :1611, AMC23.2-4 :1614-1616, AMC24 :1618-1622, AMC25.3 :1632, AMC25.5/5b :1635-1644. The plan-gate loop at :1434-1436. PK56.2, PK71.3/3b.
- Pinned counts:
  - PROMPT_ALLOWS: 39.
  - HP_WANT: 39.
  - HP_ALLOWS: 31.
  - IN67 (test-install.sh:1004-1011): settings.json and install.sh never name `loop-record.py --release`.
- Rules floor 518/520: no rule or CLAUDE.md line may be added.

## Live DB state
n/a

## External surface
n/a. The Claude Code classifier that refused the settings.json Edit (K2) is outside the kit: nothing in the repo can change it [observed 2026-11-29 in the pr-human-body pass].

## Traps (points of vigilance for the review)
- T1: a blocked record still passes `cwk_auto_mode`/`auto_mode`. The automatic release must require `blocked` to be absent, or a V8 deny lifts a non-V8 stop (attempts cap, plan-critic BLOCKED…).
- T2: the pre-authorisation must come from the user's answer, read through `gate_answer` (`tool_response` first). It must never come from the agent-written question text alone, and never from `tool_input.answers`.
- T3: the Contract gate's first answer must stay exactly `as written`, and line 2 exactly `Validation: auto` (loop-record.py:372-377, PK71.6b). A free-text answer is an amendment, so a K1 marker cannot live in the first answer.
- T4: single use. The pre-auth key must be removed on release, or it fires again after a later `--block`/re-entry.
- T5: after the release the retry runs in `moi`, and kit code is guarded (`CWK_GUARDED`, protect-files.sh:475): each later kit write is a click-to-approve ask from Claude Code. That is not a command to type, but it is an ask nobody answers if the user is away.
- T6: a new stdin op is reachable by any stdin caller. The shell guard must keep denying every hand-run `loop-record.py` form (:981-999, AM18 `< x.json`).
- T7: `post_contract_go` replaces the whole record and `post_plan_go` drops `blocked`. Both already lift a blocked record on a user gate answer, which contradicts "only --release lifts it". This is pre-existing and out of scope, so it goes to follow-ups.
- T8: `released_mode` (:171-181) ignores `mode`. The new release must set `mode: moi` and `released_at` together.
- T9: `parse_rows` ends the Frozen block at the first blank line. A `Permission widening:` block in the Plan-go text must come after a blank line.
- T10: `pre_ask` denies a pre-filled answer only for `Plan gate`/`Contract gate`. Any new question header (K1 release, K2 widening) must be added there.
- T11: the rules floor has 2 lines of headroom. github.md says "in this order, and nothing else" (AMC10 pins pr_order).
- T12: `.claude/settings.json` is in the V8 `denied` class. In auto a planned widening hits V8 too, so K1's release then K2's ask apply in that order.

## Open questions
1. Where does the K1 pre-authorisation answer come from, given T3? Proposed: a second question in the same Contract gate `AskUserQuestion`, header `Kit release`, options `go` / `no`, asked only when research names kit paths. The hook reads that answer by header through `gate_answer`, and `pre_ask` denies it pre-filled.
2. Is the K1 release unblocked-only (T1)? Proposed: yes. Released only when the record is auto, holds the pre-auth key and has no `blocked` key.
3. After the release, the kit writes ask (T5). Accept that, or also record the go so the kit writes in that pass do not ask? Proposed: accept. A widening of kit-write permission stays per click, and the spec asks for no new allow.
4. K1's leftover blocked stops: "one yes/no in a fresh session, never a command to type". Today `--release` from the agent is denied on any auto record (blocked included). Proposed: on a **blocked** record, the agent's exact `python3 .claude/hooks/loop-record.py --release` asks (a native permission prompt: the user's click) instead of being denied, after one `AskUserQuestion` yes/no. Unblocked auto stays a deny. workflow.py:435 and the prose say "answer yes to the release prompt in a new session" instead of a command.
5. K2 recording: is the widening go written only by the agent into `## Gate`, or also into the record by the hook? Proposed: the hook records it like the plan go (an exact block after a blank line, `Permission widening:` then `none` or one exact entry per line, on the Plan go answer `go`), so the PR can cite it from the record. The agent cites it at EXECUTE.
6. T7: are the pre-existing lifts through `post_plan_go`/`post_contract_go` fixed here? Proposed: no, they go to a follow-up.
