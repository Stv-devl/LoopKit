# Spec: Next.js addon, pass 2: hooks
Token profile: critical
Validation: auto

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Les hooks du kit appliquent dans un projet `--nextjs` ce que l'addon de la passe 1 ne fait que dire. Un fichier `"use client"` ne peut pas atteindre le serveur. Le ship arme l'audit d'autorisation sur les Server Actions et les Route Handlers. Les fichiers d'`app/` sont couverts par les règles de test et de taille.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/
│   ├── enforce-architecture.py   (~) lit "use client" et la couche *.client-gateway.ts — vérifié (.claude/hooks/enforce-architecture.py:202-268, ne voit que src/ et ne lit pas la directive)
│   ├── kit-audit-surface.py      (~) arme authz sur actions.ts / route.ts — vérifié (:162-170, préfixes de dossier seulement)
│   ├── project_config.py         (~) ce qu'un wire nextjs déclare comme surface serveur — vérifié (:68, ADDON_DIRS["nextjs"] = ())
│   ├── hook-lib.sh / tdd-*.sh    (~) matcher TDD pour les fichiers d'app/ — hypothèse (hook-lib.sh:378-381)
│   └── test-hooks.sh, fixtures   (~) nouveaux cas — hypothèse
└── addons/nextjs/README.md       (~) « Not covered yet » réduit — vérifié
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- Lecture de `"use client"` : le critère « un Client Component n'importe ni gateway, ni repository, ni data client » doit être refusé par un hook.
- Surface authz : le critère « le ship arme authz sur une Server Action » l'exige.
- Alternative écartée : un nouveau hook dédié à Next. Les gardes existantes lisent déjà `src/` ; il vaut mieux les étendre derrière le marqueur de l'addon.

### Comment tu testes
1. Dans un projet `--nextjs`, un fichier `"use client"` importe `@/features/x/services/x.repository` → le hook refuse l'écriture.
2. Un `x.client-gateway.ts` importe `src/lib/client.ts` → refusé.
3. Un diff qui ajoute `src/features/x/actions.ts` → `kit-audit-surface.py select` renvoie `authz`.
4. Un projet Vite (sans `--nextjs`) → aucun comportement ne change (toutes les fixtures existantes restent vertes).

## Objective
In a `--nextjs` project, the kit hooks enforce the client/server boundary and the client-gateway layer, arm the ship authz audit on Server Actions and Route Handlers, and cover `app/` files for TDD and size rules. A non-Next project behaves exactly as before.

## Scope
- IN :
  - `enforce-architecture.py`:
    - a file whose first statement is `"use client"` may not import a `*.gateway.ts`, a `*.repository.ts`, `services.ts`, the data client module or `server-only`;
    - a `*.client-gateway.ts` may not import the data client.
  - The authz surface: a diff touching a Server Action file or a `route.ts` under `src/app/` arms `authz` in `kit-audit-surface.py select`.
  - The TDD and size rules for `app/` files. Research decides what applies (the TDD layer names, `page.tsx`/`layout.tsx` against the component size limit).
  - Every behaviour is gated on the project being a Next.js install, read from the addon marker or `project.json`, never guessed from file names alone.
  - The addon README's "Not covered yet" is updated, and so are the rules where they said "not enforced".
- OUT :
  - CI and ship gates: `next build`, the ESLint CLI, the `NEXT_PUBLIC_*` scan (pass 3);
  - Next.js combined with Supabase or FastAPI;
  - an existing install migrated to `--nextjs`.

## Data model
none

## Custom backend
NONE: kit hooks only.

## Front surface
none (kit).

## Acceptance criteria
- [ ] In a `--nextjs` install, an Edit or Write that makes a `"use client"` file import a gateway, a repository, `services.ts`, the data client or `server-only` is denied, with a reason naming the client gateway.
- [ ] In a `--nextjs` install, a `*.client-gateway.ts` importing the data client is denied.
- [ ] In a `--nextjs` install, `kit-audit-surface.py select` returns `authz` for a diff adding or changing a Server Action file or a `src/app/**/route.ts`.
- [ ] The TDD and size rules decided at research are enforced on `app/` files, each with a fixture.
- [ ] In a non-Next install, every existing hook fixture stays green and none of the new denies fires.
- [ ] The addon README no longer lists as "not covered" what this pass enforces.

## Business logic to cover
- detecting the `"use client"` directive (first statement, quotes, comments before it);
- denying client-to-server imports, alias, relative and `src/` forms included;
- the client-gateway layer's import ban;
- authz selection for Server Action and Route Handler paths;
- the Next-only gating (a Vite project is untouched).
