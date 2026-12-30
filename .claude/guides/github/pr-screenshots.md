# GitHub agent: PR screenshots on `pr-assets`

Sent here by `.claude/agents/github.md` ("Rare procedures"). Its validation gate still applies.

Images never land on the work branch. They go as blobs on the orphan branch
`pr-assets`, under `<branch>/<sha7>/`, and only the `Screenshots run:` dir the
caller hands you is published. `kit-pr-assets.py` writes only
`refs/heads/pr-assets`, never pushes, and has no settings allow, so each call prompts
unless the session allows it.

**Publish**, after the ship commit (`--sha` is that commit's short sha):

1. `git fetch origin`
2. `python3 .claude/hooks/kit-pr-assets.py plan --dir <run dir> --branch <B> --sha <sha> --repo <owner/name>`
3. Show the image list and its URLs. **Ask** (`moi`). On a public repo the pushed
   images are world-readable: test data only. In `auto`, the image list is not asked:
   the recorded run is published as-is and listed in the PR body, whose review is the
   human control.
4. `python3 .claude/hooks/kit-pr-assets.py commit` with the same args, then
   `git push origin refs/heads/pr-assets` in that bare form: the git hook allows it on
   the pass's valid loop record when it creates `pr-assets` or fast-forwards it, and
   asks (`moi`) or stops the run (`auto`) otherwise.
5. `python3 .claude/hooks/kit-pr-assets.py section` with the same args, and hand
   the output back for the `Screenshots` block of `pr-body.md`.

Exit 2 is a refusal with its reason on stderr: report it, never retry around it.

**Clean up** when the PR is `MERGED`:

1. `git fetch origin`
2. `gh pr view <n> --json body -q .body > <scratchpad>/pr-<n>-body.md` (`<scratchpad>` is the
   session scratchpad dir, outside the project), then, alone in its own Bash call,
   `python3 .claude/hooks/kit-pr-assets.py drop --branch <B> --body-file <scratchpad>/pr-<n>-body.md`.
   The folders it removes are the ones the merged PR's body published, so a rebase or a squash at merge changes nothing.
3. Show the removed folders (`git show --stat refs/heads/pr-assets`). **Ask**, then
   `git push origin refs/heads/pr-assets`, then "Keeping local in sync" of `github.md`. This push asks:
   by the merge the pass's record is cleared, so no record allows it.

`drop` removes the images from the tip of `pr-assets` only: they stay in its git
history. `nothing to clean` means there is nothing to push. Never put any other image
host in a PR body.
