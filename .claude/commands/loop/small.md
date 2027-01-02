---
description: Dispatch a bounded small ticket into its own worktree
argument-hint: [small change description or --status]
---

# /loop:small — one bounded change, one merge

## Process

1. If `$ARGUMENTS` is `--status`, run the status report below, then stop.
2. Research inline, read-only: the files the description names, their tests, their direct imports, their base branch and the local conventions. No fan-out. Its traps become the spec's `Vigilance`.
3. Judge the S2 triggers on the description **and** this research, one line each: schema change, critical trigger (`11-token-budget.md`: authorization, payment, destructive data), new dependency, or new screen (a change to an existing screen is fine). A hit proposes `/loop:spec`; do not dispatch it here.
4. Draft the small spec using the template, in the session, not on disk. Run `.claude/scripts/small-paths.sh <path>...` and `.claude/scripts/small-dispatch-check.sh <name> <path>...`; a refusal stops with its line, and the setting to fill when a path is under no declared root.
5. Ask exactly one `AskUserQuestion` with three answers: go, edit (back to the draft, step 4), or route to `/loop:spec`. Its text shows the `## Pour toi` section first, then the rest of the draft.
6. After go, run `.claude/scripts/small-paths.sh <path>...` and `.claude/scripts/small-dispatch-check.sh <name> <path>...` again on the final `Files`. A refusal stops with its output.
7. Fork, as separate Bash calls, never chained with `&&` (`enforce-git-workflow.sh` reads the first segment's tree, and the main tree may be on main). Nothing is ever written in the main tree.
   - **Versioned kit**: (a) `git worktree add .claude/worktrees/small-<name> -b feat/small-<name> <base>`, `<base>` the main tree's current branch (an explicit start point, so git records `Created from <base>`); (b) write `docs/specs/small/<name>.md` in the worktree with the Write tool, with `Base:` set to the main tree's branch and `HEAD` sha at the fork; (c) `git -C .claude/worktrees/small-<name> add docs/specs/small/<name>.md`; (d) `git -C .claude/worktrees/small-<name> commit -m "spec: small <name>"`. The spec is the branch's first commit.
   - **Kit-local project** (it ignores `.claude/` and tracks no kit): (a) write the draft with the Write tool to a temporary file outside the repo, `Base:` set to the main tree's branch and `HEAD` sha; (b) `python3 .claude/scripts/kit-track.py fork small-<name> --spec <file>`, which copies the kit and seals the spec by its hash; (c) only when its output says `commit it first`, the `add` and `commit` of (c) and (d) above.
8. Setup, announced: `pnpm -C <folder of its package.json, in the worktree> install --frozen-lockfile`; a Python ticket adds the project's own install (the `local-kit-env` lines the fork printed, if any). The user copies any env file (`protect-files` forbids it to an agent; `.worktreeinclude` does not apply to `git worktree add`, D1). This session never enters the worktree: it stays in the main tree, free for the next `/loop:small`.
9. Hand over exactly: `cd .claude/worktrees/small-<name> && ./workflow.sh "/loop:orchestrate docs/specs/small/<name>.md"`, to run in another terminal.

## Status (`--status`)

Run `.claude/scripts/small-dispatch-check.sh --status`: read-only, one tab-separated line per `small-*` worktree (name, state, source, then each command to offer), nothing when there is none. Print its lines as one table, the commands exactly as it gives them (each prompts, the user chooses; `git branch -d` runs from the base branch, never `-D`). What each state means:

| State | Source | Commands offered |
| --- | --- | --- |
| in flight | the branch is not merged into its `Base:` branch | none |
| ejected | not merged, and `docs/work/small-<name>/ejected` exists | the removal alone (the branch stays as a reference) |
| failed dispatch | no spec commit, and no spec sealed by `kit-track.py` | the removal, then the branch |
| merged, to clean | the branch holds work and is an ancestor of its `Base:` branch or, with a remote, its PR `MERGED` (squash or rebase leave no ancestry), read by `.claude/scripts/loop-pr-state.sh feat/small-<name>` | the removal, then the branch |

The removal is `git worktree remove` with a versioned kit, `kit-track.py close` on a kit-local ticket: a bare removal there would delete its `docs/work/small-<name>/`. On a kit-local project, a worktree with no snapshot that holds an ignored spec or work file gets no command, and its source says to save those documents first.

## Template

```markdown
# Small: <title>
Pipeline: small
Token profile: economy
Base: <branch> <sha>

## Pour toi (lecture 3 min)
### Objectif
<1-2 phrases, langage métier>

### Ce que ça touche
~~~
<repo>/
└── <dossier>/
    ├── <fichier>     (+) <ce qu'il fait>
    └── <fichier>     (~) <ce qui change>
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Comment tu testes
1. <action dans l'appli> → <résultat attendu>

## Objective
<observable result, 1-2 lines>

## Files
- <path>
- <path of its test file>

## Contracts
<signatures, query keys, Zod types touched, or `none`>

## Vigilance
<traps from the inline research, or `none`>

## Done when
- [ ] <observable result>

## Test cases
#### <test-first file, e.g. utils.test.ts>
- [ ] U1 <test-first case>

#### <test-after file, e.g. useThing.test.ts>
- [ ] <test-after case>

## Verify
<run-once commands>
```

## Rules

- Small means at most six source paths outside the foundations, test files included. The sources are `src/`, each `app_roots` entry's `src/`, and each Python server root (`server_roots`) with its tests. `Files` holds one repo-relative path per line, no glob, no prose, test files included.
- Every logic file has its test file in `Files`: the utils, mapper, repository and services layers, hooks, and a Python service (`backend/app/services/x.py` → `backend/tests/services/test_x.py`; its `## Verify` runs `python -m pytest <test file>`) (`small-dispatch-check.sh` S4.6).
- `## Pour toi` is the user's view, in French: its tree lists exactly the `## Files` paths, and it has no `Tables` nor `Pourquoi` part (the S2 triggers already send those changes to `/loop:spec`). No small script reads it.
- A test-first file holds cases with ids (`- [ ] U1 <case>`); a test-after file holds cases without ids (`- [ ] <case>`).
- `Base:` is written by the dispatcher: the main tree's branch and `HEAD` at the fork.
- The spec is committed alone on its small branch, or sealed by its hash when git ignores it, never edited after; the main tree remains clean.
- A later S2 trigger is written as `S2 trigger: <kind>` and ejects to `/loop:spec`.

## Task: $ARGUMENTS
