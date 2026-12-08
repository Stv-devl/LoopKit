# Plan: Next.js addon, pass 3: CI and ship gates   (entry: docs/specs/nextjs-ci.md · research: docs/work/nextjs-ci/research.md · design: n/a)
Token profile: economy
Base: bad286a

## Skips
- DB: SKIP (no data model).
- Backend: SKIP (kit shell code, no application backend).
- Front / Interface: SKIP (no user surface; kit installer, workflows and prompts).
- Test-first TS/Py layers: none. The kit's shell suites are test-after files that the freeze does not cover. This pass still writes the new cases first and observes them red before any kit change, as nextjs-hooks did.

## Write chain (sequential)
1. RED: one `test-writer` adds the cases below:
   - `.claude/hooks/test-workflow-contracts.sh`: PK72-PK76, K4g;
   - `.claude/hooks/test-install.sh`: IN85-IN92;
   - `.claude/hooks/test-kit-lint.sh`: KL11.

   Each suite is run once and must fail on its first new case. The three suites exit on the first failure.
2. GREEN, in order:
   1. `templates/github/ci.yml`: only the `grep -rnE` line changes; its regex becomes `(VITE|NEXT_PUBLIC)_[A-Z0-9_]*(SECRET|PRIVATE|SERVICE_ROLE|PASSWORD|TOKEN|_KEY)`. The exclusion line, the `::error::` text and the comments are unchanged (AC2).
   2. `.claude/commands/loop/ship.md` step 1 fence: the same regex. The trailing comment and the prose "`VITE_*` ships in the bundle" name both prefixes.
   3. `addons/nextjs/github/ci.yml` (new): a copy of the core ci.yml with these differences:
      - the header comments describe Next (build = `next build`, lint = the ESLint CLI);
      - the Lint and Build step comments say `lint` is the ESLint CLI (`eslint .`, `next lint` was removed in Next 16) and `build` is `next build`. The steps run `pnpm lint` and `pnpm build`, the same scripts as the core, so kit-doctor's ci-scripts check holds. No extra jq step (critic F7);
      - no `Upload build` step (deploy is OUT);
      - Node stays `'22'`, its comment names the floor ESLint 10 needs (22.13);
      - `name: CI` and job `name: Gates` are unchanged;
      - the Bundle secrets body is the core one; its `::error::` text names `NEXT_PUBLIC_*`.
   4. `install.sh`, with one early variable `NEXT_PROJECT`: true when `--nextjs` is passed or the target already holds `.claude/skills/patterns/NEXTJS-ADDON.md`. It is computed right after argument parsing, before the deploy checks (critic F6).
      - (a) The CI block copies `addons/nextjs/github/ci.yml` instead of the core file when `NEXT_PROJECT` is true.
      - (b) When `NEXT_PROJECT` is true, any `--deploy=<t>` exits 1 before any write, with stderr naming `--nextjs` and `--deploy` (CD for Next is out of scope). The refusal sits next to the `--no-ci`/`--deploy` refusal.
      - (c) When `NEXT_PROJECT` is true, there is no deploy-target prompt and `install_deploy` does not run, so no `deploy.yml` is written. This avoids a CD that would fail downloading an artifact nobody uploads (critic F5). The remote question is still asked on a terminal.
   5. `addons/nextjs/skills/templates/ci.md` (new): the core ci.md with these changes:
      - Vite → Next: `next build`, the ESLint CLI, coverage in `vitest.config.mts`, `NEXT_PUBLIC_` in the secret sentence;
      - the CD sections replaced by one section `## CD: not covered for Next` (`--deploy` refused, no `deploy.yml` installed);
      - kept: "Repository settings" with `` `Gates` ``, ruleset, `main`, pull request and force push (doctor, K3a shape).
   6. `addons/nextjs/skills/templates/tooling-config.md` (new): the core file with these changes:
      - `## \`vitest.config.mts\`` replaces `## \`vite.config.ts\``: plugins `@vitejs/plugin-react` and `vite-tsconfig-paths`, `environment: 'jsdom'`, and a note that async Server Components go to E2E;
      - `eslint.config.mjs` on `eslint-config-next` (`/core-web-vitals`, `/typescript`) plus the kit's own rules;
      - the test block kept verbatim: `TEST_FIRST`, `...coverageConfigDefaults.exclude`, `thresholds: { lines: 90, functions: 90, branches: 85 }`, the `coverage-globs` slot mention.
   7. `.claude/skills/templates/ci.md` (:264) and `.claude/guides/ship.md` (:22, :34): the secret sentence names `NEXT_PUBLIC_` too.
   8. `.claude/scripts/kit-lint.sh` and `.github/workflows/kit-ci.yml`: one more target.
      - Install with `./install.sh "$d" --nextjs </dev/null`, then run `actionlint "$d"/.github/workflows/*.yml`.
      - kit-lint reports it as `actionlint-targets:nextjs`.
      - With actionlint unavailable it prints the same `MISSING` line as the publish targets.
   9. `addons/nextjs/README.md`:
      - intro: "pass 3 (done: CI and ship gates)";
      - manual steps 3-4: step 4 removed, step 3 kept (00-project.md commands stay manual);
      - "Not covered yet": the CI item replaced by "CD for Next (`--deploy` refused, no `deploy.yml`)" and "the 00-project.md commands".
