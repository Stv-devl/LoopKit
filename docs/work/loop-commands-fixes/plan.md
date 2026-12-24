# Plan: loop-commands-fixes   (entry: docs/specs/loop-commands-fixes.md · research: docs/work/loop-commands-fixes/research.md · design: n/a)
Token profile: economy
Base: 0694416bf43268a0bd131d6a7f2b721b85c44f65

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Les commandes du kit arrêtent de donner de mauvais résultats : une PR qui annonce à tort qu'une migration n'a pas de retour en
arrière, un modèle de migration qui s'annule tout seul, une passe parallèle qui ne peut pas démarrer, un bug oublié après `/clear`,
et un correctif de bug que personne ne relit.

### Ce que ça touche
~~~
LoopKit/
├── .claude/
│   ├── commands/
│   │   ├── audit/mutation.md                 (~) commande de relance complète, fichiers .tsx inclus
│   │   ├── audit/part.md                     (~) bon agent pour chercher, bon fichier pour noter, chemin mort
│   │   ├── database/migration.md             (~) retour en arrière écrit en commentaire
│   │   └── loop/
│   │       ├── debug.md                      (~) relecture puis ton accord avant le correctif
│   │       ├── orchestrate.md                (~) départ d'une passe parallèle, reprise d'une passe finie
│   │       ├── product.md                    (~) où vit le statut d'une story en passe parallèle
│   │       ├── research.md                   (~) nom de passe d'un bug
│   │       └── tracks.md                     (~) même règle de départ, bonne façon d'entrer
│   ├── guides/10-worktrees.md                (~) même règle, expliquée
│   ├── guides/orchestrate.md                 (~) une phrase sur ce même statut
│   ├── hooks/
│   │   ├── kit-pr-body.py                    (~) reconnaît un retour en arrière commenté, et Alembic
│   │   ├── next-feature-on-clear.py          (~) retrouve un bug en cours après /clear
│   │   ├── test-kit-track.sh                 (~) cas de test
│   │   ├── test-pr-body.sh                   (~) cas de test
│   │   ├── test-small-lane.sh                (~) cas de test
│   │   └── test-workflow-contracts.sh        (~) cas de test
│   └── scripts/kit-track.py                  (~) tolère le backlog et le contrat de la passe
├── addons/
│   ├── fastapi/commands/database/migration.md    (~) modèle opus, comme la version de base
│   └── supabase/commands/database/migration.md   (~) idem, et une consigne contradictoire
└── docs/
    ├── Claude_Workflows.md                   (~) bonne façon d'entrer dans une passe parallèle
    ├── product/backlog.md                    (~) ligne de la passe
    ├── research-cache/stryker.md             (+) faits vérifiés sur Stryker
    ├── specs/loop-commands-fixes.md          (+) le contrat
    └── work/loop-commands-fixes/             (+) recherche, plan, suivi
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue : le kit n'a pas de base.

### Pourquoi chaque ajout
- Ligne « Alembic revision » dans la PR : critère « bonne marque pour chaque modèle de migration livré ». Ces migrations n'apparaissent
  pas du tout aujourd'hui.
- Alternative écartée : une branche à part pour le contrat. La PR viserait cette branche au lieu de `main`.

### Comment tu testes
1. Remets `return path.stem` seul à la fin de `loop_slug` et lance `bash .claude/hooks/test-small-lane.sh` → le cas du bug échoue.
2. Lance `/loop:debug` sur un vrai bug → après la cause prouvée, on te montre le plan du correctif et on attend ton accord.

## Skips
- INTERFACE: SKIP, no screen. DB: SKIP, none. Backend: SKIP, none.
- TS/Python test-first layers: SKIP, no such module. Kit cycle: suite case first, red observed, then the hook or prompt.
- Codex: SKIP, its sandbox fails on this machine; inline.

## Write chain (sequential)
1. RED: PB17-PB24 in `test-pr-body.sh`; GREEN: `kit-pr-body.py` (Contract 1).
2. RED: LC1, LC2 in `test-workflow-contracts.sh`; GREEN: the three `database/migration.md` (Contract 2).
3. RED: N2 fourth and fifth values in `test-small-lane.sh`, LC3 in `test-workflow-contracts.sh`; GREEN: `next-feature-on-clear.py`,
   `research.md` (Contract 3).
