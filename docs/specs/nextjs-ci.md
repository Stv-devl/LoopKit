# Spec: Next.js addon, pass 3: CI and ship gates
Token profile: economy
Validation: auto

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Un projet installé avec `--nextjs` reçoit une CI qui construit et lint une app Next (`next build`, ESLint CLI), et le scan de secrets du bundle couvre aussi `NEXT_PUBLIC_*`, dans la CI comme au ship. Les templates de config d'outillage et de CI ont leur version Next : le README n'a plus d'étape manuelle pour eux.

### Ce que ça touche
~~~
LoopKit/
├── addons/nextjs/
│   ├── github/ci.yml                     (+) la CI d'un projet Next, installée à la place de celle du core — hypothèse (emplacement)
│   ├── skills/templates/ci.md            (+) le contrat CI version Next — hypothèse
│   ├── skills/templates/tooling-config.md (+) vitest.config, scripts package.json, ESLint flat config Next — hypothèse
│   └── README.md                         (~) « Not covered yet » et étapes manuelles 3-4 réduites — vérifié (addons/nextjs/README.md:40-42, 71-72)
├── install.sh                            (~) --nextjs copie le ci.yml de l'addon au lieu de celui du core — vérifié (install.sh:866, 930-943)
├── templates/github/ci.yml               (~) le step « Bundle secrets » reconnaît VITE_ et NEXT_PUBLIC_ — vérifié (templates/github/ci.yml:148-160)
├── .claude/commands/loop/ship.md         (~) le même grep au ship — vérifié (.claude/commands/loop/ship.md:61-63)
├── .claude/skills/templates/ci.md        (~) le texte du scan nomme les deux préfixes — vérifié (.claude/skills/templates/ci.md:264)
├── .claude/scripts/kit-lint.sh           (~) actionlint sur le ci.yml de l'addon — hypothèse (kit-lint.sh:88-98 lint les workflows cibles)
└── .claude/hooks/test-*.sh               (~) cas install, contrats du scan — vérifié (test-workflow-contracts.sh:1355-1406 testent le grep VITE_)
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table lue.

### Pourquoi chaque ajout
- `ci.yml` de l'addon : le critère « un projet --nextjs a une CI qui lance next build et l'ESLint CLI » l'exige, sans toucher la CI Vite.
- Motif `VITE_|NEXT_PUBLIC_` : le critère « une variable NEXT_PUBLIC_*SECRET est refusée au ship et en CI » l'exige ; une seule règle pour les deux préfixes, inoffensive sur Vite.
- Templates `ci.md` / `tooling-config.md` Next : le critère « le README n'a plus d'étape manuelle pour adapter ces templates » l'exige.
- Alternative écartée : un `ci.yml` du core qui détecte Next ; il toucherait le chemin Vite de tous les projets.

### Comment tu testes
1. `./install.sh /tmp/x --nextjs` → `.github/workflows/ci.yml` lance `pnpm build` sur `next build` et l'ESLint CLI, et son scan cite `NEXT_PUBLIC_`.
2. `./install.sh /tmp/y` (Vite) → `ci.yml` identique à aujourd'hui, au motif du scan près.
3. Un fichier `src/a.ts` contenant `NEXT_PUBLIC_STRIPE_SECRET` → le grep du ship et celui de la CI sortent en erreur ; `NEXT_PUBLIC_SUPABASE_ANON_KEY` passe.
4. `.claude/scripts/kit-lint.sh` → actionlint vert sur le nouveau workflow.

## Objective
A `--nextjs` install gets a CI and ship gates that fit Next.js (`next build`, the ESLint CLI, a bundle-secret scan covering `NEXT_PUBLIC_*`), and the addon carries Next versions of the CI and tooling templates.

## Scope
- IN :
  - `addons/nextjs` ships its own `ci.yml`, installed by `install.sh --nextjs` in place of the core one. It runs the same six gate roles through the `package.json` scripts, with `build` = `next build` and `lint` = the ESLint CLI.
  - The bundle-secret scan matches `VITE_` and `NEXT_PUBLIC_` with one pattern, in `/loop:ship` step 1, in the core `ci.yml` and in the addon `ci.yml`. The public-by-design exclusion (`ANON|PUBLIC|PUBLISHABLE` keys) stays.
  - Next versions of `templates/ci.md` and `templates/tooling-config.md` in the addon (vitest config in place of `vite.config`, coverage thresholds, package.json scripts, ESLint flat config on `eslint-config-next`).
  - The addon README: "Not covered yet" drops the CI item, and manual steps 3-4 shrink to what stays manual.
  - The kit's own lint and contract tests cover the new workflow and the scan.
- OUT :
  - `deploy.yml` and the deploy targets (Vercel or others) for Next.
  - Next.js combined with Supabase or FastAPI.
  - An existing install migrated to `--nextjs`.
  - The 26 nextjs-hooks follow-ups.

## Data model
none

## Custom backend
NONE: kit templates, installer and gates only.

## Front surface
none (kit).

## Acceptance criteria
- [ ] `install.sh <dir> --nextjs` writes a `.github/workflows/ci.yml` whose build and lint steps fit Next.js (`next build`, the ESLint CLI, no `next lint`), and `--no-ci` still writes none.
- [ ] A Vite install's `ci.yml` is unchanged apart from the scan pattern.
- [ ] The `/loop:ship` bundle-secret grep and both `ci.yml` scans fail on a `NEXT_PUBLIC_*SECRET|PRIVATE|SERVICE_ROLE|PASSWORD|TOKEN|_KEY` variable and on a `VITE_*` one, and pass on `NEXT_PUBLIC_*ANON_KEY` / `PUBLISHABLE_KEY`.
- [ ] A `--nextjs` install gets the Next versions of `ci.md` and `tooling-config.md`.
- [ ] The addon README no longer lists the CI and ship gates as not covered, and its manual steps no longer ask to adapt these templates by hand.
- [ ] kit-lint (actionlint) and every existing kit suite stay green, the new workflow included.

## Business logic to cover
- the installer choosing the addon `ci.yml` on `--nextjs`, the core one otherwise, none on `--no-ci`;
- the secret pattern matching both prefixes and keeping the public-key exclusion;
- the Next CI's gate steps (build, lint, tests, coverage, audit, scan) present and wired to the package scripts;
- the Next templates installed on `--nextjs` only.
