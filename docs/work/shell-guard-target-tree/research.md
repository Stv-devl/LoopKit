# Research: shell guard classifies a write by the target's own tree   (entry: docs/specs/shell-guard-target-tree.md)
Token profile: critical

Probes: 3 explorers (shell guard flow · tree helpers and ledger · test harness), on main 3953436.

## Pattern to follow
- `protect-files.sh:231-247` is the per-file analogue the spec names. `pf_tree` walks up from
  `dirname(abs)` to an existing dir, then runs `git -C <dir> rev-parse --show-toplevel`. Then
  `[[ -f "$PF_TREE/.claude/.loop-record.json" ]] && cwk_auto_mode "$PF_TREE"` and `cwk_auto_class`
  (`:245-247`) decide the outcome, and the ledger row is sent with that file's real `abs`
  (`:237-240`).
- `tdd-freeze-tests.sh:472-476` restricts the accepted trees: `git -C "$(dirname "$FILE_PATH")"
  rev-parse --show-toplevel` must equal `PROJECT_REAL` or be a direct child of
  `PROJECT_REAL/.claude/worktrees`. Then `cwk_auto_mode "$FILE_TREE"` (`:531`). This is the set
  the spec's Scope names.
- `loop-record.py` `guarded_op` (`:543-579`) already locates the record from `abs`: walk-up plus
  `toplevel()` (`:550-555`). The row is refused (exit 1) when that tree is not in auto (`:166-177`,
  `:960`). The Python side needs no change if `abs` is right.

## Wiring points
- The cwd tree's auto state is computed once at `prevent-destructive-commands.sh:232-242`.
  `GUARD_BASE` is `.cwd` (else `CLAUDE_PROJECT_DIR`, else `$PWD`). `GUARD_AUTO_TREE` is its
  toplevel, and `GUARD_AUTO=1` is set when `cwk_auto_mode` holds.
- Readers of `GUARD_AUTO`:
  - `:662` (`guard_guarded`)
  - `:682` (`ask_or_block`, called at `:1097` ASK_G, `:1103` ASK_C, `:1112` ASK_P, `:1115` ASK_M)
  - `:988` (`--release`)
- `cwk_auto_class` is called only at `:663`. `GUARD_AUTO_TREE` is read only at `:1091`.
- Target flow:
  - `shell_targets.py` emits absolute normalised targets: `?glob:`, `?unknown:`, `?inline:` and
    `?link:` forms; writes through a link come out physical.
  - Rows are read at `:541-565`, then `guard_classify "$verb" "$target"` runs per row (`:946-952`).
  - `rel="$(cwk_guard_rel "$target")"` at `:841`. The absolute `$target` is still a local here and
    is dropped afterwards: `guard_guarded "$rel" "$verb"` (`:909`, `:925`) and
    `guard_classify_tool` (`:708`, `:923`) carry the rel only.
- `cwk_guard_rel` (`hook-guarded.sh:522-551`) resolves against `CLAUDE_PROJECT_DIR` and strips
  `.claude/worktrees/<x>/` (`:547-550`). That strip is where the owning tree is lost.
- `guard_guarded` (`:660-678`), when `GUARD_AUTO == 1`, uses the class:
  - `denied` → sets `GUARD_AUTO_DENY`
  - `.claude/.tdd-unfrozen` → sets `GUARD_AUTO_DENY` (`:668-671`)
  - `ledgered` → `GUARD_AUTO_LEDGER+=("$rel")`
  - otherwise it falls through to `GUARD_ASK_G` (first-wins string).
- The ledger flush is deferred (`:1090-1095`). It rebuilds `abs="$GUARD_AUTO_TREE/$rel"`, which
  is the cwd tree.
- Emission order (first match exits): `GUARD_AUTO_DENY` `:960` → other denies → … → plain asks
  `:1066-1088` → **ledger flush `:1090`** → ASK_G `:1096` → ASK_S/C/K/W/P/M/F/O/R → … →
  GUARD_SHELL_WRITE deny `:1223` → allow `:1227`.

