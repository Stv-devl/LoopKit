# Research: the shell guard stops reading a kit script's quoted argument as a command (K3)   (entry: docs/specs/shell-guard-quoted-args.md)
Token profile: critical

## Pattern to follow
- **Quote-aware scanning already exists. It is the base to reuse, not a new parser.**
  - `.claude/hooks/shell_targets.py` has the `Scan`/`region()` pre-scan (245-345). It tracks single quotes, double quotes, `$(…)`, backticks and heredocs.
  - `HIDE`/`unhide`/`hide_path` (~103, 2127-2139) mark quoted metacharacters. `has_live` (2123) detects a live `$`, backtick, `$(` or `$((`.
  - `enforce-git-workflow.sh`'s `strip_comments` (337-360) is a quote-aware character scanner.
  - `gh_scan` (1981-2037) already treats "a separator inside quotes is text" (2018).
- **Kit-script identification already exists.**
  - `shell_targets.py` `kit_path` (1428-1433) is a word whose normpath starts with `.claude/hooks/` or `.claude/scripts/`.
  - `kit_shape` (1457) applies when the kit path is the command, or the first operand of a python/shell verb.
  - `note_kit` (695-705) and `kit_cwd_rows` (707-722) enforce the kit-cwd rule.
  - A kit-script run produces no rows (`runs_script`, 889-890), so the secret walker already ignores its arguments.
- **Test feeds.**
  - `.claude/hooks/fixtures/_harness/shell-guard.jsonl` goes through `run_shell_guard_cases` (test-hooks.sh:961). The last id is X45.01.
  - `git-guard.jsonl` goes through `run_git_guard_cases` (1010), with a `setup` field.
  - The AM family covers auto mode: `am_tree` 6295, `am_mode` 6357. The last id is AM90, at 7814.
  - The existing pin X9.16 (shell-guard.jsonl:126) shows that a quoted `>` in a kit-attempts reason already passes.

## Wiring points
- PreToolUse Bash, in order (settings.json:142-156):
  1. `prevent-destructive-commands.sh`;
  2. `enforce-git-workflow.sh`.
  - Both fail closed with onFailure block.
- Auto: every bash-side `ask()` becomes `deny "auto mode — blocked stop: …"` (enforce-git-workflow.sh:131-143, guard `cwk_auto_mode` at hook-guarded.sh:590; prevent-destructive-commands.sh:225-226). A false positive is therefore a blocked stop, not a click.
- The git hook decides first-match, in this order:
  - deny pass: 1978-2147;
  - `record_allow`: 2218-2300;
  - `worktree_kit_check`: 2305-2327;
  - ask pass: 2328-2445;
  - `grammar_decide`: 2536.

## Reusable
- Reuse `shell_targets.py`'s quote scanner, the `kit_path` / `kit_shape` identification and `has_live`. Do not write a second tokenizer. `cwk_segments` (hook-lib.sh:256) splits on separators but never blanks.

## Blast radius
Raw-line checks a quoted kit-script argument triggers today, verified by the explorers.

**enforce-git-workflow.sh, all on raw `$COMMAND`:**

| Line | Check | Decision |
| --- | --- | --- |
| 1978 | `IS_COMMIT` (`\bgit\b[^\|;&]*\bcommit\b`) | feeds the next two rows |
| 1984-1985 | commit on a protected branch | deny |
| 1989-1993 | signing, attribution | deny |
| 2076-2080 | `gh_scan` drops quote characters, so a quoted `gh` sets `GH_WRITE`; plus `ATTRIBUTION_RE` | deny "attribution line in a gh body (inline)" |
| 2329 | `gh … pr (create\|merge\|…)` | ask (the K3 cause) |
| 2336-2369 | `gh_segments_write` splits even inside quotes; `gh issue\|release\|repo\|api` | ask |
| 2373 | `gh … comment` | ask |
| 2377 / 2381 | force push / push | ask |
| 2385 | merge/rebase on a protected branch | ask |
| 2437-2445 | only when `PARSE_FAILED` | ask |

Not touched by quotes: the python parser `tokens()` (369-375, shlex posix). A quoted `git push` is one token, so no git call is seen. But `walk` (1752-1754) recurses into a token holding `$(` or a backtick, so a live substitution is still parsed as a real call.

**Must keep reading the raw command:**
- `record_allow` (2219: `push_form`, `assets_form`, and `pr_form` with its `--title "[^"$`\\]*"`);
- `grammar_strict` (2505: `commit_form` `-m "[^"$`\\]+"`);
- `parse_segments` (220).

Blanking any of them loosens an allow (a title holding `$` would match `pr_form`) or breaks one (`commit_form` needs one or more characters).

**prevent-destructive-commands.sh:**

| Line | Check | Decision |
| --- | --- | --- |
| 205-212 | `SECRET_RE` on the raw line: `\bpython3\b[^\|;&]*\.env…`, not anchored | deny |
| 72 / 78 | `git worktree remove --force`, `rm -r … worktrees` | deny |
| 151, 272-292 | `rm -rf` with no target, mkfs, dd, `chmod 777`, `>/dev/sd`, fork bomb | deny |
| 981 | `LOOP_RECORD_RUN_RE` | deny (OUT of scope, stays raw) |
| 483 | `SRC_WRITE_RE` on a raw segment: a quoted `"> src/a.ts"` | ask |

