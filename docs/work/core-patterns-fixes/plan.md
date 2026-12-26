# Plan: core-patterns-fixes   (entry: docs/specs/core-patterns-fixes.md · research: docs/work/core-patterns-fixes/research.md · design: n/a)
Token profile: critical
Base: 784a5eda3535edbfc8e7c728baf2e2c49dcd56cb

## Pour toi (lecture 3 min)
Taille : grosse · Migration destructive : aucune migration

### Objectif
Les modèles React du kit marchent quand on les copie : une session qui suit la connexion et la déconnexion, des données de l'API
vérifiées, React Compiler vraiment actif, et des tests qui échouent quand la fonctionnalité est cassée.

### Ce que ça touche
~~~
LoopKit/
├── .claude/
│   ├── .tdd-unfrozen                         (+) puis (-) exceptions temporaires pour l'appli de preuve, supprimé avant le commit
│   ├── commands/audit/part.md                (~) bon fichier pour le vidage du cache
│   ├── guides/
│   │   ├── 00-project.md                     (~) ce que le lint ne voit pas de React Compiler
│   │   ├── 01-stack.md                       (~) ce que le lint ne voit pas de React Compiler
│   │   ├── 03-conventions.md                 (~) idem
│   │   └── review/
│   │       ├── correctness.md                (~) formulation valable aussi pour Next.js
│   │       └── ui.md                         (~) les boutons à icône seule sont vérifiés en review
│   ├── hooks/
│   │   ├── test-install.sh                   (~) cas de test
│   │   └── test-workflow-contracts.sh        (~) cas de test
│   ├── rules/
│   │   ├── 01-stack.md                       (~) Node 22.13 minimum
│   │   └── 02-architecture.md                (~) où vit la forme des lignes reçues
│   └── skills/
│       ├── e2e-playwright/SKILL.md           (~) exemple de filtre qui échoue vraiment
│       ├── patterns/
│       │   ├── context.md                    (~) session qui suit la connexion, routeur relancé
│       │   ├── feedback.md                   (~) message d'une réponse illisible
│       │   ├── forms.md                      (~) formulaire de connexion complet
│       │   ├── guards.md                     (~) gardes et redirection justes
│       │   ├── msw.md                        (~) chemin valable une fois installé
│       │   ├── react-query.md                (~) noms, chemin, détail désactivable
│       │   ├── tests.md                      (~) exemples qui passent
│       │   ├── url-state.md                  (~) recherche temporisée, liens sans filtre obligatoire
│       │   └── zustand.md                    (~) déconnexion
│       ├── project-rules/SKILL.md            (~) deux renvois manquants
│       └── templates/
│           ├── ci.md                         (~) Node 22.13
│           ├── feature.md                    (~) lignes vérifiées, bon code d'erreur
│           ├── fixtures.md                   (~) faux routeur complet
│           ├── lib-core.md                   (~) nouveau code d'erreur partagé
│           ├── page.md                       (~) un seul lien actif
│           └── tooling-config.md             (~) React Compiler, lint strict, dépendances
├── addons/
│   ├── fastapi/README.md                     (~) qui traduit un 404 en « élément introuvable »
│   ├── nextjs/
│   │   ├── README.md                         (~) un client de données par utilisateur
│   │   ├── skills/templates/nextjs-page.md   (~) mise en page racine avec l'utilisateur
│   │   ├── rules/01-stack.md                 (~) Node 22.13
│   │   ├── rules/02-architecture.md          (~) où vit la forme des lignes reçues
│   │   ├── skills/patterns/nextjs-query-hydration.md    (~) réponse illisible jamais redemandée
│   │   ├── skills/patterns/nextjs-server-components.md  (~) session fournie par le serveur
│   │   └── skills/templates/tooling-config.md           (~) ce que le lint ne voit pas
│   └── supabase/
│       ├── rules/01-stack.md                 (~) Node 22.13
│       └── skills/patterns/supabase-client.md  (~) lignes vérifiées, même contrat de session
├── docs/
│   ├── ADAPTATION.md                         (~) script de lint, dépendances
│   ├── product/backlog.md                    (~) ligne de la passe
│   ├── research-cache/impeccable.md          (~) note sur Node
│   ├── research-cache/react-compiler-vite.md (+) faits vérifiés
│   ├── research-cache/settled.md             (~) idem, en résumé
│   ├── research-cache/tanstack-router-v1.md  (+) faits vérifiés
│   ├── research-cache/testing-tooling.md     (~) réglage de lint corrigé
│   ├── specs/core-patterns-fixes.md          (+) le contrat
│   └── work/core-patterns-fixes/             (+) recherche, plan, preuve, suivi
├── install.sh                                (~) session et rapports de test ignorés par Git
└── templates/github/
    ├── ci.yml                                (~) Node 22.13
    └── deploy.yml                            (~) Node 22.13
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue : le kit n'a pas de base.

