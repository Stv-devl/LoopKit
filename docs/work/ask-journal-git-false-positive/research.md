# Research: Ask journal and git-guard false positive   (entry: docs/specs/ask-journal-git-false-positive.md)
Token profile: critical

Three explorers (ask emitters + doctor; journal leak; git guard), key claims re-read
on the main thread (kit-attempts.py:33-42, enforce-git-workflow.sh:2497-2525,
test-attempts.sh:1-20, hook-lib.sh:72-92).

## Pattern to follow
- Bash deny logger: `cwk_log_health_deny` `.claude/hooks/hook-lib.sh:143-153` —
  `CWK_HEALTH_LOG=0` off-switch (:145), root `${CLAUDE_PROJECT_DIR:-$PWD}` (:144),
  jq line `{ts, source:"hook:"+basename $0 .sh, event:"deny", reason, file:$FILE_PATH}`,
  `>> … 2>/dev/null || true`. The ask logger is its twin with `event:"ask"`.
- Python deny loggers, copied per file (no shared helper): `enforce-architecture.py:56-72`
  (source hard-coded, `file` always ""), `english-comments.py:65-81` (file = `CURRENT_PATH`).
- Journal test pattern: `run_kit_health_cases` `test-hooks.sh:8115-8145` — `mktemp -d`,
  `mkdir -p $tmp/.claude`, run, `jq select(...)` on `$tmp/.claude/.kit-health.jsonl`,
  a directory at the journal path forces the failure branch (:8142). A hook test must
  run with `CLAUDE_PROJECT_DIR=$tmp` and `CWK_HEALTH_LOG` unset (the harness `run_case`
  forces 0 at :559).
- Git-guard fixture: one JSON line in `.claude/hooks/fixtures/_harness/git-guard.jsonl`
  (`id`, `verdict`, `command`, optional `cwd`/`setup`, `reason` unless pass), runner
  `run_git_guard_cases` `test-hooks.sh:1010-1052`, filter `CWK_CASE_PREFIX`, run via
  `--drift-only` (:8654). Ids `G<group>.<nn>`.

## Wiring points — every ask emitter
| Hook | Emit point | Funnel | Deny journaled today? |
| --- | --- | --- | --- |
| prevent-destructive-commands.sh | `decide()` :53-66, `ask()` :72, `ask_or_block()` :747-752 (auto → deny :749) | yes | yes, :57 (file always "") |
| enforce-git-workflow.sh | `decide()` :127-141, `ask()` :147-159 (auto → `decide deny "auto mode — blocked stop:"` :156); Python heredoc returns `ask:`/`deny:` strings turned into calls | yes | **no** |
| protect-files.sh | `decide()` :84-96, `ask()` :98, one ask site :496 | yes | **no** (denies :260, :276) |
| enforce-architecture.py | `decide()` :133-146; ask only `done()` :153-155 when DEGRADED (reason = config note only) | yes | yes :137 |
| tdd-freeze-tests.sh | `notice()` :82-92: ask only when `CWK_CFG_DEGRADED=1`, else systemMessage | own fn | yes :71 |
| hook-lib.sh | `__cwk_exit` EXIT trap :74-91: ask (auto → deny) when a hook exits 0 undecided on a degraded config; outside every decide() | trap | no |
| shell_targets.py | `ask()` :1107-1108 only appends verdicts; printed as `ask\t…` in `--secret-reads` :2683-2686, consumed by prevent-destructive :260-283 → its own ask :1133-1134 | via prevent-destructive | — |
| addons/fastapi/hooks/tdd_py_lib.py | `_crash_envelope` :26-40 (excepthook, `os._exit(0)`), `_ask_if_undecided` atexit :139-147, `notice()` :1128-1146 | several | **no** (deny :1148-1165 unlogged) |
| addons/fastapi enforce-backend-layers.py :29-40, tdd-require-red-py.py :21-32, tdd-freeze-tests-py.py :42-53 | inline `_ask_on_crash` copies | per file | no |
No ask in: tdd-require-red.sh, english-comments.py, loop-record.py, no-any-type.sh,
no-forbidden-icons.sh, auto-approve-config.sh; addons/supabase has no hooks/.
No exit-code ask exists (exit 2 = block).

## Reusable
- `cwk_log_health_deny` body (copy into `cwk_log_health_ask`, or one
  `cwk_log_health <event> <reason>` with the deny name kept as a wrapper).
- `check_kit_health` `kit-doctor.py:1542-1618`: buckets at :1566-1576, `hook_deny`
  block :1590-1595 — an `elif source.startswith("hook:") and kind == "ask"` beside
  :1572 and a twin output block. Today an `ask` event falls through silently.

## Blast radius
- Writers listed in prose (update when a writer is added): kit-doctor.py:1547
  docstring, hook-lib.sh:140, enforce-architecture.py:57-58, english-comments.py:66-67,
  kit-attempts.py:34-36, kit-health.py:2-6, `.claude/commands/loop/review.md:225-230`.
- Machine lists: kit-doctor.py:976-980 `NON_HOOKS` (a new standalone .py under
  .claude/hooks not in settings.json must be listed, :1079 flags it); kit-track.py:38;
  PK54/PK55/PK60 in test-workflow-contracts.sh:1889-1944 (shell-write and
  settings.json rules for kit scripts).
- Installed projects: hooks reach them through install.sh; the journal is gitignored
  (test-install.sh:106,116).

