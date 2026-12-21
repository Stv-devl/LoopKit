# Plan critic pass 1 — guard-holes (2026-12-20, raw report, not yet verified or routed)
completeness 72 · quality 50 · 4 Major (demonstrated) · 10 Minor

## Major
- F1 (quality, c) — Step 7 cannot turn G27.26/G27.27 green: walk() sets GIT_LOOSE for any token matching LOOSE_TOKEN `(^|[^A-Za-z0-9_])git[ \t]` (EGW:384, :1953-1955, :2097-2098, :2114-2119); the shlex token `git add` from `grep -c 'git add' log.txt` matches, so GIT_LOOSE=1 on the reproduction cases. Loosening blanket would open `echo $x | xargs sh -c 'git commit -m y'`. Closure: step 7 names exactly which loose source is tolerated (a LOOSE_TOKEN hit inside a quoted argument of a program that is not a shell, eval or wrapper, with no other loose cause); new pin `echo $x | xargs sh -c 'git commit -m y'` → ask, G24.14-G24.16/G27.37 unchanged, G27.26/27 → pass.
- F2 (quality, c) — G27.01-G27.05 and GA1 name files no setup creates (plain setup = src/x.ts only, test-hooks.sh:438-444; am_git :7414-7429). The add dry-run (EGW:737-741, :2336-2337) denies "could not confirm" before the grammar. Closure: a named setup (e.g. `nextjs`) creates the bracketed and mixed files in `$tmp/.feat`, GA1's tree creates its file; red at step 2 with 'not a plain git call', pass after step 3.
- F3 (completeness, b) — Criterion 2 neighbours mostly never reach the grammar: G27.08/09/11/15/17 → dry-run deny "could not confirm" (missing files), G27.16 → `hidden` deny. Nothing tests the qpath space/`\` exclusion or the `:(literal)` strip; no backtick case. Closure: each neighbour either reaches the grammar (setup creates `src/a b.ts`, `-x`; use `':(literal)src/../src/x.ts'`, `':(literal)-x'`) and asks, or is pinned to today's real deny; a backtick case exists; a wrong qpath (space allowed) or a missing literal strip turns at least one case red.
- F4 (completeness, a) — G24.08 `git status && git worktree add ../x` (git-guard.jsonl:726) expects 'not a plain git call' and has a worktree PARSED row: a ninth amended row. Closure: A2 and Q1 list G24.08 (nine rows).

## Minor
- F5 vigilance — PARSED rows carry no arguments (EGW:1866-1867, :516-519, :2332, :2584); a new column would spill into DESTR in `read -r … ADDV DESTR` loops. Step 5 needs another source for "first arg is add".
- F6 vigilance — reading scratchpad_dir in the same jq call as COMMAND (PDC:28): COMMAND may hold newlines; keep a separate jq.
- F7 vigilance — PDC runs `set -e` (PDC:9; hook-lib.sh:74-98): an unguarded `$(cd -- "$v" && pwd -P)` failing exits 1 = non-blocking error, guard skipped. Guard every cd with `||`.
- F8 interpretation — macOS: /tmp → /private/tmp; "physical strictly under /tmp/" rejects every scratchpad (SGT:2223 compares realpath('/tmp')). Compare against realpath of /tmp.
- F9 vigilance — the real 651f0772 command held `\$\(` inside the single-quoted git text: the inert rule keeps asking on it; G27.26 is not its exact reproduction and Pour toi over-promises.
- F10 vigilance — CWK_CASE_PREFIX filters only run_git_guard_cases (test-hooks.sh:1043, :9431, :9667-9670); a targeted run needs the unit selector.
- F11 interpretation — G27.40 expects deny for `bash -c "git commit -m $m"`; criterion 7 says ask, Q4 does not cover it; G14.85 (`git commit -m $x` → ask, git-guard.jsonl:206) suggests ask.
- F12 vigilance — quoted brackets without `:(literal)` stay a git glob pathspec (`git add 'src/[ab].ts'` stages several files); in spec scope, record a case.
- F13 vigilance — criterion 3 names `-c`; SP1 tests only `--config`.
- F14 vigilance — step 10 does not register run_guard_holes_auto_cases in UNITS (test-hooks.sh:9431).

## Critic's notes
- No hole found in the quoted-path class or the scratchpad check as written; the real risk is F1.
- Q2, Q3, Q4, A1 justified; A2/Q1 undercount (F4).
