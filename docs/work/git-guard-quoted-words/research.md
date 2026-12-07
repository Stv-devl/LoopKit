# Research: git guard reads quoted git words as data behind a known reader   (entry: docs/specs/git-guard-quoted-words.md)
Token profile: critical

G = `.claude/hooks/enforce-git-workflow.sh` (2712 lines), S = `.claude/hooks/shell_targets.py`,
F = `.claude/hooks/fixtures/_harness/git-guard.jsonl` (824 rows), T = `.claude/hooks/test-hooks.sh`.
Probe of record: `/tmp/claude-1000/s/602302404237/scratchpad/probe.py` (pipes each command into
the live hooks, `CLAUDE_PROJECT_DIR`=repo, on a temporary `probe/ask-recheck` branch off 187c70b, since deleted).

## Pattern to follow
- The kit-script exemption already exists and is the analogue: S `blank_kit_args` (S:2642-2670) blanks
  the quoted args of a kit-script call (`kit_call_index` S:2619-2641, `kit_path` S:1435-1440); G feeds it
  in as `BLANK` (G:125-136) and every raw regex reads `BLANK`, not `$COMMAND`. Verified live:
  `bash .claude/scripts/x.sh 'git add a.txt'` → `bash .claude/scripts/x.sh '_____________'`.
- The #40 pass narrowed the quoted-`$` rule to "only beside git" (`blank_has_live_special` G:2567-2600);
  G24.73 / G24.46 pin `grep -n 'add $b'` passing. Same family, same fixture block (G24.x).

## Wiring points
Decision layers in order (G):
- L0 early exit on `git|\bgh\b` in raw/NORM, G:110-123.
- L1 `BLANK` = `S --blank-kit-args "$COMMAND"`, G:125-136 (raw on helper failure, G:130-134).
- L2 `IS_COMMIT` = `\bgit\b[^|;&]*\bcommit\b` on BLANK, G:2072 → DENY on a protected branch (G:2078).
- L4 parser `parse_segments` (embedded python G:254-2001) on **`$COMMAND`, not BLANK**, G:2003-2029.
  `walk` G:1786-1856; `LOOSE_TOKEN = (^|[^A-Za-z0-9_])git[ \t]` G:371, set at G:1844-1846 and
  G:1852-1854 for **any program's** token → `GIT_LOOSE` global for the line (G:2013-2018, 1996).
- L5 floor when the parser is untrusted, G:2211-2230.
- L7 raw `\bgit\s+push\b` on BLANK → PUSH_REASON ask, G:2475-2476 (no tokens, no pipe awareness);
  force push G:2471, merge/rebase on protected G:2479.
- L8 PARSE_FAILED raw asks, G:2543-2552.
- L10 grammar ask: `grammar_uncertain` G:2603-2608 (GIT_LOOSE or `blank_has_live_special`) and
  `grammar_words` G:2558-2560 (`git($|[^A-Za-z0-9_])` G:2555 on BLANK and BLANK_NORM) →
  `grammar_strict` G:2645-2676 → "not a plain git call", G:2707.
- Pipelines are not modelled in G: `|` is a plain separator (G:270, `segments` G:415-425).
  S has `split_operators` (S:443) and a `piped` flag (S:581).

## Reusable
- S `blank_kit_args` / `kit_call_index` / `kit_path` — extend, do not rewrite.
- S reader lists: `READER_VALUE_SHORT` (S:221, grep/egrep/fgrep, rg…), `reader_long_role` (S:1238),
  `file_operands` (S:1197) — built for the secret-read scanner; option tables reusable for "which
  operand is the pattern".
- S `SHELLS` (S:127, adds ksh), `PYTHON` (S:135), wrapper set (~S:121-124: stdbuf, xargs, timeout),
  `EXEC_SHELL_OPTS` (S:148). G has its own `SHELLS` (G:269) and `PREFIXES` (G:267).
- Test runner `run_git_guard_cases` T:1010; filter `CWK_CASE_PREFIX=G24` (T:1028); per-case timeout 60 s.

## Blast radius
- One hook (G) + its helper (S). S is also used by `prevent-destructive-commands.sh` and other guards:
  any change to `blank_kit_args` semantics is shared — add a new mode rather than widening that one.
- Fixtures: F rows (128 pass / 575 ask / 111 deny / 10 allow); per-hook dir
  `.claude/hooks/fixtures/enforce-git-workflow.sh/` (99 files, no quoted-word rows).
- No existing row expects an ask for `grep … 'git add'`, unpiped `echo 'git push'`, `rg`, or `jq --arg`.
  Rows that must stay ask: G24.71 `echo 'git${IFS}commit' | sh`, G14.125 `echo add -A | xargs git`,
  G13.29 `bash -c 'git add …'`, G23.14, G24.10 `echo $(git commit -m x)`, G23.9, G24.60 trap,
  G24.11/55/58 eval, G24.74 su -c, G24.75 doas, G24.77 parallel, G24.78 script -c, G24.76 stdbuf,
  G25.x wrapped push/merge, G25.16 `timeout 5 grep git -C x push f`. Rows that must stay pass:
  G23.1-G23.7 kit-script args, G24.73, G24.46, G24.72, G14.26/66/67/126.
