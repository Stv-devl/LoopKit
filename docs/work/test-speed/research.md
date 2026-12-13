# Research: test-speed   (entry: docs/specs/test-speed.md)
Token profile: critical

## Measured — local, commit 7162685, 16 cores, sequential, 2026-12-12

| Suite | Seconds | Exit |
| --- | --- | --- |
| `.claude/hooks/test-hooks.sh` | **2077** (34 min 37 s, 85 %) | 0 |
| `.claude/hooks/test-install.sh` | 220 | 0 |
| `.claude/scripts/kit-lint.sh` | 32 | 0 |
| `.claude/hooks/test-kit-doctor.sh` | 24 | 0 |
| `.claude/hooks/test-audit-surface.sh` | 17 | 0 |
| `.claude/hooks/test-kit-track.sh` | 13 | 0 |
| `.claude/hooks/test-small-lane.sh` | 12 | 0 |
| `.claude/hooks/test-gate-route.sh` | 11 | 0 |
| `.claude/hooks/test-workflow-contracts.sh` | 10 | 0 |
| `.claude/hooks/test-pr-assets.sh` | 9 | 0 |
| `.claude/hooks/test-attempts.sh` | 5 | 0 |
| `.claude/hooks/test-pr-body.sh` | 2 | 0 |
| `.claude/hooks/test-kit-lint.sh`, `test-measure.sh`, `test-rules-floor.sh` | ≤1 each | 0 |
| **Total** | **2433** (~40 min 30 s) | |

Three read-only explorers ran during the first ~3 min: the first suites may be slightly
inflated, not `test-hooks.sh`. Block-level timing of `test-hooks.sh` is **not measured**
(Open question 1).

CI, run 48812483253 (main, 2026-12-11), job `kit` ~28 min: `test-hooks.sh` 20m43s (74 %),
`test-install.sh` 5m04s, every other step < 30 s; last 10 runs 21.5-31.5 min, all success
(`gh api …/actions/runs/48812483253/jobs`).

Consequence: parallelising suites alone bounds the local wall time at `test-hooks.sh`
(~35 min); the gain needs `test-hooks.sh` sharded. With N balanced shards on 16 cores the
floor is ~2077/N s plus the slowest indivisible block.

## Pattern to follow

- Runner test: `.claude/hooks/test-kit-lint.sh` (175 lines: fail-fast `fail()`, PATH stub,
  `run_gate`, scratch tree) — closest analogue; counted summary as in
  `.claude/hooks/test-small-lane.sh:706-709` (`CASES`/`FAILURES` + final printf).
- Kit script reporting style: `.claude/scripts/kit-lint.sh:9-10` (`kit-lint: <step> ok|FAIL|MISSING`).
- Existing per-block filters in `test-hooks.sh` dispatch (`set -e` at :9072): `--tt-only`
  :9073, `--rf-only` :9079, `--bk-only` :9085, `--kh-only` :9093, `--aj-only` :9099,
  `--gb-only` :9105, `--sg-only <regex>` :9111, `--guard-only` :9118, `--am-only` :9125,
  `--lp3..6-only` :9141-9159, `--pf-only` :9165, `--day-only` :9171, `--drift-only` :9179,
  `--trial-only` :9188, `--lp-only` :9196, `--kb-only` :9214. Each runs its block then `exit 0`.
- Default run: `run_fixture_sweep` :9213, `--fixtures-only` exit :9232, bulk list
  :9233-9331 (~150 `run_*` functions defined :665-~8950), addon python test ~:9327-9331,
  summary :9333-9336 ("N fixture failure(s) across M case(s)" exit 1 / "all green").

## Wiring points

- Ship gates block: `.claude/commands/loop/ship.md:30-66`; `pnpm test:run` :42, `pnpm
  test:coverage` :43, both in the one parallel batch; "test:run green is not enough" :76;
  re-run after rebase :244-245; summary `Gates:` line :359; attempt keys `test`/`coverage`
  named at `.claude/commands/loop/orchestrate.md:113-116`.
