# Plan: trial-false-signals   (entry: docs/specs/trial-false-signals.md · research: docs/work/trial-false-signals/research.md · design: n/a)
Token profile: economy
Base: 9a41090906c0b09850b8cb5b00afce6d5100527c

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Le kit donne la bonne réponse dans les six cas où il s'est trompé pendant l'essai EcoCrew du 1er janvier.
Aucune garde n'est assouplie, et aucune permission n'est ajoutée.

### Ce que ça touche
~~~
LoopKit/
├── docs/
│   └── Claude_Workflows.md                (~) tests de fond et couverture, en français
├── templates/overlays/commands/loop/
│   └── ship.md                            (~) la ligne Surface des tests de fond
└── .claude/
    ├── agents/
    │   └── arbiter.md                     (~) l'identifiant d'un test réécrit
    ├── scripts/
    │   ├── coverage-relay.sh              (+) reconnaît une couverture lancée par un relais
    │   └── loop-pr-state.sh               (~) cherche le commit dans la branche par défaut
    ├── commands/
    │   ├── kit/doctor.md                  (~) décrit le nouveau signalement
    │   └── loop/
    │       ├── interface.md               (~) contrat dans le message, résumé dans la question
    │       ├── orchestrate.md             (~) relance des tests de fond selon le diff
    │       ├── plan.md                    (~) idem interface, et l'identifiant d'un test réécrit
    │       ├── review.md                  (~) départ des tests de fond selon le diff
    │       ├── ship.md                    (~) couverture par relais, ligne Surface
    │       └── tracks.md                  (~) un fetch avant de conclure « orphaned »
    ├── guides/
    │   ├── ship.md                        (~) la règle de couverture
    │   └── loop/
    │       ├── auto.md                    (~) contrat dans le message, résumé dans la question
    │       ├── closing.md                 (~) un fetch avant de conclure « orphaned »
    │       └── frozen-cases.md            (~) l'identifiant d'un test réécrit
    ├── skills/
    │   ├── patterns/tests.md              (~) l'identifiant d'un test réécrit
    │   └── templates/ci.md                (~) la règle de couverture
    └── hooks/
        ├── kit-doctor.py                  (~) signale un dossier d'application non déclaré
        ├── kit-fullset.py                 (~) ne lance rien si le diff ne touche pas la zone
        ├── test-fullset.sh                (~) tests
        ├── test-hooks.sh                  (~) tests
        ├── test-kit-doctor.sh             (~) tests
        └── test-workflow-contracts.sh     (~) tests
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- Script `coverage-relay.sh` : reconnaître `pnpm --filter frontend test:coverage` sans se tromper (critère 5).
- Ligne `Surface:` dans l'overlay du projet : dire quels dossiers les tests de fond couvrent (critère 7).
- Alternative écartée : déduire ces dossiers de `server_roots`. EcoCrew n'y déclare pas `backend/tests`, donc un diff de tests seuls serait ignoré.

### Ce que ça coûte
Une demande d'autorisation possible par review, et par lot de corrections, dans un projet qui déclare `Surface:` : la commande change à chaque passe, donc aucune permission exacte ne la couvre. Idem une fois au ship pour le relais de couverture. J'ai laissé les permissions telles quelles, la spec les exclut.

### Comment tu testes
1. Après le merge, réinstaller le kit dans EcoCrew → `/kit:doctor` signale `frontend` et nomme `app_roots`.
2. Ajouter `Surface: backend/` dans l'overlay d'EcoCrew, puis lancer une review sur un diff front → les tests backend ne partent pas.
3. Lancer `/loop:ship` dans EcoCrew → la couverture du front tourne, au lieu de `test:run`.
4. Valider un prochain contrat → le texte complet est dans le message, la question tient sur un écran.

## Skips
- Interface : SKIP — no screen.
- DB, Backend, Front : SKIP — kit tooling only.
- Test-first hooks : none applies to bash suites. Each step still writes its cases first and shows them failing.
- Codex (`execute-green`) : SKIP — every step starts with its own failing cases, none is a step without tests.

