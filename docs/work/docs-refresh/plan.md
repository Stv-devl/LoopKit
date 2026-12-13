# Plan: docs refresh   (entry: docs/specs/docs-refresh.md · research: docs/work/docs-refresh/research.md · design: n/a)
Token profile: economy
Base: 1b373a6

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Remettre la doc d'accord avec le kit : les 44 constats de l'audit (7 sérieux, 37 mineurs) sont corrigés,
et `install.sh` livre en plus `measuring-the-loop.md` aux projets installés. Un second audit vérifie les corrections.

### Ce que ça touche
~~~
LoopKit/
├── README.md                         (~) Next.js livré, pas de deploy.yml avec --nextjs, plancher 518, profils, déclencheur du deploy
├── CLAUDE.md                         (~) bloc workflow : entrée bug ajoutée, quatre entrées, 140 lignes tenues
├── install.sh                        (~) copie measuring-the-loop.md ; messages jq → FASTAPI-ADDON.md § 8 ; commentaire RETIRED_ALLOWS
├── templates/lefthook.yml            (~) commentaire : un sous-ensemble des gates
├── addons/
│   ├── fastapi/README.md             (~) câblage à chaque install, pas de .new
│   └── supabase/README.md            (~) chemin supabase/functions/README.md
├── docs/
│   ├── RATIONALE.md                  (~) relais Codex, autorisations, 14 agents, 31 commandes, 16 hooks, mise en page
│   ├── Claude_Workflows.md           (~) suites du kit + jeu complet en fond, overlays FastAPI, 4 seuils, Codex, /kit:init…
│   ├── ADAPTATION.md                 (~) six hooks FastAPI, overlays, rubriques mortes, liste RETIRED_ALLOWS
│   ├── measuring-the-loop.md         (~) mention de kit-health
│   └── refonte-loopkit.md            (~) bandeau « Historique »
└── .claude/
    ├── rules/05-testing.md           (~) le matcher agit partout, plus « sous src/ ou shared/ »
    ├── commands/loop/ship.md         (~) chemin NEXTJS-ADDON.md
    ├── commands/kit/doctor.md        (~) les trois docs livrées
    ├── commands/kit/init.md          (~) sections 1–14
    ├── guides/                       (~) 10-worktrees (merge → renvoi à ship), orchestrate, ship, 11-token-budget,
    │                                     00-project, 01-stack, 02-architecture, 03-conventions, 04-state, review/correctness
    └── hooks/test-install.sh         (~) IN95-IN97 : doc livrée, message jq, liste des docs livrées unique
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- La copie de `measuring-the-loop.md` dans `install.sh` : ton choix à la spec (« livrer measuring-the-loop.md »), critère « une install neuve contient docs/measuring-the-loop.md ».
- Les trois cas IN95-IN97 : les critères « install neuve », « message jq » et « une seule liste de docs livrées ».

### Comment tu testes
1. Lis la ligne du registre `docs/audits/docs.md` d'un constat → le texte faux n'est plus dans le fichier, et le second audit (run D2) a écrit son verdict à côté.
2. Installe le kit dans un dossier vide → `docs/measuring-the-loop.md` y est.
3. Lance `/kit:doctor` → aucune divergence, plancher des règles ≤ 520.

## Skips
- INTERFACE : SKIP — no user surface.
- DB, backend, front, wiring : SKIP — docs and kit text only.
- Test-first layers : SKIP — no `utils`/`mapper`/`repository`/`services` file; the kit suites are test-after.

## Write chain (sequential)
1. Kit code (prompts the user, one click each): `install.sh` — `copy_file` for `docs/measuring-the-loop.md` next to `:863-873`; messages `:561`, `:565` → `(.claude/skills/patterns/FASTAPI-ADDON.md, § 8)`; comment `:435-438` (D-46); `addons/fastapi/README.md:42`, `addons/supabase/README.md:128` (D-45).
2. Test-after: `.claude/hooks/test-install.sh` IN95-IN97 (below), plus the `.claude/commands/kit/doctor.md:157` edit (D-43) in the same step — IN97(c) reads it; then run test-install.
3. Prompts and rules: `.claude/rules/05-testing.md` (D-26, same line count), `CLAUDE.md` (D-39, 140 lines), `.claude/commands/loop/ship.md:113` (D-41), `.claude/commands/kit/init.md:10` (D-44), `templates/lefthook.yml:1` (D-40).
4. Guides (D-06, D-16, D-19..D-25, D-27): 10-worktrees steps 1 and 3-5 defer to `ship.md` §1 and 4bis; orchestrate `:70`, `:105`, `:108`; ship `:33-34` + two reasons; 11-token-budget `:34-41`; 00-project; 01-stack `:19`; 02-architecture `:8`; 03-conventions `:13`; 04-state; review/correctness `:92-94`, `:100-101`.
5. Docs by file: RATIONALE (D-01, D-02, D-10..D-15), Claude_Workflows (D-05, D-31..D-39, and `:322` "dépôt LoopKit"), README (D-03, D-28), ADAPTATION (D-04, D-29, D-30), measuring-the-loop (D-17), refonte banner (D-18).
6. Run only the touched suites: test-install, test-workflow-contracts, test-rules-floor, test-kit-doctor, then `kit-doctor.py` and `kit-lint.sh`. The full set runs once, at ship.
7. Major grep pass: for each of D-01..D-07, `grep -F` the register's quoted wrong text in its file — none is found (output recorded in the handoff).
8. Re-audit (the review stage of this pass, before `/loop:review`): `/audit:part docs` on the fix diff — lane A `verifier` on D-01..D-46 (fixed / partial / refuted, each with evidence) plus one `reviewer` sweep of the changed lines only. The main thread appends **that audit's** verdicts to `docs/audits/docs.md` as run D2 (append, never delete); the writer never marks its own entries. A surviving Major there goes back to EXECUTE as a fix before `/loop:review`.

