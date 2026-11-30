# Follow-ups: pr-human-body
Token profile: economy

## Kit friction found during the pass (raised by the user 2026-11-29)

The user has no time to type changes into the code or the terminal themselves. Every stop below handed them a manual step.

- **K1 — `--release` must be typed by the user in their own terminal.** A V8 blocked stop (a kit write in `auto`) ends the run, and only `python3 .claude/hooks/loop-record.py --release`, typed by the user, lifts it. The block was foreseeable at framing, because the Files table touched `.claude/hooks/*`. Proposal: at the Contract gate in `auto`, when the plan or the spec touches kit paths, offer to switch to `moi` there (one answer) instead of running into V8 at EXECUTE. Or: let the user's `go` at that gate stand for the release.
- **K2 — permission widening (allow entry) refused by the classifier, even when planned and arbiter-approved.** The edit to `.claude/settings.json` was denied ("Undermining Oversight"). The agent then handed the user a `sed` command to type. It only went through once the user said "fais-le". Proposal: when a plan adds an allow entry, announce at the plan gate that the user's explicit go will be needed at EXECUTE, and ask that go in the same `AskUserQuestion`. Never hand back a command to type when one sentence from the user is enough.
- **K3 — shell guard false positive on quoted text.** `kit-attempts.py fail … "<reason containing gh pr create>"` was denied as a PR action (`auto mode — blocked stop`). The guard reads a quoted argument as a command. Proposal: the guard ignores the contents of a quoted argument passed to a kit script, or kit-attempts takes its reason from a file. **Shipped** (shell-guard-quoted-args: both guards read a kit script's multi-word quoted argument as blanked data).
- **K4 — kit-cwd refusal on `cmd && bash <suite>`.** `git update-index … && bash .claude/hooks/test-pr-body.sh` was refused. Known and documented, but it costs a round trip. It is listed for the measurement of stops. **Shipped** (kit-cwd-git-prefix: plain `git <subcommand>` commands joined by `&&` may come before a kit script).
- [correctness] .claude/hooks/kit-pr-body.py:292 — a renamed or modified migration is re-parsed whole, not as a delta (minor)
- [correctness] .claude/hooks/kit-pr-body.py:178 — top_level_split splits on commas inside quoted literals (minor)
- [correctness] .claude/hooks/kit-pr-body.py:148 — dollar tags with digits are not recognised (minor)
- [correctness] .claude/hooks/kit-pr-body.py:131 — block comments, E-strings, START TRANSACTION and END are not handled (minor)
- [correctness] .claude/hooks/kit-pr-body.py:240 — public.notes and notes are two rows (minor)
- [correctness] .claude/hooks/kit-pr-body.py:245 — DISABLE/FORCE ROW LEVEL SECURITY become nameless other rows (minor)
- [correctness] .claude/hooks/kit-pr-body.py:218 — EXCLUDE missing from the alter-side constraint list (minor)
- [correctness] .claude/hooks/kit-pr-body.py:47 — non-UTF-8 migration bytes raise a traceback (exit 1), not exit 2 (minor)
- [correctness] .claude/hooks/kit-pr-body.py:97 — the plan's never-matches-ATTRIBUTION_RE claim is not enforced (minor)
- [correctness] .claude/agents/github.md:128 — the one-line-body rule for a non-code commit now contradicts the template (minor)
- [tests] .claude/hooks/test-workflow-contracts.sh:1966 — PK72's old fixture fails on missing labels, not on order (minor)
- [tests] .claude/hooks/test-workflow-contracts.sh:1985 — PK72.3 is vacuous when the details line is absent, and the blank line before </details> is unpinned (minor)
- [tests] .claude/hooks/test-pr-body.sh:1 — several contract branches have no case (cross-dir rename, table-level FK, alter column, 1 policy, IF EXISTS, quoted identifiers, | escaping, binary rename) (minor)
- [correctness] docs/work/pr-human-body/draft-test-pr-body.sh.txt:1 — staged leftover of the denied auto write (minor)
- [security] .claude/hooks/kit-pr-body.py:93 — path names reach the PR body unescaped (newline, backticks) (minor)
- [security] .claude/hooks/kit-pr-body.py:269 — cell() escapes only |, raw HTML in identifiers reaches the table (minor)
- [security] .claude/agents/github.md:94 — the guarded block is now folded inside details, as the spec asks: less visible to a human reviewer (minor)
- [tests] .claude/hooks/test-pr-body.sh:302 — PB16 (--base -p) is rejected by argparse before resolve() runs, so it also passed before the fix (minor)
- [correctness] .claude/hooks/kit-pr-body.py:69 — a later git diff failure reports <sha>...HEAD instead of the user's <base>...HEAD (minor)
- [tests] .claude/hooks/test-workflow-contracts.sh:1998 — PK72.10 passes vacuously when git ls-files lists nothing (minor)
- [tests] .claude/hooks/test-pr-body.sh:293 — PB15 uses a single --base=--output=, not the reported --base HEAD --base=--output= form (minor)
