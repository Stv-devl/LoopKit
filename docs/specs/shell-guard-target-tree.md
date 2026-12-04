# Spec: the shell guard classifies a write by the target's own tree
Token profile: critical
Validation: moi

## Objective
A shell write into another tree of the repo (the main tree or a `.claude/worktrees/<x>`) gets that
tree's rules — its auto or moi mode, its auto class — and an auto ledger row names the file that was
actually written, in that tree's record. Same model as `protect-files.sh` and the freeze, which
already take the tree from the file.

## Why (verified on main 862ae65)
- `prevent-destructive-commands.sh:232-242`: `GUARD_AUTO_TREE` is the toplevel of the payload's
  `.cwd`; `GUARD_AUTO=1` comes from that tree's record (`cwk_auto_mode`, `hook-guarded.sh:590`).
- Each target's `rel` comes from `cwk_guard_rel` (`prevent-destructive-commands.sh:841`), which strips
  a leading `.claude/worktrees/<x>/` (`hook-guarded.sh:547-550`): the owning tree is lost.
- `guard_guarded` (`prevent-destructive-commands.sh:660-675`) then applies the cwd tree's auto class
  to that rel: a `ledgered` path passes with no ask, a `denied` one is denied.
- The ledger row (`:1090-1092`) sends `abs: "$GUARD_AUTO_TREE/$GUARD_AUTO_REL"`; `loop-record.py`
  `guarded_op` (`:543-555`) picks the record from `abs`, so the row lands in the cwd tree's record
  and names a file that did not change.
- Failure (bypass): cwd = main tree in auto, worktree `s1` on a moi pass:
  `echo x > .claude/worktrees/s1/package.json` passes with no ask; s1's guarded ask never fires.
  Reverse (over-block / wrong ledger): from an auto worktree, writing `<main>/vite.config.ts` is
  ledgered as `<worktree>/vite.config.ts`; a moi sibling's `denied` path is denied instead of asked.
- No test-hooks / shell-guard fixture row covers a sibling-tree target today.

## Scope
- IN:
  - Each resolved write target keeps its owning tree: the main tree, or `.claude/worktrees/<x>`
    (the same set `tdd-freeze-tests.sh:465-466` accepts). The rel stays tree-relative as today.
  - `guard_guarded` decides auto vs moi and the auto class from the **target's** tree record, read
    once per tree per command (not once per target).
  - The ledger row carries the target's real absolute path, so `guarded_op` writes it to the target
    tree's record and names the changed file.
  - `.tdd-unfrozen` from the shell: denied when the **target** tree is in auto (today: the cwd tree).
  - Command-level asks that are not about a path (parse failures, tool runners, push/PR asks) keep
    deciding blocked-stop vs ask on the cwd tree, as today.
  - A target outside every tree of the repo keeps today's handling.
  - Shell-guard fixture rows and test-hooks cases for every AC (sibling auto/moi in both directions,
    main ↔ worktree, two targets in two trees in one command).
- OUT:
  - `protect-files.sh` and the freeze hooks (already per file).
  - The git hook (`enforce-git-workflow.sh`) and its own tree logic.
  - Changing what `cwk_auto_class` returns for a given rel, or the V8 list.
  - Forbidding cross-tree shell writes outright (rejected option at framing).

## Data model
none

## Custom backend
NONE — kit hook change only.

## Front surface
none

## Acceptance criteria
- [ ] cwd = main tree in auto, worktree `s1` in moi: `echo x > .claude/worktrees/s1/package.json`
      gets s1's moi guarded ask, and no ledger row is written anywhere.
- [ ] cwd = main tree in moi, worktree `s1` in auto: the same write is ledgered in s1's record, with
      `abs` = `<main>/.claude/worktrees/s1/package.json`, and no ask.
- [ ] cwd = worktree `s1` in auto, main tree in moi: writing `<main>/vite.config.ts` gets the moi
      guarded ask; nothing is added to s1's ledger.
- [ ] cwd = main in auto, sibling `s1` in moi: writing s1's `.claude/settings.json` (a `denied` class
      in auto) gets the moi ask, not the auto deny.
- [ ] Both trees in auto: a ledgered write into `s1` lands in s1's record with s1's absolute path;
      the main record is unchanged.
- [ ] One command writing a ledgered file in main (auto) and one in `s1` (moi): the ask fires for the
      s1 target, and the main target is ledgered in main's record only if the command goes ahead.
- [ ] `.tdd-unfrozen` written from the shell into an auto worktree from a moi cwd: denied.
- [ ] Every existing shell-guard and test-hooks row keeps its verdict.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint, the rules floor.

## Business logic to cover
- A target's tree is derived from its resolved path, never from the command's cwd.
- The auto decision and the auto class are per target tree; the ledger row is per target, in its
  own tree's record, naming its real path.
- Command-level (non-path) asks still follow the cwd tree.
