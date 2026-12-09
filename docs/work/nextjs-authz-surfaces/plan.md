# Plan: Next.js authz surfaces the ship audit misses   (entry: docs/specs/nextjs-authz-surfaces.md · research: docs/work/nextjs-authz-surfaces/research.md · design: n/a)
Token profile: critical
Base: 61cf94756cf273c917380fc6677f8042e22980b9

## Skips
- INTERFACE: SKIP. Kit code, no user surface.
- DB, backend, front, wiring: SKIP. One Python hook, its shell suite and two docs.
- test-writer: SKIP. Its guard refuses kit shell suites (lesson from nextjs-ci), so the main thread writes the cases. RED is still observed before GREEN.

## Write chain (sequential)
1. **RED.** Append cases A64-A86 to `.claude/hooks/test-audit-surface.sh`, after A63 and before the final echo, in the Test plan's order.
   - The suite exits at its first failure. Each defect is therefore fixed in its own GREEN sub-step, with a suite run before and after it. Every reproduction case is observed red at the run just before the sub-step that fixes it (Rerun protocol below).
   - First run, on the base script: A64 and A64.2 (the Vite invariance cases) must pass, and A65 must be the first red. A64 and A64.2 must pass at every run.
2. **GREEN, `.claude/hooks/kit-audit-surface.py`**, sub-steps in this order:
   - after 2.1a (the session-window read at :217 only), A65 goes green and the first red is A66;
   - after 2.1b (the other on-disk reads), A66 goes green and the first red is A67;
   - after 2.2, 2.3, 2.4a (the session, proxy and config paths) and 2.5, the first red is A79;
   - after 2.4b (the cache rule), the first red is A83;
   - after 2.4c (the widened names), the suite is green.

   Each observed red id is recorded in the handoff.
   - 2.1 `changed()` keeps the set of tracked names (repo-top relative). A new `disk_lines(path, tracked, next_install)` works as follows:
     - in a Next install (the marker exists), a tracked path is read from `git rev-parse --show-toplevel` joined with the path;
     - otherwise, and for every untracked path, it reads from the cwd, as today.

     It is used at the `"use server"` read (:146, already inside the Next gate) and at the session window (:217). The untracked read at :121 is unchanged. Without the marker every read is byte-for-byte today's (arbiter round 1, correction 1; Scope OUT governs).
   - 2.2 A new `project_path(path, tracked, prefix)` returns the project-relative path. For a tracked path it strips `git rev-parse --show-prefix`, or returns `None` when the path lies outside the project. An untracked path is returned unchanged.
     - It is used only by the Next rules.
     - `server_roots` matching and the reason strings of the non-Next rules are untouched, so the Vite output is unchanged.
   - 2.3 Anchors: `("",)` plus `"<root>/"` for each `app_roots` entry of the config already loaded.
   - 2.4 `next_server_reason` keeps the first hit, in this order:
     - session helper: `src/lib/session.{ts,tsx,js,jsx}` under an anchor → `Next.js session helper: <path>`;
     - proxy: `{,src/}{proxy,middleware}.{ts,js}` under an anchor → `Next.js proxy: <path>`;
     - config: `next.config.{ts,js,mjs,cjs,mts,cts}` under an anchor → `Next.js config: <path>`;
     - server-action names, widened: `actions.{ts,tsx,js,jsx}` and `*.actions.{ts,tsx,js,jsx}`;
     - `NEXT_ROUTE` widened to `route.{ts,tsx,js,jsx}`;
     - `"use server"` on disk or in an added line, as today;
     - cache: an added non-comment line whose stripped text fully matches `USE_CACHE` = `^(['"])use cache(?:: (?:private|remote))?\1\s*;?$`, or whose text before its first `//` holds `unstable_cache(` (a trailing comment never arms) → `Next.js cache: <path>:<n>`.

     The skip rule is unchanged: `skipped_by_name` under `src/app/`, else `skipped`, applied to the project-relative path.
   - 2.5 Session from paths runs in a Next-gated loop before the trigger-line loop and independently of the authz early exit. The session helper and proxy paths of 2.4 set `session` to the same reason text. `setdefault` lets a trigger line never override it.
