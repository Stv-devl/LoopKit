# Research: auto-asks-leak   (entry: docs/specs/auto-asks-leak.md)
Token profile: critical

Probes: 3 explorers (shell-guard asks · git cd proof · read-only agent prompts), plus main-thread
reads of `test-hooks.sh:8947-9065` and `docs/specs/shell-guard-target-tree.md:30-40`. No DB, no
third party.

## Pattern to follow
- **Auto conversion at the sink**: `enforce-git-workflow.sh:172-187` — `ask()` resolves the
  session tree (`BASE_DIR`/cwd, else `CLAUDE_PROJECT_DIR`) and, under `cwk_auto_mode`
  (`hook-guarded.sh:587-603`), emits `deny "auto mode — blocked stop: $1"`. Every python `ask(text)`
  row reaches it through `DESTR` (`:2532`).
- **Same mechanism already in the shell guard, partially**: `ask_or_block()`
  (`prevent-destructive-commands.sh:749-754`) keyed on `GUARD_AUTO` (`:255-260`, the command's
  own cwd tree), used by 3 call sites (`:1183` guarded config, `:1192` protected-dir delete,
  `:1195` protected-dir move).
- **Read-only git after a cd**: the `proven` expression (`enforce-git-workflow.sh:1768-1771`) +
  `read_only_call` (`:598-602`, `READ_SUBS` `:313-314`, `READ_BRANCH_FLAGS` `:315-316`) +
  `cd_proven` (`:626-629`). Option tables to copy for a grep allowlist: `classify(args, family)`
  (`:473`), `FETCH_*` (`:329-352`), short-cluster scan as `is_force` (`:443-451`).
- **Agent shell line**: the verbatim "Never run an inline program …" line in six read-only agents
  (`explorer.md:24`, `plan-critic.md:14` unquoted, `reviewer.md:26`, `verifier.md:26`,
  `story-critic.md:23`, `security-auditor.md:23`); house wording for cwd rules in
  `implementer.md:57-59`, `test-writer.md:140-142`, `github.md:153-157`.

## Wiring points
- `prevent-destructive-commands.sh:74` `ask()` — the single sink of the 15 direct asks; `decide`
  logs to `.kit-health.jsonl` (`:57-58`).
- `GUARD_AUTO` computed at `:255-260`, before every ask site (all at `:1059` or later).
- Per-target guarded logic: `guard_tree_auto` (`:700-711`), `guard_guarded` (`:718-746`); the
  guarded-path ask at `:1174-1177` (deny via `GUARD_ASK_G_AUTO`, else ask).
- Degraded-config path: `hook-lib.sh:72-92` `__cwk_exit` converts only when `CLAUDE_PROJECT_DIR`
  is an absolute auto tree (`:78-80`); `cwk_cfg_reason` sets `__CWK_DECIDED=1` (`:62-66`) so the
  trap skips the conversion.
- Git: `BASE_DIR` = hook-input cwd (`enforce-git-workflow.sh:121-124, 222`), passed as
  `sys.argv[2]`; `directory` changes only by `-C` (`:1722-1723`, joined to the current
  `directory`, i.e. to `base`, never to a cd target) and `--git-dir`/`--work-tree` (`:1739-1742`);
  `note_cd` (`:581-595`); `foreign_verdict` (`:632-641`); bash-side fallback ask `:2505` (only
  `?fb-merge` rows from `fallback_rows` `:1933-1952`).
- Agents: `.claude/agents/{explorer,plan-critic,reviewer,arbiter,verifier,story-critic,security-auditor}.md`;
  installed by `install.sh:365` glob — no manifest, no checksum, no addon copy.
- Contract pin: `test-workflow-contracts.sh:1955-1957` (PK59, loop over 6 agents — arbiter absent).

## Reusable
- `ask_or_block`, `cwk_auto_mode`, `guard_tree_auto` — do not re-implement auto detection.
- Fixture helpers (`test-hooks.sh`): `tt_trees <main> <mode> <s1-mode>` (`:8933`), `tt_record`
  (`:8919`), `am_tree` (`:6425-6452`), `pd_probe <dir> <cmd> [sub]` (`:3173`),
  `g15_expect <id> <verdict> <out> [needles]` (`:1275`), `git_hook_probe` (`:1189-1199`),
  `am_cmd` (`:7243`). Blocked-stop cases to copy: TT16 (`:9058`), TT17 (`:9064`), DG4 (`:6474`),
  AM65 (`:7262`). cd-git cases: G15.37–G15.37i (`:1454-1479`) in `run_git_foreign_repo_cases`
  (`:1431`); jsonl harness rows G22.109* / G25.25-28 (`fixtures/_harness/git-guard.jsonl`).

