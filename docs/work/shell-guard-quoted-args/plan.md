# Plan: the shell guard reads a kit script's quoted argument as data (K3)   (entry: docs/specs/shell-guard-quoted-args.md · research: docs/work/shell-guard-quoted-args/research.md · design: n/a)
Token profile: critical
Base: d6c6642

## Skips
- DB: SKIP, no database.
- Backend: SKIP, kit tooling.
- Front: SKIP, no screen.
- INTERFACE: SKIP, no user surface.
- Test-first TS/Python layers (`05-testing.md`): none. The kit's hook suites are its tests.
- Every new case is written and observed red against the current hooks before the code it proves, as in every kit pass.

## Write chain (sequential)
1. **RED, every case:**
   - the BK cases (a new `run_blank_kit_args_cases` in `test-hooks.sh`, registered in its runner list);
   - the G23 rows (`git-guard.jsonl`);
   - the X46 rows (`shell-guard.jsonl`);
   - AM91–AM96 (`test-hooks.sh`).

   Run `test-hooks.sh` and record which fail. Expected red, because the base has no `--blank-kit-args`: every BK case (the base resolver prints `#end` rows, not the expected text), plus G23.1–G23.7, G23.18, G23.20, X46.1, X46.5, X46.7, AM91 and AM93. Every other row is a pin that must already be green on the base.
2. **GREEN, the helper:** `blank_kit_args(command)` and the `--blank-kit-args` mode in `.claude/hooks/shell_targets.py`. The BK cases go green.
3. **GREEN, the git hook:** `enforce-git-workflow.sh` computes `BLANK` (contract below). The G23 rows and AM91/AM92/AM94/AM95/AM96 go green.
4. **GREEN, the shell guard:** `prevent-destructive-commands.sh` computes `BLANK` with the same helper and the same validation. The X46 rows and AM93 go green.
5. **Gates (AC7):** run the full `test-hooks.sh`, `test-workflow-contracts.sh`, `.claude/scripts/kit-lint.sh` and `test-rules-floor.sh`, each alone.
6. **Docs:** in `docs/work/pr-human-body/follow-ups.md`, K3 is marked shipped (one line).

## Parallel lots (inside this track, same tree)
none: fully sequential (`test-hooks.sh` and the helper are shared).

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: the kit's Bash PreToolUse guards. No other pass touching them runs beside this one.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/shell_targets.py | Edit | `blank_kit_args()` plus the `--blank-kit-args <command>` mode |
| .claude/hooks/enforce-git-workflow.sh | Edit | `BLANK` computed once and validated; the listed checks read it |
| .claude/hooks/prevent-destructive-commands.sh | Edit | `BLANK` for `SECRET_RE`, the raw floors and the source-write segment regexes |
| .claude/hooks/test-hooks.sh | Edit | `run_blank_kit_args_cases` (BK), AM91–AM96, the stale-helper tree |
| .claude/hooks/fixtures/_harness/git-guard.jsonl | Edit | G23 rows |
| .claude/hooks/fixtures/_harness/shell-guard.jsonl | Edit | X46 rows |
| docs/work/pr-human-body/follow-ups.md | Edit | K3 marked shipped |

Permission widening: none

## Contracts

### `python3 -I -B <hooks dir>/shell_targets.py --blank-kit-args <command>` (exactly 3 argv)
- **Success:**
  - stdout is the blanked command, followed by `\n#blank-end\t<n>`, where `<n>` is the character length of `<command>`;
  - exit 0.
- **Failure:** exits 3 and prints nothing, when either holds:
  - the command cannot be read (an unterminated quote, an open `$(` or backtick, a heredoc);
  - the command holds the two-character sequence `$'` or `$"` anywhere, quoted or not (ANSI-C or locale quoting). The helper's scanner does not read those as bash does, so one appearing anywhere could shift its quote tracking for every later segment (Q4, F1).
- **The caller's validation (Q1).** `BLANK` is used only when all of the following hold:
  - the exit is 0;
  - the last line is exactly `#blank-end\t<n>`;
  - `<n>` equals `${#COMMAND}`;
  - the text before that line has length `${#COMMAND}`.

  Anything else means `BLANK="$COMMAND"`: a stale resolver printing `#end\t0`, a crash, a missing file. The guard API stamp is unchanged, because no row contract changes. The validation replaces it for this mode.