4. RED: KT9.1-KT9.6 in `test-kit-track.sh`; GREEN: `kit-track.py` (Contract 4).
5. RED: LC4, LC5, LC9; GREEN: `orchestrate.md`, `tracks.md`, `10-worktrees.md`, `product.md`, `guides/orchestrate.md`,
   `docs/Claude_Workflows.md` (Contracts 5, 8).
6. RED: LC6; GREEN: `debug.md` (Contract 6).
7. RED: LC7, LC8; GREEN: `audit/mutation.md`, `audit/part.md` (Contract 7).
8. Refactor under green, then the touched suites, `kit-lint.sh`, `kit-doctor.py`. The full set runs at review start and at ship.

## Parallel lots (inside this track, same tree)
none — fully sequential (`test-workflow-contracts.sh` is shared by most steps).

## Track isolation
- Worktree: none, single track, on `feat/loop-commands-fixes` from main.
- Shared foundations touched: the kit suites, two hooks, `kit-track.py`, the loop commands, backlog.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/commands/audit/mutation.md | Edit | K-03, K-12 |
| .claude/commands/audit/part.md | Edit | K-07, K-10, K-11 |
| .claude/commands/database/migration.md | Edit | K-01, K-19 |
| .claude/commands/loop/debug.md | Edit | L-03 |
| .claude/commands/loop/orchestrate.md | Edit | L-01, L-06 |
| .claude/commands/loop/product.md | Edit | where a forked story's `Status` lives |
| .claude/commands/loop/research.md | Edit | L-02, L-09 |
| .claude/commands/loop/tracks.md | Edit | L-01, L-04 |
| .claude/guides/10-worktrees.md | Edit | L-01, L-04 |
| .claude/guides/orchestrate.md | Edit | where a forked story's `Status` lives |
| .claude/hooks/kit-pr-body.py | Edit | N-01, Alembic row |
| .claude/hooks/next-feature-on-clear.py | Edit | L-02 |
| .claude/hooks/test-kit-track.sh | Edit | KT9.1-KT9.6 |
| .claude/hooks/test-pr-body.sh | Edit | PB17-PB24 |
| .claude/hooks/test-small-lane.sh | Edit | N2 values |
| .claude/hooks/test-workflow-contracts.sh | Edit | LC1-LC9 |
| .claude/scripts/kit-track.py | Edit | L-01 |
| addons/fastapi/commands/database/migration.md | Edit | K-20 |
| addons/supabase/commands/database/migration.md | Edit | K-19, K-20 |
| docs/Claude_Workflows.md | Edit | L-04 twin |
| docs/product/backlog.md | Edit | board line (carries the uncommitted fastapi-patterns-security SHIPPED edit) |
| docs/research-cache/stryker.md | Create | written by research |
| docs/specs/loop-commands-fixes.md | Create | contract |
| docs/work/loop-commands-fixes/ | Create | research, plan, route files |

`docs/measurements/token-audit-2026-12-21.md` and `context-audit-2026-12-21.md` are untracked and not ours: never staged.

Permission widening: none

## Contracts
1. **PR body** (`kit-pr-body.py`). A down marker is a line equal, case ignored, to `-- down`, `-- +goose Down` or `-- migrate:down` (the
   last one may carry options): what follows is DOWN, as today. A rollback header is a comment line starting with `-- rollback`: the
   comment lines right after it, up to the first line that is not a comment, are its body; the rest of the file stays UP, so live SQL
   after the block is still listed. The body counts as a rollback when one of its lines starts with an SQL verb (`DROP`, `ALTER`,
   `CREATE`, `DELETE`, `UPDATE`, `INSERT`, `TRUNCATE`, `GRANT`, `REVOKE`, `COMMENT`, `SELECT`, `DO`, `CALL`) and that statement ends with `;`. ✔ = live SQL
   in DOWN, or such a commented body under a rollback header or a down marker. A `.py` file directly in a `versions/` folder under
   `alembic/` or `migrations/`, `__init__.py` aside, is a migration: one row, `| — | other | <path>: Alembic revision | — | ✔ or ✘ |`.
   ✔ when the module's `downgrade` function, read with `ast`, holds a statement other than `pass`, `...`, a docstring or `raise`; a
   file that does not parse, or has no `downgrade`, is ✘. A deleted revision takes the existing "deleted" row. It is never imported. `.sql` rows keep their shape.
