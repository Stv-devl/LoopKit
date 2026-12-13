# Project overlay: /loop:ship — the LoopKit repo itself

Read before following `.claude/commands/loop/ship.md`. Each `## <slot>` section holds this
project's value for the slot of the same name in the prompt; a section still holding its
`FILL` note counts as absent, and the prompt's default applies. This file belongs to the kit
repo only: `install.sh` never copies it (targets are seeded from `templates/overlays/`).

## extra-gates

```bash
.claude/scripts/kit-lint.sh
.claude/scripts/kit-suites.sh
```

The local twin of kit-ci.yml's lint (shellcheck, ruff, actionlint and the assembled target
workflows), at CI's versions and flags. A `MISSING` line is a red gate, never a note: CI would
run that step and could fail on it.

`kit-suites.sh` runs every kit suite, `test-hooks.sh` in 12 shards, and kit-doctor, in parallel
(~12 min on 16 cores). It runs at every ship whatever the diff touches: the "when the diff
touches its surface" rule of the prompt does not apply to it. Launch it with `run_in_background`
(or a Bash timeout above its wall time) and read its exit; any `FAIL` or `TIMEOUT` line is a red
gate, never retried.

## deploy

<!-- FILL: the real deploy commands, and their traps (a bulk deploy that resets per-unit
     flags, a migration push that applies every pending migration). -->

## Local rules

<!-- Optional: this project's extra rules for /loop:ship. The kit prompt itself is never edited. -->

## Recipes

<!-- Optional: one line per recipe that /kit:recipe wrote for this command. -->
