# Spec: supabase-stack-minors
Token profile: critical
Validation: moi

## Objective
A Supabase project gets a stack rule that agrees with the core one, and the kit's examples lose the small defects the audit left open,
starting with those that leak a secret, cross an isolation line or lose data.

Pass 5b of `docs/measurements/skills-audit-2026-12-21.md`; ids below are that file's and `docs/audits/skills.md`'s. Most were read, not
executed, and five passes have changed the texts since: research re-checks each one on today's text. A defect that is gone, or that
cannot be located, is named and left alone, never edited on trust.

## Scope
- IN, the stack rule (A-16, A-33, C-13): `addons/supabase/rules/01-stack.md` rebuilt on the short model of the core and Next rules. It
  carries the Motion/GSAP rule, the composition root in the data-client table, and the routes to the Supabase patterns. It keeps what is
  Supabase's own: the API keys table, where a secret key may appear, the generated types. Sections that claim to be copied
  "verbatim from the core" go. The budget header states the real size.
- IN, audit Minors still open:
  - Supabase and Next: A-09, A-11, A-14, A-15 (alias in Vitest only, never in tsconfig), A-18, A-19, A-23, A-26 to A-32, C-14.
  - FastAPI: F-17, F-18, F-20, F-22, F-23, F-25, F-31 to F-38.
  - Loop commands: K-02, K-15, K-17, K-23, L-05, L-10, L-13, L-18.
- IN, follow-ups of passes 1 to 4 with a security or data effect (user decision 2026-12-26), from each `docs/work/<slug>/follow-ups.md`:
  - `core-patterns-fixes`: password kept in the mutation cache after a sign-in; raw sign-in error logged; optimistic write landing after a
    user change; user changed in another tab; loader data kept across a user change; session file already tracked by git; the auditor and
    `kit-audit-surface.py` looking for the cache clear in the wrong place.
  - `fastapi-patterns-security`: chat conversation created under an unread `project_id` and not filtered on it; conversations shared in
    the tenant without a word; finished answer lost when a side extraction fails; concurrent or failed re-ingestion; upload size checked
    after the body; delete relying on an unstated cascade; raw exception text stored; login and reset limits; what the route walk misses.
  - `supabase-webhook-security`: body read without a limit before the signature; raw error text stored; retention without a DELETE
    right; reused table names; silent refused drain; out-of-order events; the `verify_jwt` exceptions; the grant rule not carried to its
    other texts; the storage row that can never be deleted; the `trustRoleClaim` suspicion, settled or stated as unproved.
  - `loop-commands-fixes`: `supabase db pull --yes` writing the remote migration history.
- OUT:
  - Pass 5c: trims of duplicated prose (K-18, L-20 to L-22, P-21 to P-23, T-19, T-20b, S-02, S-03, A-22).
  - Every other follow-up: weak or over-strict test checks, formatting, wording. They stay in their files.
  - Any change to what a guard hook allows, denies or asks. This leaves out the two `kit-manifest` follow-ups of `retire-prompts`.
  - K-21, K-22 (personal skills), upgrades of pinned versions, updating the installed projects.
  - Refuted claims of the register, and its "Not settled" list unless a line edited here depends on one.

## Data model
none in this repository. Example SQL in the Supabase patterns may change (grants, policies, retention).

## Custom backend
NONE — kit rules, patterns, commands, one agent, the audit-surface script, the installer's ignore step, and the kit suites.

## Front surface
none

## Acceptance criteria
- [ ] The Supabase stack rule and the core one agree on every shared row and rule; what differs is Supabase's own. A suite case fails if
      the Motion/GSAP rule, the composition root or the settled-facts pointer disappears from it.
- [ ] The rule loads fewer lines than today's 148, its budget header matches, and `/kit:doctor` is green on a project installed with
      `--supabase`.
- [ ] Nothing the old rule alone said is lost: each removed fact is either in the core rule, in a guide or pattern the new rule names,
      or listed as dropped with its reason.
- [ ] Every id and follow-up listed IN ends in one of three states, in one table: fixed (where), already gone (evidence), or left with a
      reason. None is silently missing.
- [ ] After the shown sign-in, no password stays readable in the mutation cache, and the shown code logs no raw provider error.
- [ ] The shown chat never reads or creates a conversation under a project the caller's tenant does not own, and a conversation of
      another project is not found.
- [ ] A finished chat answer is saved even when a side extraction fails, and a failed or concurrent re-ingestion has a stated end state.
- [ ] No shown code stores or returns a raw exception text, or reads an unbounded webhook body before it can refuse it.
- [ ] Every library or platform claim changed here is backed by a settled fact, a cache file or a documented source read in this pass.
- [ ] Changed executable examples were run or type-checked, and the ones that were not are named.
- [ ] Each security or data fix has a suite case that fails if the old advice returns.
- [ ] Full kit suites, kit-lint and `/kit:doctor` are green.

## Business logic to cover
- The Supabase stack rule against the core rule: shared content present, budget exact.
- The security and data fixes: the removed advice cannot come back.
- `kit-audit-surface.py` selecting the session surface on the files that now own it.
- The installer on a session file git already tracks.
