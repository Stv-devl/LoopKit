# Tooling config — the files you write once (Next.js addon)

> Read this when **scaffolding the repo** or when a gate is missing a rule.
> These blocks are setup, not contract. The contract — which gate must fail, on
> what, with which threshold — lives in `.claude/rules/` and stays loaded in
> every session. This is the Next.js version of the core file, which describes a
> Vite SPA.

**Three files, three gates**: `next.config.ts` (the React Compiler),
`vitest.config.mts` (the test runtime, the aliases for tests, the coverage
floor) and `eslint.config.mjs` (the lint). Next builds with its own compiler, so
the test runtime has its own config: there is no `vite.config` to share it with.

The `package.json` scripts the gates call (`00-project.md`, `ci.yml`):

```json
{
  "scripts": {
    "dev": "next dev",
    "build": "next build",
    "typecheck": "tsc --noEmit",
    "lint": "eslint . --max-warnings=0",
    "test": "vitest",
    "test:run": "vitest run",
    "test:coverage": "vitest run --coverage",
    "test:ui": "vitest --ui"
  }
}
```

`lint` is the ESLint CLI. **Never `next lint`**: Next 16 removed it, and
`next build` no longer lints, so a project that relied on the build to lint now
ships unlinted code unless `lint` runs the CLI.

## `next.config.ts` — the React Compiler

The compiler is stable in Next 16 but **off by default**: turn it on and add its
Babel plugin.

```ts
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  reactCompiler: true,
};

export default nextConfig;
```

```bash
pnpm add -D babel-plugin-react-compiler
```

Turbopack is the default bundler of `next dev` and `next build`. A custom
`webpack` key makes `next build` fail unless `--webpack` is passed: do not add
one to configure tests, they do not go through Next.

## `vitest.config.mts` — the test runtime

`.mts` because the file is ESM and the project may not set `"type": "module"`.

```bash
pnpm add -D vitest @vitejs/plugin-react vite-tsconfig-paths jsdom \
            @testing-library/react @testing-library/dom @testing-library/jest-dom \
            @vitest/coverage-v8
```

```ts
import { fileURLToPath } from "node:url";
import { defineConfig, coverageConfigDefaults } from "vitest/config";
import react from "@vitejs/plugin-react";
import tsconfigPaths from "vite-tsconfig-paths";

const TEST_FIRST = '{utils,mapper,repository,services}';

export default defineConfig({
  plugins: [tsconfigPaths(), react()],
  resolve: {
    alias: [
      {
        find: /^server-only$/,
        replacement: fileURLToPath(new URL("./src/test/server-only.ts", import.meta.url)),
      },
    ],
  },
  test: {
    /* the block below */
  },
});
```

- **`vite-tsconfig-paths` is the alias.** Next resolves `@/*` from
  `tsconfig.json` `paths`; Vitest does not read it on its own. Without the
  plugin every `@/lib/...` import fails as "cannot resolve" in a file nobody
  touched.
- **`server-only` is replaced by an empty module, in tests only.** `src/lib/client.ts`
  starts with that import; Next resolves it itself, Vitest does not find it, or finds
  the package that throws on purpose. `src/test/server-only.ts` holds one line,
  `export {};`. Never in `tsconfig.json` `paths`: Next reads that file too, and the
  build would no longer refuse a Client Component that reaches the data client.
- **`defineConfig` comes from `vitest/config`**: it types the `test` key.
- **No compiler in tests.** `plugin-react` here only transforms JSX; the React
  Compiler runs in `next build`. The lint (`react-hooks` rules) reports many of
  its bail-outs, the test run none.
  Some bail-outs are silent: the lint does not report them either.
- **Async Server Components are not supported by Vitest.** A sync Server or
  Client Component can be rendered in a test; an `async` page or layout cannot.
  Those are proved in E2E (`e2e-tester`, Playwright). Vitest has no App Router
  navigation runtime either: mock `next/navigation` in the component's test.
- The current Next guide pins Vitest 5 / jsdom 31, which need Node 24.15+. On
  Node 22, pick the Vitest 4 line (`01-stack.md`).

`TEST_FIRST` is the four test-first layer words, written **once** in this file.
The same four words are `tdd_layers` in `.claude/project.json`, where every hook
that freezes or gates a file reads them; the two must cover the same set.

## `eslint.config.mjs` — the ship gate

`eslint-config-next` brings the parser, the React, hooks, `@next/next` and
accessibility plugins; the kit adds the test-file rules and restates the
compiler rules at `error` (a `rules` entry only, no `plugins` key). These
rules need eslint-plugin-react-hooks v6+, as shipped by `eslint-config-next`;
`npx eslint --print-config src/app/page.tsx` verifies they are active.

```bash
pnpm add -D eslint eslint-config-next @vitest/eslint-plugin
```

