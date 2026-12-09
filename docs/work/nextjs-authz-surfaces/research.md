# Research: Next.js authz surfaces the ship audit misses   (entry: docs/specs/nextjs-authz-surfaces.md)
Token profile: critical

## Pattern to follow
- The Next block of `select` in `.claude/hooks/kit-audit-surface.py`:
  - `next_server_reason` (:135-149) is gated on `NEXT_MARKER.is_file()` (:199);
  - it stops at the first hit (:203-204);
  - its reason reads `Next.js server surface: <path>` (:148).
  - New authz rules extend that function. New session reasons go in a second Next-gated loop over `paths`, not added lines, after the Next block. The authz branch exits once `authz` is set (:199, :204), so session must not depend on it.
- Suite: `.claude/hooks/test-audit-surface.sh`.
  - `next_repo` (:445-449) creates a repo, plants the marker and commits; `authz_on`/`authz_off` live at :450-451.
  - The Next cases are A49-A63 (:453-553). The last id is A63.
  - The subfolder precedent is A42 (:319-329): `env -C "$REPO/web" python3 -I "$SURFACE" select`.

## Wiring points
- `ORDER = ("authz", "session", "input-output")` (:25); the output is sorted at :233.
- `NEXT_MARKER` (:50) is cwd-relative.
- `NEXT_ROUTE` (:51) is `(?:^|/)src/app/(?:.+/)?route\.(?:ts|tsx|js)$`. It does not match `.jsx`.
- `USE_SERVER` (:52).
- `skipped` (:68-78) and `skipped_by_name` (:81-85). Under `src/app/`, only the file-name skips apply (:141-142).
- `COMMENT_PREFIXES` (:29) apply only in `select`, to added lines (:213) and removed lines (:227).
- `changed()` (:94-123) mixes two path bases:
  - `git diff --name-only` (:98) gives repo-top paths, and the per-file diff uses `:(top,literal)` (:105);
  - `git ls-files --others` (:99) gives cwd-relative paths.
- `read_lines(Path(path))` (:125-132) reads cwd-relative. It is used at :121 (untracked, correct), :146 (`"use server"` on disk) and :217 (session window).
- Repo-top helpers exist only in shell or other hooks (`tdd-freeze-tests.sh:171` Python `git()` helper). Nothing calls `--show-prefix` today.

## Reusable
- `next_repo`, `put`, `add`, `sel`, `surfaces`, `authz_on`/`authz_off` and `rebase_here` in the suite.
- The A42 subfolder setup.
- `skipped_by_name` for paths under `src/app`.

## Blast radius
- `select` output is consumed only by `/loop:ship` 1bis (`.claude/commands/loop/ship.md:96-109`) and by the main thread. `kit-gate-route.py` loads the script only for `follow-ups`. kit-doctor only names it.
- `.claude/commands/loop/ship.md:96-100` says `authz` comes from "a path under a declared server root". That is already stale since pass 2 (Next surfaces).
- `.claude/guides/ship.md:38-50` describes the same selection.
- A48 (`test-audit-surface.sh:425-434`) extracts ship.md's skeleton, so an edit of ship.md is checked by it.
- `addons/nextjs/README.md:8-11` says pass 2 covered "the authz surface".
- A pre-existing problem stays OUT: `server_roots` are matched against repo-top paths (:195), so a tracked file in a subfolder project never matches (M8 of `docs/work/doctor-server-root-coverage/route-review-1.json`). Fixing it would change Vite output, and the spec freezes that output.

## Live DB state
n/a (kit code).

## External surface
- `proxy` (formerly `middleware`, "deprecated and renamed" in 16.0.0) is `proxy.ts`/`proxy.js` at the project root, or in `src/` beside `app` in a src layout. There is one per project. The docs do not say whether `middleware.ts` still loads in 16.x. [fetched, cache 2026-12-08 `nextjs.md` §7]
- The `'use cache'` spellings are `'use cache'`, `'use cache: private'` and `'use cache: remote'`. The directive goes at the top of a file or as the first statement of an async function, and needs `cacheComponents: true`. [fetched]
- Config files: `next.config.js`, `.mjs` and `.ts` are documented. `.cjs` and `.cts` are explicitly unsupported, and `.mts` is not mentioned. [fetched]
- `experimental.serverActions.allowedOrigins` is the Server Action CSRF check: it compares the Origin host with `x-forwarded-host`/`host`, and a request without `Origin` skips it. [fetched]
- `unstable_cache` is still exported from `next/cache` and not deprecated; `'use cache'` replaces it for most uses. [fetched]
- The 5 facts above were promoted to `settled.md` on 2026-12-08.