## Write chain (sequential)
Each step: write its cases, run the suite, see the cases marked (red) fail, then write the code. The other new
cases already pass today: they pin an answer that must not change, and are never bent to fail.
1. **PR state** — `loop-pr-state.sh`, then `closing.md` and `tracks.md`. Cases LP46.7-LP46.14, TF1.
2. **Coverage relay** — `coverage-relay.sh`, then the block of `ship.md`, `guides/ship.md`, `templates/ci.md`. Cases TS3e-TS3p.
3. **Background set** — `kit-fullset.py`, then `review.md`, `orchestrate.md`, `ship.md`, the overlay template. Cases FS25-FS32, TF2.
4. **Doctor** — `kit-doctor.py`, then `doctor.md`. Cases KD48-KD54.
5. **Gate text** — `auto.md`, `plan.md`, `interface.md`. Cases TF3-TF6, TF8, and the amended PK71.3, PK71.3b, PK71.6.
6. **Rewrite id** — `plan.md` template, `frozen-cases.md`, `arbiter.md`, `patterns/tests.md`. Cases TF7, TF9-TF11.
7. **French doc** — `Claude_Workflows.md`.
8. **Refactor** — under green suites, no case edited.

## Parallel lots (inside this track, same tree)
none — fully sequential: `test-workflow-contracts.sh`, `test-hooks.sh`, `ship.md` and `plan.md` are shared between steps.

