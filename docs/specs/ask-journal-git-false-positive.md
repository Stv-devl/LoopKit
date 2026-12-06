# Spec: Ask journal and git-guard false positive
Token profile: critical
Validation: moi

## Objective
Every permission prompt a kit hook raises (`ask`) leaves one line in
`.claude/.kit-health.jsonl` and is counted by `/kit:doctor`, kit test runs stop
polluting that journal, and a read-only `grep` whose pattern quotes shell/git text
no longer gets the git guard's "not a plain git call" ask.

## Scope
- IN :
  1. **Ask journal.** One shared helper per language (bash `cwk_log_health_ask` in
     `hook-lib.sh`, a Python twin where Python hooks log), mirroring
     `cwk_log_health_deny`: same file, same fields, `event: "ask"`, same
     best-effort contract (a failed append never changes the decision), same
     `CWK_HEALTH_LOG=0` off-switch. Wired into **every** kit hook that emits an
     ask: `prevent-destructive-commands.sh`, `enforce-git-workflow.sh`,
     `enforce-architecture.py`, `protect-files.sh`, `tdd-freeze-tests.sh`, and the
     FastAPI addon hooks (`tdd_py_lib.py`, `enforce-backend-layers.py`,
     `tdd-require-red-py.py`, `tdd-freeze-tests-py.py`). Research confirms the
     exact list; an emitter found later is in scope.
  2. **Doctor summary.** `kit-doctor.py` `check_kit_health` counts asks per source
     next to the deny counts.
  3. **Test-noise leak.** Kit test runs (`test-hooks.sh` and the suites it calls)
     write nothing to the real project's `.kit-health.jsonl`. Today entries such as
     `gate:tests fail first/second/third` (145×) and `gate:boardgate fail one/two`
     land there despite `CWK_HEALTH_LOG=0`. Find each writer that ignores the
     switch (e.g. `kit-attempts.py`) or a suite that does not set it, and close it.
  4. **Git-guard false positive.** This exact call, alone in its Bash call, from the
     LoopKit root, currently gets the ask "This is not a plain git call…":
     `grep -nF '[[ "$msg" == "chore(pr-assets): add $branch "* ]] || return 1' /home/stevan/Travail/Projetperso/LoopKit/.claude/hooks/enforce-git-workflow.sh`
     A failing fixture reproduces it first, then the fix. Cause not verified yet
     (candidates: `git` inside a path argument, `$msg`/`$branch` expansion text,
     the `[[ … ]]` quoted text) — research names it.
- OUT :
  - Allowing `git switch <existing branch>` / `git update-index --chmod` without
    a prompt (separate pass).
  - Guarded-path grants (parked, user decision).
  - Recording whether the user accepted or refused an ask.
  - Purging the existing journal's historical noise.
  - Logging the FastAPI crash envelopes (`_crash_envelope`, the inline `_ask_on_crash` copies): they fire
    when the addon itself is broken (plan gate Q5, 2026-12-05).

## Data model
none — `.claude/.kit-health.jsonl` gains `event: "ask"` lines with the same
fields as deny lines (`ts`, `source`, `event`, `reason`, `file`).

## Custom backend
NONE — kit hooks only.

## Front surface
none — kit code: `.claude/hooks/`, `addons/fastapi/hooks/`.

## Acceptance criteria
- [ ] Each ask-emitting hook, given an input that makes it ask, prints the same
      `permissionDecision: "ask"` as before **and** appends exactly one line with
      `event: "ask"`, `source: "hook:<name>"`, and the reason.
- [ ] An allowed call appends nothing; a denied call still appends exactly one
      `deny` line (no double line when a path both asks and denies).
- [ ] With `CWK_HEALTH_LOG=0`, an ask appends nothing.
- [ ] An unwritable journal leaves the ask decision unchanged.
- [ ] `/kit:doctor` prints an ask count per source.
- [ ] After a full `test-hooks.sh` run, the real `.claude/.kit-health.jsonl` has
      gained no line.
- [ ] The grep above is no longer asked by the git guard; the fixture failed before
      the fix and passes after.
- [ ] Every existing git-guard fixture still passes: a real `git commit`,
      `git push`, `git merge` hidden in a chain, substitution, wrapper or
      `eval` keeps its ask/deny (security-auditor checks this at ship).

## Business logic to cover
- The ask helper writes one well-formed line, honours the off-switch, and never
  fails the hook.
- Every ask path of every listed hook goes through the helper.
- Doctor's summary counts asks separately from denies.
- Kit test runs cannot write to the real journal.
- The git guard tells a read-only command that merely quotes git/shell text apart
  from a real git call, without opening a path for a disguised one.