3. **Docs.**
   - `addons/nextjs/README.md` intro: one paragraph listing what arms `authz` under Next (Server Action and Route Handler files, `"use server"`, the session helper, proxy/middleware, `next.config.*`, `"use cache"`/`unstable_cache`) and what arms `session` (the session helper, proxy/middleware). It also says Server Component reads, repositories and gateways do not arm authz.
   - `.claude/commands/loop/ship.md:96-98`: the clause "`authz` for a path under a declared server root" becomes "`authz` for a path under a declared server root or, in a Next.js install, a Next server surface (`addons/nextjs/README.md`)". A48 must stay green.
4. **All gates.**
   - Every kit suite (test-audit-surface, test-workflow-contracts, test-install, test-kit-lint, test-kit-doctor, test-rules-floor, test-small-lane, test-attempts, test-gate-route, test-kit-track, test-pr-assets, test-pr-body, test-measure, test-hooks).
   - `kit-lint.sh` and `kit-doctor.py`.
   - Vite gate: A53 and A64 green, and no existing A1-A63 case edited.

## Parallel lots
none — fully sequential (one hook and its suite).

## Track isolation
- Worktree: none, single track, on `feat/nextjs-authz-surfaces` in the main tree.
- Shared foundations: none (no `src/lib`, router, lockfile or migration; kit code only).

## Files
- `.claude/hooks/kit-audit-surface.py` (~)
- `.claude/hooks/test-audit-surface.sh` (~) A64-A86
- `addons/nextjs/README.md` (~)
- `.claude/commands/loop/ship.md` (~) one clause
- `docs/research-cache/nextjs.md`, `docs/research-cache/settled.md` (~) research (already written)
- Permission widening: none.

## Contracts
- `select` JSON shape is unchanged: `{"surfaces": [{"surface", "reason"}], "reason"}`, in the order authz, session, input-output, with one reason per surface.
- New reason prefixes: `Next.js session helper: `, `Next.js proxy: `, `Next.js config: `, `Next.js cache: `. The existing `Next.js server surface: ` is kept for actions, routes and `"use server"`.
- Every new rule, and the repo-top read, runs only when `.claude/skills/patterns/NEXTJS-ADDON.md` exists in the cwd.

## Test plan (gate: the arbiter before EXECUTE)
All cases are in `.claude/hooks/test-audit-surface.sh` and use `next_repo`, `put`, `add`, `sel`, `surfaces`, `authz_on`/`authz_off` and `ok`. Expected values are literal.

Every fixture's contents are literal, and no added line (and no new file) contains a `SESSION_TRIGGERS`, `IO_TRIGGERS` or `PATH_WORDS` substring. The deliberate exception is A65's committed base lines: they hold `signOut`/`logout` so the window has an identifier. In particular, `currentUser` replaces `getSessionUser`, because `getSession` is a trigger. "Web project" means: `new_repo`, then `web/.claude/project.json` copied from `.claude/project.json`. A Next web project also has `web/.claude/skills/patterns/NEXTJS-ADDON.md`. Both are committed as the base, and `select` runs from `web/` as in A42.

The order matters: the suite exits at its first failure, so the case that must pass on the base comes first, then each reproduction in the order of its fix.
- A64 Vite invariance (no marker, green on the base and after). New files:
  - `src/lib/session.ts` (`export async function currentUser() {}`);
  - `src/proxy.ts` and `middleware.ts` (`export function proxy() {}`);
  - `next.config.ts` (`export default {};`);
  - `src/app/p/page.tsx` (`import x from "y";`, `"use cache";`);
  - `src/app/api/x/route.jsx` (`export async function GET() {}`);
  - `src/features/p/actions.js` (`export async function a() {}`);
  - `src/features/p/user.ts` (`const getUser = unstable_cache(async () => null);`);
  - `src/features/p/foo.actions.tsx` (`export async function a() {}`).

  Expected: `surfaces '[]'` and `.reason == "no server root touched, no trigger line added (9 files)"`.
