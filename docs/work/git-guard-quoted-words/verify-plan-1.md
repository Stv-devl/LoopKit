# Verify — plan-critic pass 1 (2026-12-07, verifier, read-only, HEAD 187c70b)
Token profile: critical

Method: plan not implemented, so tested by the kit-call analogue (`--blank-kit-args` today) and by feeding the live hook the BLANK the plan would produce.

| Id | Verdict | Severity | Evidence (one line) |
| --- | --- | --- | --- |
| F1 | SURVIVES | Major | no rows for the 4 AC2 literals + `env -S'git commit'` summary + `bash .claude/scripts/x.sh 'git add a.txt'`; G14.66/G14.126 are near shapes, not the literals |
| F2 | SURVIVES | Major | no `__MAIN_TREE__` row pipes a reader into sh/bash/xargs; IS_COMMIT (G:2072) reads BLANK; subshell form flips deny→pass under Q1 |
| Q1 | SURVIVES | Critical | BlankSegments ends on `\n ; \| ( )` without recording the operator (T:2577); analogue `(bash .claude/scripts/x.sh 'git push origin x') \| sh` passes today; `{ }`, `case`, `f() (…)`, `do :; echo …` same |
| Q2 | SURVIVES | Critical | printf unrestricted → `printf -v c '…'; $c` blanked; `$c` only sets loose (G:1807), no push ask reads loose |
| Q3 | SURVIVES | Critical | plan forbids exact `-e`/`--expression` only; `-ne` and `--expr=` (getopt_long abbreviation) reach `e` |
| Q4 | SURVIVES | Major | G23.13, G24.47, G24.49, G24.53, G24.54 flip ask→pass on the planned BLANK; gh check (G:2423) reads BLANK |
| Q5 | SURVIVES | Major | nopy → BLANK raw → floor_subs (G:2193-2207) → deny "unreadable git add" (G:2214), like G13.12 |
| Q6 | SURVIVES | Major | `sort -o r.sh` / `uniq - r.sh` are operands, not redirects → `… \| sort -o r.sh; sh r.sh` passes |
| Q7 | REFUTED | — | `\|&` and `\|\n` leave an empty segment, not a FILTERS member → pipeline stays raw; rows optional (Minor) |

Note outside the batch: the kit-call exemption already has the Q1 hole today (`bash .claude/scripts/x.sh 'git push origin x' | sh` blanks and the subshell form passes). The rewrite must decide whether a kit call piped into an interpreter stays exempt.

Surviving blockers: Critical Q1, Q2, Q3 · Major F1, F2, Q4, Q5, Q6.