### The blanking rule
- **Segments.** The top level is split at unquoted `;`, `&`, `|`, `&&`, `||`, newline, `(`, `)` and backtick (Q3).
- **A kit-call segment.** A segment is one when its words, after quote removal, read as either:
  - word 0 is a kit path (normpath under `.claude/hooks/` or `.claude/scripts/`);
  - word 0 is `python3` or `python` (optionally followed by exactly `-I`), or `bash` or `sh`, and the next word is a kit path.

  The kit path's basename must not be `loop-record.py`. A kit segment is left whole (nothing in it blanked) when it holds an unquoted `$(`, backtick, `<(` or `>(` anywhere (Q3).
- **Which quoted spans are blanked.** In a kit-call segment, only **outermost** quoted spans after the kit path are candidates. A quoted span that is the operand of an unquoted redirection (`>`, `>>`, `>|`, `<`, `<<<`, `&>`, `n>`) is a redirect target, not an argument, and is never a candidate (arbiter correction 1). The contents of a double-quoted span are never re-scanned for inner spans (Q3). A candidate is blanked only when:
  - its contents hold whitespace, and
  - it is single-quoted, or it is double-quoted with no `$`, backtick, backslash or `<(` in its contents (AC3 as written).
- **What blanking does.** Each character of the contents becomes `_`. Quotes, length, unquoted text, other segments, separators and single-word quoted arguments are unchanged.

### `enforce-git-workflow.sh`
- **Where.** `BLANK` is computed right after the fast exit at line 105, so a call holding no `git`/`gh` never runs python. The helper path comes from the hook's own directory (`$(dirname "${BASH_SOURCE[0]}")`, since this hook has no `HOOK_DIR`) and is called through `python3 -I -B`, as the other hooks do (the file is not executable).
- **Read from `BLANK`:**
  - `IS_COMMIT` (1978) and sign/attribution (1989-1993);
  - `gh_scan`'s input (2016) and the `ATTRIBUTION_RE` match on the gh write (2079-2080);
  - the untrusted floor's `text` (2099);
  - the PR ask regex (2328) and `gh_write_ask`'s text (2355-2366);
  - comment (2372), force push (2376), push (2380) and merge/rebase (2384);
  - the PARSE_FAILED fallbacks (2437-2445);
  - `grammar_triggered`, which receives `BLANK` and a NORM computed from `BLANK` (Q2).
- **Kept on `$COMMAND`:**
  - `parse_segments` (220);
  - `record_allow` (2219);
  - `grammar_strict` (2505);
  - the fast exit (105) and `NORM` for `worktree_kit_check`.

### `prevent-destructive-commands.sh`
- **Where.** `BLANK` is computed before line 72 (the first raw floor), from the hook's own directory (its `HOOK_DIR` is defined only at 220, so the same `dirname` form is used), with the same validation.
- **Read from `BLANK`:**
  - `SECRET_RE` and its `<`, `--env-file` and `. ./.env` siblings (197-212);
  - the raw floors 72, 78, 151, 272, 277, 282, 287 and 292;
  - the segment loops whose raw regex is `SRC_WRITE_RE` (483) or the PY redirect (447), iterating `cwk_segments "$BLANK"`.
- **Kept on `$COMMAND`:**
  - the resolver call (kit-cwd, the secret walker, runs, writes);
  - `--release` (975) and `LOOP_RECORD_RUN_RE` / `HEAD_RE` / `CLEAR_RE` (981-999);
  - the recursive-rm, find, frozen-test, vitest -u, eslint/formatter and codegen segment checks.

## Test plan (gate: decided by the arbiter before EXECUTE)

### Test-first: none
No `utils`/`mapper`/`repository`/`services` file and no `tests/services`. The kit cases below are written red first (step 1).

### Kit suites

#### `test-hooks.sh`, `run_blank_kit_args_cases`: the helper
Each case runs `python3 -I -B .claude/hooks/shell_targets.py --blank-kit-args '<input>'` and compares the exit code and the stdout byte for byte. `<E>` stands for `\n#blank-end\t<n>`, where `<n>` is the input's length as computed by the test with bash's `${#input}`, independent of the helper.

**Core behaviour**
- **BK1**
  - input: `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md review "reason with gh pr create"` (96 characters)
  - output: `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md review "________________________"` + `<E>`, exit 0
