# Plan: retire-prompts   (entry: docs/specs/retire-prompts.md · research: docs/work/retire-prompts/research.md · design: n/a)
Token profile: economy
Base: 38bd28501e0d7716f274a1fc5be726dbbf5d7775

## Pour toi (lecture 3 min)
Taille : grosse · Migration destructive : aucune migration

### Objectif
Le kit perd treize commandes qui faisaient double emploi avec la boucle, sans perdre les règles qu'elles étaient seules à porter.
Une mise à jour les enlève aussi de tes projets, après en avoir gardé une copie.

### Ce que ça touche
~~~
LoopKit/
├── install.sh                                (~) retire les anciennes commandes, avec sauvegarde
├── README.md                                 (~) nombre de commandes, et ce qu'une mise à jour retire
├── .claude/
│   ├── commands/
│   │   ├── bmad/dev.md                       (-) la boucle fait ce travail
│   │   ├── bmad/qa.md                        (-) la review et le ship font ce travail
│   │   ├── bmad/sm.md                        (~) modèle de story sans les rubriques que plus personne ne remplit
│   │   ├── loop/orchestrate.md               (~) refuse une story encore en brouillon
│   │   ├── loop/product.md                   (~) ne cite plus les commandes supprimées
│   │   ├── loop/tracks.md                    (~) idem
│   │   ├── refactor/split.md                 (~) Python et fichiers gelés
│   │   └── refactor/types.md                 (-) couvert par les règles et les hooks
│   ├── guides/orchestrate.md                 (~) ne cite plus /bmad:dev
│   ├── guides/review/correctness.md          (~) signale ce qui dépasse du contrat (venait de /bmad:qa)
│   └── hooks/
│       ├── test-install.sh                   (~) cas de test du retrait
│       └── test-workflow-contracts.sh        (~) cas de test des textes
├── addons/fastapi/
│   ├── README.md                             (~) tableau des commandes et des patterns
│   ├── commands/backend/
│   │   ├── audit.md                          (-) fusionnée dans security
│   │   ├── crud.md                           (-) règles déplacées
│   │   ├── deps-audit.md                     (-) fusionnée dans security
│   │   ├── endpoint.md                       (-) déjà couverte par le modèle
│   │   ├── middleware.md                     (-) devient un pattern
│   │   ├── model.md                          (-) règles déplacées
│   │   ├── rag.md                            (-) fusionnée dans les patterns RAG
│   │   ├── security.md                       (~) audite tout, une seule route, ou les dépendances
│   │   ├── service.md                        (-) règles déplacées
│   │   ├── sse-stream.md                     (-) devient un pattern
│   │   └── test.md                           (-) règles déplacées
│   ├── rules/07-backend.md                   (~) pointe vers les deux nouveaux patterns
│   └── skills/
│       ├── patterns/fastapi-architecture.md  (~) règles de modèle et de service
│       ├── patterns/middleware.md            (+) CORS, journal, limite de débit, ordre
│       ├── patterns/pytest-backend.md        (~) tableaux de cas, noms de tests
│       ├── patterns/rag-chat.md              (~) règles côté question
│       ├── patterns/rag-ingestion.md         (~) règles côté documents
│       ├── patterns/sse-stream.md            (+) flux d'événements vers le navigateur
│       └── templates/endpoint.md             (~) ordre d'écriture
└── docs/
    ├── ADAPTATION.md                         (~) ce qu'une mise à jour retire
    ├── Claude_Workflows.md                   (~) carte des commandes
    ├── RATIONALE.md                          (~) carte des commandes
    ├── product/backlog.md                    (~) ligne de cette passe
    ├── specs/retire-prompts.md               (+) contrat
    └── work/retire-prompts/                  (+) recherche et plan
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue : le kit n'a pas de base.

### Pourquoi chaque ajout
- Liste des chemins retirés dans `install.sh` : critère « plus aucun chemin retiré après une mise à jour ».
- Patterns `sse-stream` et `middleware` : critère « un projet sans RAG garde SSE et middleware ».
- Alternative écartée : laisser un petit fichier de renvoi à l'ancien chemin. La commande morte resterait dans chaque projet.

