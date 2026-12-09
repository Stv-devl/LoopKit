# Plan: kit-attempts.py keeps its exit-3 contract when the board cannot be marked   (entry: docs/specs/kit-attempts-missing-board.md · research: docs/work/kit-attempts-missing-board/research.md · design: n/a)
Token profile: economy
Base: a98b6f4

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Au 3e échec d'un gate, `kit-attempts.py` plante aujourd'hui avec une traceback dans deux cas : le board n'existe pas, ou la ligne visée est introuvable ou en double. Il perd alors sa sortie 3 et son JSON. Après cette passe, il affiche un avertissement sur stderr et garde son JSON et sa sortie 3.

### Ce que ça touche
~~~
LoopKit/
└── .claude/hooks/
    ├── kit-attempts.py      (~) l'étape board dégrade en avertissement au lieu de planter
    └── test-attempts.sh     (~) 5 cas ajoutés (MB1-MB5)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table : c'est du code du kit.

### Pourquoi chaque ajout
- MB1 : le critère « board absent ».
- MB2/MB3 : les critères « unité trouvée 0 fois / 2 fois ».
- MB5 : le critère « sous le plafond, le board n'est jamais touché ».
- MB4 : le critère « fichier board présent mais illisible ». Il correspond à la question ouverte 2 de la recherche, pour laquelle je propose de dégrader à la lecture seulement, l'écriture ne change pas.
- Alternative écartée : créer le board absent. C'est hors scope, et le board appartient à `/loop:product`.

### Comment tu testes
1. Dans un dossier sans `docs/product/backlog.md`, lancer 3 fois `python3 .claude/hooks/kit-attempts.py fail docs/work/x/plan.md g r --board docs/product/backlog.md --unit U`. La 3e fois, la sortie est 3, le JSON a `"blocked": true` et stderr affiche une seule ligne `kit-attempts: board … not found…`, sans traceback.

## Skips
- DB : SKIP, aucune base.
- Backend / Front / Wiring : SKIP. C'est un seul script Python du kit, déjà câblé (kit-ci.yml:67, install.sh:399/408).
- INTERFACE : SKIP, pas d'écran.

## Write chain (sequential)
1. RED : le thread principal ajoute MB1-MB5 à `.claude/hooks/test-attempts.sh`, juste avant le bloc HJ2/HJ1 (qui doit rester le dernier), puis lance la suite. La suite doit échouer sur MB1 (traceback, sortie 1). Le test-writer est écarté, car sa garde refuse les suites shell du kit, comme dans les passes précédentes.
2. GREEN : dans `.claude/hooks/kit-attempts.py`, `block_board` signale un échec sans lever d'exception, et `main()` affiche l'avertissement puis garde le JSON et la sortie 3.
3. Tests : la suite complète `test-attempts.sh`, puis `test-hooks.sh` au moment du ship.
4. Refactor : rien de prévu au-delà du code minimal.

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: none.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| `.claude/hooks/kit-attempts.py` | Edit | `block_board` returns a reason string (or `None` on success) instead of raising on an absent/unreadable board or a unit not matched exactly once; `main()` prints `kit-attempts: <reason>, unit not marked BLOCKED` to stderr and keeps the JSON + exit 3 |
| `.claude/hooks/test-attempts.sh` | Edit | MB1-MB5, pure insertion before HJ2 |

Permission widening: none

## Contracts
- `block_board(path, unit, gate, reason) -> str | None`. It returns `None` when the unit cell was rewritten, or a short English reason when nothing was written:
  - `board <path> not found` on `FileNotFoundError`;
  - `board <path> unreadable: <ErrClass>` on any other `OSError` from the read;
  - the write (temporary file, then `replace`) is unchanged and not wrapped. This answers research open question 2: only the read degrades (plan-critic F6), and a write-time `OSError` stays out of scope;
  - `unit '<unit>' matched <n> board lines` when the match count is not 1.
- The board write (temporary file, then `replace`) happens only when the match count is exactly 1, as today.
- `main()`, when `block_board` returns a reason, prints one stderr line `kit-attempts: <reason>, unit not marked BLOCKED`. The stdout JSON and the exit code (3) are unchanged.
- Out of the contract and unchanged:
  - `--board` without `--unit` still exits through `parser.error` (exit 2);
  - the `board_allowed` refusal still exits 2.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first — `.claude/hooks/test-attempts.sh` (kit shell suite, frozen after the go)
This plan corrects a defect: MB1 reproduces it (crash with a traceback, seen 2026-12-09).

Each case uses its own gate key (`mb1` … `mb5`) on `$ARTIFACT`. In MB1-MB4, the first two failures run without `--board`, and the third runs with it. Each case captures stdout, stderr and the exit code separately under `set +e`. Expected values are literals.

Every MB1-MB4 case also asserts the shared expectations:
- stderr is exactly one line (`wc -l` == 1);
- the stdout JSON holds `.blocked == true and .count == 3` and its own `.gate`;
- `attempts.json` holds `.<key>.count == 3`.

