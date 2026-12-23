#!/usr/bin/env bash
# CI gate (.claude/rules/ops.md): the full gate on GitHub for the committed HEAD. Pushes it to
# ci/<unit>, waits for every run that push starts (gate = every shard + portability; ci/release-*
# adds release, ci/fuzz-* adds fuzz), prints each run, the tree it tested and each job's
# wall-clock, appends each job to the step ledger (tools/gate-ledger.sh), asks again for the jobs
# of a run whose only reds never got a runner, then deletes the branch when every run is green and
# no job was skipped (but release's `publish`, which a branch never runs).
# Usage: tools/ci-gate.sh <unit>. rc 0 = green, 1 = red (branch kept), 2 = no run to judge.
set -uo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

# How often a run is asked for: GitHub gives up on a job after about 15 min without a runner.
attempts=4

# jq: a job's wall-clock, "-" while it has no finish (GitHub's unset time = year 1); a job that
# never got a runner = cancelled before any step ran (GitHub capacity, e.g. macOS arm64).
jq_defs='def secs: if (.startedAt // "") != "" and ((.completedAt // "0001") | startswith("0001") | not)
    then (.completedAt | fromdate) - (.startedAt | fromdate) else "-" end;
    def no_runner: .conclusion == "cancelled" and (.steps | length) == 0;'

# The run (`gh run view --json createdAt,conclusion,jobs` on stdin) → one line per job + the
# gate fan-out. A job without a runner is named so: its class (flake) needs no log read.
summary() {
    jq -r "$jq_defs"'
        (.jobs[] | "\(.name) \(.conclusion) \(secs)s" + (if no_runner then " no runner" else "" end)),
        ([.jobs[] | select(.name | startswith("gate"))] | select(length > 0) |
            "gate fan-out \((map(.completedAt | fromdate) | max) - (map(.startedAt | fromdate) | min))s")'
}

# The run on stdin → the names of the jobs that never got a runner, where they are its only reds
# (no check ran, so asking again hides nothing); a run with any other red → nothing.
runnerless() {
    jq -r "$jq_defs"'[.jobs[]? | select(.conclusion != "success" and .conclusion != "skipped")] |
        if all(no_runner) then .[].name else empty end'
}

# One ledger row per job (stdin = the run), so a CI red has a row to classify; its stages stay in
# the CI history.
rows() {
    jq -r --arg tree "$1" --arg run "ci:$2" "$jq_defs"'
        .createdAt as $date | .jobs[] |
        [$date, $tree, $run, .name, secs,
            (if .conclusion == "success" then "green" elif .conclusion == "skipped" then "skipped"
             else "red" end)] | @tsv'
}

# The jobs of the run on stdin that were skipped though the branch needs them: no check ran.
skipped() {
    jq -r --arg workflow "$1" '.jobs[]? | select(.conclusion == "skipped") | .name |
        select(($workflow == "release" and . == "publish") | not)'
}

# The workflows a push to ci/<unit> starts (gate.yml, release.yml + fuzz.yml `on.push.branches`).
workflows_of() {
    printf 'gate\n'
    case "$1" in
    ci/release-*) printf 'release\n' ;;
    ci/fuzz-*) printf 'fuzz\n' ;;
    esac
}

# The runs commit $2 has on branch $1, `id<TAB>workflow` per line: the newest per workflow, `gate`
# first. Each workflow registers its own run, seconds after the push, so a read can miss one and its
# red would read as done → read until every workflow the branch starts is there + two reads 15 s
# apart match.
runs_of() {
    local list last="" want missing _
    for _ in $(seq 20); do
        list="$(gh run list -b "$1" -c "$2" -L 100 --json databaseId,workflowName --jq '
            [group_by(.workflowName)[] | max_by(.databaseId)] | sort_by(.workflowName != "gate") |
            .[] | "\(.databaseId)\t\(.workflowName)"')"
        missing=""
        for want in $(workflows_of "$1"); do
            grep -qE $'\t'"$want\$" <<<"$list" || missing+=" $want"
        done
        if [[ -z "$missing" && "$list" == "$last" ]]; then
            printf '%s\n' "$list"
            return 0
        fi
        last="$list"
        sleep 15
    done
    printf 'ci-gate: within 5 min, no run of:%s\n' "${missing:- (the list kept changing)}" >&2
    return 1
}

# Waits until attempt $2 of run $1 completes: `gh run watch` also returns on an API error, and a run
# read then lists jobs still running as red with no finish; a read just after a rerun can still show
# the attempt before it.
wait_run() {
    local _
    for _ in $(seq 240); do
        gh run watch "$1" --interval 15 >/dev/null 2>&1
        [[ "$(gh run view "$1" --json status,attempt --jq "select(.attempt >= $2).status")" == completed ]] && return 0
        sleep 15
    done
    return 1
}

