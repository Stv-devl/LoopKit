# Spec: docs-refresh-minors
Token profile: economy
Validation: moi

## Objective
Close the 7 Minor follow-ups of the docs audit (docs/work/docs-refresh/follow-ups.md lines 2-8):
five wording gaps in rules/guides/docs, and two install-suite cases (IN96, IN97) that check
less than their title claims.

## Scope
- IN :
  1. `.claude/rules/05-testing.md:62` — "The freeze matches wider" says wider than what (the
     coverage floor); `addons/nextjs/.../tooling-config.md:194-195` stops claiming the floor is
     "the same surface the freeze covers".
  2. `docs/Claude_Workflows.md:20` — "BOUCLE (identique pour les deux)" agrees with the four entries.
  3. `.claude/skills/templates/tooling-config.md:289` and `.claude/guides/05-testing.md:43-44` —
     "the prescribed destination" names `shared/` again.
  4. The gate/role count agrees in `docs/ADAPTATION.md:253`, `ci.md` and `.claude/guides/00-project.md`
     (one count, the same names).
  5. `docs/RATIONALE.md:145` names the 70% `.token-delegate` threshold with 90/95/97.
  6. IN96 (`.claude/hooks/test-install.sh:1326`) proves the fallback message by running
     `install.sh` with `jq` unavailable, not by grepping its source (a comment line can no longer satisfy it).
  7. IN97 (`test-install.sh:1339`) also checks the count word of the `/kit:doctor` sentence in
     `doctor.md`, and sees every `copy_file` form install.sh uses for shipped docs, not only `docs/`.
- OUT : any other doc rewrite; the other follow-up lists; install.sh behaviour changes
  (a test that turns red on real install.sh behaviour is reported, not fixed here);
  rule line budgets beyond the touched lines.

## Data model
none

## Custom backend
NONE — kit docs and a kit shell suite.

## Front surface
none

## Acceptance criteria
- [ ] Each of the 5 wording items reads without the gap the follow-up names (re-read by `/loop:review` against the follow-up text).
- [ ] The gate/role count is identical in ADAPTATION.md, ci.md and guides/00-project.md.
- [ ] IN96 fails if install.sh's no-jq path prints a message missing `FASTAPI-ADDON.md` or `§ 8`, and a matching comment line in install.sh alone does not make it pass.
- [ ] IN97 fails if the count word in doctor.md disagrees with the KIT_DOCS count, and if a shipped doc copied by a non-`docs/` `copy_file` form is missing from KIT_DOCS.
- [ ] Each strengthened case is shown red on a planted defect before going green.
- [ ] `kit-suites.sh` and `kit-lint.sh` green; touched rules stay within their line budgets (`/kit:doctor` clean).

## Business logic to cover
- IN96: the no-jq fallback message as the user sees it from a real install run.
- IN97: the three lists (install.sh copies, KIT_DOCS, doctor.md sentence and its count) agree.