## Journal leak (spec IN 3)
- **Active leaker: `.claude/hooks/test-attempts.sh`** (CI step kit-ci.yml:64, run from the
  repo root) → `kit-attempts.py log_health` :33-42, which **ignores `CWK_HEALTH_LOG`** and
  writes under `CLAUDE_PROJECT_DIR` else cwd; test-attempts.sh sets neither (lines 14-17,
  27, 63, 68-69; only :36 runs in scratch). 829 lines: `gate:tests first/second/third`
  (fixed ts 2026-08-28T10:0x), `pass`, `worktree`, `gate:boardgate one/two`; last
  2026-12-04T22:48:29Z.
- `kit-health.py` (review findings) has no switch either (LOG cwd-relative :20); its KH
  tests cd to tmp, so it does not leak today; its rows are real review findings.
- Hook-deny fixture lines (~950) are historical (last 2026-11-15): `run_case` now sets
  the switch (:559). Not reproduced by a current run.
- Not run by test-hooks.sh (kit-ci.yml:56-84): test-install, test-kit-doctor,
  test-small-lane, test-attempts, test-audit-surface, test-kit-track (sets the switch
  :159), test-gate-route, test-kit-lint, test-pr-assets, test-pr-body,
  test-workflow-contracts, test-rules-floor, test-measure. Only test-attempts was found
  writing the real journal.
- No test asserts "a kit test run leaves the real journal unchanged".

## Git-guard false positive (spec IN 4)
Call: `grep -nF '[[ "$msg" == "chore(pr-assets): add $branch "* ]] || return 1' /home/…/LoopKit/.claude/hooks/enforce-git-workflow.sh`
- `:108` continues because the text matches `git` (in the path).
- `grammar_decide` (:2576) → `grammar_triggered` (:2515-2525): no parsed git row for
  `grep`, so it falls to `grammar_uncertain && grammar_words`.
- `grammar_uncertain` (:2506-2510) is true: `BLANK` contains `$` (:2508).
- `grammar_word` (:2497-2498): `git($|[^A-Za-z0-9_])` has **no left boundary**, so the
  `git` of `enforce-git-workflow.sh` matches; `add` matches in the quoted `add $branch`.
- `grammar_strict` refuses a non-git call → ask at :2609.
- Each of the three conjuncts (`$`, `git`, `add`) is necessary (predicted from the code;
  the explorer's live replay was refused by the kit-cwd guard, not worked around).
- Designed behaviour: header :40-51, :63-67 ("fails closed on a raw word scan that reads
  through quotes"); `docs/work/git-grammar-segments/plan.md:155` (G24.12
  `git status && echo $HOME commit` must ask).
- Fixtures that must keep asking (quoted/wrapped git): G24.10, G24.11, G24.20, G24.37,
  G24.41, G24.43, G24.44, G13.13, G13.29, G14.125, G23.9, G23.13, G23.14, G24.12; dir
  fixtures 20-g1c, 27-g1j, 37-g2f, 52-h3b, 63-h7b. Must keep passing: G14.26, G14.126,
  G14.66, G14.67, G14.11/12/128, G13.21, G11.14, 70-h10a, 47-g4d.
- Related, out of scope: `IS_COMMIT` word match (:2028, :2034) denies `grep -n 'git commit' f`
  on main ("never commit on 'main'") — `docs/work/git-grammar-segments/follow-ups.md:5`.

## Live DB state
n/a

## External surface
n/a — Claude Code hook JSON contract already in use by every hook.

## Traps (points of vigilance for the review)
- An auto-mode ask turned deny (enforce-git :156, prevent-destructive :749, hook-lib :80)
  must be journaled as what was delivered (`deny`), never as `ask`, and never twice.
- A degraded-config `notice()`/trap path emits ask only when degraded: log only when the
  decision actually printed is `ask`, never on the allow/systemMessage branch.
- The ask logger must never change the decision or the exit code (best-effort, `|| true`,
  `except OSError`), and must honour `CWK_HEALTH_LOG=0`.
- fastapi `_crash_envelope` ends in `os._exit(0)`: atexit loggers never run there; log
  before the envelope is printed.
- Loosening `grammar_word` must not let a real git call through: `/usr/bin/git commit`,
  `/usr/lib/git-core/git-commit`, `bash -c 'cd x; git add -A'`, `eval`, `$(git …)`,
  `<(git …)`, `xargs git` keep their ask (fixture list above).
- `test-attempts.sh` fixes must keep its own assertions (they read scratch artifacts, not
  the journal).
- Every new journal writer updates the prose writer lists (Blast radius).

## Open questions
1. **Git fix shape.** Narrowest candidate: give `git` in `grammar_word` a left boundary
   that excludes word characters and `-` (so `enforce-git-workflow` stops matching while
   `/usr/bin/git`, `git-core/git-commit`, ` git`, `;git`, `"git` still match). Alternative:
   ignore path-like tokens entirely (riskier: `/usr/bin/git`). Take the narrow one?
2. **Deny journaling gap.** enforce-git-workflow.sh, protect-files.sh and the fastapi hooks
   journal no deny today. Add their deny line in the same pass (spec criterion "a denied
   call still appends exactly one deny line" then holds for every hook), or asks only?
3. **Auto-mode converted asks** — log as `deny` (what was delivered; matches
   prevent-destructive :749 today)?
4. **kit-health.py switch.** Give it the `CWK_HEALTH_LOG=0` switch too (no leak today), or
   leave it?
