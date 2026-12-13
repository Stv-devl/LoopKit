# Research: docs refresh — close the docs audit register (entry: docs/specs/docs-refresh.md)
Token profile: economy

Input list: `docs/audits/docs.md` (run D1, local and git-ignored, `.gitignore:116`): each entry already
carries file:line, the wrong claim, the evidence and the fix; this research does not repeat them. It maps
what the edits can break.

## Pattern to follow
Earlier doc-alignment passes edited docs in place and kept every pinned sentence intact
(test-workflow-contracts.sh is the pin suite). Same shape here: a prose edit per register entry, no restyle.

## Wiring points
- Docs shipped to targets: `install.sh:863` Claude_Workflows.md, `:867` ADAPTATION.md, `:873` research-cache/settled.md,
  all through `copy_file` (`install.sh:113-127`: absent → copy; present → `<dst>.new`, no backup). Docs are not in
  `.claude/kit-manifest` (`write_manifest`, `install.sh:213-215`) nor in `CWK_KIT_CODE`.
- `KIT_DOCS` (`kit-doctor.py:1009-1010`) = CLAUDE.md, AGENTS.md, docs/Claude_Workflows.md, docs/ADAPTATION.md,
  docs/measuring-the-loop.md; only reader `scanned_docs()` (`:1046-1056`, filters `is_file`), consumed by
  check_shipped_paths (`:1171`), check_command_references (`:1214`), `_plain` (`:1279`), check_agent_references (`:1328`).
  So measuring-the-loop.md is already scanned when present; shipping it makes its `.claude/` paths checked in targets too.
- `/kit:doctor` prose `.claude/commands/kit/doctor.md:157` says "the two docs/ files the installer ships".

## Reusable
`copy_file` for the new shipped doc; test-install.sh's KO case (`:696-716`, ADAPTATION.md edited locally → `.new`)
is the pattern for a shipped-doc assertion.

## Blast radius
- **Pinned sentences** (test-workflow-contracts.sh unless noted) in edited files — must survive the rewrite:
  - README.md: `14 subagents` ≥ 2 and no `13 subagents` (:1618-1619 AMC14); `Release` question (:1662);
    `loop-record.py --clear`, resumes in `moi` (:1682); `one yes/no` (:1730); negatives `in your own terminal` (:1729),
    `one line per commit` (:2077), `Uncertain` (:2082), a bare `/loop:orchestrate docs/specs/<slug>.md` line (:442);
    `.claude/kit-manifest` (:1347).
  - docs/RATIONALE.md: negative `contract, stops.` (:416).
  - docs/Claude_Workflows.md: `Impeccable` (:69), `ne juge pas le mouvement`/`motifs de code connus` (:100-101),
    negative `**s'arrête** — tu relis les critères` (:425), needle loops (:570, :590), `--patch` (:602),
    `formes strictes` (:608), `## Hors boucle` (:789), `git push`/`gh pr` (:1483-1484), `Kit release` (:1732),
    `jamais en kit-local` (:1824), negatives `une ligne par commit` (:2078), `Uncertain` (:2083).
  - docs/ADAPTATION.md: `22.18`, `impeccable init` (:70-71); `patterns/motion.md` (:102); negative `et s'arrêter là` (:441);
    `## 14. Chemins gardés` + needle loops (:514-586); `Read(!.env.example)`, `permissions.deny`, `sandbox.enabled`
    (:559-561); negative `merge their .new copies` (:588); `## 15. Permissions étroites` (:595);
    `**deploy.yml** est **assemblé**` (:762); `check requis \`kit\`` (:865); PK12/PK18 sections (:1237, :1321);
    `.claude/kit-manifest` (:1348).
  - CLAUDE.md: `je lance`, `cd dir;` (:974-975); `**Never write any file from the shell**` -A2 (:781);
    Kit-code line names `prompts` and `.claude/overlays/` (:1345, PK19); `Agents: \`.claude/agents/\` (14)` (:1593-1595).
  - .claude/guides/ship.md: `## Why \`critical\` arms an audit` (:1258).
  - .claude/guides/review/correctness.md: `data_client.shared_dirs`, no `project.json\`, N entries` (:1316-1318).
  - .claude/commands/loop/ship.md: negatives `impeccable` (:55), `blocks both` (:592); :956-957; overlay sections;
    test-audit-surface.sh:431 awk-parses it. Line ~113 itself is not pinned.
  - addons/fastapi/README.md: sections `### 3.`..`### 5.` (:1350).
  - templates/lefthook.yml: test-install.sh:374-408 `cmp` the installed copy against the template (byte equality, no text pin) — editing the comment is safe.
- **PK16 slot-line grep** over `.claude/` (prior pass): a guide sentence shaped like a `**Project slot \`x\`**` line would count.
- **Rules floor**: CLAUDE.md 140/140 lines (slack 0); 05-testing.md 68/70 (slack 2); core total 518/520
  (test-rules-floor.sh:5 CORE_CEILING, also test-workflow-contracts.sh:989). D-39 (add the bug entry to CLAUDE.md's block)
  must free a line in CLAUDE.md first; D-26 must not grow 05-testing.md past 70.
- **Not pinned** (free to reword): docs/measuring-the-loop.md, docs/refonte-loopkit.md, guides orchestrate/11-token-budget/
  00-project/01-stack/02-architecture/03-conventions/04-state/10-worktrees prose, install.sh comments and echo texts,
  kit-measure.py docstring, kit/doctor.md:157, addons/supabase/README.md.

## Live DB state
n/a

## External surface
n/a — no third party; every claim is checked against the repo.

## Traps (points of vigilance for the review)
- A reword that drops or rewrites a pinned sentence (list above) breaks test-workflow-contracts; the negatives
  (`contract, stops.`, `merge their .new copies`, `Uncertain`, `une ligne par commit`, `je lance`) must not reappear.
- CLAUDE.md has zero slack: adding the bug entry without freeing a line fails test-rules-floor and the doctor's rules-budget.
- A new guide sentence must not look like a PK16 slot line.
- Kit-code edits prompt the user (CWK_KIT_CODE, hook-guarded.sh:54-67): install.sh, .claude/hooks/kit-doctor.py,
  .claude/hooks/kit-measure.py, addons/*/README.md (`addons/*` is kit code). templates/, .claude/commands, guides, rules, docs are not.
- Shipping measuring-the-loop.md: in an existing target the copy lands as `.new` (copy_file), like the other docs; its
  `.claude/` paths then enter check_shipped_paths in targets — each must exist in a target (kit-measure.py, hook-timings-report.sh).
- The three shipped-docs sets must end up one: install.sh copies, KIT_DOCS, kit/doctor.md:157 prose (D-43).
- Every new count written into a doc (agents, commands, hooks, thresholds) must be re-counted on the tree, not copied from the register.
- Each fix is the register's fix, not a rewrite of the surrounding section (spec OUT: no restyle).

## Open questions
1. D-39: which line of CLAUDE.md gives way for the bug entry (zero slack)? Proposed: merge the `simple entry`/`small entry` lines of the workflow block or fold the bug entry into the `simple entry` line as `simple entry : /loop:spec · bug: /loop:debug`, keeping 140 lines.
2. D-42: shipping measuring-the-loop.md — `copy_file` (absent → copy, present → `.new`) like the other docs? Proposed: yes, same function, plus a test-install assertion that a fresh install holds it.
3. D-26: the 05-testing.md matcher sentence — reword in place within 70 lines? Proposed: "The matcher keys on a filename boundary, anywhere in the tree:" replacing "under `src/` or `shared/`", same line count.
