#!/usr/bin/env bash
# Vendors the specifications of fvdep (https://github.com/veriformatics/fvdep) that fvTrace runs as
# they are into vendor/fvdep/: verbatim at the commit below, each file under its sha256 (never edit
# one). A published version never changes, so the commit moves only to take another version or
# operation. Usage: tools/vendor-fvdep.sh [--verify | --retracted [FEED]]: no argument downloads +
# writes; --verify hashes the vendored files, offline (gate `vendor`); --retracted reads the notices
# on fvdep's main branch (gate `audit`): one against a version used here fails with its reason.
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
# shellcheck source=tools/lib.sh
source tools/lib.sh

dest=vendor/fvdep
base=https://raw.githubusercontent.com/veriformatics/fvdep
# fvdep publishes no releases: a commit of its main branch, at least 7 days old (deps.md).
rev=656655268f31bfee038afcd14e86718b95187832
used='["base64.encode@1.0.0"]'
files="\
045f1b3cdb0bac265c0547e3531e96d1f37510d2bb63fbaf65dcc2a7d4069aff Fvdep/Base64/Encode/V1_0_0.lean
1680dbf2b1bf04d624440275a3a39b4002f20047f20f54332582559f327fa1ea Fvdep/Base64/Rfc4648/V1_0_0.lean"

# pinned DIR: DIR holds the pinned files, each a file of its own, + nothing else.
pinned() {
    local rc=0 digest file path found
    local -A want=()
    while read -r digest file; do want[$file]=$digest; done <<<"$files"
    listed found find "$1" ! -type d -print0 || return 1
    for path in "${found[@]}"; do
        file="${path#"$1"/}"
        if [[ -z "${want[$file]:-}" ]]; then
            printf 'vendor-fvdep: unpinned file in %s: %q\n' "$1" "$file" >&2
            rc=1
            continue
        fi
        if [[ -L "$path" ]]; then
            printf 'vendor-fvdep: %s is a link\n' "$path" >&2
            rc=1
        elif [[ "$(sha256 "$path")" != "${want[$file]}" ]]; then
            printf 'vendor-fvdep: %s does not match its pinned sha256\n' "$path" >&2
            rc=1
        fi
        unset "want[$file]"
    done
    for file in "${!want[@]}"; do
        printf 'vendor-fvdep: %s/%s is missing\n' "$1" "$file" >&2
        rc=1
    done
    return $rc
}

case "${1:-}" in
--verify) pinned "$dest" ;;
--retracted)
    # The feed = one document of schema 1 (kept for good beside a later schema); a version that left
    # its list fails too.
    found="$(curl -fsSL --retry 3 --retry-max-time 60 --max-time 60 "${2:-$base/main/lifecycle-v1.json}" |
        jq -rs --argjson used "$used" '
            def rows: type == "array" and all(.[]; all(.id, .version; type == "string"));
            def name: "\(.id)@\(.version)";
            if length == 1 and .[0].schema == 1 and ([.[0].operations, .[0].notices] | all(rows))
            then .[0] else error("not one lifecycle-v1 document") end
            | ([.operations[] | name] as $listed | ($used - $listed)[] | "\(.) is not on its list"),
              (.notices[] | select(name | IN($used[]))
                  | "\(name) is retracted: \(.reason) (replacement: \(.replacement // "none"))")')" || {
        printf 'vendor-fvdep: the retraction notices of fvdep cannot be read\n' >&2
        exit 1
    }
    [[ -z "$found" ]] || { printf 'vendor-fvdep: fvdep: %s\n' "$found" >&2; exit 1; }
    ;;
"")
    # Made beside the old files, which leave once the new ones are whole + checked.
    mkdir -p "$(dirname "$dest")"
    work="$(mktemp -d "$dest.XXXXXX")"
    trap 'rm -rf "$work"' EXIT
    chmod 755 "$work"
    while read -r _ file; do
        curl -fsSL --retry 3 --create-dirs -o "$work/$file" "$base/$rev/$file"
    done <<<"$files"
    pinned "$work"
    rm -rf "$dest"
    mv "$work" "$dest"
    printf 'vendor-fvdep: %s = fvdep %s\n' "$dest" "$rev"
    ;;
*)
    printf 'usage: tools/vendor-fvdep.sh [--verify | --retracted [FEED]]\n' >&2
    exit 2
    ;;
esac