- A64.2 Vite web project (no marker, green on the base and after). The same committed `web/src/auth.ts` and the same added `form.reset();` as A65, run from `web/` → `surfaces '[]'`. This pins Scope OUT for the subfolder read.
- A65 (F1, reproduces the session-window read, Next web project). Tracked `web/src/auth.ts` holds `export function signOut() {`, `  api.logout();`, `}`. Add the line `form.reset();`. Expected: `surfaces '["session"]'`, session reason == `` `reset` near `signOut` at web/src/auth.ts:4 ``. Red on the base: the window is read from the cwd, so it comes back empty.
- A66 (reproduces the on-disk `"use server"` read, Next web project). Tracked `web/src/features/p/mutations.ts` holds `"use server";`, `export async function save() {}`. Add `export async function remove() {}`. Expected: `authz_on`. Red on the base.
- A67 (reproduces the Major session-helper finding). New `src/lib/session.ts` (`export async function currentUser() {}`). Expected: `surfaces '["authz","session"]'`; authz reason == `Next.js session helper: src/lib/session.ts`, and the session reason is the same text.
- A68 tracked `src/lib/session.ts` (committed `export async function currentUser() {}`) changed (add `export const x = 1;`) → `surfaces '["authz","session"]'`.
- A69 Next web project, tracked `web/src/lib/session.ts` (committed `export async function currentUser() {}`) changed (add `export const x = 1;`) → `surfaces '["authz","session"]'`; authz reason == `Next.js session helper: web/src/lib/session.ts`.
- A70 `next_repo`, then `app_roots` set to `["frontend"]` in `.claude/project.json` with jq, then `rebase_here`. A new `frontend/src/lib/session.ts` (`export async function currentUser() {}`) creates the folder → `surfaces '["authz","session"]'`.
- A71 (F5) Next web project: a tracked repo-top `src/lib/session.ts` (committed `export async function currentUser() {}`), outside `web/`, changed (add `export const x = 1;`) → `surfaces '[]'`.
- A72 new `src/proxy.ts` (`export function proxy() {}`) → `surfaces '["authz","session"]'`, authz reason == `Next.js proxy: src/proxy.ts`.
- A73 new root `middleware.ts` (same body) → `surfaces '["authz","session"]'`.
- A74 (F3) new `src/middleware.ts` (same body) → `surfaces '["authz","session"]'`.
- A75 new `src/lib/proxy.ts` and `src/lib/session/index.ts` (`export const x = 1;`) → `surfaces '[]'`.
- A76 new `next.config.ts` (`export default {};`) → `surfaces '["authz"]'`, reason == `Next.js config: next.config.ts`.
- A77 new `next.config.mjs` (`export default {};`) → `surfaces '["authz"]'`.
- A78 (F3) new `next.config.js` (`module.exports = {};`) → `surfaces '["authz"]'`.
- A79 new `src/app/projects/page.tsx` (`import x from "y";`, `"use cache";`) → `authz_on`; reason == `Next.js cache: src/app/projects/page.tsx:2`.
- A80 tracked `src/app/projects/page.tsx` (`export default async function Page() {`, `  return null;`, `}`), add the line `'use cache: private'` → `authz_on`.
- A81 new `src/features/p/user.ts` (`const getUser = unstable_cache(async () => null);`) → `authz_on`.
- A82 (F4) new files, all expected to give `surfaces '[]'`:
  - `src/features/p/a.ts` with the line `// "use cache"`;
  - `src/x.test.ts` and `docs/x.ts`, each with `"use cache";`;
  - `src/y.ts` with `x(); // "use cache"`;
  - `src/z.ts` with `x(); // unstable_cache(`.
