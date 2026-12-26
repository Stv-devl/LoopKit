# Spec: retire-prompts
Token profile: economy
Validation: moi

## Objective
The kit drops the commands that duplicate the loop, and an update removes them from the projects where they are already installed.
Today `install.sh` never removes a file the kit stopped shipping, so any deletion would leave a dead command in every project.

Pass 5a of `docs/measurements/skills-audit-2026-12-21.md`; ids below are that file's. No defect was executed by the audit: research
re-checks each one on today's text before anything is edited.

## Scope
- IN:
  - A retirement step in `install.sh`: an explicit list, kept in the kit, of the prompt paths it no longer ships. An update backs up each
    one found in the project to `.claude/kit-backup/<time>/`, removes it, and names it in the final summary. It comes first.
  - S-01 (user decision 2026-12-26): `/backend:crud`, `endpoint`, `model`, `service` and `test` are deleted once their unique rules are
    moved; `audit` and `deps-audit` merge into `/backend:security`; `rag` merges into the `rag-ingestion` and `rag-chat` patterns;
    `sse-stream` and `middleware` become patterns of their own, outside `rag-*`. `perf`, `rag-audit`, `security` and `clean-python` stay.
  - K-05 (user decision 2026-12-26): `/bmad:dev` and `/bmad:qa` are deleted. `/loop:orchestrate` is the one way to build a story.
  - K-08 (user decision 2026-12-26): `/refactor:types` is deleted. `/refactor:split` stays and covers Python files and frozen layers
    (C-05, C-06).
  - Every text that names a deleted or moved command: rules, commands, agents, guides, READMEs, docs map, suites.
- OUT:
  - Pass 5b: A-16 (Supabase `01-stack.md`), the remaining Supabase and Next Minors, the Minors passes 2, 3 and 4 left open.
  - Pass 5c: the trims of duplicated prose (K-18, L-20 to L-22, P-21 to P-23, T-19, T-20b, S-02, S-03).
  - K-21, K-22: personal skills, outside this repository.
  - Running the installer on the user's projects.
  - Any change to what a guard allows, denies or asks.

## Data model
none

## Custom backend
NONE — `install.sh`, kit prompts and the kit suites.

## Front surface
none

## Acceptance criteria
- [ ] After an update, no retired path is left in a project that had it, and each removed file is in the backup, byte for byte,
      whether or not the project had modified it.
- [ ] The retirement works on a project installed before `.claude/kit-manifest` existed, and the manifest lists no retired path.
- [ ] An update removes nothing outside the list: a project's own command, an overlay, the files of an addon this run did not select.
- [ ] A retired path that is a symlink, or sits behind a symlinked folder, never makes the installer delete a file outside the project.
- [ ] A second update in a row retires nothing and reports nothing. A fresh install contains no retired path.
- [ ] The summary names each retired file and where its backup is; an overlay left for a retired prompt is kept and named.
- [ ] No path is both shipped and retired: a suite case fails if one is.
- [ ] Each unique rule of a deleted or merged command is found at its new place. At least: write order 3a before 3b, the
      `models/__init__.py` export, `back_populates`, the package test pairing, the terminal state on errors, the `test_b<n>` rule, the
      case tables, the tables of `audit`, `deps-audit` and `rag`.
- [ ] A project without RAG that deletes the `rag-*` patterns keeps the SSE and middleware patterns.
- [ ] The story states and board transitions `/bmad:dev` and `/bmad:qa` wrote each have a remaining writer, or are removed from every
      text that reads them.
- [ ] No shipped file names a deleted command, and the new patterns are reachable from the FastAPI routing.
- [ ] `/refactor:split` says how to split a Python file and a frozen layer without breaking the test freeze.
- [ ] Full kit suites, kit-lint and `/kit:doctor` are green.

## Business logic to cover
- Retiring a path: present and identical, present and modified, absent, symlink, no manifest, second run.
- The list against the shipped files: no overlap.
- The manifest after a retirement.
