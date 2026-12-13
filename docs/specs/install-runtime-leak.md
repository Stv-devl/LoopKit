# Spec: install.sh stops seeding the kit's runtime files into targets
Token profile: economy
Validation: moi

## Objective
A project installed from a LoopKit checkout receives none of the kit's own runtime files
(the per-machine state listed in `kit-doctor.py` `RUNTIME_PATHS`), and a test keeps the
installer's exclusion list and `RUNTIME_PATHS` from drifting apart.

Source: `docs/work/docs-refresh/follow-ups.md` line 1 (review of PR #54, pre-existing Major).
Today `install.sh` `copy_tree` (`find` filter, ~`install.sh:343-359`) excludes `.hook-timings.log`,
`.loop-record.json/.lock`, `.eslint-queue*`, `.tdd-red`, `worktrees`, `kit-backup`,
`settings.json`, `project.json`, `overlays` — but not `.kit-health.jsonl`, `.token-warning`,
`.token-delegate`, `.token-stop-agents`, `.restart-ready`, `.codex-ready`, `.quota-warning`,
`.fullset-record.json/.lock`, `.tdd-unfrozen`, `.kit-snapshot`, `project.snapshot.json`,
`project.proposed.json`, `INSTALL_PROFILE`, `settings.local.json`, `hooks/probe`, so `copy_file`
lands them in the target (e.g. a 1.5 MB findings log and a `.token-delegate` that makes a fresh
project behave as if past 70 % context).

## Scope
- IN :
  - `install.sh` `copy_tree`: exclude every `.claude/` entry of `RUNTIME_PATHS` that is not
    already excluded, by name in the `find` filter (user's choice: an explicit list, no runtime
    read of `kit-doctor.py`). Entries the installer writes itself on purpose
    (`INSTALL_PROFILE`, `project.snapshot.json`, …) keep being written by their own code, never
    copied from the kit's checkout.
  - `test-install.sh`: one case that plants every runtime file in a scratch copy of the kit,
    installs from that copy into a fresh target, and asserts none of them reached the target
    with the kit's content; one parity case: every `RUNTIME_PATHS` entry is either excluded by
    `copy_tree`'s filter or explicitly listed as installer-written.
- OUT : any other installer behaviour; `kit-doctor.py` logic (its `RUNTIME_PATHS` only read);
  cleaning targets already installed with the leaked files (a note in the PR, no migration);
  the other docs-refresh follow-ups; the whole-tree staging mystery.

## Data model
none

## Custom backend
NONE — installer and its test only.

## Front surface
none (no UI).

## Acceptance criteria
- [ ] Installing from a kit copy that holds every `RUNTIME_PATHS` file leaves none of them in the target with the kit's content (files the installer writes itself may exist, with the installer's content).
- [ ] A test fails if a `RUNTIME_PATHS` entry is neither excluded by `copy_tree` nor declared installer-written.
- [ ] Everything a fresh install shipped before still ships (test-install's existing cases stay green, a fresh target still reports `No divergence.` from kit-doctor).
- [ ] The touched suites pass (test-install, test-workflow-contracts, test-kit-doctor) and `kit-lint.sh` is green.

## Business logic to cover
- A runtime file present in the kit checkout never reaches a target through `copy_tree`.
- The installer's exclusion list and `RUNTIME_PATHS` name the same set (minus the installer-written files, named once).
