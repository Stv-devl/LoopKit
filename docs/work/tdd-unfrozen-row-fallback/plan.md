# Plan: an id-carrying .tdd-unfrozen line never falls back to a whole-file exemption   (entry: docs/specs/tdd-unfrozen-row-fallback.md · research: docs/work/tdd-unfrozen-row-fallback/research.md · design: n/a)
Token profile: critical
Base: 862ae659a15b246a91de1eac88ef8997c0c9fd59

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Une ligne `.tdd-unfrozen` qui nomme des cas (`x.test.ts  # U3: raison`) ne dégèle plus jamais tout le fichier. Elle ne dégèle que ces cas, et seulement tant que le record d'un pass est valide. Sans record valide, elle ne fait rien et le fichier reste gelé. Une ligne sans id (`x.test.ts  raison`) garde exactement son comportement d'aujourd'hui : elle exempte tout le fichier, sauf si le record valide a des rows pour ce fichier, auquel cas on passe en rows mode.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/
│   ├── tdd-freeze-tests.sh           (~) distingue les lignes avec id des lignes sans id, ne fait plus exit 0 sur une ligne avec id
│   ├── loop-record.py                (~) docstring de comment_row_lines seulement (pourquoi commenter une ligne avec id reste nécessaire)
│   ├── test-hooks.sh                 (~) nouveaux cas RF/RFP, 4 cas inversés (LP42, LP42.2, LP30.5, LP30.7), 2 needles réécrits (LP57, LP57.2)
│   └── test-workflow-contracts.sh    (~) vérifie que les 3 copies de la regex d'une ligne avec id sont identiques
└── addons/fastapi/hooks/
    ├── tdd_py_lib.py                 (~) regex en constante, + classement d'une ligne, + validité du record
    └── tdd-freeze-tests-py.py        (~) la même décision côté Python
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification. Aucune table lue.

### Pourquoi chaque ajout
- Classement « ligne avec id / ligne sans id » : critères 1 à 5. C'est la seule façon de savoir si une ligne a le droit d'exempter tout le fichier.
- Mode « record valide » (`freeze_rows valid`, `record_valid`) : une ligne avec id est honorée dès que le record est valide, même s'il n'a aucune row pour ce fichier. C'est le cas d'une correction moi que tu valides pendant EXECUTE. Trois cas existants le figent déjà : AM39, AM47.3 et AM47-py. La même règle s'applique à la liste du projet et à celle d'une worktree (spec : « the same on the ROWS_LIST branch »).
- Texte du refus quand la ligne est inerte : demandé par la spec (Scope IN, 5e point).
- Contrat « 3 regex identiques » : critère « un seul format, le même en bash, dans la lib Python et dans loop-record.py ». Écart assumé : la spec dit « une définition par langage », mais côté Python il y en aura deux (la lib et `loop-record.py`). Le contrat RFC1 les garde identiques octet pour octet.
- Alternative écartée : importer `UNFROZEN_LINE_RE` depuis `loop-record.py` dans la lib Python. Dans le repo du kit, `addons/fastapi/hooks/` n'a pas de `loop-record.py` à côté. Il faudrait un chemin de secours, donc un couplage de plus pour une regex d'une ligne.
- Hors périmètre, en follow-up : `tdd-require-red.sh` et `tdd-require-red-py.py` lisent aussi la liste sans regarder les ids. Une ligne avec id posée sur un fichier d'implémentation lève encore l'exigence du RED. La spec ne le couvre pas.
- Risque accepté : une ligne avec id oubliée dans un commit est inerte sur main, mais elle redevient active pendant le pass suivant qui a un record valide. Le refus au commit est déjà parké par la spec.

### Comment tu testes
1. Dans un projet sans record de pass, mets `src/a/x.utils.test.ts  # U2: r` dans `.claude/.tdd-unfrozen`, puis modifie un `expect` de U2 → c'est refusé, et le refus explique que la ligne avec id est inerte sans record.
2. Remplace la ligne par `src/a/x.utils.test.ts  raison` → la même modification passe.
3. Ajoute un nouveau cas à la fin du fichier avec la ligne avec id → ça passe (un ajout pur reste permis).
4. `.claude/hooks/test-hooks.sh` et les trois autres gates du kit sont verts.

