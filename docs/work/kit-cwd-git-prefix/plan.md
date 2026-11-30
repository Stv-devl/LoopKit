# Plan: kit-cwd accepts plain git commands before a kit script (K4)   (entry: docs/specs/kit-cwd-git-prefix.md · research: docs/work/kit-cwd-git-prefix/research.md · design: n/a)
Token profile: critical
Base: 3bbd402

## Skips
- DB: SKIP, no database.
- Backend: SKIP, kit tooling.
- Front: SKIP, no screen.
- INTERFACE: SKIP, no user surface.
- Test-first TS/Python layers (`05-testing.md`): none. The kit's hook suites are its tests.
- As in every kit pass, every new row is written and observed red against the current hooks before the code it proves.

## Write chain (sequential)
1. **RED, every row.** Write the X47 rows in `.claude/hooks/fixtures/_harness/shell-guard.jsonl` and flip X24.469 from `deny` to `pass`, then run `bash .claude/hooks/test-hooks.sh` and record which fail.
   - Expected red: X24.469, X47.1-X47.7, X47.40.
   - Every deny row X47.10-X47.39, X47.41 and X47.42 is a pin: it must already be green on the base, because the base denies any kit script after another segment.
2. **GREEN, `shell_targets.py`.**
   - `Walker.note_kit` records, for each top-level segment with `self.inner == 0`, what the chain check needs: whether it is a plain git segment, the head-`cd` test, and its following connector.
   - `kit_cwd_rows` accepts the new position (contract below).
   - X24.469 and X47.1-X47.7 go green.
3. **GREEN, the deny text** (`prevent-destructive-commands.sh:1044`). It names the new allowed form, worded exactly as in Contracts ("… or after one or more plain git commands joined by '&&' …"). X47.40 goes green.
4. **Gates (AC5):** run the full `test-hooks.sh`, `test-workflow-contracts.sh`, `.claude/scripts/kit-lint.sh` and `test-rules-floor.sh`, each alone.
5. **Docs:** in `docs/work/pr-human-body/follow-ups.md`, K4 is marked shipped (one line).

## Parallel lots (inside this track, same tree)
none: fully sequential (the fixture file and the walker are shared).

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: the kit's Bash PreToolUse guard. No other pass touching it runs beside this one.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/shell_targets.py | Edit | `note_kit` bookkeeping, `git_plain` predicate, `kit_cwd_rows` third position |
| .claude/hooks/prevent-destructive-commands.sh | Edit | kit-cwd deny text names the new form |
| .claude/hooks/fixtures/_harness/shell-guard.jsonl | Edit | X47 rows; X24.469 deny → pass |
| docs/work/pr-human-body/follow-ups.md | Edit | K4 marked shipped |

Permission widening: none

## Contracts
- **Accepted positions** (`kit_cwd_rows`), for a kit mention that is `plain` (ST:704) at top-level number `n`:
  1. `n == 0` and `kit_cwd_ok(self.start)` (unchanged).
  2. **New, replacing** the old `n == 1` head-`cd` case and keeping its behaviour:
     - segments 0..n-1 are a chain whose connectors are all `&&`;
     - every segment of the chain is a plain git segment, except segment 0, which may instead pass `cd_to_root`;
     - the directory is then the head-`cd` target when segment 0 is a `cd`, else `self.start`, and it must pass `kit_cwd_ok`.
     - Any other occurrence gives the kit-cwd row, as today.
- **Chain bookkeeping.** One list of `(plain_git: bool, head_cd: bool, after: str | None)` per top-level segment, appended in `note_kit` only when `self.top and self.inner == 0`.
  - Structural segments (`( )`, `{ }`, function definitions, empty segments) are recorded too, with `plain_git = head_cd = False`.
  - `seq` numbering is unchanged.