```js
import { defineConfig, globalIgnores } from "eslint/config";
import nextVitals from "eslint-config-next/core-web-vitals";
import nextTs from "eslint-config-next/typescript";
import vitest from "@vitest/eslint-plugin";

export default defineConfig([
  ...nextVitals,
  ...nextTs,
  globalIgnores([".next/**", "out/**", "coverage/**", "e2e/**", "next-env.d.ts"]),
  {
    files: ["**/*.{js,jsx,ts,tsx}"],
    rules: {
      "react-hooks/rules-of-hooks": "error",
      "react-hooks/exhaustive-deps": "error",
      "react-hooks/purity": "error",
      "react-hooks/immutability": "error",
      "react-hooks/refs": "error",
      "react-hooks/set-state-in-render": "error",
      "react-hooks/preserve-manual-memoization": "error",
      "react-hooks/static-components": "error",
    },
  },
  {
    files: ["**/*.test.ts", "**/*.test.tsx"],
    plugins: { vitest },
    rules: {
      ...vitest.configs.recommended.rules,
      "vitest/expect-expect": [
        "error",
        { assertFunctionNames: ["expect", "expectTypeOf", "assertType"] },
      ],
      "vitest/no-focused-tests": "error",
      "vitest/no-disabled-tests": "error",
      "vitest/no-conditional-expect": "error",
      "vitest/no-identical-title": "error",
    },
  },
]);
```

Things that bite:

- **Do not register a plugin `eslint-config-next` already registers**
  (`react-hooks`, `jsx-a11y`, `react`, `@next/next`). Flat config refuses a
  second definition of the same plugin name. To raise one of their rules, add a
  `rules` entry only (`"react-hooks/exhaustive-deps": "error"`), no `plugins`
  key. `npx eslint --print-config src/app/page.tsx` shows what is active.
- **The a11y set is smaller than the core's.** `eslint-config-next` enables a
  handful of `jsx-a11y` rules, not `jsx-a11y`'s `recommended`. The rules from
  `patterns/a11y.md` that matter here can be raised by name, the same way.
- **The ignores replace `dist/`** with `.next/` and `out/`: Next's build output
  is not `dist/`.
- The package is **`@vitest/eslint-plugin`**, not the old `eslint-plugin-vitest`.
- **ESLint 10 needs Node ^20.19, ^22.13 or >=24**, and `eslint-config-next`
  supports it from Next 16.4. On an older Next, stay on ESLint 9.
- **TypeScript 6, not 7**: `eslint-config-next` still needs the TS 6 compiler
  API (`01-stack.md`).

Never raise `--max-warnings`: it disables the whole gate to fix one rule.

## The `test` block — the runtime, what Vitest collects, the coverage floor

This is the `test: { … }` key of the `vitest.config.mts` above, expanded.
Thresholds and scope are the contract (`05-testing.md`); this is where they are
written down.

```ts
  test: {
    environment: 'jsdom',
    setupFiles: ['./src/test/setup.ts'], // the ONE setup file → templates/fixtures.md

    // No `globals: true`: every test file imports describe/it/expect from
    // 'vitest', and the setup file calls `cleanup()` itself.

    // WHAT VITEST COLLECTS. `include` says where the vitest suite lives;
    // `exclude` REPLACES Vitest's default, so node_modules is restated.
    include: ['src/**/*.test.{ts,tsx}', 'shared/**/*.test.ts'],
    exclude: ['**/node_modules/**', '.next/**', 'out/**', 'e2e/**'],

    coverage: {
      provider: 'v8',
      // The test-first layers, bare and prefixed, under src/ and shared/,
      // plus src/lib. The freeze matches wider than this floor: keep test-first
      // layers inside these roots (05-testing.md).
      include: [
        `src/**/*.${TEST_FIRST}.{ts,tsx}`,
        `src/**/${TEST_FIRST}.{ts,tsx}`,
        `shared/**/*.${TEST_FIRST}.ts`,
        `shared/**/${TEST_FIRST}.ts`,
        'src/lib/**/*.ts',
      ],
      // THE ONLY SANCTIONED HOLE IN THE FLOOR, three wiring files. The first
      // line is the data client INSTANCE, `data_client.own_path` of
      // `.claude/project.json` (`01-stack.md`, "The data client", row 1).
      exclude: [
        ...coverageConfigDefaults.exclude,
        'src/lib/client.ts',
        'src/lib/queryClient.ts',
        'src/lib/utils/cn.ts',
      ],
      thresholds: { lines: 90, functions: 90, branches: 85 },
    },
  },
```

- `src/lib/getQueryClient.ts` (the hydration pattern, `nextjs-query-hydration.md`)
  stays **inside** the floor: it holds the server/browser branch, which is logic.
- `src/app/**` pages, layouts, route handlers and Server Actions are outside the
  floor. Their logic belongs in the feature's repository, which is measured.
- `@vitest/coverage-v8` does not ship with the Vitest core: without it
  `pnpm test:coverage` dies before collecting, which is why `ci.yml` runs
  `test:run` and `test:coverage` as two steps (`templates/ci.md`).

`hooks.ts` and `gateway.ts` are **mandatory to test** (`05-testing.md`) and
deliberately **outside this floor**; the gate on those two is the review's
`tests` dimension, not a number.

**Project slot `coverage-globs`** — `## coverage-globs` in `.claude/overlays/skills/templates/tooling-config.md`; absent → the scope of `05-testing.md`.
The section holds the include/exclude globs of this repo's real layout.
