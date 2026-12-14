# Spec: install-glob-path
Token profile: economy
Validation: moi

## Objective
An install from a kit cloned under a path holding `[`, `*` or `?` excludes exactly what an install from a plain path excludes (docs/work/install-runtime-leak/follow-ups.md line 2).

## Scope
- IN : `copy_tree` in `install.sh` (find at install.sh:355-368) builds its anchored `-path "$src/…"` patterns from `$src` with the glob metacharacters `[`, `*`, `?` and `\` escaped, through one small helper; a reproduction case in `.claude/hooks/test-install.sh`.
- OUT : any other install.sh change (the unguarded jq in `install_settings` stays a follow-up); the `case "$dst/$rel"` patterns and `${f#"$src"/}` (already quoted, literal); refusing such paths; the `-name` exclusions (no path in them).

## Data model
none

## Custom backend
NONE — kit installer only.

## Front surface
none

## Acceptance criteria
- [ ] An install from a kit copy placed under a directory whose name holds `[`, `*` and `?`, and holding every RUNTIME_PATHS entry plus `.claude/project.json` and `.claude/overlays/`, carries none of the anchored-path exclusions into the target (same set as IN98 checks for a plain path).
- [ ] That case fails on the current install.sh (observed red before the fix).
- [ ] An install from a plain path behaves as before (IN98 and the rest of test-install.sh green).
- [ ] `kit-suites.sh` and `kit-lint.sh` green.

## Business logic to cover
- The anchored exclusions of `copy_tree` hold whatever characters the kit's own path contains.
