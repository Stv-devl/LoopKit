# Research: git guard catches a push or merge behind an unread wrapper   (entry: docs/specs/git-guard-wrapped-push.md)
Token profile: critical

H = `.claude/hooks/enforce-git-workflow.sh` (2666 lines, base = branch feat/ask-journal-git-false-positive, 0dd4ab0).
F = `.claude/hooks/fixtures/_harness/git-guard.jsonl`. T = `.claude/hooks/test-hooks.sh`.

## Pattern to follow
- `fallback_rows` (H:1893-1924) already emits `?fb-add` (ADD_SUBS) and `?fb-flags` / `?fb-cap`
  (commit/switch/checkout) for a git call the walker did not read. It skips global options before
  the subcommand (H:1905-1906: `while seg[j].startswith("-"): j += 2 if seg[j] in WITH_VALUE else 1`),
  so `git -C . push` reaches `sub = "push"`. A `?fb-push` / `?fb-merge` row is the same shape.
- The ask loop already turns a `?fb-flags` / `?fb-cap` row into an ask before effective_sub
  (H:2451-2455) — the place for the new branches.
- The plain push path: walk → parse_git (H:1673) → row with FORCE from `is_force` (H:1727, H:422-430)
  → ask loop H:2459-2462 (`FORCE==1` → `FORCE_REASON`, then `PUSH_REASON`).
- The plain merge path: ask loop H:2492-2494 `dir_protected "$DIR"` → `merge_reason "$SEG_BRANCH"`;
  text rule H:2445 `git\s+(merge|rebase)` + `on_protected_branch` (H:226-228, cwd branch).

## Wiring points
- Fallback call sites: H:1953 (shlex failed: `fallback_rows + raw_rows(adds_only)` + UNPARSABLE),
  H:1957-1959 (`state["unread"]` → `?unread` row + `fallback_rows(text)` on the WHOLE text),
  H:1960-1962 (capped >50 segments, `strict=True`).
- `?unread` is set at H:1839-1840 (a bare `git` / `*/git` token after a program walk() does not
  unwrap: timeout, sudo, xargs, stdbuf, flock with git as its own token…) and H:1763 (nested parse error).
- Row columns: `SUB DIR ALIAS_CFG FORCE FLAGS ADDV DESTR` (H:1755-1756). fallback_rows hard-codes
  `{base}\t0\t0` (DIR = cwd base, FORCE = 0, no `-C` applied).
- Deny-pass loop H:2196-2213: H:2199 denies `?fb-add`, H:2200 skips `?unread`/`?fb-flags`/`?fb-cap`;
  an unknown `?fb-push` would fall through to effective_sub there.
- Ask-pass loop H:2449-2495: H:2456 `continue` for empty/UNPARSABLE/?unread/?fb-add; a new `?fb-*`
  must be handled before H:2463 effective_sub, else the alias asks (H:2464-2472) fire with a wrong text.
- Reasons: `PUSH_REASON` H:170, `FORCE_REASON` H:171, `merge_reason()` H:192,
  `on_protected_branch` H:226-228, `dir_protected` H:231-235.
- PARSE_FAILED path H:2496-2500 already asks on any `push|send-pack|merge|rebase` word.
- Pass's own push allow: `record_allow` H:2279-2361, exact anchored text
  `^git (-C /abs )?push -u origin <branch>$`, runs before the text asks; a wrapped or compound
  command never matches, and a plain push never sets `unread` → no interference.

## Reusable
`fallback_rows` option skipper, `is_force` (H:422), `PUSH_REASON`/`FORCE_REASON`/`merge_reason`,
`on_protected_branch`/`dir_protected`, `WITH_VALUE` (H:254). Nothing to rewrite.

