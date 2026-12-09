# Spec: Next.js authz surfaces the ship audit misses (follow-ups group 1)
Token profile: critical
Validation: auto

## Pour toi (lecture 3 min)
Taille : moyenne · Migration destructive : aucune migration

### Objectif
Dans un projet installé avec `--nextjs`, l'audit sécurité de `/loop:ship` part aujourd'hui sur les Server Actions et les Route Handlers. En revanche, il ne part pas quand le diff touche le helper de session, le middleware/proxy, `next.config.*`, un cache autour d'une lecture propre à un utilisateur, ou une action/route dans un fichier nommé autrement. Cette passe arme l'audit sur ces cas. Elle corrige aussi la lecture de `"use server"`, qui ne trouve rien quand le projet vit dans un sous-dossier du dépôt.

### Ce que ça touche
~~~
LoopKit/
├── .claude/hooks/kit-audit-surface.py      (~) nouvelles règles Next : session, middleware/proxy, next.config, "use cache", noms, chemins — vérifié (.claude/hooks/kit-audit-surface.py:50-52, 135-150)
├── .claude/hooks/test-audit-surface.sh     (~) nouveaux cas A* pour chaque règle — vérifié (.claude/hooks/test-audit-surface.sh)
├── addons/nextjs/README.md                 (~) la liste « couvert / pas couvert » de l'audit authz — hypothèse
└── docs/work/nextjs-hooks/follow-ups.md    lu (source des 6 points) — vérifié
~~~
Légende : (+) nouveau · (~) modifié · (-) supprimé

### Tables
Aucune modification, aucune table : c'est du code du kit.

### Pourquoi chaque ajout
- La session `src/lib/session.ts` arme authz et session : c'est le Major de l'audit de la passe 2. Chaque Server Action, Route Handler et lecture de Server Component lui fait confiance (`addons/nextjs/skills/patterns/nextjs-server-actions.md`).
- `src/middleware.ts` et `src/proxy.ts` arment authz et session. Ils filtrent les requêtes avant toute page, et `addons/nextjs/rules/01-stack.md:41` les nomme comme mécanisme d'autorisation.
- `next.config.*` arme authz : `serverActions.allowedOrigins` est le contrôle d'origine CSRF des Server Actions.
- Une ligne ajoutée `"use cache"` ou `unstable_cache(` arme authz : une lecture propre à un utilisateur mise en cache peut être servie à un autre.
- Les noms `route.jsx`, `*.actions.tsx`, `actions.js`/`actions.jsx` : les règles actuelles ne voient que `.ts`/`.tsx` pour les actions et `ts|tsx|js` pour les routes.
- Alternative écartée : reconnaître le helper de session par le nom de ses exports (`getSessionUser`, `auth(`). Ce serait plus large, mais aussi plus bruyant ; le chemin fixe des patterns de l'addon suffit.

### Comment tu testes
1. Dans un projet `--nextjs`, modifier `src/lib/session.ts`, puis lancer `python3 .claude/hooks/kit-audit-surface.py select --base <base>` → `authz` et `session` sortent, chacun avec sa raison.
2. Même chose avec `src/middleware.ts` (ou `src/proxy.ts`) → `authz` et `session` ; avec `next.config.ts` → `authz`.
3. Ajouter `"use cache"` dans une page, ou créer `src/app/api/x/route.jsx` → `authz`.
4. Même projet placé dans un sous-dossier du dépôt (`app/` avec `.claude/` dedans) → un fichier `"use server"` sans nom d'action arme quand même `authz`.
5. Les mêmes changements dans un projet Vite → rien de neuf ne sort.

## Objective
In a `--nextjs` install, `kit-audit-surface.py select` arms the ship audit on every Next.js server surface the addon's own patterns rely on, including when the project is a subfolder of its git repository.

## Scope
- IN :
  - a changed session helper `src/lib/session.{ts,tsx,js,jsx}` arms `authz` and `session`;
  - a changed `src/middleware.{ts,js}` or `src/proxy.{ts,js}` arms `authz` and `session`;
  - a changed `next.config.{ts,js,mjs,cjs}` arms `authz`;
  - an added line holding `"use cache"` (any quote style, with or without `: private`/`: remote` suffix) or `unstable_cache(` in a non-skipped source file arms `authz`;
  - `route.jsx`, `*.actions.tsx`, `*.actions.js`, `*.actions.jsx`, `actions.js` and `actions.jsx` are server surfaces like their `.ts` siblings;
  - the on-disk reads (the `"use server"` line, the session window) resolve diff paths from the repository top, so a project living in a subfolder of its git repository gets the same verdicts as one at the repository root.
- OUT :
  - the other Next follow-ups: the directive tokenizers, `enforce-architecture.py`, the bundle scan, the docs sweep, and the weak tests of passes 2 and 3;
  - recognising a session helper by its exported names, or at any other path;
  - arming on Server Component reads, repositories or gateways in general;
  - any change for a Vite or FastAPI project;
  - any change to which surfaces `/loop:ship` runs, or to the auditor itself.

## Data model
none

## Custom backend
NONE — kit code only (`.claude/hooks/kit-audit-surface.py` and its suite).

## Front surface
none

## Acceptance criteria
- [ ] In a `--nextjs` project, a diff that changes `src/lib/session.ts` makes `select` return `authz` and `session`, each with a reason naming the path.
- [ ] A diff that changes `src/middleware.ts` or `src/proxy.ts` returns `authz` and `session`; a diff that changes `next.config.ts` (or `.js`/`.mjs`) returns `authz`.
- [ ] A diff that adds a `"use cache"` line or an `unstable_cache(` call in a source file returns `authz`; the same text only in a comment, a test file or a skipped path does not.
- [ ] A diff that adds `src/app/**/route.jsx`, `*.actions.tsx` or `actions.js` returns `authz`.
- [ ] With the project in a subfolder of its git repository, a changed file holding a `"use server"` line on disk (not in the diff) returns `authz`, as it does at the repository root.
- [ ] A Vite project (no Next marker) gets exactly the same `select` output as before for every one of those diffs, and every existing kit suite stays green.

## Business logic to cover
- Each new Next surface rule fires on its path or line, and only in a `--nextjs` install.
- The session helper and middleware/proxy produce two surfaces, the others one.
- A comment, a test file or a skipped path never arms through the new line rules.
- Repository-top paths are read correctly whether the project is the repo root or a subfolder.
- Vite output is unchanged.
