# Research: Next.js addon, pass 3: CI and ship gates   (entry: docs/specs/nextjs-ci.md)
Token profile: economy

## Pattern to follow
- The installed CI: `templates/github/ci.yml` (181 lines), workflow `name: CI` (:16), job `gates` / `name: Gates` (:33-34).
  - Steps: Install (:61-63), Typecheck (:78-80), Lint (:87-89), Tests (:101-103), Coverage floor (:111-113), audit prod (:128-130), audit dev advisory (:134-137), Bundle secrets (:148-160), Build (:162-165), Upload build `dist-${{ github.sha }}` from `dist/` (:174-181).
  - Every gate is a `package.json` script, so a Next app's `build` = `next build` and `lint` = `eslint .` need no YAML change beyond the Vite-only parts.
- Addon replacement of a core file: `copy_override` (install.sh:244-253), used for rules (nextjs :933-935, supabase :880-881); `prompt_source` with the same rel path replaces a core prompt (install.sh:155-165; precedent `commands/database/migration.md`, supabase :882, fastapi :898).
- No addon ships a CI file today (supabase and fastapi: none; fastapi wires its gates through the ship overlay's `## extra-gates`, addons/fastapi/README.md:81-96). The Next `ci.yml` is the first.

## Wiring points
- CI copy: install.sh:863-870 (`$NO_CI` guard, `copy_file` of ci.yml, dependabot, CODEOWNERS, `install_deploy`). It runs before the addon blocks (nextjs :930-943).
- nextjs addon block: install.sh:930-943 (rules via copy_override, `skills/patterns/*.md` and `skills/templates/*.md` via prompt_source, README as marker :942).
- Order: copy_tree (:833) → CI (:863-870) → addons (:877-943) → `resolve_prompt_winners` (:945) → `flush_prompts` (:946) → `write_manifest` (:947) → `seed_overlays` (:948).
- Bundle-secret scan, two regex copies that must stay in sync:
  - templates/github/ci.yml:151-160 (literal `src/`, root `.env.example`);
  - .claude/commands/loop/ship.md:50-66 (app_roots-aware, `SCAN NOT RUN` line, per-root `.env.example`).
- kit-lint actionlint of installed workflows: kit-lint.sh:85-99 and kit-ci.yml:46-54 install once per publish target (`--deploy=<t>`, core ci.yml) and lint `.github/workflows/*.yml`. K4b (test-workflow-contracts.sh:918-929) pins the kit-lint argv identical in both.

## Reusable
- The six gate roles and their script names (ci.yml), `Gates`/`CI` names (pinned by ci.md K3a test-workflow-contracts.sh:850-858, kit-doctor check_workflow_names :814-853, deploy.yml `workflow_run`).
- `prompt_source` + `resolve_prompt_winners` (install.sh:179-199): an addon `skills/templates/ci.md` / `tooling-config.md` replaces the core prompt and wins on re-install when the marker is present.
- The ship.md fence (app_roots-aware) as the model for the scan wording.

## Blast radius
- `templates/github/ci.yml` (core, every Vite install) and `.claude/commands/loop/ship.md` step 1: pattern change only.
- PK21/PK23/PK24 (test-workflow-contracts.sh:1352-1410) extract and run the ship.md fence with `VITE_X_SECRET` fixtures: they must stay green; no case compares the ci.yml scan with ship.md's.
- kit-doctor reads the installed `tooling-config.md` and `ci.yml` by regex: check_coverage_floor (:380-396, `thresholds: { lines: N, functions: N, branches: N }`), check_coverage_holes (:399-416, `exclude: [...coverageConfigDefaults.exclude,`), check_tdd_layers (:445-470, `TEST_FIRST`), check_ci_scripts (:534-640), check_workflow_names (:814-853), check_audit_flags (:667-700). An addon override must keep those markers.
- The overlay `templates/overlays/skills/templates/tooling-config.md` (slots `## coverage-globs`, `## Local rules`, `## Recipes`): an override must keep the slot names.
- test-install.sh: every `--nextjs` case (IN75-IN82) runs with `--no-ci`; no case checks an installed ci.yml content.
- deploy.yml (:177-180) and every publish snippet (netlify :11, vercel :24, pages :13, ssh :74, ghcr :13) consume the `dist-<sha>` artifact from `dist/`.

## Live DB state
n/a

## External surface
- `next lint` removed in 16.0, `next build` no longer lints; ESLint CLI with flat config on `eslint-config-next` (`/core-web-vitals`, `/typescript`), `defineConfig` from `eslint/config` [cache 2026-12-07, settled.md:61, nextjs.md:130-135].
- `eslint-config-next` supports ESLint 9 and 10; ESLint 10 needs Node ^20.19 / ^22.13 / >=24 [cache 2026-12-07, nextjs.md:133]. The core ci.yml pins `node-version: '22'` (:56-59), which resolves to the latest 22.x.
- Only `NEXT_PUBLIC_*` reaches the client bundle; other vars become empty strings in client code [cache 2026-12-07, nextjs.md:52-53].
- Vitest in Next: `vitest @vitejs/plugin-react jsdom @testing-library/react @testing-library/dom vite-tsconfig-paths`, `environment: 'jsdom'`; async Server Components not unit-testable [cache 2026-12-07, nextjs.md:122-129]. The config file name (`vitest.config.mts`) is not in the cache.
- Turbopack default for `next build` [cache 2026-12-07, settled.md:62]. The production build output dir is not in the cache (only `.next/dev` for dev).

## Écarts avec la vue
- majeur — « ci.yml propre à l'addon … installée à la place de celle du core » → no reader exists for an addon `github/` folder; install.sh needs a new copy line under the `$NO_CI` guard, and on a re-install with a ci.yml present `copy_file` writes `ci.yml.new` with the **core** Vite file (install.sh:113-123, 863-870); only prompts have the addon-wins-on-reinstall logic (:179-199).
- majeur — « next build … » in the CI → the core CI uploads `dist/` as `dist-<sha>` and deploy.yml plus all five publish snippets consume it (ci.yml:174-181, deploy.yml:177-180). A Next build does not produce `dist/`. Deploy is OUT of scope, so the Next CI's upload step has to be dropped or kept under a contract nothing consumes.
- mineur — « kit-lint.sh (~) actionlint sur le ci.yml de l'addon » (hypothèse) → confirmed gap: the lint installs only with `--deploy=<t>`, never `--nextjs` (kit-lint.sh:85-99, kit-ci.yml:46-54); a change there must land in both files (K4b).
- mineur — « templates/github/ci.yml (~) le step Bundle secrets » → its scan reads a literal `src/` and the root `.env.example` while ship.md's is app_roots-aware (ci.yml:151-160 vs ship.md:52-63): the two scans already differ beyond the prefix.
- mineur — « tooling-config.md (+) vitest.config … » → kit-doctor reads the installed tooling-config.md by regex (thresholds, coverage exclude, `TEST_FIRST`); a Next version must keep those markers and the overlay slot names (kit-doctor.py:380-470).
- mineur — README manual step 3 (`00-project.md` commands) is not covered by the spec's IN list: the addon does not override 00-project.md (addons/nextjs/README.md:40).

## Traps (points of vigilance for the review)
- The addon ci.yml copy honours `--no-ci` exactly like the core one (no copy_override without the guard).
- A re-install of a `--nextjs` project must not drop a core Vite `ci.yml.new` beside the Next one silently.
- Workflow `name: CI` and job `name: Gates` stay identical (K3a, kit-doctor, deploy `workflow_run`).
- The scan regex and its public-key exclusion stay byte-identical between ship.md and both ci.yml files; PK21/PK23/PK24 stay green.
- A Next tooling-config keeps the doctor's markers (thresholds line, `coverageConfigDefaults.exclude` block, `TEST_FIRST`) and the overlay slots.
- The addon ci.yml passes actionlint, through a lint run that kit-lint.sh and kit-ci.yml both make (K4b).
- `NEXT_PUBLIC_` must not catch the public-by-design keys (`NEXT_PUBLIC_SUPABASE_ANON_KEY`, `..._PUBLISHABLE_KEY`).
- Node version for ESLint 10 (22.13+) versus the `'22'` pin.

## Open questions
1. The Next CI's `Upload build` step: drop it (deploy is OUT, nothing consumes a Next artifact), or keep it uploading `.next/` under the `dist-<sha>` name? Proposed: drop it, and say in the addon README that CD for Next is not covered.
2. Re-install of a `--nextjs` project with an existing `ci.yml`: accept the `copy_file` behaviour (a `ci.yml.new` holding the Next file, never the core one), or overwrite? Proposed: the addon copy replaces the core source before the copy, so the `.new` is the Next file, as for a first install.
3. Where the addon CI lives: `addons/nextjs/github/ci.yml`? Proposed: yes, mirroring `templates/github/`.
4. The core ci.yml scan reads a literal `src/`: align it on ship.md's app_roots form in this pass, or only change the prefix? Proposed: only the prefix (the spec scope); the divergence goes to a follow-up.
5. Node pin in the Next CI: `'22'` (latest 22.x, satisfies 22.13) or explicit `'22.13'`? Proposed: keep `'22'`, with the floor named in the Next ci.md.
6. README step 3 (`00-project.md` commands): stays manual (out of the spec), README says so.
