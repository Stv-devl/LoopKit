# Spec: small token pass
Token profile: economy
Validation: moi

Source: levers C5 and L4 of `docs/measurements/token-context-audit-2026-12-21.md`; `docs/work/lean-loop-prompts/follow-ups.md` (PR #76); `docs/work/lean-agents-context/follow-ups.md` (PR #77); the skills-versus-agents discussion and the compaction probe of 2026-12-30. Scope chosen by the user, 2026-12-30.

## Objective
Sessions and agents load the backend rule and the rare Git procedures only when they need them, and the open Minors of PRs #76 and #77 that still act on the kit are closed, with no obligation lost.

## Scope
- IN  :
  1. **Minors.** Every open line of the two follow-up files that concerns a prompt, a guide, an overlay, a hook, a README or a suite. Each is fixed, or closed with a written reason.
  2. **C5.** `addons/fastapi/rules/07-backend.md` loads when Claude works on the backend, no longer in every session. The installer, `/kit:doctor` and the docs follow. The kit's false statement that a rule with no `@` line never loads is corrected wherever it appears.
  3. **L4.** `./workflow.sh --critical` stays accepted, leaves the session at medium effort and says so in one line. An explicit `--effort` still wins.
  4. **`github` agent.** The PR-screenshot procedure (publish, clean up) and "Merging a track back" move to guides read on demand.
  5. **Compaction note.** `docs/research-cache/` records what happens to an invoked command after a compaction.
- OUT :
  - Minors about the text of past `plan.md` and `proof.md` files: archives, closed without a correction.
  - Any change to what the loop, the Git gates or the hooks allow. One exception, which only tightens: the `git -C <root> worktree remove --force` Minor.
  - The effort of the gates and of `security-auditor` on a `critical` profile: stays `high`.
  - Path-scoping any other rule; shortening the text of `07-backend.md`.
  - Turning an agent into a skill; C4, L2, L5, L6; the non-loop part of 5c.
  - Reinstalling the kit in the three projects (after the merge, on the user's go).

### Known facts, 2026-12-30
- Official memory docs: a rule without `paths:` loads at launch with no `@` line needed; a rule with `paths:` loads when Claude works with matching files. An `@` import always loads, so the `@` line must go for `paths:` to have an effect.
- `workflow.py` already pins the session to medium; only a typed `--critical` raises it. The L4 gain is therefore nil for a user who never types it.
- Skills docs: an invoked skill keeps its first 5,000 tokens after a compaction, 25,000 for all. Observed otherwise: re-attached commands were often cut at 20,000 characters up to Claude Code 2.1.341 and never from 2.1.345. A probe on 2.1.358 (one process, manual `/compact`, commands of 38,000 and 24,000 characters) kept all 66 markers, with 6 in the summary. In a second probe that resumed with `claude -p --resume` before compacting, no command came back; not tested in an interactive session.

## Data model
none

## Custom backend
NONE — kit text and tooling only.

## Front surface
none

## Acceptance criteria
- [ ] 1. Every open line of the two follow-up files ends as fixed (with the file) or closed (with the reason). None is silently dropped.
- [ ] 2. The four `/loop:*` prompts of PR #76 still total at least 25 % less for a usual pass than before that PR, measured the same way.
- [ ] 3. With the FastAPI addon, `07-backend.md` is absent from a session that touches no backend file, and present once Claude works on one, including when the first action is to create a new backend file. This is observed in a real session, not deduced. If creation alone does not load it, something the agent always reads by then names it.
- [ ] 4. The paths that trigger the rule match the project's real backend root (`app/` and `backend/app/` are both cases), tests and migrations included.
- [ ] 5. Agents that rely on `07-backend.md` today still get it or read it before they judge or write backend code.
- [ ] 6. A fresh install wires the new form. An update of a project that has the old `@` line ends with the rule loaded on demand, or tells the user the one line to remove; a customised rule is never overwritten.
- [ ] 7. `/kit:doctor` accepts a rule that declares `paths:` and has no `@` line, reports one that has both, and no longer says that a rule without either never loads.
- [ ] 8. `./workflow.sh --critical` starts the session at medium effort and prints one line saying so; `--critical --effort high` gives high; `--critical` never reaches `claude`.
- [ ] 9. The `github` agent prompt keeps, for each moved procedure, one line with its condition and the guide to read before acting. Every ban, ask and exact command of `github.md` is still in the prompt or in the named guide. Its size before and after is reported.
- [ ] 10. The validation gate of the `github` agent (what runs alone, what needs the user's go) stays in the prompt, unchanged.
- [ ] 11. The compaction note gives the documented rule, the observation, the versions, the method and its limits, and is marked to be checked again after a Claude Code upgrade.
- [ ] 12. No existing suite case is dropped or weakened: a pin whose text moved follows it. A new case fails when a pointer line or the guide it names is missing.
- [ ] 13. A fresh install and an update both deliver the new guides, and a project's overlays still apply.
- [ ] 14. All kit suites and kit-lint are green.

## Business logic to cover
- The launcher's arguments with `--critical`, alone and with an explicit effort, at start and after a restart.
- `/kit:doctor` on each combination of `@` line and `paths:`.
- The installer wiring the backend rule: fresh install, update from the old form, customised rule.
- The forced worktree removal being refused when Git is given another tree.
- Each pointer line of the `github` agent and its guide: present, and delivered by the installer.
- The weak suite cases named by the two follow-up files.

## Open questions for research
- Does a path-scoped rule load when Claude creates a file, or only when it reads one? And inside a subagent, with and without `omitClaudeMd`?
- How does the installer know the backend root, and can the `paths:` list cover both layouts without a per-project edit?
- Which prompts and suites read `07-backend.md` by path or expect its `@` line?
- Which follow-up lines were already corrected before the merge of PR #77?
- Does a usual ship need any part of the PR-screenshot section, so that it should stay in the prompt?