3. Run all suites (below), `kit-lint.sh` and `kit-doctor`. Then the AC2 gate (critic F1): `git diff bad286a -- templates/github/ci.yml` must show exactly 1 deletion and 1 insertion, both on the `grep -rnE` line. Any other changed line is red. The output goes into the PR's Gates.
4. Refactor: none planned; the suites must stay green.

## Parallel lots (inside this track, same tree)
none: fully sequential (install.sh and both suites are shared by every step).

## Track isolation
- Worktree: none, single track (stacked on feat/nextjs-hooks, PR #45).
- Shared foundations touched: install.sh, the ship command, core CI template. No other pass runs beside this one.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/test-workflow-contracts.sh | Edit | PK72-PK76, K4g |
| .claude/hooks/test-install.sh | Edit | IN85-IN92 |
| .claude/hooks/test-kit-lint.sh | Edit | KL11 (stub install.sh accepts --nextjs) |
| templates/github/ci.yml | Edit | scan pattern only |
| .claude/commands/loop/ship.md | Edit | scan pattern + prose |
| addons/nextjs/github/ci.yml | Create | Next CI |
| install.sh | Edit | Next CI source, deploy refusal/default |
| addons/nextjs/skills/templates/ci.md | Create | Next CI template |
| addons/nextjs/skills/templates/tooling-config.md | Create | Next tooling template |
| .claude/skills/templates/ci.md | Edit | secret sentence |
| .claude/guides/ship.md | Edit | secret prose |
| .claude/scripts/kit-lint.sh | Edit | nextjs actionlint target |
| .github/workflows/kit-ci.yml | Edit | nextjs actionlint target |
| addons/nextjs/README.md | Edit | pass 3 done, manual steps, Not covered yet |

Permission widening: none

## Contracts
- Scan pattern, the one string, byte-identical in the three files: `grep -rnE '(VITE|NEXT_PUBLIC)_[A-Z0-9_]*(SECRET|PRIVATE|SERVICE_ROLE|PASSWORD|TOKEN|_KEY)'`, followed by `grep -vE '(ANON|PUBLIC|PUBLISHABLE)_KEY'`.
- Installed CI under `--nextjs` (or on a target that already holds the Next marker): `.github/workflows/ci.yml` = `addons/nextjs/github/ci.yml` byte for byte, and no `deploy.yml`.
- Next project with any `--deploy=<t>`: exit 1, stderr names `--nextjs` and `--deploy`, nothing written.

## Test plan (gate: the arbiter before EXECUTE)

### Test-first
None (no utils/mapper/repository/services layer). The cases below are kit suite cases, written first and observed red.

### Test-after: kit suites, written before the code

#### .claude/hooks/test-workflow-contracts.sh
- PK72 executes the ship.md Bundle secrets fence on a fixture (`src/a.ts`):
  - a line holding `NEXT_PUBLIC_STRIPE_SECRET` → reported;
  - a line holding `NEXT_PUBLIC_DB_PASSWORD` → reported (a branch other than SECRET);
  - only `NEXT_PUBLIC_SUPABASE_ANON_KEY` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` → no output, grep exit 1;
  - `VITE_X_SECRET` → reported.
- PK73 executes the core `templates/github/ci.yml` Bundle secrets `run:` body on the same four fixtures, with the same four outcomes.
  - Extraction: awk takes the lines after `run: |` of the step named `Bundle secrets`, strips their common indentation and stops at the first line indented less than the body (the next `- name:`).
  - The body is run as `bash -eo pipefail` (mirrors `shell: bash`).
  - A hit exits 1 and prints `::error::`. The clean fixture exits 0 with no output, which also proves the extraction did not leak into the Build step (critic F8).
- PK74 runs the same four fixtures, the same extraction and the same interpreter on `addons/nextjs/github/ci.yml`'s Bundle secrets body.
- PK75 compares the `grep -rnE '…'` pattern and the `grep -vE '…'` exclusion in ship.md, the core ci.yml and the addon ci.yml: identical strings.
- PK76 checks `addons/nextjs/github/ci.yml`:
  - `name: CI` and `name: Gates` present;
  - `run:` lines for `pnpm typecheck`, `pnpm lint`, `pnpm test:run`, `pnpm test:coverage`, `pnpm audit --prod --audit-level=high` and `pnpm build`;
  - no `next lint` on a `run:` line;
  - no `upload-artifact`;
  - its text names `next build` and `eslint` (the build and lint the steps run, AC1).
- K4g: `kit-lint.sh` and `kit-ci.yml` both contain `--nextjs </dev/null`.

#### .claude/hooks/test-kit-lint.sh
- KL11: the stub `install.sh` is changed on purpose to write `nextjs.yml` when called with `--nextjs` (today it would write an empty-named `.yml`). kit-lint's output then holds an `actionlint-targets:nextjs` line, and with the actionlint runner unavailable an `actionlint-targets:nextjs MISSING` line (critic F10).

#### .claude/hooks/test-install.sh
- IN85 `install.sh <dir> --nextjs </dev/null`:
  - `.github/workflows/ci.yml` is cmp-identical to `addons/nextjs/github/ci.yml`;
  - no `.github/workflows/deploy.yml`.
- IN86 `--nextjs --no-ci` writes no `.github/workflows/ci.yml`.
- IN87 re-installs IN85's tree without `--nextjs`. If `ci.yml.new` exists, it is cmp-identical to the addon ci.yml, never the core one. `ci.yml` itself is unchanged.
- IN88 `--nextjs --deploy=vercel` exits non-zero, its stderr names both `--nextjs` and `--deploy`, and the target has no `.claude/`. A re-install of IN85's tree without `--nextjs` but with `--deploy=vercel` also exits non-zero and writes no `deploy.yml` (critic F6).
- IN89 checks the installed templates on the IN85 tree. The expected literals come from the plan's content contract, not from the addon file (critic F2).
  - `.claude/skills/templates/tooling-config.md` holds `vitest.config.mts` and `eslint-config-next`. It holds no `` ## `vite.config.ts` `` heading.
  - `.claude/skills/templates/ci.md` holds `next build`, `NEXT_PUBLIC_`, `` `Gates` `` and `## CD: not covered for Next`. It holds no `vite.config`.
  - The same assertions hold after the IN87 re-install without the flag.
- IN90 runs kit-doctor on the IN85 tree (CI installed): `No divergence.` This means the coverage-floor, coverage-holes, tdd-layers, ci-scripts and workflow-names markers are all present.
- IN91 checks the installed marker (README):
  - no `CI and ship gates (pass 3)` item;
  - no line asking to adapt `templates/ci.md` / `tooling-config.md` by hand;
  - still holds `pass 3` (IN75).
- IN92 (AC2): a Vite install (`install.sh <dir> </dev/null`, no addon) writes a `.github/workflows/ci.yml` that is cmp-identical to `templates/github/ci.yml`. Its Bundle secrets regex is the shared one from the Contracts line. It holds the `Upload build` step. The Next templates are installed on `--nextjs` only:
  - the Vite tree's `.claude/skills/templates/tooling-config.md` holds the `` ## `vite.config.ts` `` heading and no `eslint-config-next`;
  - its `.claude/skills/templates/ci.md` holds no `## CD: not covered for Next`.

Order: the scan behaviour first (PK72-PK75: AC3), then the Next CI (PK76, IN85-IN88: AC1), the Vite CI (IN92 + the step 3 diff gate: AC2), templates (IN89-IN90: AC4), README (IN91: AC5), lint wiring (K4g, KL11: AC6).

Expected values come from the spec's AC lines and the fixtures' literal names, never from the code under change.

## Vigilance (carried from research)
- The addon ci.yml copy honours `--no-ci` exactly like the core one (IN86).
- A re-install of a `--nextjs` project never drops a core Vite `ci.yml.new` (IN87).
- `name: CI` / job `name: Gates` unchanged in the addon ci.yml (PK76, doctor).
- Scan regex and exclusion byte-identical across ship.md and both ci.yml (PK75); PK21/PK23/PK24 stay green.
- The Next tooling-config keeps the doctor markers and the overlay slot names (IN90).
- actionlint of the Next ci.yml runs in both kit-lint.sh and kit-ci.yml (K4g).
- `NEXT_PUBLIC_*ANON_KEY` / `*PUBLISHABLE_KEY` are not reported (PK72-PK74).
- Node `'22'` resolves ≥ 22.13 (ESLint 10): named in the addon ci.yml comment.
- The core ci.yml diff against Base is the `grep -rnE` line only (AC2, the step 3 gate).
- Hors vue : with `--nextjs` (or on a project already holding the Next marker), any `--deploy` is refused and no `deploy.yml` is installed (critic F3). No AC requires it. It follows from deploy being OUT and from dropping the upload the deploy downloads.
- The addon ci.yml has no extra job beyond the core's gates (critic F7: no jq script check).

## Acceptance criteria (carried from the entry artifact)
- [ ] `install.sh <dir> --nextjs` writes a `.github/workflows/ci.yml` whose build and lint steps fit Next.js (`next build`, the ESLint CLI, no `next lint`), and `--no-ci` still writes none.
- [ ] A Vite install's `ci.yml` is unchanged apart from the scan pattern.
- [ ] The `/loop:ship` bundle-secret grep and both `ci.yml` scans fail on a `NEXT_PUBLIC_*SECRET|PRIVATE|SERVICE_ROLE|PASSWORD|TOKEN|_KEY` variable and on a `VITE_*` one, and pass on `NEXT_PUBLIC_*ANON_KEY` / `PUBLISHABLE_KEY`.
- [ ] A `--nextjs` install gets the Next versions of `ci.md` and `tooling-config.md`.
- [ ] The addon README no longer lists the CI and ship gates as not covered, and its manual steps no longer ask to adapt these templates by hand.
- [ ] kit-lint (actionlint) and every existing kit suite stay green, the new workflow included.

## Plan critic
- pass 1: completeness 74, quality 78. F1 and F2 (Major, demonstrated) verified and routed `rewrite`; rewritten (IN92 + the AC2 diff gate; IN89 content literals). Minor F3-F10 folded in (no deploy.yml under Next, NEXT_PROJECT early, no jq step, extraction pinned, core `::error::` untouched, KL11).
- completeness: 92
- quality: 85
- surviving blockers: none (pass 2: F1, F2 fixed; route clear)

## Gate
- 2026-12-08 arbiter go (round 2; round 1 corrections applied: IN92 Vite templates stay core, IN88 stderr names --deploy, NEXT_PUBLIC_DB_PASSWORD fixture)
- Contract: as written (Contract gate 2026-12-08, user)
- Kit release: go (user, Contract gate)
- Hors vue (no deploy.yml, --deploy refused under Next) → arbiter accept
- Q1 Upload build in the Next CI → dropped, no deploy.yml under Next
- Q2 re-install with an existing ci.yml → the Next source replaces the core one; any ci.yml.new is the Next file (IN87)
- Q3 addon CI location → addons/nextjs/github/ci.yml
- Q4 core ci.yml scan → pattern only; app_roots alignment is a follow-up
- Q5 Node pin → '22', the 22.13 floor named in the addon ci.yml comment
- Q6 README step 3 (00-project.md commands) → stays manual, README says so
- Frozen cases to amend: none
- amended 2026-12-08 ids only: PK72-PK76 → NC1-NC5 in the same order (PK72.x already exist in test-workflow-contracts.sh); no case changes
- amended 2026-12-08 review S1: the step 3 AC2 gate becomes "2 deletions and 2 insertions, on the `grep -rnE` line and the `grep -vE` exclusion line" (the exclusion is anchored to the end of the variable name, `(ANON|PUBLIC|PUBLISHABLE)_KEY([^A-Z0-9_]|$)`; both lines are the scan pattern AC2 allows)
- 2026-12-08 EXECUTE: the first kit write consumed the Kit release → record `moi`; test-writer's guard refuses kit shell suites, so the main thread writes the cases (each kit write asks the user once)