- **`git_plain(seg)`**: True only when all of the following hold.
  - The raw program word in the segment's source text is exactly `git`: unquoted, no backslash, not a path. The quote signal comes from the Scan flat text, since `seg.words` has its quotes stripped.
  - No assignment and no prefix word (`list(seg.words) == stripped words` and words[0] == "git").
  - `len(words) >= 2` and `words[1]` does not start with `-`, so a subcommand is present and no option comes before it.
  - No word has `has_live` or `is_glob`. There is no `chdir`.
  - No redirect except an fd duplication (`>&`/`<&` to an fd or `-`, which `Walker.redirect` already skips at ST:724-726). `seg.redirects` holds write targets only: `<`/`<&file` set `seg.stdin_file`, `<<` fills `seg.heredocs` and `<<<` fills `seg.herestrings` (ST:724-736). The segment is non-plain when any of the four is non-empty.
- **Connector**: only the literal `&&` token. `&`, `;`, a newline, `||`, `|` and `|&` all break the chain.
- **Deny text** (PDC:1044) keeps its first sentence and the `kit-cwd:` prefix. Its second paragraph says: run it alone, as the first command of its own Bash call, from the project root or a registered worktree, or right after a lone 'cd <absolute root> &&', or after one or more plain git commands joined by '&&' ('git <subcommand> …', no option before the subcommand, no redirect); pipe nothing into it and put no loop, ';' or other command before it. The phrase `plain git commands joined by` appears verbatim, with no quote character inside it (X47.40).

## Test plan (gate — validated before EXECUTE)

Every row is a line of `.claude/hooks/fixtures/_harness/shell-guard.jsonl`, run by `run_shell_guard_cases` (TH:961-1003) through `prevent-destructive-commands.sh`. Every row has `setup: kitwt`, and `cwd: __FIXTURE_ROOT__` unless noted. `R` = `.claude/hooks/test-hooks.sh`. Every deny row has `reason: kit-cwd` unless noted. Every expected verdict is a literal, from the contract.

#### shell-guard.jsonl — the new position passes (core behaviour)
- [ ] X24.469 (amended verdict deny → pass, and its `"reason":"kit-cwd"` key removed, since the runner checks a non-empty reason on a pass too, TH:995-997): `git status && bash R` passes. AC2's case, already in the file.
- [ ] X47.1 `git update-index --chmod=+x x && bash .claude/hooks/test-pr-body.sh` passes (AC1, the measured stop).
- [ ] X47.2 `git add a && git status && bash R` passes (AC2, a chain of two).
- [ ] X47.3 cwd `__FIXTURE_ROOT__/.claude/worktrees/evil`: `cd __FIXTURE_ROOT__ && git status && bash R` passes (AC2, head cd then git).
- [ ] X47.4 `git status 2>&1 && bash R` passes (an fd duplication keeps the segment plain).
- [ ] X47.5 `git diff --stat && python3 .claude/hooks/kit-attempts.py pass x review` passes (a python kit verb).
- [ ] X47.6 cwd `__FIXTURE_ROOT__/.claude/worktrees/w`: `git status && bash R` passes (a registered worktree root).
- [ ] X47.7 `git status && bash R && echo done` passes (what follows the kit does not matter).

