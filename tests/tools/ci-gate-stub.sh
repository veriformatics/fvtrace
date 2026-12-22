#!/usr/bin/env bash
# `gh`, `git` + `sleep` as tools/ci-gate.sh calls them, by the name this file is linked as (probe
# ci_gate), so its whole path runs without GitHub or a push: gate run 101 is listed at once,
# release run 102 from the second read on, as a second workflow registers later; both complete, 101
# green, 102 as CI_STUB_RELEASE says (success | failure). State = a read count in $CI_STUB_STATE.
set -uo pipefail

case "$(basename -- "$0") $*" in
"sleep "* | "gh run watch "*) ;;
"git push "* | "git status --porcelain") ;;
"git "*) exec "$CI_STUB_GIT" "$@" ;;
"gh run list "*)
    n="$(cat -- "$CI_STUB_STATE" 2>/dev/null || echo 0)"
    echo $((n + 1)) >"$CI_STUB_STATE"
    runs='[{"databaseId": 101, "workflowName": "gate"}]'
    # A `-w gate` read lists that workflow alone.
    if [[ $n -ge 1 && " $* " != *" -w gate "* ]]; then
        runs='[{"databaseId": 102, "workflowName": "release"}, {"databaseId": 101, "workflowName": "gate"}]'
    fi
    jq -r "${*: -1}" <<<"$runs"
    ;;
"gh run view "*" --json status "*) echo completed ;;
"gh run view 101 "* | "gh run view 102 "*)
    name="gate (lean)" conclusion=success
    [[ "$3" == 101 ]] || name="installed (linux-x86_64)" conclusion="$CI_STUB_RELEASE"
    jq -n --arg name "$name" --arg c "$conclusion" '{createdAt: "2026-11-04T17:56:18Z", conclusion: $c,
        jobs: [{name: $name, conclusion: $c, steps: [{name: "x"}],
            startedAt: "2026-11-04T17:56:21Z", completedAt: "2026-11-04T17:57:21Z"}]}'
    ;;
*)
    printf 'ci-gate-stub: unexpected call: %s %s\n' "$(basename -- "$0")" "$*" >&2
    exit 9
    ;;
esac