## Blast radius
**Item 1 — shell guard asks (15 direct `ask` sites):**

| line | ask | today in auto | target in auto |
| --- | --- | --- | --- |
| 1059 | `loop-record.py --release` | already denied at `:1057-1058` | unchanged (moi-only ask) |
| 1150 | secret read | ask | blocked stop (cwd tree) |
| 1165 / 1168 | parse failure / unreadable package-runner call | ask | blocked stop |
| 1171 | guard unavailable | ask | blocked stop |
| 1177 | guarded path, **target tree moi** | ask (by design, see trap T1) | open question Q1 |
| 1180 | snapshot rewrite | ask | blocked stop |
| 1186 | Vitest cache delete | ask | blocked stop |
| 1189 | option off the safe list | ask | blocked stop |
| 1198 | tool option targets a path | ask | blocked stop |
| 1201 | write outside the project | ask | blocked stop |
| 1204 | recursive rm | ask | blocked stop |
| 1289 | whole-folder formatter | ask | blocked stop |
| 1293 | codegen target | ask | blocked stop |
| 1297 | TS source from the shell | ask | blocked stop |

**Other hooks that can emit `ask`:**
- `enforce-git-workflow.sh` — converts already (`:175-187`).
- `protect-files.sh:101, 499` — auto-tree files denied first (`:244-279`); `:499` only for a
  file whose own tree is moi (same target-tree question as Q1).
- `tdd-freeze-tests.sh:87-89` degraded-config `notice()` → ask, **not converted** (`__CWK_DECIDED`).
- `enforce-architecture.py:203-222` degraded `decide("ask")`, **not converted** (no auto check).
- `hook-lib.sh:89` raw printf fallback when jq fails — not converted (no jq = cannot read the record either).
- Deny-only or no ask: `no-any-type.sh`, `no-forbidden-icons.sh`, `tdd-require-red.sh`,
  `english-comments.py`, `loop-record.py`, `auto-approve-config.sh` (allow), eslint/format hooks,
  `kit-*.py`.

**Tests that assert an ask in an auto cwd tree today (will move):** TT13 (`test-hooks.sh:9038-9041`,
`mv /tmp/a vite.config.ts`, auto main, no needle — the ask it hits must be identified at plan time),
and, depending on Q1, TT3 (`:8966`), TT4 (`:8972`), TT6 (`:8984`). TT14/TT10 run with a moi cwd
and stay asks.

**kit-doctor** counts asks per hook from the journal (`kit-doctor.py:1580-1606`): converted asks
log as `deny`, counts shift (expected, no fix).

**Item 2 — git after a cd:** why each EcoCrew command asks today:
- `cd /P/frontend/src && git grep …` — `grep` ∉ `READ_SUBS` → `proven` false → `moved` → ask.
- `cd /P/frontend/src && cat …; git -C /P grep …` — same, and `-C /P` fails `directory == base`
  unless the session cwd is `/P` exactly. `state["prior"]` plays no part (it feeds only `addv`
  and `destructive_verdict`, `:1761, :1767`).
- `cd /P && git remote get-url origin` — `remote` is in no table (`READ_SUBS`, `DESTRUCTIVE_RULES`
  `:1671-1676`, `NETWORK_SUBS` `:320`, `KIT_SUBS` `:1193`).
- `directory == base` is trivially true without `-C` (`directory` starts as `base`); it is the
  gate only when a `-C` follows the cd (read at `:1768-1771`).
- The string "follows a cd" exists only in `enforce-git-workflow.sh:635, 2505`; the shell guard
  and `shell_targets.py` do not emit it.

**Item 3 — prompts:** 7 agent files; PK59 needles; no line budget on agent files
(`kit-doctor.py:1497-1540` checks rules/CLAUDE.md only). `orchestrate.md:136-141` is the main
thread's version of the same rule.

**Docs describing the shell asks as still asked in auto:**
- `.claude/commands/loop/orchestrate.md:65-70` ("The shell asks the hook keeps (nobody answers
  them in `auto`) are never issued either") — wording to update to "are blocked stops".
