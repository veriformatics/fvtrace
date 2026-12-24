#!/usr/bin/env bash
# Layout rules for tracked Lean sources (the Lean toolchain ships no formatter): no tabs, no
# trailing whitespace, lines ≤ 100 characters, final newline; + which module may import what (lean.md
# Layout; the other half, no theorem in a Spec module, = the trust audit). Prints `file:line: rule` |
# `file: rule` per finding.
set -uo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$root" || exit 1

# shellcheck source=tools/lib.sh
source tools/lib.sh
files=()
listed files git ls-files -z -co --exclude-standard -- '*.lean' || exit 1
# An empty selection (a moved tree, a broken pattern) would read as clean.
[[ ${#files[@]} -gt 0 ]] || { printf 'lean-style: no Lean file selected\n' >&2; exit 1; }
# shellcheck source=tools/lean-env.sh
source tools/lean-env.sh
lean_pinned || exit 1
# Imports as Lean's own header parser reads them (any spacing, comments between), one line per file.
mapfile -t imports < <(printf '%s\n' "${files[@]}" | lean --deps-json --stdin |
    jq -r '.imports[] | if .errors == [] then [.result.imports[].module] | unique | join(" ") else "!" end')
[[ ${#imports[@]} -eq ${#files[@]} ]] || {
    printf 'lean-style: Lean read the imports of %d of %d files\n' "${#imports[@]}" "${#files[@]}" >&2
    exit 1
}
rc=0
for i in "${!files[@]}"; do
    f="${files[$i]}"
    LC_ALL=C.UTF-8 awk -v f="$f" '
        /\t/ { printf "%s:%d: tab\n", f, FNR; bad = 1 }
        /[ \t]$/ { printf "%s:%d: trailing whitespace\n", f, FNR; bad = 1 }
        length($0) > 100 { printf "%s:%d: line longer than 100 characters\n", f, FNR; bad = 1 }
        END { exit bad }
    ' "$f" || rc=1
    if [[ -s "$f" && "$(tail -c 1 "$f" | od -An -c | tr -d ' ')" != '\n' ]]; then
        printf '%s: no final newline\n' "$f"
        rc=1
    fi
    # Proofs reach no other module than the library's root, so no claim can lean on one; shipped code
    # (all but the audit, the tests, the tools + Lake's file) keeps to Init, Std, its own modules +
    # vendor/fvdep, since `import Lean` links all of Lean.
    for m in ${imports[$i]}; do
        case "$f:$m" in
        *:!) printf '%s: Lean cannot read its imports\n' "$f" ;;
        TrustMain.lean:* | Test*.lean:* | Tests/*:* | lakefile.lean:* | tools/*:*) continue ;;
        FuzzMain.lean:FvtraceFuzz) continue ;;
        *:FvtraceFuzz) printf '%s: imports the fuzz targets, which never ship\n' "$f" ;;
        Fvtrace.lean:Fvtrace.Proofs | Fvtrace/Proofs*:Fvtrace.Proofs*) continue ;;
        *:Fvtrace.Proofs*) printf '%s: imports the proofs (%s)\n' "$f" "$m" ;;
        *:Init | *:Init.* | *:Std | *:Std.* | *:Fvtrace* | *:Fvdep.*) continue ;;
        *) printf '%s: shipped module imports %s\n' "$f" "$m" ;;
        esac
        rc=1
    done
done
exit $rc
