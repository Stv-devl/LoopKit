# The rules index — how rules load, and where a new line goes

Read when adding, moving or cutting a line of `CLAUDE.md` or `.claude/rules/`.
`CLAUDE.md` keeps one line pointing here.

## What makes a rule load

Claude Code walks `.claude/rules/` itself, and also follows the `@` lines of `CLAUDE.md`:

| `@` line | `paths:` header | The rule loads |
| --- | --- | --- |
| yes | no | at launch, in every session: the kit's normal form |
| no | yes | on demand, once a matching file is read or written |
| yes | yes | at launch: the `@` line cancels `paths:`, in silence |
| no | no | nothing holds it back: it loads at launch, outside the index |

`/kit:doctor`'s `rules-loaded` accepts the first two and reports the others. Only
`07-backend.md` (FastAPI addon) is scoped today. **A new file is written before its scoped
rule arrives**: whoever creates one is told by its prompt to read the rule first.
Measurements: `docs/research-cache/claude-code-path-rules.md`.

## Every rule declares a line budget

A `<!-- budget: N -->` comment on its first line, after the `paths:` header when it has one; `/kit:doctor`'s `rules-budget`
fails when a file passes it, and `test-rules-floor.sh` holds the total. The
budget is not tidiness: these files are re-read in full by every session **and by
the agents not marked `omitClaudeMd`**, so a paragraph added there is a paragraph multiplied by the
whole fan-out of the loop. Passing a budget is a decision — raise the number in
the same commit, and say what it bought.

The agents marked `omitClaudeMd` load none of them: a new obligation that binds the decisions or
the tool calls of one of them also goes into its prompt. Find them with
`grep -l '^omitClaudeMd: true' .claude/agents/*.md`.

## Three exits for anything that does not fit, in this order

1. **A hook's deny text already says it** → delete. The deny fires at the exact
   moment, names the file and prints the way out. Describing a refusal in a rule
   is paid by every session to prevent an attempt the hook stops for free.
2. **A pattern or template is read at the moment it applies** → move it there.
   That is why no settled fact lives in `01-stack.md` any more.
3. **It is a retrospective** → `.claude/guides/`, same authority, loaded by
   nobody, read when something names it by path.

The line that decides between 3 and staying: **a trap stays in the rule, a
retrospective goes to the guide.** A trap changes what an agent does when it has
never met it. And a whole rule moves out only when **something names it at the
moment it applies** — `05-testing.md` never qualifies, its freeze fires on a
write nobody announced.

## The gates run once or twice, never zero

`/loop:ship` runs them before every commit, on this machine — that copy exists
whatever the project's remote. When the project has one, `.github/workflows/ci.yml`
runs them again where nobody can skip them; a green CI is then not a reason to
stop running `/loop:ship`, since it reports on a diff already pushed. No remote →
no workflow installed at all, and the gates are unchanged
(`.claude/skills/templates/ci.md`).

## Why the loop's gates come in two kinds

`/loop:interface` and `/loop:plan` fix **what is to be built** — the retained
proposal is what makes `/loop:review` scoring a divergence as Major honest, and
the printed test plan is the last point where changing "correct" is free, since
those test files freeze right after. Neither substitutes for the other and
neither proceeds on silence. `/loop:ship`'s gates and `/loop:tracks`' fork decide
**what leaves the machine**, never what it should be.
