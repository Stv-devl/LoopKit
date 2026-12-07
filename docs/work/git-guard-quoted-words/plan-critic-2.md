# Plan critic — pass 2 (2026-12-07, rerun after rewrite), NOT yet verified
Token profile: critical
completeness: 80 · quality: 50.

Prior findings fixed: F1, F2, Q1-Q6, Q8, Q9. F3 not fixed (Minor).

## New / not fixed
- F3 Minor (vigilance, not fixed): Open question 1 says "the helper never runs, so BLANK = raw" for a parser that
  is untrusted. That holds only without python. When python works and the parser is untrusted (a top-level parse
  failure, >50 git calls), floor_subs (G:2193) reads the blanked BLANK. The safety is the same as the trusted path,
  but the plan states the opposite.
- F4 Major (b, demonstrated): two sed cases are missing.
  - `w`/`W` has no case.
  - An option after the script operand has no case; GNU sed permutes, so `sed -n p -e 'e git push origin x' f` is
    the hole if option parsing stops at the first operand.

  Closure:
  - BD11 gains `sed -n p -e 'e a' f` and `sed -n '/a/w o' f`, both unchanged.
  - G26 pins, ask push: `sed -n p -e 'e git push origin x' f` and
    `sed -n '/git push origin x/w r.sh' <<< 'git push origin x'; sh r.sh`.
- F5 Minor (vigilance): the AC map overclaims.
  - AC4's `grep … | xargs git add` is pinned with rg (G26.28).
  - No fgrep row.
  - No main row has a commit behind a wrapper.
- Q10 Critical (d, demonstrated): the sed address `/[^/]*/` ignores `\/`.
  `sed -n '/\/p;/e git push origin main #/p' <<< '/p;'` matches the regex, gets blanked and passes, yet runs the push.

  Closure:
  - the address body excludes `\` and newline;
  - BD11 gains `sed -n '/\/p;/e a #/p' f`, unchanged;
  - a G26 pin `sed -n '/\/p;/e git push origin x #/p' <<< '/p;'` asks push.
- Q11 Critical (d, demonstrated): `$_` replays the reader's blanked last argument in a later segment.
  `echo 'git push origin x'; $_` passes, and so does `… && bash -c "$_"`.

  Closure:
  - on a flat line, no reader segment is blanked when any segment holds an unquoted `$` or an unescaped `$` in
    double quotes;
  - pins `echo 'git push origin x'; $_` and `echo 'git push origin x' && bash -c "$_"` ask push;
  - BD `grep 'a b' f; $_` unchanged.
- Q12 Minor: `&&`/`||`/`|&` yield an empty middle segment in `run()`, which contradicts flat_line's
  "no empty segment". The implementation must say which (pairs vs special case).
- Q13 Minor: `hash -p /bin/bash grep; grep -c '…'` and a DEBUG trap on `$BASH_COMMAND` rebind at run time.
  Add `hash`, `trap` and `enable` to CONTROL, or name them in the limits.
- Q14 Minor: rg uses a denylist, which contradicts the allowlist rule (`--hostname-bin`).
- Q15 Minor: kit args are no longer blanked on non-flat lines, and this is not listed. On main, a kit call + newline
  + `echo ok` would deny.
- Q16 Minor: BD11 `sed -n --expr=p f` has no span, and BD16's backtick case is already excluded line-wide. Neither
  case can fail.
