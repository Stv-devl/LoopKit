# Research: Next.js addon, pass 2: hooks   (entry: docs/specs/nextjs-hooks.md)
Token profile: critical

## Pattern to follow
- `enforce-architecture.py`:
  - check 1 cross-feature (:215-227);
  - check 3 shared→feature (:232-244);
  - check 2 data client (:246-270), allowed by suffix (`.gateway.ts`, `services.ts`), `own_path` or `composition_roots`;
  - `deny()`→`decide()` (:133-145) writes `permissionDecision` and logs to `.kit-health.jsonl`.
- Fixtures:
  - `.claude/hooks/fixtures/enforce-architecture.py/NN-<verdict>.json`. The verdict comes from the suffix.
  - Property tests use `pv_project`/`pv_tool`/`pv_expect` (`test-hooks.sh:1880-2003`). The addon precedent is `pv_addon_project` (:2319).
- Audit tests: `test-audit-surface.sh` builds throwaway repos (`new_repo` :31-45) and asserts `kas select` with `jq -e`.
- An addon gated by a marker: `kit-doctor.py:160,169` reads `FASTAPI_MARKER`, a file that exists only after `install.sh --fastapi`.

## Wiring points
- Next detection: `addon_marker nextjs` → `.claude/skills/patterns/NEXTJS-ADDON.md` (`install.sh:170-172`). Only `install.sh --nextjs` writes it.
  - `INSTALL_PROFILE` is `react-ts` for a nextjs install, so it gives no signal.
  - project.json has no addon key. The nextjs wire changes `composition_roots` only (`project_config.py:500-502`).
- `enforce-architecture.py`:
  - input: `content` (Write) or `new_string` (Edit) only (:194-196), never the disk;
  - `src/` scope, from `rfind("src/")` (:202-206);
  - `.ts`/`.tsx` only, not `.test.*` (:209);
  - `SPECIFIER_RE` (:101-103) catches from/import/require/import()/export-from; it is comment-blind and has no backtick form;
  - `target_path` (:159-172) resolves `./`, `../`, `@/`, `~/` and `src/`.
- `kit-audit-surface.py select` (:151-207): authz is a literal prefix match on `server_roots` (:167-170). `skipped` (:65-75) drops docs/tests/md files.
- `project_config.py`:
  - `_root` (:165-174) refuses globs, `[slug]` and `(group)`;
  - `ADDON_DIRS["nextjs"] = ()` (:68);
  - `migrate` (:745) rewrites `server_roots`;
  - its doctor twin is `server_roots_rule` (`kit-doctor.py:194`), which reads the `Server roots:` line in 02.
- TDD: `hook-lib.sh:359-384` builds `CWK_TDD_IMPL_RE` `(^|[/.])(layers)\.tsx?$` from `tdd_layers`.

## Reusable
- The suffix check of check 2: `*.client-gateway.ts` needs no config key.
- The marker-existence gating of `kit-doctor.py` (FASTAPI_MARKER).
- The `old_string` reading already in `protect-files.sh:317` and `tdd-freeze-tests.sh:125`, for an Edit.
- The test-audit-surface helpers.

## Blast radius
- `enforce-architecture.py` is the only hook consumer of `data_client`. No change of key is needed.
- Authz option (c), a Next rule inside `select` gated on the marker, touches only `kit-audit-surface.py` and `test-audit-surface.sh`.
  - Option (a), literal `server_roots ["src/app"]`, arms every page and cannot reach `src/features/x/actions.ts`.
  - Option (b), a new key, would mean a schema bump (`SCHEMA_VERSION` 3, migrate, IN27-IN43, KD14).
  - Both are rejected.
- `.claude/hooks/test-hooks.sh`, `test-audit-surface.sh`, and the addon README "Not covered yet" (`addons/nextjs/README.md:64-72`).

## Live DB state
n/a

