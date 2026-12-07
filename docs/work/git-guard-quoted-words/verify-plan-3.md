# Verify — plan-critic pass 3 (2026-12-07, verifier, read-only, HEAD 187c70b)
Token profile: critical

| Id | Verdict | Severity | Evidence (one line) |
| --- | --- | --- | --- |
| Q17 | SURVIVES | Critical | no plan rule rejects a brace word; BlankSegments keeps `{,-e}` as plain text; `sed -n '/x/p' {,-e} 'e echo PWNED-harmless' /etc/hostname` printed PWNED-harmless; the BLANK analogue passes the live hook |
| Q18 | SURVIVES | Major | BD21's `sh -c` segment is outside the first-word allowlist, so step 3c/3e return the line unchanged under both answers to Open question 6 |

Note: the Q17 closure (an unquoted `{` in any reader/filter word → neither) is sufficient for braces. Counting
unquoted glob characters (`*`, `?`, `[`) the same way also closes Q23.

Surviving blockers: Critical Q17 · Major Q18.
