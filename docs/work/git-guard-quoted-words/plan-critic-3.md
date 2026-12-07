# Plan critic — pass 3 (2026-12-07, rerun after rewrite 2), NOT yet verified
Token profile: critical
completeness: 90 · quality: 45.

Fixed: Q10, Q11 (Critical); F3, F4, F5, Q12-Q16 (Minor).

## New
- Q17 Critical (d, demonstrated): brace expansion injects options that the reader and filter allowlists never see.
  `sed -n '/x/p' {,-e} 'e git push origin x' f` → bash expands `{,-e}` to `-e`.
  - Step 3d checks only words starting `-`; step 3c checks only first words. So the segment is a reader with the
    script `/x/p`, the push text is blanked, and the line passes while sed runs the push.
  - Same family: `rg 'git push' -g {a,--pre=sh} .` and `… | sort -k {1,-o,r.sh}`.

  Closure:
  - a reader or filter segment with an unquoted `{` in any word is neither (the line is not flat);
  - BD cases `sed -n 'p' {,-e} 'e a' f`, `rg 'a' -g {x,--pre=sh} .` and `echo 'a' | sort -k {1,-o,o}`, all unchanged;
  - a G26 pin `sed -n '/x/p' {,-e} 'e git push origin x' f` asks push.
- Q18 Major (c, demonstrated): BD21 `grep 'a' f; sh -c 'a b'` expects blanking, but `sh` is outside the
  first-word allowlist, so step 3c says the line is unchanged. A frozen BD21 cannot pass.

  Closure: BD21 expects the line unchanged, or uses an allowlisted neighbour
  (`grep 'a' f; git add -A` → `grep '_' f; git add -A`), and Vigilance cites the corrected case.
- Q19 Minor (vigilance): the named RED command (`CWK_CASE_PREFIX=G26 … --drift-only`) runs neither G24.54 (prefix
  filter) nor the BD cases (those live in `--bk-only` / the full run).
- Q20 Minor (vigilance): `>&` with a non-numeric target writes a file (`grep 'a' f >& o`). There is no case for it, and
  none for `>|`.
- Q21 Minor (vigilance): the `\$` exception needs backslash parity. In `"a \\$_ b"` the `$_` is live.
- Q22 Minor (interpretation): `cd /other/repo && echo 'git push origin x' | bash .claude/scripts/x.sh`. The relative
  kit path resolves to a foreign kit after `cd`.
- Q23 Minor (vigilance): a glob operand can become an option (a file named `-e`). Name it in the header limits.