2. **Migration commands.** The core template ends with a commented rollback (`-- Rollback (manual …):`, then `-- ` lines). Text: write it
   as a live section only when the `migrations` slot names a runner that skips it, under that runner's own marker (`-- +goose Down`,
   `-- migrate:down`); any other runner executes the whole file and would undo the change. "Always include the DOWN section" becomes
   "always include the rollback". K-19, core and Supabase: "never run a write on a database; you write migration files" (Supabase adds the declarative schema files its
   Step 0 names).
   K-20: `model: opus` in both addon copies. The Supabase template is unchanged.
3. **Slug.** `docs/work/<slug>/<file>` → `<slug>`: a fourth bullet in `research.md`'s block, and `loop_slug` returns the third part for
   such a path. L-09: `research.md` says the review reads the plan's `Vigilance`, which restates the `Traps`.
4. **`kit-track.py fork`.** The clean check reads the raw output of `git status --porcelain -z --untracked-files=all` (not `git_out`, which
   strips the first entry's leading space) and tolerates three exact paths: `docs/product/backlog.md`, `docs/specs/<slug>.md`, and the
   slug's story file `docs/stories/<feature>/<n>.md`. Anything else refuses, naming the first path outside the list; a rename is judged
   on both its paths. When the contract is listed by that status (so neither ignored nor committed), the output gets one line: commit it
   first in the worktree. A git-ignored contract is copied by the fork, as today, and gets no such line.
5. **Fork from the loop** (`orchestrate.md` Phase 0.5; `tracks.md` and `10-worktrees.md` agree, the "Never fork a dirty tree" and "does not
   commit" rules of `tracks.md` included). "Clean tree" means nothing modified or untracked except the board, this pass's story
   `Status` and this pass's own contract. A bug entry whose `debug.md` is not in `<base>` does not fork and stays in the main tree.
   **The contract.** Git-ignored (`git check-ignore -q <contract>`): the kit-local fork already copied it, nothing to do; if the worktree
   lacks it (loop docs ignored, `.claude/` versioned), Write it there, with no add, commit or delete. In the base
   already: nothing to do. Else, right after the fork: Write the same content in the worktree, `git -C <tree> add <contract>`,
   `git -C <tree> commit -m "docs: contract <slug>"`, each alone in its call; then, once `git -C <tree> show HEAD:<contract>` equals the
   main tree's file, delete the untracked main copy by its exact path. A contract that main tracks and that is modified is shown to the
   user, never reverted. The commit is on `feat/<slug>`, whose start point stays `<base>`: record and PR base unchanged.
   **The story.** On a fork, `Status` → `InProgress` is written in the track's copy after the fork, never in the main tree, so nothing
   there blocks the closing sync; the board line, `IN LOOP`, stays in the main tree. `tracks.md` drops as in flight a candidate whose
   `.claude/worktrees/<track-slug>` is in `git worktree list`, which it already reads, and loses its "`Status` is the only place"
   sentences. Without a fork, the main tree's `Status` as today. So Phase 0 step 4 defers the `Status` write until Phase 0.5 has decided;
   `loop/product.md` (state machine) and `guides/orchestrate.md` each get one clause saying it.
   **The board in a worktree.** Phase 0 step 3 reads it as a snapshot: never written there, and its state never stops the pass.
   L-04: enter with `path:` in `tracks.md` and `docs/Claude_Workflows.md`; in the guide,
   the first row of the table creates the tree with `git worktree add` then enters it with `path`, because `name` branches elsewhere.
   L-06: a resumed handoff at `phase: shipped` → say the pass is closed and stop.
   `tracks.md`, planning documents shared by several stories (PRD, stories, architecture) must be in the base commit: when they are
   not, stop before the fork and propose a `docs/<feature>` branch and its PR, merged first.
6. **Debug.** Step 2: the go on the reproduction is a plain question, not the `Plan gate`; no `## Gate` is written there. Step 5: complete
   the plan on `/loop:plan`'s template (`Base:`, root cause, files, regression test, acceptance criteria), then run `/loop:plan`
   steps 6 and 7 on it. No fix is written before that `go`; it writes `## Gate` and the loop record. Then `/loop:orchestrate` from
   Phase 4. The reproduction stays frozen through both gates. `/loop:plan` is not edited.
7. **Audits.** `mutation.md`: the run block gains `pnpm exec stryker run --force` for a full run, with one sentence: never with
   `--mutate`, which keeps old results for the rest. Its forced-full paragraph names that command. `mutate` gains two `src/` lines ending
   `.tsx`; `shared/` stays `.ts`, as in the coverage floor. `part.md`: economy = B+C to one `reviewer`, plus one `verifier` for lane A only
   when the register has entries; facts go to `docs/research-cache/settled.md`; `commands/loop/ship.md`.
8. No guard, allow or deny changes. `git commit` on a protected branch stays refused.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — none in the TS/Python sense
No frozen layer. The kit cases below are written and seen red before each change; those marked "stays" are green before and after.

#### .claude/hooks/test-pr-body.sh
**Reproduction**
- [ ] PB17 a migration from the Supabase template with `--   DROP TABLE …;` in its commented rollback shows ✔
**Core behaviour**
- [ ] PB18 a migration written from the core template shows ✔
- [ ] PB19 `-- +goose Down` and `-- migrate:down` followed by live SQL show ✔, and the DOWN is not listed as a change
- [ ] PB20 an Alembic revision with a real `downgrade()` gives one row ✔
**Edge cases**
- [ ] PB21 a rollback comment holding only prose, `...`, `BEGIN;` and `COMMIT;` shows ✘ (stays); so does "Drop it by hand" with no `;`
- [ ] PB22 live SQL after a commented rollback block is still listed (stays)
- [ ] PB23 an Alembic `downgrade()` with only `pass`, a docstring or `raise` shows ✘; a file that does not parse, or
      has no `downgrade`, shows ✘; a deleted revision shows the "deleted" row and the script exits 0
- [ ] PB24 a `.py` file outside `versions/`, and `versions/__init__.py`, give no Database section (stays)
- PB4 is unchanged and stays ✘

#### .claude/hooks/test-small-lane.sh
**Reproduction**
- [ ] N2 `docs/work/login-loop/debug.md` gives `login-loop`; `docs/work/login-loop/plan.md` too; the three existing values stay

#### .claude/hooks/test-kit-track.sh
**Reproduction**
- [ ] KT9.1 a tracked board that is modified does not stop the fork
**Business rules**
- [ ] KT9.2 the track's own contract, untracked, does not stop the fork, and the output says to commit it in the worktree
- [ ] KT9.3 the track's own story, modified, does not stop the fork
- [ ] KT9.4 another spec, or another story, refuses and is named (stays)
- [ ] KT9.5 the board plus `src/a.txt` refuses and names `src/a.txt`
- [ ] KT9.6 on the default fixture (loop docs git-ignored), the fork copies `docs/specs/<slug>.md` and prints no commit line (stays)
- [ ] KT9.7 a deleted board, contract or story refuses and is named (added by review round 1, S3)
- KT9.1 to KT9.5 and KT9.7 run on a fixture variant whose `.gitignore` leaves out the loop docs, with the board and the stories committed
- KT9 is unchanged

#### .claude/hooks/test-workflow-contracts.sh
- [ ] LC1 in the core migration template no live line follows the rollback header, and no live `-- DOWN` section is shown
- [ ] LC2 `model: opus` in the three migration commands; "only propose files" is gone from core and Supabase
- [ ] LC3 `research.md` holds the `docs/work/<slug>/<file>` bullet; after `/clear`, a `BUG` line `IN LOOP` on `docs/work/x/debug.md`
      with a handoff is the one proposed; `receives it verbatim` is gone
- [ ] LC4 `orchestrate.md`, `tracks.md` and `10-worktrees.md` each name the board and the pass's contract as tolerated; `orchestrate.md`
      shows fork, contract commit, then removal of the main copy, in that order, skips them for a git-ignored contract, and writes a forked
      story's `Status` in the track; step 4 defers that write to Phase 0.5, step 3 never writes the board in a worktree nor stops on it; `tracks.md` drops a candidate whose
      worktree exists, and no longer says it never commits; `product.md` and the orchestrate guide say where a forked `Status` lives
- [ ] LC5 no kit prompt, nor `docs/Claude_Workflows.md`, enters an existing track with `name:`
- [ ] LC6 in `debug.md`, step 5 names `/loop:plan` steps 6 and 7 before `/loop:orchestrate`, and says no fix before that go
- [ ] LC7 the mutation audit shows `stryker run --force`, never on a line with `--mutate`; its globs cover `.tsx` under `src/`
- [ ] LC8 `part.md`: economy never merges the sweep into a `verifier`; facts go to `settled.md`; no `commands/ship.md`
- [ ] LC9 `orchestrate.md` stops on a handoff at `phase: shipped`

### Test-after
None: every change above has its case first. The debug and fork prompts are checked by strings; no suite replays an agent following them.

## Vigilance (carried from research)
- PB4 stays ✘; a commented line counts only when it starts with an SQL verb and its statement ends with `;`.
- Live SQL after a commented rollback stays in the table.
- K-01 and N-01 ship together: with one alone, core rollbacks turn ✘ or false marks stay.
- The core command, its Supabase copy and the Supabase template tell the same thing about a whole-file runner.
- The Alembic revision is parsed, never imported or executed.
- The tolerance is three exact paths, judged on every changed file; KT9 stays refused.
- The main copy of the contract is deleted only after the track's commit holds the same content; a tracked one is never reverted.
- `git worktree add … -b feat/<slug> <base>` keeps its explicit start point in the three files that show it.
- No commit on a protected branch, no guard widened, no new allow.
- L-02 keeps the three existing slugs and the pinned bullets of `research.md`.
- `plan.md` steps 6 and 7 are not edited; "with its case id" stays in `debug.md`; the reproduction stays frozen.
- `--force` is never shown with `--mutate`.
- `mutate` matches the coverage floor of `tooling-config.md`: `.tsx` under `src/` only.
- On a fork, the main tree's story is untouched; no other prompt (`bmad/dev.md`, `ship.md`) relies on its `InProgress` there.
- `tracks.md` keeps the pinned strings "small-ticket dirty-tree exception" and "unmerged `small-*` worktrees".
- A deleted `.py` revision keeps the "deleted" row and never reaches `git show`.

## Acceptance criteria (carried from the entry artifact)
- [ ] The PR body shows Rollback ✔ for a migration written from each migration template the kit ships (core, Supabase, FastAPI when
      it has one), and ✘ for a migration with no rollback, or whose rollback comment holds no SQL (case PB4 stays ✘).
- [ ] A migration written from the core template leaves its change in place when a runner executes the whole file.
- [ ] With only the board, the story's `Status` and this pass's own contract modified or untracked, the clean-tree check lets the fork
      go on; any other modified file still stops it.
- [ ] The contract is the first commit of the track's own branch `feat/<slug>`, the main tree keeps no second copy that would block the
      later sync, the pass's PR still targets the base branch, and no commit lands on a protected branch.
- [ ] After `/clear`, a bug `IN LOOP` whose artifact is `docs/work/<slug>/debug.md` and which holds a handoff is the one proposed.
- [ ] The hook and `/loop:research` give the same slug for a spec, a small spec, a story and a `docs/work/<slug>/` artifact.
- [ ] `/loop:debug` writes no fix before `plan-critic` cleared the completed plan and the user gave a go on it; that go leaves the loop
      record the ship reads.
- [ ] The mutation audit's full-run command ignores the incremental result of an earlier run.
- [ ] No kit prompt asks to write an external fact into `01-stack.md`, and no fresh audit sweep is given to a `verifier`.
- [ ] Each Minor taken is listed with its fix; each Minor left out is named.
- [ ] A suite case fails on the old behaviour of each hook change and each Major prompt change. Full kit suites, kit-lint and
      `/kit:doctor` are green.

## Open questions, proposed answers
1. Planning documents shared by several parallel stories → `/loop:tracks` stops and proposes a `docs/<feature>` branch and its PR, merged
   before the fork. Decides Contract 5; no case beyond LC4.
2. Alembic migrations → one row per revision, no table detail. Decides PB20, PB23, PB24.

## Plan critic
- completeness: 96
- quality: 91
- surviving blockers: none

## Gate
- 2026-12-24 go
- Contract: as written (criterion 4 shown to the user as different from the framing answer: first commit of `feat/<slug>`)
- Planning documents shared by several parallel stories → `/loop:tracks` stops, proposes a `docs/<feature>` branch and its PR, merged first
- Alembic migrations → one row per revision, no table detail
