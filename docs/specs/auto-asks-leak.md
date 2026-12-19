# Spec: Auto-mode asks leak, and read-only git after a cd inside the project
Token profile: critical
Validation: moi

## Objective
From contract go to PR, an `auto` pass puts no question to the user: every kit hook ask left
under a valid auto record becomes a blocked stop. Before the go, read-only git that a cd keeps
inside the project's own repository stops asking.

## Evidence (EcoCrew, 2026-12-18 / 2026-12-19, `.claude/.kit-health.jsonl` + session transcripts)
- Story 1.3, auto record active (contract go 09:14 UTC, PR #121 opened with no push/PR ask):
  two asks still reached the user and were approved by hand.
  - 09:37 arbiter: `the shell guard could not parse this command: command substitution in sed
    script: $(…)` (`prevent-destructive-commands.sh:1165`).
  - 10:02 e2e-tester: `This writes outside the project (…/scratchpad/pw-out by flag-r)` from
    `pnpm --dir frontend exec playwright test … --output=<scratchpad>` (`:1201`).
  Cause: in `prevent-destructive-commands.sh` only three asks go through `ask_or_block`
  (`:749`); the others call `ask` directly (`:1059 :1150 :1165 :1168 :1171 :1177 :1180 :1186
  :1189 :1198 :1201 :1204 :1289 :1293 :1297`), contrary to `docs/specs/auto-mode.md:36` ("A
  remaining ask … ends the run"). `enforce-git-workflow.sh` was fixed for this in
  `agent-ia-trial-fixes` (its `ask()` converts under auto).
- Before the go (research step, no auto record yet), the explorer issued 10 asks for story 1.4
  (10:53–10:56) and 13 for story 1.7 (2026-12-19 07:15–07:19), all
  `'git grep' follows a cd earlier in the same call`. Command shape:
  `cd <root>/frontend/src && cat …; echo ----; git -C <root> grep -n -E "…" -- . | head`.
  Causes in `enforce-git-workflow.sh`: `grep` (and `remote get-url`, 08:58 github agent) is not in
  `READ_SUBS` (`:313`), and the proof at `:1769` requires `directory == base`, so a
  `git -C <root>` after a `cd <root>/sub` is never proven even though both are the project repo.
- Released passes (3.1, 1.4) asked at push/PR: that is `auto-mode.md` F8b (a release resumes in
  `moi`), not a defect. Out of scope here.

## Scope
- IN :
  1. **Every kit hook ask converts under auto.** Under a valid auto record of the command's own
     tree (`cwk_auto_mode`, the rule `ask_or_block` already uses), every remaining ask of
     `prevent-destructive-commands.sh` is denied with a reason opening `auto mode — blocked stop:`.
     Research lists every other kit hook that can emit `permissionDecision: "ask"` (at least
     `protect-files.sh`, `tdd-*`, `enforce-architecture.py`, `auto-approve-config.sh`) and brings
     each under the same rule; a hook that already converts keeps its behaviour. In `moi` and with
     no record, every ask is unchanged.
  2. **Read-only git after a cd inside the project (before the go, and in moi).** A git call that a
     cd moved is allowed with no ask when: every cd of the call is literal and lands in the
     project's own repository (the existing `cd_proven` test), the git call's own directory
     (`-C` or the cd target) is in that same repository, the subcommand is read-only, and no
     `--git-dir`/`--work-tree`/`GIT_*` override is present. Read-only gains `grep` (with an option
     allowlist: `-O`/`--open-files-in-pager`, `--no-index`, `--untracked` outside the tree, and any
     option the hook cannot classify keep the ask) and `remote` restricted to `get-url <name>` and
     `-v`. A cd into another repository, into a path the hook cannot read, or behind a variable or
     substitution keeps today's ask; sibling worktrees and submodules keep today's verdict (no
     widening for them in this pass).
  3. **Read-only agent prompts.** `explorer`, `plan-critic`, `reviewer`, `arbiter`, `verifier`,
     `story-critic`, `security-auditor` state the command shape: absolute paths, Read/Grep/Glob to
     read, `git -C <root>` for git, never a leading `cd`. A contract test pins the line in each.
- OUT :
  - Resuming in `auto` after a `Release` (F8b stays as is; separate spec if wanted).
  - Native Claude Code permission prompts (`bashMiss:*`), handled by the user's auto mode.
  - The `/tmp` redirect deny for scratchpad writes in compound commands.
  - Any widening of what an auto pass may write; any change to push/PR allow forms.

## Data model
none

## Custom backend
NONE — kit hooks only (bash + python), no application code.

## Front surface
none. Touched kit surfaces: `.claude/hooks/prevent-destructive-commands.sh`,
`.claude/hooks/enforce-git-workflow.sh` (+ whichever hooks research finds in item 1),
`.claude/agents/{explorer,plan-critic,reviewer,arbiter,verifier,story-critic,security-auditor}.md`,
their fixtures in `.claude/hooks/test-hooks.sh` / `test-workflow-contracts.sh`.

## Acceptance criteria
- [ ] With a valid auto record on `feat/<slug>`, each ask path of `prevent-destructive-commands.sh`
      (parse failure, unreadable package-runner call, guard unavailable, guarded path, snapshot
      rewrite, vitest cache delete, unsafe option, flag target, write outside the project,
      recursive rm, wide formatter, codegen, TS source from shell, secret read, `--release`) returns
      `deny` with a reason opening `auto mode — blocked stop:`; the same inputs with no record, or a
      `moi` record, still return `ask` with today's reason.
- [ ] Replaying the two 1.3 commands (the arbiter's `sed "$(…)"` and the e2e-tester's
      `playwright --output=<outside path>`) under an auto record gives a blocked stop, not an ask.
- [ ] Every other kit hook that can emit `ask` is listed in the research, and under an auto record
      none of them lets an ask reach the user (fixture per hook); `moi` unchanged.
- [ ] With no record, `cd <root>/frontend/src && git -C <root> grep -n -E "x" -- .`,
      `cd <root>/frontend && git grep -n x`, `cd <root>/frontend/src && cat f; git -C <root> grep x`
      and `cd <root> && git remote get-url origin` are allowed with no ask.
- [ ] Still ask: `cd <other repo> && git grep x`; `cd <root>/sub && git -C <other repo> grep x`;
      `cd "$D" && git grep x`; `cd <root>/sub && git grep -O x`; `cd <root>/sub && git grep
      --no-index x`; `cd <root>/sub && git --git-dir=<x> grep y`; `cd <root>/sub && git remote add
      a b`; a write subcommand after the cd; a cd into a sibling worktree or submodule gives today's
      verdict.
- [ ] The seven read-only agent definitions carry the command-shape line; a contract test fails if
      one loses it.
- [ ] Kit suites green (`test-hooks.sh`, `test-workflow-contracts.sh`, `/kit:doctor`), and a
      security audit of the touched hooks at ship finds no Critical.

## Business logic to cover
- The auto conversion: under a valid auto record of the command's own tree, any ask of any kit hook
  becomes a blocked-stop deny; no record or `moi` keeps the ask; a record of another tree (a `-C`
  or a cd elsewhere) never puts the command in auto.
- The moved-git proof: literal cds, all inside the project repository; the git call's directory in
  the same repository; read-only subcommand with allowed options only; no git-dir/work-tree/env
  override. Each condition, broken alone, keeps the ask.
- `git grep` option classification (allowed, refused, unknown → ask) and `git remote` restricted
  to `get-url`/`-v`.
- The agent prompt contract: each read-only agent states the shape.