# Appends the jobs of the run on stdin to the ledger. $1 tree, $2 run id.
record() {
    rows "$1" "$2" | bash tools/gate-ledger.sh append && return
    printf 'ci-gate: the ledger lacks run %s\n' "$2" >&2
    return 1
}

# Puts the runnerless jobs of the run on stdin on record + classifies each: what a rerun asks for
# first. $1 tree, $2 run id, $3 their names.
excuse() {
    local job
    jq "$jq_defs"'.jobs |= map(select(no_runner))' | record "$1" "$2" || return 1
    while IFS= read -r job; do
        bash tools/gate-ledger.sh classify "$job" flake "ci:$2" || return 1
    done <<<"$3"
}

main() {
    local branch sha list tree line id name run idle unrun attempt why
    local -a runs=() red=()
    cd -- "$root" || exit 2
    [[ $# -eq 1 && -n "$1" ]] || {
        printf 'usage: tools/ci-gate.sh <unit>\n' >&2
        exit 2
    }
    branch="ci/$1"
    # CI checks out the commit alone: an uncommitted edit would go untested yet look tested.
    if [[ -n "$(git status --porcelain)" ]]; then
        printf 'ci-gate: uncommitted changes; commit (or amend) first\n' >&2
        exit 2
    fi
    sha="$(git rev-parse HEAD)" || exit 2
    git push -f -q origin "HEAD:refs/heads/$branch" || exit 2

    if ! list="$(runs_of "$branch" "$sha")"; then
        printf 'ci-gate: no complete set of runs for %s on %s\n' "${sha:0:7}" "$branch" >&2
        exit 2
    fi
    # The pushed commit's tree: HEAD may move while the run is watched in the background.
    tree="$(git rev-parse "$sha^{tree}")"
    mapfile -t runs <<<"$list"
    for line in "${runs[@]}"; do
        printf 'ci-gate: %s run %s · commit %s · tree %s\n' "${line#*$'\t'}" "${line%%$'\t'*}" \
            "${sha:0:7}" "$tree"
    done

    for line in "${runs[@]}"; do
        IFS=$'\t' read -r id name <<<"$line"
        for ((attempt = 1; ; attempt++)); do
            if ! wait_run "$id" "$attempt"; then
                printf 'ci-gate: %s run %s did not complete within an hour of watching\n' "$name" "$id" >&2
                exit 2
            fi
            run="$(gh run view "$id" --json createdAt,conclusion,jobs)" || run='{}'
            summary <<<"$run"
            idle="$(runnerless <<<"$run")"
            if [[ -z "$idle" ]]; then
                record "$tree" "$id" <<<"$run"
                break
            fi
            # A rerun lists the finished jobs again, so they are recorded once no rerun follows.
            if ! excuse "$tree" "$id" "$idle" <<<"$run"; then
                why="no runner, and the ledger holds no class of it, so no rerun"
            elif [[ $attempt -eq $attempts ]]; then why="no runner in $attempts attempts (classified flake)"
            elif ! gh run rerun "$id" --failed; then why="no runner (classified flake), and GitHub refused the rerun"
            else
                printf 'ci-gate: %s run %s: asked for a runner again (attempt %s of %s)\n' \
                    "$name" "$id" "$((attempt + 1))" "$attempts"
                continue
            fi
            jq "$jq_defs"'.jobs |= map(select(no_runner | not))' <<<"$run" | record "$tree" "$id"
            break
        done
        unrun="$(skipped "$name" <<<"$run" | paste -sd, -)"
        if [[ -n "$unrun" ]]; then
            red+=("$line"$'\t'"skipped: $unrun: no check ran there; $branch kept")
        elif [[ -n "$idle" ]]; then
            red+=("$line"$'\t'"$why; $branch kept; later: gh run rerun $id --failed")
        elif [[ "$(jq -r '.conclusion // empty' <<<"$run")" != success ]]; then
            red+=("$line"$'\t'"red; $branch kept (gh run view $id --log-failed); classify each red job: bash tools/gate-ledger.sh classify JOB product|gate|flake|planted ci:$id")
        fi
    done
    for line in "${red[@]}"; do
        IFS=$'\t' read -r id name why <<<"$line"
        printf 'ci-gate: %s run %s: %s\n' "$name" "$id" "$why" >&2
    done
    [[ ${#red[@]} -eq 0 ]] || exit 1
    if git push -q origin --delete "$branch"; then
        printf 'ci-gate: green; %s deleted\n' "$branch"
    else
        printf 'ci-gate: green, but %s was not deleted\n' "$branch" >&2
    fi
}

# Sourcing exposes the functions without pushing (tools/gate-probe.sh).
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
