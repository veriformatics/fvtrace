#!/usr/bin/env bash
# Trust stage: `fvtrace-trust` audits claims ↔ proofs ↔ axioms ↔ escape hatches, then every
# proof's dependency closure is exported + replayed through Lean's kernel and the independent
# kernels bundled with the toolchain. Policy: Lean default, Lean paranoid, lean4lean + nanoda must
# accept; con-leche + con-ron accept or decline a feature they do not implement yet. The replay
# (most of the stage's time) is skipped only for an export whose key already passed it
# (`.lake/trust/replayed`, which CI's Lake cache carries between runs).
set -uo pipefail

# Decides the replay from `lake check`'s log; split out so tools/gate-probe.sh can feed it a
# planted log. Args: <check.log> <lake check rc>.
replay_policy() {
    local log="$1" check_rc="$2" rc=0 kernel declined=0
    for kernel in "Lean default" "Lean paranoid" "lean4lean" "nanoda"; do
        if ! grep -q "^$kernel kernel accepts the solution" "$log"; then
            printf 'trust: %s kernel did not accept the export\n' "$kernel" >&2
            rc=1
        fi
    done
    for kernel in con-leche con-ron; do
        if grep -q "^$kernel kernel accepts the solution" "$log"; then
            continue
        elif ! grep -q "^$kernel kernel rejected the solution" "$log"; then
            printf 'trust: %s gave no verdict\n' "$kernel" >&2
            rc=1
        elif grep -q -E "^$kernel: (not implemented yet|declined): unsupported" "$log"; then
            declined=1
        else
            printf 'trust: %s rejected the export\n' "$kernel" >&2
            rc=1
        fi
    done
    # `lake check --help`: 1 = a checker rejects (a decline counts as one); any other code = it could
    # not start or was killed, whatever its log says so far.
    if [[ $check_rc -ne 0 && ! ($check_rc -eq 1 && $declined -eq 1) ]]; then
        printf 'trust: lake check failed (rc=%d)\n' "$check_rc" >&2
        rc=1
    fi
    return $rc
}

# What decides a replay's outcome: the export (exactly what the kernels check + every definition a
# claim's statement reads), the toolchain (which kernels), this script (which policy), and the
# self-trace's statement replays (their pins, fingerprint code + receipt consumer). Hash the
# executable so every module `verify --run` reaches participates. Arg: <export.ndjson>.
replay_key() {
    { sha256sum <"$1" && lean --version && sha256sum <"${BASH_SOURCE[0]}" &&
        sha256sum <.lake/build/bin/fvtrace &&
        cat examples/fvtrace/trace.json TrustMain.lean tools/statement.sh | sha256sum; } |
        sha256sum | cut -d' ' -f1
}

# The self-trace's proof facts replay their statement fingerprints (fvtrace verify --run): a
# definition a statement reads changed without a re-pin fails here. Runs with the kernel replay.
# A failed replay writes its notice into the trace it read, so it reads a copy: the committed
# self-trace stays as it is. `verify --run` passes over a fact without a replay (they are optional),
# so each Spec claim that a proved fact states must first be replayed by the fact that states it alone.
statements() {
    local home rc unreplayed
    unreplayed="$(jq -r '[.facts[] | select(.status == "proved").evidence] as $proved |
        [$proved[] | select((.replay.output // "" | test("^[0-9a-f]{64}$")) and
            .replay.command == ["bash", "tools/statement.sh", .statement]).statement] as $replayed |
        [$proved[].statement | scan("[^ ∧]+")] - $replayed | unique | join(" ")' \
        examples/fvtrace/trace.json)" || return 1
    if [[ -n "$unreplayed" ]]; then
        printf 'trust: the self-trace replays no statement of %s\n' "$unreplayed" >&2
        return 1
    fi
    home="$(mktemp -d)"
    cp examples/fvtrace/trace.json "$home/self-trace.json"
    FVTRACE_HOME="$home" .lake/build/bin/fvtrace verify --run --trace "$home/self-trace.json" \
        --project .
    rc=$?
    rm -rf "$home"
    return $rc
}

# rc 0 iff <keyfile> records <key> as passed; split out so tools/gate-probe.sh can plant keys.
replay_cached() {
    if [[ "$(cat -- "$1" 2>/dev/null)" != "$2" ]]; then
        printf 'trust: replay needed: no passing replay of this export\n'
        return 1
    fi
}

main() {
    local root out check_rc rc proofs key
    root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
    cd -- "$root" || return 1
    # shellcheck source=tools/lean-env.sh
    source "$root/tools/lean-env.sh"
    lean_pinned || return 1
    out="$root/.lake/trust"
    mkdir -p "$out"

    # The audit reads `.olean` files that no dependency of its own executable rebuilds.
    lake build Fvtrace fvtrace «fvtrace-trust» || return 1
    lake exe fvtrace-trust --proofs "$out/proofs.txt" || return 1
    mapfile -t proofs <"$out/proofs.txt"
    if [[ ${#proofs[@]} -eq 0 ]]; then
        printf 'trust: no proofs to replay\n' >&2
        return 1
    fi

    lake env leanexport Fvtrace -- "${proofs[@]}" >"$out/export.ndjson" || return 1
    key="$(replay_key "$out/export.ndjson")" || return 1
    if replay_cached "$out/replayed" "$key" >/dev/null; then
        printf 'trust: %d proofs; this export already passed every kernel + the self-trace statement replays (key %s): skipped\n' \
            "${#proofs[@]}" "${key:0:12}"
        return 0
    fi
    rm -f "$out/replayed"
    lake check --from-export="$out/export.ndjson" --paranoid >"$out/check.log" 2>&1
    check_rc=$?

    replay_policy "$out/check.log" "$check_rc"
    rc=$?
    grep -E 'kernel (accepts|rejected)|not implemented yet|declined' "$out/check.log"
    printf 'trust: %d proofs replayed\n' "${#proofs[@]}"
    statements || rc=1
    if [[ $rc -eq 0 ]]; then printf '%s\n' "$key" >"$out/replayed"; fi
    return $rc
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main
fi