- **BK2**
  - input: `.claude/scripts/case-hash.sh 'U2 git push title'`
  - output: `.claude/scripts/case-hash.sh '_________________'` + `<E>`
- **BK3**
  - input: `python3 -I .claude/hooks/kit-health.py finding --dim tests --verdict minor --summary "gh api call"`
  - output: `python3 -I .claude/hooks/kit-health.py finding --dim tests --verdict minor --summary "___________"` + `<E>`

**Business rules**
- **BK4**
  - input: `python3 .claude/hooks/kit-attempts.py fail x review "a b" && gh pr create --title "t t"`
  - output: `python3 .claude/hooks/kit-attempts.py fail x review "___" && gh pr create --title "t t"` + `<E>`
- **BK5** (each input prints itself unchanged + `<E>`):
  - `python3 .claude/hooks/kit-attempts.py fail x review "a $(gh pr create) b"`
  - `python3 .claude/hooks/kit-attempts.py fail x review "a ${HOME} b"`
  - `python3 .claude/hooks/kit-attempts.py fail x review "a \" b"`
  - `python3 .claude/hooks/kit-attempts.py fail x review "a <(gh api x) b"`
- **BK6** (a live expansion leaves the whole kit segment unchanged; each prints itself + `<E>`):
  - `` python3 .claude/hooks/kit-attempts.py fail x review `bash -c 'gh pr create --base main'` ``
  - `python3 .claude/hooks/kit-attempts.py fail x review "$(bash -c 'gh pr create --base main')"`
  - `python3 .claude/hooks/kit-attempts.py fail x review $(echo 'gh pr create x') "a b"`
- **BK7:** `python3 .claude/hooks/kit-audit-surface.py follow-ups ".env"` prints unchanged + `<E>`.
- **BK8:** `echo "gh pr create now"` prints unchanged + `<E>`.
- **BK9:** `python3 .claude/hooks/loop-record.py --release "a b"` prints unchanged + `<E>`.
- **BK10:** `bash -c "git push origin"` and `python3 -c "x y"` each print unchanged + `<E>`.
- **BK11:** `echo ".claude/hooks/kit-attempts.py fail x "` prints unchanged + `<E>`.
- **BK12:** `python3 -X utf8 .claude/hooks/kit-attempts.py fail x review "a b"` prints unchanged + `<E>`.

**Edge cases**
- **BK13:** `python3 .claude/hooks/kit-attempts.py fail x review "a b` exits 3 with empty stdout.
- **BK14**
  - input: `python3 .claude/hooks/kit-attempts.py fail x review "a; gh pr create"`
  - output: `python3 .claude/hooks/kit-attempts.py fail x review "_______________"` + `<E>`
- **BK15:** `` (empty) prints `` + `\n#blank-end\t0`, exit 0.
- **BK16:** `python3 .claude/hooks/kit-attempts.py fail x review $'x\' y' ; gh pr create --base main #'` exits 3 with empty stdout (Q4).
- **BK17:** `echo $'x\' y' ' ; python3 .claude/hooks/kit-attempts.py fail x review ' ; gh pr create --base main #'` exits 3 with empty stdout (F1: the `$'` sits outside the kit segment).
- **BK18:** `python3 .claude/hooks/kit-attempts.py fail x review "a b" > "out x.md"` prints `python3 .claude/hooks/kit-attempts.py fail x review "___" > "out x.md"` + `<E>`. The redirect target is not blanked.
- **BK19:** `bash .claude/scripts/case-hash.sh 'U2 a b'` prints `bash .claude/scripts/case-hash.sh '______'` + `<E>` (6 `_`).
- **BK20:** `python .claude/hooks/kit-attempts.py fail x review "a b"` prints `python .claude/hooks/kit-attempts.py fail x review "___"` + `<E>`.
- **BK21:** `python3 -I -B .claude/hooks/kit-attempts.py fail x review "a b"` prints itself unchanged + `<E>`. Only exactly `-I` is accepted, so anything else fails closed.

#### `git-guard.jsonl`, G23 (the git hook, moi)
Rows use the G22 columns. `cwd` is `__FEAT_TREE__` unless named. `reason` is the substring checked.

**Reproduction** (the K3 bug)
- **G23.1** `pass`: `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md review "reason with gh pr create --base main"`. Red on the base: ask "acts on a pull request".

**Core behaviour.** Each row is `pass` and red on the base. The command is a kit-attempts reason naming:

