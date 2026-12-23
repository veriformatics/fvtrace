#!/usr/bin/env bash
# Re-pins one tool in tools/tools.lock to a release: every platform line gets the release's asset
# URL + the sha256 digest GitHub records for it (linux + darwin tarballs; the Windows zip for a tool
# that pins one, i.e. elan-init). Usage: tools/pin-tool.sh <name> <version> (a Renovate PR bumps
# the linux-x86_64 version alone; this rewrites every line).
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
lock="$root/tools/tools.lock"
name="${1:?usage: pin-tool.sh <name> <version>}"
version="${2:?usage: pin-tool.sh <name> <version>}"

repo="$(awk -v n="$name" '$1 == n { sub(/^https:\/\/github.com\//, "", $5); split($5, p, "/"); print p[1] "/" p[2]; exit }' "$lock")"
if [[ -z "$repo" ]]; then
    printf 'pin-tool: %s is not in %s\n' "$name" "$lock" >&2
    exit 2
fi

release="$(curl -fsSL "https://api.github.com/repos/$repo/releases/tags/v$version" ||
    curl -fsSL "https://api.github.com/repos/$repo/releases/tags/$version")"
# One asset per platform that the lock pins now; a platform with none or several is refused by name.
platforms="$(awk -v n="$name" '$1 == n { print $3 }' "$lock" | sort)"
lines="$(jq -r --arg n "$name" --arg v "$version" --arg p "$platforms" '.assets[]
    | select(.name | test("(linux|darwin).*tar.gz$|windows.*zip$"))
    | (if (.name | test("linux")) then "linux" elif (.name | test("darwin")) then "darwin" else "windows" end) as $os
    | (if (.name | test("x86_64|amd64|x64")) then "x86_64" elif (.name | test("aarch64|arm64")) then "aarch64" else empty end) as $arch
    | select("\($os)-\($arch)" | IN($p | split("\n")[]))
    | "\($n) \($v) \($os)-\($arch) \(.digest // "" | sub("^sha256:"; "")) \(.browser_download_url)"' <<<"$release" | sort)"
for platform in $platforms; do
    if ! awk -v p="$platform" '$3 == p { n++; digests += $4 ~ /^[0-9a-f]+$/ && length($4) == 64 }
        END { exit !(n == 1 && digests == 1) }' <<<"$lines"; then
        printf 'pin-tool: %s %s has no single asset with a digest for %s, found:\n%s\n' "$name" "$version" "$platform" "$lines" >&2
        exit 1
    fi
done

{
    grep -v -E "^$name " "$lock"
    printf '%s\n' "$lines"
} | awk 'NR <= 2 || /^#/ { print; next } { print | "sort" }' >"$lock.new"
mv "$lock.new" "$lock"
printf 'pin-tool: %s pinned to %s\n' "$name" "$version"
