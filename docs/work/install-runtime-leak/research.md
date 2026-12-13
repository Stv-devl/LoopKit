# Research: install.sh stops seeding the kit's runtime files   (entry: docs/specs/install-runtime-leak.md)
Token profile: economy

## Pattern to follow
- `install.sh:343-359` `copy_tree`: the `find` filter already excludes some runtime files by name (`.hook-timings.log`, `.loop-record.json/.lock`, `.eslint-queue*`) and by path (`! -path "$src/project.json"`, `-path "$src/overlays"` pruned). The new entries extend that one filter.
- `.claude/hooks/test-install.sh`: `ROOT` (:4) = the real checkout, `SCRATCH=$(mktemp -d)` (:5) + trap (:6), `exec </dev/null` (:10), `fail_in` (:848), last case IN97 (:1337). Install calls are `"$ROOT/install.sh" "$TARGET" [--no-ci …] </dev/null`.
- `install.sh:36` `KIT_DIR` comes from `BASH_SOURCE[0]`, so an install run from a scratch copy of the kit copies from that copy.

## Wiring points
- `copy_tree` callers: `install.sh:852` (`$KIT_DIR/.claude` → `$TARGET/.claude`) and `install.sh:917` (supabase `functions/`, source files only). Inside it, `hooks/`/`scripts/` → `copy_kit` (overwrite + backup), prompts → `prompt_source`, the rest → `copy_file` (absent → copy, present → `.new`, `install.sh:113-121`).
- `RUNTIME_PATHS` (`kit-doctor.py:964-972`) has one reader: `check_shipped_paths` (:1176). No test pins its content.

## Reusable
- The `find` filter itself; the `$SCRATCH` + `fail_in` helpers of test-install.sh. `kit-track.py:29-40` has its own SKIP list (a separate concern: worktree forks), not reused.

## Blast radius
Which `RUNTIME_PATHS` entries `copy_tree` copies today (explorer map, root `.claude/` only):
- Leaked now, present in this checkout: `settings.local.json` (the kit dev's local permission settings; the filter only drops the exact name `settings.json`), `.kit-health.jsonl` (1.5 MB), `.fullset-record.json`, `.fullset-record.lock`.
- Leaked when present: `.tdd-unfrozen`, `.token-warning`, `.token-delegate`, `.token-stop-agents`, `.restart-ready`, `.codex-ready`, `.quota-warning`, `project.snapshot.json`, `project.proposed.json`, `.kit-snapshot`, `hooks/probe` (via copy_kit), `INSTALL_PROFILE`.
- Already excluded: `.tdd-red` and `worktrees` (pruned by name), `kit-backup` (pruned), `.hook-timings.log`, `.loop-record.json`.
- Written by the installer on purpose: `INSTALL_PROFILE` (`install.sh:855,857`, written after copy_tree, so it overwrites any copy) and `kit-backup/<UTC>/` (`install.sh:139-141`).
- No nested file under `.claude/` or `addons/` has any of these names (find, mindepth 2), so neither a root-anchored `-path "$src/<x>"` nor a `-name` match removes a shipped file. Root-anchored is still the narrower choice.
- A clean clone or `git archive` carries none of them (all gitignored or absent, `git ls-files .claude` holds no runtime file): only installs from a working checkout leak.
- Existing `.loop-record.lock` is excluded but missing from `RUNTIME_PATHS` (doc-side gap, not a leak).

## Live DB state
n/a

## External surface
n/a

## Traps (points of vigilance for the review)
- `settings.local.json` is the most sensitive leak (permission settings of the kit's dev machine land in every target): it must be in the filter and in the test.
- Anchor the new exclusions at `$src/` (root of `.claude`): a `-name` would also drop any future nested file of the same name. `-path "$src/.token-*"` is a find glob.
- `INSTALL_PROFILE` and `kit-backup/` are written by the installer: the test must accept them with the installer's content, never the planted one.
- The test must install from a scratch copy of the kit (never plant files in the real checkout), and plant every `RUNTIME_PATHS` entry read from `kit-doctor.py` itself, so a new entry added there without a filter line fails the test (the parity criterion).
- Directory entries (`.tdd-red`, `worktrees`, `kit-backup`) are planted as a folder holding a marker file; file entries as a file with the marker.
- install.sh and test-install.sh are kit code: each edit asks the user.

## Open questions
1. Copying the kit for the test: a `tar` pipe excluding `.git` (fast, no `rm -r`) or `git ls-files` + copy (misses untracked new files during dev)? Proposed: `tar -C "$ROOT" --exclude=./.git -cf - . | tar -C "$KC" -xf -`.
2. Does the parity criterion need a separate static case, or is the behavioural case (plant every `RUNTIME_PATHS` entry, assert none arrives) enough, since an entry with no filter line makes its marker arrive? Proposed: one behavioural case, IN98.
