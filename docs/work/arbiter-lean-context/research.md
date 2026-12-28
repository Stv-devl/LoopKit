# Research: arbiter-lean-context   (entry: docs/specs/arbiter-lean-context.md)
Token profile: economy

## Pattern to follow
- `.claude/agents/reviewer.md:36` and `verifier.md:37`: a `## Project context (load it yourself — you inherit nothing)` section that names the files to read. `arbiter.md` has none.
- `addons/fastapi/README.md:221-228`: the three `/backend:*` audits already run without `CLAUDE.md` (`agent: Explore`), so each one opens by naming the rule files it must read.
- `docs/work/slim-rules/plan.md`: the coverage table (each obligation with its destination).

## Wiring points
- `.claude/agents/arbiter.md:1-6`: frontmatter `name`, `description`, `tools`, `model: inherit`.
- `.claude/settings.json:264-283`: `SubagentStop`, matcher `^arbiter$` → `loop-record.py`. It reads `agent_type`, `last_assistant_message` and the transcript; nothing from the frontmatter except `name`, nothing from the loaded context (`loop-record.py:583-600`).
- `.claude/hooks/test-workflow-contracts.sh:2185-2192` (AMC5), `:2545-2549` (PK61, PK62), `:2732-2734` (PK76, PK77): the checks on `arbiter.md` that must stay green.

## Reusable
- Suite helpers `pk`, `has`, `has_in`, `lacks`, `rp_has` in `test-workflow-contracts.sh`.

## Obligations the arbiter loses
PreToolUse hooks also fire on a subagent's calls (`tdd-freeze-tests.sh:114-115`; no agent filter in `settings.json`).

| Obligation | Source | In `arbiter.md` today | Enforced on its calls |
| --- | --- | --- | --- |
| Never read a secret file | `CLAUDE.md`, Protected Files | only "a write to secrets: never" | yes: deny list, `protect-files.sh` (Read, Grep, Glob), `prevent-destructive-commands.sh:218-308` (Bash) |
| No file written from the shell | `CLAUDE.md`, Destructive Commands | yes ("never a write") | partly |
| Destructive commands | `CLAUDE.md` | merge, force-push, history only | yes: `prevent-destructive-commands.sh` |
| Inline programs (`python3 -`, `node -e`, heredoc) | `CLAUDE.md` | **no** — the six agents of PK59 have the line, `arbiter` is not in that list | partly |
| Command shape, kit script first | `CLAUDE.md` | yes | partly |
| Overlay read before a prompt is followed | `CLAUDE.md`, Protected Files | **no** | no |
| Test-first layers, freeze | `05-testing.md` | freeze mechanics only, no layer list | not on a judgement |
| Expected value from a source the code cannot reach | `05-testing.md` | **no**, though `plan.md:158-159` asks it to judge exactly that | no |
| Behaviour, not the call; never mock a pure function | `05-testing.md` | **no** | no |
| A bugfix opens with its failing case | `05-testing.md` | **no** | no |
| `Result<T>` asserts success and failure; no snapshot | `05-testing.md` | **no** | no |
| Architecture, `any`, memoization | `02`, `03` | **no** (matters for a fix design) | on the later write, by hooks |
| Schema change only through `/database:migration` | `06-database.md` | **no** (matters for a fix design) | no |
| Token profile, `critical` list | `11-token-budget.md` | **no** | no: not one of its decisions |
| Forbidden icons, in its message too | `CLAUDE.md` | **no** | Write and Edit only |
| English for technical text, French for the user | `03-conventions.md` | **no** | no |

## Blast radius
- **Parsers:** none breaks on an unknown frontmatter key: `kit-doctor.py:918,976` (anchored `^model:`, `^effort:`), the suites (same), `install.sh` (copies agents without parsing), CI (no parse).
- **Texts that become wrong** ("every subagent" loads the rules): `README.md:169,180-181`, `docs/RATIONALE.md:245-246`, `.claude/guides/rules-index.md:17-18`. Weaker: `.claude/guides/01-stack.md:21` (tells a past state), `docs/refonte-loopkit.md:20-21` (dated measurement).
- **Launch sites:** `plan.md:144,156-171`, `review.md:307-310`, `orchestrate.md:489-496`. None says "apply the rules"; none names a rule file.

## Live DB state
n/a. Past launches instead, read from the transcripts:
- first-turn context of `arbiter`, Opus: LoopKit 20,614 and 20,677 tokens (2026-12-27), agencestv 21,000 to 23,300, EcoCrew 29,800 to 32,400;
- in the last 70 launches, no rule, guide or overlay file was opened;
- rule files cited by name, over all launches found: `05-testing` in 5, `09-icons` in 2, `01-stack`, `02-architecture` and `04-state` in 1 each; the words "test-first" in 32. The count covers names only: a rule applied without being named is not seen.

## External surface
- `omitClaudeMd: true` starts the subagent "without the user, project, and local CLAUDE.md files"; managed policy files still load; ignored when the agent is the main session (`--agent`); Claude Code 2.1.271 or later. [fetched 2026-12-28, sub-agents page]
- Rules and `MEMORY.md`: not stated by the docs. Measured on 2.1.358: both are removed, the git status stays (spec, Known facts).
- A subdirectory's `CLAUDE.md` and path-scoped rules still load when the agent works there. [fetched, from a summary, not verbatim]
- What an older version does with the field: not documented, not tested. The same gap is already accepted for another key (`docs/ADAPTATION.md:569`).

## Installed projects
- Python layers and coverage live only in `.claude/rules/07-backend.md` and `fastapi.test_first_dirs` of `.claude/project.json`. Rules `01`, `02`, `04`, `06` differ per addon.
- `05-testing.md` differs too: `install.sh:780-781` rewrites the client file for Supabase.
- No `.claude/overlays/agents/arbiter.md` exists; only `agents/github.md` is seeded (`templates/overlays/agents/`).

## Traps (points of vigilance for the review)
- The prompt must not copy project-variable values (Python layers, coverage numbers): it names the file.
- Every line added is paid at each launch: the added text must stay far below the block removed.
- The ledger matches `^arbiter$`: `name: arbiter` and the verdict blocks do not move.
- `github` and the other agents still load the block: a doc sentence must name `arbiter` alone.
- `README.md` and `RATIONALE.md` sentences may be pinned by suites: check before rewording.
- The working tree holds an untracked file of another subject (`docs/measurements/post-quantum-2026-12-26.md`): never stage it.

## Open questions
- Testing rules: five lines in the prompt, with `05-testing.md` and `07-backend.md` named for the project values, or a mandatory read of the rule at each test decision?
