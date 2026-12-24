---
topic: stryker
checked: 2026-12-24
stability: volatile
sources:
  - https://raw.githubusercontent.com/stryker-mutator/stryker-js/master/docs/incremental.md
  - https://github.com/stryker-mutator/stryker-js/blob/master/docs/incremental.md
  - https://raw.githubusercontent.com/stryker-mutator/stryker-js/master/docs/configuration.md
  - https://registry.npmjs.org/@stryker-mutator/core/latest
  - https://raw.githubusercontent.com/stryker-mutator/stryker-js/master/packages/core/src/fs/project-reader.ts
  - https://raw.githubusercontent.com/stryker-mutator/stryker-js/master/packages/core/src/reporters/mutation-test-report-helper.ts
---

Read on 2026-12-24: `@stryker-mutator/core` latest is **10.2.0** (node >=22).
Docs and source were read on `master`, not on the 10.2.0 tag. Incremental mode:
"Available since Stryker 6.2" (incremental.md).

## With `incremental: true`, does `stryker run --force` re-run every mutant and ignore the previous result? Does it rewrite the incremental file?

- Re-run: yes, documented. "If you run `--force`, you tell StrykerJS to rerun all
  mutants in scope, regardless of the incremental file." (incremental.md). "In
  scope" means the `mutate` / `--mutate` scope. `force` defaults to `false`
  (configuration.md).
- Rewrite: yes. The report helper writes `incrementalFile` (default
  `reports/stryker-incremental.json`) after a completed run whenever
  `options.incremental` is true; `force` is not referenced in that file
  (mutation-test-report-helper.ts). On an interrupted run it writes a partial
  report from the mutants reported so far.

## With `--force` plus `--mutate <files>`, is only that subset re-run, and what happens to the rest and to the score?

- Only the subset is re-run. The docs call `--force` "especially beneficial when
  combined with a custom `--mutate` pattern"; their example is
  `npx stryker run --incremental --force --mutate src/app.js:5-7`.
- Mutants outside the `--mutate` scope are kept in the incremental file, and the
  final report still covers them with their earlier results ("it will still
  provide you with the full mutation report at the end!", incremental.md).
- Score: computed from that report (`calculateMutationTestMetrics(report)`,
  mutation-test-report-helper.ts), so it is an overall score including the
  earlier results, not a score of the subset. This combines the two sources; no
  sentence read states it about the score in one piece.

## In `mutate` globs, are brace patterns supported, and is an exclusion (`!`) order-dependent?

- Braces: yes. The documented default `mutate` patterns use `{src,lib}`
  (configuration.md). `src/**/*.{ts,tsx}` is the same syntax. A line range
  (`file:1-11`) cannot be combined with a glob in one entry.
- Order: **yes, in source**. `project-reader.ts` applies patterns in sequence to
  one map: `!p` un-marks files matched so far, a later include marks them again.
  The last pattern touching a file wins, so put exclusions after inclusions.

## Not found
- configuration.md (as returned by the fetch) states no ordering rule for `!`;
  its examples list inclusions first. The rule is only established from source.
- The glob engine behind `FileMatcher` (used for `mutate`) was not read.
- The code that merges previous out-of-scope results into the report
  (incremental differ) was not read; that behaviour rests on the docs.
- No version is given for when `--force` or the `--mutate` combination appeared.
