# CI — le miroir serveur de `/loop:ship` (Next.js addon)

> Read this when **scaffolding the repo**, when a gate is added or removed, or
> when someone asks for a deployment. The file itself is
> `.github/workflows/ci.yml`, installed by `install.sh --nextjs` from
> `addons/nextjs/github/ci.yml` — **this file does not restate its content**. Two
> copies of a pipeline is exactly the failure mode `/kit:doctor` exists to catch.
> This is the Next.js version of the core `templates/ci.md`; the core one
> describes a Vite SPA and its CD.

## Why a CI at all, when `/loop:ship` already runs the gates

`/loop:ship` runs typecheck, lint, tests, audit and build **on one machine**, the
one that happened to run it, with its hooks enabled, its `node_modules` and its
cache. That is the right place for them: it is the fastest feedback, and it is
before the commit.

It is not a barrier. Nothing in this kit can stop a push that never went through
`/loop:ship`: a disabled hook, a `--no-verify`, another machine, an agent that
short-circuited the step. **The CI is the copy nobody can skip from their own
machine**, and that is its whole job. A green CI is not a reason to stop running
`/loop:ship`: the CI reports after the push, `/loop:ship` before the commit.

## What runs where

`00-project.md` declares **six gates**: tests, coverage, typecheck, lint, build
and dependency audit. The workflow calls the same script names as a Vite
project; on Next.js their content differs:

| Gate | Script | Next.js content | `/loop:ship` | `ci.yml` |
| --- | --- | --- | --- | --- |
| run-once tests | `test:run` | `vitest run` | ✓ | ✓ |
| coverage floor | `test:coverage` | `vitest run --coverage` | ✓ | ✓ |
| typecheck | `typecheck` | `tsc --noEmit` | ✓ | ✓ |
| lint `--max-warnings=0` | `lint` | `eslint . --max-warnings=0` (the ESLint CLI) | ✓ | ✓ |
| dependency audit | — | `pnpm audit --prod --audit-level=high` | ✓ | ✓ |
| build | `build` | `next build` | ✓ | ✓ |
| *(not a gate)* dev server | `dev` | `next dev` | ✓ | — |
| *(not a gate)* bundle secret scan | — | the shared grep, below | ✓ | ✓ |

- **`next lint` does not exist any more.** Next 16 removed it and `next build`
  no longer lints. `lint` is the ESLint CLI on a flat config built on
  `eslint-config-next` (`tooling-config.md`). A `lint` script still calling
  `next lint` fails on the first run.
- **The coverage thresholds live in `vitest.config.mts`** (`tooling-config.md`),
  not in the YAML. The YAML calls the script that reads them.
- **Async Server Components are not unit-testable with Vitest.** They are proved
  in E2E (`e2e-tester`), at `/loop:review`, not in this workflow.
- Tests and the floor are two steps: `test:run` is mandatory and must not depend
  on `@vitest/coverage-v8`, the optional provider `test:coverage` needs.

**No agent runs in CI.** Everything above is deterministic. The reviewers, the
verifier and the security auditor stay in `/loop:review` and `/loop:ship`.

## The bundle secret scan

Next.js inlines every `NEXT_PUBLIC_*` variable into the client bundle; any other
variable is replaced by an empty string in client code. So a real secret named
`NEXT_PUBLIC_*SECRET` is published by construction. The `Bundle secrets` step
runs **the same grep** as `/loop:ship` and the core CI, one pattern for both
prefixes (`VITE_` and `NEXT_PUBLIC_`), and drops only a whole name ending in
`ANON_KEY`, `PUBLIC_KEY` or `PUBLISHABLE_KEY`. A hit is never
negotiable: rename the variable or stop on a leak.

## Working locally, with no remote

**The gates do not depend on any of this.** They are `/loop:ship`'s. A project
with no GitHub remote installs no workflow at all: `./install.sh <project>
--nextjs --no-ci`, or answer *non* to the installer's first question.

## The two twins, and what checks them

**The script names.** `00-project.md` declares them, `/loop:ship` calls them
locally, `ci.yml` calls them on the runner. `/kit:doctor`'s `ci-scripts`
compares them in both directions, so a rename or a deleted gate cannot land
silently.

**The CI workflow's name.** `ci.yml` declares `name: CI` and its job `name:
Gates`. Keep both: the ruleset below requires `Gates`, and the core CD (absent
here) keys on `CI`.

## Repository settings

A workflow that runs is not yet a gate: GitHub merges a red pull request unless
the repository says otherwise. Set these once, by hand, in the repository's
settings (`/kit:doctor` reports, informational only, when `main` has neither a
ruleset nor classic protection):

- **A ruleset on `main`**: a pull request is required before merging, the
  required status check is `Gates` (the `ci.yml` job), no force push, no
  deletion.
- **`CODEOWNERS`**: `install.sh` ships `.github/CODEOWNERS` with the CI. It
  covers `.claude/hooks/`, `.claude/settings.json`, `.claude/project.json`,
  `.github/workflows/` and itself (`.github/CODEOWNERS`); replace `@OWNER`, then
  turn on "Require review from Code Owners" in the same ruleset, so a change to
  the guardrails needs its owner.

## The one gate a runner cannot decide

`pnpm audit --prod --audit-level=high` red, **with no fix published**, cannot be
a wall. The escape is not `--audit-level=critical`; it is
`pnpm.auditConfig.ignoreCves` in `package.json`, carrying the advisory id and a
one-line reason. That entry is dated, visible in a diff, and dies with its
dependency.

## CD: not covered for Next

The kit ships **no CD for a Next.js app**. `install.sh` installs no
`deploy.yml` under `--nextjs` and refuses `--deploy=<target>` with it. The core
CD publishes a static `dist/` artefact the CI uploaded; a Next build is a server
(`.next/`, a Node runtime or a platform adapter), so none of the core publish
targets fits it, and the Next CI uploads no artefact.

Deploying is your decision, outside the kit: a platform that builds from the
repository (it then runs its own `next build`), or a workflow you write. Declare
it in `CLAUDE.md`, section **Environment** (host, URL, who may trigger), so an
agent reads it before touching a remote.

## What is deliberately not here

- **No release / version-bump job.** `/loop:ship` owns the commit and the board.
- **No E2E in `ci.yml`.** `e2e-tester` runs at `/loop:review`, on a bounded set
  of flows.
- **No matrix over Node versions.** One version above the floor (22.13+, set by
  ESLint 10), the one you deploy.
- **No third-party secret scanner.** The `Bundle secrets` step answers one
  question, did a real secret get a public prefix, with no action to trust and
  no allowlist to maintain.
