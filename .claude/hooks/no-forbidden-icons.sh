#!/usr/bin/env bash
# cwk-guard-api: 1
#
# Hook: no-forbidden-icons
# Event: PreToolUse (Write|Edit)
# Purpose: Block forbidden icons/emojis (stars, rockets, lightning).
#          See `forbidden_icons` in .claude/project.json
#

set -e
source "$(dirname "${BASH_SOURCE[0]}")/hook-lib.sh"
cwk_require_jq
if ! declare -F cwk_config cwk_cfg_reason >/dev/null 2>&1; then
    echo "BLOCKED: hook-lib.sh is older than this hook (no cwk_config/cwk_cfg_reason), so this guard refuses rather than passes. The user re-copies the kit's .claude/hooks/ files from a terminal." >&2
    exit 2
fi
# shellcheck disable=SC2034  # read by hook-lib.sh's exit trap
CWK_DEGRADED_ASK=1

# Read JSON from stdin
INPUT=$(cat)

# Extract file path and content
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty')
CONTENT=$(echo "$INPUT" | jq -r '.tool_input.content // .tool_input.new_string // empty')

# Skip if nothing to inspect
if [[ -z "$FILE_PATH" ]] || [[ -z "$CONTENT" ]]; then
    exit 0
fi

# jq, never a heredoc. The two other hooks that still emit their JSON by hand
# (`no-any-type.sh`, `auto-approve-config.sh`) use `<< 'EOF'` — QUOTED, so their
# constant reason cannot interpolate anything and is safe by construction. This
# one was the odd `<< EOF`, unquoted, expanding `$reason` straight into a JSON
# string: the day a reason carries a `"`, the envelope stops parsing, and the
# harness DROPS unparseable output. A dropped deny is not a loud failure, it is
# a forbidden icon written with no message at all.
deny() {
    local reason
    cwk_cfg_reason "${1//\\n/$'\n'}"
    reason="$CWK_CFG_OUT"
    cwk_log_health_deny "$reason"
    jq -n --arg r "$reason" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: $r
      }
    }'
    exit 0
}

# 1) Emoji check — applies to every file type.
#    Fixed UTF-8 byte strings rather than `grep -P`: PCRE is a GNU extension and
#    BSD/macOS grep simply fails the test, which silently retires the ban.
#    The code points, written as bytes so this file itself stays clean:
#      U+2B50 star · U+2728 sparkles · U+1F31F glowing star · U+1F4AB dizzy
#      U+1F320 shooting star · U+1F680 rocket · U+26A1 high voltage
#      U+1F329 cloud with lightning
if echo "$CONTENT" | LC_ALL=C grep -qF \
    -e $'\xe2\xad\x90' -e $'\xe2\x9c\xa8' -e $'\xf0\x9f\x8c\x9f' -e $'\xf0\x9f\x92\xab' \
    -e $'\xf0\x9f\x8c\xa0' -e $'\xf0\x9f\x9a\x80' -e $'\xe2\x9a\xa1' -e $'\xf0\x9f\x8c\xa9'; then
    deny "Forbidden icon/emoji detected (star, rocket or lightning).\n\nUse words for emphasis, not decorative emoji."
fi

# 2) Icon-component check — only in JS/TS source files. The component names come from
#    `.claude/project.json` (`forbidden_icons`), read only for such a file.
if [[ "$FILE_PATH" =~ \.(ts|tsx|js|jsx)$ ]]; then
    cwk_config || true
    ICONS="${CWK_CFG_ICONS_ERE:-$CWK_NEVER_RE}"
    # JSX usage: <Star ... />, <Zap>, </Rocket>
    if echo "$CONTENT" | grep -qE "</?(${ICONS})\\b"; then
        deny "Forbidden icon component used in JSX (star/rocket/lightning). See forbidden_icons in .claude/project.json.\n\nPick a neutral, descriptive icon from the lib already in use."
    fi
    # Named import of a forbidden icon (line mentioning lucide / heroicons)
    if echo "$CONTENT" | grep -E '(lucide-react|heroicons)' | grep -qE "\\b(${ICONS})\\b"; then
        deny "Forbidden icon imported (star/rocket/lightning). See forbidden_icons in .claude/project.json.\n\nPick a neutral, descriptive icon from the lib already in use."
    fi
fi

exit 0
