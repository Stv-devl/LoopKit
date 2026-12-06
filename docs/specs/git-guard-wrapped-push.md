# Spec: git guard catches a push or merge behind an unread wrapper
Token profile: critical
Validation: moi

## Objective
A `git push` / `git send-pack` (and a `git merge` / `git rebase` on a protected branch) that sits
behind a wrapper the git guard does not walk, with git global options before the subcommand
(`timeout 120 git -C . push origin feat/x`), gets the same ask it gets written plainly.

## Scope
- IN  : `.claude/hooks/enforce-git-workflow.sh` — `fallback_rows` (which already skips global
  options such as `-C`, `-c`, `--no-pager`) also emits a row for `push` / `send-pack` and for
  `merge` / `rebase` when a wrapper leaves the call unread; the decision loop turns that row into
  the existing asks: `PUSH_REASON` (a force flag → `FORCE_REASON`), and `merge_reason` only on a
  protected branch, as the text rules do today.
- IN  : git-guard fixtures in `.claude/hooks/fixtures/_harness/git-guard.jsonl` for the shapes
  above (each failing before the fix), plus pins that must keep their current verdict.
- IN  : the hook header's limits list, kept truthful.
- OUT : other remote writes (`fetch`/`pull --force`, `remote set-url`, `gh` calls) — unchanged.
- OUT : the regex text rules (`\bgit\s+push\b`) stay as they are; no widening of them.
- OUT : the quoted-span Minors of follow-ups (split spans, inner quotes, positional git after
  `sh -c '… "$@"'`) — their own pass.
- OUT : anything that loosens the guard or adds a pass-without-prompt form.

## Data model
none

## Custom backend
NONE — kit hook only.

## Front surface
none (kit shell hook).

## Acceptance criteria
- [ ] On a feature branch, `timeout 120 git -C . push origin feat/x`, `sudo git --no-pager push`,
      `xargs git -c a=b push` and `stdbuf -oL git -C /r send-pack x` each return `ask` with the push
      reason; a wrapped push carrying `--force` / `-f` returns `ask` with the force reason.
- [ ] On `main`, `timeout 5 git -C . merge feat/x` and `sudo git -c a=b rebase main` return `ask`
      with the merge reason; the same wrapped merge on a feature branch is not asked by this rule.
- [ ] Every new fixture fails before the fix and passes after.
- [ ] The pass's own plain push (`git push -u origin <branch>` with a valid loop record) keeps its
      current verdict, and every existing git-guard fixture still passes (full `test-hooks.sh`).
- [ ] A read-only wrapped call (`timeout 5 git -C . log`, `sudo git status`) keeps its current
      verdict.

## Business logic to cover
- A git call behind an unread wrapper is still recognised as push / send-pack / merge / rebase
  when global options (with or without a value) sit between `git` and the subcommand.
- The force flag on such a push is seen.
- The merge/rebase ask stays conditional on a protected branch.
- Nothing that passes today without a git write starts asking, with one accepted exception (gate
  2026-12-06, Q2): a `git` word passed as an argument of the wrapped program is read as a git call
  (`timeout 5 grep git -C x push f` asks the push reason, `… merge f` asks "not a git work tree"), as
  `?fb-add` already reads `timeout 5 grep git add f` today.
