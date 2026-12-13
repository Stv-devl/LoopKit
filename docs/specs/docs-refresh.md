# Spec: docs refresh — close the docs audit register (run D1)
Token profile: economy
Validation: moi

## Objective
Every open entry of the docs audit register `docs/audits/docs.md` (run D1, 2026-12-13,
main 1b373a6: D-01..D-07 Major, D-10..D-46 Minor) is fixed, so README, docs/*.md,
`.claude/guides/` and the files that cite them say what the kit does today; a re-run of
`/audit:part docs` on the fixes confirms it.

The register is local (`docs/audits/` is git-ignored): it is on disk in the main tree and
is the input list; each entry carries the file:line, the wrong claim, the evidence and the fix.

## Scope
- IN : all 44 open entries, grouped by file —
  - `docs/RATIONALE.md` (D-01, D-02, D-10..D-15): behaviour (Codex relay, allowlist) and counts/layout brought to today.
  - `docs/Claude_Workflows.md` (D-05, D-31..D-39): kit suites + background full set, FastAPI overlays, test-writer per feature, four thresholds, Next row, addon counts, ship gates, Stage 0bis, Codex model/flag order/relay, /kit:init, security-auditor at ship, four entries.
  - `README.md` (D-03, D-28): Next hooks+CI shipped, no deploy.yml with `--nextjs`, floor 518, P1 wording, profiles (`--nextjs` row), deploy trigger, scripts list.
  - `docs/ADAPTATION.md` (D-04, D-29, D-30): six FastAPI hooks wired on every install, overlay targets, dead headings, kit-only allows list (cite `RETIRED_ALLOWS`).
  - `.claude/guides/` (D-06, D-16, D-19..D-25, D-27): 10-worktrees merge protocol defers to `ship.md` 4bis-local item 3 and gate list defers to `ship.md` §1; orchestrate, ship, 11-token-budget, 00-project, 03-conventions, 04-state, 02-architecture, review/correctness, 01-stack.
  - `CLAUDE.md` workflow block (D-39): add the bug entry, four entries.
  - `.claude/rules/05-testing.md` (D-26): matcher wording no longer says "under src/ or shared/", within its line budget.
  - Kit code, text only: `install.sh:561,565` messages (D-07), `install.sh:435-438` comment (D-46), `.claude/commands/loop/ship.md:113` path (D-41), `.claude/commands/kit/doctor.md:157` + `kit-doctor.py` `KIT_DOCS` (D-43), `.claude/commands/kit/init.md:10` (D-44), `templates/lefthook.yml:1` (D-40), `addons/supabase/README.md:128`, `addons/fastapi/README.md:42` (D-45), `kit-measure.py:6` citation (D-42).
  - Shipped docs (D-42, user's choice): `install.sh` also copies `docs/measuring-the-loop.md` into targets; citations of `docs/RATIONALE.md` from shipped files say "LoopKit repo only".
  - `docs/refonte-loopkit.md` (D-18, user's choice): one-line banner "Historique — plan exécuté (PR #15), ne décrit pas l'état actuel du kit"; the file stays in place.
  - The register itself: each fixed entry appended as `fixed` (run D2), never deleted.
  - Re-run `/audit:part docs` on the fix diff (lane A refute on the D-entries + a sweep of the changed lines).
- OUT : the open entries of `docs/audits/workflow.md` (W-05/11/12/13/29/31) — another register; test-speed follow-ups; any behaviour change other than shipping `measuring-the-loop.md`; rewriting docs beyond the register's entries (no restyle, no new sections).

## Data model
none

## Custom backend
NONE — docs and kit text only.

## Front surface
none (no UI).

## Acceptance criteria
- [ ] Each of the 7 Majors D-01..D-07: the quoted wrong text no longer exists, and the replacement matches the evidence cited in the register (checked by grep and by the re-audit).
- [ ] Each Minor D-10..D-46 is fixed as its register line says, or recorded `refuted`/`partial` with a reason in the register.
- [ ] A fresh `install.sh` into a scratch target contains `docs/measuring-the-loop.md`; `kit-doctor` and `/kit:doctor`'s shipped-docs set agree with what `install.sh` copies (D-43).
- [ ] `install.sh` with jq missing (or the jq wiring failing) prints a path that exists in an installed FastAPI project and names its § 8.
- [ ] `docs/refonte-loopkit.md` opens with the history banner.
- [ ] The rules floor still passes (`test-rules-floor.sh`, ≤ 520 lines) and `kit-doctor` reports no divergence.
- [ ] The touched kit suites pass (test-install, test-workflow-contracts, test-kit-doctor, test-rules-floor at least) and `kit-lint.sh` is green.
- [ ] The re-run `/audit:part docs` reports no surviving Major on the fixed entries; its diff is written to the register (run D2).

## Business logic to cover
- `install.sh` ships `docs/measuring-the-loop.md` to a target (test-install case).
- The shipped-docs set is one list: `install.sh` copies, `KIT_DOCS` in `kit-doctor.py` and the `/kit:doctor` prose name the same files.
- Every contract test that pins a doc or prompt sentence changed here still pins the new sentence (test-workflow-contracts), or is updated in the plan as a declared rewrite.