## Blast radius
- Row format read only by H (grep: no other hook parses `?fb-`/`?unread`).
- H line 2 `# cwk-guard-api: 6` is sed-edited by test-install.sh:755 (IN37) — keep intact.
- `PROTECTED_BRANCHES` line of H touched by project_config.py:629 and test-install.sh:439-628 — keep.
- test-workflow-contracts.sh (562, 613, 1238, 1635) runs H as GIT_HOOK — full suite covers it.
- Header lines to keep truthful: H:62-63 ("wrappers that take options … are not unwrapped; the
  whole-text rules decide them"), H:241-242 (fallback adds `?fb-add`/`?fb-flags` only).

## Verdicts today (traced, explorer + main-thread read of H:1836-1844, 1950-1963, 2441-2500)
| Command | Branch | Today | Why |
| --- | --- | --- | --- |
| `timeout 120 git -C . push origin feat/x` | feature | pass | `?unread` only; text rule H:2441 needs `git\s+push` |
| `sudo git --no-pager push` | feature | pass | same |
| `xargs git -c a=b push` | feature | pass | same |
| `stdbuf -oL git -C /r send-pack x` | feature | pass | send-pack in no text rule |
| `timeout 5 git -C . merge feat/x` | main | pass | H:2445 needs `git\s+(merge|rebase)` |
| `timeout 5 git -C . log`, `sudo git status` | any | pass | no git write |
| `timeout 120 git push` (no global option) | feature | ask (PUSH) | H:2441 |

## Live DB state
n/a

## External surface
n/a — git CLI semantics only (`git [global options] <subcommand>`): `-C`, `-c`, `--git-dir`,
`--work-tree`, `--namespace`, `--config-env`, `--exec-path`, `--attr-source` take a value
(WITH_VALUE, H:254-255) `[01-stack.md: n/a, in-repo constant]`.

## Traps (points of vigilance for the review)
- fallback_rows scans words, not command position: `timeout 5 grep git -C x push f` or
  `timeout 5 echo git -C . push` would now produce a push row → a new ask on a read-only line.
  (Unquoted `echo git push` is already asked by H:2441 today.)
- fallback_rows runs on the WHOLE text once any segment is unread: in `git push -u origin x && timeout 5 git status`
  the walked push and a fb push both ask — same reason, harmless, but the record allow is exact-text
  anyway.
- A fb row's DIR is the cwd base, not the `-C` target: a merge check must decide whose branch is
  "protected" (Open question Q1).
- FORCE must be computed in the fallback (rows hard-code 0); `is_force` ignores `--mirror`,
  `-d/--delete` — same as the plain path, unchanged.
- The deny-pass loop (H:2200) must skip the new rows, or effective_sub runs on `?fb-push`.
- The new ask branches must sit before effective_sub in the ask loop (H:2456-2463).
- `flock x -c 'git -C . push'` (git inside one quoted token) goes to `loose`, not `unread`
  (H:1841-1843): PARSED is emptied (H:1980-1986) and only the grammar word test runs — not covered
  by fallback rows (Open question Q3).
- No merge-on-main fixture exists in F (only G20.002, pass, ff-only on a feature tree): the new
  fixtures need a `cwd: __MAIN_TREE__` with commits (on_protected_branch requires HAS_COMMITS).
- Keep `# cwk-guard-api: 6` and the PROTECTED_BRANCHES line untouched.

## Open questions
- Q1. A wrapped merge/rebase with `-C <dir>`: is "protected" judged on the cwd branch (as the text
  rule H:2445 does) or on the `-C` target's branch (as the walked row does via `dir_protected`)?
  Proposal: apply `-C` in the fallback like parse_git does and use `dir_protected` on that dir,
  falling back to the cwd branch when the dir cannot be read.
- Q2. Should the fallback push/merge row require `git` to be in a command position (after a
  wrapper word) to avoid the `grep git -C x push` false positive, or accept it as a rare extra ask?
  Proposal: accept (fail-closed, same as fb-add today), pin it in the header.
- Q3. `flock x -c 'git -C . push'` / `sudo sh -c 'git -C . push'` (git inside a quoted script
  behind a wrapper): in scope or follow-up? Proposal: follow-up (the quoted-span Minors already list
  that family); this pass covers git as its own token.