The explorer's measured example: `kit-attempts.py fail … "the rm -rf docs check and .env read and > out"` is denied today at 212 (secret). Without `.env` it passes.

The segment checks use `cwk_segments`, which is quote-aware for separators: recursive rm (110-148), `find -delete`, frozen-test rm, `vitest -u`, PY and TS writes.

**Consumers:** the kit prompts that pass free text to a kit script are:
- `kit-attempts.py fail … "<reason>"` (orchestrate.md:120, 196; review.md:254);
- `kit-health.py finding --summary "<one line>"` (review.md:230);
- `.claude/scripts/case-hash.sh '<title>'` (plan.md:198).

`kit-track.py` and `small-*.sh` take no free text.

## Live DB state
n/a

## External surface
n/a: bash and python stdlib `shlex` behaviour is already pinned by the existing tests.

## Écarts avec la vue
- **mineur** — "les tests par regex sur toute la ligne (gh pr, gh issue/api, comment, git push)": they are not only asks. There are also denies, on a commit on a protected branch (1984-1985) and on an attribution line after a quoted `gh` (2080).
- **mineur** — "prevent-destructive-commands.sh … même masquage si ses regex refusent aussi ce cas — hypothèse": confirmed. `SECRET_RE` (205-212) denies a quoted `.env` in a kit-script reason. The raw floors at 72/78/151/272-292 and `SRC_WRITE_RE` (483) can also fire.

## Traps (points of vigilance for the review)
- **Live expansions stay readable.** Blanking must never hide a live `$(`, backtick, `<(` or `${` inside double quotes. `walk` (1752) and `has_live` (2123) must still see them.
- **Exact forms read the raw command.** `record_allow` (2219), `grammar_strict` (2505) and `parse_segments` (220) keep the raw `$COMMAND`. A blanked `--title "…"` would loosen `pr_form`.
- **Identify a kit call by its program word, never by a substring.** A kit path inside a quoted title must not blank the title (`kit_shape`, not a grep).
- **Blank per segment.** `kit-attempts.py "x" && gh pr create …`, `; git push` and `| gh api` keep their ask. Only the kit segment's quoted contents are blanked.
- **Fail closed.** An unterminated quote, an unreadable line or a helper failure falls back to the raw line, never to a blanked one.
- **Interpreter programs are not data.** `bash -c "…"`, `sh -c`, `eval` and `python3 -c` keep being read: their quoted text is a program.
- **A quoted path is not a reason.** A kit script may take a path argument (`kit-audit-surface.py follow-ups <path>`). Blanking a quoted single-word path would hide a `".env"` operand from `SECRET_RE`, the only floor left since the walker ignores kit-script arguments.
- **`gh_scan`'s `GH_WRITE` (2076) must read the blanked text.** Otherwise a quoted `gh` plus an attribution-looking reason still denies.
- **`gh_segments_write` splits inside quotes (2336).** It must read the blanked text too, or a quoted `;` still cuts a segment.
- **Out of scope, stays raw:** `LOOP_RECORD_RUN_RE` (981) and the `--release` literal (975).
- **Parity.** The two hooks must blank identically: the same helper, never two copies.

## Open questions
1. **Which quoted arguments are blanked: all of them, or only multi-word ones?**
   - The question: blank every quoted argument of a kit-script call, or only those holding whitespace? A path is one word; a reason is several.
   - Proposed: only quoted arguments holding whitespace. A single-word quoted argument stays visible, so `SECRET_RE` still catches `".env"`.
   - What settles it: whether any kit script reads a file from a multi-word argument. None does (kit-attempts reason, kit-health summary, case-hash title).
2. **Which program words make a kit call?**
   - The question: which shapes count as the call?
   - Proposed: a kit path as argv0, or `python3`, `python`, `bash` or `sh` (optionally with `-I` for python) followed by a kit path, as `kit_shape` defines it.
   - Out of the proposal: any other interpreter flag (`python3 -X …`) is not a kit call for blanking, which fails closed.
3. **Where is the blanked copy produced?**
   - Proposed: one function in `shell_targets.py`, called by both hooks, printing the blanked command on stdout. On a non-zero exit, the caller keeps the raw line.
   - In `enforce-git-workflow.sh`, the raw-line checks of the deny and ask passes read it (1978-1993, 2076-2080, 2329-2385, 2437-2445). The three exact-form readers keep `$COMMAND`.
4. **Which checks of `prevent-destructive-commands.sh` read the blanked copy?**
   - Proposed: `SECRET_RE` (205-212), the raw floors 72/78/151/272-292, and `SRC_WRITE_RE` / redirect regexes on the kit segment.
   - Not changed: `LOOP_RECORD_RUN_RE`, and the kit-cwd rule (which already works on tokens).
5. **Which script carries the regression pins?**
   - The question: does an existing kit-script argument hold, by design, text the guard must still see?
   - Proposed: no. The pins are the K3 example and one row per listed command. They are added in `shell-guard.jsonl` / `git-guard.jsonl` (X46.x, G22.x) and as AM91+ for auto.
