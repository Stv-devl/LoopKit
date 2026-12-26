---
topic: react-compiler-vite
checked: 2026-12-24
stability: pinned
sources:
  - https://raw.githubusercontent.com/vitejs/vite-plugin-react/main/packages/plugin-react/README.md
  - https://raw.githubusercontent.com/vitejs/vite-plugin-react/main/packages/plugin-react/CHANGELOG.md
  - https://registry.npmjs.org/@vitejs/plugin-react/latest
  - https://registry.npmjs.org/@rolldown/plugin-babel/latest
  - https://registry.npmjs.org/vite/latest
  - https://registry.npmjs.org/@babel/core/latest
  - https://registry.npmjs.org/babel-plugin-react-compiler/latest
  - https://react.dev/learn/react-compiler/installation
  - https://registry.npmjs.org/eslint-plugin-jsx-a11y/latest
  - https://raw.githubusercontent.com/jsx-eslint/eslint-plugin-jsx-a11y/main/src/index.js
  - https://raw.githubusercontent.com/jsx-eslint/eslint-plugin-jsx-a11y/main/src/util/mayHaveAccessibleLabel.js
  - https://raw.githubusercontent.com/facebook/react/main/compiler/packages/babel-plugin-react-compiler/src/CompilerError.ts
---

## 1. Was the `babel` option removed from @vitejs/plugin-react 6, and how is the compiler enabled?

Yes. CHANGELOG 6.0.0-beta.0 (2026-03-03): "babel is no longer a dependency of this
plugin and the related features are removed". The react.dev install page says the
same of 6.0.0. `react({ babel: ... })` therefore no longer compiles anything.

Documented way (README and react.dev):

```sh
npm install -D @rolldown/plugin-babel @babel/core babel-plugin-react-compiler
npm install -D @types/babel__core
```

```ts
import { defineConfig } from 'vite'
import react, { reactCompilerPreset } from '@vitejs/plugin-react'
import babel from '@rolldown/plugin-babel'

export default defineConfig({
  plugins: [react(), babel({ presets: [reactCompilerPreset()] })],
})
```

Order as documented: `react()` then `babel()`. Preset options: `compilationMode`,
`target` (17/18 only). Since 6.3.0 (2026-11-09) the preset refers to its Babel
preset by module path.

Alternative, marked experimental in the README: `react({ compiler: true })`, a
Rust port needing the optional peer `oxc-transform-react` (no Babel).

## 2. Packages, versions, peers

| Package | latest | peers / deps |
| --- | --- | --- |
| @vitejs/plugin-react | 6.4.0 | peer `vite ^8.0.0`; optional `@rolldown/plugin-babel ^0.1.7 \|\| ^0.2.0 \|\| ^0.3.0`, `babel-plugin-react-compiler ^1.0.0`, `oxc-transform-react >=0.152.0 <0.165.0` |
| @rolldown/plugin-babel | 0.3.2 | peer `@babel/core ^7.29.0 \|\| ^8.0.0-rc.1`, `rolldown ^1.0.0-rc.5`; optional `vite ^8.0.0`, `@babel/runtime`, `@babel/plugin-transform-runtime` |
| babel-plugin-react-compiler | 1.0.0 | dep `@babel/types ^7.26.0`; no peers, no engines seen |
| @babel/core | 8.1.9 | engines `^22.18.0 \|\| >=24.11.0` |

`@types/babel__core` is in the README install line; its version was not read.

## 3. Node floor

- vite 8.4.6: `"node":"^20.19.0 || >=22.12.0"`
- @vitejs/plugin-react 6.4.0: `"node":"^20.19.0 || >=22.12.0"`
- @rolldown/plugin-babel 0.3.2: `"node":">=22.12.0 || ^24.0.0"`
- @babel/core 8.1.9: `"node":"^22.18.0 || >=24.11.0"`

So the Babel compiler setup excludes Node 20 with the current plugin-babel.
Trap: an unpinned `@babel/core` install resolves to 8.x, which needs **22.18+**,
above a 22.12 floor. `@babel/core@^7.29.0` satisfies the plugin-babel peer
(Babel 7's own engines were not read). Engines of older plugin-babel versions
(0.1.x, 0.2.x) were not read.

## 4. Vitest 4, and seeing compiled output

Build output: compiled code imports `import { c as _c } from "react/compiler-runtime"`
and calls `_c(n)`, with `Symbol.for("react.memo_cache_sentinel")` (react.dev).
Minification renames `_c`; inspect an unminified build (our note, not from a source).

Vitest, from issue and PR reports only (not the preset source, not official docs):
`reactCompilerPreset()` sets
`applyToEnvironmentHook: (env) => env.config.consumer === 'client'`, so a
server-consumer environment is not compiled; reports override the hook to return
true. https://github.com/vitejs/vite-plugin-react/issues/1535 (search summary).
A separate `vitest.config.ts` does not merge `vite.config.ts` (kit
tooling-config). Whether a jsdom test environment counts as `client` is NOT
established.

## 5. eslint-plugin-react-hooks and bail-outs

Presets per category, from `CompilerError.ts` on main:

- recommended: `unsupported-syntax`, `incompatible-library`,
  `preserve-manual-memoization`, `config`, `gating`, `globals`, `immutability`,
  `purity`, `refs`, `set-state-in-effect`, `set-state-in-render`,
  `error-boundaries`, `static-components`, `use-memo`
- recommended-latest only: `void-use-memo`
- **off**: `todo`, `syntax`, `invariant`, `hooks`, `capitalized-calls`,
  `rule-suppression`, `memo-dependencies`, `exhaustive-effect-dependencies`,
  `memoized-effect-dependencies`, `no-deriving-state-in-effects`, `fbt`

So the recommended preset does **not** report every bail-out: `todo` (code the
compiler does not support yet), `syntax` and `invariant` are silent.

Current major is 7, and the lint does not need the compiler installed (React
Compiler 1.0 post and plugin CHANGELOG, seen only as search summaries; 7.1.0 adds
ESLint 10).

## 6. eslint-plugin-jsx-a11y

- `control-has-associated-label` is `'off'` in both `recommended` and `strict`
  (`src/index.js`).
- 6.10.2: peer `eslint ^3 || ... || ^9`. **ESLint 10 is not declared**; a strict
  peer install conflicts.
- `<button><Icon /></button>` is **not** reported: a childless element with an
  uppercase name counts as a possible label, unless its name matches the
  `controlComponents` globs. An expression container `{x}` also counts
  (`mayHaveAccessibleLabel.js`).

## Not found
- No official doc on React Compiler under Vitest (react.dev install page and
  plugin README say nothing).
- The `reactCompilerPreset.ts` source was not opened.
