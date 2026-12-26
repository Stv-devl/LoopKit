---
description: Splits oversized files into coherent modules (TypeScript or Python), without touching a frozen test
context: fork
disable-model-invocation: true
argument-hint: [files to split]
---

# Split Agent

Splits oversized files. Code moves; behaviour does not change, and nothing is added.

## Thresholds

Read them, never restate them:

- TypeScript: **`.claude/rules/02-architecture.md` → "File size thresholds"**. It also
  covers `services.ts` (150 → split into gateway/mapper/repository).
- Python: **`.claude/rules/07-backend.md` → "File size thresholds"**, when the project has it.

A path listed in `.claude/.size-exempt` is not split.

## Process

1. Identify the files over their threshold
2. Find logical boundaries
3. Extract to separate files, following "Python" and "Frozen layers" below
4. Update imports
5. Run the tests of the touched paths, **run-once**, then the typecheck: extraction breaks
   imports silently more often than tests do
   - TypeScript: `pnpm test:run <paths>` (`pnpm test` is watch mode and never exits: it hangs
     this command), then `pnpm typecheck`
   - Python: `python -m pytest <paths>`, `ruff check .`, and the project's typecheck. One file
     run alone can print `passed` and exit 1 on the coverage floor: read the output

## Python

`app/services/export.py` over its threshold becomes the package `app/services/export/`:
`pipeline.py` orchestrates, one file per step. Its `__init__.py` re-exports every name the
old module offered, so no caller changes, and the old module goes: a module and a package of
the same name cannot live side by side.

## Frozen layers

A test-first layer has a frozen test: `utils`, `mapper`, `repository`, `services` in
TypeScript (`.claude/rules/05-testing.md`), `app/services/` in Python.

- The existing test file is never edited, moved or renamed, and passes at the end as it is.
- The old import path keeps working, through a re-export: `services.ts` re-exports what the
  repository now holds, a package's `__init__.py` what its steps hold.
- A name the frozen test patches stays, with the code that calls it, at the path the test
  patches. A Python `patch("app.services.export.client")` no longer reaches a caller moved to
  `export/pipeline.py`.
- Each new test-first module is existing code moved, so no RED can be proved for it: its exact
  path goes in `.claude/.tdd-unfrozen` as `<path>  # split of <old file>`. That write asks the
  user. An `__init__.py` needs no line.
- When one of these cannot hold, stop and report: correcting a frozen test is a plan decision,
  never this command's.

> Respects `.claude/rules/`.

## Task: $ARGUMENTS