- Overlay slot: `ship.md:68-72` (`## extra-gates`, joins the same batch);
  `.claude/overlays/commands/loop/ship.md:10-12` holds `.claude/scripts/kit-lint.sh` today.
  Seed for installed projects: `templates/overlays/commands/loop/ship.md`.
- EXECUTE: `.claude/commands/loop/orchestrate.md` — no full-suite run is written in the
  prompt; REFACTOR "with the suite green" :391; `execute_status: done` → Phase 5 :233.
  The full-suite run at end of EXECUTE comes from the **plan**: plan template
  `.claude/commands/loop/plan.md:338` (`5. Tests — <the test-after layers…>`) and
  :339 (refactor "under a green suite"); kit passes wrote "Tests: test-hooks.sh (full)…
  at ship" (`docs/work/kit-paths-from-root/plan.md:16`) and ran them at EXECUTE end anyway
  (`docs/work/kit-paths-from-root/handoff.md:24`, "Full suites … → execute_status done").
- Review start: `.claude/commands/loop/review.md:82` (Stage 1 FIND fan-out, :85-96); wait
  rule :103-106. Background precedent: `orchestrate.md:363-366` (Codex handoff "in the
  background, without polling").
- CI: `.github/workflows/kit-ci.yml` (87 lines): one job `kit`, ubuntu-latest,
  `timeout-minutes: 45` :13, checkout `fetch-depth: 0` :15-18, apt jq :19-20, shellcheck
  0.11.0 + actionlint 1.7.12 tarballs with sha256 :21-32, ruff-action 0.17.4 :37-43,
  `test-hooks.sh` :58-59, other suites :60-85, `kit-doctor.py` :86-87. No matrix, no cache.
- Target CI: `install.sh:877-881` copies `templates/github/ci.yml` or
  `addons/nextjs/github/ci.yml` whole; kit-ci.yml is never installed (`README.md:182`).

## Reusable

- The `--xx-only` filters and `SG_FILTER` (:979) / `CWK_CASE_PREFIX` (:1043) in
  `test-hooks.sh` — extend, do not rewrite.
- `kit-lint.sh`'s `uvx`-pinned tool probes (:16-44) and MISSING-is-red convention.
- AM44 `&` + `wait` concurrency case (`test-hooks.sh:6996-7001`) as in-repo precedent.

## Blast radius

- Pins on kit-ci.yml (`.claude/hooks/test-workflow-contracts.sh`): K2a :872-884 (shellcheck,
  ruff, actionlint lines, suite loop :881 listing 10 suites, kit-doctor :883-884), K2b
  :885-888 (`uses:` count == 2, SHA-pinned), K2c :889-891 (`timeout-minutes: 45`,
  `persist-credentials: false`), K2d :892-902 (digests, no `|| true`/`continue-on-error`),
  K2e :903-905, K4a/K4b :906-920 (kit-lint versions == kit-ci), K4g :944-946. WT10 :1802
  (test-kit-track), PK72.6 :2076 (test-pr-body). A matrix rewrite moves these.
- Pins on the vitest pair: NC5 `test-workflow-contracts.sh:2214-2222` pins `run: pnpm
  test:run` and `run: pnpm test:coverage` as separate steps in `addons/nextjs/github/ci.yml`
  (:76, :82). Nothing pins `ship.md:42-43`, the `Gates:` line, `plan.md:338` or attempt keys.
- `test-install.sh:343`, `:498` pin `project.json` `test_command == ["pnpm","test:run"]`;
  `:894-896` IN48 keeps a custom `extra-gates` overlay intact; `:332` / contracts :837-839
  forbid wide `Bash(pnpm test:run *)` allow entries.
- Docs naming the pair: `.claude/rules/00-project.md:19-28`, `.claude/guides/00-project.md:36-50`,
  `.claude/guides/ship.md:8-14`, `.claude/guides/orchestrate.md:70`,
  `.claude/guides/10-worktrees.md:242`, `.claude/skills/templates/ci.md:38,44,48-56,112`,
  `addons/nextjs/skills/templates/ci.md:31,37,44,48-49`, `docs/Claude_Workflows.md:260,615`.
- Coverage runs the whole suite: `addons/nextjs/skills/templates/tooling-config.md:21-26`
  (`test:coverage` = `vitest run --coverage`); test `include` globs
  `.claude/skills/templates/tooling-config.md:265` apply to both scripts; thresholds :330.
  The core template has no `scripts` block (only the nextjs addon does).
- `.github/workflows/kit-ci.yml` is a guarded path (protect-files `ask`,
  `.claude/.kit-health.jsonl:4796`); a new suite must be committed executable
  (`.kit-health.jsonl:3990`: mode 100644 broke a kit-ci step).

## Live DB state

n/a

## External surface

- GitHub ruleset `protect-main` (id 26140348): rules `deletion`, `non_fast_forward`,
  `pull_request`; **no `required_status_checks`** [fetched, `gh api repos/:owner/:repo/rulesets`].
  Classic branch protection: HTTP 403 with this token. `docs/ADAPTATION.md:241-242` says
  check `kit` is required — the live ruleset does not enforce it.
- Matrix / `needs:` / aggregate-job semantics in GitHub Actions: standard, no fetch needed
  for planning; actionlint 1.7.12 validates the file [01-stack: n/a, kit pin].

## Traps (points of vigilance for the review)

- A shard set that silently drops a block: the union of shards must equal the default run,
  proved by a case, including `run_fixture_sweep`, the `--fixtures-only` recursion
  (:621, :641, :656) and the addon python test (~:9327).
- Unknown argv words run **everything** in `test-hooks.sh` (first word only parsed): a typo
  in a shard flag would run the full suite and look green — the runner must reject it.
- `set -e` at :9072 and per-block `exit 0`: a shard's exit code must reflect `FAILURES`, not
  just reaching `exit 0`.
- Timing-sensitive shims (`sleep 3`/`sleep 5` at :467, :1388; hook cuts git at 3 s): shards
  under load can flake — the runner must not retry silently.
- Real-tree write: `$PROJECT_ROOT/.claude/.tdd-red/` marker (:315-324, unique name, removed
  :587); possible `.kit-health.jsonl` append from PX11 (:1979-1981, no `CWK_HEALTH_LOG=0`) —
  unverified.
- A killed / crashed shard (timeout, OOM) must count red, never "no failures printed".
- Ship never relies on CI: the local runner must run every suite; CI matrix is additive.
- Pass B: fingerprint must cover tracked, staged and untracked non-ignored files; a
  background result read at ship is a file read, never a poll (`11-token-budget.md:29-31`);
  ship re-runs after a rebase (`ship.md:245`) — a reuse must not survive a base change.
- Vitest dedup: `test:coverage` is a full run only when the project's `test:coverage`
  script is `vitest run --coverage` and coverage config exists; a project with another
  script shape must keep `test:run`.
- `kit-ci.yml` edits ask (guarded path); NC5 and K2* cases need plan-level amendments.

## Open questions

1. Block timing of `test-hooks.sh` is unmeasured. Settle it by timing each `--xx-only`
   filter plus the remainder in the plan's first EXECUTE step (≈35 min once, in parallel
   far less), or plan shards by block count now and rebalance after? Recommended: measure
   in EXECUTE step 1, before writing the shard map.