## Skips
- DB : SKIP — aucune donnée.
- Backend / Front (couches test-first) : SKIP — changement de hooks du kit. Aucun fichier `utils`/`mapper`/`repository`/`services` sous `src/` ou `shared/`, donc aucune jambe RED→GREEN gardée par un hook. Les cas vivent dans `test-hooks.sh` (test-after), mais la **reproduction est écrite et vue échouer en premier** (05-testing, bugfix).
- INTERFACE : SKIP — aucune surface.
- Wiring : SKIP.

## Write chain (sequential)
1. **Reproduction** — dans `.claude/hooks/test-hooks.sh`, nouvelle fonction `run_row_fallback_cases` appelée par le runner complet, juste après `run_loop_to_pr_review6_cases` (`:8414`). Pas à `:8300`, qui est le sous-ensemble `--lp6-only`. Elle contient RF1 et RFP1 seulement. Lancer `.claude/hooks/test-hooks.sh` et **observer RF1 et RFP1 échouer** (verdict `pass` au lieu de `deny`). Recopier la sortie dans le handoff.
2. **Bash hook** `.claude/hooks/tdd-freeze-tests.sh` :
   - Une constante shell `UNFROZEN_LINE_RE='(\S+)[ \t]+#[ \t]*([UMRBumrb][0-9]+!?(?:[ \t]*,[ \t]*[UMRBumrb][0-9]+!?)*)[ \t]*:.*'`, définie une fois en haut. On la passe en argument aux deux snippets Python, celui de `freeze_rows` (`:205`, qui l'utilise à la place de son littéral) et le nouveau `unfrozen_kind`. Plus aucun autre littéral de ce motif dans le fichier.
   - `freeze_rows` gagne un mode `valid` : exit 0 après les contrôles du record (`:164-184`), avant de calculer les rows. Tous les cas d'exit 1 restent des exit 1.
   - `unfrozen_kind <list>` (Python `-I`, même test de chemin que `unfrozen_names` : premier champ avec `/`, sous-chaîne de `FILE_PATH`) affiche `bare` si une ligne qui nomme le fichier ne matche pas `fullmatch` du motif sur la ligne trimée, sinon `ids` si au moins une ligne avec id nomme le fichier, sinon `none`. Une erreur ou un échec du snippet compte comme `ids`, donc la décision échoue en mode fermé.
   - Bloc de décision moi `:504-508`, la branche auto (`:500-503`) restant inchangée :
     ```
     kind = unfrozen_kind UNFROZEN_LIST
     bare → freeze_rows has || exit 0 ; ROWS_MODE=1            # inchangé
     ids  → freeze_rows valid && ROWS_MODE=1 || ID_LINE_INERT=1
     none, et ROWS_LIST != UNFROZEN_LIST → kind = unfrozen_kind ROWS_LIST
          bare → ! freeze_rows has || ROWS_MODE=1               # inchangé
          ids  → freeze_rows valid && ROWS_MODE=1 || ID_LINE_INERT=1
     ```
     Le commentaire `:146-147` et celui du bloc disent la règle : une ligne avec id ne restreint qu'aux rows, avec un record valide ; une ligne sans id exempte tout le fichier quand le record n'a pas de row pour lui.
   - Quand `ID_LINE_INERT=1`, les deux refus « gelé » (`:756`, `:760`) gagnent un paragraphe en tête : `'.claude/.tdd-unfrozen' names this file only by case-id lines, and an id line unfreezes nothing without its pass's valid loop record (absent, invalid, another branch or a detached HEAD). Outside a pass, unfreeze the whole file with a bare path line and a reason — '<path>  <reason>', no case id (that write asks you).`
3. **Lib Python** `addons/fastapi/hooks/tdd_py_lib.py` :
   - Constante de module `UNFROZEN_LINE_RE = re.compile(r"…")`, octet pour octet le même motif. `unfrozen_ids` (`:562`) l'utilise.
   - `listing_kind(listing, path) -> str` (`bare` / `ids` / `none`, même règle que l'étape 2). Une erreur de lecture ou de décodage (`OSError`, `UnicodeDecodeError`) d'un fichier qui existe renvoie `ids`, en mode fermé. Un fichier absent renvoie `none`.
   - `record_valid(path) -> bool` = `_loop_record(path) is not None`. Toute exception donne `False`.
   - La docstring d'`is_unfrozen` garde sa note « change the three together » et mentionne `listing_kind`.
4. **Hook Python** `addons/fastapi/hooks/tdd-freeze-tests-py.py` `:370-375`, branche auto `:367-369` inchangée. Même arbre que l'étape 2 :
   - liste du projet `bare` → `rows = loop_rows` ; vide → `sys.exit(0)` (inchangé).
   - liste du projet `ids` → si `record_valid`, `rows = loop_rows` et `id_rows = True`, sinon `id_line_inert = True`.
   - sinon, liste de la worktree (la liste de `_rows_listing` différente de celle du projet) : `bare` → `rows = loop_rows` (inchangé) ; `ids` → comme pour la liste du projet.
   - `rows_mode = bool(rows) or bool(refused_ids) or id_rows`.
   - Quand `id_line_inert`, les refus Write (`:416-432`) et non-insertion (`:455-`) gagnent le même paragraphe que l'étape 2.
5. **Le reste du test plan** dans `run_row_fallback_cases` (tous les cas ci-dessous), puis **les inversions** LP42, LP42.2, LP30.5, LP30.7 et les needles de LP57/LP57.2. Le contrat RFC1 va dans `test-workflow-contracts.sh`.
5bis. **Texte devenu faux** : la docstring de `loop-record.py` `comment_row_lines` (`:647-649`). « with the record gone such a line would read as a whole-file exemption » devient « with the record gone such a line unfreezes nothing, but it would come back to life under the next pass's valid record, so it is commented ».
   `.claude/commands/loop/ship.md:251-252` (4bis-local) **reste inchangé**. Le record est encore valide à cette étape, puisqu'il n'est effacé qu'à `:279`. La ligne avec id qu'elle prescrit marche donc sous la nouvelle règle.
6. **Refactor** — suite verte. Pas de nouveau comportement, aucun cas modifié.

## Parallel lots (inside this track, same tree)
none — fully sequential (test-hooks.sh is shared by every step).

## Track isolation
- Worktree: none, single track (`feat/tdd-unfrozen-row-fallback` off main 862ae65).
- Shared foundations touched: kit hooks (`tdd-freeze-tests.sh`, `test-hooks.sh`). No other kit pass runs beside this one until merged (the `shell-guard-target-tree` spec touches `test-hooks.sh` too).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/tdd-freeze-tests.sh | Edit | id/bare classification, `freeze_rows valid`, inert id line, deny paragraph |
| .claude/hooks/test-hooks.sh | Edit | `run_row_fallback_cases` (RF*, RFP*), full-runner call, LP42/LP42.2/LP30.5/LP30.7 flips, LP57/LP57.2 needles |
| .claude/hooks/test-workflow-contracts.sh | Edit | RFC1: the three id-line regex copies are byte-equal |
| .claude/hooks/loop-record.py | Edit | `comment_row_lines` docstring only |
| addons/fastapi/hooks/tdd_py_lib.py | Edit | `UNFROZEN_LINE_RE`, `listing_kind`, `record_valid` |
| addons/fastapi/hooks/tdd-freeze-tests-py.py | Edit | the same decision, inert deny paragraph |

Permission widening: none

## Contracts
- An **id line** is a line `l` with `re.fullmatch(UNFROZEN_LINE_RE, l.strip())`. Every other non-blank line whose first field (comment stripped) contains `/` is a **bare line**. Both name the file through the same test: first field, with `/`, a substring of the absolute path.
- Moi, the project list is read first, then the worktree's own list only when the project list names nothing:
  - **A bare line names the file** → today's rule, unchanged. Project list: the valid record has rows for this file → rows mode (rows + listed ids); otherwise → whole-file exemption. Worktree list: rows → rows mode; otherwise → plain freeze (a worktree list never exempts the whole file).
  - **Only id lines name the file** (either list) → the record is valid (rows not required) → rows mode (rows + listed ids); otherwise → plain freeze (pure insertion allowed), with the inert paragraph in the deny.
- AC4/AC5 "with or without a record" is read as "a record with no row for this file". A record holding rows for the file keeps today's rows mode (`tdd-freeze-tests.sh:146-147`, loop-to-pr V10): RF6.4 and RF7.3 pin it.
- Auto: unchanged.
- Record valid = the checks of `freeze_rows` `:164-184` / `_loop_record` `:487-517`, rows not required.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None: no file of the test-first matcher is touched (kit hooks). The bugfix rule still applies: RF1 and RFP1 are written first and observed failing.

### Test-after — `.claude/hooks/test-hooks.sh`, `run_row_fallback_cases`
Fixtures: `lp_freeze_project` (cases U1-U3 of `src/a/x.utils.test.ts`), `lp_freeze`, `lp_unfrozen_repo`, `lp_worktree`. On the Python side, `rv2_pair` on the addon with `tests/services/test_b.py` (B1, B2) built like `lp_py_project`. Expected verdicts are literals, from the spec's ACs.

**Reproduction**
- [ ] RF1 moi, no record, list `src/a/x.utils.test.ts  # U2: r`: an Edit changing U2's `expect` is denied, and the deny holds `unfreezes nothing without` (fails today: pass).
- [ ] RFP1 moi, no record, list `tests/services/test_b.py  # B2: r`: an Edit changing B2's assert is denied, and the deny holds `unfreezes nothing without` (fails today: pass).

**Core behaviour (bash)**
- [ ] RF2 no record, same id line: appending a new case U4 after U3, with its own `expect`, passes.
- [ ] RF3 no record, same id line: a Write of the whole file is denied.
- [ ] RF4 record valid for feat/s1, HEAD detached: an Edit of U3 is denied, needle `unfreezes nothing without`.
- [ ] RF4.2 record valid for feat/s1, HEAD on another branch `other`: an Edit of U3 is denied, needle `unfreezes nothing without`.
- [ ] RF4.3 record file holds invalid JSON: an Edit of U3 is denied, needle `unfreezes nothing without`.
- [ ] RF4.4 record with `version: 2`: an Edit of U3 is denied, needle `unfreezes nothing without`.
- [ ] RF5 valid record with no row for this file (rows for `src/b/y.utils.test.ts` only), list `# U2: r`: an Edit of U2 passes (listed id in rows mode).
- AC1 (valid record whose rows back U2) is already pinned by LP33 (U2 edit passes) and LP40.2 (U3 denied). Unchanged.

**Business rules (bash)**
- [ ] RF6 no record, list `src/a/x.utils.test.ts  # reason without ids`: an Edit of U3 passes.
- [ ] RF6.2 valid record with rows for `src/b/y.utils.test.ts` only, list `src/a/x.utils.test.ts  # reason without ids`: an Edit of U3 passes.
- [ ] RF6.3 valid record with rows for y only, list `src/a/x.utils.test.ts reason`: an Edit of U3 passes. (No-record twin: LP43, unchanged.)
- [ ] RF6.4 valid record with row U2 for x, list `src/a/x.utils.test.ts  # reason without ids`: an Edit of U3 is denied, needle `U3` (today's rows mode, pinned unchanged).
- [ ] RF7 no record, list holds both `src/a/x.utils.test.ts  # U2: r` and `src/a/x.utils.test.ts  reason`: an Edit of U3 passes.
- [ ] RF7.2 valid record with rows for y only, both lines, id line first: an Edit of U3 passes.
- [ ] RF7.3 valid record with row U2 for x, both lines: an Edit of U3 is denied, needle `U3` (rows mode, unchanged).
- [ ] RF8 no record, lowercase `src/a/x.utils.test.ts  # u2: r`: an Edit of U2 is denied (id line).
- [ ] RF8.2 no record, `src/a/x.utils.test.ts  # U2!, U3: r`: an Edit of U2 is denied (id line).
- [ ] RF8.3 no record, `src/a/x.utils.test.ts  # U2 r` (no colon, not the id shape): an Edit of U3 passes (a bare line).

**Edge cases (bash)**
- [ ] RF9 worktree pass (`lp_worktree`), the worktree list `src/a/x.utils.test.ts  # U2: r`, the worktree's record removed: an Edit of U3 in the worktree file is denied.
- [ ] RF9.2 same worktree, no record: appending a new case U4 passes.
- [ ] RF10 another file's bare line `src/a/y.utils.test.ts  reason` plus x's id line `# U2: r`, no record: an Edit of x's U3 is denied (only a bare line naming *this* file exempts it).
- [ ] RF11 worktree pass, the worktree list `src/a/x.utils.test.ts  # U2: r`, the worktree's record valid with rows for y only: an Edit of U2 in the worktree file passes (**new behaviour**: id line + valid record = rows mode on the worktree list too).

**Flips of existing cases**
- [ ] LP42 (`run_loop_to_pr_step5_cases`, norow: valid record, rows for y only, list `# U2: r`, Edit U3): pass → **deny**, needle `U3` (rows mode, U3 neither a row nor listed).
- [ ] LP42.2 (norec: no record, list `# U2: r`, Edit U3): pass → **deny**, needle `unfreezes nothing without`.
- [ ] LP30.5 (base rewritten, record invalid, list `# U2: …`, Edit U3): pass → **deny**, needle `unfreezes nothing without`. Its comment line becomes "The base rewritten: the record is invalid, the id line unfreezes nothing."
- [ ] LP30.7 (Python twin of LP30.5, `pybase`, Edit B1): pass → **deny**, needle `unfreezes nothing without`.
- [ ] LP57 (worktree list `# U2: r`, valid record, rows for y only, Edit U3): verdict **deny unchanged**. The absent needle `rows mode` becomes the present needle `U3`, because the file now enters rows mode. Its comment becomes "…is rows-mode entry with its listed ids only, never a whole-file exemption".
- [ ] LP57.2 (Python twin, Edit B1): verdict **deny unchanged**. The absent needle `rows mode` becomes the present needle `B1`.
- Unchanged verdicts that now hold through `valid`, not the fallback: AM39, AM47.3, AM47-py moi-listed (listed id, valid record, empty rows → pass).

**Python twin** (`tdd-freeze-tests-py.py`; AC1 already pinned by LP41 pass / LP41.3 deny)
- [ ] RFP2 no record, `# B2: r`: appending a new `def test_b3_…` with its own assert after B2 passes.
- [ ] RFP3 record valid for feat/s1, HEAD detached: an Edit of B1's assert is denied, needle `unfreezes nothing without`.
- [ ] RFP3.2 HEAD on another branch: an Edit of B1's assert is denied, needle `unfreezes nothing without`.
- [ ] RFP3.3 the record holds invalid JSON: an Edit of B1's assert is denied, needle `unfreezes nothing without`.
- [ ] RFP4 no record, `tests/services/test_b.py  # reason without ids`: an Edit of B1's assert passes.
- [ ] RFP4.2 valid record with rows for `tests/services/test_c.py` only, `tests/services/test_b.py reason`: an Edit of B1's assert passes.
- [ ] RFP4.3 valid record with rows for test_c.py only, `tests/services/test_b.py  # reason without ids`: an Edit of B1's assert passes.
- [ ] RFP4.4 valid record with row B2 for test_b.py, `tests/services/test_b.py reason`: an Edit of B1's assert is denied, needle `B1` (today's rows mode, unchanged).
- [ ] RFP5 no record, both `# B2: r` and a bare line for test_b.py: an Edit of B1's assert passes.
- [ ] RFP5.2 valid record with rows for test_c.py only, both lines: an Edit of B1's assert passes.
- [ ] RFP8 no record, `.tdd-unfrozen` holds the id line plus one non-UTF-8 byte line: an Edit of B1's assert is denied (fail closed).
- [ ] RFP6 valid record with no row for test_b.py, `# B2: r`: an Edit of B2's assert passes, and RFP6.2 an Edit of B1's assert is denied, needle `B1`.
- [ ] RFP7 worktree list `# B2: r`, the worktree's record removed: an Edit of B1's assert is denied.

### Test-after — `.claude/hooks/test-workflow-contracts.sh`
- [ ] RFC1 the id-line pattern string is byte-identical in `loop-record.py` (`UNFROZEN_LINE_RE`), `tdd-freeze-tests.sh` (`UNFROZEN_LINE_RE=`) and `tdd_py_lib.py` (`UNFROZEN_LINE_RE`), and `tdd-freeze-tests.sh` holds no second literal of it.

## Vigilance (carried from research)
- Bash and Python both classify id lines with `fullmatch` on the stripped line, lowercase and `!` included (RF8, RF8.2). A near-miss is a bare line (RF8.3).
- `protect-files.sh:406` stays different (no `!`, non-empty reason): OUT. No test assumes it agrees with the three readers.
- An inert id line gives the **plain** freeze (pure insertion allowed: RF2, RF9.2, RFP2), not rows mode.
- A bare line wins over an id line whatever the order (RF7, RF7.2, RFP5), but only a bare line naming this file (RF10).
- The path test is the one `unfrozen_names` / `_names_path` already use. The classification must not introduce a second path test.
- No `exit 0` is reachable from an id-only project listing in moi on any record-invalid cause. The new Python snippet fails closed (error → `ids`). `json.load` `:213` / `open(path)` `:218` keep exiting non-zero → deny.
- The Python lib keeps its own regex copy, pinned by RFC1. No import from `loop-record.py`.
- The inert deny names the remedy (a bare line, which asks), never `loop-record.py` or a command to type.
- Auto branch unchanged: AM* and PF3 keep their verdicts. Worktree branch: LP33.2 and LP33.3 keep their verdicts, and LP57/LP57.2 keep their deny with a new needle.
- A bare line with record rows for the file stays in rows mode (RF6.4, RF7.3, RFP4.4). The change never widens anything a bare line does today.
- Python: `listing_kind` and `record_valid` never raise. An uncaught exception becomes an `ask` through `_crash_envelope`, not a deny, and RFP8 expects a deny.
- Main tree editing a worktree file: a project-list id line puts the file into rows mode, but the listed ids are read from the worktree list, so the id named on the project line is not honoured. The verdict leans toward deny, never toward an exemption. This is the current design, not pinned by a case.
- `tdd-require-red*.sh/py` path-only readers: OUT, written to follow-ups at review.
- Bash `unfrozen_kind` returns `none` for an absent list, like `unfrozen_names`' `[[ -f ]]` guard. Only a read or snippet error on an existing list counts as `ids` (LP56 pins it).
- Python: a lib crash becomes an `ask` through `_crash_envelope`, not a pass. The moi branch therefore calls `listing_kind` (which never raises) instead of `is_unfrozen`/`rows_entry`, so RFP8 really denies.
- In rows mode the listed ids come from ROWS_LIST (`freeze_rows` argv, `unfrozen_ids` → `_rows_listing`), as today, whichever list named the file.
- `comment_row_lines` stays mandatory: a live id line comes back to life under the next valid record.

## Acceptance criteria (carried from the entry artifact)
- [ ] moi, valid record whose rows back `x.test.ts  # U3: r`: editing case U3 passes, editing another
      case of the file is denied (unchanged).
- [ ] moi, the same line, record absent: any change to an existing case of `x.test.ts` is denied as
      frozen; a pure new case outside existing bodies still passes.
- [ ] moi, the same line, record present but HEAD detached / on another branch / record invalid
      JSON: same as absent — frozen, not exempt.
- [ ] moi, `x.test.ts  # reason without ids` or `x.test.ts reason`: whole-file exemption with or
      without a record (unchanged).
- [ ] moi, both an id line and a bare line naming the file: whole-file exemption (unchanged).
- [ ] The same five cases hold for a Python test file through `tdd-freeze-tests-py.py`.
- [ ] A worktree's own `.tdd-unfrozen` (ROWS_LIST) id line with no valid record: frozen.
- [ ] Every existing freeze case keeps its verdict except the ones that pinned the fallback (listed
      in the plan, each flip named).
- [ ] Every kit gate is green: test-hooks, workflow contracts, kit-lint, the rules floor, the Python
      addon suite.

## Plan critic
- pass 1: completeness 80, quality 68. Rewrite on C1 (LP30.7 flip), Q1 (one `valid` rule on both lists), Q2 (bare line keeps today's rows mode). Minors C2-C4 and Q3-Q6 folded in.
- pass 2: completeness 93, quality 80. C1, Q1, Q2 fixed. Q7 (ship.md rewrite on a false premise) → 5bis narrowed, ship.md dropped. Minors Q8-Q11 folded into Vigilance.
- pass 3: Q7 fixed. Minors Q12 and Q13 → Vigilance.
- completeness: 96
- quality: 92
- surviving blockers: none

## Gate
- 2026-12-03 go (user, Plan gate), frozen cases to amend: none, permission widening: none
- Contract: as written. AC4/AC5 "with or without a record" read as "a record with no row for this file"; a record with rows for the file keeps today's rows mode.
- Q1 valid record, no row for the file → rows mode with listed ids (RF5, RF11, RFP6, LP42 flip)
- Q2 one id-line shape → three byte-equal copies pinned by RFC1, no import from loop-record.py
- Q3 tdd-require-red* path-only readers → OUT, follow-up
- Q4 flipped cases → rewritten in test-hooks.sh, each named (LP42, LP42.2, LP30.5, LP30.7; needles LP57, LP57.2)
