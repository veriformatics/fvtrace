#!/usr/bin/env bash
# The repository settings that SECURITY.md's private report route + the secret and dependency
# alerts rest on, read from GitHub: rc 1 naming each one that is off, rc 2 when they cannot be read
# (no gh, or a token that may not administer the repository: GitHub shows these settings to
# administrators alone, which keeps this check outside the gate; .claude/rules/ci.md names when it
# runs). bash tools/repo-settings.sh [OWNER/REPO]
set -uo pipefail

repo="${1:-}"
if [[ -z "$repo" ]]; then
    repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)" || {
        echo "repo-settings: cannot name the repository (gh repo view failed)" >&2
        exit 2
    }
fi
info="$(gh api "repos/$repo")" || {
    echo "repo-settings: cannot read repos/$repo" >&2
    exit 2
}
[[ "$(jq -r '.permissions.admin' <<<"$info")" == true ]] || {
    echo "repo-settings: this token may not administer $repo, so GitHub hides the settings" >&2
    exit 2
}

off=0
# setting NAME STATE FIX: STATE = enabled, or what was read instead.
setting() {
    if [[ "$2" == enabled ]]; then
        printf 'on   %s\n' "$1"
    else
        printf 'OFF  %s (read: %s). To turn it on: %s\n' "$1" "${2:-nothing}" "$3"
        off=1
    fi
}

reporting="$(gh api "repos/$repo/private-vulnerability-reporting" |
    jq -r 'if .enabled == true then "enabled" else "disabled" end')" || reporting=unreadable
setting "private vulnerability reporting" "$reporting" \
    "gh api -X PUT repos/$repo/private-vulnerability-reporting"
for key in secret_scanning secret_scanning_push_protection; do
    setting "${key//_/ }" "$(jq -r ".security_and_analysis.$key.status // empty" <<<"$info")" \
        "gh api -X PATCH repos/$repo --input - <<<'{\"security_and_analysis\":{\"$key\":{\"status\":\"enabled\"}}}'"
done
# GitHub answers 204 when the alerts are on, 404 when they are off: gh fails on the 404.
if gh api --silent "repos/$repo/vulnerability-alerts" 2>/dev/null; then
    alerts=enabled
else
    alerts=disabled
fi
setting "Dependabot alerts" "$alerts" "gh api -X PUT repos/$repo/vulnerability-alerts"
exit "$off"
