# Research: Next.js (App Router) addon, pass 1   (entry: docs/specs/nextjs-addon.md)
Token profile: economy

## Pattern to follow
- `addons/supabase` is the closest analogue: rules that override core (01-stack, 06-database), patterns, templates, a README (`## Install` :8, `## Wiring` :26, `## Files` :147, `## Traps` :189), and React/TS implied by its flag. `addons/fastapi` has the same README shape (:11, :35, :238, :262) plus guides/hooks.
- Installer wiring of an addon (install.sh):
  - vars :38-40 and parser :44-54 (`--supabase` :49, `--fastapi` :50, unknown option → exit 1 :52);
  - usage :5-7;
  - implication `$WITH_SUPABASE && WITH_REACT_TS=true` :59 (it must come before INSTALL_PROFILE :800-804);
  - `addon_marker` :154-159, a `case` returning `.claude/skills/patterns/<NAME>-ADDON.md`;
  - `ADDONS_BEFORE` loop :794-797, hardcoded `supabase fastapi`;
  - addon copy blocks :842-857 (supabase) and :859-897 (fastapi);
  - `resolve_prompt_winners`/`flush_prompts`/`write_manifest`/`seed_overlays` :898-899;
  - `wire_supabase` :900 / `wire_fastapi` :901;
  - closing message ~:1000-1015 naming each marker.
- Rule override: `copy_override` install.sh:230-239. It replaces only a file this run installed, else falls back to `copy_file` → `.new`. Supabase uses it at :843-844 for 01 and 06.

## Wiring points
- `project_config.py`:
  - `ADDON_DIRS` :68 (`supabase: ("supabase",)`, `fastapi: ("app","alembic")`);
  - `wire()` :479-511, which special-cases supabase only (`SUPABASE_CLIENT` :476).
- `.claude/project.json`:
  - `data_client` :7-13: module `lib/client`, own_path `lib/client.ts`, composition_roots `main.tsx` and `routes/__root.tsx`;
  - `protected_dirs` (no `app`), `server_roots: []`, `app_roots: []`.
- kit-doctor:
  - `check_data_client` kit-doctor.py:220-240 compares 01-stack's "Where does the client live?" row to `own_path`;
  - `check_composition_roots` :319-335 compares 02's composition-root line to `composition_roots`.
- Rules budget: `test-rules-floor.sh`.
  - CORE_CEILING 520 (:4).
  - Each `addons/*/rules/*.md` needs line 1 `<!-- budget: N lines · addon +(N-core) · /kit:doctor rules-budget -->`.
  - Core budgets: 01 = 45, 02 = 72, 04 = 22. Supabase precedent: 01 = `150 · addon +105`.
- Doc lists naming addons:
  - README.md:172-187;
  - docs/ADAPTATION.md:331-335;
  - docs/Claude_Workflows.md:546-573;
  - install.sh usage :5-7.
- Contracts: test-workflow-contracts.sh globs `addons/*/…` (:1049, :1097, :1269-1280) pick a new addon up generically.

## Reusable
- `copy_override`, `prompt_source` (install.sh:142-152), `addon_marker`, `resolve_prompt_winners`, and the `wire()` structure in project_config.py.
- test-install.sh cases to copy:
  - IN56/IN57/IN58, re-install with no flag keeps the addon (:951-971);
  - IN34, INSTALL_PROFILE (:732-736);
  - IN13, addon combinations (:519-528).
- Core rules 03, 05, 06, 08, 09 and 11 stay valid for Next. No override is needed for 03 (the React Compiler memo rule applies) [explorer §4].

## Blast radius
- Core coupling the 01/02/04 overrides replace:
  - 01-stack.md:7 (Vite 8), :11 (TanStack Router), :20 (Vite Node floor);
  - 02-architecture.md:6-8, :35 (`src/main.tsx`, `src/routes/__root.tsx`), and the Backend section "Server roots: none";
  - 04-state.md, the table row "Server data → TanStack Query", which inverts under RSC-first.
- Core files that keep SPA assumptions an installed Next project will still read. They are cited, not changed, in pass 1:
  - templates: page.md:12/:25/:102, lib-core.md:244, tooling-config.md:14-35 (vite.config), ci.md:44/:122/:195/:264 (`VITE_`);
  - patterns: url-state.md:9/:32/:67, react-query.md:409, msw.md and tests.md (Vitest imports);
  - 05-testing.md coverage exclusions, 08-feedback.md (Query states);
  - the project-rules router (SKILL.md:12-19), which has no App Router row.
- Hooks with SPA assumptions, listed for pass 2:
  - `enforce-architecture.py:169,202-205` ignores any path without `src/`, so a root `app/` is not enforced;
  - TDD matcher: `hook-lib.sh:378-381`, `tdd-require-red.sh:60-69`;
  - `english-comments.py:108` (`routeTree.gen.tsx`);
  - `auto-approve-config.sh:91-92` (vite/vitest config, no `next.config`);
  - `hook-guarded.sh:203-217`.

## Live DB state
n/a (kit code, no database).

## External surface
`docs/research-cache/nextjs.md`, volatile, checked 2026-12-07.
- [fetched] Next.js 16.5.1 is stable, with Node >=20.9 and a React peer range `^18.2 || ^19`.
  - The App Router is the default, and Turbopack is the default for dev and build.
  - Pages Router status: not found in the docs read.
- [fetched] Server/client boundary:
  - `"use client"` marks the boundary. A Server Component can import a Client Component; the reverse only via `children` or props.
  - Props that cross must be serializable.
  - `server-only` gives a build error on a client import.
  - Only `NEXT_PUBLIC_*` reaches the client bundle.