- No row for `perl -e` / `python -c` re-parse — the spec's acceptance list needs them added.
- CI: T runs in `.github/workflows/kit-ci.yml:55-56` (job timeout 45 min, kit-ci.yml:13);
  `test-workflow-contracts.sh` references the hook (:562, :1238, :1635) — names only.

## Live DB state
n/a — kit hook.

## External surface
n/a — bash/shlex semantics only, no third party.

## Measured (probe, feature branch, 187c70b)
| Command | Today | Layer (traced) |
| --- | --- | --- |
| `echo 'git push origin main'` | ask push | L7 G:2475 raw regex on BLANK |
| `grep -n 'git add' README.md` | ask grammar | LOOSE G:1852 → L10 |
| `rg -n 'git (add\|commit)' fixtures` | ask grammar | LOOSE → L10 |
| `grep -n 'git\|add' README.md` | ask grammar | `\` inside single quotes is "live" unconditionally G:2580 → L10 |
| `grep -n 'add[^"]*\$' …/git-guard.jsonl` | ask grammar | same G:2580 + `git-` of the **unquoted path** matches `grammar_word` G:2555 |
| `jq -cn --arg c 'git push origin main' … \| bash .claude/hooks/enforce-git-workflow.sh` | ask push | L7 (jq is no kit call, BLANK keeps it) |
| `python3 .claude/hooks/kit-health.py … --summary "the git commit passes"` | **pass** | already blanked |
| `python3 .claude/hooks/kit-health.py … --summary "env -S'git commit' passes"` | **pass** | already blanked |
| `python3 .claude/hooks/kit-health.py … --summary "git commit without \$ passes"` | ask grammar | `\`/`$` in double quotes live unconditionally G:2589 |
| `python3 /abs/LoopKit/.claude/hooks/kit-health.py … "the git commit passes"` | ask (deny on main via L2) | `kit_path` rejects absolute S:1438 |
| `bash .claude/scripts/x.sh 'git add a.txt'` | **pass** | already blanked |

## Écarts avec le contrat (Validation: moi — no `## Pour toi`, listed for the gate)
- mineur — Context table: `kit-health.py --summary "env -S'git commit' passes"` and
  `bash .claude/scripts/x.sh 'git add a.txt'` already pass; the original asks came from a `\$` inside
  the quoted summary and from a non-kit script (`bash /tmp/…/sec_probe.sh`). The kit-script part of the
  scope reduces to: a `\`/`$` inside a blanked kit argument, and absolute kit paths.

## Traps (points of vigilance for the review)
- The raw layers (L2 IS_COMMIT deny, L7 push ask, L8, L10 words) read BLANK; the parser reads `$COMMAND`.
  An exemption done in one place only leaves the other asking (case echo/jq → L7; grep → LOOSE).
- `GIT_LOOSE` is global for the line: exempting a reader's token must not clear it for another segment
  (`grep 'git add' f; sh -c 'git add -A'`).
- Pipes are not modelled in G: `echo 'git add -A' | sh`, `printf 'git push' | bash`, `grep … | xargs git add`,
  `jq -r … | sh` must keep asking — the exemption has to know the segment's downstream.
- `sed` executes with `e` / `s///e` and writes with `w`/`W`: `sed -n 'e git push' f` must keep asking.
- Python missing / parser untrusted (G:2211-2230, BLANK = raw): fail closed — the exemption must not
  exist in the floor path.
- A blanked span must never hide a real call: a reader option that runs a program (`rg --pre`,
  `grep` none, `jq` none, `sed e`) and command substitution inside double quotes (`"$(git push)"`).
- Kit-path matching on an absolute path must anchor on **this project's root**, never a basename or any
  `…/.claude/hooks/` (a nested or foreign kit copy).
- `g""it` obfuscation passes today by decision (ask-journal follow-ups, G:2536) — do not reopen.
- Shared helper S: widening `blank_kit_args` changes every guard that reads it; prefer a new flag.
- Header G:42-51, 64-76, 86-89 must be reworded (the backslash rule G:2580 is undocumented today).

## Open questions
1. Python missing or parser untrusted: should the reader exemption simply not apply (fail closed, the
   floor keeps asking)? Recommended: yes.
2. Where does the exemption live: (a) a new S mode `--blank-data-args` that blanks the quoted operands of
   an allowlisted reader whose segment is not piped into an interpreter (BLANK then covers L2/L7/L8/L10),
   plus the parser's LOOSE skipping the same segments; or (b) parser-only rows with the raw layers gated
   on them? Recommended: (a), it mirrors the existing kit-args blanking.
3. `echo`/`printf` downstream: pass only when the segment is last in its pipeline or pipes into another
   allowlisted reader (`echo … | grep`)? Recommended: yes — any other downstream keeps the ask.
4. Out-of-scope but adjacent: a `\` inside single quotes is inert in bash yet counts as live (G:2580).
   Narrow it to "beside git" like `$`, in this pass? Recommended: yes, it is the root of two measured
   cases and the same rule #40 already applied to `$`.
5. Absolute kit path: accept `<CLAUDE_PROJECT_DIR>/.claude/{hooks,scripts}/…` only (exact project root,
   resolved, no symlink escape)? Recommended: yes.
