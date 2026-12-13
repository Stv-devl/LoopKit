# Research: test-speed — pass B   (entry: docs/specs/test-speed.md)
Token profile: critical

Pass A (shipped, PR #52, main 989855b): its research — measured table, per-unit times,
shard decision — is `git show 989855b:docs/work/test-speed/research.md`. Numbers pass B
relies on: the full kit set through `.claude/scripts/kit-suites.sh` takes ~11-12 min wall on
16 cores (664 s / 696 s / 718 s measured), CI 7 min 30 per PR.

## Pattern to follow
- **Tree fingerprint**: `snapshot_tree()` in `.claude/hooks/kit-gate-route.py:128-136` — a
  temp `GIT_INDEX_FILE`, `read-tree HEAD` (or `--empty`), `add -A`, `write-tree`, returns a
  tree sha. Covers tracked edits, unstaged edits, untracked non-ignored files; excludes ignored
  files (`add -A` honours `.gitignore`); never touches the real index or refs (only loose
  objects in `.git/objects`). It is used by `command_snapshot` (`:595-601`) to write
  `docs/work/<slug>/fix-base`.
- **Machine-local record**: `loop-record.py` — `.claude/.loop-record.json`, gitignored
  (`.gitignore:68-69`), written atomically (`write_record` `:285-300`, mkstemp in the same dir
  + `os.replace`) under an `flock` (`locked` `:154-165`, `O_NOFOLLOW`).
- **Kit script + paired suite**: `kit-X.py` ↔ `.claude/hooks/test-X.sh` (gate-route, attempts,
  pr-assets, audit-surface…); fixture pattern `test-gate-route.sh:6-30` (scratch git tree,
  `CLAUDE_PROJECT_DIR`, `python3 -I`, a `refused` helper for exit 2), `test-pr-assets.sh:67-78`
  `mkrepo`. Registration as pass A did: `kit-doctor.py` `NON_HOOKS` (`:976-983`),
  `install.sh` `RETIRED_ALLOWS` (`:388-398`) for kit-only allows, `.claude/settings.json`.

## Wiring points
- **Review start**: `.claude/commands/loop/review.md` — Stage 0 `:21`, Stage 1 FIND fan-out
  `:82`, "do not poll / do not sleep" `:103-105`, e2e-tester launched in the same message
  `:138-150`, PR screenshots decision `:162-181`, Stage 3 route `:221`/`:240-265`.
- **Fix batches change the tree mid-review**: `.claude/commands/loop/orchestrate.md:458-480`
  (snapshot → implementer/Codex → re-review round + 1). No text says to re-run any test set
  after a fix batch; only reviewers (`:474-480`) and screenshots (`review.md:175`) re-run.
- **Ship gate**: `.claude/commands/loop/ship.md:30-72` fence (vitest decision `:42-50`),
  `## extra-gates` slot `:74-78`, green rule `:80-82`, `Gates:` output line `:365`; kit overlay
  `.claude/overlays/commands/loop/ship.md:7-22` (`kit-suites.sh` at `:13`, "runs at every ship
  … `run_in_background`" at `:19-21`).
- **Runner**: `.claude/scripts/kit-suites.sh` — ROOT from the script's own location (`:18`),
  jobs `cd "$ROOT"` (`:138`); exit 0 green / 1 red / 2 usage / 129-130-143 on a signal
  (`:116-120`); per-job output only on stdout, logs in a `mktemp -d` removed on exit (`:84-85`);
  summary `kit-suites: N job(s), M red, Ws wall` (`:202`). **No result file, no fingerprint, no
  completeness marker.**
- **Restarts**: `orchestrate.md:105-109` (`.restart-ready`, two restarts per feature), resume
  rules `:216-239`: a background process from before a restart is not visible to the new
  session; only files survive.

## Reusable
- `snapshot_tree()` logic (temp index + `add -A` + `write-tree`) — but `kit-gate-route.py` is a
  hyphenated script run with `python3 -I`, not importable: reuse means a copy in the new script
  or a shared module.
- `loop-record.py` atomic-write + lock pattern for the record file.
- `kit-suites.sh` exit code + summary line as the "complete" signal (reached `:202` = complete).
- Settings already allow `.claude/scripts/kit-suites.sh` and `*` (`settings.json:67-68`).

## Blast radius
- Prompts: `review.md` (start step), `ship.md` (reuse-or-run rule + `Gates:` line), kit overlay
  `ship.md` (`:19-21`), `orchestrate.md` Phase 5 (fix batch → record invalidated) — plus
  `docs/Claude_Workflows.md` if it describes the gates.
- New kit script (fingerprint + record + decision) and its suite; `.gitignore` line for the
  record beside `:68`; `kit-doctor.py` `RUNTIME_PATHS` (`:964-968`) and `NON_HOOKS`;
  `kit-track.py` `SKIP_NAMES` (`:37`) so a kit-local track does not copy the record back;
  settings/`RETIRED_ALLOWS` or the shipped allow list (`install.sh:401-409`) depending on Q1.
- Contract pins to keep green (`.claude/hooks/test-workflow-contracts.sh`): TS1 `:2238-2246`,
  TS2 `:2247-2261` (overlay holds the exact lines `.claude/scripts/kit-lint.sh` and
  `.claude/scripts/kit-suites.sh`, `grep -Fxq`), TS3 `:2263-2285` (vitest block), K4c
  `:927-929`, `:956-957` (ship step 4 needles), NC4/NC6 `:2204-2236`, PK21 `:1357-1362`,
  AMC11/11.2/20.4/23.5 `:1612-1657`, review.md T8 `:1196`, T13 `:1206`, AMC13 `:1617`; forbidden
  words in ship.md `:55`, `:592`.
- `kit-doctor.py` fence readers: `check_gate_allowlist` `:494` (first ```bash block after
  `### 1. Gates`; every `^\s*pnpm` line must be allowed), ci-scripts `:630-633`, audit-flags
  `:688-692` — a reuse rule must keep the fence the first bash block, keep its `pnpm` lines.

## Live DB state
n/a — no data model (spec `Data model: none`).

## External surface
n/a — no third party. Claude Code's background-task behaviour is observed in this repo only:
a `run_in_background` result is a notification to the launching session
(`.claude/overlays/commands/loop/ship.md:21`, `orchestrate.md:363-366` codex precedent); nothing
persists it [observed, this session].

## Traps (points of vigilance for the review)
- **Review writes tracked files.** `docs/work/<slug>/` is versioned except `handoff.md`,
  `codex-last-message.txt`, `pr-body.md` (`.gitignore:115-126`); review writes
  `route-review-N.json`, `follow-ups.md`, `attempts.json`, `fix-base`, the `## Gate` Edit,
  `audit-1.json`. A whole-tree fingerprint taken at review start never equals ship's → reuse
  never fires. `kit-gate-route.py` already defines `:(exclude)docs/work/<slug>` (`:79-81`) but
  `snapshot_tree` does not apply it.
- **Staged vs worktree.** `snapshot_tree` hashes the worktree only: a staged change reverted in
  the worktree (or a worktree edit left unstaged while the index holds another) is invisible,
  yet the commit takes the index. The spec counts "index tree + working-tree changes + untracked
  non-ignored" → the fingerprint must cover the real index tree too.
- **The record must not dirty the tree.** Under `docs/work/` it would change its own
  fingerprint; it belongs in a gitignored `.claude/.<name>.json`, atomic write.
- **Runs write into the real tree.** `test-hooks.sh` writes `.claude/.tdd-red/` markers
  (`:315`, `:334`), `hook-lib.sh:163` appends `.kit-health.jsonl` — both ignored, so harmless to
  a `--exclude-standard`/`add -A` fingerprint; no suite was audited for writes to non-ignored
  paths → fingerprint at start AND at end, record valid only if both equal.
- **Fix batch / new review round** changes the tree: the running or finished record must not
  be reused (the fingerprint handles it if computed at ship; a run still in progress whose tree
  moved must count as stale).
- **Still running / killed / restart**: spec says a run still in progress → run the full set;
  after a restart the process may still run (orphan) — two runs in parallel on one tree.
- **Machine contention**: ship.md `:76` and `e2e-playwright/SKILL.md:222-226`: e2e never
  alongside vitest (timeouts turn into intermittent reds). Review launches e2e-tester and the
  screenshot capture (`review.md:138-181`) at the same moment a background full set would start.
- **Attempts key**: does a reused green clear the gate's `attempts.json` key like a run would?
- **Fence parsers**: keep the gate fence the first bash block after `### 1. Gates`, keep the
  `pnpm` lines at line start (kit-doctor `:494`, `:630`).
- **Ship modifies the tree after gates**: step 4 first removes `.tdd-unfrozen` lines (tracked)
  before the commit (`ship.md:174-185`) — the fingerprint check must happen at the gate step,
  and a reuse must not survive an edit to a test-relevant file between review and ship.
- **Runner ROOT = script location**: run the tree's own `kit-suites.sh` (a worktree runs its
  own copy).

## Open questions
1. **Scope**: the spec's pass B (`docs/specs/test-speed.md:34-40`) never says kit or installed
   project. Kit repo only (`kit-suites.sh` via the overlay), or also installed projects (the
   ship fence's vitest run + a backend runner in `extra-gates`)?
2. **What the fingerprint excludes**: exclude `docs/work/<slug>/` (the loop's own state) — or
   all of `docs/work/`, or only named files? Without an exclusion reuse can never happen.
3. **When to start**: at review start in the same message as the reviewers (contends with
   e2e-tester + screenshots on the same machine), or after stage 1 / after the last fix batch
   (later start, less overlap, less saving)? In the kit repo there is no e2e, so contention is
   only installed-project relevant.
4. **After a fix batch**: restart the background run on the fixed tree (another ~12 min), or let
   ship run it (no saving on any pass that needed fixes — pass A needed 2)?
5. **A run still in progress at ship**: run the full set again in parallel (spec as written:
   "still running → run"), or wait for it when its fingerprint still matches (spec OUT says ship
   never relies on CI, not on its own run)? Waiting would contradict "still running → run".
6. **Attempts**: does a reused green record clear the gate key (`attempts.json`) as a run does?