- [fetched, promoted to settled.md] Behaviour changes in 16:
  - `fetch` is not cached by default; `'use cache'` with `cacheComponents`;
  - `revalidateTag(tag, profile)` takes 2 args, and there is `updateTag`;
  - async `cookies()`/`headers()`/`params`/`searchParams`;
  - `next lint` is removed;
  - Turbopack is the default bundler;
  - async Server Components cannot be unit-tested with Vitest (→ E2E).
- [fetched] Server Actions:
  - `'use server'`, POST only, cannot be defined in a Client Component;
  - each one is a public endpoint, so it must check auth itself;
  - expected errors are returned as values, `useActionState` gives `[state, formAction, pending]`;
  - uncaught errors go to `error.tsx`, a Client Component;
  - revalidate before `redirect()`, because `redirect` throws.
- [fetched] TanStack Query v5 with the App Router:
  - a `'use client'` providers file; `getQueryClient()` returns a new client per request on the server and a singleton in the browser;
  - prefetch in a Server Component, then `<HydrationBoundary state={dehydrate(qc)}>`;
  - never use a Server Action as a `queryFn`.
- [fetched] Vitest guide: jsdom, plugin-react, vite-tsconfig-paths.
- Not settled: the exact `server-only` error text, the Data Security guide's input-validation advice, and whether `queryClient.query` is real v5 API (use `prefetchQuery`).

## Écarts avec la vue
- majeur — "rules/02-architecture.md … racines de composition serveur" → 02 and `project.json` are twins, checked by `kit-doctor` (`check_composition_roots` kit-doctor.py:319-335, `check_data_client` :220-240). Only supabase gets a `project.json` rewrite (`wire()` project_config.py:479-511). An override of 01/02 that leaves `project.json` alone fails criterion 5 ("kit-doctor no divergence"). Pass 1 therefore has to touch `project_config.py` (kit code) as well, which is not in the view.
- majeur — "`app/` (routes)" → `app` is already FastAPI's protected and server dir (`ADDON_DIRS` project_config.py:68, `fastapi.module_root` in project.json). A Next `app/` added to `protected_dirs` changes which folders are guarded (rights), and it collides when both addons are installed.
- mineur — "docs/research-cache/ (+) un fichier Next.js" → already written during this research (`docs/research-cache/nextjs.md`), plus six rows in `settled.md:58-63`. Only `settled.md` reaches a target (install.sh:820); `nextjs.md` does not, the same as supabase.md and fastapi.md.
- mineur — the view omits the doc lists that name addons: README.md:172-187, docs/ADAPTATION.md:331-335, docs/Claude_Workflows.md:546-573.
- mineur — "Comment tu testes 1" (`--nextjs` installs) → today `--nextjs` is an unknown option (install.sh:52, exit 1), which is expected before the pass.

## Traps (points of vigilance for the review)
- `ADDONS_BEFORE` (install.sh:795) and `addon_marker` (:157-158) are hardcoded for two addons. Forgetting `nextjs` in either loses the keep-on-re-install (criterion 3) silently.
- The `WITH_NEXTJS → WITH_REACT_TS` implication must sit next to :59, before INSTALL_PROFILE (:800-804), or the profile is written `core`.
- Each override rule needs its `addon +N` header (test-rules-floor.sh). A dated fact table inside a rule fails `check_settled_ledger` (kit-doctor.py:1434-1466): facts stay in settled.md.
- The 01/02 overrides and project.json must change together (data client row ↔ `own_path`, composition roots ↔ `composition_roots`), or the doctor diverges.
- The overrides drift from core silently (supabase 01-stack.md:4-6 warns about it). Nothing but review keeps them in step.
- Addon patterns must not cite a `.claude/**` path that does not exist in a target. `check_shipped_paths` (kit-doctor.py:1166-1201) flags it, except names matching ADDON_PATH_HINTS (:1015).
- The rules must state the Next 16 facts that bite: async request APIs, `revalidateTag` with 2 args, `fetch` uncached, async RSC → E2E (not Vitest), and a Server Action is a public endpoint (auth + validation inside).
- Never put the data client in a Client Component: `server-only` on the client module is the barrier the rules must name.
- `--nextjs` combined with `--supabase` (two 01-stack overrides, last writer wins) or with `--fastapi` (the `app` collision) is OUT of scope. The installer must not produce a silently mixed result.
- `enforce-architecture.py` does not see `app/` (pass 2). The README must say the data-client boundary is not yet enforced by hooks for `app/`.

## Open questions
1. Must pass 1 make `kit-doctor` agree on a Next project by teaching `project_config.py wire()` a `nextjs` case? That case would set `data_client.own_path` (e.g. `src/lib/client.ts` with `server-only`) and `composition_roots` (`app/layout.tsx`). Or should criterion 5 be relaxed to "no divergence except the documented manual twins", with project.json left to the user, as in fastapi? Proposed: the wire case, since criterion 5 asks for it.
2. Which directories does `nextjs` protect (`ADDON_DIRS`)? Proposed: `("app",)`. This is a rights change: `app/` becomes a protected dir for recursive deletes.
3. `--nextjs` with `--supabase` or `--fastapi`: refuse (exit 1 with a message that names the later pass), or allow and let the last writer win? Proposed: refuse both combinations in pass 1.
4. Rules 05 (testing) and 08 (feedback) keep SPA wording (Vitest-only, Query states). Override them in pass 1, or cover them in the addon patterns (async RSC → E2E; `loading.tsx`/`error.tsx`) and leave 05 and 08 core? Proposed: patterns only, with no 05/08 override, to keep the overridden surface small.
5. Update the three doc lists that name addons (README, ADAPTATION, Claude_Workflows) in pass 1? Proposed: yes, one line each.
6. Should `nextjs.md` ship to targets? Proposed: no, as with supabase.md and fastapi.md. The rules cite the facts that bite, and settled.md carries the rows.