### Comment tu testes
1. Mets à jour EcoCrew avec `install.sh … --fastapi` → le résumé nomme les 13 commandes retirées et le dossier de sauvegarde.
2. Relance la même mise à jour → rien n'est retiré, rien n'est annoncé.
3. Mets à jour un projet FastAPI **sans** `--fastapi` → ses commandes `/backend` restent, seules les 3 du cœur partent.

## Skips
- INTERFACE: SKIP, no screen. DB: SKIP, none. Backend: SKIP, none.
- TS/Python test-first layers: SKIP, no such module. Kit cycle: suite case first, red observed, then the change.
- Codex: SKIP, its sandbox fails on this machine (bwrap); inline.

## Write chain (sequential)
1. RED: IN106-IN115 in `test-install.sh`, on a scratch copy of the kit where files are still shipped or removed as the case needs.
   GREEN: `install.sh` (Contract 1). The list holds the 13 paths from the start; IN112 stays red until steps 2-4 delete the files.
2. RED: RP1-RP6 in `test-workflow-contracts.sh`, with lines 426-429 and FA11 repointed. RP1 has one check per
   name and stays red until step 5: each step turns its own names green. GREEN: FastAPI moves and merges
   (Contracts 2-4): write each destination first, then delete the source.
3. RED: RP7, RP8. GREEN: `bmad/`, story states, `orchestrate.md`, `correctness.md`, their citers (Contract 5).
4. RED: RP9. GREEN: `refactor/` (Contract 6).
5. RED: RP10. GREEN: README, docs maps and counts (Contract 7).
6. Refactor under green, then the touched suites, `kit-lint.sh`, `kit-doctor.py`. The full set runs at review start and at ship.

Each source is deleted by its exact path, one file per argument, never a folder.

## Parallel lots (inside this track, same tree)
none — fully sequential (`test-workflow-contracts.sh` is shared by most steps).

## Track isolation
- Worktree: none, single track, on `feat/retire-prompts` from main.
- Shared foundations touched: the installer, two kit suites, the loop commands, backlog.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| install.sh | Edit | Contract 1 |
| README.md | Edit | counts, retirement in "Updating" |
| .claude/commands/bmad/dev.md | Delete | K-05 |
| .claude/commands/bmad/qa.md | Delete | K-05 |
| .claude/commands/bmad/sm.md | Edit | story template and states |
| .claude/commands/loop/orchestrate.md | Edit | a `Draft` story stops |
| .claude/commands/loop/product.md | Edit | writers of the board, states |
| .claude/commands/loop/tracks.md | Edit | states |
| .claude/commands/refactor/split.md | Edit | C-05, C-06 |
| .claude/commands/refactor/types.md | Delete | K-08 |
| .claude/guides/orchestrate.md | Edit | citer |
| .claude/guides/review/correctness.md | Edit | scope check that lived in `/bmad:qa` |
| .claude/hooks/test-install.sh | Edit | IN106-IN115 |
| .claude/hooks/test-workflow-contracts.sh | Edit | RP1-RP10, 426-429, FA11 |
| addons/fastapi/README.md | Edit | tables, fork notes, non-RAG line, audit pointer |
| addons/fastapi/commands/backend/audit.md | Delete | S-01, into security |
| addons/fastapi/commands/backend/crud.md | Delete | S-01 |
| addons/fastapi/commands/backend/deps-audit.md | Delete | S-01, into security |
| addons/fastapi/commands/backend/endpoint.md | Delete | S-01 |
| addons/fastapi/commands/backend/middleware.md | Delete | S-01, becomes a pattern |
| addons/fastapi/commands/backend/model.md | Delete | S-01 |
| addons/fastapi/commands/backend/rag.md | Delete | S-01, into the rag patterns |
| addons/fastapi/commands/backend/security.md | Edit | merge target |
| addons/fastapi/commands/backend/service.md | Delete | S-01 |
| addons/fastapi/commands/backend/sse-stream.md | Delete | S-01, becomes a pattern |
| addons/fastapi/commands/backend/test.md | Delete | S-01 |
| addons/fastapi/rules/07-backend.md | Edit | routing, within 290 lines |
| addons/fastapi/skills/patterns/fastapi-architecture.md | Edit | model and service rules |
| addons/fastapi/skills/patterns/middleware.md | Create | from the command |
| addons/fastapi/skills/patterns/pytest-backend.md | Edit | case tables, naming, pairing |
| addons/fastapi/skills/patterns/rag-chat.md | Edit | query side of `rag`, citers |
| addons/fastapi/skills/patterns/rag-ingestion.md | Edit | index side of `rag`, citer `rag.md` |
| addons/fastapi/skills/patterns/sse-stream.md | Create | from the command |
| addons/fastapi/skills/templates/endpoint.md | Edit | write order |
| docs/ADAPTATION.md | Edit | retirement and its backup; "les commandes" no longer said to go as `.new` |
| docs/Claude_Workflows.md | Edit | commands, states, counts |
| docs/RATIONALE.md | Edit | commands, counts |
| docs/product/backlog.md | Edit | board line (carries the uncommitted core-patterns-fixes SHIPPED edit) |
| docs/specs/retire-prompts.md | Create | contract |
| docs/work/retire-prompts/ | Create | research, plan, route files |

