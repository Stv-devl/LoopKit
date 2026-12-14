# Research: whole-tree-staging   (entry: docs/specs/whole-tree-staging.md)
Token profile: economy

Probes run inline on the main thread: per-suite reproduction, then a GIT_TRACE run.

## Root cause (reproduced, with evidence)
- Per-suite run on the real repo, staged-file count after each: test-attempts 0, test-audit-surface 0, test-fullset 0, test-gate-route 0, **test-kit-doctor 3** (backlog.md, the new spec, the untracked docs/work/nextjs-ci/pr-body-main.md), later suites unchanged.
- `GIT_TRACE` over test-kit-doctor.sh: two bare `git worktree remove` then `git add .`, 2 ms apart, each right after an install run (trace lines 134-135, 353-354). No suite line issues them.
- Source: `install.sh:722` `ensure_gitignore()` writes the `.gitignore` block with an **unquoted** heredoc `cat >> "$gi" <<EOF`. Two comment lines in it hold backticks: install.sh:754 "…il bloque `git worktree remove`." and install.sh:757 "…qu'un `git add .` ne les liste même pas.". Bash runs both as command substitutions while building the heredoc, **in install.sh's cwd**: `git add .` stages that directory's whole tree (untracked included), and the written `.gitignore` loses both commands from its comments.
- Introduced by 093c262 (pr-screenshots, the `git worktree remove` line) and 65facf8 (P1 git allow grammar, the `git add .` line).
- The heredoc needs `$GITIGNORE_MARK` (its first line), so a plain `<<'EOF'` is not enough as is.
- test-kit-doctor.sh:260 runs `install.sh "$KP"` with cwd = the kit repo, hence the kit repo's index. test-install.sh runs installs too but from cwd = ? (its installs ran without staging in the per-suite probe? it was not in the probe set; the background kit-suites run includes it).

## Impact beyond the suites
- Every user install that writes this block (a new `.gitignore` block, first install or an upgrade adding the mark) runs `git add .` in the user's cwd, typically their project: the whole tree is staged, untracked files included, **before** the same block adds `*.pem`, `*.key`, `credentials.*` to `.gitignore` — such files present in the project get staged.
- Installed `.gitignore` comments are truncated in every target installed since 093c262/65facf8.

## Pattern to follow
- Quoted heredocs elsewhere in the kit (`<<'EOF'`, e.g. test-kit-suites.sh:322). Write the mark with `printf '%s\n' "$GITIGNORE_MARK"`, then `cat <<'EOF'` for the literal block.
- test-kit-suites.sh fixtures: `new_tree`, `put_stub`, `seal_tree`, `run_runner`, `want_line`, `want_rc` (test-kit-suites.sh:253-365) for a runner case.

## Wiring points
- install.sh:715-762 `ensure_gitignore`.
- kit-suites.sh: `ROOT` (line 18), the job loop (176-200), the summary line (202) and exit (203).

## Reusable
- test-kit-suites.sh tree fixtures; test-install.sh scratch dirs.

## Blast radius
- Other unquoted heredocs: test-pr-assets.sh:215 (`K12_ROWS`, holds `$U` on purpose, no backticks) — not affected. install.sh:722 is the only unquoted heredoc holding backticks.
- Tests reading the installed `.gitignore` text: none assert those two comment lines today (they would have caught the truncation).
- kit-suites guard: a commit or stage made by the user *during* a background run would also trip it (ship runs the gate to completion before the github agent commits; the background run during review sees no staging by the loop).

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- The fix keeps `.gitignore`'s content byte-identical except the two restored comment phrases (mark first, same lines, same order).
- No other heredoc in shipped code expands backticks or `$(…)` in literal text.
- The guard compares the real repo's index before/after (e.g. `git ls-files --stage -z` hash), reports and fails; it never repairs.
- The guard must not trip on test-kit-suites.sh's own fixture trees (they are other repos, ROOT is the runner's tree).
- Reproduction first: the install case must be red on current install.sh.

## Open questions
1. The guard's scope: index only (`git ls-files --stage`), or index + `git status --porcelain` (a suite writing a tracked file in the real tree)? (recommended: index only — the defect class here; a worktree write check is a separate, noisier guard)
2. The impact on already-installed projects (EcoCrew): staged files and truncated `.gitignore` comments. Fix forward only (the next reinstall rewrites nothing in an existing block) or also note it in the install output / ADAPTATION? (recommended: fix forward; tell the user to check `git status` in EcoCrew; no migration)
