#!/usr/bin/env bash
# The state of CI on the main branch, read from GitHub: per workflow, its newest completed run by
# push + its newest by schedule. rc 1 naming each one that did not end in success + the command
# that reads it, rc 2 when the runs cannot be read or none is listed. Nothing else reports a red
# run (.claude/rules/ops.md CI gate), and a session's token reads the runs, so this stays outside
# the gate: a red scheduled run must not turn every later commit's gate red.
# bash tools/ci-state.sh [OWNER/REPO [BRANCH]]
set -uo pipefail

repo="${1:-}" branch="${2:-main}"
if [[ -z "$repo" ]]; then
    repo="$(gh repo view --json nameWithOwner -q .nameWithOwner)" || {
        echo "ci-state: cannot name the repository (gh repo view failed)" >&2
        exit 2
    }
fi

red=0 seen=0
for event in push schedule; do
    # Completed runs alone: a run in progress (a rerun included) leaves its workflow's last
    # completed one as the state. 100 = GitHub's page; the daily + weekly crons fill a few rows.
    runs="$(gh run list -R "$repo" --branch "$branch" --event "$event" --status completed \
        --limit 100 --json databaseId,workflowName,conclusion,createdAt)" || {
        echo "ci-state: cannot read the $event runs of $repo" >&2
        exit 2
    }
    rows="$(jq -r 'group_by(.workflowName) | map(max_by(.createdAt)) | .[] |
        [.workflowName, (.conclusion | if . == null or . == "" then "none" else . end),
         .createdAt[0:10], (.databaseId | tostring)] | @tsv' <<<"$runs")" || {
        echo "ci-state: cannot parse the $event runs of $repo" >&2
        exit 2
    }
    while IFS=$'\t' read -r name conclusion day id; do
        [[ -n "$name" ]] || continue
        seen=1
        if [[ "$conclusion" == success ]]; then
            printf 'green  %s %s %s %s\n' "$name" "$event" "$day" "$id"
        else
            printf 'RED    %s %s %s %s (%s). To read it: gh run view %s -R %s --log-failed\n' \
                "$name" "$event" "$day" "$id" "$conclusion" "$id" "$repo"
            red=1
        fi
    done <<<"$rows"
done
[[ $seen -eq 1 ]] || {
    echo "ci-state: no completed run of $repo on $branch" >&2
    exit 2
}
exit "$red"