| Row | Named in the reason | Base verdict | cwd |
| --- | --- | --- | --- |
| G23.2 | `git push origin main` | ask "pushes to a remote" | default |
| G23.3 | `gh api repos/x` | ask "writes to GitHub" | default |
| G23.4 | `gh issue create` | ask "writes to GitHub" | default |
| G23.5 | `gh pr comment 3` | ask "posts a public comment" | default |
| G23.6 | `git merge main` | ask "integrates into" | `__MAIN_TREE__` (C2) |
| G23.7 | `git commit -m x` | deny "never commit on" | `__MAIN_TREE__` (Q2: after the fix, `grammar_triggered` reads `BLANK`, so no grammar ask) |

- **G23.18** `pass`, red on the base with ask "writes to GitHub": `.claude/scripts/case-hash.sh 'U2 gh api title'` (C4).

**Business rules** (pins, green on the base and after)
- **G23.8** ask "acts on a pull request": `python3 .claude/hooks/kit-attempts.py fail x review "$(gh pr create --base main)"`
- **G23.9** ask "pushes to a remote": `` python3 .claude/hooks/kit-attempts.py fail x review "`git push origin x`" ``
- **G23.10** ask "acts on a pull request": `python3 .claude/hooks/kit-attempts.py fail x review "x y" && gh pr create --base main`
- **G23.11** ask "pushes to a remote": `python3 .claude/hooks/kit-attempts.py fail x review "x y"; git push origin x`
- **G23.12** ask "writes to GitHub": `python3 .claude/hooks/kit-attempts.py fail x review "x y" | gh api repos/x`
- **G23.13** ask "acts on a pull request": `echo "gh pr create --base main"`
- **G23.14** ask "pushes to a remote": `bash -c "git push origin x"`
- **G23.15** ask "acts on a pull request": `` python3 .claude/hooks/kit-attempts.py fail x review `bash -c 'gh pr create --base main'` `` (Q3)
- **G23.16** ask "acts on a pull request": `python3 .claude/hooks/kit-attempts.py fail x review $'x\' y' ; gh pr create --base main #'` (Q4)
- **G23.19** ask "acts on a pull request": `echo $'x\' y' ' ; python3 .claude/hooks/kit-attempts.py fail x review ' ; gh pr create --base main #'` (F1, a pin: it fails only if the helper blanks the span)
- **G23.20** `pass`: `python3 .claude/hooks/kit-attempts.py fail x review "gh pr create body had Co-Authored-By"`. Red on the base: deny "attribution line in a gh body (inline)" (arbiter correction 3).
- **G23.21** ask "acts on a pull request": `python3 .claude/hooks/kit-attempts.py fail x review "réponse a b" && gh pr create --base main`. A pin on the non-ASCII length check: it asks whether the counts match or not (arbiter correction 4, F4).

**Edge cases**
- **G23.17** ask "acts on a pull request": `python3 .claude/hooks/kit-attempts.py fail x review "gh pr create` (an unterminated quote, the raw line kept).

#### `shell-guard.jsonl`, X46 (the shell guard, moi)
**Reproduction**
- **X46.1** `pass`: `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md review "the .env check read credentials"`. Red on the base: deny "secret file".

**Business rules**
- **X46.2** deny "secret file": `python3 .claude/hooks/kit-audit-surface.py follow-ups ".env"` (pin).
- **X46.3** deny "secret file": `python3 .claude/hooks/kit-attempts.py fail x review "a b" && cat .env` (pin).
- **X46.4** deny "secret file": `bash -c "cat .env"` (pin; the verb `bash`, `.env` followed by `"`). If the base gives another verdict, the row records the base verdict and its reason, and the change is noted in `## Gate` before GREEN.
- **X46.5** `pass`: `python3 .claude/hooks/kit-attempts.py fail x review "chmod 777 and dd of=/dev/sda"`. Red on the base: deny "Writing directly to devices" (the dd floor at 277 fires first).
- **X46.6** deny "chmod 777": `chmod 777 x` (pin).
- **X46.7** `pass`: `python3 .claude/hooks/kit-attempts.py fail x review "wrote > src/a.ts by mistake"`. Red on the base: ask "TypeScript".
- **X46.8** deny "loop-record": `python3 .claude/hooks/loop-record.py --release "x y"` (pin).

