# Research: docs-refresh-minors   (entry: docs/specs/docs-refresh-minors.md)
Token profile: economy

Probes run inline on the main thread (7 bounded items, one grouped read; no explorer needed).

## Pattern to follow
- Wording fixes: the docs audit pass `fbf6d26` (docs-refresh) — same files, same register (English kit docs, French user docs ADAPTATION/Claude_Workflows).
- Running install.sh without a tool: IN22 (`.claude/hooks/test-install.sh:589-599`) builds `$SCRATCH/in22-bin` of symlinks to every tool but `python3` and runs `PATH="$IN22_BIN" "$ROOT/install.sh" …`. IN96 reuses this shape with `python3` in and `jq` out.

## Wiring points
1. `.claude/rules/05-testing.md:62` — "The freeze matches wider: keep layers where the floor measures." (was "The freeze and floor cover the same surface." before fbf6d26). Budget-carrying rule, 68 lines.
   `addons/nextjs/skills/templates/tooling-config.md:194-195` — "plus src/lib: the same surface the freeze covers (05-testing.md)" — the old claim, never updated.
2. `docs/Claude_Workflows.md:20` — "BOUCLE (identique pour les deux)" under a diagram with four entries (lines 8-15: complexe, simple, petite, bug).
3. `.claude/skills/templates/tooling-config.md:286-290` — quotes `02-architecture.md` "If two features share logic, move it down once.", then "so the prescribed destination is the one the floor used to miss": the quote no longer names `shared/` (fbf6d26 replaced the old fabricated quote "move it into shared/"). `.claude/guides/05-testing.md:46-48` — "`shared/` is the destination this very repo prescribes … (`02-architecture.md`, last line of the import rules)": same gap. 02-architecture.md does name `shared/schemas` for cross-runtime schemas ("Project Structure" paragraph).
4. Gate count, three versions:
   - rule `.claude/rules/00-project.md` (gate sentence): tests, coverage, typecheck, lint, build, dependency audit — six gates, no dev server.
   - `.claude/guides/00-project.md:8-14`: the same six, then "`ci.md` counts six CI *roles* instead (dev server in, coverage folded into tests)".
   - `.claude/skills/templates/ci.md:28-45`: "`00-project.md` declares six roles a gate needs" — run-once tests, typecheck, lint, audit, build, dev server; coverage "(not a role)". Contradicts the rule it cites (the rule no longer has a dev server).
   - `docs/ADAPTATION.md:230,253`: "six rôles de gate (`typecheck`, `lint`, `test:run`, `test:coverage`, `audit`, `build`)" — matches the rule.
5. `docs/RATIONALE.md:143-145` — "checkpoint at 90%, no new subagent at 95%, controlled interruption at 97%"; the 70% `.token-delegate` (GREEN to `implementer`) is missing. Rule copy: `.claude/rules/11-token-budget.md` "Automatic thresholds".
6. IN96 `.claude/hooks/test-install.sh:1328-1340` greps `install.sh` source for 'jq absent' and 'échec du câblage jq'. The real messages: `install.sh:570-575` in `wire_fastapi()` (`command -v jq` branch, and `add_py_hooks … || echo` branch).
7. IN97 `test-install.sh:1342-1360`: `in97_copied` sees only `copy_file "$KIT_DIR/…"` lines (install.sh:868-885); `in97_sentence` is the doctor.md paragraph which says "the three scanned `docs/` files" — the word "three" is never checked against KIT_DOCS' docs/ entries (3 today: Claude_Workflows, ADAPTATION, measuring-the-loop; `kit-doctor.py` KIT_DOCS).

## Reusable
- IN22's tool-symlink PATH harness (test-install.sh:591-595).
- `$PY_TARGET` (test-install.sh:60) is an already-installed fastapi target; IN96 tail reuses it for the `### 8. The hooks` heading.

## Blast radius
- `.claude/rules/05-testing.md` is loaded by every session: its `<!-- budget -->` and `test-rules-floor.sh` total must hold (a reword keeps the line count).
- `ci.md` row changes are read by `/kit:doctor` `ci-scripts`? — no: ci-scripts compares rule ↔ ci.yml `run:` lines, not ci.md prose (kit-doctor.py, ci-scripts check). Prose only.
- test-install.sh is kit code: writes ask in `moi` (V8 class), fine.
- `docs/` copies shipped by install.sh (Claude_Workflows, ADAPTATION) are re-copied as `.new` in installed projects on reinstall — no migration.

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- A wording fix must not invent a quote: cite 02-architecture.md as it is written (fbf6d26 already had to undo a fabricated quote).
- 05-testing.md is budgeted: same line count or under budget; `/kit:doctor` rules-budget clean.
- IN96's PATH without jq: install.sh uses jq before `wire_fastapi` (settings merge, install.sh:458-529); without jq those paths must not abort the run before the fastapi message, else the case tests nothing. Check the run actually reached `wire_fastapi`.
- IN96 must still fail when only a comment carries the text (the follow-up's exact complaint).
- IN97's count check must read the number word, not hardcode "three".
- Each strengthened case shown red on a planted defect (scratch kit copy, never the real install.sh/doctor.md).

## Open questions
1. Gate count: is the canonical list the rule's six gates (tests, coverage, typecheck, lint, build, dependency audit), with ci.md re-worded to "six gates" (coverage a gate, dev server a local command, not a gate) and the guides/00-project.md "ci.md counts six roles instead" sentence dropped? (recommended)
2. IN96 'échec du câblage jq' branch: a real run needs jq present but `add_py_hooks` failing. Prove it by a run with a jq wrapper that fails only on the add_py_hooks filter, or keep a source check anchored on non-comment `echo` lines? (recommended: anchored source check — a wrapper keyed on filter text is brittle)
3. IN97 part (b): widen `in97_copied` to every way install.sh ships a `docs/` file (copy_file with any source var, copy_tree loops at install.sh:237,252,353), or only to `copy_file` with any source prefix? (recommended: any `copy_file … "$TARGET/docs/…"` destination, keyed on the destination instead of the source)
