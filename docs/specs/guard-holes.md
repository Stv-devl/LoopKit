# Spec: guard-holes — four prompts the guards raise for no protection
Token profile: critical
Validation: moi

## Objective
Four shell-guard prompts measured in the 2026-12-20 hook audit stop firing where they protect
nothing, while every case that protects something keeps its prompt or deny:
1. `git add` on a quoted or bracketed path, or with the `:(literal)` prefix
   (Next.js App Router `src/app/[lang]/…`). Today it always gets "This is not a plain git call",
   and in auto mode a blocked stop.
2. A `cfg` (config load) or `flag-r` (folder-emptying tool option) target inside the session's own
   scratchpad. Today it always gets "This writes outside the project". agencestv on 2026-12-14
   raised 31 cfg and 14 flag-r of these.
3. `git worktree add` and `git remote add` still prompt, but with a reason that names what they do
   instead of the misleading "not a plain git call".
4. A command that is not a git call, but holds the word `git`, one of add/stage/commit/switch and a
   live `$`, no longer gets the git grammar prompt.

Source: the audit's claims, reviewers' and verifier's reports, summarised in the conversation of
2026-12-20 (scratch copy /tmp/claude-1000/s/199449871548/scratchpad/audit-hooks.md, not durable).
Verified facts the spec relies on:
- `grammar_strict` allows only `safe='[A-Za-z0-9._/@+-]+'` path words in its add form
  (`.claude/hooks/enforce-git-workflow.sh:2748-2750`). Quotes and `[` `]` are outside it, so
  `grammar_decide` asks (`:2808`).
- `guard_classify_outside` exempts `/tmp` targets but never `rm-r`, `flag-r` or `cfg`
  (`.claude/hooks/prevent-destructive-commands.sh:832-836`). The target goes to `GUARD_ASK_O`, which
  asks at `:1204`.
- The hook input carries `scratchpad_dir` (`docs/research-cache/claude-code-hook-input.md:24,28`).
- `grammar_word` matches `git` and add/stage/commit/switch anywhere in the blanked text when the
  parse is uncertain (`enforce-git-workflow.sh:2655-2661`, `grammar_uncertain` at `:2700`).

Threat model unchanged: a careless agent, not an adversarial one (bypass contortions stay known
limits). Since the pass relaxes kit guards, the profile is `critical`.

## Scope
- IN:
  - **Git add.** The `enforce-git-workflow.sh` grammar accepts a `git add`/`git stage` whose path
    words are single- or double-quoted, may contain `[` `]` (and the chars already allowed), or
    carry the exact `:(literal)` pathspec prefix. Each path is still checked by `grammar_add_ok`
    (no `..`, no leading `-`, not an existing directory) after quote removal. `git -C <tree> add`
    and the `--` separator keep working as today.
  - **Scratchpad.** `prevent-destructive-commands.sh` (and `shell_targets.py` if the resolution
    lives there) exempts `cfg` and `flag-r` targets that resolve strictly below the hook input's
    `scratchpad_dir`. Resolution happens after `..` and symlinks, and `scratchpad_dir` must be an
    absolute, existing directory under `/tmp`. If `scratchpad_dir` is absent, empty, relative,
    missing or outside `/tmp`, today's ask stays.
  - **Message.** A distinct reason for `git worktree add` and `git remote add` (still an ask).
  - **False positive.** The grammar word test stops treating as a git call a command where `git`
    is not a command word: an argument, a quoted pattern, part of a filename or data.
  - Cases for each behaviour in the kit's guard suites (`test-hooks.sh` and siblings). Any fixture
    copy kit-doctor or install checks is synchronised.
- OUT:
  - `rm-r` into the scratchpad. It keeps asking: a recursive delete stays the user's call.
  - Any other session's scratchpad, and any other `/tmp` path for `cfg`/`flag-r`.
  - Directory `git add` (`git add src`): keeps asking by design.
  - Unquoted bracketed paths (`git add src/app/[lang]/x`), which are a live bash glob. Quoted
    paths with spaces. Pathspec magic other than `:(literal)` (`:(glob)`, `:(exclude)`, `:!`, `:/`).
  - Push / PR / merge / main-integration asks, and every deny.
  - The perf items of the audit (one python call in prevent-destructive-commands, profiling
    enforce-git-workflow): separate passes.
  - Reinstalling projects: done on 2026-12-20, before this pass.

## Data model
none

## Custom backend
NONE — kit hooks only.

## Front surface
none. The kit surface is `.claude/hooks/enforce-git-workflow.sh`,
`.claude/hooks/prevent-destructive-commands.sh`, maybe `.claude/hooks/shell_targets.py`, and their
suites. The `addons/` hook copies are touched only if they duplicate these functions (research
confirms).

## Acceptance criteria
- [ ] `git add 'src/app/[lang]/layout.tsx'`, `git add "src/app/[lang]/page.tsx"`, `git add -- ':(literal)src/app/[lang]/layout.tsx'` and `git -C <project tree> add 'src/app/[slug]/x.tsx'` (files, inside the project) pass `enforce-git-workflow.sh` with no ask, in default and auto mode.
- [ ] A quoted path that names an existing directory, a path with `..`, a path starting with `-`, an unquoted bracketed path, `:(glob)…`/`:!…`/`:(exclude)…`, and a quoted path containing `$`, a backtick, `\` or a space still ask exactly as today.
- [ ] `playwright test -c <scratchpad_dir>/pw/cfg.ts` (cfg) and a `flag-r` option writing to `<scratchpad_dir>/out/` pass `prevent-destructive-commands.sh` with no ask when the input's `scratchpad_dir` is that directory.
- [ ] The same commands still ask "writes outside the project" when the target is another session's scratchpad, `scratchpad_dir` itself (not strictly below it), a path escaping it by `..` or by a symlink, or when `scratchpad_dir` is absent, relative, missing or not under `/tmp`.
- [ ] `rm -r <scratchpad_dir>/x` still asks.
- [ ] `git worktree add ../x feat/y` and `git remote add up <url>` still ask, with a reason naming worktree/remote creation, never the "not a plain git call" text.
- [ ] A non-git command holding `git` only as data and a live `$`, e.g. `for s in a b; do echo $s; done; grep -c 'git add' log.txt`, gets no ask from `enforce-git-workflow.sh`. `eval "git add $x"`, `bash -c "git commit -m $m"`, `$GIT add x`, `env git add $x` and `command git add $f` still ask.
- [ ] Every existing case in the kit guard suites still passes unchanged. The full kit suite set and `/kit:doctor` are green.

## Business logic to cover
- The git add grammar on quoted, bracketed and `:(literal)` paths: accepted forms, and each rejected neighbour named in OUT and the acceptance criteria.
- Scratchpad resolution: inside versus outside `scratchpad_dir`, escapes by `..` or symlink, and the missing, invalid or non-`/tmp` field. Only `cfg` and `flag-r` benefit; `rm-r` and the other verbs are unchanged.
- The distinct reason for worktree/remote add.
- The word test: `git` as a command word (bare, after env/command/wrappers, after `-C`) versus `git` as data, under a live `$`.
- In auto mode, the passes above produce no blocked stop, and the kept asks still turn into blocked stops.
