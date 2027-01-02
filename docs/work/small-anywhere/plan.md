# Plan: small-anywhere   (entry: docs/specs/small-anywhere.md · research: docs/work/small-anywhere/research.md · design: n/a)
Token profile: economy
Base: c38d3424501f31428f78858bd5aa6ce97d37f98f

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
`/loop:small` marche dans EcoCrew : il crée le ticket dans son worktree avec le kit, accepte le code de `frontend/src` et de `backend/app`, puis referme le ticket sans perdre ses documents.
En mode `auto`, quand le contexte est déjà gros, la validation du contrat te propose aussi `/clear puis go`.

### Ce que ça touche
~~~
LoopKit/
├── README.md                              (~) ce que small accepte
├── docs/
│   └── Claude_Workflows.md                (~) idem, en français
└── .claude/
    ├── scripts/
    │   ├── small-lib.sh                   (~) dossiers de code, couches Python, état d'un ticket
    │   ├── small-paths.sh                 (~) accepte chaque dossier de code déclaré
    │   ├── small-dispatch-check.sh        (~) projets au kit hors git, et l'option --status
    │   ├── small-scope.sh                 (~) contrôle un ticket dont la spec est hors git
    │   ├── small-plan.sh                  (~) range les fichiers Python dans le plan
    │   └── kit-track.py                   (~) crée et referme un ticket small
    ├── commands/loop/
    │   ├── small.md                       (~) les étapes dans les deux types de projet
    │   ├── orchestrate.md                 (~) l'exception du Contract gate
    │   └── tracks.md                      (~) quand small refuse un arbre modifié
    ├── guides/
    │   ├── 10-worktrees.md                (~) les règles des tickets small
    │   └── loop/
    │       ├── auto.md                    (~) la question Contexte
    │       └── small.md                   (~) abandon et nettoyage d'un ticket
    └── hooks/
        ├── project_config.py              (~) donne la liste des dossiers de code
        ├── test-small-lane.sh             (~) tests
        ├── test-kit-track.sh              (~) tests
        └── test-workflow-contracts.sh     (~) tests
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- Option `--spec` à la création : la spec entre dans le worktree avec son empreinte, sans commit (critères 1 et 2).
- Option `--ejected` à la fermeture : un ticket abandonné se ferme sans prétendre qu'il est mergé (critère 3).
- Option `--status` du contrôle de départ : les quatre états deviennent testables (critère 3).
- Alternative écartée : un nouveau script de statut, qui demanderait une permission de plus.

### Comment tu testes
1. Après le merge, installer le kit dans EcoCrew et déclarer `frontend` dans `app_roots` → `/kit:doctor` répond ok.
2. Lancer `/loop:small` sur un petit changement de texte → il propose le ticket au lieu de refuser.
3. Lancer `/loop:small --status` une fois la PR mergée → il donne la commande de fermeture, et `docs/work/small-<nom>/` revient dans l'arbre principal.

## Skips
- Interface : SKIP — no screen.
- DB, Backend, Front : SKIP — kit tooling only.
- Separate test-first hooks : none applies to bash suites. Each step below still writes its cases first and shows them failing.

## Write chain (sequential)
Each step: write its cases in the suite, run it, see the new cases fail, then write the code.
1. **Roots** — `project_config.py source-roots`, then `small-lib.sh` (`small_source_roots`), then `small-paths.sh`. Cases P8-P17.
2. **Python layers** — `small-lib.sh` (`small_layer`, `small_test_of`, `small_needs_test`), then `small-plan.sh`. Cases L1-L5, Q20-Q22.
3. **Fork and close** — `kit-track.py`. Cases KT51-KT62, Q23.
4. **State and dispatch** — `small-lib.sh` (`small_state`), then `small-dispatch-check.sh`. Cases D23-D38.
5. **Scope** — `small-scope.sh`. Cases C10-C15.
6. **Prompts and guides** — `small.md`, `guides/loop/small.md`, `10-worktrees.md`, `tracks.md`, `auto.md`, `orchestrate.md`, `README.md`, `Claude_Workflows.md`. Cases SA1-SA6 in `test-workflow-contracts.sh`, written first.
7. **Refactor** — under green suites, no case edited.

