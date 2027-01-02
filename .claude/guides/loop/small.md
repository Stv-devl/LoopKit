# Loop branch: a small ticket, end to end

Sent here by `.claude/commands/loop/orchestrate.md` (Phase 0 step 1) and
`.claude/commands/loop/ship.md`.

## Pipeline

A resumed small handoff selects this branch first, then
branches on its `phase:` (`execute` → Phase 4, `review` → the review below,
honouring `review_status`: `fixes-done`, or a fix batch already landed, re-runs
only stages 1-2 once on the fixed findings, never a fresh judgment pass and never
a second fix batch (S7); `ship` → Phase 6). The branch skips Phase 0 steps 3-4, the board (small tickets are
off-board), Phase 0.5 (the session already runs in its worktree) and Phases 1, 2
and 3 (the spec, committed or sealed by its hash, is the validated contract); it replaces Phase 5 with the
review below. Run `.claude/scripts/small-plan.sh small-<name>` only when
`docs/work/small-<name>/plan.md` is absent, then execute that plan unchanged
(Phase 4). Run `kit-attempts.py` by path, without `--board/--unit`: exit 3
ejects. This branch asks the user nothing before `/loop:ship`'s merge go.

Review: stage 0 only for UI files; one reviewer for correctness, tests, security
and ui when applicable, then the three inline checks, one verifier, and one
implementer fix batch, each finding reproduced by a failing case first. Review
once more; a confirmed finding records
`python3 .claude/hooks/kit-attempts.py fail docs/work/small-<name>/plan.md review "<finding>"`
and ejects with `review FAIL: <finding>`. Before ship's commit run
`small-scope.sh <name>`; a refusal ejects. A judged S2 trigger writes
`S2 trigger: <kind>` and ejects.

Ejection triggers: a frozen test-first case that needs correcting, a path outside
`Files` needed, a size exemption needed, a judged S2 trigger, review `FAIL`, a
`small-scope.sh` refusal before the commit, a gate failed 3 times. Ejection
commits the work in progress on the branch, then writes `docs/work/small-<name>/ejected` with
the one-line reason, committed too unless git ignores it, stops, and
prints the reason, then `re-enter: /loop:spec` in the main tree (the small spec's
Objective, Files and Done when as the description), then only the removal, to run from
the main tree: `git worktree remove .claude/worktrees/small-<name>` with a versioned kit,
`python3 .claude/scripts/kit-track.py close small-<name> --ejected` when the worktree holds
`.claude/.kit-snapshot` (a bare removal would delete its documents). The branch stays as a
reference, never continued.

Phase 5 of `/loop:orchestrate`: (Small: replaced by the review of Phase 0 step 1.)

Its conclusion: (Small: no next feature; the
ship cleanup commands, then `/loop:small --status` in the main session.)

## Ship

For `Pipeline: small`, step 4 runs `small-scope.sh <name>` before the commit; a
refusal ejects. With a remote, push `feat/small-<name>` and open its PR on the
spec's `Base:` with `gh pr create --repo <owner/repo> --base <Base> --head feat/small-<name> --title "<title>" --body-file docs/work/small-<name>/pr-body.md`;
both ask once (a small pass has no loop record), then print the PR URL.
With no remote (items 1 and 2 are in `no-remote.md`): in item 1 of `4bis-local`, rebase onto the
spec's `Base:` branch. In item 2 of `4bis-local`, confirm `git -C <main-tree> branch --show-current` equals that Base and that no
main-tree loop is active; otherwise print `main tree on <x>, not <base>: merge later`.
Then merge with `git -C <main-tree> merge --ff-only feat/small-<name>`. The
`<main-tree>` is the first worktree from `git worktree list --porcelain`; the
merge asks through `enforce-git-workflow.sh` on main/master, through the default
permission prompt otherwise. In item 3 of `4bis-local` print, but do not run here, the cleanup:
with a versioned kit, `git worktree remove .claude/worktrees/small-<name>` and `git branch -d feat/small-<name>`;
on a kit-local ticket (the worktree holds `.claude/.kit-snapshot`), `python3 .claude/scripts/kit-track.py close small-<name>`
(`--merged` added once its PR reads `MERGED`), then the same `git branch -d`, both from the main tree's base branch.

Step 5 has no board line to move. Step 6 and the closing line print that cleanup,
then `/loop:small --status` to run in the main session, then `close this terminal`.

The last line of the turn: For a small ticket, print its cleanup, `/loop:small --status` to run in
the main session, then `close this terminal`.