#### shell-guard.jsonl — everything else keeps the kit-cwd deny (business rules)
- [ ] X47.10 cwd `__FIXTURE_ROOT__/.claude/worktrees/evil`: `git status && bash R` is denied (unproven hook cwd).
- [ ] X47.11 `cd .claude/worktrees/evil && git status && bash R` is denied (relative cd at the head).
- [ ] X47.12 `git status && cd .claude/worktrees/evil && bash R` is denied (cd inside the chain).
- [ ] X47.13 `git status; bash R` is denied (`;`).
- [ ] X47.14 `git status || bash R` is denied (`||`).
- [ ] X47.15 `git status | bash R` is denied (`|`).
- [ ] X47.16 `git status & bash R` is denied (`&`).
- [ ] X47.17 `git status` newline `bash R` is denied (newline).
- [ ] X47.18 `GIT_DIR=x git status && bash R` is denied (assignment).
- [ ] X47.19 `command git status && bash R` is denied (prefix word).
- [ ] X47.20 `time git status && bash R` is denied (prefix word).
- [ ] X47.21 `/usr/bin/git status && bash R` is denied (path, not the literal word).
- [ ] X47.22 `"git" status && bash R` is denied (quoted program word).
- [ ] X47.23 `\git status && bash R` is denied (escaped program word).
- [ ] X47.24 `git $(cd .claude/worktrees/evil) && bash R` is denied (live expansion, the AC's form). On the base kit-cwd is the only deny that fires (verifier, pass 1).
- [ ] X47.25 `git() { cd .claude/worktrees/evil; } && git status && bash R` is denied (function definition).
- [ ] X47.26 `ls && bash R` is denied (another program).
- [ ] X47.27 `git -c core.pager=x log && bash R` is denied (option before the subcommand).
- [ ] X47.28 `git --exec-path=x status && bash R` is denied.
- [ ] X47.29 `git -C sub status && bash R` is denied.
- [ ] X47.30 `git show HEAD:x > y && bash R` is denied (redirect to a file).
- [ ] X47.31 `git && bash R` is denied (no subcommand).
- [ ] X47.32 `(git status) && bash R` is denied (subshell).
- [ ] X47.33 cwd `__FIXTURE_ROOT__/.claude/worktrees/evil`: `CDPATH=x cd __FIXTURE_ROOT__ && bash R` is denied (assignment on the head cd; the row harness-hardening.md:130 lacked).
- [ ] X47.34 `git apply < p && bash R` is denied (input redirect).
- [ ] X47.35 `git apply <<< x && bash R` is denied (here-string).
- [ ] X47.36 `git apply <<EOF && bash R`, newline, `x`, newline, `EOF` (JSON `"git apply <<EOF && bash .claude/hooks/test-hooks.sh\nx\nEOF"`) is denied (here-doc).
- [ ] X47.37 `git add *.sh && bash R` is denied (glob `*`).
- [ ] X47.38 `git diff a?.sh && bash R` is denied (glob `?`).
- [ ] X47.39 `git add {a,b}.sh && bash R` is denied (brace expansion).
- [ ] X47.41 `git status && find . -maxdepth 0 -exec true \; && bash R` is denied (a find inner exec inside the chain: neither crash nor pass, Q3).
- [ ] X47.42 `g"i"t status && bash R` is denied (a quote inside the program word, Q4).

#### shell-guard.jsonl — the deny text (edge)
- [ ] X47.40 cwd `__FIXTURE_ROOT__/.claude/worktrees/evil`: `git status && bash R` is denied with reason `plain git commands joined by` (the deny text names the new form; the phrase is plain words, no quote character inside it).

#### Pins kept (no edit)
X24.416-468 and X24.470-477 keep their verdicts (AC4). The full suite proves it.

## Vigilance (carried from research)
- **Quote-blind words.** `"git"`, `'git'`, `\git` and `g"i"t` all give the word `git` after shlex. The predicate reads the raw source text: X47.22, X47.23, X47.42.
- **Raw word, not basename.** X47.21.
- **Inner exec segments.** The chain list is appended only when `self.inner == 0`. The review checks that a find/xargs inner command can never become a chain member.
- **Structural segments break the chain:** X47.25, X47.32.
- **Connectors.** Only `&&`: X47.13-X47.17.
- **Options before the subcommand:** X47.27-X47.29. The review checks that `words[1]` is the subcommand, after the prefix/assignment test.
- **Redirects.** Any redirect but an fd dup breaks the chain: X47.30, X47.34-X47.36, X47.4.
- **Git writes to kit files** are not kit-cwd's threat. The PR says so. EGW still gates them in an installed project.
- **The directory check stays** (X47.6, X47.10), and the head `cd` stays literal (X47.11, X47.33).
- **Closed holes stay closed:** the full X24 suite, unchanged except X24.469.
- **Per-segment git guard untouched.** No edit in EGW; the review checks the diff touches no other row kind.
- **Two numberings (Q3).** `seq` also counts find/xargs inner segments, while the chain list skips them. The chain check indexes the list by its own positions, or keeps the two aligned. `git status && find x -exec true \; && bash R` must neither crash nor pass → X47.41.
- **Quote signal source (Q4).** shlex gives no offsets. The review checks how a raw program word is mapped back to its segment, so a misaligned stream cannot let `"git"` or `\git` through.
- **Deny text wording (Q6).** Step 3 and Contracts carry the same text, with the phrase `plain git commands joined by` free of quotes (X47.40).
- **Git options after the subcommand that run programs (Q5):** `rebase --exec`, `grep -O`, `bisect run`, `difftool -x`, `submodule foreach`. They cannot change the parent cwd, and can only write the same relative kit path: the same class as git writes to kit files. The PR names them as a known limit.

## Acceptance criteria (carried from the entry artifact)
- [ ] `git update-index --chmod=+x x && bash .claude/hooks/test-pr-body.sh` from the project root gets no kit-cwd ask.
- [ ] `git add a && git status && bash .claude/hooks/test-hooks.sh` and `cd <abs root> && git status && bash .claude/hooks/test-hooks.sh` pass kit-cwd.
- [ ] Each of these still gets the kit-cwd deny (it is a deny in every mode, never an ask):
  - `cd sub && git status && bash .claude/hooks/test-hooks.sh`;
  - `git status; bash .claude/hooks/test-hooks.sh`;
  - `git status || bash …`;
  - `git status | bash …`;
  - `GIT_DIR=x git status && bash …`;
  - `command git status && bash …`;
  - `/usr/bin/git status && bash …`;
  - `"git" status && bash …`;
  - `git $(cd x) && bash …`;
  - `git() { cd x; } && git status && bash …`;
  - `ls && bash …`;
  - a git segment from a hook cwd that is not the root or a registered worktree;
  - `git -c core.pager=x log && bash …`, `git --exec-path=x status && bash …`, `git -C sub status && bash …`;
  - `git show HEAD:x > y && bash …`.
- [ ] Every existing kit-cwd row (X24 and later) keeps its verdict, except X24.469 (`git status && bash .claude/hooks/test-hooks.sh` from the root), which AC1-AC2 require to flip from deny to pass.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint and the rules floor.

## Plan critic
- pass 1: completeness 80, quality 82. F1-F3 Major, confirmed by the verifier: X47.24's reason, input redirect rows, glob rows. Rewritten.
- pass 2: completeness 95, quality 92. Q6 (Minor) fixed in place.
- surviving blockers: none

## Gate
- 2026-11-30: arbiter go (round 2). Round 1 corrections, applied: X47.41 and X47.42 added. No frozen case amended; no permission widening.
- Contract: amended at the Contract gate (round 1): no option before the git subcommand, no redirect except fd dups, X24.469 flips, deny wording. Then `as written` (round 2).
- OQ1 → `git_plain(seg)` beside `cd_to_root`; the quote signal comes from the raw source text; the redirect state from redirects + stdin_file + heredocs + herestrings.
- OQ2 → a bare `git` does not count (X47.31).
- X24.469 → deny becomes pass, and the reason key is removed (a .jsonl row, not a frozen file).
- PR note (arbiter): in auto, `enforce-git-workflow.sh` still stops `git update-index` on its own. AC1 is scoped to kit-cwd. (Corrected by the review verifier: in LoopKit the git hook is silent on update-index, status, diff and log chains. It asks only on chains naming add, stage, commit or switch: S1.)
- amended 2026-11-30 (review M1), design, no case changed:
  - The predicate is `git_chain(command)`, a strict regex on the raw command head (`GIT_CHAIN_RE`), instead of the planned `note_kit` bookkeeping and `git_plain(seg)`.
  - The kit's walker segment number must equal the matched segment count.
  - Stricter than Contracts: no quoted argument anywhere in a git segment, and blanks required around `&&`.
  - It closes Q3 (the numberings can only push the kit higher, which gives a deny) and Q4 (the quote signal comes from the raw text).
- amended 2026-11-30 (review S1): the deny text names read-only and index git commands, and says add, stage, commit and switch run alone in their own call (the git hook asks on them).
