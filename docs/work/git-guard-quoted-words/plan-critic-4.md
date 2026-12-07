# Plan critic — round 2 pass 1 (2026-12-07, after rewrite 3 / character rule), NOT yet verified
Token profile: critical
completeness: 93 · quality: 78.

Central question: no line found that passes the character rule and the allowlists and still executes blanked text.
All planned pass rows meet the character rule. The BD strings are exact.

Fixed: Q17, Q18, Q19, Q21, Q22, Q23. Not fixed: Q20 (Minor, `>|` has no case).

## New
- R1 Major (c, demonstrated): Open question 6's refusal branch starts from `blank_kit_args`. That function blanks kit
  args on lines that are not flat and has no `cd` rule, so BD20 (both lines) and BD29 line 2 cannot pass on that branch.

  Closure: the refusal branch lists those cases with their expected text on that branch, or drops them, or keeps
  the `cd` rule on top. Every BD case must pass under either answer.
- R2 Minor: Vigilance says "no `$` outside reader/kit single quotes", but step 3c allows `\$` in double quotes
  (G26.07, BD6).
- R3 Minor: Pour toi says "only to other readers", but step 3e also allows filters and kit calls downstream (G26.06,
  G26.17).
- R4 Minor: the sed rationale "GNU sed ignores brackets" is false; it honours `[/]`. The regex is still safe.
  Fix the wording.
- R5 Minor: the regression net is BK1-BK27, not BK1-BK25.
