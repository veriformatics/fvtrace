#!/usr/bin/env bash
# Release archives (.github/workflows/build.yml + release.yml).
#   package TARGET: the built binary + README, LICENSE, NOTICES.md and the third-party license
#     texts → $DIST/fvtrace-VERSION-TARGET.tar.gz (windows-*: .zip) + a sha256sum-format .sha256
#     beside it, then `check` on it.
#   check DIR TARGET VERSION: what a downloaded archive must pass on its own platform: its digest,
#     its files, a binary for TARGET's CPU, no library beyond the platform's own (Linux: glibc ≤ $glibc_max; macOS: system
#     dylibs, minimum macOS ≤ $macos_min; Windows: DLLs that ship with Windows), `fvtrace --version`
#     = VERSION, `fvtrace check --strict` on the synthetic study.
# VERSION = Fvtrace/Version.lean's; DIST defaults to dist/. Floors = the measured release builds.
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$root"

glibc_max=2.17
macos_min=15.0
# Each file under licenses/ + words that its own text alone holds (`check` demands both).
license_texts='lean|Apache License 2.0 (Apache)
lean-toolchain|The GNU MP library is distributed under the GNU LGPL license v3
gpl-3.0|GNU GENERAL PUBLIC LICENSE
libuv|libuv
hacl-star|Copyright {yyyy} {name of copyright owner}
hacl-star-mit|HACL* Contributors
mimalloc|Daan Leijen
emscripten|Emscripten
musl|Rich Felker'

die() {
    printf 'release: %s\n' "$*" >&2
    exit 1
}

# shellcheck source=tools/lib.sh
source "$root/tools/lib.sh"