- A83 new `src/app/api/projects/route.jsx` (`export async function GET() {}`) → `authz_on`.
- A84 new `src/features/p/foo.actions.tsx` (`export async function a() {}`) → `authz_on`.
- A85 new `src/features/p/actions.js` (same body) → `authz_on`.
- A86 new `src/features/p/actions.jsx` (same body) → `authz_on`.

Rerun protocol: the suite is run once before GREEN and once after each sub-step of the write chain. The expected first red is A65 (base), then A66 (after 2.1a), A67 (after 2.1b), A79 (after 2.4a), A83 (after 2.4b), and none (after 2.4c). The reproduction cases A65, A66, A67, A79 and A83 are each observed red. The other new cases are fixed in the same sub-step as an earlier red, and they are additions the plan names, not reproductions. Any other first red stops EXECUTE.

## Plan critic
- pass 1: completeness 78 / quality 72. F1, F2 and F6 (Major) were rewritten.
- pass 2: completeness 92 / quality 87. F10, F11 and F12 (Minor) were folded in: the sub-steps are split and the trigger exception named.
- Surviving blockers: none.

## Open questions (research), proposed answers
- Q1: `proxy` and `middleware` are recognised as `.ts`/`.js`, both at the project root and in `src/`, anchored at the project or an app root. Decided by A72, A73, A74 and A75.
- Q2: tracked paths become project-relative by stripping `git rev-parse --show-prefix`, inside the Next rules only. The on-disk reads of tracked paths join `--show-toplevel` only in a Next install. `server_roots` matching is untouched. Decided by A64.2, A65, A66, A69 and A71.
- Q3: the config names are `next.config.{ts,js,mjs,cjs,mts,cts}`. Decided by A76, A77 and A78.
- Q4: the cache rule is a full-line `'use cache'` directive (with `: private` or `: remote`), or `unstable_cache(` before any `//`. Comments, test files, `.md`, `docs/` and `.claude/` never arm. Decided by A79-A82.
- Q5: the session helper path is exactly `src/lib/session.{ts,tsx,js,jsx}` under an anchor; `src/lib/session/index.ts` does not arm. Decided by A67, A68, A70 and A75.
- Q6: `addons/nextjs/README.md` gets one paragraph, and `ship.md:96-98` one clause (A48 stays green).

## Plan critic, open
- F7 (interpretation): should 2.1's repo-top reads be gated on the Next marker? The proposed ungated answer was refused by the arbiter in round 1: the spec's Objective says "In a `--nextjs` install" and Scope OUT says "any change for a Vite … project". The reads are now gated, and A64.2 pins the Vite output.

## Vigilance
- Tracked paths are repo-top relative and untracked ones cwd-relative: only tracked ones are converted (A65, A66, A69, and the untracked A67).
- Under `src/app`, `skipped_by_name` applies, so A60, A62 and A63 stay green.
- Path rules are anchored at the project root or an app root (A70, A75). A tracked path outside the project never arms (A71).
- `authz` stays a single reason, and a server-root hit still wins (A54). Session from a path does not depend on the authz early exit (A69).
- The cache directive must match the whole stripped line; comments and trailing comments never arm, `unstable_cache(` included (A82).
- Vite output is unchanged: every new rule and the repo-top read are gated on the marker (A53, A64, A64.2).
- A48 parses ship.md's skeleton.
- The reasons print paths as given today (repo-top for tracked files), so A69 expects `web/src/...`.
- A suite run that shows a first red other than the expected one stops EXECUTE (Rerun protocol).
- F3: `src/middleware.ts` and `next.config.js` are covered (A74, A78).
- F8: A64 asserts the empty-result reason too.
- F9: every fixture's contents are literal and trigger-free.

