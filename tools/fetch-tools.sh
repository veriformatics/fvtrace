#!/usr/bin/env bash
# Installs the binaries pinned in tools/tools.lock (the scanners + elan-init, CI's Lean installer:
# tools/install-lean.sh) into .tools/bin/, verifying each archive's sha256 before extracting it.
# Idempotent: a binary whose stamp matches its pinned version + digest is kept. Usage: tools/fetch-tools.sh [name...] (default: every pinned tool).
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
bin="$root/.tools/bin"
cache="$root/.tools/cache"
mkdir -p "$bin" "$cache"

# shellcheck source=tools/lib.sh
source "$root/tools/lib.sh"
platform="$(host_platform)" || exit 2

# `tools/pin-tool.sh` rewrites every line of a tool; one line's version alone (a Renovate edit)
# labels the old release's archive with the new version, and its digest still matches. So every line,
# this host's or not, names its tool's one version, by its release tag too.
awk '!/^#/ && NF {
    if (NF != 5 || $4 !~ /^[0-9a-f]+$/ || length($4) != 64) { printf "fetch-tools: tools.lock:%d: not NAME VERSION PLATFORM SHA256 URL\n", NR; bad = 1; next }
    if (($1 in v) && v[$1] != $2) { printf "fetch-tools: %s lines name versions %s and %s; re-pin with tools/pin-tool.sh\n", $1, v[$1], $2; bad = 1 }
    v[$1] = $2
    if (seen[$1, $3]++) { printf "fetch-tools: %s has two lines for %s\n", $1, $3; bad = 1 }
    tag = $5
    if (!sub(/^.*\/releases\/download\/v?/, "", tag) || !sub(/\/.*$/, "", tag) || tag != $2) { printf "fetch-tools: %s %s: %s is not in the release of version %s\n", $1, $3, $5, $2; bad = 1 }
} END { exit bad }' "$root/tools/tools.lock" >&2 || exit 1

# unpack <archive> <folder>. A `.zip` (Windows' elan-init) goes through Python, as in
# tools/release.sh: GitHub's Windows image dropped `unzip`, its GNU tar reads no zip, and every build
# needs Python anyway. -I: a module in the current folder never stands in for zipfile.
unpack() {
    local python
    if [[ "$1" != *.zip ]]; then
        tar -xzf "$1" -C "$2"
    elif python="$(command -v python || command -v python3)"; then
        "$python" -I -m zipfile -e "$1" "$2"
    else
        printf 'fetch-tools: %s needs Python to unpack\n' "$(basename "$1")" >&2
        return 1
    fi
}

wanted=("$@")
found=" "
while read -r name version plat digest url; do
    [[ -z "$name" || "$name" == \#* || "$plat" != "$platform" ]] && continue
    if [[ ${#wanted[@]} -gt 0 && ! " ${wanted[*]} " =~ \ $name\  ]]; then
        continue
    fi
    found+="$name "
    stamp="$bin/.$name.stamp"
    exe="$name"
    [[ "$platform" == windows-* ]] && exe="$name.exe"
    if [[ -x "$bin/$exe" && -f "$stamp" && "$(cat "$stamp")" == "$version $digest" ]]; then
        continue
    fi
    archive="$cache/$(basename "$url")"
    if [[ ! -f "$archive" || "$(sha256 "$archive")" != "$digest" ]]; then
        # Up to 3 attempts, each bounded (a server that stalls mid-transfer fails it), any failure
        # retried: GitHub's release download has answered CI with HTTP 618, outside curl's transient
        # set; curl's own --retry would sleep as long as a server's Retry-After asks (probe
        # fetch_retry). A bad digest still fails at once below.
        fetched=0
        for attempt in 1 2 3; do
            if curl -fsSL --connect-timeout 30 --max-time 300 -o "$archive.part" "$url"; then
                fetched=1
                break
            fi
            [[ $attempt -eq 3 ]] || sleep "$attempt"
        done
        if [[ $fetched -eq 0 ]]; then
            printf 'fetch-tools: %s: 3 attempts failed\n' "$url" >&2
            exit 1
        fi
        mv "$archive.part" "$archive"
    fi
    got="$(sha256 "$archive")"
    if [[ "$got" != "$digest" ]]; then
        printf 'fetch-tools: %s sha256 mismatch: got %s, pinned %s\n' "$name" "$got" "$digest" >&2
        rm -f "$archive"
        exit 1
    fi
    work="$(mktemp -d)"
    unpack "$archive" "$work"
    member="$(find "$work" -type f -name "$exe" | head -n 1)"
    if [[ -z "$member" ]]; then
        printf 'fetch-tools: %s archive holds no %s binary\n' "$name" "$exe" >&2
        rm -rf "$work"
        exit 1
    fi
    install -m 0755 "$member" "$bin/$exe"
    rm -rf "$work"
    printf '%s %s\n' "$version" "$digest" >"$stamp"
    printf 'fetch-tools: %s %s installed\n' "$name" "$version"
done <"$root/tools/tools.lock"

# Every name asked for has a pin here; asked for none, the lock pins at least one.
missing=()
for name in ${wanted[@]+"${wanted[@]}"}; do [[ "$found" == *" $name "* ]] || missing+=("$name"); done
if [[ ${#missing[@]} -gt 0 || "$found" == " " ]]; then
    printf 'fetch-tools: no pinned tool matches %s %s\n' "$platform" "${missing[*]:-}" >&2
    exit 1
fi