### Pourquoi chaque ajout
- Code d'erreur `invalid_response` : critère « une ligne mal formée donne une erreur ». Les codes actuels accusent l'utilisateur ou
  proposent de réessayer pour rien.
- Dépendance `@rolldown/plugin-babel` dans le modèle : critère « React Compiler a transformé un composant ».
- Alternative écartée : une option encore expérimentale de React Compiler, sans Babel.

### Comment tu testes
1. Dans un projet équipé d'une page de connexion faite avec ces modèles : connecte-toi puis déconnecte-toi sans recharger → tu
   arrives sur l'appli, puis sur la connexion, sans aller-retour.
2. Réinstalle le kit dans un projet, puis `git check-ignore e2e/.auth/user.json` → le fichier est ignoré.

## Skips
- DB, backend: NONE per the spec. INTERFACE: no UI in this repo.
- TDD layers: no `utils`/`mapper`/`repository` file in this repo; the cycle is suite case red, then text.

## Write chain (sequential)
1. Suite cases: block CP1-CP14 in `test-workflow-contracts.sh`, IN104-IN105 in `test-install.sh`. Seen red.
2. `install.sh` → IN cases green.
3. `.claude/.tdd-unfrozen` lines for the scratch copies. Session blocks (`context.md`, `guards.md`) then V2 and V3 at once in the proof app
   (a prototype of both already passes there, 2026-12-24, `src/session/`; without the remount the direct A to B case is red). Then the rest of lot A, lots B and C → CP cases green one by one.
4. Proof app: V1, V4-V10 on copies compared with the corrected blocks; every fix goes back to the text, never to the copy only.
5. `proof.md`, `.claude/.tdd-unfrozen` deleted, then touched suites, kit-lint, `/kit:doctor`.

## Parallel lots (inside this track, same tree)
| Lot | Files owned | Depends on |
| --- | --- | --- |
| A session, rows | context, guards, zustand, forms, tests, fixtures, url-state, react-query, msw, feedback, lib-core, feature, both 02-architecture rules, supabase-client, nextjs-server-components, nextjs-query-hydration, project-rules, audit/part | 1 |
| B tooling | both tooling-config, ci.md, ci.yml, deploy.yml, the three 01-stack rules, guides/00-project, guides/01-stack, guides/03-conventions, impeccable, ADAPTATION | 1 |
| C page, e2e, review | page, e2e SKILL, review/ui, review/correctness | 1 |

## Track isolation
- Worktree: none, single track, branch `feat/core-patterns-fixes`.
- Shared foundations touched: none of an application; the kit's own templates.

