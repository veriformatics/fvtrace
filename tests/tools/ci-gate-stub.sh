#!/usr/bin/env bash
# `gh`, `git` + `sleep` as tools/ci-gate.sh calls them, by the name this file is linked as (probe
# ci_gate), so its whole path runs without GitHub or a push: gate run 101 is listed at once,
# release run 102 from the second read on, as a second workflow registers later; both complete, 101
# green, 102 as CI_STUB_RELEASE says (success | failure) after CI_STUB_RUNNERLESS attempts (default
# 0) without a runner. CI_STUB_LATE = the read that first lists 102 (default 1; reads count from 0),
# CI_STUB_SKIP = a job of 101 that ends skipped. A rerun is refused while the ledger holds a red
# that no class rules. After a rerun the first status read still shows the attempt before it, + the
# jobs stay that attempt's until the second. State = a read count in $CI_STUB_STATE, 102's attempt in
# $CI_STUB_STATE.attempt, a rerun's in .next, .shown once the old one was read.
set -uo pipefail

attempt="$(cat -- "$CI_STUB_STATE.attempt" 2>/dev/null || echo 1)"
idle=$((attempt <= ${CI_STUB_RUNNERLESS:-0}))

case "$(basename -- "$0") $*" in
"sleep "* | "gh run watch "*) ;;
"git push "* | "git status --porcelain") ;;
"git "*) exec "$CI_STUB_GIT" "$@" ;;
"gh run list "*)
    n="$(cat -- "$CI_STUB_STATE" 2>/dev/null || echo 0)"
    echo $((n + 1)) >"$CI_STUB_STATE"
    runs='[{"databaseId": 101, "workflowName": "gate"}]'
    # A `-w gate` read lists that workflow alone.
    if [[ $n -ge ${CI_STUB_LATE:-1} && " $* " != *" -w gate "* ]]; then
        runs='[{"databaseId": 102, "workflowName": "release"}, {"databaseId": 101, "workflowName": "gate"}]'
    fi
    jq -r "${*: -1}" <<<"$runs"
    ;;
"gh run rerun 102 --failed")
    ((idle)) || {
        printf 'ci-gate-stub: a rerun hides a real red\n' >&2
        exit 9
    }
    [[ "$(grep -c 'class:flake$' "$GATE_LEDGER")" -eq "$attempt" ]] || {
        printf 'ci-gate-stub: a rerun before its red is classified\n' >&2
        exit 9
    }
    echo $((attempt + 1)) >"$CI_STUB_STATE.next"
    ;;
"gh run view 101 --json status"*) jq -nr '{status: "completed", attempt: 1} | '"${*: -1}" ;;
"gh run view 102 --json status"*)
    if [[ -e "$CI_STUB_STATE.shown" ]]; then
        attempt="$(cat -- "$CI_STUB_STATE.next")"
        mv -- "$CI_STUB_STATE.next" "$CI_STUB_STATE.attempt"
        rm -- "$CI_STUB_STATE.shown"
    elif [[ -e "$CI_STUB_STATE.next" ]]; then
        : >"$CI_STUB_STATE.shown"
    fi
    jq -nr --argjson a "$attempt" '{status: "completed", attempt: $a} | '"${*: -1}"
    ;;
"gh run view 101 "* | "gh run view 102 "*)
    name="gate (lean)" conclusion=success last=null
    if [[ "$3" == 102 ]]; then
        name="installed (linux-x86_64)" conclusion="$CI_STUB_RELEASE"
        last='{"name": "build / build (macos-arm64)", "conclusion": "success", "steps": [{"name": "x"}]}'
        ((!idle)) || conclusion=failure last='{"name": "build / build (macos-arm64)", "conclusion": "cancelled", "steps": []}'
    elif [[ -n "${CI_STUB_SKIP:-}" ]]; then
        last="{\"name\": \"$CI_STUB_SKIP\", \"conclusion\": \"skipped\", \"steps\": []}"
    fi
    jq -n --arg name "$name" --arg c "$conclusion" --argjson idle "$([[ "$3" == 102 ]] && echo "$idle" || echo 0)" \
        --argjson last "$last" '{createdAt: "2026-11-04T17:56:18Z", conclusion: $c,
        jobs: ([{name: $name, conclusion: (if $idle == 1 then "success" else $c end), steps: [{name: "x"}]}, $last] |
            map(values + {startedAt: "2026-11-04T17:56:21Z", completedAt: "2026-11-04T17:57:21Z"}))}'
    ;;
*)
    printf 'ci-gate-stub: unexpected call: %s %s\n' "$(basename -- "$0")" "$*" >&2
    exit 9
    ;;
esac