`docs/measurements/token-audit-2026-12-21.md` and `context-audit-2026-12-21.md` are untracked and not ours: never staged.
`docs/ADAPTATION.md:344` says "les commandes `/backend:*`": still true, that line is not edited.

Permission widening: none

## Contracts
1. **Retirement** (`install.sh`). `RETIRED_PROMPTS`, an array of `<origin> <path>` entries, origin `core` or `fastapi`: the ten
   `/backend` files are `fastapi`, `bmad/dev.md`, `bmad/qa.md` and `refactor/types.md` are `core`. `retire_prompts` runs once, after
   `ADDONS_BEFORE` is read and before any copy. For each entry:
   - A `fastapi` entry is left, silently, unless this run has `--fastapi`: without it the replacing patterns are not copied either.
     When its file exists and the proof below holds, it is (or stays) listed in the manifest, so a later run with `--fastapi` can still retire it: a first
     update without the flag must not turn the kit's files into the project's own.
   - Absent (no file and no link) → nothing.
   - Proof that the kit shipped it: `.claude/kit-manifest` exists and holds the exact line; or there is no manifest and the kit was there
     before this run (`KIT_WAS_HERE`), plus the FastAPI marker (`ADDONS_BEFORE`) for a `fastapi` entry.
   - With a manifest and no line → left, silently: it is the project's own file. No manifest and no proof → left, and named.
   - Proved, but the path or any folder between the project root and it is a symlink, or it is not a regular file → left, and named.
   - Otherwise → copied with `cp -p` to the run's backup folder (`KIT_BACKUP`, created if empty), compared, then removed with `rm -f` on
     that one path. A failed copy or compare stops the install before the removal.
   Folders are never removed. The backup-folder code is shared with `copy_kit`, not written twice.
   `write_manifest` drops every entry this run processed, removed or left, so a file left is the project's from then on;
   the `fastapi` entries waiting for the flag are the exception above. Summary, after the kit-code block and only when not empty: the
   retired files with the backup folder; the ones left with the reason; for each file retired by this run, its
   `.claude/overlays/<path without .claude/>` when it exists, as kept. The text says a
   project's own version can be brought back from the backup under another name. Bash: `"${a[@]:-}"` for a possibly empty array.
2. **New FastAPI patterns.** `sse-stream.md`: route, generator, event table, "never `yield` from a `finally`", progress variant, rules,
   checklist, and the pointer to `rag-chat.md` as one user of the envelope. `middleware.md`: shapes, caveats, registration order, rules,
   checklist. Neither keeps frontmatter, `$ARGUMENTS` or an agent process. Code is moved unchanged. Neither needs a `rag-*` file to be
   understood.