## Reusable
- `cwk_auto_mode <tree>` (`hook-guarded.sh:590`) takes a tree argument. It costs 1 jq plus 1 git
  per call, hence the spec's "once per tree per command".
- `cwk_auto_class <rel>` (`:575`) is tree-independent except for app roots read from
  `CLAUDE_PROJECT_DIR` (`cwk_app_roots`, `:336`).
- The `pf_tree` walk-up and the `tdd-freeze` accepted-tree check exist already, but no shared bash
  helper "owning tree of an abs path" exists (nothing found in `hook-guarded.sh`). A new helper
  would have 3 copies to keep consistent (pf, tdd-freeze, shell guard), or the shell guard reuses
  the inline shape.
- `loop-record.py` `guarded_op` is unchanged: it already routes by `abs`.
- Test helpers:
  - `am_tree` (`test-hooks.sh:6291-6326`) builds a repo on `feat/s1` off `audit/x` with variants
    auto/moi/none…
  - `pd_probe <dir> <cmd> [sub]` (`:3080`) runs the guard with `CLAUDE_PROJECT_DIR=<dir>`,
    cwd `<dir>/<sub>`.
  - `am_guarded` (`:6728`) asserts the ledger. `pv_expect` (`:1887`) asserts verdict and needle.
  - `lp_worktree` (`:5396-5404`) makes a real `.claude/worktrees/s1` worktree with its own record
    (used by tdd-freeze cases).

## Blast radius
- Kit code only:
  - `.claude/hooks/prevent-destructive-commands.sh`: `guard_classify`, `guard_guarded`,
    `ask_or_block` at the ASK_G site, the ledger flush.
  - Possibly `.claude/hooks/hook-guarded.sh`, if a tree helper is added there.
  - `.claude/hooks/test-hooks.sh`: new cases.
- `cwk_guard_rel` callers: `prevent-destructive-commands.sh:831`, `:841`, `protect-files.sh:210`,
  `test-hooks.sh:730`. Its output must not change (Scope: "the rel stays tree-relative"). Keep the
  tree alongside it, not inside it.
- `cwk_auto_mode` callers: `prevent-destructive-commands.sh:240`, `protect-files.sh:245`,
  `tdd-freeze-tests.sh:531`, `enforce-git-workflow.sh:155`, `:2315`, `hook-lib.sh:79`, tests
  `:6364`, `:6398`. Signature unchanged.
- `cwk_auto_class` callers: `prevent-destructive-commands.sh:663`, `protect-files.sh:247`,
  `loop-record.py:838`, tests `:6355-6356`. Unchanged (Scope OUT).
- The test suite has 4119 cases, a 45 min CI timeout (`.github/workflows/kit-ci.yml:11`), and
  focused runs with `--am-only` / `--sg-only`.

## Live DB state
n/a: kit hook change, no database.

## External surface
n/a: no third party. Claude Code's `CLAUDE_PROJECT_DIR` behaviour per session shape comes from the
repo's own guide [`.claude/guides/10-worktrees.md:148-149`, `:195-200`].

## Écarts avec la vue
n/a: `moi` spec, no `## Pour toi`. One contradiction of the spec's **Why** is listed under Open
questions (Q1), because it changes AC3.

## Traps (points of vigilance for the review)
- The session shape decides `CLAUDE_PROJECT_DIR`:
  - `EnterWorktree` from main: project = main, cwd = worktree.
  - `./workflow.sh` in the worktree: project = worktree (`10-worktrees.md:148-149`;
    test-hooks `:403-405`).
  - In the second shape, `cwk_guard_rel` on a main-tree path or a sibling worktree returns 1, so
    `guard_classify_outside` → `GUARD_ASK_O`, a plain ask even in auto (`:1121`). Cases must name
    which shape they pin.
