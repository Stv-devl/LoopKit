# Research: kit-cwd accepts plain git commands before a kit script (K4)   (entry: docs/specs/kit-cwd-git-prefix.md)
Token profile: critical

Rewritten 2026-11-30 after the contract amendment, from the same two explorer probes. The amendment only narrows the contract: no option before the git subcommand, no redirect except fd duplications, X24.469 flips, deny wording.

Short names: ST = .claude/hooks/shell_targets.py, PDC = .claude/hooks/prevent-destructive-commands.sh, EGW = .claude/hooks/enforce-git-workflow.sh, TH = .claude/hooks/test-hooks.sh, SG = .claude/hooks/fixtures/_harness/shell-guard.jsonl.

## Pattern to follow
- The position allowlist in `kit_cwd_rows` (ST:707-722). It accepts the kit as segment 0 with `kit_cwd_ok(self.start)`, or the kit as segment 1 after `cd_to_root(first)` joined by `&&`.
- The new form is a third position of the same kind, with no bash cwd model (decision of harness-prompts ship audits 4-5, docs/specs/harness-prompts.md:144-145).
- `cd_to_root` (ST:1470-1477) is the model for a literal-segment predicate: exact words, `has_live`, `is_glob`, `unhide`.

## Wiring points
- `Walker.note_kit` (ST:695-705) runs per segment while `self.top`. It numbers top segments with `self.seq` and keeps only segment 0 in `self.first = (words, after)` (ST:701-702).
- `self.after` is the connector that FOLLOWS a segment (ST:674, then `finish` at ST:675; the last segment gets None at ST:692).
- `kit_cwd_rows` is called at ST:624, and its row is appended to `self.rows`.
- The only consumer is PDC:793 (kind `kit-cwd` → slot `GUARD_ASK_Q`) and PDC:1044, a plain **deny** in every mode (comment at PDC:1038-1040). Its text ("put no loop, ';' or other command before it") must name the new allowed form.

## Reusable
- `has_live` (ST:2123), `is_glob` (ST:2147), `unhide` (ST:2127), `show` (ST:2139), `strip_prefixes` (ST:1304-1337), `kit_cwd_ok` (ST:1480), `cd_to_root` (ST:1470).
- Prefix words `!`, `time`, `command`, `env`, `exec`, `nohup`, `sudo`, `timeout`, `{` (ST:119-121) are stripped, so raw != stripped marks a wrapper (ST:704). Assignments: ASSIGNMENT (ST:136), stripped at ST:1312.
- Redirects go through `Walker.redirect` (ST:724); fd duplications (`>&`/`<&` with an fd or `-`) return early there.
- Fixture setups `kitwt` (TH:257-270: a real worktree, an `evil` copy, `copy`, a stale entry) and `kitwtrel` (TH:273-279). Row format: `id`, `verdict`, `command`, optional `cwd` (default `__PROJECT_ROOT__`), `setup`, `reason`. Runner: `run_shell_guard_cases` (TH:961-1003).

## Blast radius
- `note_kit`/`kit_cwd_rows` only (no other caller), plus the PDC:1044 deny text.
- SG kit-cwd rows X24.416-477 (SG:748-809). The next free ids are X24.485+ (X24.484 is the last).
- **X24.469** (SG:801, kitwt, root, `git status && bash .claude/hooks/test-hooks.sh`) flips deny → pass, per the amended AC.
- Texts stricter than the new rule, left as is (spec OUT):
  - CLAUDE.md:53;
  - .claude/commands/loop/orchestrate.md:24-27, :135;
  - .claude/agents/arbiter.md:19-21, verifier.md:41, reviewer.md:40.

## Live DB state
n/a

## External surface
n/a. Bash semantics relied on:
- an external program cannot change the parent shell's cwd;
- non-interactive bash does not expand aliases;
- Bash-tool calls do not persist functions or env, but cwd persists [Claude Code Bash tool description, read in session].

## Écarts avec la vue
aucun (the amended view states the deny, the X24.469 flip and the fixture-only change, each checked above).

## Traps (points of vigilance for the review)
- **Quote-blind words.** `tokens()` (ST:429-440, shlex posix) strips quotes and backslashes, so `"git"`, `'git'`, `\git` and `g"i"t` all give `git`. "Unquoted" needs a signal from the Scan flat text, not `seg.words`.
- **Raw word, not basename.** The verb uses `basename` (ST:748, ST:801). `/usr/bin/git` must break the chain.
- **Inner exec segments.** find/xargs inner commands call `finish` → `note_kit` with `self.top` still True (ST:979-983). Any new per-segment list is guarded by `self.inner == 0` (as `seg_count`, ST:761).
- **Structural segments.** `( )`, `{ }` and `f() {…}` close segments and consume `seq` (ST:674-679). An empty, structural or non-git segment breaks the chain. `function f`, `coproc` and the stripped prefixes are not plain.
- **Connectors.** Only `&&` counts. `&`, a newline, `;`, `||`, `|` and `|&` must each break the chain.
- **Options before the subcommand.** `-c core.pager=…`, `-c core.fsmonitor=…`, `-c alias.x='!sh'`, `--exec-path` and `--config-env` make git run an arbitrary program, which could write a planted kit script before it runs. EGW asks only for `.uploadpack`, `remote.*.fetch` and alias keys (EGW:1644-1650, :1726-1735). The contract now rules out every option before the subcommand. Check that the predicate reads `words[1]` as the subcommand and refuses a leading `-`.
- **Redirects.** `git show ref:f > .claude/hooks/x.sh && bash .claude/hooks/x.sh` must break the chain. `2>&1` and `>&2` do not. The predicate needs the segment's redirects, not only its words.
- **Git writes to kit files** (`git checkout <ref> -- .claude/hooks/x.sh && bash .claude/hooks/x.sh`). Same cwd, same file: not kit-cwd's threat. EGW KIT_SUBS (EGW:1159-1162) gates it in an installed project; in LoopKit kit_verdict is "-" (EGW:1607). Do not claim kit-cwd covers it.
- **The directory check stays.** `kit_cwd_ok(self.start)`, or the head `cd` target, still decides; cwd persists between Bash calls.
- **Closed holes stay closed** (SG rows):
  - X24.447-466 (cd, pipe, `;`, `||`), X24.457 (`!`), X24.461 (`ls && cd ROOT && bash`);
  - X24.463 (function), X24.464 (trap), X24.465 (source), X24.466 (BASH_ENV=), X24.467 (`$'cd'`), X24.468 (find -execdir), X24.470 (env -iC).
  - Passes kept: X24.462, X24.476, X24.477.
- **CDPATH.** `CDPATH=x cd <root> && …` has no row (docs/specs/harness-hardening.md:130). It is closed by `cd_to_root`'s two-word test; add a row.
- **Per-segment git guard untouched.** The kit-cwd exemption drops one row only. `git switch`, `restore` or `pull` in the chain still meet EGW.

## Open questions
1. Where does the predicate live and how does it get the quote signal? Proposed: a `git_plain(seg)` beside `cd_to_root`, reading the segment's raw flat text for quotes/backslashes on the program word, and the segment's redirect list.
2. Does a git segment with only `git` and no subcommand (`git && bash …`) count? Proposed: no; a subcommand word is required.
