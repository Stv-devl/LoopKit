# Spec: small-anywhere — `/loop:small` works in every project layout, and the Contract gate offers a fresh session
Token profile: economy
Validation: moi

## Objective
`/loop:small` can dispatch, run and close a small ticket in a project that keeps the kit and
its docs out of git and holds its code under `frontend/src` and `backend/app` (EcoCrew), and the
Contract gate offers `/clear puis go` when the context is already large.

## Context
Trial of 2027-01-01 in EcoCrew (PR #131, two French strings): `/loop:small` refused, so the
change took the full light pass, about $5.6 at API prices. Three blocks, each enough on its own:
1. `small-dispatch-check.sh` refuses a kit-local project, since a bare worktree holds no kit.
   `kit-track.py fork|close` already solves this for `/loop:tracks`; small was left out of
   `docs/specs/local-kit-tracks.md`.
2. The lane commits `docs/specs/small/<name>.md` as the branch's first commit, then reads it back
   from git (`small-dispatch-check.sh`, `small-scope.sh`, `--status`). EcoCrew ignores `docs/`.
3. `small-paths.sh` accepts only `src/*`; its foundations and the dirty check of
   `small-dispatch-check.sh` are `src/`-only too.

Same trial: the context was near 220k tokens at the Contract gate, above the 200k threshold, and
nothing offered a fresh session. The existing `Contexte` question (`/loop:plan` step 7,
`/loop:interface` step 5) is `moi` only; not supervised in `auto`, the loop never asks. The
Contract gate is the user's last stop before `auto` starts, so the question belongs there.

## Scope
- IN :
  - **Kit-local dispatch.** On a kit-local project, small forks and closes through
    `kit-track.py`, with the kit present in the worktree, and `--status` offers the matching
    closing command instead of a bare `git worktree remove`.
  - **Spec outside git.** When `docs/` is ignored, the lane finds the ticket's spec, its base and
    its state without a spec commit, and still detects a spec edited after the go.
  - **Paths by project root.** Small accepts the files of each declared front-end root
    (`app_roots`; `src` when none is declared) and of each declared Python server root
    (`server_roots` with the `fastapi` block), with their tests. The foundations of every root stay refused.
  - **Python tickets.** The lane knows the backend's layers, its test files, its test-first
    folders and its run-once commands.
  - **Contract gate.** In `auto`, not supervised, `restart: yes`: the same `AskUserQuestion`
    carries one more question, header `Contexte`, options `continuer` and `/clear puis go`.
  - The prompts and guides that describe small and this gate say the same thing as the scripts.
- OUT :
  - Any other reminder to clear: no line at the end of `/loop:ship`, no warning at the start of a
    pass, no change to the existing `moi` questions nor to the supervised restart.
  - The false git and GitHub prompts (`cd` then a read-only git call, `gh api` in read): own
    spec, `git-read-asks` on the board.
  - The other defects of the trial: false `orphaned`, Contract gate text over the question limit,
    `jq` coverage probe, import-only edit on a frozen file, `declared-rewrite` ids.
  - The S2 triggers (schema change, authorization, payment, destructive data, new dependency, new
    screen), the limit of six paths and the limit of three tracks: unchanged.
  - Supabase functions and Next.js server roots in small.
  - Versioning the kit or `docs/` in EcoCrew. Installing the kit there and filling its
    `app_roots` happen after the merge, on the user's go.

## Data model
none

## Custom backend
NONE — kit tooling only (bash and Python scripts, prompts, guides).

## Front surface
none

## Acceptance criteria
- [ ] On a fixture project that ignores `.claude/` and `docs/`, a small ticket goes from dispatch
      to a worktree that holds the kit and the spec, with a clean `git status` in both trees.
- [ ] In that worktree, the plan is generated from the spec, and the scope check answers `ok` on a
      diff limited to `Files`, `scope drift` on any other path, and `spec edited` when the spec
      changed after the go.
- [ ] On that fixture, each of the four `--status` states is recognised, and the closing command it
      offers removes the worktree without `--force` and brings `docs/work/small-<name>/` back.
- [ ] The four `frontend/src/features/agent-chat` paths of PR #131 pass the path check when
      `frontend/src` is declared; `frontend/src/lib/*`, `frontend/src/main.tsx`,
      `frontend/src/routes/*` and `frontend/src/providers/*` are refused as foundations.
- [ ] A backend ticket made of a service under `backend/app` and its test under `backend/tests`
      passes; the same ticket without its test is refused; migrations, `backend/app/core/*` and the
      app's entry point are refused.
- [ ] A path under no declared root is refused, and the message names the setting to fill.
- [ ] A project that versions the kit, with its code in `src/`, gets the same verdicts and the same
      dispatch as today: the existing cases of `test-small-lane.sh` pass unchanged, except those
      that assert the kit-local refusal.
- [ ] A change under any declared root of the main tree makes the dispatch refuse as dirty.
- [ ] The Contract gate carries the `Contexte` question only when `restart: yes`, `supervised: no`
      and the mode is `auto`. With an unknown size or below the threshold, nothing is added.
- [ ] On `/clear puis go`, the contract go, the branch and the `auto` record are in place before the
      turn ends; the fresh session resumes the same feature after `go`, still in `auto`, and no
      passed gate is asked again. Without a board line, the full resume command is given instead.
- [ ] Manual trial in EcoCrew after the merge and the install: one real small ticket reaches its PR
      through `/loop:small`, then is closed. Not a condition for this pass to ship.

## Business logic to cover
- Kit-local detection choosing the fork and the close, and a failed fork leaving nothing behind.
- Finding a ticket's spec, base and state with and without a spec commit; an edited or deleted
  spec; a failed dispatch.
- The path rules: each root, its foundations, its tests, a path outside every root, an empty or
  unreadable configuration (refused, never accepted by default).
- The layer of a Python file and the test file it requires.
- The list of tickets in flight and the overlap refusal in both layouts.
- The condition that adds the `Contexte` question.
