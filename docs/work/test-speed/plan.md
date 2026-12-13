# Plan: test-speed — pass A   (entry: docs/specs/test-speed.md · research: docs/work/test-speed/research.md · design: n/a)
Token profile: critical
Base: 7162685

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Au ship, les suites du kit tournent en parallèle et `test-hooks.sh` (85 % du temps) est coupé en
morceaux qui, ensemble, rejouent exactement tous ses cas : l'attente locale passe de ~40 min à
quelques minutes. La CI fait pareil en parallèle (~28 min → ~7 min), et l'EXECUTE ne relance plus
tout, seulement les suites touchées.

### Ce que ça touche
~~~
LoopKit/
├── .claude/
│   ├── scripts/
│   │   └── kit-suites.sh              (+) lance toutes les suites du kit en parallèle, dit lesquelles sont rouges
│   ├── hooks/
│   │   ├── test-kit-suites.sh         (+) prouve le lanceur et le découpage (rien d'oublié, rouge = rouge)
│   │   ├── test-hooks.sh              (~) sait lister ses blocs et n'en jouer qu'un morceau ; refuse une option inconnue
│   │   ├── kit-doctor.py              (~) sait que la nouvelle suite n'est pas un hook (sinon l'install la signale)
│   │   └── test-workflow-contracts.sh (~) épingle la nouvelle CI, l'overlay, la règle EXECUTE et le choix vitest
│   ├── commands/loop/
│   │   ├── plan.md                    (~) ligne « Tests » : suites touchées seulement, tout au ship
│   │   ├── orchestrate.md             (~) même règle dans l'EXECUTE
│   │   └── ship.md                    (~) projets installés : vitest une seule fois si coverage existe
│   ├── overlays/commands/loop/
│   │   └── ship.md                    (~) le ship du kit lance kit-suites.sh en plus de kit-lint.sh
│   ├── skills/templates/ci.md         (~) une phrase : le ship dédoublonne, la CI garde ses deux étapes
│   └── settings.json                  (~) autorise le lanceur et sa suite sans demande
├── install.sh                         (~) ces autorisations restent propres au kit (retirées des projets)
└── .github/workflows/kit-ci.yml       (~) lint, suites et 6 morceaux de test-hooks en parallèle, check final `kit`
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
| Table | Colonne | Statut |
| --- | --- | --- |
Aucune modification, aucune table lue (outillage du kit seulement).

### Pourquoi chaque ajout
- `kit-suites.sh` : critère « le lanceur parallèle joue chaque cas de chaque suite » et « un rouge le fait sortir non-zéro et le nomme ».
- `test-kit-suites.sh` : critère « l'union des morceaux égale la liste non découpée, vérifiée par un cas ».
- options `--list-units` / `--shard` de `test-hooks.sh` : sans découpage, le mur reste ~35 min (85 % du total).
- 3 jobs + check `kit` dans la CI : critère « une jambe rouge rend le check final rouge ».
- 4 autorisations dans settings.json : sinon chaque ship du kit demande la permission pour le lanceur.
- Alternative écartée : faire passer aussi la CI par `kit-suites.sh` (découverte automatique) — oblige à réécrire 4 épingles existantes (WT10, PK72.6, K4e, K2a) ; on garde une étape par suite et un cas TS5 qui interdit d'en oublier une.

### Comment tu testes
1. `.claude/scripts/kit-suites.sh` sur main → toutes les lignes `ok`, sortie 0, en quelques minutes (temps écrit dans le handoff).
2. Casser exprès un cas dans une copie → le lanceur sort 1 et nomme la suite ou le morceau rouge.
3. Sur la PR : les jobs `lint`, `suites`, `hooks (1..6)` tournent en parallèle et `kit` est vert ; durée relevée sur la PR.

## Skips
- DB : SKIP — no data model (spec `Data model: none`).
- Backend : SKIP — kit tooling only (spec `Custom backend: NONE`).
- Front / UI : SKIP — no app UI; Impeccable n/a.
- Pass B (background run at review + reuse at ship) : SKIP — planned after pass A ships, from its measured numbers (spec Scope).
- Required status check on `main` : SKIP in this pass — a remote ruleset change, the user's call after merge (open question 3).
- Target CI templates (`templates/github/ci.yml`, `addons/nextjs/github/ci.yml`) : unchanged — they keep `test:run` and `test:coverage` as two steps on purpose (`ci.md:48-56`); NC5 stays as is.

