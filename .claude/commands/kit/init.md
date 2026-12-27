---
description: Inspect this project, ask only the closed adaptation choices, fill every safe kit marker, then run /kit:doctor
argument-hint: "[--resume]"
allowed-tools: Read, Grep, Glob, Edit, Write, Bash
---

# /kit:init — adapt LoopKit to this project

Turn the installed template into this project's constitution. The ordered source
of truth is `docs/ADAPTATION.md`, sections 1–14 (§15 is upgrade-only). Read a section only when reaching
it; do not load the whole guide up front.

This command edits kit configuration and prose, never application behaviour. It
does not create a product brief, spec, plan, migration, commit, remote, or deploy.
Never read `.env*`, credentials, keys, or secret values. File existence, imports,
`.env.example`, package manifests, and variable names at usage sites are enough.

## Contract

- Observation is filled from evidence. A choice is asked as a closed question.
- Never compose a value and ask for approval. Present the finite choices first;
  the user's selection is the value.
- Never guess the data client, composition roots, deploy target, production host,
  scripts, languages, or backend. An unanswered item keeps its marker.
- Do not proceed on silence at a question gate. `--resume` repeats inspection,
  preserves already-resolved values, and asks only what remains open.
- A marker is removed only when its whole instruction is satisfied. Do not hide
  unfinished work by deleting the words `FILL` or `CONFIGURE`.
- Every paired value named by `/kit:doctor` moves in the same edit pass.

## Phase 1 — inspect, read-only

Build an evidence table with `value`, `evidence path`, and `confidence` for:

1. package manager, from lockfile existence (do not read the lockfile body);
2. framework and test/build/lint/typecheck scripts, from manifests and config (the
   run-once test command ends up as `test_command` of `.claude/project.json`);
3. source roots, feature roots, shared directories, and composition-root files;
4. data-client candidates, from imports and client creation sites — never from
   secret files; distinguish the module path from the exported instance;
5. backend and database presence, migrations, edge functions, and their runners;
6. Git repository, current branch convention visible in branches/docs, and
   whether a remote exists (`git remote`, without contacting it);
7. installed addons and existing GitHub workflows;
8. user-facing language and existing icon library/usage from authored code;
9. app roots: directories at most 2 levels below the root (`node_modules`, `.git`,
   `.claude` excluded; the root itself is never an app root, so a root-level `src/` gives
   `[]`) that hold their own `package.json` plus either a `src/` directory or one root config
   (`vite.config.*`, `vitest.config.*`, `eslint.config.*`, `playwright.config.*`,
   `tsconfig*.json`), or their own `pyproject.toml`; and codegen candidates:
   `package.json` scripts whose text holds `gen types`, `generate`, `codegen` or
   `openapi`, each as the argv prefix of the generator up to its first option or
   redirect (`supabase gen types --local > x` → `["supabase","gen","types"]`);
   generators named in installed addon rules are proposed too (supabase:
   `["supabase","gen","types"]`). The chosen ones become `app_roots` and
   `codegen_commands` of `.claude/project.json`.

Absence is evidence only for optional capability (`no backend detected`, `no
remote detected`). It is not permission to invent the missing value.

## Phase 2 — closed question gate

Show the evidence table, then ask one compact batch of closed questions for every
choice observation cannot settle. Include only relevant questions, each with
explicit options and an `leave open` option:

- data client module + own path, and the short list of composition roots;
- default token profile: `economy`, `standard`, or `critical`;
- local command and production: detected target, `none yet`, or a named target;
- CI: install/keep it because a remote exists, or no workflow while local-only;
- forbidden icon set: keep LoopKit's default, provide a replacement set, or open;
- protected branches: `main`, `master`, both, or an explicit list (globs such as
  `release/*` allowed);
- the run-once test command the TDD hook runs on one file (detected candidate or open);
- user-facing language and log/error language;
- backend/database policy when those surfaces exist;
- app roots and codegen commands to declare: the detected candidates, a subset, or none.

If two plausible package managers, clients, roots, or scripts remain, ask between
those observed candidates. Do not add a synthetic recommendation.

## Phase 3 — apply `docs/ADAPTATION.md` in order

For every section, re-read that section immediately before editing it:

1. `01-stack.md`: data-client table and stack/scripts facts.
2. the `.claude/project.json` value `data_client` (`module`, `own_path`, `composition_roots`,
   `shared_dirs`), written at step 14; then section 2 bis secret-template twins
   (`env_template_suffixes` against the settings.json `Read(!.env.<s>)` entries). No hook
   under `.claude/hooks/` is ever edited: every hook reads these values from `.claude/project.json`.
   The kit templates are never rewritten: they say to read `data_client.module` of
   `.claude/project.json`. Only the instance file in the coverage `exclude` twin of
   `05-testing.md` moves with the proposal. Probe: `/kit:doctor` `project-config`.
