# Spec: shorter loop prompts
Token profile: economy
Validation: moi

Source: lever L3 = C3 of `docs/measurements/token-context-audit-2026-12-21.md`, plus the loop part of pass 5c of `docs/measurements/skills-audit-2026-12-21.md` (items L-20, L-21, L-22). Scope and depth chosen by the user, 2026-12-29.

## Objective
A usual pass reads fewer tokens of `/loop:orchestrate`, `/loop:plan`, `/loop:review` and `/loop:ship`, and no obligation of these prompts is lost.

## Scope
- IN  : the four prompts below; the files that receive the moved text; every place that cites or pins the moved text (suites, `/kit:doctor`, `install.sh`, overlays, agents, guides, other commands, docs).
- OUT : the other `/loop:*` prompts, except a citation to correct; the agents' prompts; C2, C5, L2, L4, L5, L6; the non-loop part of 5c; any change of behaviour of the loop, its gates, its hooks or its scripts; reinstalling the kit in the other projects (after the merge, on the user's go).

| Prompt | Today (lines, bytes) |
| --- | --- |
| `orchestrate.md` | 555, 38,545 |
| `ship.md` | 402, 25,423 |
| `plan.md` | 448, 24,900 |
| `review.md` | 335, 18,303 |

### The usual pass
Main tree, one track, a remote, `moi`, not small, no Codex. What this pass needs stays in the prompt.

### The one test for each passage
1. An obligation or ban that the usual pass needs **stays**, in its shortest exact form.
2. A rare branch (candidates: small ticket, `auto` mode and blocked stop, forked or kit-local track, no remote, PR screenshots, Codex handoff, contract amendment) → moved to a file read on demand. The prompt keeps one line: the condition, checkable at that moment, and the path to read **before** acting.
3. A sentence that a hook's deny text, an always-loaded rule, or a file read at that same moment already says → deleted.
4. A reason, a measured fact or an anecdote → moved to the existing guide, or deleted when the guide already holds it.
5. A branch whose condition cannot be stated in one checkable line stays in the prompt.
6. When size and rule 1 conflict, rule 1 wins and the size is reported.

## Data model
none

## Custom backend
NONE — kit text and tooling only.

## Front surface
none

## Acceptance criteria
- [ ] 1. A coverage table in the plan lists every obligation, ban, exact command, exact question text and number of the four prompts as they are today, each with its destination: kept, moved (file), or deleted (the path that already says it). Nothing is left without a destination.
- [ ] 2. Each moved branch has one line in the prompt with its condition and its path, placed before the step where the branch acts; no moved file is needed to know that it must be read.
- [ ] 3. The strings a hook or a script reads (gate headers and first lines, record commands, handoff and plan fields, overlay slot names) are unchanged.
- [ ] 4. The size of each prompt before and after is measured the same way and reported in lines and bytes; so is the total read by a usual pass, and by a pass that takes each moved branch. The usual pass reads at least 25 % less over the four prompts, or the plan says why not. No moved branch makes its own pass read more than 5 % more than today.
- [ ] 5. No existing suite case is dropped or weakened: a pin whose text moved follows it to the new file, and a new case fails when a pointer line or the file it names is missing.
- [ ] 6. No file of the kit cites a section, a step or a file that no longer exists.
- [ ] 7. A fresh install and an update both deliver the new files with the prompts that name them, in every profile, and a project's overlays still apply.
- [ ] 8. A reader with no context, given only the new texts, names the right next action for a set of situations covering the usual pass and each moved branch; the same set, run on today's texts, serves as the reference.
- [ ] 9. All kit suites and kit-lint are green.

## Business logic to cover
- Each pointer line and its target: present, and delivered by the installer in every profile.
- The update of an installed project: new files delivered, overlays kept.
- `/kit:doctor` resolving the new paths, and reporting a missing one.
- The contract cases that pin the four prompts, against the text's new location.

## Open questions for research
- Which strings of the four prompts are read by a hook, a script, `workflow.sh` or a suite?
- Which passages are repeated between these prompts, their guides, the always-loaded rules and the hooks' deny texts?
- Where do on-demand files belong so that `install.sh`, `/kit:doctor` and the prompt guard already treat them as kit prompts?
- Does a command's text stay in context for the whole session once read, so that a branch read later costs only its own size?
- Which moved branches would be needed in most real passes, and so should stay?
