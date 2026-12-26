# Research: core-patterns-fixes   (entry: docs/specs/core-patterns-fixes.md)
Token profile: critical

SK = `.claude/skills`. "Executed" = run on 2026-12-24 in the throwaway app (scratchpad `coreproof/`, versions in Live state).

## Pattern to follow
- Session: `addons/supabase/skills/patterns/supabase-client.md:181-240` already has the `cancelled` + `eventLanded` provider and
  `subscribeToAuthState(onChange: (session) => void): () => void` (:164-170). The core copies that shape, single argument included.
- Parse then map: SK/patterns/react-query.md:283-292 (realtime `safeParse`, log, map).
- Suites: the FA and LC blocks of `test-workflow-contracts.sh` (`pk`, `has`, `lacks`, `has_in`, `in_order`, `section`; closing line per
  block, before the final echo; here-strings, never a pipe into `grep -q`).
- Proof: `docs/work/fastapi-patterns-security/proof.md` (snippets taken as written, stubs listed, what is not proved listed).

## Verdict per finding (today's text)
| ID | Verdict | Evidence and smallest fix |
| --- | --- | --- |
| P-02 | confirmed | SK/patterns/context.md:66-82 one `getSession()` on mount. Executed: a guard re-runs only after `router.invalidate()` |
| P-03 | confirmed | guards.md:230-231 false claim; `handleAuthRedirect`, `hasPasswordResetTokens`, `redirectIfAuthenticated` never defined |
| C-03 | confirmed | `enforce-architecture.py:337-353`: a `"use client"` file importing a `.repository` is denied on Next. No addon file defines `src/lib/session`, used as `getSessionUser()` with `user.id` |
| C-07 | confirmed | SK/templates/feature.md:121-128 `String(row.id)` turns a missing column into `"undefined"`; split variant (:248-254, :311-325) unparsed too; same in supabase-client.md:92-120 |
| T-01 | confirmed | tooling-config.md:26 `react({ babel })` is ignored by plugin-react 6; no core install line for the compiler. Executed: the preset setup compiles in `vite build`, not under Vitest |
| T-02 | confirmed | tooling-config.md:176, guides/review/ui.md:33-35; the lint rule is off and blind to an icon component |
| T-05 | partly | simple variant only, feature.md:152; the split one (:363-364) is right. Reverse defect: simple `updateFeature` :184 returns `db_error` for a missing row |
| T-06 | confirmed | no core text gives a `"lint"` script; ship.md:37, ci.md:42 and ci.yml:82-89 claim the flag. Only the Next addon has it |
| T-07 | confirmed | e2e-playwright/SKILL.md:122-126: `count()` before the data lands; `getByRole("row")` on a `<ul>` list counts 0 |
| T-08 | confirmed | SKILL.md:62 says ignored; `ensure_gitignore` (install.sh:704-766) has no entry; no guard hook knows the file |
| T-09 | confirmed | page.md:49,54. Executed: `/app` keeps `aria-current` on `/app/items`; exact + `includeSearch: false` fixes it |
| P-01, P-04 to P-07, P-13, P-15 to P-20, C-04 | confirmed | see the map in the plan's Files table |
| P-08 | confirmed, latent | tests.md:88 `restoreAllMocks` does not reset an automock (settled.md) |
| P-09 | confirmed | url-state.md:79-99 navigates per keystroke, the debounce is prose |
| P-10 | confirmed | Executed: a plain `string` compiles, a literal typo does not |
| P-11 | confirmed, limited | guards.md:52-53 accepts `/<TAB>/evil.example`, which `new URL` resolves to another origin. Executed: the router itself turns it into the in-app path `/evil.example`; the risk is any other consumer (`window.location`) |
| P-12 | confirmed | guards.md:192 `location.pathname` drops the filters |
| P-14 | confirmed | tests.md:14 uses `@testing-library/user-event`, absent from the install line (tooling-config.md:338) |
| N-02 | refuted at runtime | Executed: `navigate({ to: "/app/items?q=dev" })` keeps the query. `href` stays the documented form for a full path |

## New, found by execution
- **NEW-1**: `AuthGuard` (guards.md:174-195) does not compile: `to: LinkProps['to']` with `search: { returnTo }` is a type error.
- **NEW-2**: url-state.md:46-48 `.catch()` alone makes `search` required on every `Link` to the route; `.default().catch()` does not.
- **NEW-3**: `01-stack.md` says compiler bail-outs are red lint findings: `todo`, `syntax`, `invariant` are off in `recommended`.
- **NEW-4**: tooling-config.md:16-18 cites `01-stack.md` for a plugin-react-oxc note that is not there.

