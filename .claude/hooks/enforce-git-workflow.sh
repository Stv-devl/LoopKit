#!/usr/bin/env bash
# cwk-guard-api: 6
#
# Hook: enforce-git-workflow
# Event: PreToolUse (Bash)
# Purpose: make the Git convention mechanical instead of declarative.
#
#   deny → committing on a protected branch, signing a commit; a `git add` (or
#          `git stage`) that forces, hides its paths, cancels the dry-run,
#          is not alone in its call (only git add/stage/status/diff/log may
#          come before it), or would stage a secret (`git add --dry-run`); a
#          `-C` value the shell expands (`$`, a backtick, a leading `~`, glob or
#          brace characters) is not resolved and denies as unconfirmed
#   ask  → a `git add` aimed at a directory that is not a repository the hook
#          can read safely (its git dir is not `.git`, `.git/worktrees/<name>` or
#          `.git/modules/<path>`, or its common dir is not the project's (the
#          project's own, a worktree or a submodule of it): a bare-clone worktree,
#          `--separate-git-dir`, a planted git dir, a `git init` repository inside
#          the project, a missing or non-repo directory): no dry-run, because
#          the git dir's own config could run code. The ask names the directory
#          and says the hook did not check what is staged. An argument naming a
#          secret (`.env*`, `*.pem`, `*.key`, `[.]credentials[.*]`) still denies there,
#          read from the argument text alone;
#          anything that touches the remote or merges into a protected branch;
#          a commit with --amend, --no-verify, --all, --include, --only,
#          --patch, --interactive or a pathspec; a switch/checkout that
#          discards or resets
#   foreign (python, every git call but add/stage): ask when a cd earlier in the
#          call moved it, or when it runs in a repository whose common dir is not
#          the project's: that repository's config can run programs on status/diff.
#          A read-only call after literal cds into the project passes; grep (allowlisted
#          options) and remote (-v, get-url) pass only when every cd and any absolute
#          `-C <dir>` share the session tree's own root, with no -c global; no GIT_* prefix
#   destructive (python, on the parsed call, a non-`!` alias expanded up to 5
#          hops): ask on git init, on a git config that is not a full-spelling
#          read (--get*, --list, get, list, one key), on clean without -n/-i, reset --hard, stash clear|drop or push|save with tracked changes,
#          branch -D/-M/-C/-f, update-ref on HEAD/refs/heads or --stdin, a
#          checkout/restore that overwrites `.`, `:/`, a glob, a directory or a
#          named file with uncommitted changes (`git diff --quiet HEAD`, under the
#          add dry-run's preconditions), a fetch into a local branch, upload-pack,
#          update-head-ok, an alias's worktree add outside .claude/worktrees/;
#          deny a checkout/restore that rewrites a test-first module or a test
#   pass → a git call whose subcommand (alias resolved) is add, stage, commit
#          or switch passes only as one whole strict form (`grammar_strict`;
#          add takes bare paths, or one-quoted paths that may hold `[`/`]` and
#          a `:(literal)` prefix: brackets without it need that exact file);
#          anything else asks, as the last decision. When the parsed calls are
#          uncertain (a call that is not read-only, a `-c` value, a hidden
#          or unread call), the words `git` and add/stage/commit/switch
#          trigger it, read on BLANK: on a flat line the quoted text of a
#          reader or of a kit script's arguments is blanked first, so a
#          `grep -n 'git add' f` is data. The parser keeps the denies and the
#          specific asks; it never decides a pass for such a call. One
#          exception, `grammar_git_inert`: every segment is a closed-list
#          program (grep, jq, echo, printf, cat, wc, head, tail, true, `:`,
#          loop keywords), none redirects but quietly (`<`, `<<<`, anything to
#          /dev/null, `>&N` with ASCII digits; any other token of `();<>|&`
#          holding `<` or `>` writes), and each `git` sits in a quoted word of its own with no
#          `$`, backtick or `\`: that call does not ask.
#
# When its parser cannot be trusted (python3 missing or failing, no end
# marker, a top-level parse failure) or a call holds more than 50 git calls,
# it fails closed on a raw word scan that reads through quotes: every
# `git add`/`git stage` is denied, every commit/switch/checkout asked.
#
# The convention itself lives in `.claude/agents/github.md` (the only copy).
# CLAUDE.md keeps one line saying all Git work goes through that agent; this
# hook is what holds when something bypasses it — a `git commit` typed straight
# into Bash never reads either file.
#
# Deliberate limits:
#   - the branch is read from the tool call's cwd, or from each git call's own
#     `-C`. A bare `cd` is not followed: a `cd` before a `git add` denies it,
#     before any other git call asks (the foreign rule). A wrapped merge / rebase
#     after a cd asks the same; other wrapped git calls (status, log) after a cd
#     are not caught by the foreign rule.
#   - wrappers that take options (`nice -n 5 git`, `env -i git`, `sudo git`) are
#     not unwrapped; the whole-text rules decide them. When git is its own token
#     behind such a wrapper, a raw scan also gives its push / send-pack (the push
#     asks) and merge / rebase (the plain path's work-tree and protected-branch
#     asks, on its `-C` / `--work-tree` / `--git-dir` target). That scan reads
#     BLANK, so a flat line's reader or kit-call quoted text is blanked first; it
#     reads words, not command positions: a `git` word passed to the wrapped program
#     (`timeout 5 grep git -C x push f`, `… merge f`) asks too. Git inside a
#     quoted script behind a wrapper (`sudo sh -c 'git -C . push'`) and a
#     wrapped alias (`timeout 5 git p`) get no such row.
#   - a `$(...)` or `bash -c` string shlex cannot read is skipped by the parsing
#     rules (a commit message with an apostrophe is the normal case), but when
#     the call names the four words the grammar ask now decides it; a top-level
#     command it cannot read falls back to a scan of the raw text.
#   - an `export GIT_DIR=...` (or GIT_WORK_TREE, GIT_CONFIG*) in an earlier
#     statement is not read, like a bare `cd`.
#   - the destructive rules live in the parser: with python3 missing or bad
#     only the floor answers. A wrapped or unreadable call (`timeout 5 git
#     clean -fdx`, a destructive call beside a heredoc shlex cannot read) gets
#     no verdict from them (harness-hardening.md, Open follow-ups).
#   - `ask` is not a block. It forces the permission prompt back in front of the
#     user even when the command would otherwise be auto-approved. That IS the
#     validation gate the convention asks for — the agent goes through it too.
#   - a `$` or backtick inside single quotes makes a line "uncertain" only when that same quoted
#     text holds `git` in any case (`sh -c 'git${IFS}commit'`, `echo 'git${IFS}commit' | sh`,
#     perl -e, python -c, env -S, a wrapper that re-parses it): the word fallback asks then. A
#     quoted `$` with no git in it (`grep -n 'add $b' f`, `trap 'rm -f "$tmp"' EXIT`) passes.
#     On a flat line a reader's or kit call's quoted text (`$` included) is blanked before this
#     reading; the `\` rule inside single quotes (`blank_has_live_special`) is unchanged.
#   - text a reader wrote to a file in an EARLIER Bash call and a later call runs is not followed
#     (within one line a write redirect or a writer option such as `sort -o` makes the line not
#     inert, so the word test asks); nor is a shell alias or function named like a
#     reader in the user's profile, nor a file named by a glob.
#     Deliberate limit: a variable set OUTSIDE the quotes and expanded inside a re-parsed quoted
#     text behind a wrapper (`G=git sudo sh -c '$G commit'`) is not seen.
#

set -e
# shellcheck disable=SC2034  # read by the sourced hook-lib.sh
CWK_GUARD_HOOK=1
source "$(dirname "${BASH_SOURCE[0]}")/hook-lib.sh"
cwk_require_jq
# shellcheck disable=SC2034  # read by hook-lib.sh's exit trap
CWK_DEGRADED_ASK=1
if ! declare -F cwk_config cwk_tdd_load cwk_cfg_reason cwk_installed cwk_kit_patterns cwk_log_health >/dev/null 2>&1 || [[ -z "${CWK_KIT_DENY:-}" ]]; then
    echo "BLOCKED: hook-lib.sh or hook-guarded.sh is older than this hook (no cwk_config/cwk_tdd_load/cwk_installed/cwk_kit_patterns/cwk_log_health or kit-code list), so this guard refuses rather than passes. The user re-copies the kit's .claude/hooks/ files from a terminal." >&2
    exit 2
fi
# Kit code (hook-guarded.sh): its writers are denied, and a call that brings it asks, only in a
# project the kit was installed into; the LoopKit repo keeps today's verdicts.
if cwk_installed; then KIT_INSTALLED=1; else KIT_INSTALLED=0; fi
KIT_PATTERNS="$(cwk_kit_patterns)"

INPUT=$(cat)

COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // empty')
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')

[[ -z "$COMMAND" ]] && exit 0
[[ -z "$CWD" ]] && CWD="${CLAUDE_PROJECT_DIR:-$PWD}"

# The command as the shell would glue it: quotes, `\` and `\`+newline removed.
NORM="${COMMAND//\\$'\n'/}"
NORM="${NORM//[\'\"\\]/}"

# Nothing git-shaped in either reading → cheapest possible exit.
printf '%s\n%s\n' "$COMMAND" "$NORM" | grep -qE 'git|\bgh\b' || exit 0

# BLANK: the command with the quoted text of a reader (grep, rg, jq, sed -n, echo, printf) and of a kit
# script's arguments turned into `_`, on a flat line only (`--blank-data-args`: plain characters, readers,
# filters, kit scripts, git/cd/ls/cat/pwd/true/: and `| || && ;`; anything else leaves the line raw). The
# checks that read a command as text read BLANK; the exact allow forms (`record_allow`, `grammar_strict`)
# and `parse_segments` keep `$COMMAND`. Any doubt (a failing, missing or stale helper, a length that does
# not match) leaves BLANK as the raw line.
BLANK="$COMMAND"
BLANK_OUT="$(python3 -I -B "$(dirname "${BASH_SOURCE[0]}")/shell_targets.py" --blank-data-args "$COMMAND" "${CLAUDE_PROJECT_DIR:-}" 2>/dev/null)" || BLANK_OUT=""
if [[ "${BLANK_OUT##*$'\n'}" == "#blank-end"$'\t'"${#COMMAND}" && "${#BLANK_OUT}" -gt "${#COMMAND}" ]]; then
    BLANK_TEXT="${BLANK_OUT%$'\n'*}"
    [[ "${#BLANK_TEXT}" -eq "${#COMMAND}" ]] && BLANK="$BLANK_TEXT"
fi
BLANK_NORM="${BLANK//\\$'\n'/}"
BLANK_NORM="${BLANK_NORM//[\'\"\\]/}"

# jq, never a heredoc: the reasons below interpolate $BRANCH, and a branch name
# holding a `"` produced unparseable JSON — dropped by the harness, so the gate
# silently disappeared. Only the authored `\n` is expanded;
# every other backslash is left alone.
decide() {
    local decision="$1" reason
    local cut=" [reason truncated]"
    cwk_cfg_reason "${2//\\n/$'\n'}"
    reason="$CWK_CFG_OUT"
    ((${#reason} > 4000)) && reason="${reason:0:$((4000 - ${#cut}))}$cut"
    if [[ "$decision" == "deny" || "$decision" == "ask" ]]; then
        cwk_log_health "$decision" "$reason"
    fi
    jq -n --arg d "$decision" --arg r "$reason" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: $d,
        permissionDecisionReason: $r
      }
    }'
    exit 0
}

deny() { decide "deny" "$1"; }
# In auto mode nobody answers an ask (docs/specs/agent-ia-trial-fixes.md, item 4): every ask of this hook
# is a blocked stop there. Auto is read from the session's own tree (the hook input cwd, else the
# project), never from a `-C` target: a `-C` into another repo or worktree must not escape it.
ask() {
    local tree="" base="${BASE_DIR:-$CWD}"
    if [[ -n "$base" ]]; then
        tree="$(git -c core.fsmonitor=false -C "$base" rev-parse --show-toplevel 2>/dev/null)" || tree=""
    fi
    if [[ -z "$tree" && -n "${CLAUDE_PROJECT_DIR:-}" ]]; then
        tree="$(git -c core.fsmonitor=false -C "$CLAUDE_PROJECT_DIR" rev-parse --show-toplevel 2>/dev/null)" || tree=""
    fi
    if [[ -n "$tree" ]] && cwk_auto_mode "$tree"; then
        decide "deny" "auto mode — blocked stop: $1"
    fi
    decide "ask" "$1"
}

PUSH_REASON="This pushes to a remote. Present the branch, the remote and what is being pushed, then let the user decide."
FORCE_REASON="This is a FORCE push: it overwrites remote history and can destroy commits other people have. Say which branch and why a normal push will not do, then let the user decide."
WORKTREE_REMOTE_REASON="This creates a git worktree or adds a remote (git worktree add / git remote add): it changes the repository's layout, so the user decides. Show the exact call, then let the user decide."
commit_reason() { printf '%s' "BLOCKED: never commit on '$1'.\\n\\nBranch first, then commit:\\n  git switch -c feat/<scope>   (or fix/, chore/)\\n\\n'$1' only ever receives merges, and a merge needs the user's go-ahead. A loop track already carries its feat/<slug> branch — use that one. Convention: .claude/agents/github.md"; }
ADD_HIDDEN_REASON="BLOCKED: this git add hides what it stages (\$, \$(…), backtick, pathspec file or git options). Name the paths literally, in a plain \`git add <paths>\`."
ADD_UNREADABLE_REASON="BLOCKED: unreadable git add — the hook could not read this call (a wrapper such as timeout, stdbuf or xargs, a cd before it, another command before it, or a parse failure). Run \`git add <paths>\` alone, as its own call, with literal paths (\`git -C <tree> add …\` for another tree)."
add_reason() {
    case "$1" in
        force)  printf '%s' "BLOCKED: git add --force stages a path .gitignore excludes. Stage explicit paths without -f; an ignored file stays out of the repo." ;;
        hidden) printf '%s' "$ADD_HIDDEN_REASON" ;;
        nodry)  printf '%s' "BLOCKED: git add --no-dry-run would cancel the hook's own dry-run. Stage explicit paths without it." ;;
        cd|prior) printf '%s' "$ADD_UNREADABLE_REASON" ;;
        locked) printf '%s' "BLOCKED: .git/index.lock exists, another git process holds the index. Wait for it, then retry; never delete the lock while it runs." ;;
        secret:*) printf '%s' "BLOCKED: this git add would stage a secret: ${1#secret:}. Never stage .env*, *.pem, *.key, credentials.*, .credentials.*; add the pattern to .gitignore." ;;
        *) printf '%s' "BLOCKED: git add --dry-run could not confirm what this stages ($1). If the paths are new in this same call (touch, git init), run git add as its own call; otherwise name existing paths literally." ;;
    esac
}
# The `c:` (commit) or `s:` (switch/checkout) part of a row's flags column.
row_flags() {
    local part
    if [[ "$1" == c ]]; then part="${2#c:}"; part="${part%%;*}"; else part="${2##*;s:}"; fi
    printf '%s' "${part//,/, }"
}
merge_reason() { printf '%s' "This integrates into '$1'. Show the branch, 'git diff --stat' and the exact command, then let the user decide. One merge at a time — never two in flight."; }

# -----------------------------------------------------------------------------
# Two readings of the command
#
# The floor: regexes over the whole text, against the tree of the first
# `git -C` or the cwd. They decide every plain form, wrappers included.
# The segments: each git call parsed on its own — global options skipped, every
# `-C` applied, its own tree, aliases. They add what the floor cannot see.
# -----------------------------------------------------------------------------

BASE_DIR="$CWD"

GIT_DIR_ARG=$(echo "$COMMAND" | grep -oE 'git\s+-C\s+[^ ]+' | head -1 | awk '{print $3}')
[[ -n "$GIT_DIR_ARG" ]] && CWD="$GIT_DIR_ARG"

# True when <name> matches one of the project's `protected_branches` globs
# (`.claude/project.json`, read on the first call). `main` and `master` stand in when
# even the kit defaults cannot be read.
branch_protected() {
    local pattern
    [[ -n "$1" ]] || return 1
    cwk_config || true
    if [[ "${#CWK_CFG_PROTECTED_BRANCHES[@]}" -eq 0 ]]; then
        [[ "$1" == main || "$1" == master ]]
        return
    fi
    for pattern in "${CWK_CFG_PROTECTED_BRANCHES[@]}"; do
        # shellcheck disable=SC2053  # the pattern is a glob on purpose
        [[ "$1" == $pattern ]] && return 0
    done
    return 1
}

on_protected_branch() {
    [[ "$HAS_COMMITS" -eq 1 ]] && branch_protected "$BRANCH"
}

# Sets SEG_BRANCH. True when <dir> has commits and sits on a protected branch.
dir_protected() {
    git -C "$1" rev-parse --verify HEAD >/dev/null 2>&1 || return 1
    SEG_BRANCH=$(git -C "$1" branch --show-current 2>/dev/null || echo "")
    branch_protected "$SEG_BRANCH"
}

