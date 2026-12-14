# Spec: whole-tree-staging
Token profile: economy
Validation: moi

## Objective
A kit-suites run leaves the real repository's index exactly as it found it: find what stages the whole tree (untracked files included) during a run, fix it, and make kit-suites fail if it ever happens again.

## Scope
- IN : reproduce (the real repo's index listing compared before/after a kit-suites run, and per suite to locate the culprit); fix the culprit suite(s) or script(s) — research found it is `install.sh` `ensure_gitignore`'s unquoted heredoc, whose backticked `git add .` runs in the installer's cwd on every install; a reproduction case in `test-install.sh`; a check in `.claude/scripts/kit-suites.sh` that fails the run (a red line, non-zero exit) when the repo's index changed during the run; a case in `.claude/hooks/test-kit-suites.sh` for that check.
- OUT : restoring the index automatically (a changed index is reported, never silently repaired); changing kit-fullset.py's fingerprint or kit-gate-route.py's scratch index (both already use a temporary GIT_INDEX_FILE); the github agent's staging.

## Data model
none

## Custom backend
NONE — kit suites and scripts only.

## Front surface
none

## Acceptance criteria
- [ ] The culprit is named with evidence (suite, line, and why it reaches the real repo's index).
- [ ] With an untracked file in the repo, a full kit-suites run leaves `git ls-files --stage` and `git status --short` identical before and after.
- [ ] `install.sh` run from inside a git repo leaves that repo's index unchanged, and the `.gitignore` it writes carries both comment lines whole (`` `git worktree remove` `` and `` `git add .` ``).
- [ ] kit-suites fails, naming the change, when a job modifies the repo's index during the run (a fixture proves it red).
- [ ] `kit-suites.sh` and `kit-lint.sh` green.

## Business logic to cover
- kit-suites detects any change to the real repository's index across a run.
- The fixed suite(s) never touch the real repository's index.
