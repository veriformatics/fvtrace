#!/usr/bin/env bash
# CI's Lean install: elan from tools/tools.lock (sha256-verified, tools/fetch-tools.sh), then the
# toolchain named in lean-toolchain. Every download is bounded + retried, so a stalled server fails
# the step within minutes instead of holding the job to its limit (the workflow step's
# `timeout-minutes` = the outer bound). Adds elan's bin folder to $GITHUB_PATH.
# Usage: tools/install-lean.sh
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$root"

# Per attempt: an install measured 17 s (macOS) to 55 s (Windows).
attempt_secs=180
attempts=3

# Runs "$@" until it exits or `attempt_secs` pass: TERM one second before the bound, KILL once it
# passes, each to the attempt's whole process group (`set -m` gives it one), so a download that ignores
# TERM or outlives the script which started it never writes into the next attempt; rc 124 either way.
# Portable (macOS has no `timeout`); polled every 0.2 s (SECONDS counts whole seconds), so no
# watchdog outlives it.
bounded() {
    local start=$SECONDS pid rc=0 termed=0
    set -m
    "$@" &
    pid=$!
    set +m
    while kill -0 "$pid" 2>/dev/null; do
        if ((!termed && SECONDS - start >= attempt_secs - 1)); then
            kill -- -"$pid" 2>/dev/null || true
            termed=1
        fi
        # Read after the TERM above: a poll that comes late (a suspended host) still ends the attempt.
        ((SECONDS - start < attempt_secs)) || break
        sleep 0.2
    done
    ((!termed)) || kill -KILL -- -"$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || rc=$?
    ((termed)) && return 124
    return "$rc"
}

retried() {
    local i rc=0
    for ((i = 1; i <= attempts; i++)); do
        rc=0
        bounded "$@" || rc=$?
        [[ $rc -eq 0 ]] && return 0
        printf 'install-lean: attempt %d/%d of "%s" failed (rc %d%s)\n' "$i" "$attempts" "$*" "$rc" \
            "$([[ $rc -eq 124 ]] && printf ', past %s s' "$attempt_secs")" >&2
    done
    printf 'install-lean: "%s" failed %d times\n' "$*" "$attempts" >&2
    return 1
}

retried bash tools/fetch-tools.sh elan-init
init=.tools/bin/elan-init
[[ -x "$init.exe" ]] && init="$init.exe"
retried "$init" -y --no-modify-path --default-toolchain none
elan_bin="$HOME/.elan/bin"
export PATH="$elan_bin:$PATH"
retried elan toolchain install "$(tr -d '[:space:]' <lean-toolchain)"
lean --version
lake --version
if [[ -n "${GITHUB_PATH:-}" ]]; then printf '%s\n' "$elan_bin" >>"$GITHUB_PATH"; fi