## Parallel lots (inside this track, same tree)
none — fully sequential: steps 1, 2 and 4 share `small-lib.sh` and one suite.

## Track isolation
- Worktree: none, single track, on `feat/small-anywhere` cut from `main`. Commit 685ee47 stays on `chore/close-l2-l6` and is not part of this PR.
- Shared foundations touched: none in the application sense; every path is kit code.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/hooks/project_config.py` | Edit | `source-roots` command |
| `.claude/scripts/small-lib.sh` | Edit | roots, Python layers, ticket state |
| `.claude/scripts/small-paths.sh` | Edit | path verdict per root |
| `.claude/scripts/small-dispatch-check.sh` | Edit | both layouts, `--status` |
| `.claude/scripts/small-scope.sh` | Edit | scope of a sealed spec |
| `.claude/scripts/small-plan.sh` | Edit | Python chain and test-first regex |
| `.claude/scripts/kit-track.py` | Edit | `fork --spec`, `close --ejected`, small close |
| `.claude/commands/loop/small.md` | Edit | steps 4, 7, 8, `--status`, rules |
| `.claude/commands/loop/orchestrate.md` | Edit | the one exception of "Phase boundaries" |
| `.claude/commands/loop/tracks.md` | Edit | small dirty-tree exception |
| `.claude/guides/loop/auto.md` | Edit | `Contexte` question at the Contract gate |
| `.claude/guides/loop/small.md` | Edit | ejection and clean-up |
| `.claude/guides/10-worktrees.md` | Edit | small tickets, kit-local projects |
| `README.md` | Edit | what small accepts |
| `docs/Claude_Workflows.md` | Edit | same, in French |
| `.claude/hooks/test-small-lane.sh` | Edit | P, L, Q, D, C cases, kit-local fixture |
| `.claude/hooks/test-kit-track.sh` | Edit | KT51-KT62 |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | SA1-SA6 |

Permission widening: none

`--status` is a read-only mode of `small-dispatch-check.sh`, whose allow entry already ends in `*`.
`kit-track.py fork *` is already allowed; `close` stays out of the allow list (WT9.2).

## Contracts

**`project_config.py source-roots <dir>`** — one tab-separated record per line, exit 0; exit 3 with the
reason on stderr when `project.json` is malformed. An absent file gives the first record only.
```
front<TAB>src
front<TAB><app_root>/src                       one per app_roots entry
python<TAB><server_root><TAB><tests root><TAB><test_first_dirs, comma separated>
server<TAB><server_root>                       every other server root
```
- A server root is `python` when its last segment is `fastapi.module_root`. Its tests root is
  `<parent>/<fastapi.tests_root>`, with no leading slash when the parent is the repo root.
- `src` is always listed: the repo root is always an app folder, as in `kit-audit-surface.py`.

**`small-lib.sh`**
- `small_source_roots`: the records above, for `SMALL_ROOT`. No `project.json` → `front<TAB>src`, without
  calling the reader. Present but unreadable, or the reader missing → reason on stderr, exit 3.
- `small_layer <path>`: a `.py` under a Python root → `backend-schemas` (`schemas/`), `backend-services` (a
  test-first folder, or the flat `<dir>.py`), `backend-api` (`api/`), otherwise `backend`; `__init__.py` is
  always `backend`. `test_*.py` under a tests root → `test`. Everything else unchanged.
- `small_test_of <path>`: for a Python path, `<tests root>/<same folders>/test_<name>.py`, one line.
- `small_needs_test`: also true for `backend-services`.
- `small_kit_local`: the two-part test of `kit-track.py` `kit_local`.
- `small_sealed <worktree> <name>`: prints the sha256 that `.claude/.kit-snapshot` holds for the spec, or nothing.
- `small_state <name>`: prints `in flight`, `ejected`, `failed dispatch` or `merged, to clean`, then a tab, then its
  source (`ancestor of <base>`, `PR MERGED`, `marker`, `no spec commit`, `no sealed spec`).
  Order: no spec reference → failed; merged → merged; marker → ejected; else in flight.
  For a sealed ticket, "ancestor" counts only when the branch's own reflog proves work still on it
  (amended by the review, F1 and N1): a ticket just forked, rebased before its first commit, or reset
  onto its base is in flight, not merged. Its marker is read on disk, its base from the snapshot.

**`small-paths.sh <path>...`** — same stdout lines and exit codes as today, plus exit 3 on an unreadable config.
- Accepted: under a `front` root, a `python` root, or a `python` tests root.
- `foundation: <p>`: `<front>/{lib,lib/*,main.tsx,routes,routes/*,providers,providers/*}`;
  `<python>/{core,core/*,models,models/*,migrations,migrations/*,alembic,alembic/*,main.py,__init__.py}`; any `conftest.py` under a tests root; the project's
  `FOUNDATIONS=(` list, whose anchor stays.
- `outside small allowlist: <p>`: anything else. stderr then says which setting to fill:
  `declare its folder in .claude/project.json: app_roots (front end) or server_roots (Python)`. For a path under a
  `server` root, stderr says instead that small never takes it (migrations, functions).

**`small-dispatch-check.sh <name> <path>...`**, changes only:
- the kit-local refusal goes away. New refusal, kit versioned and `docs/specs/small/` ignored:
  `docs/ is ignored but the kit is versioned: small has nowhere to keep the ticket's spec; go through /loop:spec`;
- dirty check on every root and tests root. On a kit-local project, on the whole tree except the board, as
  `kit-track.py fork` does;
- `exists` also when the spec file is on disk in the main tree and ignored by git;
- in-flight tickets read through `small_state`; a sealed ticket's `Files` come from the worktree's spec;
- an unreadable configuration exits 3 before any other answer.

**`small-dispatch-check.sh --status`** — read-only, exit 0. One line per `small-*` worktree:
`<worktree name><TAB><state><TAB><source><TAB><command>[<TAB><command>]`; nothing when there is none.

| State | No snapshot | Snapshot present |
| --- | --- | --- |
| in flight | no command | no command |
| ejected | `git worktree remove <tree>` | `python3 .claude/scripts/kit-track.py close <slug> --ejected` |
| failed dispatch | `git worktree remove <tree>`, `git branch -d <branch>` | `kit-track.py close <slug>`, `git branch -d <branch>` |
| merged, to clean | `git worktree remove <tree>`, `git branch -d <branch>` | `kit-track.py close <slug>` (` --merged` when the source is the PR), `git branch -d <branch>` |

Amended by the review (F3): on a kit-local project, a worktree without a snapshot that holds ignored
documents gets no command in any state; its source says to save them first.

**`kit-track.py fork small-<name> --spec <file>`**
- `--spec` is required for a `small-*` slug and refused for any other. The file is read before anything is created.
- Refused when its `Base:` line is not `<current branch> <HEAD sha>`, or when it is not a regular file.
- Written last, to `docs/specs/small/<name>.md` in the worktree. Ignored by git there: its sha256 joins
  the snapshot's `files` (the ticket is sealed). Not ignored: no hash, and the output says to commit it first.
- A failure rolls back as today; the main tree receives nothing, ever.
- Next steps printed for small: the real entry, `docs/specs/small/<name>.md`.

**`kit-track.py close small-<name> [--merged | --ejected]`**
- The spec is copied back as well, when the main tree has none; a different one there gives a `.from-<slug>` side file.
- `--ejected`: `small-*` only, and only when `docs/work/small-<name>/ejected` exists in the worktree, else refused. It
  skips the merge check, never the dirty check. Last line: the branch is kept as a reference.
- For a `small-*` slug, "merged" also holds when the branch is an ancestor of the snapshot's `base` branch, the ref
  `small_state` uses; a loop slug keeps the check on the main tree's `HEAD` alone.
- Without `--ejected`, the last line for small is `next: git branch -d feat/small-<name>`.

**`small-scope.sh <name>`**
- Sealed: base = `git merge-base HEAD <base> [origin/<base>]`; `Files` from the spec on disk; `spec edited` when the
  sha256 differs or the file is gone. Otherwise unchanged.
- Neither a spec commit nor a seal: exit 2, `no spec commit: <spec>`, unchanged.

**`small-plan.sh`** — the chain's `backend` slot becomes `backend-schemas`, `backend-services` (RED→GREEN), `backend-api`,
`backend`; empty ones are not printed, except `backend: SKIP` when all four are empty. The test-first regex also
matches `<tests root>/<test-first dir>/**/test_*.py` and `<tests root>/test_<test-first dir>.py`.

**Prompts**
- `small.md` step 7: versioned kit, unchanged. Kit-local: (a) write the draft spec to a temporary file outside the
  repo, `Base:` filled from the main tree's branch and `HEAD`; (b) `python3 .claude/scripts/kit-track.py fork
  small-<name> --spec <file>`; (c) commit the spec only if the output says so. Step 8: the front end's install runs in
  the folder that holds its `package.json`, a Python ticket adds the project's own install (`local-kit-env` slot).
- `small.md` `--status`: run `small-dispatch-check.sh --status` and print its lines as the table. The State and Source
  columns stay, with the `loop-pr-state.sh feat/small-<name>` and ``its PR `MERGED` `` wording (PK43, PK43.2); the commands
  come from the script.
- `guides/loop/small.md`, ejection: the marker is committed when git tracks it, only written when it is ignored; work in
  progress is committed on the branch first; then print the command `--status` gives.
- `auto.md`, "Contract gate": with `restart: yes` and `supervised: no`, the same call carries one more question, header
  `Contexte`, options `continuer` and `/clear puis go`; dropped when the call already holds four questions. Taken only
  with `as written`. Order: branch, `kit-attempts.py pass`, record check, handoff on the next phase, end of turn.
  Without an `IN LOOP` board line, the full `/loop:orchestrate <handoff>` command replaces the two words.
- `orchestrate.md`: "Not supervised, `auto`: never request, never stop" stays, followed by "except at the Contract gate
  (`auto.md`)".

## Test plan (gate — validated by the user before EXECUTE)
The plan corrects a defect, `/loop:small` unusable in EcoCrew. D23 reproduces it and is written first.
Every expected value is a literal written in the suite.

### Test-first — bash suites

#### .claude/hooks/test-small-lane.sh
**Reproduction**
- [ ] D23 on a kit-local fixture that ignores `.claude/` and `docs/`, the dispatch answers `ok` (today: the kit-local refusal)

**Core behaviour — paths**
- [ ] P8 the four `frontend/src/features/agent-chat` paths of PR #131 answer `ok` when `app_roots` is `["frontend"]`
- [ ] P9 `frontend/src/lib/x.ts`, `frontend/src/main.tsx`, `frontend/src/routes/x.tsx` and `frontend/src/providers/x.tsx` are foundations
- [ ] P10 `backend/app/services/x.py` and `backend/tests/services/test_x.py` answer `ok` when `server_roots` holds `backend/app`
- [ ] P11 `backend/app/core/x.py`, `backend/app/main.py`, `backend/app/models/x.py`, `backend/app/__init__.py`, `backend/app/migrations/x.py` and `backend/tests/conftest.py` are foundations
- [ ] P12 `backend/alembic/versions/x.py` is refused, and the message says small never takes it
- [ ] P13 a path under no declared root is refused, and the message names `app_roots` and `server_roots`
- [ ] P14 `src/features/a/x.ts` still answers `ok` when `app_roots` names another folder
- [ ] P15 `frontend/package.json` and `backend/pyproject.toml` are refused although their folder is declared
**Edge cases — paths**
- [ ] P16 an unreadable `project.json` exits 3 and prints no `ok`
- [ ] P17 an empty `app_roots` and an absent `project.json` accept `src/` and refuse `frontend/src/`

**Core behaviour — layers and plan**
- [ ] L1 `backend/app/services/a/x.py` is `backend-services` and its test is `backend/tests/services/a/test_x.py`
- [ ] L2 `backend/app/schemas/x.py`, `backend/app/api/x.py` and `backend/app/other.py` are `backend-schemas`, `backend-api`, `backend`
- [ ] L3 `backend/app/services/__init__.py` needs no test
- [ ] L4 a server root at the repo root, `app`, maps `app/services/x.py` to `tests/services/test_x.py`
- [ ] L5 the test path of each fixture module equals the one the FastAPI addon's own rule gives
- [ ] Q20 a Python ticket's plan puts the service under `backend-services` with RED→GREEN, and no file under `unmapped`
- [ ] Q21 the cases of `backend/tests/services/test_x.py` land under Test-first, those of `backend/tests/api/test_x.py` under Test-after
- [ ] Q22 a front-end ticket's plan is byte-identical to the one written out in the suite
- [ ] Q23 after `kit-track.py fork small-a --spec <file>` on a kit-local fixture, the worktree's own `small-plan.sh small-a` prints `plan: docs/work/small-a/plan.md`, exit 0, the plan lists the spec's `Files`, and `git status` stays clean

**Core behaviour — dispatch and status**
- [ ] D24 a backend service without its test is refused with `no test file: backend/app/services/x.py`; with it, `ok`
- [ ] D25 a sealed ticket in flight does not block a ticket on other files, and blocks one on the same file
- [ ] D26 a ticket just forked, with no commit, is in flight, not merged
- [ ] D27 a changed file under `frontend/src`, `backend/app` or `backend/tests` of the main tree refuses as dirty
- [ ] D28 on a kit-local project, any other changed file refuses as dirty, except the board
- [ ] D29 a spec already on disk in the main tree answers `exists: propose <name>-2`
- [ ] D30 `--status` on a kit-local fixture names each of the four states with its command
- [ ] D31 `--status` on a versioned fixture names each of the four states with today's commands
- [ ] D32 each closing command of D30 removes the worktree without `--force`, and `docs/work/small-<name>/` is in the main tree after it
- [ ] D33 `--status` after a squash merge, with the PR read `MERGED`, gives `close … --merged`
- [ ] D37 a ticket merged into its base while the main tree sits on a branch cut before that merge: the exact `close` command `--status` prints removes the worktree and brings `docs/work/small-<name>/` back
**Edge cases — dispatch**
- [ ] D34 a versioned kit with an ignored `docs/` is refused with its own line
- [ ] D35 an unreadable `project.json` exits 3 before any verdict
- [ ] D36 `--status` and the dispatch leave both trees untouched and create no `__pycache__`
- [ ] D38 `--status` with no small worktree prints nothing, exit 0
- [ ] D39 a ticket rebased before its first commit, on a base that changed one of its `Files`, is in flight (review round 1, F1)
- [ ] D40 on a kit-local project, a worktree without a snapshot that holds ignored documents gets no command (review round 1, F3)
- [ ] D41 a ticket whose commit was undone by `git reset --soft` is in flight (review round 2, N1)
- [ ] D42 a ticket reset with `--hard` onto its base is in flight (review round 2, N1)
- [ ] D43 a ticket whose second commit was reset away, then merged, reads merged
- [ ] D44 a ticket committed, rebased on a base that moved, then merged, reads merged
- [ ] P11 also covers `backend/app/db/migrations/0001.py` and `backend/app/db/alembic/versions/x.py` (review round 1, F2)
- [ ] P18 a file only named like a migrations folder is accepted (review round 1, F2)

**Core behaviour — scope**
- [ ] C10 a sealed ticket whose diff stays in `Files` answers `ok`
- [ ] C11 any other path of a sealed ticket answers `scope drift: <path>`
- [ ] C12 a sealed spec edited after the fork answers `spec edited`
- [ ] C13 a sealed spec deleted answers `spec edited`
- [ ] C14 a sealed ticket rebased on a base that moved does not report the base's files
- [ ] C15 in a kit-local worktree, the copied kit and docs are never drift

#### .claude/hooks/test-kit-track.sh
**Core behaviour**
- [ ] KT51 `fork small-a --spec <file>` creates the worktree with the kit and the spec, its hash in the snapshot, and a clean `git status` in both trees
- [ ] KT52 after that fork, the main tree holds no `docs/specs/small/a.md`
- [ ] KT53 `close small-a` after a merge brings back `docs/work/small-a/` and the spec, then removes the worktree
- [ ] KT54 `close small-a --ejected` closes an unmerged ticket that has its marker, and keeps the branch
- [ ] KT55 `close small-a --ejected` without the marker is refused and removes nothing
**Business rules**
- [ ] KT56 a small slug without `--spec`, and another slug with it, are refused before anything is created
- [ ] KT57 a `Base:` that is not the current branch and `HEAD` is refused, and nothing is created
- [ ] KT58 a fork that fails after the worktree exists leaves no worktree, no branch, and no spec in the main tree
- [ ] KT59 `--ejected` is refused on a loop slug, and on a worktree with uncommitted changes
**Edge cases**
- [ ] KT60 with `docs/` versioned, the spec is written unsealed and the output says to commit it
- [ ] KT62 a `--spec` that is a folder, a symlink or missing is refused before anything is created
- [ ] KT61 a different spec already in the main tree at close is kept, the ticket's lands beside it

#### .claude/hooks/test-workflow-contracts.sh
- [ ] SA1 `auto.md`, "Contract gate", carries the `Contexte` question with both conditions, both options and the four-question limit
- [ ] SA2 `auto.md` gives the order branch, attempts, record check, handoff, end of turn on `/clear puis go`
- [ ] SA3 `auto.md` gives the full resume command when there is no board line
- [ ] SA4 `orchestrate.md` keeps the `auto` rule and names the Contract gate as its one exception
- [ ] SA5 `small.md` forks a kit-local project with `--spec`, runs `--status` from the script, and no longer sends it to `/loop:spec`
- [ ] SA6 `guides/loop/small.md` and `10-worktrees.md` give a kit-local ticket the `kit-track.py close` command, and the bare `git worktree remove` only to a versioned kit

Frozen cases to amend: none (bash suites are not under the freeze hook). Existing cases replaced, all four because they
assert the kit-local refusal this pass removes:
- `test-small-lane.sh` D23 → the new D23 above. D23.2 stays.
- `test-workflow-contracts.sh` WT25, WT25.2, WT25.3 (`small.md` says small is not available on a kit-local project and lacks
  `kit-track.py fork`) → SA5.
Every other existing case passes unchanged, PK43 and PK43.2 included.

### Test-after — hooks, gateway, UI
none

## Vigilance (carried from research)
- A kit-local ticket without a spec commit never reads as a failed dispatch.
- No path gives a bare `git worktree remove` to a ticket that holds a snapshot.
- `--ejected` never passes for a merge, and `--merged` is never offered on a branch that is not merged.
- The ejection marker of a kit-local ticket is read on disk, never through git.
- A freshly forked branch is an ancestor of its base: it must not count as merged.
- The spec's reference is the snapshot hash, which an edit of the spec does not move.
- Unreadable configuration refuses in all four scripts; absent configuration keeps today's answers.
- `small-paths.sh` keeps its stdout lines byte for byte; the setting to fill goes to stderr.
- The kit core never imports `tdd_py_lib.py`; L5 compares the two rules from the test only.
- Foundation matching keeps ignoring case, and `*` keeps spanning `/`, under every root.
- The dispatch's dirty check and `kit-track.py fork` agree on a kit-local project.
- No Python call leaves a `__pycache__`.
- The `Contexte` question is never added on an unknown size, below the threshold, or when supervised.
- The loop's own forks and closes (`/loop:tracks`) print and do exactly what they did: KT1-KT50 unchanged.
- Kit code only: writes may prompt, and the pass stays in `moi`.
- The flat Python module (`app/services.py`, `tests/test_services.py`), an empty `--status` and a `--spec` that is not a regular file are covered: L5 includes the flat spelling.
- After a close, `git branch -d` runs from the base branch: the printed line says so, and `-D` is never offered.
- A ticket rebased before its first commit must not read as merged.
- The sealed scope check falls back to the snapshot's `base_sha` when the base branch is gone.
- A `migrations/` or `alembic/` folder inside the Python root is refused as a foundation.
- The pinned strings of the edited prompts stay: `small.md` has one line with `AskUserQuestion` and no `EnterWorktree`; `tracks.md` keeps `small-ticket dirty-tree exception` and ``unmerged `small-*` worktrees`` each on one line.

## Acceptance criteria (carried from the entry artifact)
- [ ] On a fixture project that ignores `.claude/` and `docs/`, a small ticket goes from dispatch
      to a worktree that holds the kit and the spec, with a clean `git status` in both trees.
- [ ] In that worktree, the plan is generated from the spec, and the scope check answers `ok` on a
      diff limited to `Files`, `scope drift` on any other path, and `spec edited` when the spec
      changed after the go.
- [ ] On that fixture, each of the four `--status` states is recognised, and the closing command it
      offers removes the worktree without `--force` and brings `docs/work/small-<name>/` back.
- [ ] The four `frontend/src/features/agent-chat` paths of PR #131 pass the path check when
      `frontend/src` is declared; `frontend/src/lib/*`, `frontend/src/main.tsx`,
      `frontend/src/routes/*` and `frontend/src/providers/*` are refused as foundations.
- [ ] A backend ticket made of a service under `backend/app` and its test under `backend/tests`
      passes; the same ticket without its test is refused; migrations, `backend/app/core/*` and the
      app's entry point are refused.
- [ ] A path under no declared root is refused, and the message names the setting to fill.
- [ ] A project that versions the kit, with its code in `src/`, gets the same verdicts and the same
      dispatch as today: the existing cases of `test-small-lane.sh` pass unchanged, except those
      that assert the kit-local refusal.
- [ ] A change under any declared root of the main tree makes the dispatch refuse as dirty.
- [ ] The Contract gate carries the `Contexte` question only when `restart: yes`, `supervised: no`
      and the mode is `auto`. With an unknown size or below the threshold, nothing is added.
- [ ] On `/clear puis go`, the contract go, the branch and the `auto` record are in place before the
      turn ends; the fresh session resumes the same feature after `go`, still in `auto`, and no
      passed gate is asked again. Without a board line, the full resume command is given instead.
- [ ] Manual trial in EcoCrew after the merge and the install: one real small ticket reaches its PR
      through `/loop:small`, then is closed. Not a condition for this pass to ship.

## Plan critic
- completeness: 96
- quality: 94
- surviving blockers: none

## Gate
- 2027-01-02 go
- Contract: as written, with two readings shown in the question: "when `frontend/src` is declared" means `app_roots` declares `frontend`; `src/` is always accepted, whatever `app_roots` holds
- What does EcoCrew declare? → `app_roots: ["frontend"]`; small accepts `<app root>/src/*`
- Is the root's `src/` still accepted when `app_roots` is not empty? → yes, always
- Kit versioned but `docs/` ignored? → the dispatch refuses with its own line
- Kit-local but `docs/` versioned? → `kit-track.py fork`, spec committed first
- How does an ejected kit-local ticket close? → `kit-track.py close small-<name> --ejected`, branch kept
- Which Python foundations beside `core/*` and `main.py`? → `models/*`, `migrations/*`, `alembic/*`, the package's `__init__.py`, `conftest.py`
- Python run-once command? → the spec's `## Verify`, `python -m pytest <file>`
- `--status`: table or script? → `small-dispatch-check.sh --status`