## Acceptance criteria (verbatim)
- [ ] In a `--nextjs` project, a diff that changes `src/lib/session.ts` makes `select` return `authz` and `session`, each with a reason naming the path.
- [ ] A diff that changes `src/middleware.ts` or `src/proxy.ts` returns `authz` and `session`; a diff that changes `next.config.ts` (or `.js`/`.mjs`) returns `authz`.
- [ ] A diff that adds a `"use cache"` line or an `unstable_cache(` call in a source file returns `authz`; the same text only in a comment, a test file or a skipped path does not.
- [ ] A diff that adds `src/app/**/route.jsx`, `*.actions.tsx` or `actions.js` returns `authz`.
- [ ] With the project in a subfolder of its git repository, a changed file holding a `"use server"` line on disk (not in the diff) returns `authz`, as it does at the repository root.
- [ ] A Vite project (no Next marker) gets exactly the same `select` output as before for every one of those diffs, and every existing kit suite stays green.

## Gate
- 2026-12-08: arbiter go (round 2). In round 1 the arbiter refused F7's ungated reads and returned 5 fixture corrections, all applied:
  - A65 runs in a Next web project;
  - A64.2 added;
  - the committed `session.ts` content made literal;
  - A70 set up through jq then `rebase_here`;
  - A64 extended to 9 files.
- Contract: as written (Contract gate, 2026-12-08). Kit release: go.
- Open questions Q1-Q6: the proposed answers were taken as printed (see `## Open questions`), with Q2 gated on the Next marker.
- Hors vue: none.
- Frozen cases: none.
- The test-writer is skipped (its guard refuses kit shell suites), so the main thread writes A64-A86.
- 2026-12-09: review ceiling reached (3/3). The user's go: a 4th round limited to N4 (route-review-3.json), with one security re-review on that diff only.

## Added cases (review round 1 fix batch)
- A87 (R4) `server/x.py` + `src/lib/session.ts` → `["authz","session"]`, session reason `Next.js session helper: src/lib/session.ts`.
- A88 (R1) `'use cache'` with a trailing `//` comment (user.ts) and with a `/* */` comment (page.tsx) → authz, reason `Next.js cache: src/app/projects/page.tsx:2`.
- A89 (R3) subfolder Next project, tracked `"use server"` file, `selweb` under `diff.relative=true` → `authz_on`.
- A90 (R2) A71's shape plus an untracked `web/src/lib/session.ts` → `["authz","session"]`.

## Added cases (review round 2 fix batch)
- A91 (N1) `web_repo next`, new untracked `web/server/x.py`, `selweb` → `authz_on`, reason `server root \`server\`: web/server/x.py`.
- A92 (N1) same file tracked (`rebase_here`, then add a line) → same authz and reason.
- A93 (N3) `web_repo next`, new untracked `web/shared/schemas/x.ts` (`export const S = z.object({ a: z.string() });`) → `["input-output"]`.
- A94 (N3) `web_repo next`, new untracked `web/docs/work/s/x.json` (`{"note": "localStorage.clear();"}`) → `[]`.
- A95 (N2) non-Next `web_repo`, `server_roots ["backend/app"]`, tracked `web/backend/app/routes.py` changed, `selweb` under `diff.relative=true` → `authz_on`.
- A96 (R1) `next_repo` holding only `src/features/p/user.ts` (`export const a = 1;`, `  'use cache'; // cached per user`) → authz, reason `Next.js cache: src/features/p/user.ts:2`.
- A97 (R3) A69's shape under `diff.relative=true` → `["authz","session"]`.
- A98 (R3) A66's shape (`"use server"` on disk, not in the hunk) under `diff.relative=true` → `authz_on`.

## Added cases (review round 3 fix batch)
- A99 (N4) `web_repo next`, tracked repo-top `packages/ui/Html.tsx` gaining `<div dangerouslySetInnerHTML={{ __html: x }} />` as line 2, `selweb` → `["input-output"]`, reason `` `dangerouslySetInnerHTML` at packages/ui/Html.tsx:2 ``.