## Files
| Path | Create/Edit | Role |
| --- | --- | --- |
| .claude/guides/01-stack.md | Edit | NEW-3 |
| .claude/guides/03-conventions.md | Edit | NEW-3 |
| .claude/rules/02-architecture.md | Edit | row type owner, line-neutral |
| .claude/skills/templates/fixtures.md | Edit | router mock |
| .claude/commands/audit/part.md | Edit | file that holds the cache clear |
| .claude/guides/00-project.md | Edit | NEW-3 |
| .claude/.tdd-unfrozen | Create, then delete before the commit | proof app paths |
| addons/nextjs/rules/02-architecture.md | Edit | row type owner, line-neutral |
| addons/nextjs/skills/patterns/nextjs-query-hydration.md | Edit | `invalid_response` |
| addons/nextjs/skills/templates/tooling-config.md | Edit | NEW-3 |
| docs/research-cache/impeccable.md | Edit | Node floor note |
| .claude/guides/review/correctness.md | Edit | C-04 |
| .claude/guides/review/ui.md | Edit | T-02 |
| .claude/hooks/test-install.sh | Edit | IN104, IN105, path count |
| .claude/hooks/test-workflow-contracts.sh | Edit | CP1-CP14 |
| .claude/rules/01-stack.md | Edit | T-01, NEW-3, line-neutral |
| .claude/skills/e2e-playwright/SKILL.md | Edit | T-07, T-08 |
| .claude/skills/patterns/context.md | Edit | P-02, P-04, C-03 pointer |
| .claude/skills/patterns/feedback.md | Edit | C-07 message, P-18 |
| .claude/skills/patterns/forms.md | Edit | P-05, P-13, P-16 |
| .claude/skills/patterns/guards.md | Edit | P-03, P-04, P-10, P-11, P-12, N-02, NEW-1 |
| .claude/skills/patterns/msw.md | Edit | P-20 |
| .claude/skills/patterns/react-query.md | Edit | P-10 twin, P-17, P-20, logout note |
| .claude/skills/patterns/tests.md | Edit | P-05, P-08, P-14, malformed row case |
| .claude/skills/patterns/url-state.md | Edit | P-07, P-09, NEW-2 |
| .claude/skills/patterns/zustand.md | Edit | P-15, logout |
| .claude/skills/project-rules/SKILL.md | Edit | P-01 |
| .claude/skills/templates/ci.md | Edit | Node floor |
| .claude/skills/templates/feature.md | Edit | C-07, T-05 |
| .claude/skills/templates/lib-core.md | Edit | `invalid_response`, P-06, P-18 |
| .claude/skills/templates/page.md | Edit | T-09 |
| .claude/skills/templates/tooling-config.md | Edit | T-01, T-02, T-06, P-14, NEW-4 |
| addons/fastapi/README.md | Edit | review 1, H2 |
| addons/nextjs/README.md | Edit | review 1, C1 |
| addons/nextjs/skills/templates/nextjs-page.md | Edit | review 1, H1 |
| addons/nextjs/rules/01-stack.md | Edit | Node floor |
| addons/nextjs/skills/patterns/nextjs-server-components.md | Edit | C-03 |
| addons/supabase/rules/01-stack.md | Edit | Node floor, compiler text |
| addons/supabase/skills/patterns/supabase-client.md | Edit | C-07 twin, session contract |
| docs/ADAPTATION.md | Edit | T-06, P-14 |
| docs/product/backlog.md | Edit | board line (carries the loop-commands-fixes SHIPPED edit) |
| docs/research-cache/react-compiler-vite.md | Create | written by research |
| docs/research-cache/settled.md | Edit | written by research |
| docs/research-cache/tanstack-router-v1.md | Create | written by research |
| docs/research-cache/testing-tooling.md | Edit | lint setting corrected by the proof app |
| docs/specs/core-patterns-fixes.md | Create | contract |
| docs/work/core-patterns-fixes/ | Create | research, plan, proof, route files |
| install.sh | Edit | T-08, P-19 |
| templates/github/ci.yml | Edit | Node floor |
| templates/github/deploy.yml | Edit | Node floor |

Permission widening: none

## Contracts
1. **Session, core** (`context.md`). A short `auth.repository.ts` block names what the provider needs: `getSession(): Promise<Result<Session
   | null>>`, `subscribeToAuthState(onChange: (session: Session | null) => void): () => void`, and `signIn`/`signOut` that notify the
   subscribers after the call succeeded, for a backend whose client emits no event (one that emits: subscribe to it, as the Supabase
   addon does). `Session` is `{ userId: string }`. The provider has the Supabase shape: `cancelled`, `eventLanded`, `cachedUser` ref.
   **The provider is the one owner of `queryClient.clear()`**: on every event whose user differs from `cachedUser`. In the same update it
   increments an `identity` counter used as the `key` of a `Fragment` around `children`: `clear()` does not detach mounted observers, so
   the tree is remounted and no row of the previous user stays on screen. The boot read never remounts. Store resets on logout sit in
   `useLogout`'s own options, never in a `mutate()` callback, which the remount would drop. Order: clear, state commit with
   remount, guard re-run; the price is a loading state, and one refused request on logout. `useLogout` no longer clears;
   `zustand.md:189-199`, `react-query.md:150`, `context.md:50-52` and `supabase-client.md:224-226` are rewritten to say this.
   `useAuth()` still returns `{ userId, isAuthenticated, isLoading }`. A failed boot read means "signed out for the UI" until the next
   event; it triggers no redirect.
   **Amended by review 1** (S4, M2, S6, U1). Store resets leave `useLogout` for the provider: a required `onUserChange` prop, called next to
   `clear()`; `useLogout` takes no parameter. `cachedUser` starts `undefined` (unknown), stays so after a failed boot read, and the
   tree is remounted unless the previous user was a known guest (`null`). The wiring passes one `resetUserStores`; the Next `Providers`
   calls it when `userId` changes. `signIn`: failed call → `network_error`, refused credentials → `invalid_credentials`, with its French line.
   From a known guest nothing remounts, so the provider calls `resetQueries()` there instead of `clear()`: mounted queries refetch
   (found by the proof app). A user-scoped store is never persisted without its owner's `userId`.