3. Scaffold `src/lib/result.ts`, `errors.ts`, `queryClient.ts` only when the
   detected stack matches the shipped template and the files do not exist.
4. `00-project.md`: exact run-once gates and the same script names in every twin;
   handle the CI mirror from section 4 bis.
5. `02-architecture.md`: backend declaration.
6. `06-database.md`: database and migration ownership.
7. `CLAUDE.md`: project name, Environment, protected directories, invariants.
8. `03-conventions.md`: user language and English logs/errors.
9. feedback/guard patterns: write the `components`, `strings` and `names` sections of
   `.claude/overlays/skills/patterns/feedback.md` and `.claude/overlays/skills/patterns/guards.md`.
10. E2E backend choice, only if that skill is installed: write the `backend-case`, `drivers`
    and `harness` sections of `.claude/overlays/skills/e2e-playwright/SKILL.md`.
11. the icon ban of `CLAUDE.md`, and `forbidden_icons` for `.claude/project.json` (step 14) together.
12. worktree base and branch convention: the `foundations` section of
    `.claude/overlays/guides/10-worktrees.md`, the `branches` section of
    `.claude/overlays/agents/github.md`, and the protected branches in the
    `.claude/project.proposed.json` proposal.
13. review level-zero browser capability; report absence, never fake it.
14. The project values, written once: the chosen `app_roots` and `codegen_commands`,
    plus every value decided above that a hook applies — `data_client`, `protected_dirs`
    (the CLAUDE.md list of step 7), `protected_branches`, `test_command` (the run-once
    command the TDD hook runs on one test file), `formatter`, `linter`,
    `env_template_suffixes`, `forbidden_icons`, `tdd_layers`, `fastapi` when that
    addon is installed, and `server_roots` (the server folders, the twin of
    `02-architecture.md`'s `Server roots:` line): propose what
    `python3 -I .claude/hooks/project_config.py detect-server-roots .` prints, a nested
    backend in its prefixed form (`backend/app`).
    - In an installed project (`.claude/INSTALL_PROFILE` present, or `install.sh` and
      `addons/` not both at the root), `.claude/project.json` is kit code and every tool
      write to it is denied. Write the whole proposed file to
      `.claude/project.proposed.json`, then tell the user to run
      `bash .claude/scripts/kit-apply.sh` from their own terminal: it validates the
      proposal, backs up the current file under `.claude/kit-backup/`, and applies it.
      Never run it yourself; the hooks deny it.
    - In the LoopKit repo, one Edit of `.claude/project.json` (a guarded file: the write asks).
    Probe, once applied: `/kit:doctor` `project-config` and its twins.

After each section, run only its deterministic probe from `docs/ADAPTATION.md`.
Do not run an application gate until its command has been resolved.

## Phase 4 — Port (after an upgrade)

Only when `install.sh` printed a "prompts adaptés" block. A kit prompt is overwritten on
upgrade; its old copy is under `.claude/kit-backup/<run>/`.

1. Read the copies of the listed prompts in the newest `.claude/kit-backup/<run>/`, and in
   every backup run since the last Port.
2. For each adapted slot (the `**Project slot ...**` lines of the new prompt), show the old
   text and the new default; write the overlay section the user confirms in
   `.claude/overlays/<the prompt's path under .claude/>`. Never edit the prompt.
3. Protected branches and data-client values go in the `.claude/project.proposed.json`
   proposal, applied by the user with `bash .claude/scripts/kit-apply.sh`.
4. Remind the user to merge `CLAUDE.md.new`: it carries the overlay line.

## Phase 5 — audit and handoff

Run:

```bash
grep -rnE "FILL|CONFIGURE" .claude/overlays .claude/rules CLAUDE.md
```

Classify every remaining marker as:

- `needs user choice`;
- `needs missing project evidence`;
- `not applicable but marker retained pending an explicit decision`;
- `generated later by the loop`.

Print a final report with:

1. every file changed and the observations/choices applied;
2. every marker left open, one line each, with exact `path:line` and reason;
3. every scaffold or workflow deliberately skipped;
4. the exact next command: `bash .claude/scripts/kit-apply.sh`, for the user's own
   terminal, when step 14 wrote `.claude/project.proposed.json`.

Then invoke `/kit:doctor`. A divergence is not repaired by guessing: report both
files it says must move together and stop. When doctor is green, finish with:

```text
Adaptation complete. Next: /loop:spec <feature>
```
