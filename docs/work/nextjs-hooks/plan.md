# Plan: Next.js addon, pass 2: hooks   (entry: docs/specs/nextjs-hooks.md · research: docs/work/nextjs-hooks/research.md · design: n/a)
Token profile: critical
Base: d384ae116af8439ee9ac46bb72007b2eaa66c078
Pipeline: light

## Skips
- DB: SKIP, no data.
- Backend: SKIP, kit hooks only.
- Interface: SKIP, there is no screen.
- TS test-first layers: SKIP, there is no `utils`/`mapper`/`repository`. The kit's shell suites are the tests: cases are written first, then a red run is observed, then the code.
- Sizes for `app/`: SKIP by the contract go. No size gate exists anywhere in the kit, and the README says so.

## Write chain (sequential)
1. **RED.** Add the cases of the Test plan as pure insertions:
   - `.claude/hooks/test-hooks.sh`: a new `NX` block after the last PV block. A Next project is `pv_project`, then `mkdir -p "$dir/.claude/skills/patterns"` and `touch` of the marker `.claude/skills/patterns/NEXTJS-ADDON.md` (`pv_project` creates only `.claude`, `src`, `docs`);
   - `.claude/hooks/test-audit-surface.sh`: A49 and the cases after it.

   Run each suite alone and observe the reds.
   - Red on the base: NX1-NX5, NX9, NX10, NX14-NX17, NX19-NX22, A49-A51, A56-A59.
   - Green on the base (non-regression): NX6-NX8, NX11-NX13, NX18, A52-A55.
   - `test-audit-surface.sh`'s `fail` exits on the first failure, so only A49's red shows on one run. Observe each later A red by running the suite again after the rule that turns the earlier case green; never treat an unseen red as seen.
2. **GREEN: `enforce-architecture.py`.**
   - `is_next()`: the marker exists under `CLAUDE_PROJECT_DIR` (`os.path.isfile`, as `kit-doctor.py:169` does for FASTAPI_MARKER).
   - `resulting_text()`:
     - a Write returns `content`;
     - an Edit reads the disk file and, when `old_string` occurs, applies `old_string`→`new_string` (once, or every occurrence with `replace_all`);
     - an unreadable file, or a missing `old_string`, returns `new_string`.
   - `has_use_client(text)`: the first statement, after blank lines, `//` comments and `/* */` comments, is `'use client'` or `"use client"`, with an optional `;`.
   - `is_client_module(target, spec)`: true when `target` (from `target_path`) is `CLIENT["module"]` or `CLIENT["own_path"]`, or the specifier matches check 2's `(?:^|/)<module>$` regex. With no config loaded (`CLIENT` empty), `module` is `lib/client` and `own_path` is `lib/client.ts`.
   - **Check 4** (Next only). It needs no config, so it runs first, before check 1 (a cross-feature import from a `"use client"` file gets the client-gateway reason, NX22), before the `if not CLIENT: done()` and before check 2's allow, and it never asks. When the resulting text is a `"use client"` file, deny any specifier, taken from the resulting text, that:
     - is the bare `server-only`; or
     - resolves through `target_path` (all of `./`, `../`, `@/`, `~/`, `src/`) to a `*.gateway` that is not a `*.client-gateway`, to a `*.repository`, to a `services` basename, or to the data client module (`is_client_module`).

     The deny reason contains `client-gateway`: it names `*.client-gateway.ts` as the place for a client fetch. It is a deny even on a degraded config (`decide` appends the config reason, the decision stays `deny`).
   - **Check 5** (Next only): a `*.client-gateway.ts` whose specifiers resolve to the data client module (`is_client_module`) is denied. It runs in the same place as check 4, so before check 2's `.gateway.ts` allow.
   - Checks 1-3 keep their input (`content`/`new_string`) unchanged.
   - Update the file's header: list checks 4 and 5. The NOTE says that checks 4 and 5 read the resulting file, while checks 1-3 still read only `new_string`.
3. **GREEN: `kit-audit-surface.py select`.** `is_next()` is the marker under the cwd (the repo under audit). In the authz loop, after the `server_roots` match, so a server-root hit stays first, a changed path arms `authz` with the reason `Next.js server surface: <path>` if it is not `skipped()` and one of these holds:
   - its basename is `actions.ts`/`actions.tsx` or ends in `.actions.ts`;
   - it matches `(^|/)src/app/(.+/)?route\.(ts|tsx|js)$`, unanchored, so `frontend/src/app/...` is covered;
   - its first statement on disk (`read_lines`, after blank lines and comments) is a `'use server'`/`"use server"` directive (optional `;`). This covers an added file and a changed one whose directive is outside the hunk;
   - one of its added lines, stripped, is that directive (an inline Server Action).

   One reason per surface and the loop's first-hit `break` are kept.