2. **Router** (`guards.md`). `src/main.tsx` shows `createRouter({ routeTree, context: { auth: authRepository, queryClient } })`, the
   `Register` declaration, and `<AppProviders onAuthEvent={…router.invalidate()}>` around `<RouterProvider>`. The provider calls
   `onAuthEvent` in an effect after **each auth event** has been committed: same user, first settled value or not. It is
   never keyed on a change of `userId`, and goes through `useEffectEvent`, so a new arrow from the parent does not fire it. Guards re-run,
   so login and logout each redirect with no manual navigate. `useLoginRedirect` is removed: `handleAuthRedirect` on the login route is
   the one mechanism. A same-user event (token refresh) re-runs the guards and every active loader; the page stays mounted. A guard
   whose session read fails sends to the login page, with `returnTo`: stated in the note.
3. **Guards: only `beforeLoad` redirects.** `requireAuth(context, location)` unchanged; its note says it only checks that a session
   exists, and that expiry and e-mail confirmation belong to the repository and the server. `handleAuthRedirect(context, search: {
   returnTo?: string }): Promise<void>` throws `redirect({ href: safeRedirectTarget(returnTo, "/app"), replace: true })` when a session exists.
   The password-reset lines and the two other undefined helper names go. `AuthGuard` and `GuestGuard` hide a part of the page: they
   render `fallback` (default `null`) and never navigate, so a provider and a repository that disagree cannot send the user back and
   forth. While `isLoading`, both render the loading `<State>`. The login form is never wrapped in `GuestGuard`: a stale provider would
   hide it. `supabase-client.md:239-240` ("would bounce") is rewritten. `redirectTo` goes with the `Navigate`, which removes NEW-1, P-10
   and P-12 at the source.
4. **Redirect check.** `isValidInternalRedirect`: a string starting with `/`, which `URL.canParse` accepts, whose `new URL(value, BASE)` keeps
   `BASE`'s origin (`BASE` a fixed reserved origin), and whose resolved pathname starts neither with `//` nor with `/auth/` (a useless hop through the login
   page). After a logout, `returnTo` is the page that was left: the next user lands there and the server decides what they see.
5. **Rows** (`feature.md`, both variants). `types/schemas.ts` holds `featureRowSchema` (Zod, dates as `z.iso.datetime({ offset: true })`) and
   `FeatureRow = z.infer<…>`; it is not in the gateway, whose automock would replace it. The `*.gateway.ts` row of `02-architecture.md`
   and of its Next copy says so, line-neutral. The gateway returns `GatewayResponse<unknown>`. The repository runs `safeParse` before the
   mapper: failure → `err(serviceError("invalid_response", "<what> has an unexpected shape", parsed.error))`; one bad row fails the whole list.
   Create and update return the same code: the write happened, so the message asks to reload, not to retry. The mapper keeps its
   typed input. `invalid_response` is an eighth canonical code, never retried in the core set **nor in the Next one**
   (`nextjs-query-hydration.md`), with its French line: « La réponse du serveur est illisible. Rechargez la page. ». The log holds Zod's issue
   paths, never a value of the row.
6. **T-05.** Simple variant: `getFeature` failed call → `db_error`, no row → `not_found`; `updateFeature` no row → `not_found`.
7. **Compiler** (`tooling-config.md`). `plugins: [react(), babel({ presets: [reactCompilerPreset()] })]`, install line `@rolldown/plugin-babel
   @babel/core@^7.29.0 babel-plugin-react-compiler @types/babel__core`, how to see `react/compiler-runtime` in an unminified build, and one
   sentence: Vitest runs uncompiled components. "Some bail-outs are silent" in the core, Next and Supabase `01-stack.md`, `guides/00-project.md`,
   `guides/01-stack.md`, `guides/03-conventions.md`, `templates/ci.md` and the Next `tooling-config.md`.
