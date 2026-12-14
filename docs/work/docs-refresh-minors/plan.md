# Plan: docs-refresh-minors   (entry: docs/specs/docs-refresh-minors.md · research: docs/work/docs-refresh-minors/research.md · design: n/a)
Token profile: economy
Base: 47579a0

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Fermer les 7 suites mineures de l'audit docs : cinq phrases de la doc du kit qui disent quelque chose de faux ou d'incomplet, et deux tests de l'installeur qui vérifient moins que ce que leur titre promet.

### Ce que ça touche
~~~
LoopKit/
├── .claude/rules/05-testing.md                  (~) « plus large » dit enfin plus large que quoi
├── addons/nextjs/skills/templates/tooling-config.md (~) ne prétend plus que plancher = gel
├── docs/Claude_Workflows.md                     (~) « identique pour les quatre entrées »
├── .claude/skills/templates/tooling-config.md   (~) la citation de 02-architecture relie à shared/
├── .claude/guides/05-testing.md                 (~) idem
├── .claude/skills/templates/ci.md               (~) six gates = la liste de la règle
├── .claude/guides/00-project.md                 (~) plus de « ci.md compte autrement »
├── docs/ADAPTATION.md                           (~) relu, aligné si besoin
├── docs/RATIONALE.md                            (~) ajoute le seuil 70 %
└── .claude/hooks/test-install.sh                (~) IN96 lance vraiment l'install sans jq ; IN97 vérifie le mot de compte
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- Rien de nouveau : que des corrections de texte et deux tests renforcés.

### Comment tu testes
1. `.claude/hooks/test-install.sh` → vert ; IN96 et IN97 rougissent chacun sur un défaut planté dans une copie du kit.
2. `/kit:doctor` → `rules-budget` propre.

## Skips
- DB, Backend, Front, Wiring : SKIP — kit docs and a kit shell suite only.
- INTERFACE : SKIP — no user surface.

## Write chain (sequential)
1. Wording batch (items 1-5), in one pass, files below.
2. IN96 rewrite → run test-install.sh (green on the real kit) → planted defects in scratch kit copies (no-jq echo without `§ 8`; echo removed, text left in a comment) → each copy red on IN96.
3. IN97 rewrite → green on the real kit → planted defects in scratch kit copies (doctor.md `four`; install.sh shipping `GUIDE.md`) → each copy red on IN97.
4. Gates: `.claude/scripts/kit-lint.sh`, `.claude/scripts/kit-suites.sh` (full set at ship), `/kit:doctor` rules-budget.

## Parallel lots (inside this track, same tree)
none — fully sequential (tiny).

## Track isolation
- Worktree: none, single track (main tree, branch feat/docs-refresh-minors from 47579a0).
- Shared foundations touched: none (kit docs + one kit suite).

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/rules/05-testing.md | Edit | line 62: "The freeze matches wider than the floor: keep test-first layers where the floor measures." (same line count) |
| addons/nextjs/skills/templates/tooling-config.md | Edit | 194-195: the floor is narrower than the freeze; keep layers inside it |
| docs/Claude_Workflows.md | Edit | line 20: "BOUCLE (identique pour les quatre entrées)" |
| .claude/skills/templates/tooling-config.md | Edit | 286-290: say "moving it down" lands it in `shared/` for code both runtimes share (02-architecture "Project Structure": cross-runtime schemas in `shared/schemas`), no invented quote |
| .claude/guides/05-testing.md | Edit | 46-48: same link, cite the Project Structure line, not "last line of the import rules" alone |
| .claude/skills/templates/ci.md | Edit | 28-45: the rule's six gates (tests, coverage, typecheck, lint, build, dependency audit); coverage a gate, dev server a local command outside the count |
| .claude/guides/00-project.md | Edit | 12-14: drop "ci.md counts six CI roles instead" |
| docs/ADAPTATION.md | Edit | 230/253: "six rôles de gate" → "six gates", same name as ci.md and the guide (plan-critic F2) |
| docs/RATIONALE.md | Edit | 143-145: add "GREEN layers handed to `implementer` at 70%" |
| .claude/hooks/test-install.sh | Edit | IN96, IN97 rewritten (below) |

Permission widening: none

## Contracts
n/a

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None: no `utils`/`mapper`/`repository`/`services` layer. The kit shell suites follow their own cycle (05-testing.md, "Foreign toolchains").

### Test-after — kit shell suite `.claude/hooks/test-install.sh` (existing cases rewritten, declared at the gate)
#### IN96 — new title: "IN96 the wire_fastapi body run without jq, then with add_py_hooks failing, prints both fallbacks naming FASTAPI-ADDON.md and § 8."
- A full `install.sh` run without jq cannot reach the message: `set -euo pipefail` (install.sh:34) and the unguarded `jq` in `install_settings` (install.sh:458, 473, called at :862) abort first (plan-critic F3). install.sh is OUT of scope, so the case runs **the real `wire_fastapi` body in isolation**:
  extract it with `awk '/^wire_fastapi\(\) \{/,/^\}/' "$ROOT/install.sh"` (fail "IN96: wire_fastapi not found in install.sh" if empty), and run it in a `bash` child with `KIT_DIR="$ROOT"`, `INSTALLED=()`, on a scratch copy of `$PY_TARGET` (`cp -R`).
