# Plan: install-glob-path   (entry: docs/specs/install-glob-path.md · research: docs/work/install-glob-path/research.md · design: n/a)
Token profile: economy
Base: 3c8d875

## Pour toi (lecture 3 min)
Taille : petite · Migration destructive : aucune migration

### Objectif
Quand le kit est cloné dans un dossier dont le nom contient `[`, `*` ou `?`, l'installeur copie aujourd'hui dans le projet des fichiers qu'il devrait exclure (fichiers runtime du kit, son project.json, ses overlays). On échappe ces caractères pour que les exclusions tiennent partout.

### Ce que ça touche
~~~
LoopKit/
├── install.sh                       (~) copy_tree : motifs -path construits depuis un $src échappé
└── .claude/hooks/test-install.sh    (~) nouveau cas IN99 : install depuis un chemin à [ * ?
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table.

### Pourquoi chaque ajout
- Un helper d'échappement dans install.sh : le critère « les exclusions tiennent quel que soit le chemin ».

### Comment tu testes
1. `.claude/hooks/test-install.sh` → IN99 rouge sur l'install.sh actuel, vert après le correctif ; IN98 et le reste verts.

## Skips
- DB, Backend, Front, Wiring : SKIP — kit installer only.
- INTERFACE : SKIP — no user surface.

## Write chain (sequential)
1. Reproduction: add IN99 to test-install.sh, run the suite on current install.sh → IN99 must fail (a leak reported). Record the failing output.
2. Fix install.sh `copy_tree`:
   - new helper above it, `glob_escape <string>`: prints the string with `\` escaped first, then `[`, `*`, `?` (bash parameter expansion, no subprocess).
   - `copy_tree() { local src_dir="$1" dst="$2" src rel; src="$(glob_escape "$src_dir")"` — `$src` is now the **pattern** prefix (so IN98's source-text check of `-path "$src/INSTALL_PROFILE"` holds unchanged); `find "$src_dir"` and `rel="${f#"$src_dir"/}"` use the raw directory.
   - every `-path "$src/…"` stays textually the same; `.token-*` keeps its trailing glob.
3. Run test-install.sh → IN99 green, IN98 green. Then kit-lint (shellcheck).
4. Gates at ship: kit-lint, kit-suites (full set).

## Parallel lots (inside this track, same tree)
none — fully sequential.

## Track isolation
- Worktree: none, single track (main tree, branch feat/install-glob-path from 3c8d875).
- Shared foundations touched: none.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| install.sh | Edit | `glob_escape` helper + copy_tree uses `src_dir` (raw) and `src` (escaped pattern) |
| .claude/hooks/test-install.sh | Edit | new case IN99, appended after IN98, before the final `echo` |

Permission widening: none

## Contracts
`glob_escape <s>` → stdout: `s` with each `\`, `[`, `*`, `?` preceded by `\`.

## Test plan (gate — validated by the user before EXECUTE)

### Test-first
None: no `utils`/`mapper`/`repository`/`services` layer; the kit shell suite follows its own cycle.

### Test-after — kit shell suite `.claude/hooks/test-install.sh` (new case, no existing case rewritten)
#### IN99 — "IN99 an install from a kit copy under a path holding [, * and ? carries no runtime file, project.json or kit overlay into the target."
**Reproduction** (this plan fixes a defect: the case must fail on current install.sh)
- Kit copy: tar of `$ROOT` (IN98's `--exclude=./.git --exclude=./.claude/worktrees` shape) into `$SCRATCH/in99-[k]it*?`, target `$SCRATCH/in99`.
- Plant a fresh marker in every RUNTIME_PATHS entry (same reading and same file/dir rule as IN98), in the copy's `.claude/project.json` as an extra top-level key (`"in99_marker": "<marker>"`, file still valid JSON, written with jq + tmp + mv as the suite already does at test-install.sh:214-215), and in the copy's `.claude/overlays/commands/loop/ship.md` (appended line).
- `"$IN99_KIT/install.sh" "$IN99" --no-ci` succeeds (fail "IN99: install from a kit copy under a metachar path failed").
- No marker under any RUNTIME_PATHS entry of the target, none in any `$IN99/.claude/project.json*` (the migrated file exists before copy_tree, so a leaked kit copy lands as `project.json.new`: plan-critic F1), none under `$IN99/.claude/overlays/`; the failure names each leaked path. The red run at step 1 must name `project.json.new` among the leaks.
- `.claude/INSTALL_PROFILE` is rewritten by install.sh after copy_tree, so its leak is invisible here (as in IN98); IN98's source-text check covers it (plan-critic F3).
- The target holds `.claude/hooks/kit-doctor.py` (the kit was shipped at all).
- Defect that makes it fail: today `-path "$src/project.json"` with `src` holding `[k]` matches nothing, so project.json, the overlays and every anchored runtime file are copied.
#### IN98 — unchanged, must stay green (its source-text check reads `-path "$src/…"`).

## Vigilance (carried from research)
- IN98 stays byte-identical and green.
- `.token-*` keeps its glob; only the `$src` prefix is escaped.
- `glob_escape` escapes `\` before the other three.
- IN99 checks project.json and overlays, not only RUNTIME_PATHS.
- If install.sh breaks elsewhere under a metachar path, report it; the fix stays inside copy_tree.

## Acceptance criteria (carried from the entry artifact)
- [ ] An install from a kit copy placed under a directory whose name holds `[`, `*` and `?`, and holding every RUNTIME_PATHS entry plus `.claude/project.json` and `.claude/overlays/`, carries none of the anchored-path exclusions into the target (same set as IN98 checks for a plain path).
- [ ] That case fails on the current install.sh (observed red before the fix).
- [ ] An install from a plain path behaves as before (IN98 and the rest of test-install.sh green).
- [ ] `kit-suites.sh` and `kit-lint.sh` green.

## Plan critic
- pass 1: completeness 78, quality 88 (F1 Major demonstrated: project.json.new shadow; F2/F3 Minor) → rewrite
- pass 2: completeness 92, quality 92; F1 fixed, F2/F3 applied
- surviving blockers: none

## Gate
- 2026-12-14 go
- Contract: as written
- Q1 case directory name → `in99-[k]it*?`, no space (a space is a separate risk, OUT)