3. **Rules moved.**
   - `templates/endpoint.md`: a "Write order" section: model and its export, schemas, service test, service, route and registration,
     revision then read it, API test last. The service test is seen red before the service exists. Upgrade then downgrade both work.
   - `fastapi-architecture.md`: the `models/__init__.py` line also says an unexported model gives an empty revision; Model gains
     `back_populates`, never `backref`, `String(N)`, and that `tenant_id`'s own index does not cover a filtered list; Service gains
     "multi-step package": tree, orchestrator that writes a terminal state on every error path, clients reached through
     `core/{client}.py`.
   - `pytest-backend.md`: the endpoint and service case tables; naming `test_{action}_{scenario}`, and
     `test_b<n>_{action}_{scenario}` under `tests/services/`; a case added later takes the next free `B` id, is written from the plan or
     the bug report without opening the module, and is reported for the plan; a package pairs file by file
     (`tests/services/export/test_pipeline.py` ↔ `app/services/export/pipeline.py`).
   - `rag-ingestion.md`: rows of "where the request lands" for `services/ingestion/`, a payload change needs a backfill or a re-ingest,
     retries only on 429, 503 and timeout. Its sentence citing `rag.md` names no file any more. `rag-chat.md`: the rows for
     `services/search.py` and `services/chat/`, "bad answers are a retrieval question first: `/backend:rag-audit`", JSON parse failure
     falls back. A rule either file already states is not written twice.
   - `07-backend.md`: two rows, `sse-stream.md` and `middleware.md`; two wrapped rows shortened, so the file stays at 290 lines or fewer.
4. **`/backend:security`** takes a scope: everything (default), one route or service, or the dependencies. It keeps every heading
   `security-auditor.md` names. It gains `### Errors`, `### Layering` and `### Tests` from `audit`, "check every verb",
   "update and delete go through the tenant-checked read", the output shape with `## Not verified`, and under `### Dependencies` the
   tools, the known-risky table, versions, maintenance, licences, ghosts, count table and "never upgrade". Items both held are kept once.
5. **BMAD.** Story states become `Draft → Approved → InProgress → Done`, plus `Dropped`: `Review` goes from `sm.md`, `tracks.md`,
   `product.md`, `Claude_Workflows.md`. The story template loses `Dev Agent Record` and `QA Results`; `Plan` and `Change Log` stay. An
   older story still at `Review` is not `Approved`, so `/loop:tracks` drops it, as today. Rules that move: `orchestrate.md` Phase 0
   step 3, a story whose `Status` is `Draft` stops and asks, board or not; `guides/review/correctness.md`, a change no acceptance
   criterion or plan line asks for is a finding (Minor, Major when it changes behaviour a user sees). "Each criterion, and how it was
   observed" already lives in `loop/ship.md:161-164`. `product.md:223` names `/loop:review` for scope creep against the story.
6. **`/refactor:split`.** TypeScript thresholds from `02-architecture.md`, Python ones from `07-backend.md`. Python: the module becomes a
   package of the same name, `__init__.py` re-exports what was public, tests with `python -m pytest <paths>`, no TypeScript command.
   Frozen layer: the existing test file is not edited, moved or renamed, and must pass at the end as it is; the old import path keeps
   working through a re-export; each new test-first module is code moved, so its exact path goes in `.claude/.tdd-unfrozen` with the
   reason, which asks the user (`__init__.py` needs none); no new behaviour. A name the frozen test patches stays, with its callers, at
   the path it patches; when that is not possible, stop and report, it is a plan decision.
7. **Maps, counts and user docs.** README.md "Updating", `docs/ADAPTATION.md` and the header of `install.sh` say that an update also
   removes the kit commands no longer shipped, after a backup. Core commands 31 → 28 (README.md twice, RATIONALE.md); `/backend:*` 13 → 3 (`Claude_Workflows.md`); FastAPI
   README: command table, "all fifteen carry" and "five audit commands" recounted from the files, the `background: false` advice for
   `crud` and `endpoint` dropped, "delete the two `rag-*.md` patterns and `/backend:rag-audit`", the audit pointer to
   `/backend:security`. Its manual `cp` route says it removes nothing. The text saying `/backend:*` is what EXECUTE builds with goes.
