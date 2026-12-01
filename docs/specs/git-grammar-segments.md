# Spec: the git hook's grammar ask reads git calls, not words
Token profile: critical
Validation: moi

## Objective
`enforce-git-workflow.sh` asks on an add/stage/commit/switch command only when a real git call runs that subcommand, not when those words show up elsewhere in a command that also holds `git`.

## Scope
- IN:
  - `grammar_triggered` (`.claude/hooks/enforce-git-workflow.sh:2460`) decides from the git calls the hook already parses (`parse_segments`: one row per git call, its subcommand). It no longer decides from a word match on the whole line.
  - A line the parser cannot read (UNPARSABLE, `?hidden`, `?fb-*` rows) keeps today's word trigger and fails closed.
  - Fixture rows in `.claude/hooks/fixtures/_harness/git-guard.jsonl`.
  - Follow-up 6 of `docs/work/kit-cwd-git-prefix/follow-ups.md` is marked shipped.
- OUT:
  - `grammar_strict` and every add/commit/switch form it accepts: unchanged.
  - The double-quoted backslash trap in `blank_kit_args`: stays a known limit, because it fails closed.
  - `QUIET_SUBS` / `sequence_ask` (follow-up 7).
  - The kit-cwd rule and its deny text.
  - The other `BLANK` word checks (push/merge/rebase/alias, fetch).

## Data model
none

## Custom backend
NONE: shell hook only.

## Front surface
none

## Acceptance criteria
- [ ] `git status && python3 .claude/hooks/kit-pr-assets.py commit x` gets no grammar ask.
- [ ] `git status && python3 .claude/hooks/kit-gate-route.py diff docs/work/add-login/plan.md fix` gets no grammar ask.
- [ ] `git log --grep commit` and `git diff -- docs/switch.md` get no grammar ask: the subcommand is log or diff.
- [ ] Each of these still gets the grammar ask (or the deny the hook gives today):
  - a real `git add`, `git stage`, `git commit` or `git switch` call in a chain, or one that is not in a strict form;
  - `git -C x commit -m y && …`;
  - a git call the parser cannot read (an unclosed quote, a hidden call such as `$(git commit)` or `eval "git commit"`), whenever it holds those words.
- [ ] `git worktree add …` still gets the grammar ask (G14.70, G16.079, G17.75, G22.115.2, G22.116, G22.117, G22.129 keep their verdict).
- [ ] A repo alias that resolves to add, stage, commit or switch (`git ci` with `alias.ci=commit`) gets the grammar ask. A `!` shell alias falls back to the word trigger.
- [ ] Every strict form that passes today still passes. Every existing git-guard and shell-guard row keeps its verdict, except G14.26, G14.69 and G14.126, which flip from ask to pass: the four words appear there only as arguments.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint and the rules floor.

## Business logic to cover
- The trigger is a git call whose parsed subcommand is add, stage, commit or switch. A word that is an argument, a path or another program's text does not count.
- When the hook cannot list the git calls with certainty, the old word trigger applies.
- An alias, a `git -c alias.*` or a wrapper (`command git`, `env git`) that could hide the subcommand still triggers.