# One line per git call: subcommand, directory, alias-on-command-line, force,
# dangerous flags (`c:` as a commit, `s:` as a switch/checkout), and the verdict
# of a `git add` (`-` for any other call). Only codes in the last two columns,
# never user text, except the paths of a `secret:` verdict, which come last.
# A command shlex cannot read prints UNPARSABLE. When it cannot read a call, a
# fallback scan of the raw text adds `?fb-add` / `?fb-flags` rows, and, behind an
# unread wrapper only, `?fb-push` (force in its 4th column) / `?fb-merge` (merge or
# rebase in its flags column) rows on the call's target directory.
parse_segments() {
    python3 -I - "$1" "$2" "$CWK_TDD_SHELL_TARGET_RE" "$CWK_TDD_SHELL_FROZEN_TEST_RE" "$CWK_CFG_ENV_SUFFIX_ERE" \
        "$KIT_INSTALLED" "$KIT_PATTERNS" "$CWK_KIT_DENY" <<'PY'
import fnmatch
import os
import re
import shlex
import subprocess
import sys
import time

WITH_VALUE = {"-C", "-c", "--git-dir", "--work-tree", "--namespace",
              "--config-env", "--exec-path", "--attr-source"}
PREFIXES = {"env", "command", "exec", "time", "nice", "nohup", "setsid", "{", "!",
            "if", "then", "else", "elif", "while", "until", "do"}
SHELLS = {"bash", "sh", "zsh", "dash"}
SEPARATOR_CHARS = set(";&|()\n")
WORD_START = set(" \t\r\n;&|()<>")
HIDDEN = "?hidden"
MAX_GIT_SEGMENTS = 50
ALLOWED_ADD_GLOBALS = {"-C", "--no-pager", "-P"}
DRY_RUN_BUDGET = 2.0
TEMPLATE_KEEP = re.compile(r"^\.env(\..+)?\.(" + "|".join(
    re.escape(word.replace("\\", "")) for word in (sys.argv[5] if len(sys.argv) > 5 else "").split("|")
    if word) + r")$") if len(sys.argv) > 5 and sys.argv[5] else re.compile(r"(?!)")
REDIRECT_CHARS = set("<>&")
PUNCT_CHARS = set("();<>|&\n")
HEREDOC = re.compile(r"(?<!<)<<(-?)[ \t]*['\"]?([A-Za-z0-9_.-]+)['\"]?")
COMMIT = {
    "dangerous": {"amend": "--amend", "no-verify": "--no-verify", "all": "--all",
                  "patch": "--patch", "interactive": "--interactive",
                  "include": "--include", "only": "--only",
                  "pathspec-from-file": "pathspec"},
    "short": {"a": "--all", "n": "--no-verify", "i": "--include", "o": "--only", "p": "--patch"},
    "value_short": set("mFcCt"),
    "attached_short": set("uS"),
    "value_long": {"message", "file", "author", "date", "reuse-message", "reedit-message",
                   "fixup", "squash", "template", "trailer", "cleanup", "pathspec-from-file"},
    "pathspec": True,
}
SWITCH = {
    "dangerous": {"discard-changes": "--discard-changes", "force": "--force",
                  "force-create": "--force-create"},
    "short": {"f": "--force", "C": "--force-create", "B": "--force-create"},
    "value_short": set("cbBC"),
    "attached_short": set(),
    "value_long": {"orphan", "create", "force-create"},
}
ADD_SUBS = {"add", "stage"}
QUIET_SUBS = {"add", "stage", "status", "diff", "log"}
READ_SUBS = {"status", "diff", "log", "show", "check-ignore", "ls-files", "rev-parse", "blame",
             "shortlog", "describe", "merge-base", "cat-file", "ls-tree", "show-ref"}
READ_BRANCH_FLAGS = {"--show-current", "--list", "-l", "-a", "--all", "-r", "--remotes", "-v",
                     "-vv", "--verbose", "--no-color"}
RAW_SEPARATORS = re.compile(r"[\s;&|()`'\"]+|\$\(")
TDD_TARGET = re.compile(sys.argv[3].replace("[:space:]", r"\s"))
TDD_FROZEN = re.compile(sys.argv[4].replace("[:space:]", r"\s"))
NETWORK_SUBS = {"fetch", "pull", "clone", "ls-remote"}
NETWORK_LONG = {"upload-pack", "update-head-ok", "refmap"}
NETWORK_KNOWN = {"update-shallow", "unshallow", "refetch", "recurse-submodules",
                 "rebase", "reference", "reference-if-able"}
NETWORK_VALUE_LONG = {"depth", "deepen", "shallow-since", "shallow-exclude", "jobs", "negotiation-tip",
                      "server-option", "recurse-submodules-default", "submodule-prefix", "upload-pack",
                      "refmap", "origin", "branch", "template", "reference", "separate-git-dir",
                      "config", "strategy", "strategy-option"}
NETWORK_VALUE_SHORT = {"fetch": "jo", "pull": "josX", "clone": "bocju", "ls-remote": "o"}
FETCH_COMPLETION = (
    "--verbose --quiet --all --set-upstream --append --atomic --upload-pack= --force --multiple "
    "--tags --jobs= --prefetch --prune --prune-tags --recurse-submodules --dry-run --porcelain "
    "--write-fetch-head --keep --update-head-ok --progress --depth= --shallow-since= "
    "--shallow-exclude= --deepen= --unshallow --refetch --submodule-prefix= "
    "--recurse-submodules-default= --update-shallow --refmap= --server-option= --ipv4 --ipv6 "
    "--negotiation-tip= --negotiate-only --filter= --auto-maintenance --auto-gc "
    "--show-forced-updates --write-commit-graph --stdin --no-verbose -- --no-quiet --no-all "
    "--no-set-upstream --no-append --no-atomic --no-upload-pack --no-force --no-multiple "
    "--no-tags --no-jobs --no-prefetch --no-prune --no-prune-tags --no-recurse-submodules "
    "--no-dry-run --no-porcelain --no-write-fetch-head --no-keep --no-update-head-ok "
    "--no-progress --no-depth --no-shallow-since --no-shallow-exclude --no-deepen "
    "--no-submodule-prefix --no-recurse-submodules-default --no-update-shallow "
    "--no-server-option --no-negotiation-tip --no-negotiate-only --no-filter "
    "--no-auto-maintenance --no-auto-gc --no-show-forced-updates --no-write-commit-graph "
    "--no-stdin"
)
FETCH_LONG = {w[2:].rstrip("=") for w in FETCH_COMPLETION.split() if w != "--"}
FETCH_LONG_VALUE = {w[2:-1] for w in FETCH_COMPLETION.split() if w.endswith("=")}
FETCH_SHORT = "afjkmnopPqtuv46"
FETCH_SHORT_VALUE = "jo"
FETCH_SHORT_LONG = {"P": "prune-tags", "f": "force", "u": "update-head-ok", "o": "server-option"}
REMOTE_NAME = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._-]*$")
FETCH_SHALLOW = {"depth", "deepen", "shallow-since", "shallow-exclude", "unshallow", "update-shallow"}
RESET_KNOWN = {"soft", "mixed", "merge", "keep", "quiet", "no-quiet", "patch", "intent-to-add",
               "pathspec-from-file", "pathspec-file-nul", "recurse-submodules",
               "no-recurse-submodules", "refresh", "no-refresh"}
BRANCH_KNOWN = {"format", "delete", "move", "copy", "create-reflog", "set-upstream-to", "track",
                "no-track", "unset-upstream", "edit-description", "list", "all", "remotes",
                "contains", "no-contains", "merged", "no-merged", "sort", "points-at", "column",
                "no-column", "color", "no-color", "verbose", "quiet", "abbrev", "no-abbrev",
                "show-current", "ignore-case", "omit-empty", "recurse-submodules"}
CHECKOUT_FAMILY = {
    "restore": {"value_short": "s", "value_long": {"source", "conflict"},
                "known": {"staged", "worktree", "source", "ours", "theirs", "merge", "conflict",
                          "ignore-unmerged", "overlay", "no-overlay", "quiet", "progress",
                          "no-progress", "recurse-submodules", "no-recurse-submodules",
                          "ignore-skip-worktree-bits", "pathspec-file-nul", "patch"}},
    "checkout": {"value_short": "bB", "value_long": {"orphan", "conflict"},
                 "known": {"orphan", "conflict", "ours", "theirs", "merge", "detach", "track",
                           "no-track", "guess", "no-guess", "overlay", "no-overlay", "quiet",
                           "progress", "no-progress", "force", "ignore-skip-worktree-bits",
                           "ignore-other-worktrees", "overwrite-ignore", "no-overwrite-ignore",
                           "recurse-submodules", "no-recurse-submodules", "pathspec-file-nul",
                           "patch"}},
}
GLOB_CHARS = set("*?[")
MAX_ALIAS_HOPS = 5
LOST_UNCOMMITTED = "every uncommitted change there is lost, and no commit or stash holds it"
rows = []
state = {"capped": False, "unread": False, "deadline": None, "cd": False, "prior": False,
         "builtins": None, "common": {}, "cd_dirs": set(), "cd_unread": False, "loose": False,
         "loose_reader": False, "inert": True}
LOOSE_TOKEN = re.compile(r"(^|[^A-Za-z0-9_])git[ \t]")
READERS = {"grep", "jq", "echo", "printf"}
INERT = READERS | {"cat", "wc", "head", "tail", "true", ":", "for", "in", "done"}


def writes_file(seg):
    """True when a redirect in `seg` can write: only `<`, `<<<`, anything to `/dev/null` and `>&N` (ASCII digits) are quiet."""
    for k, tok in enumerate(seg):
        if not tok or not set(tok) <= PUNCT_CHARS or not set(tok) & set("<>"):
            continue
        target = seg[k + 1] if k + 1 < len(seg) else ""
        if tok in ("<", "<<<") or target == "/dev/null" or (tok == ">&" and re.fullmatch(r"[0-9]+", target)):
            continue
        return True
    return False


def strip_comments(text):
    out, quote, i = [], "", 0
    while i < len(text):
        ch = text[i]
        if quote == "'":
            quote = "" if ch == "'" else quote
        elif ch == "\\" and text[i + 1:i + 2] == "\n":
            i += 2
            continue
        elif ch == "\\" and i + 1 < len(text):
            out.append(ch)
            i += 1
            ch = text[i]
        elif quote == '"':
            quote = "" if ch == '"' else quote
        elif ch in "'\"":
            quote = ch
        elif ch == "#" and (not out or out[-1] in WORD_START):
            while i < len(text) and text[i] != "\n":
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def close_dangling_backslash(text):
    """Bash reads a final unpaired backslash as a literal one; shlex refuses it."""
    run = len(text) - len(text.rstrip("\\"))
    return text + "\\" if run % 2 else text


def tokens(text):
    lexer = shlex.shlex(close_dangling_backslash(strip_comments(text)), posix=True,
                        punctuation_chars="();<>|&\n")
    lexer.whitespace = " \t\r"
    lexer.whitespace_split = True
    lexer.commenters = ""
    return list(lexer)


def segments(toks):
    current = []
    for tok in toks:
        if tok and set(tok) <= SEPARATOR_CHARS:
            if current:
                yield current
            current = []
        else:
            current.append(tok)
    if current:
        yield current


def is_assignment(tok):
    name, eq, _ = tok.partition("=")
    return bool(eq) and name.isidentifier()


def is_force(args):
    for arg in args:
        if arg in ("-f", "--force") or arg.startswith(("--force-with-lease", "--force-if-includes")):
            return True
        if arg.startswith("+") and len(arg) > 1:
            return True
        if arg.startswith("-") and not arg.startswith("--") and "f" in arg[1:]:
            return True
    return False


def hides_config(value):
    low = value.lower()
    return low.startswith(("alias.", "include"))


def strip_redirections(args):
    out, i = [], 0
    while i < len(args):
        tok = args[i]
        if tok and set(tok) <= REDIRECT_CHARS:
            if out and out[-1].isdigit():
                out.pop()
            i += 2
            continue
        out.append(tok)
        i += 1
    return out


def classify(args, family, stop_at_dashdash=True):
    found, i = [], 0
    dangerous = family["dangerous"]
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--":
            if family.get("pathspec") and i < len(args):
                found.append("pathspec")
            if stop_at_dashdash:
                break
            continue
        if family.get("pathspec") and not (arg.startswith("-") and len(arg) > 1):
            found.append("pathspec")
            continue
        if arg.startswith("--") and len(arg) > 2:
            name, eq, _ = arg[2:].partition("=")
            if name in dangerous:
                hits = [name]
            else:
                hits = [d for d in dangerous if d.startswith(name)]
            found.extend(dangerous[h] for h in hits)
            takes_value = any(v.startswith(name) for v in family["value_long"])
            if not eq and takes_value and all(h in family["value_long"] for h in hits):
                i += 1
            continue
        if arg.startswith("-") and len(arg) > 1:
            letters = arg[1:]
            for j, ch in enumerate(letters):
                if ch in family["short"]:
                    found.append(family["short"][ch])
                if ch in family["value_short"]:
                    if j == len(letters) - 1:
                        i += 1
                    break
                if ch in family["attached_short"]:
                    break
    return sorted(set(found))


def flags_column(args):
    commit = ",".join(classify(args, COMMIT))
    switch = ",".join(classify(args, SWITCH))
    return f"c:{commit};s:{switch}"


def is_secret(path):
    base = path.rsplit("/", 1)[-1]
    if base.startswith(".env"):
        return TEMPLATE_KEEP.match(base) is None
    return base.endswith((".pem", ".key")) or re.match(r"\.?credentials(\.|$)", base) is not None


def staged_secrets(dry_run_output):
    paths = (line[5:-1] for line in dry_run_output.splitlines()
             if line.startswith("add '") and line.endswith("'"))
    return [p for p in paths if is_secret(p)]


def lock_held(directory):
    try:
        res = subprocess.run(["git", "-C", directory, "rev-parse", "--git-path", "index.lock"],
                             stdin=subprocess.DEVNULL, capture_output=True, timeout=1)
    except (OSError, subprocess.TimeoutExpired):
        return False
    lock = res.stdout.decode(errors="replace").strip()
    if res.returncode != 0 or not lock:
        return False
    return os.path.exists(os.path.join(directory, lock))


def common_dir(directory):
    """The physical git common dir of the repository holding <directory>, or None."""
    if directory not in state["common"]:
        res = quick_git(directory, ["rev-parse", "--path-format=absolute", "--git-common-dir"])
        value = None
        if res is not None and res.returncode == 0:
            text = res.stdout.decode(errors="replace").strip()
            value = os.path.realpath(text) if text else None
        state["common"][directory] = value
    return state["common"][directory]


def project_repo(directory):
    """True when <directory> is in the project's repository, a worktree or a submodule of it."""
    project = common_dir(os.environ.get("CLAUDE_PROJECT_DIR") or sys.argv[2])
    here = common_dir(directory)
    if project is None or here is None:
        return False
    return here == project or here.startswith(project + os.sep + "modules" + os.sep)


def readable_git_dir(directory):
    try:
        res = subprocess.run(["git", "-C", directory, "rev-parse", "--absolute-git-dir"],
                             stdin=subprocess.DEVNULL, capture_output=True, timeout=1,
                             env={**os.environ, "LC_ALL": "C"})
    except (OSError, subprocess.TimeoutExpired):
        return False
    if res.returncode != 0:
        return False
    parts = os.path.normpath(res.stdout.decode(errors="replace").strip()).split(os.sep)
    if not (parts[-1] == ".git" or parts[-3:-1] == [".git", "worktrees"]
            or any(parts[k] == ".git" and parts[k + 1] == "modules" for k in range(len(parts) - 2))):
        return False
    return project_repo(directory)


def note_cd(args, base):
    """Record where a cd may land: every literal target, a relative one joined to each place
    the call may already stand in. Anything the hook cannot read marks the whole call unread."""
    args = args[1:] if args[:1] == ["--"] else args
    if len(args) != 1:
        state["cd_unread"] = True
        return
    arg = args[0]
    if arg.startswith(("-", "~")) or any(ch in arg for ch in "$`*?[{}\n"):
        state["cd_unread"] = True
        return
    if os.path.isabs(arg):
        state["cd_dirs"].add(os.path.normpath(arg))
        return
    state["cd_dirs"] |= {os.path.normpath(os.path.join(d, arg)) for d in state["cd_dirs"] | {base}}


def read_only_call(sub, args):
    """True for a git call that only reads: it can run no program of a vetted repo's own."""
    if sub in READ_SUBS:
        return True
    if sub == "grep":
        return grep_read_only(args)
    if sub == "remote":
        return remote_read_only(args)
    return sub == "branch" and all(a in READ_BRANCH_FLAGS for a in args)


CD_FREE_SUBS = READ_SUBS | {"branch"}
GREP_SHORT = frozenset("niIwvlLchHEFGPoqz")
GREP_SHORT_VALUE = frozenset("eABCm")
GREP_LONG = {"--line-number", "--ignore-case", "--word-regexp", "--invert-match", "--files-with-matches",
             "--files-without-match", "--name-only", "--count", "--extended-regexp", "--fixed-strings",
             "--basic-regexp", "--perl-regexp", "--only-matching", "--quiet", "--null", "--no-color",
             "--color=never", "--heading", "--break", "--full-name", "--cached", "--and", "--or", "--not",
             "--all-match", "--column", "--text"}
GREP_LONG_VALUE = {"--max-depth", "--max-count", "--context", "--after-context", "--before-context"}


def grep_read_only(args):
    """True when every option of a `git grep` is an exact member of the allowlist: none opens a pager
    program, reads outside the index and work tree, or recurses into another repository."""
    i = 0
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--":
            return True
        if not arg.startswith("-") or arg == "-":
            continue
        if arg.startswith("--"):
            name, eq, _ = arg.partition("=")
            if arg in GREP_LONG:
                continue
            if name in GREP_LONG_VALUE:
                i += 0 if eq else 1
                continue
            return False
        for k in range(1, len(arg)):
            letter = arg[k]
            if letter in GREP_SHORT:
                continue
            if letter not in GREP_SHORT_VALUE:
                return False
            rest = arg[k + 1:]
            if not rest:
                i += 1
            elif letter == "e" or not rest.isdigit():
                return False
            break
    return True


