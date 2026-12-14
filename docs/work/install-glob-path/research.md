# Research: install-glob-path   (entry: docs/specs/install-glob-path.md)
Token profile: economy

Probes run inline on the main thread (one function, one analogue case).

## Pattern to follow
- IN98 (`.claude/hooks/test-install.sh:1385-1419`): tar copy of the kit into `$SCRATCH`, every RUNTIME_PATHS entry (read from kit-doctor.py) planted with a marker, install from the copy, assert no marker reached the target. The new case is IN98 run from a path holding `[`, `*`, `?`.

## Wiring points
- `copy_tree()` install.sh:345-369. Anchored patterns: `-path "$src/overlays"` (prune), `! -path "$src/project.json"`, `.tdd-unfrozen`, `.token-*`, `.restart-ready`, `.codex-ready`, `.quota-warning`, `.kit-health.jsonl`, `settings.local.json`, `project.snapshot.json`, `project.proposed.json`, `INSTALL_PROFILE`, `.kit-snapshot`, `.fullset-record.json`, `.fullset-record.lock`, `hooks/probe`.
- `rel="${f#"$src"/}"` (install.sh:348) and the `case "$dst/$rel"` patterns (349-353) are quoted: literal, unaffected.
- Callers: install.sh:861 `copy_tree "$KIT_DIR/.claude" "$TARGET/.claude"`, install.sh:926 `copy_tree "$ADDON/functions" "$TARGET/supabase/functions"`.

## Reusable
- IN98's planting loop and leak check (test-install.sh:1390-1412).

## Blast radius
- IN98 line 1413-1417 greps copy_tree's source text for `-path "\$src/INSTALL_PROFILE"` literally: renaming the pattern variable breaks IN98. Keep `$src` as the **pattern** variable name and hold the raw directory in a new local (e.g. `src_dir`) used by `find` and `rel`.
- `.token-*` is a deliberate glob: escaping `$src` only (not the suffix) keeps it a glob.
- No other kit file calls copy_tree.

## Live DB state
n/a

## External surface
- GNU find `-path`: shell-style pattern, `[`, `*`, `?` special, `\` escapes the next character [man find, GNU findutils]. n/a for network.

## Traps (points of vigilance for the review)
- IN98's source-text check must stay green without editing IN98.
- `.token-*` stays a glob.
- The escape covers `\` itself first (else `\[` in a path double-escapes wrong).
- The new case must be red on current install.sh, and must check project.json and overlays, which IN98's RUNTIME_PATHS loop does not cover.
- The rest of install.sh run from a metachar path must not break elsewhere; if it does, that is reported, not silently widened.

## Open questions
1. Directory name for the case: `in99-[k]it*?` (no space)? A space is a separate risk class, OUT. (recommended: no space)
