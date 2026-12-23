#!/usr/bin/env bash
# Installs the binaries pinned in tools/tools.lock (the scanners + elan-init, CI's Lean installer:
# tools/install-lean.sh) into .tools/bin/, verifying each archive's sha256 before extracting it. Idempotent: a binary whose stamp matches its pinned
# version + digest is kept. Usage: tools/fetch-tools.sh [name...] (default: every pinned tool).
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
bin="$root/.tools/bin"
cache="$root/.tools/cache"
mkdir -p "$bin" "$cache"

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) platform=linux-x86_64 ;;
    Linux-aarch64 | Linux-arm64) platform=linux-aarch64 ;;
    Darwin-x86_64) platform=darwin-x86_64 ;;
    Darwin-arm64) platform=darwin-aarch64 ;;
    MINGW*-x86_64 | MSYS*-x86_64) platform=windows-x86_64 ;;
    *)
        printf 'fetch-tools: unsupported platform %s-%s\n' "$(uname -s)" "$(uname -m)" >&2
        exit 2
        ;;
esac

# shellcheck source=tools/sha256.sh
source "$root/tools/sha256.sh"

# `tools/pin-tool.sh` rewrites every line of a tool; one line's version alone (a Renovate edit)
# labels the old release's archive with the new version, and its digest still matches.
awk '!/^#/ && NF == 5 {
    if (($1 in v) && v[$1] != $2) { printf "fetch-tools: %s lines name versions %s and %s; re-pin with tools/pin-tool.sh\n", $1, v[$1], $2; bad = 1 }
    v[$1] = $2
    if (index($5, $2) == 0) { printf "fetch-tools: %s %s: %s does not name version %s\n", $1, $3, $5, $2; bad = 1 }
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
found=0
while read -r name version plat digest url; do
    [[ -z "$name" || "$name" == \#* || "$plat" != "$platform" ]] && continue
    if [[ ${#wanted[@]} -gt 0 && ! " ${wanted[*]} " =~ \ $name\  ]]; then
        continue
    fi
    found=$((found + 1))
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

if [[ $found -eq 0 ]]; then
    printf 'fetch-tools: no pinned tool matches %s %s\n' "$platform" "${wanted[*]:-}" >&2
    exit 1
fi