**Reproduction**
- [ ] MB1 absent board at the ceiling: `--board "$SCRATCH/docs/product/missing.md" --unit 'Example bug'`. Expected:
  - exit 3;
  - stdout JSON `.blocked == true and .count == 3 and .gate == "mb1"`;
  - stderr holds `kit-attempts: board` and `not found, unit not marked BLOCKED`, and no `Traceback`;
  - `attempts.json` `.mb1.count == 3`;
  - `missing.md` still does not exist.

**Business rules**
- [ ] MB2 unit matching no line: existing `$BOARD`, `--unit 'No such unit'`. Expected:
  - exit 3 and the same JSON shape (`.gate == "mb2"`);
  - stderr holds `kit-attempts: unit 'No such unit' matched 0 board lines, unit not marked BLOCKED`, and no `Traceback`;
  - `$BOARD` byte-identical (`cmp` against a copy taken before the call).
- [ ] MB3 unit matching two lines: a scratch board `$SCRATCH/docs/product/dup.md` made of the fixture plus a second `| Example bug | docs/work/other/debug.md | BUG | IN LOOP | — |` row, with `--unit 'Example bug'`. Expected:
  - exit 3;
  - stderr holds `matched 2 board lines, unit not marked BLOCKED`, and no `Traceback`;
  - `dup.md` byte-identical.

- [ ] MB5 below the ceiling the board is never touched: gate key `mb5`, two failures with `--board "$BOARD" --unit 'Example bug'`. Expected:
  - each exits 0 with `.blocked == false` (counts 1 then 2);
  - stderr is empty on both calls;
  - `$BOARD` byte-identical (`cmp` against a copy taken before the first call).
  Covers criterion 4, "below the ceiling nothing touches the board" (plan-critic F1).

**Edge cases**
- [ ] MB4 board path that is a directory (`mkdir "$SCRATCH/docs/product/dir.md"`), as an unreadable board. Expected:
  - exit 3 and the JSON `.gate == "mb4"`;
  - stderr holds `kit-attempts: board` and `unreadable` and `unit not marked BLOCKED`, and no `Traceback`.

The existing cases stay byte-identical: the matching-unit rewrite at `:15-26`, the B2a refusals and the HJ cases cover "existing behaviour unchanged".

### Test-after
none.

## Vigilance (carried from research)
- The board must stay byte-identical when the unit matches 0 or 2+ lines. No write may come before the match check.
- The warning goes to stderr only, and stdout stays the single JSON line.
- Exit 3 must hold on every degraded path. Never 1 (an uncaught exception) and never 2 (that code means a refusal).
- No bare `except Exception`. Catch `OSError` around the read only, and the unit count by value.
- `--board` without `--unit` keeps `parser.error` (exit 2), which is OUT.
- New cases use their own gate keys and sit before HJ2/HJ1, which stay last.
- Format the unit as `'<unit>'` with an f-string, never `{unit!r}`: repr switches to double quotes on an apostrophe (F5).
- Exactly one stderr line on each degraded path, and the JSON plus count asserted in every MB case (F2, F3).
- Research open question 1 (an orchestrate note about the warning): not done, the pass stays on the script and its suite. Open question 2: only the read degrades on `OSError`, and the write is unchanged (F4, F6, F7).

## Acceptance criteria (carried from the entry artifact)
- [ ] Third `fail` with `--board docs/product/backlog.md` absent: exit 3, stdout JSON with `"blocked": true` and `"count": 3`, one stderr line naming the board as absent, and no `Traceback` on stderr. `attempts.json` holds count 3.
- [ ] Third `fail` with an existing board and a `--unit` matching no line: exit 3, the same JSON, one stderr line naming the unit and `0` matches, no traceback, and the board left byte-identical.
- [ ] The same with a `--unit` matching 2 lines: exit 3, the stderr line names the match count `2`, and the board is left byte-identical.
- [ ] Existing behaviour unchanged: a matching unit is still rewritten to `BLOCKED — <gate> failed 3x : <reason>`, below the ceiling nothing touches the board, and the whole `test-attempts.sh` suite stays green.

## Plan critic
- completeness: 92
- quality: 93
- surviving blockers: none
- Pass 1: F1 Major (criterion 4 had no case). Fixed by adding MB5.
- Pass 2: F6 Major (the write branch had no test). Fixed by narrowing the contract to read only.
- Pass 3: clear.

## Gate
- 2026-12-09 go (user, Plan gate). Frozen cases to amend: none. Permission widening: none.
- Contract: as written.
- Open question 1, orchestrate note about the warning → no.
- Open question 2, unreadable board → degrade on read only (MB4); the write is unchanged.
- Open question 3, message wording → as in the test plan, unit quoted with `'…'` and no repr.
- The test-writer is skipped (its guard refuses kit shell suites), so the main thread writes MB1-MB5.
