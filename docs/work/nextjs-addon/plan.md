# Plan: Next.js (App Router) addon, pass 1   (entry: docs/specs/nextjs-addon.md · research: docs/work/nextjs-addon/research.md · design: n/a)
Token profile: economy
Base: 187c70b2099666e51d6c104c2117ab6dbfded328

## Skips
- DB: SKIP. No database: this is kit code.
- Backend: SKIP. No handler: Server Actions and Route Handlers are described as patterns for the target project.
- Interface: SKIP. No screen.
- Test-first TS/Python layers: SKIP. Kit code has no `utils`/`mapper`/`repository`/`services`. The kit's own cycle applies: `test-install.sh` cases, red before the code.
- Hooks (pass 2), CI/ship gates (pass 3): OUT per the spec.

## Write chain (sequential)
1. **RED: `test-install.sh` cases IN75-IN81** (pure insertions after IN74).
   - Run `.claude/hooks/test-install.sh` and observe them fail: `--nextjs` is an unknown option today (install.sh:52, exit 1). Every pre-existing IN case stays green.
2. **`project_config.py`.**
   - `ADDON_DIRS["nextjs"] = ()`: no new protected dir and no server root, since `src/` is already protected.
   - A `nextjs` branch in `wire()`: when `data_client.composition_roots` is still the default (`["main.tsx", "routes/__root.tsx"]`), set it to `["app/layout.tsx"]` and report `composition_roots` changed. A project's own value is kept. `data_client.module` and `own_path` stay at the default (`lib/client`, `lib/client.ts`).
3. **`addons/nextjs/rules/`, three overrides**, each with the supabase override comment (01-stack.md:4-6 shape) and a line-1 header `<!-- budget: N lines · addon +(N-core) · /kit:doctor rules-budget -->`:
   - **`01-stack.md`, budget 60 (addon +15).**
     - Stack table with Next.js 16 App Router (Turbopack), React 19, TS, Tailwind v4, TanStack Query v5 (interactive client state only), Zustand v5, React Hook Form + Zod v4, Vitest 4 + Testing Library (async Server Components → Playwright E2E), ESLint CLI flat config on `eslint-config-next` (no `next lint`).
     - The data-client table keeps the row `| Where does the client live? | \`src/lib/client.ts\` (imports \`server-only\`) |`, so it matches `own_path` (kit-doctor.py:220-240).
     - Server-side authorization: "every Server Action and Route Handler checks it itself; each is a public endpoint".
     - Points to the settled.md rows for the Next 16 facts, never a dated table.
   - **`02-architecture.md`, budget 85 (addon +13).**
     - Structure: `src/app/` holds routing and composition only (layout, page, loading, error, not-found, route.ts, `actions.ts` per feature in `src/features/<x>/`). `src/features/<x>/` keeps the core layer table unchanged.
     - The composition-root line reads `the composition root: \`src/app/layout.tsx\`.`, so `check_composition_roots` parses it (kit-doctor.py:319-335).
     - Server/Client rule:
       - `"use client"` files never import a gateway, repository or the data client;
       - Server Components and Server Actions call the repository;
       - props that cross the boundary are serializable.
     - Size table as core, plus `page.tsx`/`layout.tsx` 150.
     - Router section pointing to the addon patterns.
     - Kept verbatim from core for the doctor twins: the `**Forbidden:**` paragraph with the shared leaf list (`check_shared_dirs`), and the `## Backend` section's `Server roots: none.` line (`check_server_roots`).
   - **`04-state.md`, budget 32 (addon +10).** The ownership table, server first:
     - server data → read in a Server Component through the repository;
     - mutation → Server Action returning a mapped `Result<T>` outcome (expected errors as values, `useActionState`), then `revalidatePath`/`updateTag` before `redirect`;
     - interactive client state (polling, optimistic, infinite) → TanStack Query, hydrated with `HydrationBoundary`, never a Server Action as `queryFn`;
     - URL state → `searchParams` (a Promise);
     - Zustand and Context rows as core.