## Write chain (sequential)
No `utils`/`mapper`/`repository`/`services` layer (no `src/`, no `shared/`): the test-first matcher
does not apply. Kit convention instead: the new suite is written first and observed red, then the code.

1. **Reference count.** Before any edit, on `main` (7162685), run the unsharded `test-hooks.sh` once
   in the background (~35 min; no polling — its exit notifies) and record its last line
   `Hook fixtures: <M> case(s), all green.` in the handoff: M is the reference for step 6. Steps 2-3
   proceed meanwhile. Per-block timing (open question 1) is step 5, once the shards exist.
2. **RED** — write `.claude/hooks/test-kit-suites.sh` (KS1-KS16, committed executable, mode 100755).
   Every call to the real `test-hooks.sh` goes through one wrapper: it first checks once that the file
   names `--list-units` (a `grep -F`, no run) and, absent, marks each real-file case red with
   `test-hooks.sh has no --list-units` without calling it; present, each call runs under
   `timeout -k 5 30`, a timeout counted red. Today's file treats an unknown word as a full ~35 min run
   (Q2): the RED run must finish in seconds and never start that run.
   Run it: KS1-KS5 and KS16 red because `test-hooks.sh` has no `--list-units`/`--shard`; KS6-KS15 red because
   `.claude/scripts/kit-suites.sh` does not exist. Paste the red output into the handoff.
3. **GREEN (test-hooks.sh dispatch only)** — in `.claude/hooks/test-hooks.sh`:
   - wrap the addon python block (:9327-9331) into `run_addon_imported_symbols()`, body unchanged;
   - replace the bulk list (:9213 `run_fixture_sweep` + :9233-9331) by one array
     `UNITS=(run_fixture_sweep <the ~95 run_* in today's order> run_addon_imported_symbols)`;
   - ONE selector function computes the selected units (k ≡ i-1 mod N) into an array; the list path
     prints that array, the run path iterates that same array — never two index computations (F1);
     the run loop appends each unit name to `$CWK_UNIT_TRACE` when set, and skips the call when
     `CWK_UNIT_NOOP=1` (the trace still written), so KS16 checks execution in seconds;
   - default run and `--shard i/N` run the selected units; `--list-units` prints them and exits 0
     without running any; `--fixtures-only` still runs `run_fixture_sweep`
     alone (the harness recursion :621/:641/:656 depends on it);
   - malformed `--shard` (KS4) → usage on stderr, exit 2, before any unit; an unknown first word
     starting with `--` → exit 2 (KS5). Every existing `--xx-only` branch is left byte-identical;
     no case body is touched. Summary line and `FAILURES` exit unchanged.
   KS1-KS5 and KS16 green.
4. **GREEN (runner)** — write `.claude/scripts/kit-suites.sh` (mode 100755) per `## Contracts`, and add
   `test-kit-suites.sh` to `NON_HOOKS` in `.claude/hooks/kit-doctor.py` (beside `test-kit-lint.sh`):
   a target gets the file from `install.sh` with its allows retired, and kit-doctor would otherwise
   flag it "installed but mute" and turn `test-install.sh` red (Q1).
   KS6-KS15 green. `shellcheck -S warning` clean. `test-install.sh` green.
5. **Measure per unit** — `kit-suites.sh --shards <unit count>` with one `--only` per hooks job gives
   one time per unit; append the table (unit → seconds, commit, machine) under a new `## Measured —
   test-hooks.sh units` section of `research.md` (AC1 names research.md) and summarise it in the handoff. Fix the local default `KIT_SUITES_SHARDS`
   (proposed 12) so the slowest shard is ≤ ~1.5× the mean under round-robin; if round-robin cannot
   reach it, stop and amend the plan (a weights table is a plan change, not an EXECUTE choice).
6. **Union proof at full scale (once)** — run `kit-suites.sh` on the branch: every job `ok`, and the
   sum of the case counts read off the hooks shards' `ok` lines (each ends with the shard's
   `Hook fixtures: M case(s), all green.`, KS6) equals step 1's reference total. Record wall time, per-job times
   and the CASES sums in the handoff (AC "Local ship wall time … measured and written in the handoff").
   Check the real tree after the run: `git status --porcelain` empty except the pass's own edits, no
   `.claude/.tdd-red/` leftover, `.claude/.kit-health.jsonl` diff noted (trap PX11).