- The tree must come from the **resolved** target. Walk up to an existing dir, since a new file's
  parent may not exist. Accept only main or a direct child of `<main>/.claude/worktrees`
  (`tdd-freeze` set). A nested git repo inside the project (e.g. under `node_modules`, or the
  `evil`/`copy` fixtures at `test-hooks.sh:257-266`) must not become a "tree" with its own record.
- `rel` must stay tree-relative and unchanged for every existing caller. The tree travels
  alongside it (a parallel array or a `tree<TAB>rel` pair), never baked into `cwk_guard_rel`.
- `GUARD_ASK_G` is a single first-wins string, and `ask_or_block` turns it into a blocked stop on
  the **cwd** mode (`:1097`). AC1 needs the s1 moi target to **ask** even though cwd is auto. The
  ask-vs-block choice for a guarded path must follow the target that set it.
- The ledger flush (`:1090`) runs **before** ASK_G (`:1096`) and before every later ask or deny up
  to `:1223`. Today a ledgered row can persist for a command that is then asked or denied. AC6
  ("main target ledgered only if the command goes ahead") is in tension with this (Q2).
- `cwk_auto_mode` per target costs 1 jq plus 1 git. Cache per tree within one command (spec).
- `cwk_auto_mode` requires HEAD == record `branch`. Test fixtures need main and `s1` on different
  branches, each with its own record (`am_tree` has only main today; `lp_worktree` is the model).
- `cwk_auto_class` reads app roots from `CLAUDE_PROJECT_DIR`'s `project.json`, not the target
  tree's. Scope OUT forbids changing the class; keep that and say so.
- `?glob:` targets are classified by their folder (`:821-835`). Their tree is the folder's tree.
- The flag/cfg path (`guard_classify_tool`, `:707-708`) never reaches `guard_guarded`. A
  `.tdd-unfrozen` written through a tool option bypasses the `:668` deny and the ledger. This is
  pre-existing; the spec's AC7 is about `guard_guarded` only.
- `auto_mode` / `cwk_auto_mode` ignore `blocked`. This is pre-existing and out of scope.
- The `:236-237` comment says every later ask becomes a blocked stop, but only the four
  `ask_or_block` sites do. Do not "fix" the plain asks in this pass.

## Open questions
- **Q1. In the `./workflow.sh`-in-worktree session shape (project = worktree), should a write
  into the main tree or a sibling worktree also be classified by its own tree?** Today it is an
  "outside project" plain ask (`:1121`), not a guarded ask and not a bypass. The spec's Why
  (AC3's "ledgered as `<worktree>/vite.config.ts`") holds only for the `EnterWorktree` shape
  (project = main).
  - (a) Scope the pass to project = main, the shape the ACs describe. The worktree-session shape
    keeps its outside-project ask, pinned by one case.
  - (b) Resolve the repo's main tree from `git rev-parse --git-common-dir` and classify there too.
  - Recommendation: (a). The outside ask is already the safe direction, and (b) widens what
    `cwk_guard_rel` accepts, which this spec's Scope does not name.
- **Q2. AC6: a command with a ledgered main target (auto) and an asked s1 target (moi).** The hook
  cannot see whether the user approves the ask, and the flush today precedes the ask.
  - (a) When any ask or deny follows, write no ledger row; name the main target in the ask text,
    so an approved command leaves the main write unrecorded but visible.
  - (b) Escalate the whole command to a blocked stop when it mixes an auto-ledgered target with
    any ask.
  - (c) Keep flushing before the ask (today's order) and accept a row for a refused command.
  - Recommendation: (a). (b) contradicts AC6's "the ask fires for the s1 target", and (c)
    contradicts its "only if the command goes ahead". (a) satisfies both; the unrecorded
    approved write is named in the ask the user answered.
- **Q3. Which `ask_or_block` sites follow the target tree?** ASK_G (guarded path) clearly does
  (AC1). ASK_C (tsc/coverage config), ASK_P (rm -r protected) and ASK_M (mv protected) are also
  about a path, but the spec names only `guard_guarded`.
  - Recommendation: ASK_G only, the others stay on cwd. List them in follow-ups.