4. **Docs.** `addons/nextjs/README.md`:
   - "Not covered yet":
     - the Hooks item says only what stays (sizes: the kit has no size gate; a root `app/` without `--src-dir` is not checked);
     - the Authorization surface item is removed (now armed);
     - the CI item stays.
   - Traps (README:82-83): "The data client in a Client Component" now says that `enforce-architecture.py` denies it (any gateway, repository, `services`, data client or `server-only` import in a `"use client"` file), with `server-only` as the build-time backstop.
   - The strings `pass 2` and `pass 3` stay in the README: IN75 greps the installed marker for them (`test-install.sh:1134`).
   - `addons/nextjs/rules/`: no file says "not enforced" (checked), so it is not edited.
5. **Suites**, each run alone:
   - test-hooks, test-audit-surface, test-install, kit-lint, test-rules-floor, test-workflow-contracts, test-kit-doctor;
   - kit-doctor.

## Parallel lots (inside this track, same tree)
none: fully sequential (one main thread; GREEN steps 2 and 3 touch disjoint files but are small).

## Track isolation
- Worktree: none. Single track, stacked on feat/nextjs-addon (PR #44).
- Shared foundations touched: kit hooks (`enforce-architecture.py`, `kit-audit-surface.py`). Nothing else runs beside it.

## Files
| Path | Change |
| --- | --- |
| `.claude/hooks/enforce-architecture.py` | (~) `is_next`, `resulting_text`, `has_use_client`, `is_client_module`, checks 4 and 5, header |
| `.claude/hooks/kit-audit-surface.py` | (~) Next authz rule in `select` |
| `.claude/hooks/test-hooks.sh` | (~) NX1-NX22 |
| `.claude/hooks/test-audit-surface.sh` | (~) A49-A59 |
| `addons/nextjs/README.md` | (~) Not covered yet, Traps |

Permission widening: none

## Contracts
- Next detection = existence of `<project>/.claude/skills/patterns/NEXTJS-ADDON.md`. Nothing else, and never a file-name guess.
- Deny output: the existing `deny()` JSON, with reasons in English. Checks 4 and 5 never `ask`.
- `select` output shape unchanged: `{"surfaces": [{"surface": s, "reason": str}], "reason": str|null}`. A Next authz entry's reason starts with `Next.js server surface:`; a case reads it as `.surfaces[] | select(.surface=="authz") | .reason`.

## Test plan

**enforce-architecture.py** (`test-hooks.sh`, new NX block). A Next project is `pv_project` plus the marker (`mkdir -p` then `touch`), except where "Vite" is said. Every expected verdict is a literal. "Deny (client-gateway)" means the decision is `deny` and the reason contains `client-gateway`.
- [ ] NX1: Next, Write `src/features/projects/components/List.tsx` with `"use client";` then `import { listProjects } from "@/features/projects/services/projects.repository"` → deny (client-gateway).
- [ ] NX2: Next, Write a `'use client'` file (single quotes, a `// comment` and a blank line before it) importing `../services/projects.gateway` → deny (client-gateway).
- [ ] NX3: Next, Write a `"use client"` file importing `server-only` → deny (client-gateway).
- [ ] NX4: Next, Write a `"use client"` component importing `@/lib/client` (the default data client) → deny (client-gateway). Check 2's older reason does not satisfy it.
- [ ] NX5: Next, Write a `"use client"` file importing `src/features/projects/services.ts` through `@/features/projects/services` → deny (client-gateway).
- [ ] NX6: Next, Write a `"use client"` file importing `@/features/projects/projects.client-gateway` and `@tanstack/react-query` → pass.
- [ ] NX7: Next, Write a Server Component file (no directive) importing `@/features/projects/services/projects.repository` → pass.
- [ ] NX8: Next, Write a file where `"use client"` is not the first statement (after an `import`) importing a repository → pass (not a directive).
- [ ] NX9: Next, Edit. The disk file starts with `"use client"`; `old_string` is an existing line and `new_string` adds `import { x } from "@/features/projects/services/projects.repository"` → deny (client-gateway). This proves the resulting-file read.
- [ ] NX10: Next, Write `src/features/projects/projects.client-gateway.ts` importing `@/lib/client` → deny.
- [ ] NX11: Next, Write `src/features/projects/services/projects.gateway.ts` importing `@/lib/client` → pass (check 2 is unchanged).
- [ ] NX12: Vite (no marker), Write a `"use client"` file importing a repository → pass, and a `*.client-gateway.ts` importing `@/lib/client` → pass. These are today's verdicts, unchanged.
- [ ] NX13: Next, Write `src/app/projects/page.tsx`, `src/app/projects/layout.tsx`, `src/app/api/projects/route.ts`, `src/features/projects/actions.ts` and `src/features/projects/projects.client-gateway.ts`, then each through `tdd-require-red.sh` → pass (not test-first, no RED required).
- [ ] NX14: Next, Write a `"use client"` file importing `src/features/projects/services/projects.repository` (the `src/` form) → deny (client-gateway).
- [ ] NX15: Next, Write `src/features/projects/services/projects.gateway.ts` whose first statement is `"use client"`, importing `@/lib/client` → deny (client-gateway). Check 4 runs before check 2's gateway allow.
- [ ] NX16: Next, Write `src/features/projects/projects.client-gateway.ts` importing `src/lib/client` → deny (the spec's "Comment tu testes" step 2, `src/` form).
- [ ] NX17: Next, Write a file with a `/* license */` block, then `"use client"`, importing `@/features/projects/services/projects.repository` → deny (client-gateway).
- [ ] NX18: Next, Write `src/app/projects/utils.ts` with no test and no RED marker through `tdd-require-red.sh` → deny (a test-first layer under `app/` stays test-first).
- [ ] NX19: Next, `project.json` unreadable (degraded config), Write NX1's file → `deny`, never `ask` (client-gateway).
- [ ] NX20: Next, Write `src/features/projects/projects.client-gateway.ts` importing `src/lib/client.ts` (the spec's literal; only the `own_path` branch of `is_client_module` catches it) → deny.
- [ ] NX21: Next, Edit. The disk file is `// header`, then `import { listProjects } from "@/features/projects/services/projects.repository";`, then `export const List = () => null;`. `old_string` is `// header`, `new_string` is `"use client";` → deny (client-gateway). The imports come from the resulting file, not from `new_string`.
- [ ] NX22: Next, Write `src/features/billing/components/Pay.tsx` with `"use client"` importing `@/features/projects/services/projects.repository` → deny (client-gateway). Check 4 runs before check 1's cross-feature deny.

**kit-audit-surface.py select** (`test-audit-surface.sh`). Each case is a `new_repo` with the marker committed in the base unless "no marker". The expected surfaces are literals; the authz reason is read as `.surfaces[] | select(.surface=="authz") | .reason`.
- [ ] A49: Next, the diff adds `src/features/projects/actions.ts` → `surfaces` contains `authz`, and its reason starts `Next.js server surface:`.
- [ ] A50: Next, the diff adds `src/app/api/projects/route.ts` → `authz`.
- [ ] A51: Next, the diff adds `src/features/projects/mutations.ts` whose first line is `"use server";` → `authz`.
- [ ] A52: Next, the diff adds `src/app/projects/page.tsx`, with no directive → no `authz`.
- [ ] A53: no marker, the diff adds `src/features/projects/actions.ts` and `src/app/api/projects/route.ts` → no `authz` (Vite unchanged).
- [ ] A54: Next, with `server_roots ["server"]`, the diff touches `server/x.py` and `src/features/p/actions.ts` → exactly one `authz` entry, whose reason starts `server root` (the server-root hit stays first).
- [ ] A55: Next, the diff adds `docs/actions.ts` and `src/features/p/tests/actions.ts` → no `authz` (skipped paths stay skipped).
- [ ] A56: Next, the base commits `src/features/projects/actions.ts`; the diff modifies it → `authz` (the "changing" leg of AC3).
- [ ] A57: Next, the base commits `src/features/projects/mutations.ts` starting with `"use server";`; the diff appends a new exported function at its end, so the directive is outside the hunk → `authz`.
- [ ] A58: Next, the diff adds `frontend/src/app/api/projects/route.ts` → `authz` (a Next app under a subfolder).
- [ ] A59: Next, the diff adds `src/app/projects/page.tsx` whose first statement is not a directive, holding an inline Server Action (an added line `"use server";` inside an async function body) → `authz`. Only the added-line rule matches.

**Existing suites that must stay green (no case edited).** test-hooks (all, including the five enforce-architecture fixtures), test-audit-surface A1-A48, test-install (IN75 included), test-kit-doctor, kit-lint, rules-floor and contracts.

The plan corrects no defect from a bug report: it adds enforcement. The reproductions are the NX and A cases above, observed red first.

## Vigilance
- Edit: the directive comes from the resulting file, never from `new_string` alone (NX9).
- `*.client-gateway.ts` is matched before the `.gateway.ts` allow (NX10, NX11, NX15, NX16).
- The data-client target is matched as `module` or `own_path` or check 2's regex, never `own_path` alone (NX4, NX15, NX16).
- Gating on the marker only: Vite is unchanged (NX12, A53, the five existing fixtures).
- The new checks need no config and never produce an `ask` (NX19).
- `select` keeps one reason per surface and its first-hit `break`; the Next rule applies `skipped()` (A54, A55).
- A comment-blind `SPECIFIER_RE` is kept as is, consistent with the existing checks. So an `import type` from a gateway in a `"use client"` file is denied too: a Client Component takes domain types, never transport rows.
- The route rule is unanchored for `app_roots` layouts (A58).
- The README keeps `pass 2` and `pass 3` (IN75).
- The route rule applies to any changed path, modified `route.ts` included, never only to added or untracked files (AC3 "changing"; no dedicated case, F7).
- A reds are observed interleaved: insert one A case, run, see it red, then write its rule. A56 and A58 ride the rules of A49 and A50, and A57 rides the first-statement rule if it lands before the added-line rule; a red that cannot be seen on its own is named "not separately observed" in the handoff, never claimed as seen (Q10).
- Check 4 runs before check 1, so a `"use client"` file importing another feature's data layer gets the client-gateway reason (NX22); a non-client cross-feature import keeps check 1's reason (existing fixtures).
- The NX function is added to `test-hooks.sh`'s dispatcher list; the first red run proves it runs (Q12).
- NX19's degraded config is invalid JSON in `project.json` (as PX2), never a chmod (Q13).

## Plan critic
- pass 1: completeness 72, quality 80; F1-F4 Major survived the verifier → rewrite.
- pass 2: completeness 93, quality 88; F1-F4 fixed, F7 and Q10-Q13 Minor → vigilance.
- surviving blockers: none

## Gate
- 2026-12-08 arbiter go (auto, test-plan round 2; round 1 asked NX20-NX22, A59 and check 4 before check 1, applied)
- Contract: as written (Contract gate 2026-12-07)
- Sizes → dropped, README line
- TDD → NX13, NX18, no hook change
- Authz detection → name, first-statement `"use server"` on disk, or added `"use server"` line
- Edit → resulting file rebuilt from disk, directive and imports read from it
- Forbidden targets → gateway (not client-gateway), repository, `services`, data client (`module`/`own_path`), `server-only`
- Frozen cases to amend: none · Permission widening: none
- amended 2026-12-08 NX12 (user go, moi): Vite `*.client-gateway.ts` importing `@/lib/client` → pass → deny with check 2's reason (today's verdict; `client-gateway.ts` never matched check 2's `.gateway.ts` allow). Queue: docs/work/nextjs-hooks/unfreeze-queue.md.
- Test-writer notes: NX9/NX21 go through `project_hook_probe` with their own Edit JSON (`pv_tool` hard-codes `old_string:"a"`); `resulting_text` branches on `tool_name`; A cases commit the marker before `BASE` is taken.

## Acceptance criteria
1. NX1-NX5, NX9, NX14, NX15, NX17, NX19, NX21, NX22.
2. NX10, NX16, NX20.
3. A49-A51, A56-A59.
4. NX13, NX18 (TDD). Sizes are dropped by the contract go, and the README says so.
5. NX12, A53, existing suites.
6. Step 4 (Not covered yet and Traps), checked by review.

## Open questions
1. Sizes → dropped from this pass, with a README line (contract go).
2. TDD → pinned by NX13 and NX18, no hook change.
3. Authz detection → by name, by a `"use server"` first statement read from disk, or by an added `"use server"` line (A49-A51, A56-A59).
4. Edit → the resulting file is rebuilt from disk plus `old_string`→`new_string`, falling back to `new_string`; both the directive and the imports come from it (NX9, NX21).
5. Forbidden targets → gateway (not client-gateway), repository, `services`, the data client (`module`/`own_path`), `server-only` (NX1-NX5, NX14, NX15).
