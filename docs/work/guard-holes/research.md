# Research: guard-holes   (entry: docs/specs/guard-holes.md)
Token profile: critical

Three explorers (git grammar · scratchpad exemption · real asks from kit-health logs and
transcripts), 2026-12-20, rerun after a cut. Abbreviations: `EGW` =
`.claude/hooks/enforce-git-workflow.sh`, `PDC` = `.claude/hooks/prevent-destructive-commands.sh`,
`SGT` = `.claude/hooks/shell_targets.py`, `GG` = `.claude/hooks/fixtures/_harness/git-guard.jsonl`,
`SG` = `.claude/hooks/fixtures/_harness/shell-guard.jsonl`.

## Pattern to follow
- **Item 1 (git add).** Extend the strict grammar that already exists. `EGW:2748-2750` defines
  the classes: `safe='[A-Za-z0-9._/@+-]+'`, `word` (safe plus `:`), and `double`/`single` (quoted,
  excluding `$`, backtick and `\`, but **including space**). The add form is
  `^git( -C ($safe))? (add|stage)( --)?(( $safe)+)$`. `grammar_strict` runs on raw `$COMMAND`
  (`EGW:2779`), which is trimmed and has every control character rejected (`EGW:2754-2756`).
  `grammar_add_ok` (`EGW:2730-2744`) splits paths on whitespace with no dequote, and rejects
  through `grammar_value_ok` (`EGW:2726-2728`: leading `-`, `.`, `/../`) and `[[ -d "$full" ]]`.
  `-C` resolves against `BASE_DIR` (= hook cwd, `EGW:225`).
- **Item 2 (scratchpad).** `guard_classify_outside` (`PDC:817-838`) already carries a `/tmp`
  exemption (`:832-835`) that excludes `rm-r`, `flag-r` and `cfg` by name. The scratchpad
  exemption slots in at the same place, for `cfg` and `flag-r` only.
- **Item 3 (reason).** The reason strings sit as named variables or functions near the top
  (`PUSH_REASON`, `FORCE_REASON`, `commit_reason`, `add_reason()`, `merge_reason`:
  `EGW:192-214`). "Not a plain git call" is inline, and emitted only at `EGW:2808`.
- **Item 4 (word test).** The parser already knows when `git` is a command word. In `walk`, `prog`
  is computed after prefixes and assignments (`EGW:1899-1907`), and git is a call only when
  `prog` is `git` or ends in `/git` (`EGW:1949`). A git token that is the argument of another
  program sets `unread` (`EGW:1951-1952`). `eval` is handled at `EGW:1917`, and `sh -c` recursion
  at `EGW:1923-1948`. `segments()` is at `EGW:428-439`. Prefix lists: `EGW:280` and
  `SGT:119`/`SGT:1310-1343`.

## Wiring points
- `grammar_decide` (`EGW:2775`) is called once at `EGW:2811`, and `grammar_triggered` at
  `EGW:2714-2724`. The trigger fires when a PARSED row's effective sub is
  add/stage/commit/switch, or when `grammar_uncertain && grammar_words`.
- `grammar_uncertain` (`EGW:2704-2709`) is true for any of: `PARSE_TRUSTED!=1`,
  `PARSE_FAILED`, `GIT_LOOSE`, `blank_has_live_special` (`EGW:2668-2701`), a CR, or a `?` row.
- `grammar_word` (`EGW:2655-2657`) is a regex only, with no command position: `git` followed by
  a non-word character, plus add/stage/commit/switch, both case-sensitive. `grammar_words`
  (`EGW:2659-2661`) checks BLANK, then BLANK_NORM.
- Why `git worktree add` and `git remote add` ask today: `worktree` and `remote` are missing from
  `READ_SUBS` (`EGW:316-318`), so `GIT_LOOSE=1` (`EGW:1825-1826`). That makes the parse
  uncertain, and the word `add` then matches. The ask depends on the word: `git remote remove up`
  gets no ask. PARSED rows carry the sub in column 1 (`EGW:1867`), so `grammar_decide` can name
  worktree/remote without new parsing.
- The shell guard reads stdin at `PDC:25` and extracts `.tool_input.command` (`:28`) and `.cwd`
  (`:253`). `GUARD_BASE` is the cwd, else `CLAUDE_PROJECT_DIR`, else `PWD` (`PDC:253-255`).
  Nothing in `.claude/hooks/`, `.claude/scripts/` or `addons/` reads `scratchpad_dir` today.
- `GUARD_ASK_O` is filled at `PDC:836` when `cwk_guard_rel` fails (the target is outside the
  project), except for `into` and `mkdir` (`PDC:913-915`). The ask is at `PDC:1203-1205`:
  "This writes outside the project ($GUARD_ASK_O)…", with value `"<target> by <verb>"`.
  In-project `cfg`/`flag-r` targets use a different branch (`GUARD_ASK_F`, `PDC:800`,
  `:1200-1202`), which this pass does not touch.
- Auto mode: both hooks route through `ask()`. In auto mode it becomes
  `decide deny "auto mode — blocked stop: …"` (`EGW:178-190`, `PDC:76-81`, `cwk_auto_mode` at
  `.claude/hooks/hook-guarded.sh:590`). A pass is no output and exit 0 (`EGW:2813`), so it is
  never a blocked stop.

## Reusable
- Python path helpers in `SGT`:
  - `under(path, root)` at `SGT:2183`: equal **or** below, so it is not strict.
  - `under_tmp` at `:2179`.
  - `tmp_physical` at `:2187-2225`: walks `/tmp` paths with symlinks and `..` after links, and
    returns None, `"?"` or the physical path.
  - `link_side` at `:2417`, `in_project` at `:2400`, `kit_cwd_ok` at `:1508`.
- Bash path helpers:
  - `cwk_guard_rel` (`hook-guarded.sh:522-545`), with `__cwk_guard_norm` and `__cwk_cd_pwd`.
  - `guard_is_root_or_above` (`PDC:761-766`).
- The resolver normalises targets: `target()` (`SGT:2427`) applies `normpath`, and `/tmp` targets
  are resolved through links. A `/tmp` row that cannot be resolved is already `?` and asks
  earlier (`PDC:1133`), before `guard_classify_outside`.
- No per-word dequote helper exists in bash. `NORM`/`BLANK_NORM` (`EGW:130-149`) strip every
  quote globally, and are read-only views. There is one in-grammar precedent: the commit `-C`
  tree has its outer quote stripped at `EGW:2785-2786`.
- Test harness:
  - Git cases are one JSON line each in GG: `{id, verdict, command, reason, setup?, cwd?}`, run by
    `run_git_guard_cases` (`test-hooks.sh:1010-1052`). The harness refuses duplicate ids and an
    ask without a reason.
  - Shell-guard cases are in SG, run by `run_shell_guard_cases` (`test-hooks.sh:961-1008`). Its
    jq builder (`:997-1003`) emits only `{tool_name, tool_input.command, cwd}`.
  - Setups come from `run_case` (`test-hooks.sh:115-160`), with placeholders
    `__PROJECT_ROOT__` and others.
  - Whole set: `.claude/scripts/kit-suites.sh`.

## Blast radius
- No code copy. `grammar_strict|grammar_word|grammar_add_ok` exist only in EGW, and
  `guard_classify_outside` only in PDC. The structural assert at `test-hooks.sh:3998-4000` requires
  exactly one definition, plus `# cwk-guard-api: 6` in SGT. `addons/` has no copy of either hook.
  `kit-doctor.py:981` only lists suite names.
- Existing cases that this spec's behaviour contradicts:
  - **G14.18** (GG:179) `git add 'src/x.ts'` expects an ask. Acceptance criterion 1 makes it a
    pass.
  - **Worktree/remote reason** cases expecting "not a plain git call": G14.70 (GG:219), G16.079
    (GG:351), G17.75 (GG:480), G22.115.2 (GG:669), G22.116 (GG:670), G22.117 (GG:671), G22.129
    (GG:687).
  - These clash with acceptance criterion 8 ("every existing case still passes unchanged"). See
    open question 1.
- Unaffected cases:
  - G14.137 (GG:267) `git add src/x.t[s]` (unquoted glob) stays an ask.
  - GG:261-262 `git add "-A"` and `git add "."` stay asks.
  - AJ2 (`test-hooks.sh:8646`, `git switch main`) is unaffected.
  - The alias rows G16.050-054 and G16.119-123 already say "worktree add".
  - Fixtures `fixtures/enforce-git-workflow.sh/{13,50,87-90}` (commit/-C) keep the old text.
- Docs that quote the old text are historical specs and work files only (e.g.
  `docs/specs/ask-journal-git-false-positive.md:9,31`, `git-guard-quoted-words.md:18`). No
  guide, rule or skill quotes it.
- After merge the projects pick up the fix by reinstall: agencestv, ecocrew, CRMperso.

## Live DB state
n/a (kit hooks only).

## External surface
- `scratchpad_dir` in the hook input: `docs/research-cache/claude-code-hook-input.md:24,28` lists
  it only among "other fields seen in the common table". The cache records no type, no
  guaranteed presence and no list of events. `[cache 2026-12-20?]`: the frontmatter date was not
  re-read. See open question 2.
- Real paths observed:
  - Today's shape is `/tmp/claude-1000/s/<id>/scratchpad` (this session, agencestv).
  - An older shape exists: `/tmp/claude-1000/-home-…-ecocrew/<uuid>/scratchpad/look/look.config.ts`
    (from `ecocrew/.claude/.kit-health.jsonl`).
  - Keying on the input field rather than a path pattern covers both shapes.

## Real asks measured (kit-health + transcripts, joined through toolUseID)
- "Writes outside the project" asks on a scratchpad target:
  - agencestv: 52 of its 57 outside asks. 31 are `cfg`, all on 2026-12-14 in session
    917120315816, on `…/scratchpad/pw/public-only.config.ts`. 21 are `flag-r` (12-11: 1,
    12-13: 6, 12-14: 14).
  - ecocrew: 2 `flag-r` and 1 `cfg`.
  - LoopKit and CRMperso: none.
  - Real shapes:
    - `pnpm exec playwright test --config <sp>/pw/public-only.config.ts e2e/x.spec.ts --workers=2 --output <sp>/pw/out-…`
    - `npx playwright test --project=public --output=<sp>/pw-fix-4 2>&1 | tail -25`
  - **Both `--output=<p>` and `--output <p>` occur.**
- "Not a plain git call": agencestv 78 rows (57 ask, 21 auto deny), LoopKit about 106, ecocrew
  13, CRMperso 10. The join is partial:
  - (a) `git add "src/app/[lang]/layout.tsx"` appears 19 times and the `confidentialite` page 6
    times. No ask record was joined, but GG G14.18 proves that a quoted add asks today.
    `:(literal)` was never seen.
  - (b) Three real shapes:
    - `git remote add origin https://github.com/…`
    - `git -C <project> worktree add <sibling> <branch>`
    - `git worktree add .claude/worktrees/<x> -b feat/<x> main`
  - (c) A confirmed false positive in LoopKit session 651f0772: a
    `grep -n -E '…echo \$\(git commit|eval )' …` with the git text inside single quotes. A
    likely second: `python3 .claude/hooks/kit-health.py finding … --summary "env -S'git commit' without \$ …"`.
  - (d) Outside the spec: `git switch main` (no `-c`). 7 asks joined in agencestv, plus
    `git switch main && git fetch origin && git merge --ff-only origin/main`. See open question 3.
- Expected leftovers that stay asks:
  - `git -C <x> add docs/stories` (a directory), `git add .claude`
  - `git -C <x> add -A`, `git add -f …`

## Traps (points of vigilance for the review)
- The existing `double`/`single` classes allow **space**. Reusing them for add paths would pass
  `git add 'a b'`, which the spec keeps asking. A new quoted path class must exclude space, `$`,
  backtick, `\` and the other quote character.
- `[`/`]` must be accepted **only inside quotes**. Unquoted `src/x.t[s]` (G14.137) is a live glob
  and stays an ask.
- `:(literal)` must be stripped before `grammar_value_ok` and the `-d` test. Otherwise a literal
  pathspec naming a directory (`':(literal)src'`) or `':(literal)-A'` / `':(literal)../x'`
  slips past the checks.
- `grammar_add_ok` splits on whitespace after the regex. Quote removal has to happen per word,
  so `'x' "y"` gives two clean paths, never a path that still holds a quote.
- `grammar_add_ok` never checks that an absolute path lies inside the tree (only `..` is
  refused). This predates the pass. Do not widen it by accepting quoted absolute paths
  carelessly.
- `-C` stays `$safe`. A quoted `-C` tree is out of scope unless the plan says otherwise.
- `under()` is not strict. `scratchpad_dir` itself must still ask, so the check needs an explicit
  `!=`, and the comparison must use the physical path on both sides (`tmp_physical` / realpath
  of the field).
- `scratchpad_dir` is untrusted input. Accept it only when it is absolute, exists, is a directory
  and resolves under `/tmp`. Otherwise the ask stays, with no other effect.
- `rm-r` into the scratchpad must keep asking. Any other `/tmp` path for `cfg`/`flag-r` must keep
  asking too, including a sibling session's scratchpad.
- The resolver's argv is fixed at 3 (`SGT:3043`). Passing the field into python changes the
  contract and the `cwk-guard-api` version asserted at `test-hooks.sh:4000`. A bash-side check
  in `guard_classify_outside` avoids that.
- Item 4 must keep these as asks: `eval "git add $x"`, `bash -c "git commit -m $m"`, `$GIT add x`,
  `env git add $x`, `command git add $f`. GG has no case for `$GIT`, `env git add $x` or
  `command git add $f` today. Add them as must-stay-ask cases before relaxing anything.
- The worktree/remote reason must stay an **ask**. In auto mode it must still become a blocked
  stop. Only the text changes.
- The new reason must not reach `git remote remove`, `git worktree list` or the alias rows
  (`git wa …`), which already have their own text.

## Open questions
1. **Existing cases.** Acceptance criterion 8 says every existing case passes unchanged, but
   G14.18 (quoted add → ask) and seven worktree/remote rows (reason "not a plain git call")
   contradict acceptance criteria 1 and 6 by construction. Do we amend these 8 rows in GG
   (verdict for G14.18, reason for the seven), as recorded exceptions in the plan, and reword
   acceptance criterion 8 to "every other case unchanged"?
2. **`scratchpad_dir` presence.** The field is documented only as "seen". Does Claude Code send it
   in a PreToolUse Bash hook input, in both main and subagent sessions? It can be settled by one
   observation: a temporary hook that logs only the input's key names, or a doc fetch by
   `doc-researcher`. If the field is absent the exemption is fail-safe (the ask stays), but the
   item delivers nothing. Settle it before the plan, or ship it fail-safe and measure after?
3. **`git switch main`** (7 real asks in agencestv) is in neither IN nor OUT. Add an OUT line
   ("switching to an existing branch keeps its ask"), or widen the pass?