2. Shard selector shape: a new `--shard i/N` over the default bulk list (round-robin by
   block, fixtures sweep in shard 1), or a static named-group list in the runner? Settles
   by the user at the plan gate.
3. Required check: the aggregate CI job only gates merges if the ruleset requires it — a
   remote setting change (yours). Add `required_status_checks` for the aggregate job name
   after the PR, or leave it informational as today?
4. Vitest dedup in installed projects: decide by script content (`test:coverage` runs
   `vitest run --coverage`) or by the presence of a coverage config file? The two differ
   for a project without `@vitest/coverage-v8` installed.
5. CI matrix: shard `test-hooks.sh` into the same N legs as local, or a fixed CI count
   (runners have 4 vCPU)? Local 16 cores vs CI 4 vCPU per leg.

## Measured — test-hooks.sh units

2026-12-13, branch feat/test-speed (test-hooks.sh code = 7162685 + the dispatch of EXECUTE
step 3), machine stevan-A8-MAX (AMD Ryzen 9 8945HS, 16 threads), one run of
`.claude/scripts/kit-suites.sh --shards 95` (one unit per shard, 16 jobs at once, so each time
is under parallel load). Unit → seconds, in `UNITS` order (`run_` and `_cases` dropped):

fixture_sweep 107 · kit_boundary_step1 0 · kit_boundary_step2 4 · kit_boundary_step3 36 · kit_boundary_step4 72 · kit_boundary_review1 25 · kit_boundary_review1_git 16 · kit_boundary_review2_shell 6 · kit_boundary_review2_git 9 · kit_boundary_review3_git 1 · kit_boundary_ship 10 · kit_prompts_step1 0 · kit_prompts_step23 7 · kit_prompts_step4 3 · kit_health 0 · ask_journal 12 · blank_kit_args 6 · blank_data_args 9* · blank_kit_am 4 · loop_to_pr_step2 9 · loop_to_pr_step4 5 · loop_to_pr_step5 23 · loop_to_pr_step6 0 · pr_state_multi 0 · loop_to_pr_hash 0 · loop_to_pr_review3 9 · loop_to_pr_review4 12 · loop_to_pr_review5 13 · loop_to_pr_review6 10 · row_fallback 21 · target_tree 18 · auto_mode_step1 4 · auto_mode_step2 19 · auto_mode_step3 32 · auto_mode_step4 9 · auto_mode_import 9 · auto_mode_step5 15 · released_record 2 · contract_release 11 · guarded_block 10 · auto_mode_review1 4 · auto_mode_review2 5 · trial_auto_git 5 · harness_reproduction 0 · harness_edges 0 · missing_jq 0 · guarded 2 · guarded_hardening 0 · unfrozen_removal 3 · freeze_partial_install_case 1 · **shell_guard 624** · shell_guard_failure 5 · shell_guard_budget_case 3 · shell_guard_bash3_case 1 · shell_guard_reason_split_case 0 · shell_guard_no_base_case 1 · **git_guard 473** · stash_guard 14 · day_ids 10 · py_import_head 8 · pf 13 · git_add_lock_case 3 · git_add_long_reason_case 1 · git_wt_foreign_fsmonitor_case 0 · git_untrusted_repo 3 · git_linked_worktree_case 1 · git_python_isolation_case 1 · git_secret_scope 4 · git_expanded_dir 4 · git_unsafe_edge 6 · git_restore_planted_case 1 · git_foreign_repo 15 · git_reason_cut_case 0 · project_config 12 · project_config_v2 10 · project_config_review1 5 · project_values 7 · project_values_step3 27 · degraded_auto 3 · project_values_step4 2 · project_values_step5 6 · nextjs 6 · prove_red_package 5 · server_roots 2 · detect_server_roots 2 · review1 8 · review2 10 · pw 5 · app_roots 7 · app_roots_cfg 10 · codegen 105 · tokenizer 72 · locale 6 · prove_red_symbols 1 · addon_imported_symbols 1

`*` red in that run (the runner exported `LC_ALL=C`, fixed, KS17); 9 s from its green re-run.
Total ≈ 2080 s. Same run, other jobs: test-install.sh 181 · test-kit-doctor.sh 31 ·
test-kit-suites.sh 31 · test-audit-surface.sh 22 · test-kit-track.sh 18 · test-gate-route.sh 16 ·
test-small-lane.sh 15 · test-workflow-contracts.sh 12 · test-pr-assets.sh 12 · test-attempts.sh 8 ·
test-pr-body.sh 3 · test-measure.sh 1 · test-kit-lint.sh 1 · kit-doctor 1 · test-rules-floor.sh 0.
Wall: 664 s for all 110 jobs.

Round-robin slowest shard (from these times): N=6 1194 s · N=7 736 · N=11 665 · N=12 672 ·
N=16 647. The floor is `run_shell_guard_cases` (624 s): no N reaches 1.5× the mean. Decision
(user, 2026-12-13): N=12 local and CI; criterion slowest shard ≤ longest unit + 10 %; splitting
shell_guard / git_guard is a follow-up.
