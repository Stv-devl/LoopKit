# Verify — plan-critic pass 2 (2026-12-07, verifier, read-only, HEAD 187c70b)
Token profile: critical

| Id | Verdict | Severity | Evidence (one line) |
| --- | --- | --- | --- |
| F4 | REFUTED as Major → Minor (missing pins only) | Minor | the regex rejects `/a/w o`; the sed row has no positional scope, so a `-e` anywhere makes the segment a non-reader; the hole exists only for an implementer who stops option parsing at the first operand |
| Q10 | SURVIVES | Critical | the regex accepts `/\/p;/e git push origin main #/p`; the BLANK analogue passes; real sed reads `/\/p;/` as one address (`sed -n '/\/p;/=' <<< '/p;'` → 1) |
| Q11 | SURVIVES | Critical | the `$` exception is per segment; `echo 'git push origin x'; $_` BLANK analogue passes; real bash `echo 'echo PWNED'; $_` printed PWNED |

Note: the Q11 closure misses a single-quoted `$_` evaluated later (`trap '$_' EXIT; echo 'git push origin x'`). The
BLANK analogue passes. It is not demonstrated in the Claude Code Bash tool (its trailing `pwd -P`) but it would
replay under plain `bash -c`. The fix is to count any `$` on the line (quoted or not) or to add `trap` to CONTROL.

Surviving blockers: Critical Q10, Q11.