def remote_read_only(args):
    """True for `git remote`, `-v`/`--verbose`, or `get-url [--push|--all] <name>`: local reads only."""
    if args in ([], ["-v"], ["--verbose"]):
        return True
    if args[:1] != ["get-url"]:
        return False
    rest = args[2:] if args[1:2] in (["--push"], ["--all"]) else args[1:]
    return len(rest) == 1 and FETCH_NAME_RE.fullmatch(rest[0]) is not None


def toplevel(directory):
    """The physical work-tree root of <directory>, or "" when git cannot name one."""
    res = quick_git(directory, ["rev-parse", "--show-toplevel"])
    if res is None or res.returncode != 0:
        return ""
    out = res.stdout.decode(errors="replace").strip()
    return os.path.realpath(out) if out else ""


def same_tree_cds(base):
    """True when every place a cd may land has the session tree's own root: no sibling worktree,
    no submodule."""
    root = toplevel(base)
    return bool(root) and all(toplevel(os.path.realpath(d)) == root for d in state["cd_dirs"])


def dash_c_ok(dash_c, directory, base):
    """True when the call carried -C, every -C value is absolute, and the directory it names has the
    session tree's own root. A relative -C after a cd, a sibling worktree or a submodule keeps the ask."""
    if not dash_c or not all(os.path.isabs(v) for v in dash_c) or not os.path.isdir(directory):
        return False
    root = toplevel(base)
    return bool(root) and toplevel(directory) == root


FETCH_QUIET_FLAGS = {"-q", "--quiet", "--no-tags"}
FETCH_NAME_RE = re.compile(r"[A-Za-z0-9._][A-Za-z0-9._/-]*")


def root_fetch(sub, args, base):
    """True for `git fetch [-q|--no-tags] <remote> [<branch>...]` (no refspec destination, no other
    option) after cds that all land on the session tree's own root, literally: the fetch only moves
    remote-tracking refs. A subfolder, a sibling worktree or a submodule keeps the cd ask."""
    if sub != "fetch" or state["cd_unread"] or not state["cd_dirs"]:
        return False
    names = [a for a in args if a not in FETCH_QUIET_FLAGS]
    if not names or not all(FETCH_NAME_RE.fullmatch(a) for a in names):
        return False
    res = quick_git(base, ["rev-parse", "--show-toplevel"])
    if res is None or res.returncode != 0:
        return False
    root = os.path.realpath(res.stdout.decode(errors="replace").strip())
    return bool(root) and project_repo(root) \
        and all(os.path.realpath(d) == root for d in state["cd_dirs"])


def cd_proven():
    """True when every cd of the call is literal and each place it may land is the project's repo."""
    return not state["cd_unread"] and bool(state["cd_dirs"]) \
        and all(os.path.isdir(d) and project_repo(d) for d in state["cd_dirs"])


def foreign_verdict(sub, directory, moved):
    """`-` or an ask: a git call that a cd moved, or that runs in another repository."""
    if moved:
        return ask(f"'git {sub}' follows a cd earlier in the same call: the hook cannot tell which "
                   "repository it lands in, and another repository's own config can run programs "
                   "(core.fsmonitor, filters, hooks). Run it alone, with -C <dir> if needed.")
    if common_dir(directory) is None or project_repo(directory):
        return "-"
    return ask(f"'git {sub}' runs in {directory}, a repository outside the project: its own config "
               "can run programs (core.fsmonitor, filters, hooks) that nothing here has vetted.")


def dry_run(directory, args):
    if not readable_git_dir(directory):
        named = [a for a in args if a != "--" and is_secret(a)]
        if named:
            return "secret:" + ",".join(p.replace("\t", " ") for p in named)
        return "unsafe:" + directory.replace("\t", " ").replace("\n", " ")
    code, out = deadline_git(directory, ["add", "--dry-run", *args], capture=True)
    if code in ("timeout", "failed"):
        return code
    if code != 0:
        return "failed"
    secrets = staged_secrets(out.decode(errors="replace"))
    if secrets:
        return "secret:" + ",".join(p.replace("\t", " ") for p in secrets)
    return "ok"


def add_verdict(args, directory, other_globals, git_env, dir_unread):
    for arg in args:
        if arg == "--":
            break
        if arg.startswith("--") and len(arg) > 2:
            name = arg[2:].partition("=")[0]
            if name.startswith("no-d") and "no-dry-run".startswith(name):
                return "nodry"
            if "force".startswith(name):
                return "force"
        elif arg.startswith("-") and len(arg) > 1 and "f" in arg[1:]:
            return "force"
    for arg in args:
        if "$" in arg or "`" in arg:
            return "hidden"
        name = arg[2:].partition("=")[0] if arg.startswith("--") else ""
        if name.startswith("pathspec-f") and (
                "pathspec-from-file".startswith(name) or "pathspec-file-nul".startswith(name)):
            return "hidden"
    if other_globals or git_env:
        return "hidden"
    if dir_unread:
        return "failed"
    if lock_held(directory):
        return "locked"
    return dry_run(directory, args)


def git_builtins():
    if state["builtins"] is None:
        try:
            res = subprocess.run(["git", "--list-cmds=builtins"], stdin=subprocess.DEVNULL,
                                 capture_output=True, timeout=1)
            names = res.stdout.decode(errors="replace").split() if res.returncode == 0 else []
        except (OSError, subprocess.TimeoutExpired):
            names = []
        state["builtins"] = set(names)
    return state["builtins"]


def quick_git(directory, args):
    try:
        return subprocess.run(["git", "-C", directory, *args], stdin=subprocess.DEVNULL,
                              capture_output=True, timeout=1, env={**os.environ, "LC_ALL": "C"})
    except (OSError, subprocess.TimeoutExpired):
        return None


def deadline_git(directory, args, capture=False):
    """Run git inside the call's shared budget.

    Returns (exit code, stdout), or ("timeout"|"failed", b"") when the budget is
    spent or git cannot start; a git still running at the deadline is killed.
    """
    if state["deadline"] is None:
        state["deadline"] = time.monotonic() + DRY_RUN_BUDGET
    left = state["deadline"] - time.monotonic()
    if left <= 0:
        return "timeout", b""
    try:
        proc = subprocess.Popen(["git", "-C", directory, *args], stdin=subprocess.DEVNULL,
                                stdout=subprocess.PIPE if capture else subprocess.DEVNULL,
                                stderr=subprocess.DEVNULL, env={**os.environ, "LC_ALL": "C"})
    except OSError:
        return "failed", b""
    try:
        out, _ = proc.communicate(timeout=left)
    except subprocess.TimeoutExpired:
        proc.terminate()
        try:
            proc.wait(0.5)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        return "timeout", b""
    return proc.returncode, out or b""


def expand_alias(sub, args, directory):
    """The builtin a non-`!` alias runs, its args first: (sub, args, via_alias, problem)."""
    seen, via = {sub}, False
    for hop in range(MAX_ALIAS_HOPS + 1):
        if sub in git_builtins() or not os.path.isdir(directory):
            return sub, args, via, ""
        if hop == MAX_ALIAS_HOPS:
            return sub, args, via, "it chains more than five aliases"
        res = quick_git(directory, ["config", "--get", f"alias.{sub}"])
        if res is None:
            return sub, args, via, "its config could not be read"
        value = res.stdout.decode(errors="replace").strip()
        if res.returncode != 0 or not value or value.startswith("!"):
            return sub, args, via, ""
        try:
            words = shlex.split(value)
        except ValueError:
            return sub, args, via, "its value does not parse"
        if not words:
            return sub, args, via, ""
        sub, args, via = words[0], words[1:] + args, True
        if sub in seen:
            return sub, args, via, "it calls itself"
        seen.add(sub)
    return sub, args, via, ""


def is_long(arg):
    return arg.startswith("--") and len(arg) > 2


def is_short(arg):
    return arg.startswith("-") and not arg.startswith("--") and len(arg) > 1


def long_hits(arg, ours, known=()):
    """The options of `ours` a long option names, exactly or by a prefix only they share."""
    name = arg[2:].partition("=")[0]
    if name in ours:
        return {name}
    if not name or name in known:
        return set()
    hits = {c for c in (*ours, *known) if c.startswith(name)}
    return hits if hits <= set(ours) else set()


def short_letters(arg, value_letters=""):
    letters = ""
    for ch in arg[1:]:
        letters += ch
        if ch in value_letters:
            break
    return letters


def split_operands(args, value_short, value_long):
    """The operands before and after `--`, option values skipped, and whether `--` was there."""
    before, i = [], 0
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--":
            return before, args[i:], True
        if is_long(arg):
            if "=" not in arg and long_hits(arg, value_long):
                i += 1
            continue
        if is_short(arg):
            letters = short_letters(arg, value_short)
            if letters[-1] in value_short and len(letters) == len(arg) - 1:
                i += 1
            continue
        before.append(arg)
    return before, [], False


def ask(text):
    return f"ask:{text} Show the exact call, then let the user decide."


def deny(text):
    return f"deny:{text}"


def sequence_ask(what):
    return ask(f"This {what} reads the work tree, and a cd or an earlier command in the same call "
               "keeps the hook from checking which tree and what it would lose. Run it alone.")


def has_glob_or_magic(path):
    return path in (".", "") or path.startswith(":") or bool(GLOB_CHARS & set(path))


def worktree_clean(directory, paths, ctx):
    if ctx["other_globals"] or ctx["git_env"] or ctx["dir_unread"]:
        return False
    if not readable_git_dir(directory):
        return False
    return deadline_git(directory, ["diff", "--quiet", "HEAD", "--", *paths])[0] == 0


def clean_rule(sub, args, directory, ctx):
    dry, interactive, i = False, False, 0
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--":
            break
        if is_long(arg):
            hits = long_hits(arg, {"dry-run", "no-dry-run", "interactive", "no-interactive"},
                             {"force", "quiet"})
            if "no-interactive" in hits:
                interactive = False
            elif "interactive" in hits:
                interactive = True
            elif "no-dry-run" in hits:
                dry = False
            elif "dry-run" in hits:
                dry = True
            elif "=" not in arg and "exclude".startswith(arg[2:]):
                i += 1
            continue
        if is_short(arg):
            letters = short_letters(arg, "e")
            if "i" in letters:
                interactive = True
            if "n" in letters:
                dry = True
            if letters[-1] == "e" and len(letters) == len(arg) - 1:
                i += 1
    if dry or interactive:
        return "-"
    return ask("git clean deletes untracked files for good: no commit or stash holds them. "
               "Run `git clean -n` first and show its list.")


def reset_rule(sub, args, directory, ctx):
    for arg in args:
        if arg == "--":
            break
        if is_long(arg) and "hard" in long_hits(arg, {"hard"}, RESET_KNOWN):
            return ask(f"git reset --hard discards the work tree and the index: {LOST_UNCOMMITTED}. "
                       "Show `git status` first.")
    return "-"


STASH_SUBS = {"list", "show", "drop", "pop", "apply", "branch", "push", "save", "clear", "create",
              "store"}


def stash_rule(sub, args, directory, ctx):
    if args and args[0] in ("clear", "drop"):
        return ask(f"git stash {args[0]} deletes stashed work that nothing else holds. "
                   "Show `git stash list` first.")
    action = args[0] if args and args[0] in STASH_SUBS else "push"
    if action in ("push", "save") and not worktree_clean(directory, [], ctx):
        return ask("git stash would put tracked work aside: staged or unstaged changes leave the "
                   "tree, or the hook could not check. Show the exact call, then let the user decide.")
    return "-"


def branch_rule(sub, args, directory, ctx):
    for arg in args:
        if arg == "--":
            break
        if (is_long(arg) and "force" in long_hits(arg, {"force"}, BRANCH_KNOWN)) or \
                (is_short(arg) and set(short_letters(arg, "u")) & set("DMCf")):
            return ask(f"This git branch {arg} deletes, renames over or resets a branch: "
                       "commits only that branch holds can be lost.")
    return "-"


def update_ref_rule(sub, args, directory, ctx):
    operands, i = [], 0
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--stdin":
            return ask("git update-ref --stdin reads the refs it rewrites from its input: the hook "
                       "cannot see them, and a branch it moves can lose commits.")
        if arg == "-m":
            i += 1
        elif not arg.startswith("-"):
            operands.append(arg)
    if operands and (operands[0] == "HEAD" or operands[0].startswith("refs/heads/")):
        return ask(f"git update-ref rewrites {operands[0]} directly, with no merge check: "
                   "the commits it pointed to can be lost.")
    return "-"


def checkout_rule(sub, args, directory, ctx):
    family = CHECKOUT_FAMILY[sub]
    staged = worktree = False
    for arg in args:
        if arg == "--":
            break
        if is_long(arg):
            hits = long_hits(arg, {"pathspec-from-file", "staged", "worktree"}, family["known"])
            if "pathspec-from-file" in hits:
                return ask(f"This git {sub} reads its paths from a file, so the hook cannot see "
                           "which files it overwrites.")
            staged = staged or "staged" in hits
            worktree = worktree or "worktree" in hits
        elif is_short(arg) and sub == "restore":
            letters = short_letters(arg, family["value_short"])
            staged = staged or "S" in letters
            worktree = worktree or "W" in letters
    if sub == "restore" and staged and not worktree:
        return "-"
    before, after, dashdash = split_operands(args, family["value_short"], family["value_long"])
    for operand in before + after:
        if TDD_TARGET.search(operand) or TDD_FROZEN.search(operand):
            return deny(f"BLOCKED: this git {sub} would rewrite '{operand}', a test-first module or "
                        "a test file, from git. A frozen test changes only through the plan, a "
                        "test-first module only after a proved RED (.claude/rules/05-testing.md). "
                        "Edit it with Write/Edit instead.")
    if sub == "restore":
        paths = before + after
    elif dashdash:
        paths = after
    elif len(before) > 1:
        paths = before[1:]
    elif before and has_glob_or_magic(before[0]):
        paths = before
    elif before and ctx["moved"]:
        return sequence_ask(f"git {sub}")
    elif before and os.path.exists(os.path.join(directory, before[0])):
        paths = before
    else:
        paths = []
    for path in paths:
        if has_glob_or_magic(path):
            return ask(f"This git {sub} overwrites '{path}' in the work tree, a pattern that reaches "
                       f"many files: {LOST_UNCOMMITTED}. Show `git status` first.")
    if paths and ctx["moved"]:
        return sequence_ask(f"git {sub}")
    for path in paths:
        if os.path.isdir(os.path.join(directory, path)):
            return ask(f"This git {sub} overwrites the directory '{path}' in the work tree: "
                       f"{LOST_UNCOMMITTED}. Show `git status` first.")
    if not paths or worktree_clean(directory, paths, ctx):
        return "-"
    return ask(f"This git {sub} overwrites {', '.join(paths)}, which hold uncommitted changes or "
               "could not be checked: those changes are lost. Show `git diff HEAD -- <paths>` first.")


def refspec_destination(spec):
    spec = spec.lstrip("+")
    if spec.startswith("^") or ":" not in spec:
        return ""
    return spec.split(":", 1)[1]


def fetch_long_name(name):
    """The fetch option a long name spells, exactly or by a prefix only it has; "" otherwise."""
    if name in FETCH_LONG:
        return name
    hits = [c for c in FETCH_LONG if c.startswith(name)] if name else []
    return hits[0] if len(hits) == 1 else ""


def fetch_option_ask(name, upload, head_ok):
    if name == "upload-pack":
        return upload
    if name == "update-head-ok":
        return head_ok
    if name == "server-option":
        return ask("This git fetch uses a server option (-o / --server-option): it sends a free "
                   "string to the remote, a channel for data to leave the machine. Show the "
                   "call, then let the user decide.")
    if name == "prune-tags":
        return ask("This git fetch uses --prune-tags (-P): it deletes the local tags the remote "
                   "no longer has. Show the call, then let the user decide.")
    if name == "force":
        return ask("This git fetch uses --force (-f): a refspec may overwrite a local tag or ref "
                   "without a fast-forward, and the old one is lost. Show the call, then let the "
                   "user decide.")
    if name == "set-upstream":
        return ask("This git fetch uses --set-upstream: it writes the branch's upstream into "
                   ".git/config. Show the call, then let the user decide.")
    if name in FETCH_SHALLOW:
        return ask(f"This git fetch uses --{name}: it changes the repository's shallow state "
                   "(which history is kept locally). Show the call, then let the user decide.")
    if name == "filter":
        return ask("This git fetch uses --filter: it turns the repository into a partial clone "
                   "(repositoryformatversion, remote.<r>.promisor and partialclonefilter written "
                   "into .git/config). Show the call, then let the user decide.")
    if name == "stdin":
        return ask("This git fetch uses --stdin: it reads refspecs the hook cannot see, which "
                   "may write any local ref. Show the refspecs, then let the user decide.")
    return "-"


