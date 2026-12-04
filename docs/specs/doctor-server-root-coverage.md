# Spec: kit-doctor reports a FastAPI app folder no server root covers
Token profile: critical
Validation: moi

## Objective
On a project with the FastAPI addon, `kit-doctor`'s `server-roots` check turns MISSING when a git-tracked
`app/` folder (the `fastapi.module_root`, matched as a path segment at any depth, as the FastAPI TDD side
matches it) sits under no declared server root, so a backend `/kit:init` never proposed cannot ship
silently without the authorization audit.

## Scope
- IN  : the `server-roots` check in `.claude/hooks/kit-doctor.py` gains an "uncovered app folder" finding:
  status MISSING, one evidence line per uncovered folder naming it and the fix (add it to `server_roots`
  in `.claude/project.json`). Its cases go in `.claude/hooks/test-kit-doctor.sh`.
- IN  : the folders are read from `git ls-files` (tracked files only), with the configured
  `fastapi.module_root` as the segment, at any depth, marker or no marker.
- OUT : `alembic/` and `supabase/` (no detection gap for them); changing `detect_server_roots` or
  `/kit:init`; any change to `kit-audit-surface.py`; a project without the FastAPI addon (no finding).

## Data model
none

## Custom backend
NONE — kit hook code only.

## Front surface
none

## Acceptance criteria
- [ ] With the FastAPI addon installed and a tracked `services/api/app/main.py`, no declared root covering
      it: `server-roots` reports MISSING and names `services/api/app`.
- [ ] Same with a marker-less tracked `backend/app/routes.py` (no `main.py`, no `__init__.py`): MISSING,
      naming `backend/app`.
- [ ] A tracked `app/` folder under a declared root (the root itself, or a root that contains it) yields no
      such finding: the check stays `ok` when the rule and `project.json` agree.
- [ ] A project without the FastAPI addon, holding the same tracked `services/api/app/`, yields no such
      finding.
- [ ] An `app/` folder that exists on disk but holds no tracked file (ignored or untracked) yields no
      finding.
- [ ] A segment merely containing `app` (`webapp/`, `apps/`, `app.py`) is never read as the module root.
- [ ] A non-default `fastapi.module_root` (e.g. `src_app`) is the segment searched, not `app`.
- [ ] Outside a git repository, or when git fails, the check does not crash: the finding is skipped and
      the rest of `server-roots` still reports.
- [ ] Every existing kit-doctor case stays green.

## Business logic to cover
- Finding the module-root folders from the tracked file list: any depth, last-segment match rules as the
  FastAPI TDD side, one folder reported once even with many files.
- Coverage: a folder is covered when it equals a declared root or lies below one; a root merely sharing a
  prefix string (`backend/ap`) does not cover it.
- Gating on the addon being installed, and degrading quietly without git.