- Branch "jq absent": child `PATH` = `$SCRATCH/in96-bin`, IN22's tool list **plus python3, minus jq**. Assert the output holds one line with `jq absent`, `.claude/skills/patterns/FASTAPI-ADDON.md` and `§ 8`, and none with `README, § 6`.
- Branch "jq failed": normal PATH, and `add_py_hooks() { return 1; }` defined before the extracted body. Same three content checks on the `échec du câblage jq` line. This replaces open question 2's source grep: both branches are executed, so a comment line can never satisfy them.
- Keep the `### 8. The hooks` heading check on `$PY_TARGET`.
- Defect that must turn it red: the no-jq echo loses `§ 8`; or the message survives only in a `#` comment (the echo removed).
#### IN97 — new title: "IN97 the shipped docs are one list: install.sh docs destinations, kit-doctor.py KIT_DOCS, the /kit:doctor sentence and its count word."
- `in97_copied` keyed on the **destination** (`copy_file … "$TARGET/<path>"`), any source variable (open question 3).
- Part (b), destination reading (plan-critic F1, asked at the gate): every shipped destination ending `.md` outside `.claude/` and outside `docs/research-cache/` must be in KIT_DOCS (today: CLAUDE.md, AGENTS.md and the three `docs/` files, so it holds on current code). It replaces the `docs/*`-only filter of the second loop.
- New check: the number word before "scanned `docs/` files" in the doctor.md sentence (one..nine → 1..9) equals the count of `docs/` entries in KIT_DOCS; a missing or unknown word fails.
- Existing cross-checks kept.
- Defects that must turn it red: doctor.md says `four`; install.sh gains `copy_file "$KIT_DIR/GUIDE.md" "$TARGET/GUIDE.md"`, which KIT_DOCS does not list.

### How the red demonstrations run (plan-critic F4)
`test-install.sh` derives `ROOT` from its own location (test-install.sh:4). Each planted defect goes into a tar copy of the kit in the session scratchpad (IN98's `tar --exclude=./.git --exclude=./.claude/worktrees` shape). The copy's own `.claude/hooks/test-install.sh` runs and must fail on the named case. The real install.sh and doctor.md are never touched.

## Vigilance (carried from research)
- No invented quote: 02-architecture.md is cited as written.
- 05-testing.md stays within its `<!-- budget -->`; `/kit:doctor` rules-budget clean.
- IN96 runs the real `wire_fastapi` body extracted from install.sh, never a copy of its text written into the suite; an empty extraction fails the case.
- ADAPTATION.md, ci.md and guides/00-project.md use the same word for the six (F2).
- IN96's title claims the isolated wire_fastapi run, never a full install (F5): a full no-jq install aborts at install.sh:862 today, pre-existing, recorded in follow-ups at review.
- IN96 fails when only a comment carries the text.
- IN97 reads the number word, never hardcodes "three".
- Each rewritten case shown red on a planted defect in a scratch copy, never in the real install.sh/doctor.md.

## Acceptance criteria (carried from the entry artifact)
- [ ] Each of the 5 wording items reads without the gap the follow-up names (re-read by `/loop:review` against the follow-up text).
- [ ] The gate/role count is identical in ADAPTATION.md, ci.md and guides/00-project.md.
- [ ] IN96 fails if install.sh's no-jq path prints a message missing `FASTAPI-ADDON.md` or `§ 8`, and a matching comment line in install.sh alone does not make it pass.
- [ ] IN97 fails if the count word in doctor.md disagrees with the KIT_DOCS count, and if a shipped doc copied by a non-`docs/` `copy_file` form is missing from KIT_DOCS.
- [ ] Each strengthened case is shown red on a planted defect before going green.
- [ ] `kit-suites.sh` and `kit-lint.sh` green; touched rules stay within their line budgets (`/kit:doctor` clean).

## Plan critic
- pass 1: completeness 82, quality 55 (F3 Critical demonstrated, F1 Major interpretation, F2/F4 Minor) → rewrite
- pass 2: completeness 93, quality 88; F1-F4 fixed, F5 Minor vigilance applied
- surviving blockers: none

## Gate
- 2026-12-14 go
- Contract: as written
- Q1 canonical gate list → the rule's six gates (tests, coverage, typecheck, lint, build, dependency audit); dev server outside the count
- Q2 IN96 jq-failed branch → executed (add_py_hooks stubbed to fail), no source grep
- Q3 IN97 part (b) → keyed on destination; every shipped .md outside .claude/ and docs/research-cache/ is in KIT_DOCS
- amended 2026-12-14 IN96: both jq fallback messages name the installed addon README and its § 8 → IN96 the wire_fastapi body run without jq, then with add_py_hooks failing, prints both fallbacks naming FASTAPI-ADDON.md and § 8.
- amended 2026-12-14 IN97: the shipped docs are one list: install.sh copies, kit-doctor.py KIT_DOCS, the /kit:doctor sentence → IN97 the shipped docs are one list: install.sh docs destinations, kit-doctor.py KIT_DOCS, the /kit:doctor sentence and its count word.