8. **Node 22.13+** at every floor listed in research, and in the note of `docs/research-cache/impeccable.md`. Next: "Node 22.13+ (ESLint 10)".
   Workflows: `node-version: '22'` stays (latest 22), comments change. Texts that quote a package's own range stay.
9. **Lint.** `"lint": "eslint . --max-warnings=0"` in tooling-config and ADAPTATION; ship, CI and hooks keep the bare `pnpm lint`.
10. **T-02.** The icon-only row moves to "Not caught"; `ui.md` lists it as owned by the review, Major.
11. **e2e.** Rows are the `listitem`s of the results region. The example first waits for a row that does **not** match the filter
    (without one, the test proves nothing and fails), filters, then polls in one read that at least one row is left and that every
    row matches. An empty list during loading passes neither half.
12. **Installer.** Three lines in both lists: `**/e2e/.auth/`, `**/playwright-report/`, `**/test-results/`; "29 chemins". `gsap.md` and `motion.md`
    caches shipped through `copy_file`.
13. **Next session** (`nextjs-server-components.md`). `src/lib/session.ts` signature `getSessionUser(): Promise<{ id: string } | null>` stated as the
    project's own; the root layout awaits it and passes `userId` to the `"use client"` `Providers`, which derives the auth value from the
    prop (`isLoading` false, no state). **One query client per user, nothing to clear**: `getBrowserQueryClient(userId)` in
    `nextjs-query-hydration.md` makes a new client when the user differs, and `QueryClientProvider` takes `key={userId ?? "guest"}`, so the
    observers follow. On the server, a fresh client per call, before the browser slot is read. `getQueryClient` keeps its export (pin
    IN83) for Server Components only and loses its browser branch; `addons/nextjs/README.md:60` and `tooling-config.md:218` stay true. A Server Action that signs in or out ends with `redirect`; that
    the root layout then renders again, and that awaiting the session there makes every route dynamic, are listed as not proved in
    `proof.md` and the cost is said in the pattern. Login path stays `/login` there. `context.md` points to it in one line.
14. **Supabase.** `itemRowSchema` is tied to the generated type both ways, no row type re-declared by hand: `satisfies z.ZodType<ItemRow>` catches a
    missing column or another type, and parsing `rows satisfies z.infer<typeof itemRowSchema>[]` catches a column that became wider
    (nullable). The gateway keeps its `ItemRow[]` and its throw; `getItems` parses before it maps, failure → `invalid_response`.
    The auth block names the core contract it implements and takes `onAuthEvent`; its false quotation of `02-architecture.md` is
    replaced by the file that says it.
15. **Minors**: `url-state.md` exports the schema, `.default().catch()` on each field, debounced input block; `tests.md` `resetAllMocks`, form test
    aligned on the form (labels, « Se connecter »); `forms.md` password field, `Promise<void>`, `handleSubmit((d) => onSubmit(d))`, schema from
    `types/schemas.ts`; `react-query.md` `useItemName` takes `enabled`, defined key factory names only, addon file names as installed;
    `lib-core.md` JSDoc within 10 lines and one line "drop the snippet comments when you copy"; `correctness.md` neutral wording;
    two router rows; `user-event` and `@testing-library/react` in the install line; the router mock of `fixtures.md` returns `href`.
16. **Proof app.** Files are written with Write from the corrected blocks; a small read-only script compares each one with its block and
    lists every difference (only the stubs named in `proof.md` are allowed). The TDD guard cannot observe a red outside this repo, so
    the app's `services`, `mapper`, `repository` and `utils` copies **and their test copies** need `.claude/.tdd-unfrozen` lines (exact scratch
    paths), approved by the user. The file did not exist before this pass: it is deleted before the commit.

## Test plan (gate — validated by the user before EXECUTE)

### Kit suites (red first)
#### .claude/hooks/test-workflow-contracts.sh
- [ ] CP1 the session provider, core and Supabase, subscribes, holds both flags, clears the cache, remounts on identity, and unsubscribes;
      the repository block defines the functions; no other text clears on logout or asks to clear after a navigate (P-02)
