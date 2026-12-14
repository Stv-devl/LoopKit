# Backlog

| Feature / story | Entry artifact | Pipeline | State | Shipped |
| --- | --- | --- | --- | --- |
| suites-sigpipe-flake — no `producer \| grep -q` under pipefail in kit suites + a check refusing new ones (docs/work/install-runtime-leak/follow-ups.md line 1) | docs/specs/suites-sigpipe-flake.md | light | IN LOOP | — |
| docs-refresh-minors — the 7 Minor follow-ups of the docs audit (docs/work/docs-refresh/follow-ups.md) | — | — | DRAFT | — |
| install-glob-path — copy_tree anchored `-path` exclusions miss when the kit path holds `[`, `*` or `?` (docs/work/install-runtime-leak/follow-ups.md line 2) | — | — | DRAFT | — |
| whole-tree-staging — find what stages the whole tree before each ship commit (untracked files like docs/work/nextjs-ci/pr-body-main.md get staged) | — | — | DRAFT | — |

States: DRAFT → READY → IN LOOP → SHIPPED, plus BLOCKED and DROPPED.
The state machine in `.claude/commands/loop/product.md` is the only description of them.
`Shipped`: the date `/loop:ship` moved the line, `YYYY-MM-DD`. `—` until then.
Order matters: among the `READY` lines, the topmost is the next one to build.