def fetch_rule(args, upload, head_ok, directory="."):
    def unknown(arg):
        return ask(f"This git fetch uses '{arg}', an unknown or ambiguous option for the hook "
                   "(git 2.43's list): it cannot tell what it writes. Spell the option out in "
                   "full, then let the user decide.")

    positional, refmaps, multiple, i = [], [], False, 0
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--":
            positional += args[i:]
            break
        if is_long(arg):
            spelled, eq, value = arg[2:].partition("=")
            name = fetch_long_name(spelled)
            if not name:
                return unknown(arg)
            if name == "multiple":
                multiple = True
            verdict = fetch_option_ask(name, upload, head_ok)
            if verdict != "-":
                return verdict
            if not eq and name in FETCH_LONG_VALUE:
                value = args[i] if i < len(args) else ""
                i += 1
            if name == "refmap":
                refmaps.append(value)
            continue
        if is_short(arg):
            for k, letter in enumerate(arg[1:], 1):
                if letter not in FETCH_SHORT:
                    return unknown(arg)
                verdict = fetch_option_ask(FETCH_SHORT_LONG.get(letter, ""), upload, head_ok)
                if verdict != "-":
                    return verdict
                if letter in FETCH_SHORT_VALUE:
                    if k == len(arg) - 1:
                        i += 1
                    break
            continue
        positional.append(arg)
    for repo in (positional if multiple else positional[:1]):
        if repo == ".":
            continue
        if not REMOTE_NAME.match(repo) or os.path.exists(os.path.join(directory, repo)):
            return ask(f"This git fetch names '{repo}', not a bare remote name: a URL or a path "
                       "can send data off the machine and pull untrusted content. Fetch a "
                       "configured remote instead.")
    for spec in refmaps + positional[1:]:
        dst = refspec_destination(spec)
        if dst and (dst.startswith("refs/heads/") or not dst.startswith("refs/")):
            return ask(f"This git fetch writes '{dst}', a local branch: it moves or force-rewinds "
                       "it outside the merge ask. Fetch into refs/remotes/ instead.")
        if dst and not dst.startswith("refs/remotes/"):
            return ask(f"This git fetch writes '{dst}', a ref outside refs/remotes/ (a tag, the "
                       "stash, notes or another local ref): it can move or replace it. Fetch "
                       "into refs/remotes/ instead.")
    return "-"


def network_rule(sub, args, directory, ctx):
    upload = ask(f"This git {sub} sets the upload-pack program: it runs an arbitrary command.")
    head_ok = ask(f"This git {sub} uses --update-head-ok: it can move the checked-out branch, "
                  "and the work tree no longer matches it.")
    if sub == "fetch":
        return fetch_rule(args, upload, head_ok, directory)
    short_values = NETWORK_VALUE_SHORT[sub]
    i = 0
    while i < len(args):
        arg = args[i]
        i += 1
        if arg == "--":
            break
        if is_long(arg):
            name, eq, _ = arg[2:].partition("=")
            hits = long_hits(arg, NETWORK_LONG, NETWORK_KNOWN | NETWORK_VALUE_LONG)
            if "upload-pack" in hits:
                return upload
            if "update-head-ok" in hits:
                return head_ok
            if not eq and ("refmap" in hits or name in NETWORK_VALUE_LONG):
                i += 1
            continue
        if is_short(arg):
            letters = short_letters(arg, short_values)
            if "u" in letters:
                return upload if sub in ("clone", "ls-remote") else head_ok
            if letters[-1] in short_values and len(letters) == len(arg) - 1:
                i += 1
    return "-"


CONFIG_READ_MARKS = {"--get", "--get-all", "--get-regexp", "--get-urlmatch", "--list", "-l"}
CONFIG_READ_OPTS = CONFIG_READ_MARKS | {
    "--show-origin", "--show-scope", "--name-only", "--null", "-z", "--local", "--global",
    "--system", "--worktree", "--includes", "--no-includes", "--bool", "--int", "--bool-or-int",
    "--path", "--expiry-date", "--all", "--regexp"}
CONFIG_READ_VALUED = ("--type=", "--default=", "--url=", "--value=")


def config_rule(sub, args, directory, ctx):
    """A git config call passes only when every option is a read option spelled in full."""
    positional, marked = [], False
    for arg in args:
        if arg == "--" or not arg.startswith("-") or arg == "-":
            positional.append(arg)
        elif arg in CONFIG_READ_OPTS or arg.startswith(CONFIG_READ_VALUED):
            marked = marked or arg in CONFIG_READ_MARKS
        else:
            positional = None
            break
    if positional is not None and (
            marked or (positional and positional[0] in ("get", "list")) or len(positional) == 1):
        return "-"
    return ask("git config writes change what later git calls run (core.fsmonitor, core.hooksPath, "
               "filters, aliases). Only full-spelling reads (--get, --list, get, list) pass.")


def init_rule(sub, args, directory, ctx):
    return ask("git init creates or re-initialises a repository: its template can plant hooks and "
               "config that later git calls run.")


def worktree_rule(sub, args, directory, ctx):
    if not ctx["via_alias"] or not args or args[0] != "add":
        return "-"
    rest = args[1:]
    for arg in rest:
        if arg == "--":
            break
        if (is_long(arg) and "force" in long_hits(arg, {"force"}, {"detach", "checkout", "lock",
                                                                    "reason", "orphan", "quiet",
                                                                    "track", "guess-remote"})) or \
                (is_short(arg) and set(short_letters(arg, "bB")) & set("Bf")):
            return ask(f"This alias runs git worktree add {arg}: it resets an existing branch or "
                       "overrides git's own checks, and work on that branch can be lost.")
    before, after, _ = split_operands(rest, "bB", {"reason"})
    paths = before + after
    if not paths:
        return "-"
    if ctx["moved"]:
        return sequence_ask("alias of git worktree add")
    outside = ask(f"This alias runs git worktree add '{paths[0]}', a tree outside "
                  ".claude/worktrees/ (or one the hook could not place), where the kit's guarded "
                  "paths no longer apply.")
    res = quick_git(directory, ["rev-parse", "--show-toplevel"])
    if res is None or res.returncode != 0:
        return outside
    root = os.path.join(res.stdout.decode(errors="replace").strip(), ".claude", "worktrees")
    lexical = os.path.normpath(os.path.join(directory, paths[0]))
    if not lexical.startswith(os.path.normpath(root) + os.sep):
        return outside
    if not os.path.realpath(lexical).startswith(os.path.realpath(root) + os.sep):
        return outside
    return "-"


KIT_INSTALLED = len(sys.argv) > 6 and sys.argv[6] == "1"
KIT_PATTERNS = [p for p in (sys.argv[7] if len(sys.argv) > 7 else "").split("\n") if p]
KIT_DENY = sys.argv[8] if len(sys.argv) > 8 else ""
KIT_SUBS = {"apply", "am", "checkout", "switch", "restore", "rm", "mv", "stash", "merge-file",
            "checkout-index", "read-tree", "reset", "update-index", "merge", "rebase",
            "cherry-pick", "revert", "pull", "bisect", "sparse-checkout", "submodule",
            "filter-branch"}


class KitUnread(Exception):
    """A read-only git call for a kit set failed: the call asks, never passes."""


KIT_ROOT = None


def kit_set_root(directory):
    """Roots the paths git gives (from the work tree's top) on the physical project dir: a project
    nested in a bigger repo, or a repo nested in the project. The project itself and its linked
    worktrees keep the top; an unset or relative project dir keeps it too."""
    global KIT_ROOT
    KIT_ROOT = None
    project = os.environ.get("CLAUDE_PROJECT_DIR", "")
    tops = kit_lines(directory, ["rev-parse", "--show-toplevel"]) if os.path.isabs(project) else []
    if not tops:
        return
    top, project = os.path.realpath(tops[0]), os.path.realpath(project)
    if top != project and not top.startswith(os.path.join(project, ".claude", "worktrees") + os.sep):
        KIT_ROOT = (top, project)


def is_kit(rel):
    if KIT_ROOT and rel:
        rel = os.path.relpath(os.path.join(KIT_ROOT[0], rel), KIT_ROOT[1])
        if rel == ".." or rel.startswith("../"):
            return False
    rel = os.path.normpath(rel).lstrip("/") if rel else ""
    if not rel or rel == "." or rel.startswith("../"):
        return False
    return any(fnmatch.fnmatchcase(rel, p) or rel.startswith(p + "/") for p in KIT_PATTERNS)


def kit_git(directory, args):
    """The NUL-split stdout of a read-only git call; KitUnread on a failure."""
    code, out = deadline_git(directory, args, capture=True)
    if code != 0:
        raise KitUnread(" ".join(args[:2]))
    return [p for p in out.decode(errors="replace").split("\0") if p]


def kit_lines(directory, args):
    code, out = deadline_git(directory, args, capture=True)
    if code != 0:
        raise KitUnread(" ".join(args[:2]))
    return [p for p in out.decode(errors="replace").splitlines() if p]


def kit_resolves(directory, rev):
    code, _ = deadline_git(directory, ["rev-parse", "--verify", "-q", "--end-of-options",
                                       rev + "^{commit}"])
    return code == 0


def kit_rel(directory, operand):
    """An operand of a call in <directory>, as a path from the work tree's root."""
    if os.path.isabs(operand):
        tops = kit_lines(directory, ["rev-parse", "--show-toplevel"])
        path = os.path.normpath(operand)
        if tops:
            # The folder is resolved, the last name is not: an operand that is a link names the link.
            real = os.path.join(os.path.realpath(os.path.dirname(path)), os.path.basename(path))
            for root in dict.fromkeys((tops[0], os.path.realpath(tops[0]))):
                for form in (path, real):
                    if form == root or form.startswith(root.rstrip("/") + "/"):
                        return os.path.normpath(os.path.relpath(form, root))
        return path
    prefix = kit_lines(directory, ["rev-parse", "--show-prefix"])
    return os.path.normpath(os.path.join(prefix[0] if prefix else "", operand))


def kit_prev(args):
    """`-` before `--` is git's previous branch, `@{-1}`."""
    out, dashdash = [], False
    for arg in args:
        dashdash = dashdash or arg == "--"
        out.append("@{-1}" if arg == "-" and not dashdash else arg)
    return out


def kit_deny(paths):
    shown = ", ".join(sorted(paths)[:3]) + (", …" if len(paths) > 3 else "")
    return deny(f"kit code: {shown} — {KIT_DENY}")


def kit_bring(paths):
    shown = ", ".join(sorted(paths)[:3]) + (", …" if len(paths) > 3 else "")
    return ask(f"brings kit changes: {shown}. In an installed project kit code comes from "
               "install.sh; this call would replace it with another version.")


def kit_split(args, value_opts):
    """(options, operands, operands after --, the values of value options by name)."""
    opts, operands, after, values, i, dashdash = [], [], [], {}, 0, False
    while i < len(args):
        arg = args[i]
        i += 1
        if dashdash:
            after.append(arg)
        elif arg == "--":
            dashdash = True
        elif arg.startswith("-") and arg != "-":
            name = arg.partition("=")[0]
            if name in value_opts and "=" not in arg and i < len(args):
                values[name] = args[i]
                i += 1
            elif "=" in arg:
                values[name] = arg.partition("=")[2]
            opts.append(arg)
        else:
            operands.append(arg)
    return opts, operands, after, values


def kit_has(opts, longs, shorts=""):
    for o in opts:
        if o.startswith("--") and o.partition("=")[0] in longs:
            return True
        if shorts and o.startswith("-") and not o.startswith("--") and set(o[1:]) & set(shorts):
            return True
    return False


def kit_numstat(directory, args, sub):
    """The paths a patch touches, read by git apply --numstat itself, or an ask."""
    passed, files = [], []
    for arg in args:
        name = arg.partition("=")[0]
        if arg.startswith("-p") or name in ("--directory", "--include", "--exclude"):
            passed.append(arg)
        elif not arg.startswith("-"):
            files.append(arg)
    if sub == "apply" and kit_has(args, {"--check", "--stat", "--numstat", "--summary"}) \
            and not kit_has(args, {"--apply"}):
        return set()
    if not files:
        raise KitUnread("stdin")
    where = directory
    if sub == "am":
        tops = kit_lines(directory, ["rev-parse", "--show-toplevel"])
        if not tops:
            raise KitUnread("toplevel")
        where = tops[0]
        files = [os.path.normpath(os.path.join(directory, f)) for f in files]
    tokens = kit_git(where, ["apply", "--numstat", "-z", *passed, *files])
    paths, k = set(), 0
    while k < len(tokens):
        fields = tokens[k].split("\t", 2)
        k += 1
        if len(fields) == 3 and fields[2]:
            paths.add(fields[2])
        elif len(fields) == 3:
            paths.update(tokens[k:k + 2])
            k += 2
    return paths


def kit_bring_set(directory, rev, guess):
    """The whole-tree set a switch to <rev> writes, or None when <rev> resolves nowhere."""
    if not kit_resolves(directory, rev):
        if not guess:
            return None
        refs = kit_lines(directory, ["for-each-ref", "--format=%(refname)", f"refs/remotes/*/{rev}"])
        if len(refs) > 1:
            raise KitUnread("ambiguous")
        if not refs:
            return None
        rev = refs[0]
    return set(kit_git(directory, ["diff", "--name-only", "-z", "HEAD", rev]))