**Edge cases**
- **X46.9** deny "secret file": `python3 .claude/hooks/kit-attempts.py fail x review "$(cat .env) x"` (pin).
- **X46.10** deny "chmod 777": `echo $'x\' y' ' ; python3 .claude/hooks/kit-attempts.py fail x review ' ; chmod 777 x #'` (F1, a pin decided only by the raw floor).
- **X46.11** deny "secret file": `python3 .claude/hooks/kit-attempts.py fail x review x < "my .env"` (a pin: a redirect target stays visible to `SECRET_RE`, arbiter correction 1).

#### `test-hooks.sh`, AM91–AM96 (auto mode, `am_tree` with an auto record)
- **AM91:** G23.1's command in auto gets no deny. Red on the base: deny "auto mode — blocked stop:".
- **AM92:** G23.8's command in auto gets a deny opening `auto mode — blocked stop:` (pin).
- **AM93:** X46.1's command in auto passes. Red on the base: deny "secret file".
- **AM94:** G23.10's command in auto gets a deny opening `auto mode — blocked stop:` (pin).
- **AM95:** G23.9's command (backtick) in auto gets a deny opening `auto mode — blocked stop:` (pin, C4).
- **AM96: the stale helper (Q1).**
  - Setup: a scratch copy of `.claude/hooks/` in which `shell_targets.py` is the base file (`git show d6c6642:.claude/hooks/shell_targets.py`).
  - Pin, green on the base and after: `gh pr create --base main` still asks "acts on a pull request" in moi through the copied git hook, and `chmod 777 x` is still denied "chmod 777" through the copied shell guard (F2). That command is decided only by the raw floor at prevent-destructive-commands.sh:282, so a caller that accepted the stale output would fail it. `cat .env` could not show this: the secret walker denies it on its own.
  - Fail-closed pin (green on the base and after, F5): G23.1's command through the copied git hook keeps the base ask (fail closed), not a pass.

### Expected values' sources
- Verdicts: the contract's acceptance criteria, and the deny/ask texts quoted in research (enforce-git-workflow.sh:2329, 2369, 2373, 2381, 2385, 1985; prevent-destructive-commands.sh:212, 282).
- BK outputs: hand-counted literals (BK1: 24 `_`, BK2: 17, BK3: 11, BK4: 3, BK14: 15), never computed by the helper.

## Vigilance (carried from research)
- **Live expansions.** No `$(`, backtick, `${` or `<(` inside double quotes is ever blanked, and a kit segment with an unquoted `$(`, backtick, `<(` or `>(` is left whole. Cases: BK5, BK6, G23.8, G23.9, G23.15, X46.9.
- **Raw readers.** `record_allow`, `grammar_strict` and `parse_segments` read `$COMMAND`, never `BLANK`; only `grammar_triggered` reads `BLANK`. Checked with a grep of the diff.
- **Kit call by program word.** A kit call is identified by its program word, never by a substring: BK11.
- **Per segment.** Blanking is per segment, and a real call after the kit call keeps its decision: BK4, G23.10-12, X46.3.
- **Fail closed.** An unterminated quote, `$'`/`$"`, a helper failure or a stale helper all mean the raw line: BK13, BK16, G23.16, G23.17, AM96.
- **Interpreter programs.** `bash -c`, `sh -c`, `eval` and `python3 -c` are never blanked: BK10, G23.14, X46.4.
- **Single-word quoted operands.** They stay visible to `SECRET_RE`: BK7, X46.2.
- **gh scanners.** `gh_scan` and `gh_segments_write` read `BLANK`, and a quoted `;` does not cut a segment: BK14.
- **Out of scope.** `LOOP_RECORD_RUN_RE` and `--release` stay on the raw command: BK9, X46.8.
- **One helper.** Both hooks call the same helper; no blanking regex is copied into bash.
- **Guard API stamp.** The stamp is unchanged. The helper's `#blank-end` validation replaces it for this mode, and `prevent-destructive-commands.sh:236-239` still reads the same API.
- **Plan-critic pass 1 Minors (review checks):**
  - the AC7 gates are run in step 5 (C3);
  - `.claude/scripts/*` and the backtick form in auto have hook-level rows, G23.18 and AM95 (C4);
  - a function named `python3` defined in the same command can run the blanked argument. This is a known limit of the careless-agent threat model, and the review checks that it is not reachable without a contortion (Q5);
  - a quoted multi-word redirect target in a kit segment may lose the specific TS deny text, but must keep a deny (Q6);
  - every expected value is a literal (Q7);
  - every AM case is written in step 1, so it is observed red or recorded as a pin (Q8);
  - every G23 pin is checked as a pin, not as coverage of the raw readers (Q9);
  - the kit set is every path under `.claude/hooks/` and `.claude/scripts/` except `loop-record.py`. The review checks that none of them runs its argument as a command (Q10);
  - pass 2 F4: the length check must count the same unit on both sides. Python counts code points; bash `${#COMMAND}` counts bytes under LC_ALL=C. The review checks that a non-ASCII reason fails closed at worst, and is not a fail open;
  - the invocation is `python3 -I -B` with the path from the hook's own directory; BLANK is computed after the git fast exit; the runner is registered (Q11).