## External surface
- `server-only`: a client import is a build-time error. The npm package is optional. `[cache 2026-12-07]` (docs/research-cache/nextjs.md:46-50)
- `"use client"` placement: the cache says only "declares the boundary" (:39). Nothing on comments or blank lines before it. The documented "top of file" rule covers `'use server'` (:82-83). `[cache 2026-12-07]`

## Écarts avec la vue
- **majeur:** « Les fichiers d'app/ sont couverts par les règles de test et de taille ». The code says otherwise:
  - **Sizes.** No hook or script enforces the 02-architecture thresholds anywhere in the kit, Vite included. `.size-exempt` has no reader: grep finds `.claude/hooks`/`.claude/scripts` empty, and it shows only as a guarded path in `hook-guarded.sh:26`. Covering `app/` therefore means creating a size gate for the whole kit, which is a new mechanism and not an adaptation.
  - **TDD.** No misfire. `page.tsx`, `layout.tsx`, `route.ts`, `actions.ts` and `*.client-gateway.ts` never match the matcher (`hook-lib.sh:378`). `src/app/**/utils.ts` and `mapper.ts` already match, as they would anywhere else. Nothing needs adapting; a fixture can pin it.
- **majeur:** « kit-audit-surface arme authz sur actions.ts / route.ts ». `server_roots` cannot express this: it takes literal prefixes only, `_root` refuses globs, and Server Actions are spread across `src/features/*/`. The authz rule has to be a Next rule in `select`, gated on the marker, for example `"use server"` in the added lines, or the `actions.ts` / `src/app/**/route.ts` names. It does not go through `server_roots`.
- **mineur:** « enforce-architecture.py ne voit que src/ ». `src/app/` is already under `src/`, so it is already checked; what is missing is the `"use client"` reading. A root `app/` without `--src-dir` is never checked, but the addon README requires `--src-dir`.
- **mineur:** check 2 already lets `*.client-gateway.ts` through (`endswith(".gateway.ts")`, :250). The ban needs its own branch placed before it.

## Traps (points of vigilance for the review)
- On an Edit, the hook sees only `new_string`, so the file's first statement (`"use client"`) has to come from the disk file with `old_string` → `new_string` applied, or be read from the disk file alone. A Write sees the whole content.
- Directive detection: allow leading comments and blank lines, `'use client'` or `"use client"`, an optional `;`. A `"use client"` that is not the first statement is not a directive.
- `SPECIFIER_RE` is comment-blind: a commented import would deny. Its behaviour stays unchanged here, matching the existing checks.
- `*.client-gateway.ts` matches `.gateway.ts`. The ban must come before the allow.
- Every new deny and authz rule is gated on the marker. A Vite project must see no change: every existing fixture stays green.
- Degraded config → `ask` (`done()`). The new Next checks need no config, so they must not be the cause of an ask.
- The authz rule must stay in `select`'s first loop without breaking the `break` on the first hit.

## Open questions
1. Sizes: should a size gate be created for the whole kit, or should sizes for `app/` be dropped from this pass?
   Proposed: drop it and leave it for a dedicated pass. The gate does not exist even in Vite, so this would be a new mechanism, outside "adapt the hooks to Next". A README line says so.
2. TDD for `app/`: is a fixture pinning that `page.tsx`/`route.ts`/`actions.ts` are not test-first enough?
   Proposed: yes, with no hook change.
3. Authz detection: by file name (`actions.ts`, `src/app/**/route.ts`), by a `"use server"` line added in the diff, or both?
   Proposed: both. A name match, or a top `"use server"` directive in an added line, arms authz.
4. `"use client"` on an Edit: rebuild the resulting file (disk + `old_string`→`new_string`), or read only the disk file plus `new_string`?
   Proposed: rebuild it when the disk file exists. Otherwise use `new_string`, which is the Write case.
5. Does a `"use client"` file also stay forbidden from importing `services.ts`, `*.repository.ts` and the data client module, by alias, relative path or `src/`, all resolved through `target_path`?
   Proposed: yes, plus a bare `server-only` import.