- [ ] CP2 `main.tsx` creates the router with its context and invalidates it on each auth event; no `useLoginRedirect` left (P-02, P-04)
- [ ] CP3 every helper `guards.md` imports from `route-utils` is defined there; the false claims are gone; no guard component
      navigates, and the Supabase file no longer says one bounces (P-03)
- [ ] CP4 the Next provider block, written to a Next fixture, is accepted by `enforce-architecture.py`; the core one, marked
      `"use client"`, is denied there; the Next one has one query client per user, keyed,
      and returns a new one on the server before it reads the browser slot (C-03)
- [ ] CP5 each repository example parses before it maps, in `feature.md` twice and in the Supabase client; both architecture rules name
      the owner of the row type (C-07)
- [ ] CP6 a failed read gives `db_error`, a missing row `not_found` or `feature_not_found`, in both variants (T-05)
- [ ] CP7 `invalid_response` is in the code union, both non-retryable sets (core and Next) and the message table (C-07)
- [ ] CP8 the compiler goes through the preset, Babel 7 is pinned, `react({ babel` appears nowhere (T-01)
- [ ] CP9 no floor statement of the files in contract 8 names 20.x or 22.12; quoted package ranges are not matched (T-01)
- [ ] CP10 the lint script carries `--max-warnings=0`, and ship and CI keep the bare command (T-06)
- [ ] CP11 no text says that lint catches an icon-only button; the review checklist does (T-02)
- [ ] CP12 the filter example waits for a row that does not match, then polls once: at least one row, and all match (T-07)
- [ ] CP13 `/app` is exact and ignores the search; no redundant `activeProps` (T-09)
- [ ] CP14 one needle per Minor of contract 15, plus P-10, P-11, P-12, NEW-1 to NEW-4; NEW-3 on every file contract 7 names
- [ ] CP15 (added in EXECUTE, from the proof app) the lint block asks for no type information, `renderWithProviders` keeps its type, the
      `/app/items` route imports its page, its schema test is ignored by the route generator, copied blocks drop their comments
#### .claude/hooks/test-install.sh
- [ ] IN104 on a new `.gitignore`, an existing one, and one with an old block: `git check-ignore` accepts the session file and the reports, once each (T-08)
- [ ] IN105 the two animation caches arrive when absent; an existing one is left untouched (P-19)

### Throwaway app (executed once, outside the repo, recorded in proof.md)
- [ ] V1 typecheck, lint with zero warnings, build, tests on the extracted snippets
- [ ] V2 session, each with the page reached and a finite history of locations, run first because it proves the design:
      login then logout without reload · event before the boot read · unmount · A, logout, then B: none of A's rows ·
      A directly to B with a mounted list that does not read `useAuth` · same-user event: same URL, page not remounted, rows cached · a
      new `onAuthEvent` arrow fires nothing · login form visible with a stale provider · session expired
      without an event, same user signs in again and reaches `returnTo` · boot read held pending, login reaches `/app` · failed boot read
      with a valid session · expired session with a stale provider
- [ ] V3 redirect: same origin with filters kept; `//`, `/\`, tab, newline, scheme, `/.//evil.example`, the unparseable
      `/\[`, `/auth/login` and `/app/../auth/login` refused
- [ ] V4 rows: valid (dates in `Z` and `+00:00`), missing column, wrong type, bad date, no row, failed query, one bad row in a list,
      malformed row after a create; no retry on `invalid_response`; a marker value placed in the row is absent from the log
- [ ] V5 the unminified build holds a compiled component; with the old config it does not
- [ ] V6 one added warning makes `pnpm lint` exit non-zero
- [ ] V7 the filter spec in a real browser: green with the feature, red when the filter does nothing, with slow data in both runs
- [ ] V8 on `/app/items` exactly one link has `aria-current`; on `/app?x=1` it is `/app`
- [ ] V9 the Supabase and Next blocks typecheck with stubs; a column made nullable in the generated type fails the typecheck. The Next
      provider, rendered in plain React with a new `userId` and a new child in one commit: the child ends on its own rows,
      `invalidateQueries` refetches them, nothing of the previous user is left. It is not run in Next, said in proof.md
- [ ] V10 `proof.md` has a "Minors" section: each one taken with its fix, each one left out with its reason (T-03 and N-02 included)