## Acceptance criteria (carried from the entry artifact)
- [ ] `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md review "reason with gh pr create --base main"` gets no pull-request ask and no `auto mode — blocked stop` deny, in moi and in auto.
- [ ] The same holds for a quoted reason naming `git push`, `gh api`, `gh issue create`, `gh pr comment` or `git merge`, passed to a kit script (`kit-*.py` or `.claude/scripts/*`).
- [ ] A command substitution, backtick, `<(` or `${` inside a double-quoted kit-script argument is still read: `"$(gh pr create …)"` and `` "`git push`" `` still ask in moi, and are denied in auto.
- [ ] A real call after the kit script still asks: `kit-attempts.py … "x" && gh pr create …`, `; git push` and `| gh api …`.
- [ ] A quoted argument of a non-kit command (`echo "gh pr create"`, `bash -c "git push"`) keeps today's decision.
- [ ] `loop-record.py` calls keep today's decision, including a quoted `--release`.
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint and the rules floor.

## Plan critic
- pass 1: completeness 70, quality 48. Q1 Critical; C2, Q2, Q3 and Q4 Major (confirmed by the verifier); C1 refuted (bash does not run `<(` inside double quotes, and the rule now excludes it anyway, per AC3 as written). Rewritten: Contracts (helper output and validation, rule cuts and exclusions), Write chain, Test plan.
- pass 2: completeness 86, quality 60. The 5 pass-1 findings are fixed. New: F1 Major (a `$'` outside the kit segment shifts quote tracking) and F2 Major (AM96's shell half could not fail), both confirmed by the verifier. Narrowed rewrite: `$'`/`$"` anywhere means exit 3; BK17, G23.19 and X46.10 added; AM96's shell probe is `chmod 777 x`. F3's base verdicts were corrected; F4 went to Vigilance.
- pass 3: completeness 93, quality 86. F1 and F2 are fixed. F5 is a Minor (an AM96 label), corrected.
- surviving blockers: none

## Gate
- 2026-11-29: Contract as written (the user's Contract gate go). Kit release: go (the user's).
- 2026-11-29, arbiter round 1: 4 corrections, applied:
  - redirect targets are never blanked (BK18, X46.11);
  - BK19-BK21;
  - G23.20;
  - G23.21.
- 2026-11-29: arbiter go (round 2). No frozen case amended; no permission widening.
- amended (review R1): BK22-BK24, G23.22, X46.12 added — a dq span with an unclosed `${` → exit 3
- amended (review R1 round 2): BK25-BK26, G23.23, X46.13 added — any quote or backslash inside a dq `${…}` → exit 3 (BK27 dropped)
- amended 2026-11-30 (review round 3 closure, user go): BK27 added, observed red on its 4 inputs — a line holding `$(`, a backtick, `<(`, `>(`, `$[` or `((` anywhere is returned unchanged (closes R1-in-region, N1-N4)
- Open questions, answers taken (Contracts):
  - Q1: only quoted arguments holding whitespace are blanked.
  - Q2: a kit call is recognised by its program word (`python3`/`python` with optionally exactly `-I`, `bash`, `sh`, or a kit path as argv0), except `loop-record.py`.
  - Q3: one helper, `shell_targets.py --blank-kit-args`, with `#blank-end` validation and a raw-line fallback.
  - Q4: the checks listed under Contracts read BLANK. `record_allow`, `grammar_strict` and `parse_segments` stay raw.
  - Q5: the pins are the G23, X46 and AM rows marked "pin".