8. No guard, allow or deny changes.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — none in the TS/Python sense
No frozen layer. The kit cases below are written and seen red before each change; those marked "stays" are green before and after.

#### .claude/hooks/test-install.sh
**Core behaviour**
- [ ] IN106 an update of a project whose manifest lists the 13 paths removes them all with `--fastapi`; each backup is byte for byte the
      file that was there, one modified by the project included; the summary names each file and the backup folder
- [ ] IN107 the same without a manifest, FastAPI marker present; the new manifest lists none of the 13
- [ ] IN108 a second run removes nothing, prints no retirement line and creates no backup folder; a fresh install, with and without
      `--fastapi`, holds none of the 13
**Business rules**
- [ ] IN109 without `--fastapi`, the `/backend` files stay, stay listed, and only the 3 core paths go
- [ ] IN110 kept: a project's own `commands/backend/mine.md`; a file at a retired path the manifest does not list; and, with no manifest
      and no FastAPI marker, a project's own `commands/backend/test.md`, which is named in the summary
- [ ] IN111 an overlay at `.claude/overlays/commands/bmad/dev.md` is kept and named; the next run keeps it and prints no retirement line
- [ ] IN112 no path of `RETIRED_PROMPTS` exists in the kit's `.claude/` nor in an addon, and the list holds the 13 paths
**Edge cases**
- [ ] IN113 a retired path that is a symlink to an outside file, and a `commands/bmad` folder linked outside: the outside
      `dev.md` and `qa.md` are unchanged, the install ends well, the summary names them as left
- [ ] IN114 no manifest, FastAPI marker present: a first update without `--fastapi`, then one with it, removes and backs up the
      `/backend` files, and the manifest lists none; one of the ten, deleted before the first update, is never listed
- [ ] IN115 the backup cannot be written (`.claude/kit-backup` is a regular file): the install exits non-zero and the retired file is
      still there, byte for byte

#### .claude/hooks/test-workflow-contracts.sh
- [ ] RP1 no shipped text names a deleted command, as `/backend:<name>`, `/bmad:dev`, `/bmad:qa`, `/refactor:types` or by its file path;
      `install.sh`'s list and the suites are the only exceptions
- [ ] RP2 `sse-stream.md` and `middleware.md` are patterns without frontmatter or `$ARGUMENTS`, named by `07-backend.md` and the FastAPI
      README; `sse-stream.md` sends `error` then `done` outside any `finally` (FA11 repointed); `middleware.md` keeps CORS last added;
      the README's non-RAG line names only the two `rag-*.md` patterns and `/backend:rag-audit`
- [ ] RP3 `endpoint.md` gives the service test before the service and the API test last
- [ ] RP4 `fastapi-architecture.md` holds the empty revision, `back_populates`, and the terminal state on every error path
- [ ] RP5 `pytest-backend.md` holds both case tables, `test_b<n>_{action}_{scenario}`, the next free `B` id and the package pairing
      (lines 426-429 repointed); the two rag patterns hold the landing rows, the re-index rule and the retry rule
- [ ] RP6 `security.md` holds the three scopes, the known-risky table, licences, ghosts, layering, `Not verified`, and every heading
      `security-auditor.md` names; `07-backend.md` stays within its budget (stays)
- [ ] RP7 no shipped text writes or reads a story at `Review`, nor names `Dev Agent Record` or `QA Results`, the suites excepted; each state left in `sm.md`
      has a writer
- [ ] RP8 `orchestrate.md` stops on a `Draft` story; `correctness.md` reports a change no criterion asks for
- [ ] RP9 `split.md` names both threshold tables, `python -m pytest`, the untouched frozen test, the re-export and `.tdd-unfrozen`
- [ ] RP10 the command counts written in README.md, RATIONALE.md and `Claude_Workflows.md` equal the number of files