## Track isolation
- Worktree: none, single track, on `feat/trial-false-signals` cut from `main`.
- Shared foundations touched: none in the application sense; every path is kit code.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/scripts/loop-pr-state.sh` | Edit | ancestry check where `orphaned` was printed |
| `.claude/scripts/coverage-relay.sh` | Create | recognises a relay to a run-once coverage script |
| `.claude/hooks/kit-fullset.py` | Edit | `run --base <rev> --surface <path>` |
| `.claude/hooks/kit-doctor.py` | Edit | undeclared app folder reported |
| `.claude/guides/loop/closing.md` | Edit | one fetch before concluding `orphaned` |
| `.claude/guides/loop/auto.md` | Edit | Contract gate: message and bounded question |
| `.claude/guides/loop/frozen-cases.md` | Edit | id of a declared rewrite |
| `.claude/guides/ship.md` | Edit | coverage rule |
| `.claude/commands/loop/plan.md` | Edit | step 7 text, template ids |
| `.claude/commands/loop/interface.md` | Edit | bounded contract question |
| `.claude/commands/loop/review.md` | Edit | stage 0bis with a surface |
| `.claude/commands/loop/orchestrate.md` | Edit | Phase 5 restart with a surface |
| `.claude/commands/loop/ship.md` | Edit | vitest block, `Surface:` line of the slot |
| `.claude/commands/loop/tracks.md` | Edit | one fetch before concluding `orphaned` |
| `.claude/commands/kit/doctor.md` | Edit | `project-config` row |
| `.claude/skills/patterns/tests.md` | Edit | id of a rewritten test-after case |
| `.claude/agents/arbiter.md` | Edit | id of a declared rewrite |
| `.claude/skills/templates/ci.md` | Edit | coverage rule |
| `templates/overlays/commands/loop/ship.md` | Edit | `Surface:` note |
| `docs/Claude_Workflows.md` | Edit | French doc |
| `.claude/hooks/test-hooks.sh` | Edit | LP46.7-LP46.14, TF8-TF11 |
| `.claude/hooks/test-fullset.sh` | Edit | FS25-FS32, case floor 24 → 32 |
| `.claude/hooks/test-kit-doctor.sh` | Edit | KD48-KD54 |
| `.claude/hooks/test-workflow-contracts.sh` | Edit | TS3e-TS3p, TF1-TF7, three amended pins |

Permission widening: none

## Contracts

**`loop-pr-state.sh --chain`**
- `pr_fields` also requests `headRefOid` (fourth field, empty when absent or not a string).
- The head of the **first** PR (the pass's own branch) is kept for the whole chain.
- Where the script printed `orphaned:<b>`, it first asks `git merge-base --is-ancestor <head> refs/remotes/origin/<default>`. Exit 0 → `closable`. Anything else (no head, not a hex id, unknown commit, no remote ref, no git, not a repository) → `orphaned:<b>` as today.
- No other answer changes. Still reads only: no fetch in the script.
- An empty `mergedAt` is printed as `-`, never as an empty field (a tab `read` would shift the commit id into the date), and read back as empty.
- `closing.md` and `tracks.md`, same wording: on `orphaned:<b>`, run `git fetch origin` once and ask the script again. Still `orphaned` → say the commits are not found on the default branch, and stop on it.
- Known limit: a rescue PR merged by squash or rebase rewrites the commits, so it stays `orphaned`.

**`coverage-relay.sh`** (no argument, runs in the project root)
- Exit 0 and `coverage relay: <folder> (<script>)` when root `scripts["test:coverage"]` is exactly one relay whose target script is run-once with coverage. Exit 1 and `no coverage: <reason>` otherwise.
- Accepted relays, nothing before or after: `pnpm --filter <name> [run] <script>`, `pnpm --filter=<name> …`, `pnpm -F <name> …`, `pnpm --dir <folder> …`, `pnpm -C <folder> …`.
- `<name>` is a plain package name or `./<folder>`; a glob, `...` or `!` is refused. The package is the one `package.json` outside `node_modules` with that `name`; none or several → refused. A folder that is absolute or holds `..` is refused.
- Target accepted: the script holds `vitest run` and `--coverage`, and no `--watch`. One hop only: a relay to a relay is refused.
- `ship.md` (amended at review round 1: the guard refuses a kit script inside a chain): the script runs first, alone in its own Bash call; exit 0 → `pnpm test:coverage` replaces the block, exit 1 → the block runs, unchanged. The text says the script and the jq probe may each ask once. The report line quotes the printed reason.

**`kit-fullset.py run --base <rev> --surface <path> [--surface <path>…] -- <command>`**
- Changed files: `git diff --name-only --no-renames -z <base>` on the work tree, plus the untracked files not ignored.
- None equals a surface or sits below it → prints `kit-fullset: not started (no change under <paths>)`, exit 0, runs nothing, writes no record.
- Base unknown or git failing → one line on stderr, and the command runs.
- `--base` without `--surface`, the reverse, an absolute surface or one with `..`, or either option on `gate` → usage error, exit 2.
- `run -- <command>` and `gate -- <command>` are unchanged.
- The overlay section `background-full-set` may hold one line `Surface: <path> [<path>…]` besides its one command. Absent → the command always starts.
- At ship, `extra-gates` still decides whether the diff requires the suite. Required with no reusable record → it runs.

**`/kit:doctor`, row `project-config`**
- Git-tracked `.ts`, `.tsx`, `.js`, `.jsx`, `.vue` or `.svelte` files under `<folder>/src/`, where `<folder>/package.json` is tracked, and `<folder>` is neither in `app_roots` nor equal to, under or above a `server_roots` entry → `INFO` naming each folder and `app_roots`. It replaces the `ok` row.
- Root `src/` is never reported. `<folder>` is the part before the first `/src/`.
- No git or not a repository → today's row.

**Gate text, same form in `auto.md`, `plan.md` and `interface.md`**
- In the message, just before the call: the user's view, the `majeur` gaps, the contract verbatim under `Contract (validated by this go)`, the traps, and for the plan gate the open questions, `Plan critic, open` with its proposed answers, and the test plan.
- In the question: the parsed lines first, unchanged (for the plan gate, the `Permission widening:` block stays right after them), then a blank line, then the short view: the objective in 300 characters at most, the touched areas in 300 at most, the `majeur` gaps in 500 at most (`+ <n> autres` past it), the path of the file. In `auto`, the line `Purge automatique : lance ./workflow.sh` stays last.
- `A question never passes 1,800 characters` (the tool cuts near 2,000). Parsed rows and widening lines are never cut: when they leave no room, the short view is the path alone.

**Id of a declared rewrite**
- A rewritten test-after case takes the first form that applies, the one the PR guard reports:
  1. Python, several `def test_` of the file share the id → the full function name (`test_b3_x`);
  2. the title has an id with the letter U, M, R or B → that id, in capitals (`U2`; `test_b517_x` alone in its file → `B517`);
  3. any other Python test → the full function name (`test_s27_ac5_a`);
  4. any other title → the next free `U` id of the plan, which the new title then starts with.
- Other test-after cases still carry none.
- No change in `loop-record.py`: each of the four forms matches `REWRITE_CASE_RE` and `ROW_RE`.
- Known limit: an id with another letter that the guard reports in short form (a lone Python `S27`, a TypeScript title `S27 …`) is ledgered, but the PR block still prints it. Lifting it means editing the guard, which is OUT.

## Test plan (gate — validated by the user before EXECUTE)
Ids follow each suite's own numbering, as in `docs/work/small-anywhere/plan.md`. Expected values are literals.
(red) on today's code: LP46.7, LP46.9, FS25-FS31, KD48, KD51, TS3e, TS3f, the printed reason of TS3g, TF1-TF4, TF7
and the three amended pins. The rest are pins: LP46.8, LP46.10-LP46.14, TF5, TF6, TF8-TF11, FS32, KD49, KD50, KD52-KD54, TS3h-TS3p.
(TF8-TF11 were AM90-AM93 at the gate: those ids were taken in the suite.)

#### `.claude/hooks/test-hooks.sh` — PR state (fixture: a temp git repo with a local `origin/main` ref, fake `gh`)
**Reproduction**
- [ ] LP46.7 a hop merged after its own base, head commit in `origin/main` → `closable`
**Core behaviour**
- [ ] LP46.8 the same stack, head commit not in `origin/main` → `orphaned:feat/a`
- [ ] LP46.9 three hops, the second merged too late, rescue PR from the top, head in `origin/main` → `closable`
**Edge cases**
- [ ] LP46.10 head commit unknown locally → `orphaned:feat/a`
- [ ] LP46.11 no `origin/main` ref → `orphaned:feat/a`
- [ ] LP46.12 only the head of a later hop is in `origin/main`, not the pass's own → `orphaned:feat/a`
- [ ] LP46.13 `headRefOid` is `--help`, or the folder is not a repository → `orphaned:feat/a`
- [ ] LP46.14 a hop with a null `mergedAt` and a `headRefOid`, head not in `origin/main` → `orphaned:feat/a`

#### `.claude/hooks/test-hooks.sh` — record hook
- [ ] TF8 a `Contract go` with the two lines, a blank line, then the short view → the auto record is written
- [ ] TF9 a `declared-rewrite` verdict on `U7` (test-after path, title without an id before) → ledgered as `U7`
- [ ] TF10 a `declared-rewrite` verdict whose case is a title, `renders the empty state` → refused, nothing ledgered
- [ ] TF11 two verdicts, `test_b3_x` and `test_b3_y`, same file → both ledgered

#### `.claude/hooks/test-fullset.sh`
**Reproduction**
- [ ] FS25 surface `backend/`, only `frontend/a.ts` changed → command not run, no record, exit 0, `not started` line
**Core behaviour**
- [ ] FS26 a committed change under `backend/` since the base → runs, record `done`
- [ ] FS27 an untracked, then a staged file under `backend/` → runs each time
- [ ] FS28 a file moved out of `backend/` → runs
**Edge cases**
- [ ] FS29 `backend-old/x` changed with surface `backend` → not run
- [ ] FS30 unknown base → runs, and says why on stderr
- [ ] FS31 a skipped run, then `gate -- <command>` → the gate runs it (`ran (no record)`)
- [ ] FS32 `--base` alone, `--surface` alone, `--surface /abs`, `--surface ../x`, options on `gate` → exit 2, nothing run

#### `.claude/hooks/test-kit-doctor.sh`
**Reproduction**
- [ ] KD48 tracked `frontend/package.json` and `frontend/src/a.ts`, `app_roots: []` → `INFO project-config` naming `frontend` and `app_roots`, no `ok` row
**Core behaviour**
- [ ] KD49 code in root `src/` alone → `ok`
- [ ] KD50 `app_roots: ["frontend"]` → `ok`
- [ ] KD51 `frontend` declared, `admin/src` not → only `admin` named
**Edge cases**
- [ ] KD52 `server/src` under a declared server root → not named
- [ ] KD53 `lib/src/a.ts` without `lib/package.json`, and `docs/src/a.md` with one → `ok`
- [ ] KD54 the `INFO` row does not change the doctor's exit code

#### `.claude/hooks/test-workflow-contracts.sh` — ship's vitest block, run for real under a fake `pnpm`
**Reproduction**
- [ ] TS3e root `pnpm --filter frontend test:coverage`, target `vitest run --coverage` → `test:coverage` alone
**Core behaviour**
- [ ] TS3f the same with `-F`, `--filter=`, `--dir`, `-C`, and with `run` → `test:coverage`
- [ ] TS3g target `vitest --coverage` (watch) → `test:run`, and the reason is printed
- [ ] TS3h target `vitest run` (no coverage) → `test:run`
**Edge cases**
- [ ] TS3i unknown package, then a package with no such script → `test:run`
- [ ] TS3j two packages with the same name → `test:run`
- [ ] TS3k `--filter "./packages/*"` and `--filter frontend...` → `test:run`
- [ ] TS3l a relay followed by `&& echo done` → `test:run`
- [ ] TS3m a relay to another relay → `test:run`
- [ ] TS3n a matching package only under `node_modules` → `test:run`
- [ ] TS3o `--dir ../other` → `test:run`
- [ ] TS3p target `vitest run --coverage --watch` → `test:run`
- [ ] TS3q (review round 1) every command `ship.md` prescribes for this step passes the shell guard; the script inside an `if` is denied
- [ ] TS3s (review round 2) a root script that runs coverage itself → `test:coverage`, never reported as having no coverage
- [ ] TS3r (review round 1) a copy of the package under `.claude/worktrees/x/` → `test:coverage`

#### `.claude/hooks/test-workflow-contracts.sh` — prompts
- [ ] TF1 `closing.md` and `tracks.md` each ask for one `git fetch origin` and a second call before concluding `orphaned`
- [ ] TF2 `review.md` and `orchestrate.md` give the form with `--base` and `--surface`; `ship.md` and the overlay template describe `Surface:`
- [ ] TF3 the three prompts put `Contract (validated by this go)` in the message, before the question
- [ ] TF4 the three prompts carry the same limit, 1,800 characters, and the same three budgets
- [ ] TF5 a question built with those budgets, filled from `docs/specs/fast-lane.md` with the longest slug, stays at or under 1,800 characters; the old form built from the same spec passes 2,000
- [ ] TF6 the parsed lines stay first and adjacent in both gates
- [ ] TF7 the template, `frozen-cases.md`, `arbiter.md` and `patterns/tests.md` agree on the id rule; its examples (`test_b3_x`, `B517`, `test_s27_ac5_a`, `U7`) match `REWRITE_CASE_RE` and `ROW_RE` read from `loop-record.py`, and `S27` matches neither

**Existing cases amended** (they assert wrong answer 2, the contract inside the question):
- PK71.3 and PK71.3b: `## Pour toi` is printed in the message, no longer in the question after the parsed block.
- PK71.6: the order becomes message (view, contract), then question (`Validation: auto`).
- `test-fullset.sh`, `FLOOR`: 24 cases → 32, a count and not a behaviour.
- No other existing case changes.

