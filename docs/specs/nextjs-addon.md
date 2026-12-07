# Spec: Next.js (App Router) addon, pass 1 of the series
Token profile: economy
Validation: auto

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Un projet Next.js (App Router) installe LoopKit avec `./install.sh <projet> --nextjs` et reçoit des règles qui
décrivent sa vraie stack : Server Components, Server Actions, Route Handlers et données côté serveur d'abord.
Cette spec cadre la série en trois passes et livre la première : l'addon et son installation.

### Ce que ça touche
~~~
LoopKit/
├── addons/nextjs/                      (+) nouvel addon, construit comme supabase/fastapi — hypothèse (forme vérifiée : addons/fastapi/README.md)
│   ├── README.md                       (+) install, câblage, ce qui reste manuel — hypothèse
│   ├── rules/01-stack.md               (+) écrase le cœur : Next.js remplace Vite, la ligne data client sur le serveur — hypothèse
│   ├── rules/02-architecture.md        (+) écrase le cœur : `app/` (routes) et `src/features/` (domaine), racines de composition serveur — hypothèse
│   ├── rules/04-state.md               (+) écrase le cœur : RSC d'abord, Query pour le client interactif seulement — hypothèse
│   └── skills/patterns|templates/      (+) server-component, server-action, route-handler, page App Router — hypothèse
├── install.sh                          (~) flag `--nextjs`, profil, marqueur d'addon, copies — vérifié (install.sh:38-59, 154, 793-900)
├── .claude/hooks/test-install.sh       (~) cas d'installation `--nextjs` — hypothèse
└── docs/research-cache/                (+) un fichier Next.js (faits externes, une seule recherche) — hypothèse
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table : c'est du code du kit.

### Pourquoi chaque ajout
- `addons/nextjs/` : le critère « un projet Next installé reçoit des règles Next ». Le cœur et `--react-ts` décrivent Vite (vérifié : .claude/rules/01-stack.md).
- `install.sh --nextjs` : le critère « une seule commande installe l'addon ». Les deux addons existants ont chacun leur flag (vérifié : install.sh:49-50).
- Le fichier de cache de recherche : les faits Next (versions, cache, frontière server/client) sont recherchés une seule fois.
- Alternative écartée : une variante du profil `react-ts`. Elle mélangerait deux stacks dans les mêmes règles.

### Comment tu testes
1. `./install.sh /tmp/x --nextjs` → `.claude/rules/01-stack.md` parle de Next.js et d'App Router, plus de Vite.
2. Le même projet → `.claude/rules/04-state.md` dit qu'un Server Component appelle le repository et qu'une mutation passe par une Server Action.
3. Une réinstallation sans `--nextjs` sur ce projet → l'addon reste en place (comme supabase/fastapi), rien n'est écrasé en silence.
4. `/kit:doctor` sur le projet installé → aucune divergence.

## Objective
A Next.js App Router project installs LoopKit with `--nextjs` and gets rules, patterns and templates that describe
server-first data flow, keeping the kit's layer discipline (gateway → mapper → repository, Result<T>, test-first).

## Series (the frame; only pass 1 is this spec's contract)
1. **This pass, the addon.**
   - Add `addons/nextjs` (rules 01/02/04 overrides, patterns, templates, README).
   - Add `install.sh --nextjs` with its profile, addon marker and re-install behaviour.
   - Add the test-install cases and one research-cache file.
2. **Next pass, the hooks.**
   - The data-client boundary and its composition roots for `app/`.
   - The TDD matcher and the freeze for server code.
   - The `"use client"` / `server-only` checks.
   - `english-comments` and the size limits for `app/` files.
3. **Later pass, CI and ship gates.**
   - `next build` and `next lint`/ESLint in `ci.md`, `tooling-config.md` and the ship gates.
   - The bundle-secret scan for `NEXT_PUBLIC_*`.

## Scope
- IN:
  - App Router only: Server Components, Client Components, Server Actions, Route Handlers, `layout`/`page`/`loading`/`error`/`not-found`.
  - Data/state doctrine, server first:
    - an RSC reads through the feature repository on the server;
    - mutations are Server Actions returning `Result<T>`-mapped outcomes;
    - TanStack Query only for interactive client state (polling, optimistic, infinite);
    - URL state through `searchParams`.
  - Overrides of rules 01, 02 and 04.
  - Patterns and templates for page, server action and route handler.
  - A README with what stays manual.
  - `install.sh --nextjs` (it implies the React/TS front hooks, as `--supabase` does).
  - test-install cases.
  - One `docs/research-cache/` file for Next.js.
- OUT:
  - the Pages Router;
  - hook changes (pass 2);
  - CI/ship gates (pass 3);
  - Next.js with Supabase or FastAPI combined (a later decision, once pass 1 exists);
  - deployment targets (Vercel publish step);
  - middleware and edge runtime patterns;
  - i18n routing.

## Data model
none

## Custom backend
NONE — Server Actions and Route Handlers are described as patterns for the target project; the kit itself has no backend.

## Front surface
None in the kit. The target project's surface is described by the addon:
- `app/` holds routing and composition;
- `src/features/<x>/` keeps domain, services, hooks and components.

## Acceptance criteria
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

## Business logic to cover
- installer: `--nextjs` copies the addon over the core rules, writes the profile and marker, and keeps the addon on re-install;
- installer: `--nextjs` implies the React/TS front hooks;
- doctor: the addon's cited paths resolve in an installed project.