## Vigilance (carried from research)
- An event that lands before the boot read must win; an unmounted provider ignores both.
- Guards read the repository, the UI reads the provider: after login and logout both must agree, and the router must be invalidated.
- The parse sits in the repository, before the mapper; the mapper stays typed and pure; the gateway returns what the client gave.
- A malformed row is not a user input error: its message and its retry must not say so.
- One bad row must not silently disappear from a list, nor be logged with its content.
- No text may claim that tests cover the compiler.
- `@babel/core` unpinned installs 8, whose Node floor is higher.
- The `.gitignore` entries must reach a project whose block already exists.
- Core and addon copies of the same shape must agree: session, repository, non-retryable set, architecture rule, compiler claims.
- F13: the filter assertion must not pass on a transient empty list.
- F14: the row schema must accept an offset such as `+00:00`.
- F18: no sentence may claim an endless loop for a `returnTo` under `/auth/`; check what the router does with `/.//evil.example`.
- F27: an inline `onAuthEvent` arrow must not fire the notification. F28: no `GuestGuard` around the login form. F29: an unparseable
  `returnTo` falls back. F30: the Next claims on re-render and dynamic routes stay marked as not proved.
- F32: no client file may use a query client the Next provider does not own. F33: an event that lands before
  the boot read clears and remounts even for the same user; kept, because skipping it could leave another user's rows on screen.
  F34: store resets in the mutation's own options. F35: `useEffectEvent` needs React 19.2, said next to the provider; `audit/part.md`
  names the file that now holds the clear.
- F19: after a logout the next user lands on the page that was left; the pattern says so.
- An edit of an e2e file must not name the backend vendor. `01-stack.md` stays within its line budget.

## Acceptance criteria (carried from the entry artifact)
- [ ] In a throwaway app outside the repo, built from the corrected snippets with the pinned versions, typecheck, lint with zero
      warnings, build and tests pass. What was not executed is listed.
- [ ] In that app, a login then a logout, without a page reload, each lead to the right page with no bounce; an auth event that lands
      before the first session read is not overwritten by it, and an unmounted provider ignores a late answer.
- [ ] The post-login redirect only accepts a path of the same origin, a tab or a backslash in it included, and keeps the search filters.
- [ ] Every helper used in `guards.md` is defined there or named with its path.
- [ ] The Next variant of the session provider passes `enforce-architecture.py`.
- [ ] A row with a missing or mistyped column gives an error result, never an `ok` one; a failed query gives `db_error`, and
      `not_found` stays for a row that does not exist.
- [ ] The built output of the throwaway app shows that React Compiler transformed a component.
- [ ] No kit file states a Node floor below 22.12, and the installed CI uses a version that meets it.
- [ ] The shipped lint script exits non-zero on a single warning.
- [ ] No kit text says that lint catches icon-only buttons, and the review checklist asks for them.
- [ ] The end-to-end filter example goes red when the filter does nothing.
- [ ] After an install, git ignores the end-to-end session file and the reports.
- [ ] On a child route of `/app`, exactly one navigation link has `aria-current`.
- [ ] Each Minor taken is listed with its fix; each Minor left out is named with its reason.
- [ ] A suite case fails on the old text of each Major. Full kit suites, kit-lint and `/kit:doctor` are green.

## Open questions, proposed answers
1. Node floor → 22.13+: ESLint 10, already in the kit, refuses 22.12. Decides contract 8, CP9.
2. Code of a malformed row → a new shared code `invalid_response`, never retried. Decides contract 5, CP7.
3. Next session → the project keeps `src/lib/session.ts` and `/login`; the addon shows the layout and the provider. Decides contract 13, CP4.
4. Password-reset detection → dropped from the example: it depends on the backend. Decides contract 3, CP3.
5. Proof app → the user approves `.claude/.tdd-unfrozen` lines for the scratch copies only, removed before the commit. Decides contract 16.

## Plan critic
- completeness: 95
- quality: 92
- surviving blockers: none

## Gate
- 2026-12-24 go
- Contract: as written
- Node floor → 22.13+
- Code of a malformed row → `invalid_response`, never retried
- Next session → the project keeps `src/lib/session.ts` and `/login`
- Password-reset detection → dropped from the example
- Proof app → `.claude/.tdd-unfrozen` lines for the scratch copies only, deleted before the commit