## Parallel lots (inside this track, same tree)
| Lot | Files owned | Depends on |
| --- | --- | --- |
| none — fully sequential (one writer, many small edits; a fan-out would cost more context than it saves) | | |

## Track isolation
- Worktree: none, single track.
- Shared foundations touched: install.sh (shared by every install) — no other pass in flight.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| README.md | Edit | D-03, D-28 |
| CLAUDE.md | Edit | D-39 |
| install.sh | Edit | D-07, D-42 copy, D-46 |
| templates/lefthook.yml | Edit | D-40 |
| addons/fastapi/README.md | Edit | D-45 |
| addons/supabase/README.md | Edit | D-45 |
| docs/RATIONALE.md | Edit | D-01, D-02, D-10..D-15 |
| docs/Claude_Workflows.md | Edit | D-05, D-31..D-39, D-42 |
| docs/ADAPTATION.md | Edit | D-04, D-29, D-30 |
| docs/measuring-the-loop.md | Edit | D-17 |
| docs/refonte-loopkit.md | Edit | D-18 |
| .claude/rules/05-testing.md | Edit | D-26 |
| .claude/commands/loop/ship.md | Edit | D-41 |
| .claude/commands/kit/doctor.md | Edit | D-43 |
| .claude/commands/kit/init.md | Edit | D-44 |
| .claude/guides/10-worktrees.md | Edit | D-06, D-19 |
| .claude/guides/orchestrate.md | Edit | D-16, D-20 |
| .claude/guides/ship.md | Edit | D-21 |
| .claude/guides/11-token-budget.md | Edit | D-22 |
| .claude/guides/00-project.md | Edit | D-23 |
| .claude/guides/01-stack.md | Edit | D-27 |
| .claude/guides/02-architecture.md | Edit | D-25 |
| .claude/guides/03-conventions.md | Edit | D-24 |
| .claude/guides/04-state.md | Edit | D-25 |
| .claude/guides/review/correctness.md | Edit | D-24, D-25 |
| .claude/hooks/test-install.sh | Edit | IN95-IN97 |

Permission widening: none

## Contracts
- `install.sh`: `copy_file "$KIT_DIR/docs/measuring-the-loop.md" "$TARGET/docs/measuring-the-loop.md"` — absent → copied, present → `.new` (copy_file, `install.sh:113-127`), like the other shipped docs.
- Shipped `docs/` set after the pass = `docs/Claude_Workflows.md`, `docs/ADAPTATION.md`, `docs/measuring-the-loop.md` (+ `docs/research-cache/settled.md`, read by the `settled-ledger` check, not by `scanned_docs`). `KIT_DOCS`' `docs/` entries already equal the first three (`kit-doctor.py:1009-1010`, unchanged); `kit/doctor.md:157` says those three.
- The two `wire_fastapi` messages name `.claude/skills/patterns/FASTAPI-ADDON.md, § 8`.
- CLAUDE.md stays 140 lines; core total stays ≤ 520; 05-testing.md stays ≤ 70.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None: this pass has no `utils` / `mapper` / `repository` / `services` file.