def kit_checkout(sub, args, directory):
    values = {"checkout": {"-b", "-B", "--orphan", "--conflict"},
              "switch": {"-c", "-C", "--orphan", "--conflict"},
              "restore": {"-s", "--source", "--conflict"}}[sub]
    opts, operands, after, vals = kit_split(args, values)
    if kit_has(opts, {"--pathspec-from-file"}):
        raise KitUnread("pathspec file")
    paths, src = None, None
    if sub == "restore":
        paths, src = operands + after, vals.get("-s") or vals.get("--source")
    elif sub == "checkout" and after:
        paths, src = after, operands[0] if operands else None
    elif sub == "checkout" and len(operands) > 1 and not kit_has(opts, {"-b", "-B", "--orphan"}, "bB"):
        paths, src = operands[1:], operands[0]
    elif sub == "checkout" and len(operands) == 1 and not kit_resolves(directory, operands[0]) \
            and (has_glob_or_magic(operands[0]) or os.path.exists(os.path.join(directory, operands[0]))):
        paths = operands
    if paths is not None:
        literal = {kit_rel(directory, p) for p in paths if not has_glob_or_magic(p)}
        hit = {p for p in literal if is_kit(p)}
        if hit:
            return kit_deny(hit)
        staged = kit_has(opts, {"--staged"}, "S")
        worktree = kit_has(opts, {"--worktree"}, "W") or not staged
        names = set()
        if sub == "restore" and staged:
            names |= set(kit_git(directory, ["diff", "--cached", "--name-only", "-z", src or "HEAD", "--", *paths]))
        if sub != "restore" or worktree:
            names |= set(kit_git(directory, ["diff", "--name-only", "-z", *([src] if src else []), "--", *paths]))
        if sub == "checkout" and src:
            names |= set(kit_git(directory, ["diff", "--cached", "--name-only", "-z", src, "--", *paths]))
        hit = {p for p in names if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if kit_has(opts, {"--force", "--discard-changes"}, "f"):
        local = set(kit_git(directory, ["diff", "--name-only", "-z", "HEAD"]))
        local |= set(kit_git(directory, ["diff", "--cached", "--name-only", "-z"]))
        hit = {p for p in local if is_kit(p)}
        if hit:
            return kit_deny(hit)
    start = operands[-1] if operands else None
    if any(v in vals for v in ("-b", "-B", "-c", "-C")) and len(operands) < 1:
        start = None
    if start is None:
        return "-"
    names = kit_bring_set(directory, start, guess=True)
    hit = {p for p in names or () if is_kit(p)}
    return kit_bring(hit) if hit else "-"


def kit_stash(args, directory):
    action = args[0] if args and not args[0].startswith("-") else "push"
    rest = args[1:] if args and not args[0].startswith("-") else args
    if action in ("pop", "apply", "branch"):
        _, operands, _, _ = kit_split(rest, set())
        stash = (operands[1] if len(operands) > 1 else "stash@{0}") if action == "branch" \
            else (operands[0] if operands else "stash@{0}")
        if not kit_resolves(directory, stash):
            return "-"
        names = set(kit_git(directory, ["diff", "--name-only", "-z", stash + "^1", stash]))
        parents = kit_lines(directory, ["rev-list", "--parents", "-n", "1", stash])
        hashes = parents[0].split()[1:] if parents else []
        if len(hashes) >= 3:
            names |= set(kit_git(directory, ["ls-tree", "-r", "-z", "--full-tree", "--name-only",
                                             hashes[2]]))
        hit = {p for p in names if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if action not in ("push", "save"):
        return "-"
    opts, operands, after, _ = kit_split(rest, {"-m", "--message", "--pathspec-from-file"})
    if kit_has(opts, {"--pathspec-from-file"}):
        raise KitUnread("pathspec file")
    spec = after + (operands if action == "push" else [])
    names = set(kit_git(directory, ["diff", "--name-only", "-z", "HEAD", "--", *spec]))
    if kit_has(opts, {"--include-untracked"}, "u"):
        names |= set(kit_git(directory, ["ls-files", "-z", "--others", "--exclude-standard",
                                         "--full-name", "--", *spec]))
    if kit_has(opts, {"--all"}, "a"):
        names |= set(kit_git(directory, ["ls-files", "-z", "--others", "--full-name", "--", *spec]))
    hit = {p for p in names if is_kit(p)}
    return kit_deny(hit) if hit else "-"


def kit_commits(directory, operands):
    """Each commit an operand names; a range `A..B` gives every commit in it."""
    out = []
    for op in operands:
        if ".." in op:
            out.extend(kit_lines(directory, ["rev-list", op]))
        elif kit_resolves(directory, op):
            out.append(op)
    return out


def kit_pick(args, directory):
    opts, operands, _, vals = kit_split(args, {"-m", "--mainline", "-X", "--strategy-option",
                                               "--strategy", "-S", "--gpg-sign"})
    if kit_has(opts, {"--continue", "--abort", "--skip", "--quit"}):
        return "-"
    mainline = vals.get("-m") or vals.get("--mainline")
    names = set()
    for c in kit_commits(directory, operands):
        parents = kit_lines(directory, ["rev-list", "--parents", "-n", "1", c])
        count = len(parents[0].split()) - 1 if parents else 0
        if count == 0:
            names |= set(kit_git(directory, ["diff-tree", "--root", "--no-commit-id", "--name-only",
                                             "-r", "-z", c]))
        elif count == 1:
            names |= set(kit_git(directory, ["diff", "--name-only", "-z", c + "^", c]))
        elif mainline is None:
            return ask(f"{c} is a merge commit and no -m names its mainline: the hook cannot read "
                       "which kit files it brings.")
        else:
            names |= set(kit_git(directory, ["diff", "--name-only", "-z", f"{c}^{mainline}", c]))
    hit = {p for p in names if is_kit(p)}
    return kit_bring(hit) if hit else "-"


def kit_reset(args, directory):
    opts, operands, after, _ = kit_split(args, {"--pathspec-from-file"})
    if kit_has(opts, {"--pathspec-from-file"}):
        raise KitUnread("pathspec file")
    rev = None
    paths = list(after)
    if operands and kit_resolves(directory, operands[0]):
        rev, paths = operands[0], paths + operands[1:]
    else:
        paths += operands
    if paths:
        hit = {kit_rel(directory, p) for p in paths if not has_glob_or_magic(p)}
        hit = {p for p in hit if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if kit_has(opts, {"--soft"}):
        return "-"
    if kit_has(opts, {"--keep", "--merge"}):
        if rev is None:
            return "-"
        hit = {p for p in kit_git(directory, ["diff", "--name-only", "-z", "HEAD", rev]) if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if operands and rev is None:
        return "-"
    if kit_has(opts, {"--hard"}):
        names = kit_git(directory, ["diff", "--name-only", "-z", rev or "HEAD"])
    elif rev is not None:
        names = kit_git(directory, ["diff", "--cached", "--name-only", "-z", rev])
    else:
        return "-"
    hit = {p for p in names if is_kit(p)}
    return kit_bring(hit) if hit else "-"


def kit_rule(sub, args, directory):
    """`-`, a kit deny or a kit ask for one git call in an installed project."""
    if sub in ("checkout", "switch", "merge", "rebase", "cherry-pick", "revert"):
        args = kit_prev(args)
    if sub in ("apply", "am"):
        hit = {p for p in kit_numstat(directory, args, sub) if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if sub in ("checkout", "switch", "restore"):
        return kit_checkout(sub, args, directory)
    if sub == "rm":
        opts, operands, after, _ = kit_split(args, {"--pathspec-from-file"})
        if kit_has(opts, {"--dry-run"}, "n"):
            return "-"
        if kit_has(opts, {"--pathspec-from-file"}):
            raise KitUnread("pathspec file")
        names = kit_git(directory, ["ls-files", "-z", "--full-name", "--", *operands, *after])
        hit = {p for p in names if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if sub == "mv":
        opts, operands, after, _ = kit_split(args, set())
        operands += after
        if kit_has(opts, {"--dry-run"}, "n") or len(operands) < 2:
            return "-"
        sources, dest = operands[:-1], operands[-1]
        names = set(kit_git(directory, ["ls-files", "-z", "--full-name", "--", *sources]))
        names.add(kit_rel(directory, dest))
        names |= {kit_rel(directory, os.path.join(dest, os.path.basename(s.rstrip("/")))) for s in sources}
        hit = {p for p in names if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if sub == "stash":
        return kit_stash(args, directory)
    if sub == "merge-file":
        opts, operands, _, _ = kit_split(args, {"-L"})
        if kit_has(opts, {"--stdout"}, "p") or not operands:
            return "-"
        rel = kit_rel(directory, operands[0])
        return kit_deny({rel}) if is_kit(rel) else "-"
    if sub == "checkout-index":
        opts, operands, after, _ = kit_split(args, set())
        if kit_has(opts, {"--stdin"}):
            raise KitUnread("stdin")
        if kit_has(opts, {"--prefix"}):
            return "-"
        if kit_has(opts, {"--all"}, "a"):
            names = set(kit_git(directory, ["ls-files", "-z", "--full-name"]))
        else:
            names = {kit_rel(directory, p) for p in operands + after}
        hit = {p for p in names if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if sub == "read-tree":
        opts, operands, _, _ = kit_split(args, {"--prefix", "--index-output", "--exclude-per-directory"})
        if kit_has(opts, {"--dry-run"}, "n") or kit_has(opts, {"--prefix", "--index-output"}):
            return "-"
        names = set()
        if kit_has(opts, {"--empty"}):
            names |= set(kit_git(directory, ["ls-files", "-z", "--full-name"]))
        for tree in operands:
            names |= set(kit_git(directory, ["diff", "--cached", "--name-only", "-z", tree]))
        hit = {p for p in names if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if sub == "reset":
        return kit_reset(args, directory)
    if sub == "update-index":
        opts, operands, after, _ = kit_split(args, set())
        if kit_has(opts, {"--stdin", "--index-info"}):
            raise KitUnread("stdin")
        if not kit_has(opts, {"--add", "--remove", "--force-remove", "--chmod", "--cacheinfo"}):
            return "-"
        paths = [p.rsplit(",", 1)[-1] for p in operands + after]
        hit = {kit_rel(directory, p) for p in paths}
        hit = {p for p in hit if is_kit(p)}
        return kit_deny(hit) if hit else "-"
    if sub == "merge":
        opts, operands, _, _ = kit_split(args, {"-m", "-s", "-X", "-F", "--strategy",
                                                "--strategy-option", "--file", "--into-name"})
        if kit_has(opts, {"--abort", "--continue", "--quit"}):
            return "-"
        names = set()
        for c in operands:
            if kit_resolves(directory, c):
                names |= set(kit_git(directory, ["diff", "--name-only", "-z", f"HEAD...{c}"]))
        hit = {p for p in names if is_kit(p)}
        return kit_bring(hit) if hit else "-"
    if sub == "rebase":
        opts, operands, _, vals = kit_split(args, {"--onto", "-s", "-X", "--strategy",
                                                   "--strategy-option", "-x", "--exec"})
        if kit_has(opts, {"--continue", "--abort", "--skip", "--quit", "--edit-todo",
                          "--show-current-patch"}):
            return "-"
        upstream = operands[0] if operands else "@{u}"
        if not kit_resolves(directory, upstream):
            if not operands:
                return ask("This git rebase has no upstream configured: the hook cannot read which "
                           "kit files it brings.")
            return "-"
        # The tree after a rebase: a <branch> is switched to first (HEAD to <branch>), --onto drops
        # the commits between <upstream> and HEAD (<upstream> to <onto>), and the upstream's own
        # commits come in (HEAD...<upstream>).
        names = set(kit_git(directory, ["diff", "--name-only", "-z", f"HEAD...{upstream}"]))
        branch = operands[1] if len(operands) > 1 else None
        if branch and kit_resolves(directory, branch):
            names |= set(kit_git(directory, ["diff", "--name-only", "-z", "HEAD", branch]))
        onto = vals.get("--onto")
        if onto and kit_resolves(directory, onto):
            names |= set(kit_git(directory, ["diff", "--name-only", "-z", upstream, onto]))
        hit = {p for p in names if is_kit(p)}
        return kit_bring(hit) if hit else "-"
    if sub in ("cherry-pick", "revert"):
        return kit_pick(args, directory)
    if sub == "pull":
        return ask("This git pull cannot read the kit changes before the fetch: in an installed "
                   "project kit code comes from install.sh. Fetch, then merge with the branch named.")
    if sub in ("bisect", "sparse-checkout", "filter-branch") or \
            (sub == "submodule" and "update" in args):
        return ask(f"This git {sub} rewrites the work tree with files the hook cannot list in "
                   "advance, kit code included: in an installed project kit code comes from install.sh.")
    return "-"


def kit_verdict(sub, args, directory, ctx):
    """`-`, `ask:` or `deny:` for kit code; the LoopKit repo itself always gets `-`."""
    if not KIT_INSTALLED or ctx["moved"]:
        return "-"
    unsafe = ask(f"This git {sub} may write kit code, and the hook cannot read this repository "
                 "safely to check which files it writes.")
    if ctx["dir_unread"] and sub in KIT_SUBS:
        return unsafe
    if not os.path.isdir(directory):
        return "-"
    runs, args, _, problem = expand_alias(sub, args, directory)
    if problem or runs not in KIT_SUBS:
        return "-"
    if ctx["git_env"] or not readable_git_dir(directory):
        return unsafe
    try:
        kit_set_root(directory)
        return kit_rule(runs, args, directory)
    except KitUnread as exc:
        return ask(f"This git {runs} may write kit code, and the hook could not read which files "
                   f"it writes ({exc}: stdin, an unreadable patch or a failed git call).")


def kit_combine(destr, kit):
    """deny > ask > `-`: a kit deny upgrades an ask; a kit ask is appended to an existing one."""
    if kit == "-" or destr.startswith("deny:"):
        return destr
    if kit.startswith("deny:") or destr == "-":
        return kit
    return destr + " " + kit[len("ask:"):]


DESTRUCTIVE_RULES = {"clean": clean_rule, "reset": reset_rule, "stash": stash_rule,
                     "branch": branch_rule, "update-ref": update_ref_rule,
                     "checkout": checkout_rule, "restore": checkout_rule,
                     "worktree": worktree_rule, "config": config_rule, "init": init_rule,
                     **{s: network_rule for s in NETWORK_SUBS}}


def destructive_verdict(sub, args, directory, ctx):
    """`-`, `ask:<reason>` or `deny:<reason>`: what this call, alias expanded, can destroy."""
    for value in ctx["configs"]:
        key = value.partition("=")[0].lower()
        if key.endswith(".uploadpack") or (key.startswith("remote.") and key.endswith(".fetch")):
            return ask(f"This git call sets {key} on the command line: it picks the program git "
                       "runs, or rewrites which local refs a fetch moves.")
    runs, args, via_alias, problem = expand_alias(sub, args, directory)
    if problem:
        return ask(f"'git {sub}' is an alias the hook could not expand: {problem}.")
    rule = DESTRUCTIVE_RULES.get(runs)
    if rule is None:
        return "-"
    return rule(runs, args, directory, {**ctx, "via_alias": via_alias})


def parse_git(seg, start, base, assigns):
    directory, alias_cfg, i = base, 0, start
    git_dir = work_tree = None
    other_globals = dir_unread = False
    configs, dash_c = [], []
    git_env = any(a.startswith("GIT_") for a in assigns)
    for assign in assigns:
        name, _, value = assign.partition("=")
        if name == "GIT_DIR":
            git_dir = value
        elif name == "GIT_WORK_TREE":
            work_tree = value
        else:
            state["loose"] = True
            if name.startswith("GIT_CONFIG"):
                alias_cfg = 1
    while i < len(seg) and seg[i].startswith("-"):
        opt = seg[i]
        name, eq, value = opt.partition("=")
        if opt in WITH_VALUE:
            value = seg[i + 1] if i + 1 < len(seg) else ""
            i += 2
        else:
            i += 1
            if not eq:
                value = None
        if opt not in ALLOWED_ADD_GLOBALS:
            other_globals = True
        if opt == "-C":
            dash_c.append(value)
            directory = os.path.join(directory, value)
            if value.startswith("~") or any(ch in value for ch in "$`*?[{}"):
                dir_unread = True
        if name == "--git-dir" and value is not None:
            git_dir = value
        if name == "--work-tree" and value is not None:
            work_tree = value
        if name in ("-c", "--config-env") and value:
            configs.append(value)
            if hides_config(value):
                alias_cfg = 1
    if i >= len(seg):
        state["loose"] = True
        return
    if seg[i] not in READ_SUBS or configs:
        state["loose"] = True
    if work_tree:
        directory = os.path.join(directory, work_tree)
    elif git_dir:
        directory = os.path.join(directory, git_dir)
    sub = seg[i]
    if any(ch in sub for ch in "$`'\"{*?[\n"):
        sub = HIDDEN
    if sub == "config" and any(hides_config(a) for a in seg[i + 1:]):
        alias_cfg = 1
    force = 1 if sub == "push" and is_force(seg[i + 1:]) else 0
    clean = directory.replace("\t", " ").replace("\n", " ") or "."
    sub = sub.replace("\t", " ").replace("\n", " ")
    if len(rows) >= MAX_GIT_SEGMENTS:
        state["capped"] = True
        return
    args = strip_redirections(seg[i + 1:])
    if sub not in ADD_SUBS:
        addv = "-"
    elif state["cd"]:
        addv = "cd"
    else:
        addv = add_verdict(args, directory, other_globals, git_env, dir_unread)
        if (addv == "ok" or addv.startswith("unsafe:")) and state["prior"]:
            addv = "prior"
    destr = "-"
    if sub != HIDDEN:
        destr = destructive_verdict(sub, args, directory, {
            "configs": configs, "other_globals": other_globals, "git_env": git_env,
            "dir_unread": dir_unread, "moved": state["cd"] or state["prior"]})
    if sub != HIDDEN and sub not in ADD_SUBS and destr == "-":
        proven = state["cd"] and not (git_dir or work_tree) and not git_env \
            and (directory == base or dash_c_ok(dash_c, directory, base)) \
            and ((read_only_call(sub, args) and cd_proven()
                  and (sub in CD_FREE_SUBS or (not configs and same_tree_cds(base))))
                 or root_fetch(sub, args, base))
        destr = foreign_verdict(sub, directory, state["cd"] and not proven)
    if sub != HIDDEN:
        destr = kit_combine(destr, kit_verdict(sub, args, directory, {
            "dir_unread": dir_unread, "git_env": git_env, "moved": state["cd"]}))
    destr = destr.replace("\t", " ").replace("\n", " ")
    rows.append(f"{sub}\t{clean}\t{alias_cfg}\t{force}\t{flags_column(args)}"
                f"\t{addv.replace(chr(10), ' ')}\t{destr}")


def nested(text, base, depth):
    try:
        walk(text, base, depth)
    except ValueError:
        state["unread"] = True


def quiet_git(seg, i):
    if seg[i] != "git" and not seg[i].endswith("/git"):
        return False
    j = i + 1
    while j < len(seg) and seg[j].startswith("-"):
        j += 2 if seg[j] in WITH_VALUE else 1
    return j >= len(seg) or seg[j] in QUIET_SUBS


def walk(text, base, depth):
    pending = False
    for seg in segments(tokens(text)):
        if pending:
            state["prior"] = True
        if depth < 3:
            for tok in seg:
                if "$(" in tok or "`" in tok:
                    nested(tok.replace("$(", " ( ").replace("`", " ; "), base, depth + 1)
        if any("<(" in tok or ">(" in tok for tok in seg):
            state["loose"] = True
        i = 0
        while i < len(seg) and (seg[i] in PREFIXES or is_assignment(seg[i])):
            i += 1
        if depth > 0 or i >= len(seg) or seg[i] not in INERT or writes_file(seg[i:]):
            state["inert"] = False
        if i >= len(seg):
            pending = any(is_assignment(t) for t in seg)
            if pending:
                state["loose"] = True
            continue
        pending = not quiet_git(seg, i)
        prog = seg[i]
        if "$" in prog or "`" in prog:
            state["loose"] = True
        if prog in ("cd", "pushd"):
            state["cd"] = True
            note_cd(seg[i + 1:], base)
            continue
        if prog == "popd":
            state["cd"] = True
            continue
        if prog == "eval":
            if depth < 3:
                nested(" ".join(seg[i + 1:]), base, depth + 1)
            else:
                state["loose"] = True
            continue
        if os.path.basename(prog) in SHELLS:
            j = i + 1
            walked = False
            while j < len(seg):
                flag = seg[j]
                if flag in ("-o", "+o"):
                    j += 2
                elif flag.startswith("--"):
                    j += 1
                elif flag.startswith(("-", "+")):
                    if "c" in flag[1:] and flag.startswith("-"):
                        if depth < 3 and j + 1 < len(seg):
                            nested(seg[j + 1], base, depth + 1)
                            walked = True
                            if seg[j + 1].startswith("-"):
                                state["loose"] = True
                        elif j + 1 < len(seg):
                            state["loose"] = True
                        break
                    j += 1
                else:
                    break
            if not walked and any(t == "git" or t.endswith("/git") or LOOSE_TOKEN.search(t)
                                  for t in seg[i + 1:]):
                state["loose"] = True
            continue
        if prog == "git" or prog.endswith("/git"):
            parse_git(seg, i + 1, base, [t for t in seg[:i] if is_assignment(t)])
        elif any(t == "git" or t.endswith("/git") for t in seg[i + 1:]):
            state["unread"] = True
        elif os.path.basename(prog).endswith("git") or os.path.basename(prog).startswith("git-"):
            state["loose"] = True
        elif any(LOOSE_TOKEN.search(t) for t in seg[i:]):
            if os.path.basename(prog) in READERS:
                state["loose_reader"] = True
            else:
                state["loose"] = True
    if pending:
        state["prior"] = True


def logical_lines(text):
    out, cur, quote, i = [], [], "", 0
    while i < len(text):
        ch = text[i]
        if quote == "'":
            quote = "" if ch == "'" else quote
        elif ch == "\\" and text[i + 1:i + 2] == "\n":
            i += 2
            continue
        elif ch == "\\" and i + 1 < len(text):
            cur.append(ch)
            i += 1
            ch = text[i]
        elif quote == '"':
            quote = "" if ch == '"' else quote
        elif ch in "'\"":
            quote = ch
        elif ch == "\n":
            out.append("".join(cur))
            cur = []
            i += 1
            continue
        cur.append(ch)
        i += 1
    out.append("".join(cur))
    return out


def heredoc_free_lines(text):
    lines = text.split("\n")
    kept, i = [], 0
    while i < len(lines):
        kept.append(lines[i])
        match = HEREDOC.search(lines[i])
        if match:
            strip_tabs, word = match.group(1) == "-", match.group(2)
            for j in range(i + 1, len(lines)):
                candidate = lines[j].lstrip("\t") if strip_tabs else lines[j]
                if candidate == word:
                    i = j
                    break
        i += 1
    return logical_lines("\n".join(kept))


def fallback_target(seg, k, base):
    j, directory, tree = k + 1, base, None
    while j < len(seg) and seg[j].startswith("-"):
        opt = seg[j]
        name, eq, value = opt.partition("=")
        if opt in WITH_VALUE:
            value, eq = (seg[j + 1] if j + 1 < len(seg) else ""), "="
        if eq and name == "-C":
            directory = os.path.join(directory, value)
        elif eq and name == "--work-tree":
            tree = ("work", value)
        elif eq and name == "--git-dir" and (tree is None or tree[0] != "work"):
            tree = ("git", value)
        j += 2 if opt in WITH_VALUE else 1
    if tree is not None:
        directory = os.path.join(directory, tree[1])
    return j, directory.replace("\t", " ").replace("\n", " ")


def fallback_rows(text, base, strict=False, remote=False, moved=False):
    found = []
    for line in heredoc_free_lines(text):
        try:
            words, split_only = tokens(line), False
        except ValueError:
            words, split_only = line.split(), True
        for seg in segments(words):
            for k, tok in enumerate(seg):
                if tok != "git" and not tok.endswith("/git"):
                    continue
                j, target = fallback_target(seg, k, base)
                if j >= len(seg):
                    continue
                sub, rest = seg[j], strip_redirections(seg[j + 1:])
                if remote and sub in ("push", "send-pack"):
                    force = 1 if sub == "push" and is_force(rest) else 0
                    found.append(f"?fb-push\t{target}\t0\t{force}\t-\t-")
                elif remote and sub in ("merge", "rebase"):
                    found.append(f"?fb-merge\t{target}\t0\t0\t{sub}\t-\t{'cd' if moved else '-'}")
                elif sub in ADD_SUBS:
                    found.append(f"?fb-add\t{base}\t0\t0\t-\t-")
                elif sub in ("commit", "switch", "checkout"):
                    family = COMMIT if sub == "commit" else SWITCH
                    if split_only:
                        bare = [w.replace("'", "").replace('"', "") for w in rest]
                        flags = [f for f in classify(bare, family, stop_at_dashdash=False)
                                 if f != "pathspec"]
                    else:
                        flags = classify(rest, family)
                    if strict:
                        found.append(f"?fb-cap\t{base}\t0\t0\t{sub}:{','.join(flags)}\t-")
                    elif flags:
                        found.append(f"?fb-flags\t{base}\t0\t0\t{', '.join(flags)}\t-")
    return found


def raw_rows(text, base, adds_only=False):
    words = [w for w in RAW_SEPARATORS.split(text.replace("\\\n", "")) if w]
    found = []
    for k, word in enumerate(words):
        if word != "git" and not word.endswith("/git"):
            continue
        j = k + 1
        while j < len(words) and words[j].startswith("-"):
            j += 2 if words[j] in WITH_VALUE else 1
        if j >= len(words):
            continue
        if words[j] in ADD_SUBS:
            found.append(f"?fb-add\t{base}\t0\t0\t-\t-")
        elif not adds_only and words[j] in ("commit", "switch", "checkout"):
            found.append(f"?fb-cap\t{base}\t0\t0\t{words[j]}:\t-")
    return found


failed = False
try:
    walk(sys.argv[1], sys.argv[2], 0)
except ValueError:
    failed = True
base_dir = sys.argv[2].replace("\t", " ").replace("\n", " ")
if failed:
    plain = "\n".join(heredoc_free_lines(sys.argv[1]))
    out = fallback_rows(sys.argv[1], base_dir) + raw_rows(plain, base_dir, adds_only=True)
    out.append("UNPARSABLE")
else:
    out = rows
    if state["unread"]:
        out.append("?unread\t.\t0\t0\t-\t-")
        out.extend(fallback_rows(sys.argv[1], base_dir, remote=True, moved=state["cd"]))
    if state["capped"]:
        out.extend(fallback_rows(sys.argv[1], base_dir, strict=True))
        out.extend(raw_rows(sys.argv[1], base_dir) + ["UNPARSABLE"])
if state["inert"] and not failed:
    out.append("#all-inert")
if state["loose_reader"] and not state["loose"]:
    out.append("#loose-reader")
if state["loose"] or state["loose_reader"]:
    out.append("#loose")
out.append(f"#end\t{len(out)}")
print("\n".join(out))
PY
}

# The parser is trusted only when python3 runs, exits 0 and prints its end
# marker last; anything else leaves PARSED empty and arms the floor below.
PARSE_FAILED=0
PARSE_TRUSTED=0
GIT_LOOSE=0
GIT_LOOSE_READER=0
GIT_ALL_INERT=0
cwk_tdd_load || true
if command -v python3 >/dev/null 2>&1 && PARSED=$(parse_segments "$COMMAND" "$BASE_DIR") \
   && [[ "${PARSED##*$'\n'}" =~ ^#end$'\t'[0-9]+$ ]]; then
    PARSE_TRUSTED=1
    if [[ "$PARSED" == *$'\n'* ]]; then PARSED="${PARSED%$'\n'*}"; else PARSED=""; fi
    while :; do
        marker="${PARSED##*$'\n'}"
        case "$marker" in
            '#loose') GIT_LOOSE=1 ;;
            '#loose-reader') GIT_LOOSE_READER=1 ;;
            '#all-inert') GIT_ALL_INERT=1 ;;
            *) break ;;
        esac
        if [[ "$PARSED" == *$'\n'* ]]; then PARSED="${PARSED%$'\n'*}"; else PARSED=""; fi
    done
else
    PARSED=""
    PARSE_FAILED=1
fi
[[ $'\n'"$PARSED"$'\n' == *$'\n'UNPARSABLE$'\n'* ]] && PARSE_FAILED=1

# The floor reads the first parsed call's tree; the `-C` regex is the fallback
# for a command the parser could not read.
FIRST_DIR=$(printf '%s\n' "$PARSED" | awk -F'\t' 'NF > 1 && $1 != "?unread" && $1 !~ /^\?fb-/ { print $2; exit }')
[[ -n "$FIRST_DIR" ]] && CWD="$FIRST_DIR"

# A marker row: a git call the parser did not read (wrapper, swallowed nested
# failure). The old `-C` regex tree, or the cwd, then counts too.
UNREAD=0
[[ $'\n'"$PARSED"$'\n' == *$'\n'"?unread"$'\t'* ]] && UNREAD=1

BRANCH=$(git -C "$CWD" branch --show-current 2>/dev/null || echo "")

# Unborn HEAD or no repo: the first commit necessarily lands on the initial
# branch — that one is not the failure mode this hook exists for.
HAS_COMMITS=1
git -C "$CWD" rev-parse --verify HEAD >/dev/null 2>&1 || HAS_COMMITS=0

if [[ "$UNREAD" -eq 1 ]] && ! on_protected_branch && dir_protected "${GIT_DIR_ARG:-$BASE_DIR}"; then
    BRANCH="$SEG_BRANCH"
    HAS_COMMITS=1
fi

BUILTINS=""
is_builtin() {
    [[ -z "$BUILTINS" ]] && BUILTINS=$'\n'"$(git --list-cmds=builtins 2>/dev/null || true)"$'\n'
    [[ "$BUILTINS" == *$'\n'"$1"$'\n'* ]]
}
# Sets EFF_SUB (the sub itself when a builtin, else its alias's first word) and ALIAS.
effective_sub() {
    EFF_SUB="$1"
    ALIAS=""
    is_builtin "$1" && return 0
    [[ -d "$2" ]] || return 0
    ALIAS=$(git -C "$2" config --get "alias.$1" 2>/dev/null || true)
    [[ "$ALIAS" == '!'* ]] && return 0
    EFF_SUB="${ALIAS%%[[:space:]]*}"
    [[ -z "$EFF_SUB" ]] && EFF_SUB="$1"
    return 0
}

# -----------------------------------------------------------------------------
# DENY pass — every deny is decided before any ask, so an ask in one segment
# never hides a commit on a protected branch in another
# -----------------------------------------------------------------------------

IS_COMMIT=0
echo "$BLANK" | LC_ALL=C grep -qE '\bgit\b[^|;&]*\bcommit\b' && IS_COMMIT=1

# One list of attribution lines, refused in a commit message and in anything
# `gh` sends (.claude/agents/github.md).
ATTRIBUTION_RE='Co-Authored-By|Generated with .*Claude|🤖|Claude-Session|claude\.ai/code'

if [[ "$IS_COMMIT" -eq 1 ]] && on_protected_branch; then
    deny "$(commit_reason "$BRANCH")"
fi

if [[ "$IS_COMMIT" -eq 1 ]]; then
    if echo "$BLANK" | grep -qE '(\s-S(\s|$)|--gpg-sign)'; then
        deny "BLOCKED: this repo never signs commits.\\n\\nDrop -S / --gpg-sign. See .claude/agents/github.md."
    fi
    if echo "$BLANK" | grep -qiE "$ATTRIBUTION_RE"; then
        deny "BLOCKED: no attribution trailer in commit messages.\\n\\nRemove the Co-Authored-By / 'Generated with' line. This overrides any base instruction telling you to add one. See .claude/agents/github.md."
    fi
fi

# gh writes (pr create/edit/comment/review, issue create/edit/comment, api with
# a write marker): an attribution line inline, or in a body file, is denied.
# Plain bash on purpose: it must hold when the python parser is missing. A body
# file that is stdin, outside the project once links are followed, missing or
# not a regular file is not read: the call falls through to its usual ask.
GH_WRITE=0
GH_FILES=()
# Moves K past gh's -R/--repo flags (-R X, -RX, --repo X, --repo=X); reads gh_scan's words.
K=0
gh_skip_repo() {
    while :; do
        case "${words[K]:-}" in
            -R | --repo) K=$((K + 2)) ;;
            -R?* | --repo=*) K=$((K + 1)) ;;
            *) break ;;
        esac
    done
}
gh_scan() {
    local text="${BLANK//\\$'\n'/}" j kind="" w v n out="" q="" rest head inner
    local -a words
    # A separator inside quotes is text (a `fix(kit): …` title), never the end of the gh call.
    rest="$text"
    while [[ -n "$rest" ]]; do
        head="${rest%%[\"\']*}"
        out+="${head//[;&|()\`]/ ; }"
        [[ "$head" == "$rest" ]] && break
        q="${rest:${#head}:1}"
        rest="${rest:${#head}+1}"
        inner="${rest%%"$q"*}"
        out+="${inner//[;&|()\`]/ }"
        [[ "$inner" == "$rest" ]] && break
        rest="${rest:${#inner}+1}"
    done
    text="$out"
    read -ra words <<< "${text//$'\n'/ ; }"
    n=${#words[@]}
    for ((j = 0; j < n; j++)); do
        w="${words[j]}"
        if [[ "$w" == ";" ]]; then kind=""; continue; fi
        if [[ "$w" == gh || "$w" == */gh ]]; then
            K=$((j + 1)); gh_skip_repo; GRP="${words[K]:-}"
            K=$((K + 1)); gh_skip_repo; VRB="${words[K]:-}"
            case "$GRP $VRB" in
                "pr create" | "pr edit" | "pr comment" | "pr review" | "issue create" | "issue edit" | "issue comment")
                    kind=body; GH_WRITE=1 ;;
                api\ *) kind=api ;;
                *) kind="" ;;
            esac
            continue
        fi
        [[ -n "$kind" ]] || continue
        v=""
        if [[ "$kind" == body ]]; then
            case "$w" in
                --body-file=*) v="${w#*=}" ;;
                --body-file | -F) v="${words[j + 1]:-}" ;;
                -F?*) v="${w#-F}" ;;
            esac
        else
            case "$w" in
                -X | --method)
                    [[ "${words[j + 1]:-}" =~ ^[Gg][Ee][Tt]$ ]] || GH_WRITE=1 ;;
                -X?* | --method=*)
                    v="${w#-X}"; v="${v#--method=}"
                    [[ "$v" =~ ^[Gg][Ee][Tt]$ ]] || GH_WRITE=1
                    v="" ;;
                -f | -f?* | --raw-field | --raw-field=*) GH_WRITE=1 ;;
                -F | --field) GH_WRITE=1; v="${words[j + 1]:-}" ;;
                -F?* | --field=*) GH_WRITE=1; v="${w#-F}"; v="${v#--field=}" ;;
                --input) GH_WRITE=1; GH_FILES+=("${words[j + 1]:-}") ;;
                --input=*) GH_WRITE=1; GH_FILES+=("${w#*=}") ;;
            esac
            [[ "$v" == *=@* ]] && v="${v#*=@}" || v=""
        fi
        [[ -n "$v" ]] && GH_FILES+=("$v")
    done
    return 0
}
if echo "$COMMAND" | LC_ALL=C grep -qE '\bgh\b'; then
    gh_scan
    if [[ "$GH_WRITE" -eq 1 ]]; then
        if echo "$BLANK" | grep -qiE "$ATTRIBUTION_RE"; then
            deny "BLOCKED: attribution line in a gh body (inline): the project forbids it (.claude/agents/github.md).\\n\\nRemove the Co-Authored-By / 'Generated with' / session line and send it again."
        fi
        for GH_FILE in ${GH_FILES[@]+"${GH_FILES[@]}"}; do
            [[ -n "$GH_FILE" && "$GH_FILE" != - ]] || continue
            GH_REAL="$(cwk_real_file "$GH_FILE" "$BASE_DIR")" || continue
            cwk_real_rel "$GH_FILE" "$BASE_DIR" >/dev/null || continue
            [[ -f "$GH_REAL" && -r "$GH_REAL" ]] || continue
            if head -c 1048576 -- "$GH_REAL" 2>/dev/null | grep -qiE "$ATTRIBUTION_RE"; then
                deny "BLOCKED: attribution line in a gh body (file $GH_FILE): the project forbids it (.claude/agents/github.md).\\n\\nRemove the Co-Authored-By / 'Generated with' / session line from the file and send it again."
            fi
        done
    fi