## Vigilance (carried from research)
- A stale local default branch may only give `orphaned`, never a wrong `closable`.
- The commit checked is the head of the pass's own PR, never the head of a later hop.
- The parsed lines of both gates stay first and adjacent, and `loop-record.py` is not edited.
- The first line of ship's vitest block keeps its exact shape (TS3 extracts on it).
- A background set that was not started leaves no record, and never stops ship from running the suite.
- On doubt about the base, the suite starts.
- No permission entry is added to `settings.json` or `install.sh`.
- No `… | grep -q` under `pipefail`; shellcheck clean; no network in the suites.
- TF5 counts characters whatever the locale (Python `len` on decoded text, not `wc -m`).
- An empty `mergedAt` never shifts the commit id into the merge date (LP46.14).
- `patterns/tests.md` no longer contradicts the id rule of a rewritten test-after case.
- The Purge line, the `Permission widening:` block and `Plan critic, open` each keep a place at the gates.
- Pinned texts stay: `kit-fullset.py run -- <command>` in `review.md` and `orchestrate.md`, `exactly one command` in the overlay template, `holds exactly one command` in `ship.md`, `orphaned:<b>` in `tracks.md`.
- A new case that is green before the code is a pin, never bent to fail.
- The possible prompts of the two new command shapes are stated in the plan and in `ship.md`, never lifted by an allow entry.