4. **`addons/nextjs/skills/`.**
   - `patterns/nextjs-server-components.md`: RSC reads via the repository, the `server-only` client module, the boundary, async request APIs.
   - `patterns/nextjs-server-actions.md`: `'use server'` at the top of `src/features/<x>/actions.ts`, auth plus Zod validation inside, the `Result<T>` → form-state mapping, revalidation, error.tsx vs returned errors, how to test (Vitest on the action's pure parts and the repository; E2E for the flow).
   - `patterns/nextjs-route-handlers.md`: `route.ts`, same layers, auth inside, typed Zod response.
   - `patterns/nextjs-query-hydration.md`: providers file, `getQueryClient` per request on the server and singleton in the browser, `prefetchQuery` + `dehydrate` + `HydrationBoundary`, when not to use Query.
   - `templates/nextjs-page.md`: page/layout/loading/error/not-found skeleton under `src/app/`, the four feedback states mapped onto `loading.tsx`/`error.tsx`/empty/data.
5. **`addons/nextjs/README.md`** (becomes the marker `NEXTJS-ADDON.md`). Sections `## Install`, `## Wiring`, `## Files`, `## Traps`, as supabase:
   - automatic: the rules, the patterns, `composition_roots`;
   - manual: a fresh install only (`--nextjs` over an existing kit install leaves the 01/02/04 overrides in `.new` to merge by hand), `create-next-app --src-dir`, `src/lib/client.ts` with `import 'server-only'`, 00-project.md commands (`next build`, ESLint CLI), the ci.md and tooling-config.md templates still describing Vite;
   - not covered yet: hooks (pass 2: `enforce-architecture.py` sees `src/app/` as plain `src/` code and does not know `"use client"`), CI/ship gates (pass 3: `next build`, `NEXT_PUBLIC_*` bundle scan).
6. **`install.sh`.**
   - usage :5-7 and header comment :9-10: `--nextjs`;
   - `WITH_NEXTJS=false` + parser line;
   - right after :59: `$WITH_NEXTJS && WITH_REACT_TS=true`, then the refusal `--nextjs` with `--supabase` or `--fastapi` → `erreur: …` on stderr, exit 1, before any write;
   - `addon_marker`: `nextjs) echo ".claude/skills/patterns/NEXTJS-ADDON.md" ;;`;
   - `ADDONS_BEFORE` loop: `for a in supabase fastapi nextjs`;
   - a `$WITH_NEXTJS` block after the fastapi block: `copy_override` for 01, 02 and 04, `prompt_source` for patterns, templates and README → marker;
   - `wire_nextjs` (python3 `project_config.py wire "$t" nextjs`, with the same messages as `wire_supabase` when python3 is absent or the json unreadable), called after `wire_fastapi`;
   - closing message: a NEXTJS-ADDON.md paragraph.
7. **Docs, one line each:** README.md addon list (:172-187), docs/ADAPTATION.md (:331-335), docs/Claude_Workflows.md (:546-573).
8. **GREEN proof: every step of kit-ci.yml.**
   - `.claude/scripts/kit-lint.sh`: shellcheck `-S warning` on hooks and scripts, ruff 0.17.4 `--select E4,E7,E9,F`, actionlint.
   - The full `.claude/hooks/test-hooks.sh`.
   - test-install, test-kit-doctor, test-small-lane, test-attempts, test-audit-surface, test-kit-track, test-gate-route, test-kit-lint, test-pr-assets, test-pr-body, test-workflow-contracts, test-rules-floor, test-measure.
   - `python3 .claude/hooks/kit-doctor.py`.
9. **Refactor:** none planned beyond keeping the three install blocks shaped alike.

## Parallel lots (inside this track, same tree)
none: fully sequential. The rules, patterns and README cite each other, and install.sh and the tests are one chain.

## Track isolation
- Worktree: none, single track (on `feat/nextjs-addon`, from main).
- Shared foundations touched: install.sh, `project_config.py` (the project.json writer). No other kit pass may run beside this one until it merges.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/hooks/test-install.sh | Edit | IN75-IN81 (RED first) |
| .claude/hooks/project_config.py | Edit | `ADDON_DIRS["nextjs"]`, `wire()` nextjs branch |
| addons/nextjs/rules/01-stack.md | Create | override, Next stack + data client row |
| addons/nextjs/rules/02-architecture.md | Create | override, `src/app/` + composition root |
| addons/nextjs/rules/04-state.md | Create | override, server-first ownership |
| addons/nextjs/skills/patterns/nextjs-server-components.md | Create | pattern |
| addons/nextjs/skills/patterns/nextjs-server-actions.md | Create | pattern |
| addons/nextjs/skills/patterns/nextjs-route-handlers.md | Create | pattern |
| addons/nextjs/skills/patterns/nextjs-query-hydration.md | Create | pattern |
| addons/nextjs/skills/templates/nextjs-page.md | Create | template |
| addons/nextjs/README.md | Create | install, wiring, manual, traps (marker) |
| install.sh | Edit | `--nextjs`, implication, refusal, marker, ADDONS_BEFORE, block, wire, message |
| README.md | Edit | addon list |
| docs/ADAPTATION.md | Edit | addon paragraph |
| docs/Claude_Workflows.md | Edit | addon table |
| docs/research-cache/nextjs.md | Create (done in research) | cache |
| docs/research-cache/settled.md | Edit (done in research) | 6 Next 16 rows |

Permission widening: none

## Contracts
- CLI: `./install.sh <target> --nextjs [--react-ts] [--no-ci] [--lefthook] [--deploy=…]`.
  - `--nextjs` implies `--react-ts`.
  - `--nextjs` together with `--supabase` or `--fastapi` exits 1, writes nothing, and its stderr names both flags.
- Marker: `.claude/skills/patterns/NEXTJS-ADDON.md`. INSTALL_PROFILE: `react-ts`.
- `project_config.py wire <dir> nextjs` prints the changed keys the way the other addons do. On a default config it changes `composition_roots` to `["app/layout.tsx"]` and nothing else. A rerun changes nothing (idempotent).
- Installed rules: `01-stack.md`, `02-architecture.md` and `04-state.md` are byte-equal to `addons/nextjs/rules/*` after a fresh `--nextjs` install.

## Test plan (gate — validated before EXECUTE)

### Test-first
None (kit code: no TS/Python test-first layer).

### Test-after: `.claude/hooks/test-install.sh` (written RED first, pure insertions after IN74)
Each case runs `"$ROOT/install.sh" "$DIR" <flags> --no-ci` on a fresh scratch dir. Expected values are literals.
**Core behaviour**
- [ ] IN75 `--nextjs` fresh install:
  - exit 0;
  - `.claude/rules/01-stack.md`, `02-architecture.md` and `04-state.md` are each `cmp`-equal to `addons/nextjs/rules/<same>`;
  - the installed 01-stack contains `Next.js` and `App Router` and not `Vite 8`;
  - `.claude/skills/patterns/NEXTJS-ADDON.md` exists;
  - `.claude/INSTALL_PROFILE` reads `react-ts`;
  - the four `nextjs-*.md` patterns and `templates/nextjs-page.md` exist;
  - `.claude/skills/patterns/NEXTJS-ADDON.md` contains `create-next-app --src-dir`, `pass 2` and `pass 3` (AC6).
- [ ] IN76 `--nextjs` wires project.json:
  - `jq -c .data_client.composition_roots` is `["app/layout.tsx"]`;
  - `.data_client.own_path` is `lib/client.ts`;
  - `.protected_dirs` and `.server_roots` are equal to a plain `--react-ts` install's.
- [ ] IN77 kit-doctor on the IN75 project (`CWK_DOCTOR_OFFLINE=1`): `python3 "$IN75/.claude/hooks/kit-doctor.py"` output contains `No divergence.`, the same assertion as test-install.sh:26 on a core install. This covers every failing status (DIVERGENCE, MISSING, OVER, ...) of every check: data-client, composition-roots, shared-dirs, server-roots, rules-budget, settled-ledger and shipped paths.
- [ ] IN78 the installed rules state the doctrine:
  - `04-state.md` contains `Server Action` and `Result<T>`, a line that contains both `Server Component` and `repository`, and a line that contains both `TanStack Query` and `interactive client state`;
  - `02-architecture.md` contains a line with both `"use client"` and `data client`, and `composition root: \`src/app/layout.tsx\``;
  - `01-stack.md` contains `server-only`.

**Business rules**
- [ ] IN79 re-install without the flag on the IN75 project: exit 0, and the three rules and the marker are still `cmp`-equal to the addon files (the keep through `ADDONS_BEFORE`).
- [ ] IN80 `--nextjs --react-ts`: exit 0, with the same three `cmp` checks and the profile `react-ts`.

**Edge cases**
- [ ] IN81 `--nextjs --supabase` and `--nextjs --fastapi`: each exits 1, stderr contains both `--nextjs` and `--supabase` (resp. `--fastapi`), and the target holds no `.claude/` directory afterwards.
- [ ] IN82 `project_config.py wire` behaviour:
  - wiring `nextjs` twice on the IN75 project: each call exits 0, and the second prints no changed key;
  - on a project whose `composition_roots` is `["src-custom.tsx"]`: wiring `nextjs` exits 0 and keeps it.

**Review round 1 reproduction (added 2026-12-07)**
- [ ] IN83 on an installed `--nextjs` project, checking each round-1 finding:
  - C1: no `result.ok` in `nextjs-*.md`;
  - C3: the 02 Backend section does not say `front-end only`;
  - C4: the hydration pattern exports `getQueryClient`, and there is no file-local one;
  - U1, U2: the server-actions form has `htmlFor` and `aria-invalid`, and never renders `{state.message}` raw;
  - S1: the route-handler `listProjects` call carries `user.id`.

- [ ] IN84 (review round 2, C4): the installed `nextjs-query-hydration.md` has no `LIB_CORE_DEFAULT_OPTIONS` and carries `isNonRetryable`, because the `getQueryClient` snippet writes out lib-core's `defaultOptions`. Red was shown against the snapshot taken before the fix (e9aa387): 1 occurrence of `LIB_CORE_DEFAULT_OPTIONS`, 0 of `isNonRetryable`.

### Existing suites that must stay green (no case edited)
test-install (IN1-IN74), test-rules-floor (reads the three `addon +N` headers), test-workflow-contracts (generic `addons/*` globs), test-kit-doctor, test-hooks (fastapi/supabase `wire` cases at :1870, :2048), kit-lint.

## Vigilance (carried from research)
- `ADDONS_BEFORE` (install.sh:795) and `addon_marker` (:157-158) both name `nextjs`. IN79 is the check.
- The `WITH_NEXTJS → WITH_REACT_TS` implication and the combination refusal come before INSTALL_PROFILE and before any write. IN75 checks the profile, IN81 checks that nothing is written.
- Each override carries its `addon +N` header, and there is no dated fact table in a rule (`check_settled_ledger`). The facts stay in settled.md.
- The 01/02 overrides and project.json agree: the client row is `src/lib/client.ts` (= `own_path`), and the composition-root line is `src/app/layout.tsx` (= `composition_roots` after `wire`). IN76 and IN77 check it.
- The overrides drift from core silently. Each carries the override comment, and the review diffs each against its core twin: every core rule (Result<T>, layer table, the no-business-logic-in-components rule) is still present.
- No `.claude/**` path cited by an addon file is missing in a target (IN77).
- The Next 16 facts that bite are stated correctly: async request APIs, `revalidateTag(tag, profile)`, `fetch` uncached, async RSC → E2E, a Server Action is a public endpoint (auth and validation inside).
- The data client never reaches a Client Component: the client module imports `server-only`, and the rules say so.
- `--nextjs` combined with `--supabase` or `--fastapi` is refused (IN81), never silently mixed.
- The README says honestly what the hooks do not enforce yet for Next (pass 2) and what CI does not run (pass 3).
- Plan critic F4 (out of scope, so the README must say it): a sequential install, such as `--supabase` then `--nextjs`, or `--nextjs` over an existing core install, still mixes. The overrides go to `.new` while `wire` sets `composition_roots`, so the doctor reports composition-roots. The README states that `--nextjs` targets a fresh install.
- Plan critic F5: IN79 cannot fail on the `ADDONS_BEFORE` edit, because no nextjs prompt overrides a core prompt. The review checks the edit by reading it.
- Plan critic F6: the refusal's stderr names both flags (the contract says so). The review checks the message text.
- Plan critic F7: the 02 override has exactly one line containing `composition root:`, and no other backticked `src/` path sits on it.
- Plan critic F8: auto mode, so V8 denies the kit writes. The contract-gate `Kit release` go lifts the first one, and the pass then continues in moi.
- `project_config.py` changes only the `nextjs` branch. The fastapi/supabase `wire` results are unchanged, checked by the existing test-hooks and test-install cases.

## Acceptance criteria (carried from the entry artifact)
- [ ] `./install.sh <tmp> --nextjs` installs `addons/nextjs` rules over the core 01, 02 and 04. The installed `01-stack.md` names Next.js and the App Router, and does not name Vite as the build tool.
- [ ] The installed rules state the server-first doctrine:
  - an RSC calls the repository;
  - mutations go through Server Actions returning a mapped `Result<T>`;
  - TanStack Query only for interactive client state;
  - the data client never reaches a Client Component.
- [ ] `--nextjs` leaves the addon marker, and a later re-install without the flag keeps the addon files, as supabase and fastapi do.
- [ ] test-install.sh has cases for `--nextjs` (fresh install, re-install, and combination with `--react-ts`), and the whole kit-ci suite set is green.
- [ ] `kit-doctor` reports no divergence on a project installed with `--nextjs`. Every path the addon cites resolves.
- [ ] The addon README lists what stays manual, and says that the hooks (pass 2) and the CI gates (pass 3) do not cover Next yet.

## Open questions (research 1-6; proposed answers, decided at the gate)
1. **project.json agreement:** yes, a `wire()` nextjs branch. `composition_roots` → `["app/layout.tsx"]` when still default; the data client stays `lib/client.ts` (IN76, IN82). Layout assumed: `src/app/` (`create-next-app --src-dir`), so the `src/`-only checks (doctor's `src/` regex, `enforce-architecture.py`) see it.
2. **Protected dirs:** `ADDON_DIRS["nextjs"] = ()`. `src/` is already protected, so there is no new right, no new server root and no `app` collision with fastapi (IN76).
3. **Combinations:** refuse `--nextjs` with `--supabase` or `--fastapi`, exit 1 before any write (IN81).
4. **Rules 05 and 08:** not overridden. Async RSC → E2E sits in the server-components/actions patterns, and the feedback states map onto `loading.tsx`/`error.tsx` in `nextjs-page.md`.
5. **Doc lists:** yes, one line each in README.md, ADAPTATION.md and Claude_Workflows.md.
6. **`nextjs.md` shipped to targets:** no, the same as supabase.md and fastapi.md. The rules point to the settled.md rows, which do ship.

## Plan critic
- completeness: 93 (pass 1: 70)
- quality: 90 (pass 1: 80)
- surviving blockers: none
- history:
  - pass 1: F1-F3 Major, demonstrated (missing assertions for AC5, AC2 and AC4) → rewrite;
  - F4-F8 Minor → Vigilance;
  - pass 2: F1-F3 fixed, nothing new.

## Gate
- 2026-12-07 arbiter go (auto, test-plan gate round 2; round 1 = 4 corrections to IN75, IN78, IN81, IN82, applied)
- Contract: as written (user, Contract gate; re-clicked once for the record's base = main) + Kit release go
- Open questions 1-6 → the proposed answers, as written under `## Open questions` (arbiter round 1)
- Frozen cases to amend: none · Permission widening: none
