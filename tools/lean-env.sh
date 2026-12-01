# shellcheck shell=bash
# Lean for this repo's scripts (sourced): the project-local elan that tools/bootstrap.sh installs
# when the `lean` on PATH is not lean-toolchain's version (a system Lean the host upgrades) goes
# first on PATH; elan reads lean-toolchain, so a toolchain bump needs no second pin. Another Lean
# command run by hand → `source tools/lean-env.sh` first.
lean_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ -x "$lean_root/.tools/elan/bin/lean" ]]; then
    export ELAN_HOME="$lean_root/.tools/elan"
    # First on PATH, even where an outer shell listed it further back (a system Lean ahead of it).
    lean_path=":$PATH:"
    while [[ $lean_path == *":$ELAN_HOME/bin:"* ]]; do lean_path="${lean_path/":$ELAN_HOME/bin:"/:}"; done
    lean_path="${lean_path#:}"
    export PATH="$ELAN_HOME/bin${lean_path:+:${lean_path%:}}"
    unset lean_path
fi

toolchain_version() { sed -n 's/^[^:]*:v\{0,1\}//p' "$lean_root/lean-toolchain" | tr -d '[:space:]'; }
lean_version() { lean --version 2>/dev/null | sed -n 's/^Lean (version \([^,]*\),.*/\1/p'; }

# The Lean stages' guard (probe lean_version): the `lean` they resolve = lean-toolchain's version,
# so a Lean the host moved on fails at once with its cause, not as deprecation errors mid-build.
lean_pinned() {
    local want have
    want="$(toolchain_version)"
    have="$(lean_version)"
    [[ -n "$want" && "$have" == "$want" ]] && return 0
    printf 'lean: %s is Lean %s, lean-toolchain pins %s: run bash tools/bootstrap.sh (installs a project-local elan in .tools/elan)\n' \
        "$(command -v lean || printf 'PATH has no lean, so it')" "${have:-?}" "${want:-?}" >&2
    return 1
}