## Écarts avec la vue
- mineur — `addons/nextjs/README.md` « la liste couvert / pas couvert » → the README has no such list. It says at :8-11 that pass 2 did "the authz surface" (`addons/nextjs/README.md:8-11`).
- mineur — Scope « `src/middleware` / `src/proxy` » → Next places the file at the project root or in `src/`. Nothing in the addon prescribes either location (`docs/research-cache/nextjs.md` §7; `addons/nextjs/rules/01-stack.md:41`).
- mineur — Scope « `next.config.{ts,js,mjs,cjs}` » → `.cjs` is unsupported by Next 16. Arming on it is harmless.
- mineur — « session helper `src/lib/session.ts` prescribed by the addon patterns » → no addon file defines it. The patterns import `getSessionUser` from `@/lib/session` (`addons/nextjs/skills/patterns/nextjs-server-actions.md:19` and 4 others), and `@/*` maps to `src/*`, which implies `src/lib/session.*`.

## Traps (points of vigilance for the review)
- Two path bases are mixed in `changed()`: tracked paths are repo-top relative, untracked ones are cwd-relative. Any normalisation must convert only the tracked ones, or untracked files in a subfolder project break.
- `skipped` and `skipped_by_name` differ under `src/app/`. A60, A62 and A63 require `src/app/tests/...` and `src/app/e2e/...` to arm, so a new line rule must choose its skip the same way `next_server_reason` does.
- Path rules anchored with `(?:^|/)` also match nested folders (`src/lib/proxy.ts` would match a bare `proxy.ts` rule). The proxy, middleware, config and session rules must be anchored at the project root, not at any `/`.
- `authz` keeps one reason and stops at the first hit; a server-root hit suppresses the Next block. A session reason from a path must be computed independently of that early exit.
- The comment filter only drops whole-line comments. `x(); // "use cache"` is not a comment; the directive regex must match the whole stripped line, as `USE_SERVER` does.
- The Vite output must stay byte-identical: every new rule is gated on `NEXT_MARKER`, including the path normalisation.
- A48 parses ship.md's skeleton, so any ship.md wording change must keep it.
- The kit code is V8 `denied` in auto: the first write needs the Kit release.

## Open questions
- Q1. Where are middleware/proxy recognised? Proposed: `middleware.{ts,js}` and `proxy.{ts,js}`, both at the project root and in `src/`, anchored at the project root. `middleware` is kept because the docs leave open whether it still loads.
- Q2. How are paths made project-relative for the Next rules and the on-disk reads in a subfolder project? Proposed: strip `git rev-parse --show-prefix` from the tracked (repo-top) paths, only inside the Next-gated code and `read_lines` of tracked files. `server_roots` matching stays untouched (OUT, Vite output frozen).
- Q3. Which config names? Proposed: `next.config.{ts,js,mjs,cjs,mts,cts}` at the project root. Arming on an unsupported name is harmless.
- Q4. What is the `"use cache"` line rule? Proposed:
  - an added line whose stripped text matches the full directive `^(['"])use cache(?:: (?:private|remote))?\1;?$`, or an added line holding `unstable_cache(`;
  - comment lines, test files, `.md`, `docs/` and `.claude/` are skipped, using `skipped_by_name` under `src/app/` as `next_server_reason` does;
  - the reason names `path:line`.
- Q5. What is the session helper path? Proposed: exactly `src/lib/session.{ts,tsx,js,jsx}` at the project root. `src/lib/session/index.ts` is OUT (fixed path, as framed).
- Q6. Which docs change? Proposed:
  - `addons/nextjs/README.md` lists what arms authz/session under Next;
  - `.claude/commands/loop/ship.md:96-100` gets one clause naming the Next surfaces, with A48 kept green.
