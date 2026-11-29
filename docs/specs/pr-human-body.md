# Spec: simpler PR body — changed files tree and database table
Token profile: economy
Validation: auto

## Objective
The PR body shows a tree of the changed files and, when a migration is in the diff, a table
of the database changes; the agent-facing blocks are folded, so a human reads it quickly.

## Scope
- IN  :
  - a small kit script (path fixed by the plan) printing, from `git diff <base>...HEAD`,
    `### Changed files` and, when relevant, `### Database`, on stdout;
  - the PR template and its rules in `.claude/agents/github.md`, and the ship-side note
    where the main thread writes `docs/work/<slug>/pr-body.md`;
  - the PK32 / AMC10 order checks in `.claude/hooks/test-workflow-contracts.sh`, and any
    other check pinning the old order or the commit list.
- OUT : directory collapsing, per-file "look here" marks, a destructive-change signal, a
  `project.json` field, non-SQL migration tools, a live database; the Screenshots content;
  the Guarded files touched block content and its hook check; the PR language (English).

## Data model
none — the script only reads migration files present in the diff.

## Custom backend
NONE — local kit script, no network.

## Front surface
none — kit tooling and prompts.

## Behaviour

### `### Changed files`
- A fenced `text` block, tree drawn with `├──` / `└──` / `│`, sorted by path.
- Each file: `+` added, `~` modified, `-` deleted, then `+N −M` from `--numstat`
  (`bin` for a binary file). A rename shows `old → new`.
- Empty diff → section not printed.

### `### Database`
- Printed only when a `*.sql` file under a `migrations/` directory is in the diff.
- Table `| Table | Change | Detail | RLS | Rollback |`, one row per table touched, from
  `CREATE TABLE`, `ALTER TABLE … ADD/DROP/ALTER COLUMN`, `DROP TABLE`,
  `ENABLE ROW LEVEL SECURITY`, `CREATE/DROP POLICY`.
- Rollback `✔` when the migration has its down part as `/database:migration` writes it,
  `✘` otherwise.
- An unrecognised statement gives one `other` row naming the file, never silence.

### The PR body, in this order
Visible: summary line · `**Where to look**` (now also carries what `Uncertain` held) ·
`**Decided without you**` (auto / released record only) · `### Changed files` ·
`### Database` (when printed) · `**Screenshots**` (unchanged) · `**Gates**`.

Folded in `<details><summary>Review details</summary>` (blank line after `</summary>`):
`**Contract contradiction**`, `**Frozen cases**`, `**Open questions**`, `**Review**`,
`### Guarded files touched` (byte for byte, as today).

Removed: the `- <sha> <line>` commit list. Unchanged: empty blocks not written,
`--body-file`, no harness attribution.

Open for the plan gate: drop the `+ ~ -` marker and keep only `+N −M` (`deleted` for a
removed file), since `+ +70 −0` reads twice. Sample body validated by the user 2026-11-28.

Research notes: `guarded_block_check` in `enforce-git-workflow.sh` tests a substring of the
body, so the block inside `<details>` should pass with no hook change — confirm.
`plan-control-view` (in progress) adds a `Pour toi :` line to the PR body: if it is merged
first, that line becomes `**Plan**:` (English) and sits after `**Gates**`.

## Acceptance criteria
- [ ] On a fixture repo with added, modified, deleted, renamed and binary files, the tree
      matches a hand-written expected block exactly.
- [ ] No migration in the diff → no `### Database` section.
- [ ] A migration creating a table with an FK and 2 policies gives one row with its
      columns, the FK, `2 policies` and the rollback mark; a `DROP COLUMN` gives its row.
- [ ] An unrecognised statement gives an `other` row.
- [ ] `github.md` shows the new order, the `<details>` part, and no commit list; PK32 and
      AMC10 pin it and fail on the old order.
- [ ] A body with the guarded block inside `<details>` passes the git hook's check.
- [ ] Kit gates green: kit-lint, test-hooks, workflow contracts, kit-doctor, rules floor.

## Business logic to cover
Tree building, sorting and markers per change kind; Database presence condition; SQL
statement recognition and RLS counting; rollback detection; the `other` fallback; template
order and the guarded block accepted inside `<details>`.