# `a` ≤ `b` for dotted versions.
version_le() { [[ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -1)" == "$1" ]]; }

archive_of() { if [[ "$1" == windows-* ]]; then printf 'fvtrace-%s-%s.zip' "$2" "$1"; else printf 'fvtrace-%s-%s.tar.gz' "$2" "$1"; fi; }

# The Emscripten that built the embedded page engine: the tree the build names after the host's
# pinned emsdk line (FvtraceWasm.Build.emsdk); a warm cache keeps earlier pins' trees beside it.
pinned_emscripten() {
    local plat dir
    plat="$(host_platform)" || exit 1
    dir="$(awk -v p="$plat" '$1 == "emsdk" && $3 == p { print "emsdk-" $2 "-" p "-" substr($4, 1, 16) }' tools/wasm.lock)"
    [[ -n "$dir" ]] || die "tools/wasm.lock pins no Emscripten for $plat"
    [[ -d ".lake/build/wasm/$dir/install/emscripten" ]] || die "no .lake/build/wasm/$dir: run lake build first"
    printf '%s' ".lake/build/wasm/$dir/install/emscripten"
}

package() {
    local target="$1" dist="${DIST:-dist}" version name stage exe=fvtrace prefix archive em
    version="$(fvtrace_version)"
    [[ -n "$version" ]] || die "no version in Fvtrace/Version.lean"
    [[ "$target" == windows-* ]] && exe=fvtrace.exe
    name="fvtrace-$version-$target"
    stage="$dist/$name"
    rm -rf "$stage" && mkdir -p "$stage/licenses"
    cp ".lake/build/bin/$exe" LICENSE README.md "$stage/"
    sed "s/@VERSION@/$version/" tools/release/NOTICES.md >"$stage/NOTICES.md"
    prefix="$(lean --print-prefix)"
    cp "$prefix/LICENSE" "$stage/licenses/lean.txt"
    cp "$prefix/LICENSES" "$stage/licenses/lean-toolchain.txt"
    # GMP's LGPL v3 adds its terms to the GPL v3 + asks for a copy of both; Lean's file holds the first.
    cp tools/release/gpl-3.0.txt "$stage/licenses/gpl-3.0.txt"
    cp c/hacl/LICENSE "$stage/licenses/hacl-star.txt"
    # The one HACL* file compiled in carries its own notice.
    awk '/^ \*\/$/ { exit } { sub(/^\/\* /, ""); sub(/^ \* ?/, ""); print }' c/hacl/Hacl_Hash_SHA2.c \
        >"$stage/licenses/hacl-star-mit.txt"
    cp tools/release/libuv.txt "$stage/licenses/libuv.txt"
    em="$(pinned_emscripten)"
    cp "$em/LICENSE" "$stage/licenses/emscripten.txt"
    cp "$em/system/lib/libc/musl/COPYRIGHT" "$stage/licenses/musl.txt"
    cp "$em/system/lib/mimalloc/LICENSE" "$stage/licenses/mimalloc.txt"
    # The builder's umask would reach the user's extracted files.
    chmod -R u=rwX,go=rX "$stage"
    archive="$(archive_of "$target" "$version")"
    rm -f "$dist/$archive"
    # COPYFILE_DISABLE: macOS tar would add AppleDouble `._*` entries for extended attributes.
    if [[ "$archive" == *.zip ]]; then
        (cd "$dist" && python -m zipfile -c "$archive" "$name")
    else
        (cd "$dist" && COPYFILE_DISABLE=1 tar -czf "$archive" "$name")
    fi
    rm -rf "$stage"
    printf '%s  %s\n' "$(sha256 "$dist/$archive")" "$archive" >"$dist/$archive.sha256"
    printf 'release: %s/%s\n' "$dist" "$archive"
    check "$dist" "$target" "$version"
}

# `library_list COMMAND...` = the libraries that its output names, one per line. A binary's inspector
# that fails or names none has read nothing, so it never counts as "no library beyond the platform's".
library_list() {
    local out
    if ! out="$("$@" | tr -d '\r' | sed -n -e 's/^ *NEEDED *//p' -e 's/^[[:space:]]*DLL Name: //p' \
        -e 's/^[[:space:]]*\(.*\) (compatibility version .*$/\1/p')" || [[ -z "$out" ]]; then
        die "cannot read the libraries that fvtrace needs ($1)"
    fi
    printf '%s\n' "$out"
}

# The binary's CPU + format, as each platform's own inspector names them, = the target's.
check_machine() {
    local bin="$1" want="$2" got
    shift 2
    got="$("$@" "$bin" | tr -d '\r' | sed -n -e 's/^.*file format //p' -e '/^arm64$/p')" || got=""
    [[ "$got" == "$want" ]] || die "fvtrace is a program for \"$got\", not $want"
}

# Linux: every needed library = glibc's own; the newest glibc symbol version ≤ the floor.
floor_linux() {
    local bin="$1" lib libs newest
    libs="$(library_list objdump -p "$bin")"
    while read -r lib; do
        case "$lib" in
        libc.so.6 | libm.so.6 | libpthread.so.0 | libdl.so.2 | librt.so.1 | ld-linux-*.so.*) ;;
        *) die "fvtrace needs $lib, which is not part of glibc" ;;
        esac
    done <<<"$libs"
    newest="$(objdump -T "$bin" | grep -o 'GLIBC_[0-9.]*' | sed 's/GLIBC_//' | sort -Vu | tail -1)"
    [[ -n "$newest" ]] || die "fvtrace names no glibc version"
    version_le "$newest" "$glibc_max" || die "fvtrace needs GLIBC_$newest, newer than the floor $glibc_max"
    printf 'release: glibc ≤ %s (floor %s)\n' "$newest" "$glibc_max"
}

