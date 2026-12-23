# shellcheck shell=bash
# Source-only helpers that several tools share.
lib_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

# `sha256 FILE` prints FILE's SHA-256, read from standard input: given a name with a backslash, GNU
# sha256sum puts one before the digest. `sha256_cmd` = the command itself (GNU `sha256sum`, else
# macOS's `shasum -a 256`), for manifests that keep each file's name.
if command -v sha256sum >/dev/null 2>&1; then sha256_cmd=(sha256sum); else sha256_cmd=(shasum -a 256); fi
sha256() { "${sha256_cmd[@]}" <"$1" | cut -d' ' -f1; }

# listed ARRAY COMMAND...: the NUL-separated names that COMMAND prints → ARRAY; its rc (a process
# substitution drops that status, so a list cut short would read as the whole one).
listed() {
    local -n listed_into="$1"
    local out rc
    shift
    out="$(mktemp)" || return 1
    "$@" >"$out"
    rc=$?
    # shellcheck disable=SC2034 # the caller's array
    if [[ $rc -eq 0 ]]; then mapfile -d '' -t listed_into <"$out"
    else printf '%s: its list is incomplete (rc %d)\n' "$1" "$rc" >&2; fi
    rm -f -- "$out"
    return "$rc"
}

# This host's platform as tools/tools.lock + tools/wasm.lock name it.
host_platform() {
    case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) echo linux-x86_64 ;;
    Linux-aarch64 | Linux-arm64) echo linux-aarch64 ;;
    Darwin-x86_64) echo darwin-x86_64 ;;
    Darwin-arm64) echo darwin-aarch64 ;;
    MINGW*-x86_64 | MSYS*-x86_64) echo windows-x86_64 ;;
    *)
        printf 'no pin serves the platform %s-%s\n' "$(uname -s)" "$(uname -m)" >&2
        return 1
        ;;
    esac
}

# The version that fvtrace reports.
fvtrace_version() {
    sed -n 's/^def version : String := "\(.*\)"$/\1/p' "$lib_root/Fvtrace/Version.lean"
}