- `docs/specs/auto-mode.md:40` ("every non-guarded ask … as today, every mode") contradicts
  `:36`; it is a shipped spec (history) — the plan decides whether a one-line amendment is wanted.

## Live DB state
n/a (kit hooks, no database).

## External surface
n/a. git option behaviour below is from git's own documentation as recalled by the probe and is
re-checked by fixtures, not cached: `-O[<pager>]`/`--open-files-in-pager` runs a program (also
inside a short cluster like `-nO`); `--no-index` reads any path; `--untracked` reads untracked
files; `-f <file>` reads a file; `--textconv` runs drivers; `--recurse-submodules` enters
submodules with their own config; git accepts unambiguous long-option prefixes.

## Traps (points of vigilance for the review)
- T1. `docs/specs/shell-guard-target-tree.md:30-37` made **path** asks follow the target's tree and
  **command-level** asks follow the cwd tree. Converting at the `ask()` sink on `GUARD_AUTO` alone
  also turns the per-target guarded ask (`:1177`) into a cwd-tree decision — that is Q1, not a
  side effect to slip in.
- T2. `guard_ledger_note()` (`:78-86`) appends "with no auto ledger row since it asks" — on a
  converted deny the wording is false; a denied command writes no ledger row (TT12 `:9035`).
- T3. `ask_or_block` becomes redundant under a central conversion: no double prefix
  `auto mode — blocked stop: auto mode — blocked stop:`.
- T4. The `--release` ask stays an ask in moi and its auto deny text is untouched (orchestrate
  forbids relaying it).
- T5. Degraded-config asks: `__CWK_DECIDED` suppresses the trap conversion — a fix must not make a
  degraded hook silently allow; it must deny as a blocked stop in auto and still ask in moi.
- T6. git grep option allowlist must be an **exact** allowlist with unknown → ask (git accepts
  long-option prefixes: `--open` = `--open-files-in-pager`), and must scan short clusters for `O`.
- T7. A relative `-C` after a cd is resolved against `base`, not the cd target (`:1722-1723`):
  `cd /P/a && git -C b grep` is checked at `/P/b` but runs in `/P/a/b` (possibly a nested foreign
  repo). The new proof must resolve `-C` against each cd dir or keep the ask when `-C` is relative
  and a cd precedes it.
- T8. `project_repo` (`:556-562`) accepts sibling linked worktrees and submodules (shared common
  dir); `cd_proven` therefore already accepts them for READ_SUBS. The spec keeps today's verdict
  for them: do not widen (e.g. `-C <sibling worktree>` must not newly pass where it asked).
- T9. `git remote` writes (`add`, `set-url`, `remove`, `rename`, `prune`, `update`, `show` hits the
  network) must keep asking after a cd; only bare `remote`, `remote -v`, `remote get-url <name>`.
- T10. `--git-dir`/`--work-tree`/`GIT_*` env overrides keep the ask (already in `proven` via
  `git_dir or work_tree`; check env is covered).
- T11. The six agents use a blockquote except `plan-critic.md:14`; the new line must be byte-identical
  across the 7 files so one PK needle pins all; arbiter joins the PK59 loop.

## Open questions
- Q1. An **auto-cwd** command writing a guarded file whose own tree is **moi** (TT3 `touch
  <main>/vite.config.ts` from an auto s1; TT4/TT6 from an auto main into a moi s1): today it asks,
  per `shell-guard-target-tree.md`. Nobody answers in the auto session. Keep the ask (the target
  tree's owner decides), or blocked stop (the asking session is auto)? Recommended: **blocked stop**
  — the ask is issued in the auto session whatever tree the file lives in; the ledger/deny class
  stays per target.
- Q2. `protect-files.sh:499` (Write/Edit of a moi-tree guarded file from an auto session): same
  answer as Q1, for consistency? Recommended: yes.
- Q3. `docs/specs/auto-mode.md:40`: add a one-line amendment pointing to this spec, or leave the
  shipped spec as history? Recommended: leave it; `orchestrate.md:65-70` is the live text.
- Q4. `git remote add|set-url|remove` pass today with **no** cd (probe: no table covers `remote`).
  Out of this spec's scope — route to follow-ups? Recommended: yes, follow-up.
