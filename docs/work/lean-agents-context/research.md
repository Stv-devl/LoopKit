# Research: lean-agents-context   (entry: docs/specs/lean-agents-context.md)
Token profile: economy

## Pattern to follow
- `.claude/agents/arbiter.md:6` (`omitClaudeMd: true`) and `:24-60`, "Project context (load it yourself — you inherit nothing)": what is not loaded, the bans, the overlay, then a table naming the rule file per kind of decision. Commit f4bbc45, merge 451693e.
- `docs/work/arbiter-lean-context/plan.md`, "Coverage table" and "Verification by launch": the two methods to reuse.

## Wiring points
- Frontmatter of `.claude/agents/{verifier,plan-critic,github,reviewer,e2e-tester,story-critic,story-writer}.md`. `reviewer`, `verifier`, `story-critic` and `story-writer` already have a "Project context (load it yourself…)" section; `plan-critic`, `github` and `e2e-tester` have none.
- `.claude/hooks/test-workflow-contracts.sh:2784-2834`: ALC1 to ALC7. **ALC7 (`alc_only_arbiter`) fails as soon as another agent carries the option.** ALC6 pins the wording "arbiter (omitClaudeMd)" in four docs.

## Reusable
- Suite helpers `pk`, `has`, `has_in`, `section`, `pr_flat`, and `alc_front`, `alc_option`, `alc_rules_exist`.
- `docs/research-cache/claude-code-subagent-context.md`, section 3: how to measure a first turn and prove an absence.

## What each agent loses
Common to the seven: the secret-file ban, the icon ban, and the line that sends an agent to its overlay. None of them states these today. PreToolUse hooks still fire on a subagent's calls, so the secret and destructive bans stay enforced (`docs/work/arbiter-lean-context/research.md`, "Obligations the arbiter loses").

| Agent | Leans on a rule without naming its file | Already in its prompt |
| --- | --- | --- |
| `reviewer` | `:36` sends to "the rule files your checklists name", but several checklist rows name none: `correctness.md` (user copy in a `ServiceError`, conditional hook), `security.md` (privileged keys, input validation), `db.md` (inline SQL), `ui.md` (query states) | read-only, inline programs, command shape, kit script shape |
| `verifier` | `:37` "`.claude/rules/` — the non-negotiables", `:54` "read the rule file": the folder, no file | the same |
| `plan-critic` | "the compact rule sections needed", "architecture arrows", "product invariants", class (d) "a violated architecture rule": no file named, `brief.md` included | read-only Bash, inline programs, command shape |
| `github` | "the project's user language" (no file). Its overlay is named for the `branches` slot only, while the shipped template also has "Local rules" and "Recipes" (`templates/overlays/agents/github.md`) | all the Git bans, exact command forms |
| `e2e-tester` | "skip what a unit test covers"; language of the copy it asserts | no shell write, no inline program, data safety through its skill |
| `story-critic` | "violates a non-negotiable rule": the list is in `story-gate-summary.md`, which it reads | read-only, inline programs, command shape |
| `story-writer` | nothing: it names `03-conventions.md` | writes only its assigned paths, no Bash |

## Blast radius
- **Parsers:** no hook, script or installer reads the frontmatter or the prompt of the seven in a way the key breaks. Their output blocks have no hook parser: findings reach `kit-gate-route.py` through the route file the main thread writes. The PR body of `github` is checked by `enforce-git-workflow.sh`, which does not depend on what the agent loads.
- **Suite cases that must stay green:** PK59 (inline programs), PK76 and PK77 (command shape), the RC cases (reviewer, verifier, plan-critic), `:33` (`model: inherit`), `:1563-1570` and `:1628` (github, e2e-tester).
- **Texts that become wrong** ("every subagent except arbiter"): `README.md:169,180-181`, `docs/RATIONALE.md:245-246`, `.claude/commands/kit/doctor.md:108-110,126`, `.claude/guides/rules-index.md:17-24`, `.claude/hooks/kit-doctor.py:1540,1579`. `kit-doctor.py:1467` and `01-stack.md:21` tell a past state: left as is.