# macOS: dylibs from the system alone; the minimum macOS ≤ the floor.
floor_macos() {
    local bin="$1" lib libs minos
    libs="$(library_list otool -L "$bin")"
    while read -r lib; do
        case "$lib" in
        /usr/lib/* | /System/Library/*) ;;
        *) die "fvtrace needs $lib, which is not part of macOS" ;;
        esac
    done <<<"$libs"
    minos="$(otool -l "$bin" | awk '/LC_BUILD_VERSION/ { b = 1 } b && $1 == "minos" { print $2; exit }')"
    [[ -n "$minos" ]] || die "fvtrace names no minimum macOS (LC_BUILD_VERSION)"
    version_le "$minos" "$macos_min" || die "fvtrace needs macOS $minos, newer than the floor $macos_min"
    printf 'release: macOS at least %s (floor %s)\n' "$minos" "$macos_min"
}

# Windows: every DLL ships with Windows (an API set, or a file in System32). A runner has MinGW on
# PATH, so a run alone would not show a missing libwinpthread or libgcc.
floor_windows() {
    local bin="$1" dll dlls
    dlls="$(library_list objdump -p "$bin" | tr '[:upper:]' '[:lower:]')"
    while read -r dll; do
        case "$dll" in
        api-ms-win-* | ext-ms-*) ;;
        *) [[ -f "/c/Windows/System32/$dll" ]] || die "fvtrace needs $dll, which does not ship with Windows" ;;
        esac
    done <<<"$dlls"
    printf 'release: system DLLs alone: %s\n' "$(paste -sd' ' - <<<"$dlls")"
}

check() (
    local dir="$1" target="$2" version="$3" archive name want file tmp out home f words
    local run=()
    archive="$(archive_of "$target" "$version")"
    name="${archive%.zip}"
    name="${name%.tar.gz}"
    [[ -f "$dir/$archive" ]] || die "no $archive in $dir"
    [[ -f "$dir/$archive.sha256" ]] || die "no $archive.sha256 in $dir"
    read -r want file <"$dir/$archive.sha256"
    [[ "$file" == "$archive" ]] || die "$archive.sha256 names $file"
    [[ "$(sha256 "$dir/$archive")" == "$want" ]] || die "$archive: sha256 differs from $archive.sha256"
    # Absolute: the run below starts in another folder, where a relative TMPDIR names nothing.
    tmp="$(cd -- "$(mktemp -d)" && pwd)"
    trap 'rm -rf -- "$tmp"' EXIT
    if [[ "$archive" == *.zip ]]; then
        python -m zipfile -e "$dir/$archive" "$tmp"
    else
        tar -xzf "$dir/$archive" -C "$tmp"
    fi
    local bin="$tmp/$name/fvtrace"
    has_text() { [[ -f "$1" && ! -L "$1" && -s "$1" ]]; }
    for f in LICENSE README.md NOTICES.md; do
        has_text "$tmp/$name/$f" || die "$archive lacks $f"
    done
    while IFS='|' read -r f words; do
        f="licenses/$f.txt"
        has_text "$tmp/$name/$f" || die "$archive lacks $f"
        [[ "$(cd "$tmp/$name" && grep -lF -- "$words" licenses/*)" == "$f" ]] ||
            die "$archive: $f is not the one license text with \"$words\""
        grep -qF -- "\`$f\`" "$tmp/$name/NOTICES.md" || die "$archive: NOTICES.md does not name $f"
    done <<<"$license_texts"
    case "$target" in
    linux-x86_64)
        check_machine "$bin" elf64-x86-64 objdump -f
        floor_linux "$bin"
        ;;
    linux-arm64)
        check_machine "$bin" elf64-littleaarch64 objdump -f
        floor_linux "$bin"
        ;;
    macos-arm64)
        check_machine "$bin" arm64 lipo -archs
        floor_macos "$bin"
        ;;
    windows-x86_64)
        bin="$bin.exe"
        check_machine "$bin" pei-x86-64 objdump -f
        floor_windows "$bin"
        # Windows' own folders alone: a DLL found through MinGW's would hide a missing one.
        run=(env PATH="/c/Windows/System32:/c/Windows")
        ;;
    *) die "unknown target $target" ;;
    esac
    [[ -x "$bin" ]] || die "$archive: fvtrace is not executable"
    out="$(${run[@]+"${run[@]}"} "$bin" --version | tr -d '\r')"
    [[ "$out" == "fvtrace $version" ]] || die "fvtrace --version printed \"$out\", not \"fvtrace $version\""
    home="$tmp/home"
    command -v cygpath >/dev/null && home="$(cygpath -w "$home")"
    (cd examples/synthetic/project &&
        FVTRACE_HOME="$home" ${run[@]+"${run[@]}"} "$bin" check --strict --trace ../trace.json) ||
        die "fvtrace check --strict failed on examples/synthetic"
    printf 'release: %s passed\n' "$archive"
)

if [[ "${1:-}" == package && $# -eq 2 ]]; then
    package "$2"
elif [[ "${1:-}" == check && $# -eq 4 ]]; then
    check "$2" "$3" "$4"
else
    die "usage: tools/release.sh package TARGET | check DIR TARGET VERSION"
fi
