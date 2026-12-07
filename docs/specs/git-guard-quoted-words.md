# Spec: git guard reads quoted git words as data behind a known reader
Token profile: critical
Validation: moi

## Objective
A command that only mentions `git add` / `git commit` / `git push` inside quoted data handed to a
reader that never runs it (grep, rg, jq --arg, sed -n, echo/printf not piped to a shell, a kit
script's argument) passes the git guard without a prompt, while every real git call, wrapped or
re-parsed, keeps its current ask or deny.

## Context (measured)
Replay of the passes #40 and #42 (2026-12-05/06): 162 hook asks, ~60 of them from the git guard
reading git words in quoted data. Re-run on main 187c70b (2026-12-06), still asking:

| Command | Today |
| --- | --- |
| `echo 'git push origin main'` | ask (push) |
| `grep -n 'git add' README.md` | ask (not a plain git call) |
| `rg -n 'git (add\|commit)' fixtures` | ask |
| `python3 .claude/hooks/kit-health.py finding --summary "env -S'git commit' passes"` | ask |
| `grep -n 'add[^"]*\$' .claude/hooks/fixtures/_harness/git-guard.jsonl` | ask — the only `git` is in an unquoted file name |
| `grep -n 'git\|add' README.md` | ask |
| `jq -cn --arg c 'git push origin main' '{tool_input:{command:$c}}' \| bash .claude/hooks/enforce-git-workflow.sh` | ask (push) |
| `bash .claude/scripts/x.sh 'git add a.txt'` | ask |

Already passing on main (keep): `grep -n add …/git-guard.jsonl`, `grep -n 'git' README.md`,
`git diff --stat; grep -n fb-add README.md`, `grep -n 'add $b' f`.

## Scope
- IN  : `.claude/hooks/enforce-git-workflow.sh` — the word fallback / uncertain-line rules
  (header "Deliberate limits", the quoted-`$` paragraph) and their fixtures in
  `.claude/hooks/fixtures/_harness/git-guard.jsonl`.
  - **Reader allowlist (fail closed).** Quoted text holding git words is data when the command
    word of its segment is a known non-executing reader: `grep`/`egrep`/`fgrep`, `rg`,
    `jq` (`--arg`/`--argjson` values, filter), `sed -n` without `e` / `w` commands, `echo`/`printf`
    whose output is not piped into an interpreter (sh, bash, zsh, dash, eval, xargs, source, `.`,
    python, perl, node, ruby, a `-c`/`-e` reader). Every other command keeps today's answer.
  - **Kit scripts.** A quoted argument of `python3 .claude/hooks/<f>.py`,
    `bash .claude/hooks/<f>.sh`, `.claude/scripts/<f>` (or the same paths absolute under the
    project root) is data. A pipe into `bash <kit-script file>` is data for that script (stdin is
    not executed when a script file is named). Any other script file keeps asking.
  - **Unquoted path words.** `git` inside an unquoted file-name token (`git-guard.jsonl`,
    `enforce-git-workflow.sh`) never makes a quoted `$` line uncertain; only the same quoted text
    holding git does (the rule the header already states, applied when the quoted text itself
    contains a `"`).
- OUT :
  - guarded-path asks (one ask per Edit in `protect-files.sh`) — the next spec.
  - throwaway repos in the session scratchpad (`git init`, `git -C <scratch> commit`), `cd` then
    git, `git -C <other repo>` reads, a commit message holding `\$` — unchanged.
  - shell guard (`prevent-destructive-commands.sh`) parse asks.
  - any change to a real git call's answer, wrapped or not.

## Data model
none

## Custom backend
NONE — kit hook change only.

## Front surface
none

## Acceptance criteria
- [ ] Each "still asking" command of the Context table passes the git guard on a feature branch.
- [ ] The four "already passing" commands still pass.
- [ ] A real git call keeps today's exact decision (ask or deny, same reason) on a feature branch
      and on main, plain and behind each wrapper the guard handles today: `eval`, `bash -c`,
      `sh -c`, `trap '…' EXIT`, `env -S`, `su -c`, `doas sh -c`, `xargs`, `parallel`, `script -c`,
      `stdbuf`, `nice -n`, `timeout`, `sudo`, `perl -e`, `python -c`, and
      `echo 'git push …' | sh` / `| bash` / `| xargs`.
- [ ] A reader whose quoted text is re-executed keeps asking: `echo 'git add -A' | sh`,
      `printf 'git push' | bash`, `sed -n 'e git push' f`, `grep … | xargs git add`,
      `bash x.sh 'git add a.txt'` (non-kit script), `python3 x.py "git commit"` (non-kit script),
      `jq -r … | sh`.
- [ ] `test-hooks.sh` passes, with new fixture rows for every case above.

## Business logic to cover
- Quoted git words behind each allowlisted reader are data; behind any other command word they
  keep today's answer.
- A pipe into an interpreter (or a `-c`/`-e` re-parser, `xargs`, `eval`, `source`) cancels the
  reader's exemption for the whole pipeline.
- `sed` is a reader only without an executing or writing command (`e`, `w`, `W`, `s///e`).
- Kit-script exemption keys on the resolved path under `.claude/hooks/` or `.claude/scripts/` of
  the project root, never on a basename alone.
- `git` inside an unquoted path token never counts as a quoted git word.
- Real git calls, plain or wrapped, are unchanged (non-regression on the existing fixture set).
