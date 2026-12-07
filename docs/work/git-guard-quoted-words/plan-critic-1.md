# Plan critic — pass 1 (2026-12-06), NOT yet verified
completeness: 66 · quality: 38. No verifier has run yet. On resume, hand every Critical/Major item below to a `verifier`, then write `route-plan-1.json` and route it.

## Completeness
- F1 Major (a, demonstrated): AC2's 4 literal commands have no rows. Neither do the AC1 literals `kit-health.py --summary "env -S'git commit' passes"` and `bash .claude/scripts/x.sh 'git add a.txt'`.
  Closure: add pass rows for those 6 commands and name them in the AC→cases line.
- F2 Major (a, demonstrated): the "on main" half of AC3 has no row for a reader piped into an interpreter (the IS_COMMIT deny now reads BLANK).
  Closure: add `echo 'git commit -m x' | sh` and `printf 'git commit -m x' | bash` with cwd `__MAIN_TREE__`, both deny "never commit on 'main'", plus the Q1 subshell form on main.
- F3 Minor (vigilance): Open question 1 is only half answered (python present but parser untrusted: the floor reads the blanked BLANK). Open question 4 (narrowing the `\`-in-single-quotes rule) has no decision.

## Quality
- Q1 Critical (d, demonstrated): pipelines are taken from BlankSegments, which also splits on `(`, `)`, `;` and newline. As a result these get blanked and pass:
  - `(echo 'git push origin x') | sh`
  - `{ :; echo …; } | sh`
  - `for …; do echo …; done | sh`
  - `case … esac | sh`
  - `f() (echo …); f | sh`
  - `exec >r.sh; echo …; sh r.sh`

  Closure: no reader exemption on a line that has an unquoted `(` or `)`, or a `{ } do done then fi esac exec` word. Add pin rows for these shapes, expecting the push ask.
- Q2 Critical (d, demonstrated): `printf -v c 'git push origin x'; $c` gets blanked and passes.
  Closure: printf is not a reader when it has any option other than `--`. Rows: the `-v` form asks push; `printf -v x 'git'; $x add -A` gets the grammar ask.
- Q3 Critical (d, demonstrated): sed with grouped or abbreviated options gets through: `sed -n -ne p -ne 'e git push origin x' f` and `sed -n --expr='e …' p f`.
  Closure: sed options become an allowlist (exactly `-n -E -r -s -u -z --`). Add rows for both forms, expecting the push ask.
- Q4 Major (c, demonstrated): five existing rows flip from ask to pass: G23.13 (gh, which the spec does not authorise), G24.47, G24.49, G24.53, G24.54. G24.54 has the same shape as G26.05.
  Closure: list each of them with its new verdict, or a rule that keeps it (for example, gh words are never blanked). git-guard.jsonl changes are in Files.
- Q5 Major (c, demonstrated): G26.16 nopy actually denies "unreadable git add" (the floor, same shape as G13.12), it does not ask.
  Closure: G26.16 expects that deny, and the RED list matches a real run on 187c70b.
- Q6 Major (d, interpretation): filters that write let the text be run later. `echo 'git push origin x' | sort -o r.sh; sh r.sh` would pass.
  Closure: FILTERS refuse an output operand (`sort -o`, `uniq IN OUT`) and any write redirect. Add rows expecting the push ask.
- Q7 Major (b, interpretation): `|&` and a `|` followed by a newline are not settled.
  Closure: state how an empty segment and `|&` count. Add rows `echo 'git push origin x' |& sh` and `echo … |\nsh`, expecting the push ask.
- Q8 Minor: the bookkeeping does not add up: step 2 says G26.01-37 but the plan goes to 39, G26.37 is a red pass row, and the AC4 map is incomplete.
- Q9 Minor (vigilance):
  - BlankSegments' docstring and prevent-destructive-commands.sh:35-36 go stale.
  - BlankSegments does not record which redirect operator a word follows.
  - There are no direct unit cases for `--blank-data-args` (model them on BK1-BK21, T:8500).

## Main-thread read before the pause
Q1 and Q2 show the line-wide approach is fragile. A rewrite should probably restrict the exemption to lines that are a single flat pipeline:
- only `|` and `&&` / `||` / `;` between simple commands;
- no grouping, no control words, no `exec`, no `printf -v`;
- option allowlists for every reader and filter.

Otherwise, narrow the scope to grep/rg/jq/echo with option allowlists.