## Live DB state
n/a. Transcripts instead: the launches and shares are in the spec, "Known facts".
The block weighs about 25,900 characters here (`CLAUDE.md` 7,667, nine rules 13,548, `MEMORY.md` 3,648 and its wrapper). It is larger in an installed project: `07-backend.md` alone adds 6,780.

## External surface
- `omitClaudeMd`: documented for `CLAUDE.md` files, Claude Code 2.1.271 or later; the removal of rules and `MEMORY.md` is measured, not promised. [cache 2026-12-28]
- Version here: 2.1.358, the one measured on 2026-12-28.

## Installed projects
- FastAPI adds `07-backend.md` and replaces `06`; Supabase replaces `01` and `06`; Next.js replaces `01`, `02` and `04`. The file names stay the same, so naming a file is enough, and `07-backend.md` must be named "when it exists".
- `reviewer` reaches `07-backend.md` through `tests-python.md:7`; `verifier` and `plan-critic` have no path to it today except the loaded block.
- Local rules reach an agent through `CLAUDE.md` or `.claude/overlays/<its path>`; only `CLAUDE.md` says to read the overlay, except for `github` (one slot) and the review checklists (`extra-checks`).

## Replay material for criterion 5
- **Reviews:** `docs/work/<slug>/fix-base` is a git tree. Each fix batch overwrites it, so it is the tree reviewed at round 1 only when the pass had two rounds. `git diff <Base> <tree>` and `git show <tree>:<path>` replay it without a checkout.

| Slug | Base, tree | Diff outside docs/work | Known at round 1 |
| --- | --- | --- | --- |
| `github-sync-local` | 98d00ba, ecfdf108dc | 3 files, +59 -2 | R1 Major, correctness |
| `git-guard-wrapped-push` | 0dd4ab0, 70d5e674a8 | 2 files, +75 -9 | F1 Major security, F2 Major tests |
| `kit-cwd-git-prefix` | 3bbd402, 1e229d6a7d | 3 files, +70 -2 | T1 Major tests, S1 Major correctness |
| `lean-loop-prompts` | 768357c, 40c3dbae03 | 20 files, +1000 -537 | F2 Major confirmed; F1 refuted by a verifier (text in `proof` of this pass, from the session) |

- **Plans:** no first version of a plan is kept; the critic's rewrites happen in place. The real findings survive in `route-plan-1.json`, so a case is rebuilt by putting a real defect back into the final plan. Candidates: `plan-control-view` (F1, class a), `github-sync-local` (F1 class a, F4 class b).
- **Every real case here is shell or prompt text.** None exercises the React, TypeScript or Python rules, which are the ones the agents stop loading. A planted application diff is needed beside the real cases.
- Cost per launch, measured: `reviewer` about $1.3, `verifier` and `plan-critic` about $1.

## Traps (points of vigilance for the review)
- An agent can find a replay's answer in `docs/work/<slug>/route-*.json`, `follow-ups.md`, `proof.md` or the later commits: its transcript must be searched for them, and a run that opened one does not count.
- Two runs of the same prompt differ: one run on each side proves nothing.
- No project value (coverage, Python layers, language) is copied into a prompt: the file is named.
- Every added line is paid at each launch; the total added must stay far below the block removed.
- `github` keeps every Git ban byte for byte: only additions.
- The output blocks do not move.
- The six OUT agents still load the block: no doc sentence may say that every agent skips it.
- `docs/measurements/post-quantum-2026-12-26.md` is another subject: never staged.

## Open questions
- Criterion 5 asks for "real cases, already judged". For `plan-critic` only rebuilt cases exist, and the application rules need a planted diff. Accept both as proof, beside the real reviews?
- The replay costs about 25 launches, roughly $25 in API-price equivalent. Accept it, or reduce to one run per side, with a weaker proof?