## Wiring points
- Router: no file calls `createRouter`; `main.tsx` and `src/routes/__root.tsx` are the composition roots (02-architecture.md).
- `useLogout` (zustand.md:178-199) clears the Query cache on success; the redirect order is prose. The Supabase provider also clears on
  identity change (supabase-client.md:226-231): the two must not contradict each other.
- `install.sh`: heredoc (26 entries) and reinstall loop (17), literal "26 chemins" at install.sh:1050 and test-install.sh:171.
- `install.sh:900` ships only `settled.md`; `copy_file` never overwrites (writes `.new`).

## Reusable
`toServiceError`, `serviceError`, `NON_RETRYABLE` (lib-core.md:177-216); `feedback.md` message map (:185-196); the test helpers above.

## Blast radius
- Session names used elsewhere: `useAuth` contract `{ userId, isAuthenticated, isLoading }` (zustand.md:218-225), `SessionReader`,
  `RouterContext`, `authRepository.getSession/signOut/subscribeToAuthState`. Login path is `/auth/login` in core, `/login` in Next.
- Node floor stated at: rules/01-stack.md:7, templates/ci.md:264-265, templates/github/ci.yml:53-58, templates/github/deploy.yml:170,
  addons/supabase/rules/01-stack.md:12,54, addons/nextjs/rules/01-stack.md:11 (20.9+, Next's own floor), addons/nextjs/github/ci.yml:45,
  addons/nextjs/skills/templates/ci.md:124, tooling-config.md:166. `node-version: '22'` resolves to the latest 22.
- Lint: bare `pnpm lint` must stay in ship.md, CI and settings (kit-doctor maps the bare form). An installed project with warnings
  goes red once its own script carries the flag; the kit never writes that package.json.

## Pins to keep
- test-workflow-contracts.sh: SKILL.md of project-rules `../patterns/motion.md`, `../patterns/gsap.md` (:81-82); tests.md `it('R1 `
  (:437); correctness.md `data_client.shared_dirs` (:1335); files importing `@/lib/client` name `data_client.module` (:1395-1400);
  no version number in motion.md, gsap.md, 01-stack.md (:105-107); e2e SKILL.md forbids the word `supabase` and `s3.` (:1046-1051).
- test-install.sh: IN54 byte-identical copies, IN83 no `result.ok` in Next files, IN92-94, tooling-config heading (:1298-1301).
- `test-rules-floor.sh`: rules total 518 of 520 lines; 01-stack.md 43 of 45. Rule edits stay line-neutral.

## Live DB state
n/a. Versions executed: react 19.3.1, router 1.172.1, vite 8.4.6, vitest 4.1.12, eslint 10.17.0, zod 4.6.7, typescript 6.0.3, Node 24.11.

## External surface
- React Compiler, Node engines, lint rules [fetched] → `docs/research-cache/react-compiler-vite.md`.
- Links, redirects, router context, `handleSubmit` (`isSubmitting` covers the returned promise; second argument is the event)
  [fetched] → `docs/research-cache/tanstack-router-v1.md`.
- Vitest mocks, React Query error type [cache 2026-08-19] → `settled.md`.

## Traps (points of vigilance for the review)
- An event that lands before the boot read must win; an unmounted provider ignores both.
- Guards read the repository, the UI reads the provider: after login and logout both must agree, and the router must be invalidated.
- The parse sits in the repository, before the mapper; the mapper stays typed and pure; the gateway returns what the client gave.
- A malformed row is not a user input error: its message and its retry must not say so. A retry re-reads the same row.
- One bad row must not silently disappear from a list, nor be logged with its content.
- Vitest runs uncompiled components: no text may claim that tests cover the compiler.
- `@babel/core` unpinned installs 8, whose Node floor is higher.
- The `.gitignore` entry must reach a project whose block already exists (reinstall loop), not only a fresh one.
- Core and addon copies of the same shape (session, repository, lint script) must agree.
- An edit of an e2e file must not name the backend vendor (suite pin).

## Open questions
1. The contract says Node 22.12+. ESLint 10 asks for 22.13+ on the 22 line: which floor?
2. Which error code for a malformed row: a shared code, `db_error`, or `validation_failed`?
3. Next variant of the session: who defines `src/lib/session`, and which login path does it use?
4. Password-reset detection in the protected route: define the helper in core, or drop the example?
