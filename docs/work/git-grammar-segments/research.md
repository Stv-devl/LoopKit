# Research: the git hook's grammar ask reads git calls, not words   (entry: docs/specs/git-grammar-segments.md)
Token profile: critical

## Pattern to follow
The hook's own parsed-row readers:
- the deny pass reads `PARSED` (`.claude/hooks/enforce-git-workflow.sh:2160`);
- the ask pass reads it too (`:2447`);
- `effective_sub` / `expand_alias` resolve a repo alias to its subcommand (`:1973-1983`, `:705-729`, up to 5 hops; a `!` alias is not expanded, `:1979`, `:717`).

The new trigger reads the same global, the same way.

## Wiring points
- `grammar_triggered` (`:2460-2462`): a word match, `git` plus add|stage|commit|switch anywhere. Its only call is `grammar_decide` (`:2516`), run twice, on `BLANK` then `BLANK_NORM`. Its only consequence is the ask at `:2546`.
- `grammar_decide` (`:2513-2547`), called once (`:2549`), after every deny and ask pass. It does not read `PARSED` today, but `PARSED` is a global and readable there.
- `parse_segments "$COMMAND" "$BASE_DIR"` (`:1935-1943`) sets three globals: `PARSED`, `PARSE_TRUSTED` (`:1937`) and `PARSE_FAILED` (only on `UNPARSABLE`, `:1941`, `:1943`).
- Row format (`:1737-1738`), 7 tab-separated columns: `sub dir alias_cfg force flags addv destr`. Column 1 is the raw subcommand, not the alias target.
- Rows that mean "not read with certainty":
  - `UNPARSABLE`: `:1916`, `:1924`;
  - `?unread`: `:1920`. A git token after a non-prefix program (`timeout`, `xargs`, `sudo`, `nice -n`), or a nested string that does not parse (`:744-745`, `:1804-1805`). It does not set `PARSE_FAILED`;
  - `?hidden`: `:249`, `:705-706`. A subcommand holding `$`, a quote, a backtick, `{`, a glob or a newline;
  - `?fb-add`, `?fb-flags`, `?fb-cap`: `:1873`, `:1885`, `:1883`, `:1901-1903`;
  - the cap: more than 50 git calls, `MAX_GIT_SEGMENTS` (`:250`, `:1712`);
  - `alias_cfg=1`: `git -c alias.x=…`, `:1696-1697`.
- What the parser reads:
  - `bash -c` / `sh -c`: `:1785-1797` (depth < 3);
  - `eval`: `:1781-1784`;
  - `$(…)` and backticks: `:1763-1765`;
  - `/usr/bin/git`: `:1802`;
  - `"git"`: shlex drops the quotes;
  - `VAR=x` and the PREFIXES `env`, `command`, `exec`, `time`, `nice`, `nohup`, `setsid` (`:244`, `:1767`).
- The hook's header states the design: a `$(…)` or `bash -c` string shlex cannot read is skipped by the parsing rules, "but when the call names the four words the grammar ask now decides it". The word match is the backstop for those calls (header comment, ~`:61-68`).

## Reusable
- `PARSED`, `PARSE_TRUSTED`, `PARSE_FAILED`, `effective_sub` / `expand_alias`: already computed before `grammar_decide`. Nothing needs re-parsing.
- `grammar_strict`: unchanged.
- `BLANK` / `BLANK_NORM`: they stay the fallback input.

## Blast radius
- Only the grammar ask at `:2546` moves. Every other ask and deny (`:2382-2456`, the deny pass) is independent of `grammar_triggered`.
- Fixtures: `.claude/hooks/fixtures/_harness/git-guard.jsonl`, 718 rows, run by `run_git_guard_cases` (`test-hooks.sh:1010-1052`).
  - 138 rows carry the reason "not a plain git call".
  - There is no git-only flag (`--sg-only` is shell-guard only, `test-hooks.sh:8269-8275`). `CWK_CASE_PREFIX` filters by id but no flag sets it (`:1043`).
  - The last id in use is G23.23.
- Rows that flip from ask to pass under a parsed trigger (read lexically, not yet run through the parser):
  - the word is an argument:
    - G14.26 `git log --grep "git add"`;
    - G14.69 `git diff src/commit.ts`;
    - G14.126 `grep -rn add --exclude-dir=.git .`;
  - `git worktree add …`: G14.70, G16.079, G17.75, G22.115.2, G22.116, G22.117, G22.129. The grammar ask is today the only ask on a worktree creation (an accepted over-match, `docs/work/git-allow-grammar/plan.md:135`, OQ6).
- Rows that must stay asks through the fallback rows (to be proved by a parser run):
  - G14.72 `git$x add -A`;
  - G14.90 `echo \ # ; git $x'add' -A`;
  - G14.125 `echo add -A | xargs git`;
  - G14.23 `timeout 5 git commit -m "x"`;
  - G9.14 `timeout 5 git switch -c feat/add-x`.
- Rows that stay asks through a real subcommand:
  - G14.142, G13.29, G14.28-G14.32, G14.73, G14.77;
  - G14.20, G14.42, G14.56, G14.85, G14.86, G14.108, G14.115, G14.116.
- No pass row can become an ask:
  - G14.82 `$'\x67it' add -A` and G14.83 `gi$'t' add …` pass today; the word trigger is already blind to them;
  - G23.7 (a kit argument naming git commit) passes today.
- Other families:
  - `fixtures/enforce-git-workflow.sh/` (99 files): h2 stays an ask through its commit subcommand;
  - AM, CG, PF, LP and the inline G cases hold none of the four words outside a subcommand;
  - X rows run the other hook.

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- A parsed-only trigger with no fallback drops the backstop. Every "not read with certainty" signal must keep the word trigger: `UNPARSABLE` / `PARSE_FAILED`, `PARSE_TRUSTED=0`, `?unread`, `?hidden`, `?fb-*`, the cap and `alias_cfg=1`. `?unread` alone does not set `PARSE_FAILED` (`:1943`).
- Column 1 is the raw subcommand. A repo alias `git ci` → commit slips a column-1 check; the word trigger misses it today too (not a regression).
- `git worktree add` loses its only ask unless the new trigger names it.
- `BLANK_NORM` catches a keyword split by quotes (`gi"t" add`). Its role must survive inside the fallback.
- The ask text at `:2546` is unchanged. Rows match it by substring.
- The full test-hooks run takes about 25 min (`docs/work/contract-go-release/handoff.md:23`).

## Open questions
Answered by the user on 2026-11-30, after research:
- OQ1: keep asking. The trigger counts `git worktree add` explicitly.
- OQ2: yes. The spec's AC now lists G14.26, G14.69 and G14.126 as intended flips.
- OQ3: yes, resolve aliases with `effective_sub`. A `!` alias falls back to the word trigger.

Original questions:
- OQ1: `git worktree add` (G14.70, G16.079, G17.75, G22.115.2, G22.116, G22.117, G22.129). Should it keep its ask (the new trigger counts `worktree add` explicitly), or pass silently like `git status`?
- OQ2: AC4 ("every existing row keeps its verdict") cannot hold. G14.26, G14.69 and G14.126 flip to pass by design: they are this pass's purpose. Is the contract amended to list them as intended flips?
- OQ3: should the trigger use the alias-resolved subcommand (`effective_sub`), so `git ci` → commit also asks? This is a gain over today, not required by the spec.