7. **Prompts** — `plan.md:338` template line 5, `orchestrate.md` Phase 4 block line `5. Tests`, the
   vitest decision in `ship.md` gate fence + its comment, overlay `extra-gates`, `ci.md` one sentence
   under the "two steps" note (the ship dedups locally; CI keeps both). Then TS1-TS3 contract cases.
8. **Settings + install** — 4 allow entries in `.claude/settings.json` (guarded path: asks), the same
   4 in `install.sh` `RETIRED_ALLOWS` (:395-396 neighbourhood). Then TS2's allow/retired lines.
9. **CI** — rewrite `.github/workflows/kit-ci.yml` (guarded path: asks) per `## Contracts`; amend K2a
   and K2b; add TS4, TS5. `actionlint .github/workflows/*.yml` clean.
10. **Suites touched** — `test-kit-suites.sh`, `test-workflow-contracts.sh`, `kit-lint.sh`,
    `kit-doctor.py`. The full set runs once, at ship, through `kit-suites.sh` (this pass's own rule).
11. **Refactor** — dedupe the runner's report code under a green `test-kit-suites.sh`; no case edited.

## Parallel lots (inside this track, same tree)
none — fully sequential (steps 3/4 share the red suite; steps 7-9 all touch `test-workflow-contracts.sh`).

## Track isolation
- Worktree: none, single track — branch `feat/test-speed` off `main` at EXECUTE.
- Shared foundations touched: `.claude/settings.json`, `install.sh`, `.github/workflows/kit-ci.yml`,
  `.claude/hooks/test-hooks.sh`, `.claude/hooks/test-workflow-contracts.sh` — no other kit pass runs
  beside this one until it is merged.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/test-kit-suites.sh | Create | KS1-KS16: shard listing and execution of test-hooks.sh + runner behaviour on a stub tree |
| .claude/hooks/kit-doctor.py | Edit | `test-kit-suites.sh` added to `NON_HOOKS` (not a hook; installed with its allows retired) |
| .claude/scripts/kit-suites.sh | Create | parallel runner: every suite, test-hooks.sh in N shards, kit-doctor |
| .claude/hooks/test-hooks.sh | Edit | dispatch only: `UNITS` array, `--list-units`, `--shard i/N`, unknown `--` flag → exit 2 |
| .claude/hooks/test-workflow-contracts.sh | Edit | TS1-TS5 added; K2a, K2b rewritten (see Test plan) |
| .claude/commands/loop/plan.md | Edit | template `5. Tests` line: touched suites only, full set at ship |
| .claude/commands/loop/orchestrate.md | Edit | Phase 4 `5. Tests` line: same rule |
| .claude/commands/loop/ship.md | Edit | gate fence: one vitest invocation, decided by the `test:coverage` script shape |
| .claude/overlays/commands/loop/ship.md | Edit | `extra-gates`: add `.claude/scripts/kit-suites.sh` |
| .claude/skills/templates/ci.md | Edit | one sentence: ship runs vitest once, CI keeps two steps |
| .claude/settings.json | Edit | 4 allow entries (below) |
| install.sh | Edit | the same 4 entries in `RETIRED_ALLOWS` |
| .github/workflows/kit-ci.yml | Edit | jobs `lint`, `suites`, `hooks` (matrix 1..6), aggregate `kit` |

Permission widening:
Bash(.claude/scripts/kit-suites.sh)
Bash(.claude/scripts/kit-suites.sh *)
Bash(bash .claude/hooks/test-kit-suites.sh)
Bash(bash .claude/hooks/test-kit-suites.sh *)

## Contracts

**`test-hooks.sh` argv (new words; every existing `--xx-only` unchanged)**
- `--list-units` → the full `UNITS` list, one per line, exit 0, nothing run.
- `--shard i/N` → runs `UNITS[k]` for every k with `k mod N == i-1`; `1 ≤ i ≤ N ≤ ${#UNITS[@]}`,
  both decimal integers without sign or leading zero; anything else → `usage: … --shard i/N` on
  stderr, exit 2, nothing run.
- `--shard i/N --list-units` → that shard's units, one per line, exit 0, nothing run.
- List and run read one selector's output. `CWK_UNIT_TRACE=<file>`: each unit name appended just
  before its call; `CWK_UNIT_NOOP=1`: calls skipped, trace kept (test seam, KS16).
- no argument ≡ `--shard 1/1`. First word starting with `--` and not known → exit 2.
- Exit: 1 with `N fixture failure(s) across M case(s).` when `FAILURES > 0`; else 0 with
  `Hook fixtures: M case(s), all green.` (shard runs print the same lines; M counts that shard).

**`.claude/scripts/kit-suites.sh`**
- Root: `git rev-parse --show-toplevel` from the script's own directory.
- Jobs, in this order: every executable-or-not `.claude/hooks/test-*.sh` except `test-hooks.sh`
  (sorted), then `test-hooks.sh [i/N]` for i = 1..N, then `kit-doctor` (`python3 .claude/hooks/kit-doctor.py`).
- Options: `--shards N` (default `KIT_SUITES_SHARDS`, constant fixed at EXECUTE step 5, proposed 12),
  `--list-jobs` (names only, nothing run), `--only <job>` (repeatable; exact job name). Unknown option,
  non-integer or zero `--shards`, unknown `--only` name → usage on stderr, exit 2, nothing run.
- Env: `KIT_SUITES_JOBS` (parallel cap, default `nproc`), `KIT_SUITES_TIMEOUT` (per job, seconds,
  default 1800; `timeout -k 10`).
- Per job, one line as it ends: `kit-suites: <job> ok (<s>s) — <the job's last non-empty output line>` | `kit-suites: <job> FAIL (exit <n>)` |
  `kit-suites: <job> FAIL (not executable)` | `kit-suites: <job> TIMEOUT (<s>s)`; under a red line, the
  job's `FAIL …` lines, or its last 20 lines when it printed none.
- End: `kit-suites: <n> job(s), <r> red, <s>s wall`; exit 1 iff r > 0, else 0. No retry, ever.
- Per-job logs in one `mktemp -d`, removed by an EXIT trap.

**`ship.md` vitest decision (installed projects)** — replaces the two lines `pnpm test:run` /
`pnpm test:coverage` in the gate fence by one block:
```bash
if jq -e '(.scripts["test:coverage"] // "") | test("vitest run") and test("--coverage")' package.json >/dev/null 2>&1
then pnpm test:coverage   # run-once with coverage: runs every test AND checks the floor, vitest once
else pnpm test:run        # no run-once coverage script: tests only, the floor is skipped in one line
fi
```
Attempt key: `coverage` when the first branch ran, `test` otherwise (`orchestrate.md:113-116` keys unchanged).

**`kit-ci.yml`**
- `lint` job: today's checkout, jq, lint tools, JSON, shellcheck, ruff, actionlint, assembled-target steps.
- `suites` job: checkout, jq, then one `run: .claude/hooks/<suite>.sh` step per suite except
  `test-hooks.sh` (today's 14 steps + `test-kit-suites.sh`), then `run: python3 .claude/hooks/kit-doctor.py`.
- `hooks` job: `strategy: { fail-fast: false, matrix: { shard: [1, 2, 3, 4, 5, 6] } }`, checkout, jq,
  `run: .claude/hooks/test-hooks.sh --shard "${{ matrix.shard }}/6"`.
- `kit` job: `needs: [lint, suites, hooks]`, `if: always()`, one step that exits 1 unless
  `needs.lint.result`, `needs.suites.result` and `needs.hooks.result` are all `success`.
- Every job: `timeout-minutes: 45`, checkout `persist-credentials: false`, `fetch-depth: 0`; every
  `uses:` SHA-pinned with its tag (4 total: 3 checkouts + ruff). No `|| true`, no `continue-on-error`.

## Test plan (gate — validated by the user before EXECUTE)

Test-first (front/backend layers): **none** — no `utils`/`mapper`/`repository`/`services` file in this
pass. Kit convention: `test-kit-suites.sh` is written first and observed red (write chain step 2).
The plan corrects nothing: no reproduction case.

### Test-first by kit convention — `.claude/hooks/test-kit-suites.sh` (new)

**Core behaviour — the shards of the real `test-hooks.sh` (list mode, and KS16 in no-op run mode; no case runs; every call bounded, see step 2)**
- [ ] KS1 `test-hooks.sh --list-units` prints, one per line and without duplicate, exactly the `run_*` functions the file defines except `run_case`, with `run_fixture_sweep` first and `run_addon_imported_symbols` last — a block defined but not listed fails here
- [ ] KS2 for N in 1, 2, 6, 7, 12 and N = the unit count, the N lists `--shard i/N --list-units` are pairwise disjoint, none is empty, and their union equals `--list-units`
- [ ] KS3 `--shard 1/1 --list-units` equals `--list-units`, `run_fixture_sweep` is in shard 1 for every N of KS2, and two calls of `--shard 3/7 --list-units` print the same lines

**Business rules — refusals, nothing runs**
- [ ] KS4 `--shard` with `0/3`, `4/3`, `1/0`, `a/b`, `3`, `1/3/5`, `01/3`, an empty value, or N above the unit count exits 2 with a usage line on stderr and no `Hook fixtures` line on stdout
- [ ] KS5 an unknown first word starting with `--` (`--shrad 1/2`, `--list-unit`) exits 2 with a usage line, instead of running the whole suite
- [ ] KS16 with `CWK_UNIT_NOOP=1 CWK_UNIT_TRACE=<file>`, running `--shard i/N` for N in 2 and 7 traces exactly the lines `--shard i/N --list-units` prints, in order, the concatenated traces over i, sorted, equal `--list-units` sorted, and the unsharded run traces exactly `--list-units`

**Core behaviour — the runner, on a git-initialised scratch tree** (copy of `kit-suites.sh`; stub `test-a.sh`, `test-b.sh`; a stub `test-hooks.sh` implementing `--list-units`/`--shard` over 5 fake units; stub `kit-doctor.py`)
- [ ] KS6 all stubs green → exit 0, exactly one `kit-suites: <job> ok` line for each of `test-a.sh`, `test-b.sh`, `test-hooks.sh [1/2]`, `test-hooks.sh [2/2]` (with `--shards 2`), `kit-doctor`, each `ok` line ending with that stub's last output line (stub `test-a.sh` prints `A: 3 case(s), all green.` last → its line ends with it), and the summary line `kit-suites: 5 job(s), 0 red`
- [ ] KS7 `test-b.sh` prints `FAIL b / case-1: broken` and exits 1 → runner exits 1, prints `kit-suites: test-b.sh FAIL (exit 1)` followed by that FAIL line, and every other job still reports `ok`
- [ ] KS8 fake unit 4 of the stub `test-hooks.sh` fails → with `--shards 2` the runner exits 1 and names `test-hooks.sh [2/2]` (units 2 and 4) as `FAIL` with the unit's FAIL line, `test-hooks.sh [1/2]` stays `ok`
- [ ] KS9 the union of the stub's shard runs executes each of the 5 fake units exactly once (each unit appends its name to a log file; the sorted log equals the literal list `u1 u2 u3 u4 u5`), for `--shards 1`, `2` and `5`

**Business rules — red is red**
- [ ] KS10 a job killed by `kill -9 $$` with no FAIL line → `FAIL (exit 137)`, its last lines printed, runner exit 1
- [ ] KS11 with `KIT_SUITES_TIMEOUT=2`, a job sleeping 60 s → `TIMEOUT`, runner exit 1, the runner returns within 20 s, and no process of that stub remains afterwards
- [ ] KS12 a suite committed without the exec bit (mode 644) → `kit-suites: test-c.sh FAIL (not executable)`, runner exit 1
- [ ] KS13 a job that fails on its first run and would pass on a second (counter file) → `FAIL`, runner exit 1, counter file reads `1` (no retry)
- [ ] KS14 jobs run concurrently: three stubs that each write a marker and wait (≤ 10 s) for the other two markers all report `ok` with the default cap; with `KIT_SUITES_JOBS=1` at least one reports `FAIL`

**Edge cases — the interface**
- [ ] KS15 `--list-jobs --shards 3` prints the 6 job names in the contract's order and writes no marker; `--only test-a.sh` runs that job alone; an unknown option, `--shards 0`, `--shards x` and `--only nope` each exit 2 with a usage line and run nothing

### Test-after — `.claude/hooks/test-workflow-contracts.sh` (pins, outside the freeze)
New:
- TS1 `plan.md` template line `5. Tests` and `orchestrate.md` Phase 4 line `5. Tests` both say the suites the diff touches only and that the full set runs once, at ship; neither tells EXECUTE to run the full set
- TS2 the kit overlay's `## extra-gates` holds `.claude/scripts/kit-lint.sh` and `.claude/scripts/kit-suites.sh`; `.claude/settings.json` allows the 4 widening entries; `install.sh` `RETIRED_ALLOWS` holds the same 4 and the target prompt allows (`HP_KIT`) hold none (K4f's shape)
- TS3 the vitest decision block, extracted from `ship.md` and run in a scratch dir with a stub `pnpm` logging its argv: (a) `"test:coverage": "vitest run --coverage"` → log is exactly `test:coverage`; (b) no `test:coverage` script → exactly `test:run`; (c) `"test:coverage": "vitest --coverage"` (watch shape) → exactly `test:run`; (d) no `package.json` → exactly `test:run`
- TS4 `kit-ci.yml` has jobs `lint`, `suites`, `hooks`, `kit`; `hooks` has `fail-fast: false`, matrix `shard: [1, 2, 3, 4, 5, 6]` and runs `test-hooks.sh --shard "${{ matrix.shard }}/6"` where 6 equals the matrix length; `kit` has `needs: [lint, suites, hooks]`, `if: always()`, and a step naming `needs.lint.result`, `needs.suites.result`, `needs.hooks.result` against `success`; every suite-running job installs jq
- TS5 every `.claude/hooks/test-*.sh` except `test-hooks.sh` has a `run: .claude/hooks/<name>` step in `kit-ci.yml` (a new suite cannot be forgotten in CI)

Rewritten (test-after shell suite, outside the freeze — no `.tdd-unfrozen` line, no guarded-block id):
- K2a — title unchanged; body: `test-hooks` leaves the `k2_suite` loop (its plain `run:` step is gone), the shard line is pinned by TS4. Every other K2a needle stays.
- K2b — title unchanged; body: `uses:` count `-eq 2` → `-eq 4` (3 checkouts + ruff); the SHA + tag regex unchanged.
- Untouched and expected green: K2c, K2d, K2e, K4a-K4g, WT10, WT10.2, PK72.6, NC5.

### Measured, not a case (handoff)
- Step 6: sum of shard `CASES` == unsharded `CASES`; wall time of `kit-suites.sh`; per-job times.
- On the PR: CI wall time per run.

## Vigilance (carried from research)
- The union of shards equals the default run: KS1+KS2 on the list, step 6 on the CASES total — check both happened.
- `test-hooks.sh` unknown argv used to run everything: KS5 must be red before step 3.
- `set -e` + per-block `exit 0`: a shard's exit reflects `FAILURES` (the shared tail), not reaching the end.
- Timing shims (`sleep 3/5`, 3 s git cut) under 16+ parallel jobs: a flake is reported red, never retried (KS13); if step 6 shows one, lower the cap or N, do not add a retry.
- Real-tree writes under parallel load: `.claude/.tdd-red/` marker (unique name) and a possible `.kit-health.jsonl` append (PX11) — step 6 checks the tree after the run.
- A killed / timed-out job is red (KS10, KS11), and a timed-out job leaves no orphan.
- Ship never relies on CI: the overlay runs `kit-suites.sh` (every suite), CI is additive.
- Vitest: only a run-once `vitest run … --coverage` script replaces `test:run` (TS3c).
- F3: CI runs 6 shards, local 12 (open question 5, at the gate); if 6 is kept, KS2 includes N=6.
- F4: step 5 also writes the `kit-doctor` job time into research.md's table (the spec's measure list names `kit-doctor.py`).
- Q4: KS7/KS8 stubs print their `FAIL` line on stderr, as every real suite's `fail()` does; the runner captures both streams.
- Q5: KS14 sets `KIT_SUITES_JOBS=3` explicitly (a 2-vCPU runner would fail it); KS11's 20 s bound must hold under the kit's own parallel load.
- Q6: ship.md vitest block — kit-doctor's fence readers only see lines starting with `pnpm` (kit-doctor.py:509, :632): keep `pnpm test:run` / `pnpm test:coverage` each at a line start; the `jq` probe must not add a prompt (an allowed form, or say so); the `Gates:` summary line (ship.md:359) names the one that ran.
- Q7: the overlay says `kit-suites.sh` runs at every ship whatever the diff (ship.md:69's "when the diff touches its surface" does not apply); its Bash call runs with `run_in_background` or a timeout above its wall time; the new ci.md sentence holds no `kit` in backticks (K3b).
- Q8: `CWK_UNIT_NOOP` / `CWK_UNIT_TRACE` left exported would make every hooks shard `ok` with 0 cases — `kit-suites.sh` unsets both (and `CWK_CASE_PREFIX`) for its jobs; review checks it.
- `kit-ci.yml` and `settings.json` edits ask (guarded paths); a new suite is committed 100755 (kit-health 3990).
- K2c's `timeout-minutes: 45` and `persist-credentials: false` greps still match with 4 jobs — they check presence, not count; each job must carry both anyway (contract).
- `docs/ADAPTATION.md:241` says check `kit` is required; the ruleset does not enforce it — the aggregate keeps the name `kit` so the doc's name stays right; enforcement is open question 3.

## Acceptance criteria (carried from the entry artifact)
Pass A
- [ ] `research.md` holds a measured table: suite (and `test-hooks.sh` block) →
      seconds, on this machine, with the commit measured.
- [ ] A pass's EXECUTE no longer prescribes a full-set run; ship still runs the
      full set, enforced by a contract case.
- [ ] The parallel runner runs every case of every kit suite: the union of shards
      equals the unsharded case list (checked by a case, not by eye), and a red
      case in any shard makes the runner exit non-zero and name it.
- [ ] Local ship wall time for the kit suites drops to ≤ the longest shard + a
      small overhead, measured and written in the handoff.
- [ ] In an installed project with a coverage config, ship runs vitest once; with
      no coverage config, `test:run` still runs.
- [ ] `kit-ci.yml` runs the suites as matrix legs; a red leg makes the aggregate
      check red; actionlint passes; CI wall time per PR measured on the PR.

## Plan critic
- completeness: 88 (pass 1: 72)
- quality: 85 (pass 1: 58)
- surviving blockers: none — pass 1 F1, Q1, Q2, Q3 fixed by the rewrite; F2 refuted by the verifier; F3, F4, Q4-Q8 in Vigilance

## Gate
- 2026-12-13 go (user, Plan gate)
- Contract: as written (user, same call)
- widening Bash(.claude/scripts/kit-suites.sh) → go
- widening Bash(.claude/scripts/kit-suites.sh *) → go
- widening Bash(bash .claude/hooks/test-kit-suites.sh) → go
- widening Bash(bash .claude/hooks/test-kit-suites.sh *) → go
- Frozen cases to amend: none (kit shell suites, outside the freeze; K2a/K2b body rewrites declared in Test plan)
- Q1 test-hooks.sh block timing → measured at EXECUTE step 5 once shards exist, appended to research.md; local default shards fixed there (proposed 12)
- Q2 shard selector → `--shard i/N` round-robin over one `UNITS` list, one selector for list and run (KS1-KS3, KS16)
- Q3 required check `kit` on main → not in this pass; asked separately after merge (remote ruleset)
- Q4 vitest dedup → by `test:coverage` script shape (`vitest run` + `--coverage`), TS3
- Q5 CI shards → 6 fixed legs, local 12; each split proven complete (KS2 includes 6 and 12)
- amended 2026-12-13 (user, step 5 stop): round-robin cannot reach 1.5× mean (run_shell_guard_cases = 624 s of 2071 s); CI legs 6 → 12 (N=6 max 1194 s, N=12 max 672 s); step 5 criterion → slowest shard ≤ longest unit + 10 %; splitting shell_guard/git_guard → follow-ups / pass B. Applies to `## Contracts` kit-ci.yml (`shard: [1..12]`, `--shard "${{ matrix.shard }}/12"`) and TS4 (12 = matrix length).
- added 2026-12-13 KS17 (runner keeps the caller locale): reproduction of the step 5 red (runner exported LC_ALL=C → shard 18/95 BD31/BD32 red); red observed, then fixed.
