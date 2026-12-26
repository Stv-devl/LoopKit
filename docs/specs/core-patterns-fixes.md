# Spec: core-patterns-fixes
Token profile: critical
Validation: moi

## Objective
The kit's core React patterns and templates give code that works when copied: a session that follows login and logout, guards that do
what they say, checked API rows, a React Compiler that really runs, and tests that fail when the feature is broken.

Pass 2 of 5 of `docs/measurements/skills-audit-2026-12-21.md`; ids below are that file's. The audit executed nothing: research
re-checks each defect on today's text before anything is edited.

## Scope
- IN, Majors:
  - P-02: the session provider follows later auth events; a login or a logout no longer bounces between the login page and the app.
    The `useAuth` contract that `zustand.md` relies on is kept.
  - P-03: `guards.md` claims only what `requireAuth` does, and every helper it uses is defined.
  - C-03: a session provider that the kit's own architecture hook accepts on a `--nextjs` install.
  - C-07: the repository checks API rows with Zod `safeParse` (user decision 2026-12-24). The security auditor's text stays as is.
  - T-01: React Compiler runs with the pinned plugin. The Node floor becomes 22.12+ everywhere the kit states it (user decision
    2026-12-24, on condition that research confirms the requirement).
  - T-02: icon-only buttons are owned by the review, no longer said to be caught by lint.
  - T-05: a database error is reported as a database error, not as `not_found`.
  - T-06: the shipped lint script fails on a warning.
  - T-07: the end-to-end filter example fails when the filter is broken.
  - T-08: the end-to-end session file and reports are git-ignored in an installed project.
  - T-09: one navigation link at most carries `aria-current`.
- IN, Minors of the audit's Pass 2 table: P-01, P-04 to P-20, C-04, N-02. Research confirms each one and names those left out.
- OUT:
  - Passes 1, 3 and 4 follow-ups, pass 5 (deletions, merges, leftovers), the T-10 to T-18 and C-05, C-06, C-13, C-14 rows.
  - The FastAPI and Supabase patterns, except a text that states the Node floor or depends on a contract changed here.
  - Any change to what a guard hook allows, denies or asks, and to the security auditor.
  - Any upgrade of a pinned major version. Updating the installed projects.

## Data model
none

## Custom backend
NONE — kit prompts, templates, rules, the installer's ignore list and the kit suites.

## Front surface
none in this repo: the patterns describe front code of installed projects.

## Acceptance criteria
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

## Business logic to cover
- The session over time: first read, login, logout, event before the first read, unmount.
- The redirect after login: same origin, other origin, odd characters, filters kept.
- Reading rows: valid, malformed, absent, failed query.
- The installer's ignore entries, on a new and on an existing `.gitignore`.