## Acceptance criteria (carried from the entry artifact)
- [ ] On a fixture stack whose hops merged after their own base, `--chain` prints `closable` when the
      PR's head commit is in the default branch, and still `orphaned:<base>` when it is not.
- [ ] When that ancestry cannot be checked (commit unknown locally, no remote ref), the answer is never `closable`.
- [ ] The prompts of both gates put the full contract in the message and a bounded view in the question;
      the text they prescribe fits under the question limit, with the longest existing spec as the example.
- [ ] The record hook still accepts a `Contract go` written in the new form.
- [ ] A fixture monorepo whose root `test:coverage` relays to a run-once coverage script runs the coverage,
      and a relay to a watch or coverage-less script does not.
- [ ] A `declared-rewrite` verdict on a test-after case written as the plan template prescribes is recorded
      by the ledger; a verdict that names no identifiable case is still refused.
- [ ] On a diff limited to the front end, the background set of a project with a backend suite does not start that
      suite; on a diff that touches the backend, it does.
- [ ] `/kit:doctor` warns on a fixture with `frontend/src` and an empty `app_roots`, naming `app_roots`; a
      project with its code in `src/` alone stays `ok`.
- [ ] Every existing suite passes, except cases that assert one of the six wrong answers, each named in the plan.

## Gate
- 2027-01-02 go
- Contract: as written
- Doctor level for an undeclared app folder → `INFO`, the doctor's exit code unchanged
- How a project names the folders of its background command → a `Surface:` line in its ship overlay
- Id of a rewritten case whose title has none → the next free `U` id, at the start of the new title

## Plan critic
- completeness: 95
- quality: 93
- surviving blockers: none
- pass 1: F1 and F2 (Major) confirmed by the verifier and fixed; F3-F8 (Minor) carried. Pass 2: F9 and F10 (Minor) fixed in place.