### Test-after — `.claude/hooks/test-install.sh` (appended after IN94)
- IN95 a fresh core install holds `docs/measuring-the-loop.md`, byte-equal to the kit's copy; a re-install over an edited copy leaves it and writes `docs/measuring-the-loop.md.new` (copy_file behaviour, same as ADAPTATION.md).
- IN96 the two `wire_fastapi` messages — the line holding `jq absent` and the line holding `échec du câblage jq`, each matched on its own — both name `.claude/skills/patterns/FASTAPI-ADDON.md` and `§ 8`, and neither still holds `README, § 6`; in a `--fastapi` install that file exists and holds a heading `### 8. The hooks`. Expected values: literals from the register (D-07) and `addons/fastapi/README.md:166`. (Anchored per line: `install.sh:1112` already names FASTAPI-ADDON.md, so a file-wide grep would pass on today's code.)
- IN97 the shipped docs set is one list, three members: (a) every entry of the `KIT_DOCS` tuple in `kit-doctor.py` (read across its lines, root files CLAUDE.md and AGENTS.md included) is the target of a `copy_file "$KIT_DIR/<entry>"` in `install.sh`; (b) every `copy_file "$KIT_DIR/docs/<x>.md"` outside `research-cache/` is a `KIT_DOCS` entry; (c) the `/kit:doctor` sentence in `.claude/commands/kit/doctor.md` that names the scanned shipped docs names each `docs/` entry of `KIT_DOCS` (`docs/Claude_Workflows.md`, `docs/ADAPTATION.md`, `docs/measuring-the-loop.md`) and no `docs/` file install.sh does not copy. Defect it catches: shipping a doc without scanning it, scanning one never shipped, or the prose drifting (today's D-42/D-43).

### Contract pins — `.claude/hooks/test-workflow-contracts.sh`
No new case. Every pinned sentence listed in research's Blast radius stays as is; a fix that would touch one rewords around it.

## Vigilance (carried from research)
- No pinned sentence of README.md, RATIONALE.md, Claude_Workflows.md, ADAPTATION.md, CLAUDE.md, guides/ship.md, review/correctness.md, loop/ship.md, addons/fastapi/README.md is dropped or rewritten; the pinned negatives (`contract, stops.`, `merge their .new copies`, `Uncertain`, `une ligne par commit`, `one line per commit`, `je lance`, `13 subagents`) do not appear.
- CLAUDE.md is exactly 140 lines after D-39; 05-testing.md ≤ 70; core ≤ 520 (test-rules-floor).
- No new sentence in `.claude/` is shaped like a `**Project slot \`x\`**` line (PK16).
- Every count written (agents 14, commands 31, wired hooks 16, thresholds 4, FastAPI hooks 6) is re-counted on the tree at write time.
- Each fix is the register's fix; no surrounding restyle (spec OUT).
- `measuring-the-loop.md`'s `.claude/` paths must exist in a target (check_shipped_paths now scans it there).
- The 10-worktrees rewrite defers to `ship.md` 4bis (PR with a remote, local otherwise) and never says `ExitWorktree remove`.
- D-39 shape (decided here): CLAUDE.md:91 `**One loop, three entries.**` → `**One loop, four entries.**`; the block's `simple entry : /loop:spec` line becomes `simple entry : /loop:spec          bug entry: /loop:debug` — one line, so the file stays 140; the phase chains (complex entry, loop) are untouched, so the three twins still agree.
- D-26: rewording the matcher to "anywhere in the tree" makes 05-testing.md:62 "The freeze and floor cover the same surface" false (the floor stays src/ and shared/): reword that sentence in the same edit, within 70 lines.
- D-42 `kit-measure.py:6`, `guides/11-token-budget.md:25`, `ADAPTATION.md:638`: they cite `docs/measuring-the-loop.md`, which this pass ships — no edit needed; recorded as settled by the copy. Only the `docs/RATIONALE.md` citations (guides/orchestrate.md:108 → dropped with D-16, Claude_Workflows.md:322 → "dépôt LoopKit") change.

## Acceptance criteria (carried from the entry artifact)
- [ ] Each of the 7 Majors D-01..D-07: the quoted wrong text no longer exists, and the replacement matches the evidence cited in the register (checked by grep and by the re-audit).
- [ ] Each Minor D-10..D-46 is fixed as its register line says, or recorded `refuted`/`partial` with a reason in the register.
- [ ] A fresh `install.sh` into a scratch target contains `docs/measuring-the-loop.md`; `kit-doctor` and `/kit:doctor`'s shipped-docs set agree with what `install.sh` copies (D-43).
- [ ] `install.sh` with jq missing (or the jq wiring failing) prints a path that exists in an installed FastAPI project and names its § 8.
- [ ] `docs/refonte-loopkit.md` opens with the history banner.
- [ ] The rules floor still passes (`test-rules-floor.sh`, ≤ 520 lines) and `kit-doctor` reports no divergence.
- [ ] The touched kit suites pass (test-install, test-workflow-contracts, test-kit-doctor, test-rules-floor at least) and `kit-lint.sh` is green.
- [ ] The re-run `/audit:part docs` reports no surviving Major on the fixed entries; its diff is written to the register (run D2).

## Plan critic
- completeness: 93
- quality: 89
- surviving blockers: none
- pass 1: F1, F2 Major → rewrite (steps 7-8, IN97 three members); F3-F7 vigilance → Vigilance; pass 2: F8 Minor fixed inline (doctor.md edit moved into step 2).

## Gate
- 2026-12-13 go
- Contract: as written
- Q1 D-39 → "four entries"; `simple entry : /loop:spec          bug entry: /loop:debug` on one line, CLAUDE.md stays 140
- Q2 D-42 → `copy_file` like the other shipped docs (absent → copy, present → .new); IN95
- Q3 D-26 → matcher "anywhere in the tree", and "freeze and floor cover the same surface" reworded in the same edit, ≤ 70 lines
- Frozen cases to amend: none · Permission widening: none
- 2026-12-13 review round 1: R1 (install.sh copy_tree seeds kit runtime files into targets, Major, pre-existing, out of the contract) → user: separate pass; recorded first in follow-ups.md as PRIORITY. R2-R8 Minors → follow-ups.