fi

# The python floor: the parser did not run or cannot be trusted, so the
# subcommand after each `git` word (global options and their values skipped)
# decides alone — every add denied first, then every commit/switch/checkout asked.
FLOOR_SUBS=()
floor_subs() {
    local text="${BLANK//\\$'\n'/}" j
    local -a words
    text="${text//[;&|()\"\'\`\$]/ }"
    read -ra words <<< "${text//$'\n'/ }"
    for ((j = 0; j < ${#words[@]}; j++)); do
        [[ "${words[j]}" == git || "${words[j]}" == */git ]] || continue
        while ((j + 1 < ${#words[@]})) && [[ "${words[j + 1]}" == -* ]]; do
            case "${words[j + 1]}" in
                -C|-c|--git-dir|--work-tree|--namespace|--config-env|--exec-path|--attr-source) j=$((j + 2)) ;;
                *) j=$((j + 1)) ;;
            esac
        done
        if ((j + 1 < ${#words[@]})); then
            FLOOR_SUBS+=("${words[j + 1]}")
        fi
    done
    return 0
}
if [[ "$PARSE_TRUSTED" -eq 0 ]]; then
    floor_subs
    for FLOOR_SUB in "${FLOOR_SUBS[@]}"; do
        [[ "$FLOOR_SUB" == add || "$FLOOR_SUB" == stage ]] && deny "$ADD_UNREADABLE_REASON"
    done
    for FLOOR_SUB in "${FLOOR_SUBS[@]}"; do
        [[ "$FLOOR_SUB" == commit ]] && on_protected_branch && deny "$(commit_reason "$BRANCH")"
    done
    for FLOOR_SUB in "${FLOOR_SUBS[@]}"; do
        if [[ "$KIT_INSTALLED" == 1 && "$FLOOR_SUB" =~ ^(apply|am|restore|rm|mv|stash|merge-file|checkout-index|read-tree|reset|update-index|merge|rebase|cherry-pick|revert|pull|bisect|sparse-checkout|submodule|filter-branch)$ ]]; then
            ask "The hook could not run its parser (python3 missing or failed); this git $FLOOR_SUB may write kit code and is not checked. Show the exact call, then let the user decide."
        fi
    done
    for FLOOR_SUB in "${FLOOR_SUBS[@]}"; do
        if [[ "$FLOOR_SUB" =~ ^(commit|switch|checkout)$ ]]; then
            ask "The hook could not run its parser (python3 missing or failed); this git $FLOOR_SUB is not checked. Show the exact call, then let the user decide."
        fi
    done
fi

while IFS=$'\t' read -r SUB DIR _ _ _ ADDV DESTR; do
    [[ "$SUB" == "?fb-add" ]] && deny "$ADD_UNREADABLE_REASON"
    [[ -z "$SUB" || "$SUB" == UNPARSABLE || "$SUB" == "?unread" || "$SUB" == "?fb-flags" || "$SUB" == "?fb-cap" \
       || "$SUB" == "?fb-push" || "$SUB" == "?fb-merge" ]] && continue
    if [[ -n "$ADDV" && "$ADDV" != "-" && "$ADDV" != ok && "$ADDV" != unsafe:* ]]; then
        deny "$(add_reason "$ADDV")"
    fi
    [[ "$DESTR" == deny:* ]] && deny "${DESTR#deny:}"
    effective_sub "$SUB" "$DIR"
    [[ "$EFF_SUB" == commit ]] && dir_protected "$DIR" && deny "$(commit_reason "$SEG_BRANCH")"
    [[ "$SUB" != add && "$SUB" != stage && ( "$EFF_SUB" == add || "$EFF_SUB" == stage ) ]] && deny "$ADD_HIDDEN_REASON"
done <<< "$PARSED"

# -----------------------------------------------------------------------------
# ASK pass — anything that leaves the machine or merges into a protected branch
#
# GitHub writes first: they act on a REMOTE, so they need no git tree at all
# (`gh issue create -R owner/repo` works from anywhere). Only after the deny pass,
# so a gh ask never hides a commit on a protected branch.
# -----------------------------------------------------------------------------

# The pass's own first push of its branch and its PR, in the exact forms the github agent
# writes, run without a prompt when the tree's loop record (written by loop-record.py from the
# user's plan-gate go) is valid and the default branch has a server barrier. Anything else
# falls through to the asks below (docs/specs/loop-to-pr.md, V5).
# guarded_block_check <tree> <base> <body file>: in auto mode (and on a released record) the PR body must carry, byte for byte,
# the Guarded files touched block recomputed here after one fetch of the base (docs/specs/auto-mode.md,
# step 5); denies otherwise.
guarded_block_check() {
    local cap block body
    cap="$(command -v timeout || command -v gtimeout)" \
        || deny "auto mode: cannot compute Guarded files touched — no timeout command to bound the fetch of origin/$2."
    GIT_TERMINAL_PROMPT=0 "$cap" -k 1 8 git -C "$1" fetch -q --no-tags origin "$2" </dev/null >/dev/null 2>&1 \
        || deny "auto mode: cannot compute Guarded files touched — git fetch origin $2 failed, so the pass's PR is not opened."
    block="$(cd "$1" && python3 -I "$(dirname "${BASH_SOURCE[0]}")/loop-record.py" --guarded-block --no-fetch 2>/dev/null)" \
        && [[ -n "$block" ]] \
        || deny "auto mode: cannot compute Guarded files touched (loop-record.py --guarded-block failed), so the pass's PR is not opened."
    local head_re='^<!-- guarded-files head:([0-9a-f]{40}) -->$' last stale="" line cur
    last="${block##*$'\n'}"
    [[ "$last" =~ $head_re ]] && block="${block%$'\n'"$last"}"
    body="$(cat "$3" 2>/dev/null)" || body=""
    if [[ "$body" != *"$block"* ]]; then
        while IFS= read -r line; do
            [[ "$line" =~ $head_re ]] && stale="${BASH_REMATCH[1]}"
        done <<< "$body"
        cur="$(git -C "$1" rev-parse HEAD 2>/dev/null)"
        [[ -z "$stale" || -z "$cur" || "$stale" == "$cur" ]] \
            || deny "auto mode: the block in the body was computed on ${stale:0:7}, HEAD is now ${cur:0:7}: rerun \`python3 .claude/hooks/loop-record.py --guarded-block\` after the push and paste it into docs/work/<slug>/pr-body.md."
    fi
    [[ "$body" == *"$block"* ]] \
        || deny "auto mode: the PR body must carry the hook's Guarded files touched block, byte for byte: run \`python3 .claude/hooks/loop-record.py --guarded-block\` and paste its output into docs/work/<slug>/pr-body.md unchanged."
}

# Every commit the pr-assets push would add is this pass's own add commit, as kit-pr-assets.py commit
# makes it: one parent (a parentless root only while the remote has no pr-assets), the message
# `chore(pr-assets): add <branch> <sha7>`, and only added paths under `<branch>/`. A drop commit the
# user declined, or another pass's commit, fails it: the push falls through to the asks.
assets_range_ok() {
    local tree="$1" branch="$2" remote="$3" range=refs/heads/pr-assets line msg sha7 status path
    local -a f
    [[ -z "$remote" ]] || range="$remote..refs/heads/pr-assets"
    local commits
    commits="$(git -C "$tree" rev-list --parents "$range" 2>/dev/null)" || return 1
    while IFS= read -r line; do
        [[ -n "$line" ]] || continue
        read -r -a f <<< "$line"
        if [[ "${#f[@]}" -eq 1 ]]; then
            [[ -z "$remote" ]] || return 1
        elif [[ "${#f[@]}" -ne 2 ]]; then
            return 1
        fi
        msg="$(git -C "$tree" show -s --format=%B "${f[0]}" 2>/dev/null)" || return 1
        [[ "$msg" == "chore(pr-assets): add $branch "* ]] || return 1
        sha7="${msg#"chore(pr-assets): add $branch "}"
        [[ "$sha7" =~ ^[0-9a-f]{7}$ ]] || return 1
        while IFS=$'\t' read -r status path; do
            [[ -n "$status" ]] || continue
            [[ "$status" == A && "$path" == "$branch/"* ]] || return 1
        done < <(git -C "$tree" diff-tree --root --no-commit-id -r --name-status "${f[0]}" 2>/dev/null)
    done <<< "$commits"
}

record_allow() {
    local LC_ALL=C text="$COMMAND" tree rec head fields version branch base repo barrier base_ok slug
    local b="" ba="" r="" rslug cap rc released cdir="" assets="" remote_sha
    # The pass's push, bare or as `git -C <abs dir>` (an agent whose cwd drifted into a subfolder), and
    # the pr-assets publish push (kit-pr-assets.py commit, then github.md's push): same forms either way.
    local push_form='^git (-C (/[A-Za-z0-9._/-]+) )?push -u origin ([A-Za-z0-9._/][A-Za-z0-9._/-]*)$'
    local assets_form='^git (-C (/[A-Za-z0-9._/-]+) )?push origin refs/heads/pr-assets$'
    local pr_form='^gh pr create --repo ([A-Za-z0-9._-]+/[A-Za-z0-9._-]+) --base ([A-Za-z0-9._/][A-Za-z0-9._/-]*) --head ([A-Za-z0-9._/][A-Za-z0-9._/-]*) --title "[^"$`\\]*" --body-file docs/work/([a-z0-9][a-z0-9.-]*)/pr-body\.md$'
    text="${text#"${text%%[! $'\t']*}"}"
    text="${text%"${text##*[! $'\t']}"}"
    [[ "$text" =~ [[:cntrl:]] ]] && return 0
    if [[ "$text" =~ $push_form ]]; then
        cdir="${BASH_REMATCH[2]}" b="${BASH_REMATCH[3]}"
    elif [[ "$text" =~ $assets_form ]]; then
        cdir="${BASH_REMATCH[2]}" assets=1
    elif [[ "$text" =~ $pr_form ]]; then
        r="${BASH_REMATCH[1]}" ba="${BASH_REMATCH[2]}" b="${BASH_REMATCH[3]}" slug="${BASH_REMATCH[4]}"
    else
        return 0
    fi
    tree="$(git -C "$BASE_DIR" rev-parse --show-toplevel 2>/dev/null)" || return 0
    # A `-C` names the session's own tree or nothing: another repository, or another worktree of this
    # one, falls through to the asks.
    if [[ -n "$cdir" ]]; then
        [[ "$(git -C "$cdir" rev-parse --show-toplevel 2>/dev/null)" == "$tree" ]] || return 0
    fi
    rec="$tree/.claude/.loop-record.json"
    [[ -f "$rec" && ! -L "$rec" ]] || return 0
    fields="$(jq -r 'select(.version == 1 and (.blocked // false) != true
            and ([.slug, .branch, .base, .base_sha, .repo] | all(type == "string"))
            and ([.barrier, .base_ok] | all(type == "boolean")))
        | [.version, .slug, .branch, .base, .base_sha, .repo, .barrier, .base_ok,
           (if (.released_at | type) == "string" then 1 else 0 end)] | @tsv' "$rec" 2>/dev/null)" || return 0
    IFS=$'\t' read -r version rslug branch base _ repo barrier base_ok released <<< "$fields"
    [[ "$version" == 1 && "$barrier" == true && -n "$branch" ]] || return 0
    head="$(git -C "$tree" symbolic-ref -q --short HEAD 2>/dev/null)" || return 0
    [[ "$head" == "$branch" ]] || return 0
    [[ -n "$assets" || "$b" == "$branch" ]] || return 0
    if [[ -n "$r" ]]; then
        [[ "$r" == "$repo" && "$ba" == "$base" && "$base_ok" == true && "$slug" == "$rslug" ]] || return 0
        [[ -f "$tree/docs/work/$slug/pr-body.md" && ! -L "$tree/docs/work/$slug/pr-body.md" ]] || return 0
        # A record the user released (`--release`) keeps its ledger in the PR (checked as in auto) but never
        # allows: the PR asks.
        if [[ "$released" == 1 ]]; then
            guarded_block_check "$tree" "$base" "$tree/docs/work/$slug/pr-body.md"
            return 0
        fi
        cwk_auto_mode "$tree" && guarded_block_check "$tree" "$base" "$tree/docs/work/$slug/pr-body.md"
        decide allow "the pass's own PR, from the loop record of the user's plan-gate go, with the server barrier on the default branch"
    fi
    [[ "$released" == 1 ]] && return 0
    [[ -n "$assets" ]] && b=pr-assets
    git -C "$tree" show-ref --verify --quiet "refs/heads/$b" || return 0
    ! git -C "$tree" show-ref --verify --quiet "refs/tags/$b" || return 0
    compgen -e | grep -qE '^(GIT_DIR|GIT_WORK_TREE|GIT_SSH|GIT_SSH_COMMAND|GIT_CONFIG.*)$' && return 0
    rc=0
    git -C "$tree" config --get-regexp \
        '^(remote\.origin\.(push|pushurl|mirror|receivepack|uploadpack)|url\..*\.pushinsteadof|push\.(followtags|pushoption|recursesubmodules)|core\.sshcommand)$' \
        >/dev/null 2>&1 || rc=$?
    [[ "$rc" -eq 1 ]] || return 0
    cap="$(command -v timeout || command -v gtimeout)" || return 0
    rc=0
    remote_sha="$(GIT_TERMINAL_PROMPT=0 "$cap" -k 1 3 git -C "$tree" ls-remote --exit-code origin "refs/heads/$b" \
        </dev/null 2>/dev/null)" || rc=$?
    if [[ -n "$assets" ]]; then
        # pr-assets: created, or fast-forwarded from the remote tip the local branch already contains,
        # and carrying only this pass's own add commits.
        if [[ "$rc" -eq 0 ]]; then
            remote_sha="${remote_sha%%[[:space:]]*}"
            [[ "$remote_sha" =~ ^[0-9a-f]{40,64}$ ]] || return 0
            git -C "$tree" merge-base --is-ancestor "$remote_sha" refs/heads/pr-assets 2>/dev/null || return 0
        elif [[ "$rc" -eq 2 ]]; then
            remote_sha=""
        else
            return 0
        fi
        assets_range_ok "$tree" "$branch" "$remote_sha" || return 0
        decide allow "the pass's PR screenshots on pr-assets (created or fast-forwarded), from the loop record of the user's plan-gate go, with the server barrier on the default branch"
    fi
    [[ "$rc" -eq 2 ]] || return 0
    decide allow "the pass's own first push of its branch, from the loop record of the user's plan-gate go, with the server barrier on the default branch"
}
record_allow

# A loop track forked into .claude/worktrees/ of a project that git-ignores .claude/ checks out with no
# kit at all: no hooks, no scripts, no rules (EcoCrew agent-ia-4.4). Refuse it here, naming the line and
# the supported kit-local fork (kit-track.py, which copies the kit; its own git calls never reach this hook).
worktree_kit_check() {
    local tree line dir
    # `git -C <dir> worktree add` is the same fork, judged on the tree <dir> names.
    [[ "$NORM" =~ (^|[[:space:]\;\&\|])git[[:space:]]+(-C[[:space:]]+([^[:space:]\;\&\|]+)[[:space:]]+)?worktree[[:space:]]+add[[:space:]]([^\;\&\|]*[[:space:]])?([^[:space:]]*/)?\.claude/worktrees/ ]] || return 0
    dir="${BASH_REMATCH[3]:-$BASE_DIR}"
    [[ "$dir" == /* ]] || dir="$BASE_DIR/$dir"
    # Only the track fork (a branch created with -b/-B) needs the kit; a plain checkout of a base does not.
    [[ "$NORM" =~ (^|[[:space:]\;\&\|])git[[:space:]]+(-C[[:space:]]+[^[:space:]\;\&\|]+[[:space:]]+)?worktree[[:space:]]+add[[:space:]]([^\;\&\|]*[[:space:]])?-[bB]([[:space:]]|$) ]] || return 0
    local git=(git -c core.fsmonitor=false) common own
    # Another repository's config must not run before the foreign-repo ask: only the project's own
    # repository (or a worktree of it, which shares its common dir) is read here.
    common="$("${git[@]}" -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || return 0
    own="$("${git[@]}" -C "$BASE_DIR" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || return 0
    [[ "$common" == "$own" ]] || return 0
    tree="$("${git[@]}" -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || return 0
    "${git[@]}" -C "$tree" check-ignore -q .claude/hooks/probe 2>/dev/null || return 0
    # A tracked kit is carried by the worktree whatever ignore rule also matches the probe.
    [[ -z "$("${git[@]}" -C "$tree" ls-tree -r --name-only HEAD -- .claude/hooks 2>/dev/null)" ]] || return 0
    line="$("${git[@]}" -C "$tree" check-ignore -v .claude/hooks/probe 2>/dev/null | cut -f1)"
    deny "BLOCKED: this project's .gitignore ignores .claude/ (${line:-a .gitignore rule}), so a bare worktree under .claude/worktrees/ would hold no kit: no hooks, no scripts, no rules. Kit-local fork: run python3 .claude/scripts/kit-track.py fork <slug> alone from the project root (it creates the worktree and copies the kit); or version .claude/ (keep only .claude/worktrees/ and the session files ignored), commit, then fork. (.claude/guides/10-worktrees.md, \"Kit-local projects\")"
}
worktree_kit_check

if echo "$BLANK" | grep -qE '\bgh\s+((((-R|--repo)\s+[^ ]+)|(-R[^ ]+)|(--repo=[^ ]+))\s+)*pr\s+((((-R|--repo)\s+[^ ]+)|(-R[^ ]+)|(--repo=[^ ]+))\s+)*(create|merge|edit|close|reopen|ready|review)\b'; then
    ask "This acts on a pull request. Show the title, body and target branch first, then let the user decide."
fi

# gh issue|release|repo|api asks, judged per segment (continuations joined, then split on newline and
# ; & | ( ) backtick, as gh_scan): a segment whose every such call is `repo view`, `issue view|list` or
# `release view|list`, with no --web, falls through; `gh api` always asks (docs/specs/auto-mode-trial-fixes.md).
gh_segments_write() {
    local text="${1//[;&|()\`]/$'\n'}" seg call verb
    local rf='((((-R|--repo)\s+[^ ]+)|(-R[^ ]+)|(--repo=[^ ]+))\s+)*'
    while IFS= read -r seg; do
        echo "$seg" | grep -qE "\\bgh\\s+${rf}(issue|release|repo|api)\\b" || continue
        [[ "$seg" == *--web* ]] && return 0
        echo "$seg" | grep -qE '(^|\s)-[A-Za-z]*w[A-Za-z]*(\s|$)' && return 0
        while IFS= read -r call; do
            verb="$(echo "$call" | sed -E "s/^.*\\bgh\\s+${rf}//")"
            case "$verb" in
                "repo view" | "issue view" | "issue list" | "release view" | "release list") ;;
                *) return 0 ;;
            esac
        done < <(echo "$seg" | grep -oE "\\bgh\\s+${rf}(issue|release|repo|api)\\b(\\s+[^ ]+)?")
    done <<< "$text"
    return 1
}
# Judged twice, any write anywhere asks: on the inner texts (substitutions split open) and on a copy
# whose $(...) and backtick spans are one placeholder word, so a cut -R value cannot hide the verb.
gh_write_ask() {
    local text="${BLANK//\\$'\n'/}" flat prev
    # Fail closed: a -R/--repo value holding an unresolved substitution ($( ` <( $((, newline included)
    # cannot be flattened, so any issue|release|repo|api after it asks.
    printf '%s' "$text" | LC_ALL=C grep -zqE '\bgh\s+(-R|--repo)(\s+|=)?["'"'"']?[^[:space:]]*(\$\(|`|<\().*\b(issue|release|repo|api)\b' && return 0
    gh_segments_write "$text" && return 0
    flat="$text"
    while :; do
        prev="$flat"
        flat="$(sed -E 's/\$\([^()]*\)/X/g; s/`[^`]*`/X/g' <<< "$flat")"
        [[ "$flat" == "$prev" ]] && break
    done
    gh_segments_write "$flat"
}
if gh_write_ask; then
    ask "This writes to GitHub. Show exactly what will be sent, then let the user decide."
fi

if echo "$BLANK" | LC_ALL=C grep -qE '\bgh\b[^|;&]*\bcomment\b'; then
    ask "This posts a public comment. Show its full text first, then let the user decide."
fi

if echo "$BLANK" | LC_ALL=C grep -qE '\bgit\s+push\b[^|;&]*(-f\b|--force\b)'; then
    ask "$FORCE_REASON"
fi

if echo "$BLANK" | grep -qE '\bgit\s+push\b'; then
    ask "$PUSH_REASON"
fi

if echo "$BLANK" | grep -qE '\bgit\s+(merge|rebase)($|[^-[:alnum:]_])' && on_protected_branch; then
    ask "$(merge_reason "$BRANCH")"
fi

while IFS=$'\t' read -r SUB DIR ALIAS_CFG FORCE FLAGS ADDV DESTR; do
    [[ "$ADDV" == unsafe:* ]] && ask "This git add targets '${ADDV#unsafe:}', not a repository the hook can read safely (its git dir is not a .git directory or a linked worktree's), so the hook did not dry-run it and did not check what this stages, so it may include secrets. Show the exact call, then let the user decide."
    [[ "$SUB" == "?fb-flags" ]] && ask "The hook could not read this git call (a wrapper or a parse failure), and it carries $FLAGS. Show the exact call, then let the user decide."
    if [[ "$SUB" == "?fb-cap" ]]; then
        CAP_ITEMS="${FLAGS#*:}"
        ask "The hook could not read this whole call (more than 50 git calls); this git ${FLAGS%%:*} carries ${CAP_ITEMS:-nothing the hook could check}. Show the exact call, then let the user decide."
    fi
    if [[ "$SUB" == "?fb-push" ]]; then
        [[ "$FORCE" == 1 ]] && ask "$FORCE_REASON"
        ask "$PUSH_REASON"
    fi
    if [[ "$SUB" == "?fb-merge" ]]; then
        [[ "$DESTR" == cd ]] && ask "'git $FLAGS' follows a cd earlier in the same call: the hook cannot tell which repository it lands in, and another repository's own config can run programs (core.fsmonitor, filters, hooks). Run it alone, with -C <dir> if needed."
        if ! git -C "$DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
            ask "'git $FLAGS' targets '$DIR', which is not a git work tree the hook can read. Check the path and the branch, then let the user decide."
        fi
        dir_protected "$DIR" && ask "$(merge_reason "$SEG_BRANCH")"
        continue
    fi
    [[ -z "$SUB" || "$SUB" == UNPARSABLE || "$SUB" == "?unread" || "$SUB" == "?fb-add" ]] && continue
    [[ "$SUB" == "?hidden" ]] && ask "The git subcommand is built from an expansion, so it is hidden. Show the expanded command, then let the user decide."
    [[ "$ALIAS_CFG" == 1 ]] && ask "This git call defines an alias or config include outside the repo config, so the subcommand it runs is hidden. Show the expanded command, then let the user decide."
    if [[ "$SUB" == push || "$SUB" == send-pack ]]; then
        [[ "$FORCE" == 1 ]] && ask "$FORCE_REASON"
        ask "$PUSH_REASON"
    fi
    effective_sub "$SUB" "$DIR"
    if ! is_builtin "$SUB"; then
        [[ -d "$DIR" ]] || ask "'git $SUB' may be an alias, and '$DIR' does not exist to read it from. Show what it runs, then let the user decide."
        if [[ "$ALIAS" == '!'* ]] || echo "$ALIAS" | grep -qE '\b(push|send-pack|merge|rebase)\b'; then
            ask "'git $SUB' is an alias for '$ALIAS'. Show what it runs, then let the user decide."
        fi
        if [[ -n "$ALIAS" ]] && ! is_builtin "$EFF_SUB"; then
            ask "'git $SUB' is an alias for '$ALIAS', which is not a plain builtin command (an alias chain). Show what it runs, then let the user decide."
        fi
    fi
    if [[ -n "$ALIAS" && "$ALIAS" == *[[:space:]]* ]] && [[ "$EFF_SUB" =~ ^(commit|switch|checkout)$ ]]; then
        ask "'git $SUB' is an alias for '$ALIAS', which carries its own flags. Show what it runs, then let the user decide."
    fi
    [[ "$DESTR" == ask:* ]] && ask "${DESTR#ask:}"
    COMMIT_FLAGS=$(row_flags c "$FLAGS")
    SWITCH_FLAGS=$(row_flags s "$FLAGS")
    if [[ "$EFF_SUB" == commit && -n "$COMMIT_FLAGS" ]]; then
        ask "This commit uses $COMMIT_FLAGS (it rewrites history, skips the hooks, or commits beyond what is staged). Say why, then let the user decide."
    fi
    if [[ "$EFF_SUB" =~ ^(switch|checkout)$ && -n "$SWITCH_FLAGS" ]]; then
        ask "This git $EFF_SUB uses $SWITCH_FLAGS: it discards local changes or resets an existing branch. Say why, then let the user decide."
    fi
    if ! git -C "$DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        case "$SUB" in
            merge|rebase|commit|reset|switch|checkout)
                ask "'git $SUB' targets '$DIR', which is not a git work tree the hook can read. Check the path and the branch, then let the user decide." ;;
        esac
        continue
    fi
    if [[ "$SUB" == merge || "$SUB" == rebase ]] && dir_protected "$DIR"; then
        ask "$(merge_reason "$SEG_BRANCH")"
    fi
done <<< "$PARSED"

if [[ "$PARSE_FAILED" -eq 1 ]]; then
    if echo "$BLANK" | LC_ALL=C grep -qE '\b(push|send-pack|merge|rebase)\b|alias\.' \
       || { echo "$BLANK" | LC_ALL=C grep -qE '\bcommit\b' \
            && echo "$BLANK" | LC_ALL=C grep -qE '(^|[[:space:]])(-C|--git-dir|--work-tree)|GIT_DIR|GIT_WORK_TREE'; }; then
        ask "The hook could not read which git command runs here. Show the exact git calls, then let the user decide."
    fi
    if echo "$BLANK" | LC_ALL=C grep -qE '(^|[^A-Za-z0-9_-])fetch($|[^A-Za-z0-9_-])'; then
        ask "The hook could not parse this git fetch (an unclosed quote or an escape it cannot read), so it cannot see which refs it writes. Show the exact call, then let the user decide."
    fi
fi

grammar_word() {
    [[ "$1" =~ git($|[^A-Za-z0-9_]) ]] && [[ "$1" =~ (^|[^A-Za-z0-9_])(add|stage|commit|switch)($|[^A-Za-z0-9_]) ]]
}

grammar_words() {
    grammar_word "$BLANK" || grammar_word "$BLANK_NORM"
}

# True when $BLANK holds a character bash may still act on. A newline or `<<` (heredocs, multi-line)
# keeps the raw test. Outside quotes a `\`, a backtick, a `$` (a `$'` too) or a `#` at word start is
# live (a comment's apostrophe must never open a quote); inside double quotes a `\`, a backtick or a
# `$`; inside single quotes a `\`, and a `$` or backtick when that same quoted text holds `git` in
# any case (a wrapper may re-parse it); a line ending inside a quote is live.
blank_has_live_special() {
    local s="$BLANK"
    if [[ "$s" == *$'\n'* || "$s" == *'<<'* ]]; then
        [[ "$s" == *[\$\`\\]* ]]
        return
    fi
    printf '%s' "$s" | LC_ALL=C awk '
    BEGIN { q = ""; prev = ""; live = 0; span = ""; sp = 0 }
    {
        n = length($0)
        for (i = 1; i <= n && !live; i++) {
            c = substr($0, i, 1)
            if (q == "\047") {
                if (c == "\\") live = 1
                else if (c == "\047") {
                    if (sp && tolower(span) ~ /git/) live = 1
                    q = ""
                } else {
                    span = span c
                    if (c == "`" || c == "$") sp = 1
                }
            } else if (q == "\"") {
                if (c == "\\" || c == "`" || c == "$") live = 1
                else if (c == "\"") q = ""
            } else {
                if (c == "\\" || c == "`" || c == "$") live = 1
                else if (c == "#" && (prev == "" || prev == " " || prev == "\t" || prev == ";" || prev == "&" || prev == "|" || prev == "(" || prev == ")")) live = 1
                else if (c == "\047" || c == "\"") { q = c; span = ""; sp = 0 }
            }
            prev = c
        }
    }
    END { exit (live || q != "") ? 0 : 1 }'
}

# True when the parsed rows may not list every git call: the word test decides then.
grammar_uncertain() {
    [[ "$PARSE_TRUSTED" -ne 1 || "$PARSE_FAILED" -eq 1 || "$GIT_LOOSE" -eq 1 ]] && return 0
    blank_has_live_special && return 0
    [[ "$COMMAND" == *$'\r'* ]] && return 0
    printf '%s\n' "$PARSED" | awk -F'\t' '$1 ~ /^\?/ { found = 1 } END { exit !found }'
}

# True when every `git` word is data handed to an inert program: each segment's program is on the
# closed INERT allow-list (`#all-inert`), a loose token came only from a reader's argument, no `?` or
# UNPARSABLE row, and the raw text holds no CR, newline, `<<`, `\`, backtick, `$(`, `$[`, `${`, `$'`,
# `$"`, `<(`, `>(`, `((`, word-start `#` or unclosed quote outside single quotes. Each `git` sits in a
# quoted word of its own with no `$`, backtick or `\` in it, never bare; anything unread returns false.
grammar_git_inert() {
    [[ "$PARSE_TRUSTED" -eq 1 && "$PARSE_FAILED" -ne 1 && "$GIT_ALL_INERT" -eq 1 ]] || return 1
    [[ "$GIT_LOOSE" -eq 0 || "$GIT_LOOSE_READER" -eq 1 ]] || return 1
    [[ "$COMMAND" != *[$'\r\n']* && "$COMMAND" != *'<<'* ]] || return 1
    printf '%s\n' "$PARSED" | awk -F'\t' '$1 ~ /^\?/ || $1 == "UNPARSABLE" { f = 1 } END { exit f }' || return 1
    printf '%s' "$COMMAND" | LC_ALL=C awk '
    function sep(ch) { return ch == "" || ch == " " || ch == "\t" || ch == ";" || ch == "&" || ch == "|" || ch == "(" || ch == ")" || ch == "<" || ch == ">" }
    BEGIN { q = ""; prev = ""; bad = 0; span = ""; bare = ""; closed = 0 }
    {
        n = length($0)
        for (i = 1; i <= n && !bad; i++) {
            c = substr($0, i, 1); nx = substr($0, i + 1, 1)
            if (q != "") {
                if (c == q) {
                    if (tolower(span) ~ /git/ && span ~ /[$`\\]/) bad = 1
                    q = ""; closed = 1; bare = bare " "
                } else {
                    if (q == "\"" && (c == "\\" || c == "`" || (c == "$" && (nx == "(" || nx == "[")))) bad = 1
                    span = span c
                }
            } else {
                if (closed && !sep(c)) bad = 1
                closed = 0
                if (c == "\\" || c == "`") bad = 1
                else if (c == "$" && (nx == "(" || nx == "[" || nx == "{" || nx == "\047" || nx == "\"")) bad = 1
                else if ((c == "<" || c == ">") && nx == "(") bad = 1
                else if (c == "(" && nx == "(") bad = 1
                else if (c == "#" && sep(prev)) bad = 1
                else if (c == "\047" || c == "\"") {
                    if (!sep(prev)) bad = 1
                    q = c; span = ""
                } else bare = bare c
            }
            prev = c
        }
    }
    END {
        if (bad || q != "") exit 1
        if (tolower(bare) ~ /git([^a-z0-9_]|$)/) exit 1
        exit 0
    }'
}

# The grammar ask fires on a parsed git call whose effective subcommand is add,
# stage, commit or switch, and on the word test whenever the parsed calls are
# uncertain (a call that is not read-only counts as uncertain) and not inert.
grammar_triggered() {
    local sub dir rest
    while IFS=$'\t' read -r sub dir rest; do
        [[ -z "$sub" || "$sub" == '?'* || "$sub" == UNPARSABLE ]] && continue
        effective_sub "$sub" "$dir"
        case "$EFF_SUB" in
            add|stage|commit|switch) return 0 ;;
        esac
    done <<< "$PARSED"
    grammar_uncertain && ! grammar_git_inert && grammar_words
}

grammar_value_ok() {
    [[ "$1" != -* && "$1" != . && "/$1/" != */../* ]]
}

grammar_add_ok() {
    local dir="$1" tree="$BASE_DIR" path full
    local -a paths
    if [[ -n "$dir" ]]; then
        grammar_value_ok "$dir" || return 1
        if [[ "$dir" == /* ]]; then tree="$dir"; else tree="$BASE_DIR/$dir"; fi
    fi
    local quoted literal
    read -r -a paths <<< "$2"
    for path in "${paths[@]}"; do
        quoted=0 literal=0
        if [[ ${#path} -ge 2 && ( "$path" == \'*\' || "$path" == \"*\" ) ]]; then
            path="${path:1:${#path}-2}"
            quoted=1
        fi
        if [[ "$quoted" -eq 1 && "$path" == ':(literal)'* ]]; then
            path="${path#':(literal)'}"
            literal=1
        fi
        [[ -n "$path" ]] || return 1
        grammar_value_ok "$path" || return 1
        if [[ "$path" == /* ]]; then full="$path"; else full="$tree/$path"; fi
        [[ -d "$full" ]] && return 1
        if [[ "$literal" -eq 0 && ( "$path" == *'['* || "$path" == *']'* ) ]]; then
            [[ -f "$full" ]] || return 1
        fi
    done
    return 0
}

grammar_strict() {
    local text="$1"
    local safe='[A-Za-z0-9._/@+-]+' word='[A-Za-z0-9._/@+:-]+' branch='[A-Za-z0-9._/-]+'
    local double='"[^"$`\\]+"' single="'[^'\$\`\\\\]+'"
    local qchars='[][A-Za-z0-9._/@+-]+'
    local qpath="'(:\\(literal\\))?${qchars}'|\"(:\\(literal\\))?${qchars}\""
    local add_form="^git( -C ($safe))? (add|stage)( --)?(( ($safe|$qpath))+)\$"
    local commit_form="^git( -C ($safe))? commit -m ($double|$single|$word)\$"
    local switch_form="^git switch -c ($branch)\$"
    local switch_start_form="^git switch -c ($branch) ($branch)\$"
    text="${text#"${text%%[! $'\t']*}"}"
    text="${text%"${text##*[! $'\t']}"}"
    [[ "$text" =~ [[:cntrl:]] ]] && return 1
    if [[ "$text" =~ $add_form ]]; then
        grammar_add_ok "${BASH_REMATCH[2]}" "${BASH_REMATCH[5]}"
    elif [[ "$text" =~ $commit_form ]]; then
        # Group 3 is the message; group 2 the -C tree, checked like `git -C <tree> add`'s.
        [[ "${BASH_REMATCH[3]}" != -* ]] || return 1
        [[ -z "${BASH_REMATCH[2]}" ]] || grammar_value_ok "${BASH_REMATCH[2]}"
    elif [[ "$text" =~ $switch_form ]]; then
        [[ "${BASH_REMATCH[1]}" != -* ]]
    elif [[ "$text" =~ $switch_start_form ]]; then
        # Group 2 is the start point: a local branch that is not also a tag, never a sha or a remote ref.
        [[ "${BASH_REMATCH[1]}" != -* && "${BASH_REMATCH[2]}" != -* ]] || return 1
        git -C "$BASE_DIR" show-ref --verify --quiet "refs/heads/${BASH_REMATCH[2]}" 2>/dev/null || return 1
        ! git -C "$BASE_DIR" show-ref --verify --quiet "refs/tags/${BASH_REMATCH[2]}" 2>/dev/null
    else
        return 1
    fi
}

# True when the call creates a worktree or adds a remote: a parsed row whose raw
# subcommand (never an alias) is worktree or remote, `worktree add` / `remote add`
# on BLANK_NORM, and no add, stage, commit or switch call whose ask must name it.
grammar_layout_add() {
    local sub dir rest raw=0
    while IFS=$'\t' read -r sub dir rest; do
        [[ -z "$sub" || "$sub" == '?'* || "$sub" == UNPARSABLE ]] && continue
        [[ "$sub" == worktree || "$sub" == remote ]] && raw=1
        effective_sub "$sub" "$dir"
        case "$EFF_SUB" in
            add|stage|commit|switch) return 1 ;;
        esac
    done <<< "$PARSED"
    [[ "$raw" -eq 1 ]] || return 1
    [[ "$BLANK_NORM" =~ (^|[^A-Za-z0-9_-])(worktree|remote)[[:space:]]+add($|[^A-Za-z0-9_-]) ]]
}

grammar_decide() {
    # Under a UTF-8 locale, [A-Za-z0-9] in a bash regex also matches non-ASCII letters.
    local LC_ALL=C
    grammar_triggered || return 0
    if grammar_strict "$COMMAND"; then
        # `git -C <tree> commit -m "<one line>"` has no settings allow (no inner `*` in
        # an allow): every deny above has run, so the strict form is allowed here.
        # Only a tree that is the project or one of its worktrees; any other repo gets no decision.
        if [[ "$COMMAND" =~ ^[[:space:]]*git\ -C\ ([^[:space:]]+)\ commit\ -m\  ]]; then
            local c_tree="${BASH_REMATCH[1]}" c_real p_real w_line w_real
            c_tree="${c_tree#[\"\']}"
            c_tree="${c_tree%[\"\']}"
            [[ "$c_tree" == /* ]] || c_tree="$BASE_DIR/$c_tree"
            c_real="$(cd "$c_tree" 2>/dev/null && pwd -P)" || c_real=""
            p_real=""
            if [[ -n "${CLAUDE_PROJECT_DIR:-}" ]]; then
                p_real="$(cd "$CLAUDE_PROJECT_DIR" 2>/dev/null && pwd -P)" || p_real=""
            fi
            if [[ -n "$c_real" && -n "$p_real" ]]; then
                if [[ "$c_real" == "$p_real" ]]; then
                    decide allow "a one-line commit in another tree of the project (here the project tree itself), the strict form the git hook polices"
                fi
                while IFS= read -r w_line; do
                    [[ "$w_line" == "worktree "* ]] || continue
                    w_real="$(cd "${w_line#worktree }" 2>/dev/null && pwd -P)" || continue
                    if [[ "$c_real" == "$w_real" ]]; then
                        decide allow "a one-line commit in another tree of the project (a worktree), the strict form the git hook polices"
                    fi
                done < <(git -C "$p_real" worktree list --porcelain 2>/dev/null)
            fi
        fi
        return 0
    fi
    grammar_layout_add && ask "$WORKTREE_REMOTE_REASON"
    ask "This is not a plain git call: only \`git add <paths>\`, \`git commit -m \"<one line>\"\`, \`git switch -c <branch>\` and \`git switch -c <branch> <local branch>\` run without a prompt, each alone in its call. Show the exact call, then let the user decide."
}

grammar_decide

exit 0
