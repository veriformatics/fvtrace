#!/usr/bin/env bash
# Cross-revision byte equality (`.agent/contracts/kernel.md` P-evidence, V-cli): two fvtrace binaries
# on the same inputs + flags, stdout + stderr + exit code compared byte for byte.
#   tools/compare.sh [--timeout S] OLD NEW [shape…]   (OLD = the binary built before an engine change)
# Inputs: both examples, the test fixtures, every tools/scale.mjs shape (or the named ones) at n = 3,
# 40, 150. Per input: check, verify (its replays listed, none run), eval (+ --complete, + what-ifs,
# refused ones too), claims, gaps, experiments, plan, each with --json where it takes it; on all but
# the n = 40 + 150 shapes every action, every item + both at once. Every run gets a fresh data
# folder. Exit 1 on any difference, and on any run either binary does not finish within S seconds
# (default 600): equal partial output proves nothing.
set -uo pipefail
usage() { printf 'usage: tools/compare.sh [--timeout S] OLD NEW [shape…]\n' >&2; exit 2; }
limit=600
[[ ${1:-} == --timeout ]] && { limit="${2:-}"; shift 2 || usage; }
[[ $# -ge 2 ]] || usage
old="$(realpath -- "$1")" new="$(realpath -- "$2")"
shift 2
shapes=("$@")
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
runs=0 diffs=0 timeouts=0
# One run of one binary: bounded, its stdout + stderr + exit code in $work/<old|new>.*, a run past
# the limit counted.
run_one() { # old|new, label, project, trace, args...
    local b="$1" label="$2" project="$3" trace="$4" bin="$old"
    shift 4
    [[ $b == new ]] && bin="$new"
    rm -rf "${work:?}/home"
    (cd "$project" && FVTRACE_HOME="$work/home" timeout "$limit" "$bin" "$@" --trace "$trace" \
        >"$work/$b.out" 2>"$work/$b.err"; echo "rc=$?" >"$work/$b.rc")
    if [[ "$(<"$work/$b.rc")" == rc=124 ]]; then
        timeouts=$((timeouts + 1)); printf 'TIMEOUT %s %s %s (%s s)\n' "$b" "$label" "$*" "$limit"
    fi
}
cmp_run() { # label, project, trace, args...
    local label="$1" out
    run_one old "$@"
    run_one new "$@"
    shift 3
    runs=$((runs + 1))
    for out in out err rc; do
        if ! cmp -s "$work/old.$out" "$work/new.$out"; then
            diffs=$((diffs + 1)); printf 'DIFF %s %s (%s)\n' "$label" "$*" "$out"
            diff <(head -c 2000 "$work/old.$out") <(head -c 2000 "$work/new.$out") | head -8
        fi
    done
}
# Every action + every item of OLD's envelope, alone + together (V-action, V-details): each item
# under one of the actions, each action at least once.
expansions() { # label, project, trace
    local actions=() items=() i id
    run_one old "$1" "$2" "$3" eval
    [[ "$(<"$work/old.rc")" == rc=0 ]] || return 0
    if ! jq -er '[.actions[].id], [(.experiments[] | "experiment:\(.id)"), (.claims[] | "claim:\(.id)"),
        (.facts[] | "fact:\(.id)")] | join(" ")' "$work/old.out" >"$work/ids" 2>/dev/null; then
        diffs=$((diffs + 1)); printf 'DIFF %s eval (no envelope to expand)\n' "$1"
        return 0
    fi
    { read -ra actions; read -ra items; } <"$work/ids"
    for id in "${actions[@]}"; do cmp_run "$@" eval --action "$id"; done
    for id in "${items[@]}"; do cmp_run "$@" eval --details "$id"; done
    ((${#actions[@]} && ${#items[@]})) || return 0
    for ((i = 0; i < ${#actions[@]} || i < ${#items[@]}; i++)); do
        cmp_run "$@" eval --action "${actions[i % ${#actions[@]}]}" --details "${items[i % ${#items[@]}]}"
    done
}
inputs=("self|$root|$root/examples/fvtrace/trace.json|C1|P1=open,E2=proved"
    "synthetic|$root/examples/synthetic/project|$root/examples/synthetic/trace.json|C2|O2=checked,EN2=proved"
    "fixture|$root/examples/synthetic/project|$root/tests/fixtures/synthetic.trace.json|C2|O1=violated"
    "restates|$root/examples/synthetic/project|$root/tests/fixtures/restates.trace.json|C1|")
if [[ ${#shapes[@]} -eq 0 ]]; then
    registry="$(node "$root/tools/scale.mjs" shapes)" && [[ -n $registry ]] ||
        { printf 'compare: the generator lists no shape\n' >&2; exit 2; }
    mapfile -t shapes <<<"$registry"
fi
for shape in "${shapes[@]}"; do
    for n in 3 40 150; do
        dir="$work/$shape-$n"
        node "$root/tools/scale.mjs" "$shape" "$n" "$dir" || exit 2
        whatif="E0=proved,F1=proved"
        [[ -f "$dir/whatif.txt" ]] && whatif="$(<"$dir/whatif.txt")"
        inputs+=("$shape-$n|$dir/project|$dir/trace.json|C0|$whatif")
    done
done
# Two binaries that evaluate nothing agree on everything.
run_one old envelope "$root/examples/synthetic/project" "$root/examples/synthetic/trace.json" eval
if [[ "$(<"$work/old.rc")" != rc=0 ]] ||
    ! jq -es 'length == 1 and .[0].schema == "fvtrace.evaluation/2"' "$work/old.out" >/dev/null 2>&1; then
    printf 'compare: %s eval prints no single fvtrace.evaluation/2 document\n' "$old" >&2
    exit 2
fi
for spec in "${inputs[@]}"; do
    IFS='|' read -r label project trace claim whatif <<<"$spec"
    on=("$label" "$project" "$trace")
    cmp_run "${on[@]}" verify
    cmp_run "${on[@]}" verify --json
    cmp_run "${on[@]}" eval --complete
    cmp_run "${on[@]}" eval
    for cmd in check claims gaps experiments; do
        cmp_run "${on[@]}" "$cmd"
        cmp_run "${on[@]}" "$cmd" --json
    done
    cmp_run "${on[@]}" plan "$claim"
    cmp_run "${on[@]}" plan "$claim" --json
    for w in "$whatif" "O9=proved" "E0=assumed" "E0=proved,E0=proved" "E0" ",,"; do
        [[ -n "$w" ]] || continue
        cmp_run "${on[@]}" eval --whatif "$w"
        cmp_run "${on[@]}" claims --whatif "$w"
    done
    [[ "$label" == *-40 || "$label" == *-150 ]] || expansions "${on[@]}"
done
printf 'compare: %d runs, %d differing outputs, %d timeouts (%s vs %s)\n' "$runs" "$diffs" \
    "$timeouts" "$old" "$new"
[[ $diffs -eq 0 && $timeouts -eq 0 ]]