### Test-after
None: every change above has its case first. The prompts are checked by strings; no suite replays an agent following them.

## Vigilance (carried from research)
- Path alone never proves the kit shipped a file; a file created after the retirement is never removed.
- No retired path is deleted outside the project through a link, at the file or at any parent folder. `copy_kit` still writes shipped
  files through a link: existing limit, unchanged.
- The backup exists and matches before the removal; `KIT_BACKUP` is set when a run only retires.
- Retirement comes before `write_manifest`, and a removed path is never listed: a stale entry blocks a project's own file.
- `--fastapi` absent: the addon's files are untouched, and listed when the kit shipped them.
- `/kit:doctor` is green on a dead `/backend:*` mention; only RP1 proves there is none.
- `07-backend.md` reaches an existing project as `.new`: the new patterns are also reachable from `FASTAPI-ADDON.md` and `rag-chat.md`.
- The new pattern names do not start with `rag`.
- The fixes of 2026-12-24 survive: `done` on both normal paths, no `yield` or `await` in a `finally`, login limited per address and per
  email, parent read under the tenant.
- Every item of a deleted checklist is at its new place, already stated elsewhere, or named in the review as dropped with its reason.
- `security-auditor.md` still finds each heading it names in `security.md`.
- Two installs in the same second share a backup folder: existing limit, unchanged.
- Known limit: a FastAPI project already updated without `--fastapi` by a kit from before this pass has a manifest that lacks its
  `/backend` files; they stay, as nothing tells them from the project's own.

## Acceptance criteria (carried from the entry artifact)
- [ ] After an update, no retired path is left in a project that had it, and each removed file is in the backup, byte for byte,
      whether or not the project had modified it.
- [ ] The retirement works on a project installed before `.claude/kit-manifest` existed, and the manifest lists no retired path.
- [ ] An update removes nothing outside the list: a project's own command, an overlay, the files of an addon this run did not select.
- [ ] A retired path that is a symlink, or sits behind a symlinked folder, never makes the installer delete a file outside the project.
- [ ] A second update in a row retires nothing and reports nothing. A fresh install contains no retired path.
- [ ] The summary names each retired file and where its backup is; an overlay left for a retired prompt is kept and named.
- [ ] No path is both shipped and retired: a suite case fails if one is.
- [ ] Each unique rule of a deleted or merged command is found at its new place. At least: write order 3a before 3b, the
      `models/__init__.py` export, `back_populates`, the package test pairing, the terminal state on errors, the `test_b<n>` rule, the
      case tables, the tables of `audit`, `deps-audit` and `rag`.
- [ ] A project without RAG that deletes the `rag-*` patterns keeps the SSE and middleware patterns.
- [ ] The story states and board transitions `/bmad:dev` and `/bmad:qa` wrote each have a remaining writer, or are removed from every
      text that reads them.
- [ ] No shipped file names a deleted command, and the new patterns are reachable from the FastAPI routing.
- [ ] `/refactor:split` says how to split a Python file and a frozen layer without breaking the test freeze.
- [ ] Full kit suites, kit-lint and `/kit:doctor` are green.

## Plan critic
- completeness: 96
- quality: 94
- surviving blockers: none

## Gate
- 2026-12-26 go
- Contract: as written
- Which proof lets the installer remove a file → the manifest lists it; with no manifest, the kit (and the FastAPI marker for `/backend`)
  was there before the run; otherwise the file stays
- Does the story keep a build record → no: plan, PR body and `Change Log`; the `Review` state goes too

## Open questions, proposed answers
1. Which proof lets the installer remove a file? → The manifest lists it; with no manifest, the kit (and the FastAPI marker for
   `/backend`) was there before the run. Otherwise the file stays. Decides IN107, IN110.
2. Does the story keep a build record once its two sections go? → No: the plan, the PR body and `Change Log` hold it, and the `Review`
   state goes too. Decides RP7.
