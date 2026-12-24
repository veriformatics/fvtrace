#!/usr/bin/env bash
# The one gate command: a human, an agent and CI run exactly this, so one result is one claim.
# Stages run to completion after a failure (no `set -e`), so one run reports every problem; each
# prints `<stage> rc=N <s>s`, the run closes on `gate rc=N <s>s`.
# Usage: tools/gate.sh [--shard NAME] — no argument = every stage; a shard = its stages alone
# (CI runs one job per shard, see STAGES).
set -uo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$root" || exit 1
export PATH="$root/.tools/bin:$root/node_modules/.bin:$PATH"
# shellcheck source=tools/lean-env.sh
source "$root/tools/lean-env.sh"
# shellcheck source=tools/lib.sh
source "$root/tools/lib.sh"
# Switches that narrow a suite, point it at a planted file (a mutation run's focus, a probe) or color
# the report that `node_tests` reads: an inherited one would let a stage pass over tests it never ran,
# or fail over tests that passed.
unset FVTRACE_TEST_AREAS FVTRACE_ENGINE_SEED FVTRACE_PALETTE_CSS FVTRACE_RENOVATE_JSON \
    FVTRACE_SKILL_MD FVTRACE_SMOKE_BIN NODE_OPTIONS FORCE_COLOR

failed=()

stamp() { printf '%s' "${EPOCHREALTIME//[!0-9]/}"; }
elapsed() {
    local us=$(($(stamp) - $1))
    printf '%d.%d' $((us / 1000000)) $((us / 100000 % 10))
}

# Step ledger: the record of which stages catch defects for their wall-clock. One TSV row per
# stage per run + the run's total: date · tree (the working tree's content; = `HEAD^{tree}` when
# clean) · run (`gate[:<shard>]` | `fast` | `ci:<run id>`) · step · seconds · verdict (`green` |
# `red`); tools/gate-ledger.sh lists + classifies reds. GATE_LEDGER = another file, empty = none.
ledger="${GATE_LEDGER-$root/.gate/ledger.tsv}"
ledger_run=""

# Stages run before a run begins (probes) write no rows.
ledger_begin() {
    local idx
    ledger_run="$1"
    ledger_date="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    idx="$(mktemp)"
    # A copy of the index keeps its stat cache, so only changed files are hashed (about 0.05 s).
    ledger_tree="$({ cp -- "$(git rev-parse --git-path index)" "$idx" &&
        GIT_INDEX_FILE="$idx" git add -A && GIT_INDEX_FILE="$idx" git write-tree; } 2>/dev/null)" ||
        ledger_tree=-
    rm -f -- "$idx"
}

# ledger_add <step> <seconds> <rc>: a row that cannot be written is reported, never a verdict.
ledger_add() {
    [[ -n "$ledger_run" && -n "$ledger" ]] || return 0
    local verdict=green
    [[ $3 -eq 0 ]] || verdict=red
    { mkdir -p -- "$(dirname -- "$ledger")" &&
        printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$ledger_date" "$ledger_tree" "$ledger_run" "$1" "$2" \
            "$verdict" >>"$ledger"; } 2>/dev/null ||
        printf 'ledger: cannot append to %s\n' "$ledger" >&2
}

stage() {
    local name="$1" start rc secs
    shift
    start="$(stamp)"
    printf '\n=== %s ===\n' "$name"
    "$@"
    rc=$?
    secs="$(elapsed "$start")"
    printf '%s rc=%d %ss\n' "$name" "$rc" "$secs"
    ledger_add "$name" "$secs" "$rc"
    [[ $rc -eq 0 ]] || failed+=("$name")
    return 0
}

# Stage · CI shards. A full run takes every stage in this order, each running the function of its
# name (`-` → `_`). CI runs one job per shard (gate.yml matrix), each on a fresh checkout, so a
# shard whose stages read the build lists lean-build too; `fanout` holds the matrix = these shards.
STAGES='
tools       checks
lean-style  checks
lean-build  lean e2e
lean-test   lean
lean-pure   lean
c-abi       lean
cli         lean
examples    lean
engine      lean
fuzz        lean
trust       lean
c-analyze   checks
vendor      checks
js-format   checks
js-lint     checks
js-types    checks
js-test     checks
e2e         e2e
audit       checks
secrets     checks
workflows   checks
fanout      checks
spec        checks
filler      checks
shell       checks
meta        checks
'

# Read-only checks that need neither the build nor the fetched tools: they run side by side (the full
# gate + the fast gate), each log printed whole, in this order, with its own wall-clock.
TOGETHER='lean-style js-format js-lint js-types js-test fanout spec filler meta'
together_log=""
together_pids=()
together_names=()
# Starts the named stages in the background (their rows + verdicts come from `together_finish`).
together_start() {
    local i
    together_log="$(mktemp -d)"
    together_names=("$@")
    together_pids=()
    for i in "${!together_names[@]}"; do
        (
            t0="$(stamp)"
            "${together_names[$i]//-/_}" >"$together_log/$i" 2>&1
            rc=$?
            elapsed "$t0" >"$together_log/$i.time"
            exit $rc
        ) &
        together_pids+=($!)
    done
}
# Waits for them; prints each log + `<stage> rc=N <s>s`; one writer adds every ledger row (rows from
# parallel subshells could interleave).
together_finish() {
    local i rc secs
    for i in "${!together_names[@]}"; do
        wait "${together_pids[$i]}"
        rc=$?
        secs="$(cat "$together_log/$i.time")"
        printf '\n=== %s ===\n' "${together_names[$i]}"
        cat "$together_log/$i"
        printf '%s rc=%d %ss\n' "${together_names[$i]}" "$rc" "$secs"
        ledger_add "${together_names[$i]}" "$secs" "$rc"
        [[ $rc -eq 0 ]] || failed+=("${together_names[$i]}")
    done
    rm -rf "$together_log"
}

# Every stage STAGES names, in order.
stage_names() { awk 'NF { print $1 }' <<<"$STAGES"; }

# Every shard STAGES names, once each, in first-use order.
shard_names() { awk 'NF { for (i = 2; i <= NF; i++) if (!seen[$i]++) print $i }' <<<"$STAGES"; }

tools() { bash tools/fetch-tools.sh && tools_local; }

# The Node that runs the suites, linters + type checks = .node-version's, as CI installs it: each stage
# that runs one opens with this, as the Lean stages do with `lean_pinned`.
node_pinned() {
    local want have
    want="$(tr -d '[:space:]' <.node-version)"
    have="$(node --version 2>/dev/null)"
    [[ -n "$want" && "$have" == "v$want" ]] && return 0
    printf 'node: %s is Node %s, .node-version pins %s\n' "$(command -v node || printf 'PATH has none, so it')" \
        "${have:-?}" "${want:-?}" >&2
    return 1
}

# tools_local [name...]: each named tool (default: every name tools/tools.lock pins) resolves to
# .tools/bin. A scanner stage opens with it, since a red `tools` stops no later stage + a missing
# pin would run the host's copy.
tools_local() {
    local rc=0 name found names=("$@")
    [[ ${#names[@]} -gt 0 ]] ||
        mapfile -t names < <(awk 'NF && $1 !~ /^#/ { print $1 }' tools/tools.lock | sort -u)
    for name in "${names[@]}"; do
        found="$(command -v "$name" || true)"
        if [[ "$found" != "$root/.tools/bin/$name" ]]; then
            printf 'tools: %s resolves to "%s", not %s\n' "$name" "$found" "$root/.tools/bin/$name" >&2
            rc=1
        fi
    done
    return $rc
}

# The Lean toolchain ships no formatter; this holds the mechanical layout rules.
lean_style() { bash tools/lean-style.sh; }

# Builds every target (library, shipped binary, tests, trust audit, the exported page's
# WebAssembly engine + its build tool); every proof is kernel-checked here, and `warningAsError`
# turns lints + deprecations into failures. The engine's first build per toolchain fetches
# Emscripten + generates Init's C (minutes); later builds reuse both and recompile what changed.
lean_build() {
    lean_pinned || return 1
    lake build Fvtrace fvtrace «fvtrace-tests» «fvtrace-trust» «fvtrace-wasm» FvtraceEngine «fvtrace-fuzz»
}

lean_test() { lean_pinned && lake test; }

# The FFI-free suites interpreted, as the mutation tool runs them (an FFI call there aborts it).
lean_pure() { lean_pinned && lake env lean --run TestPure.lean; }

# Each C function that two sources name (the FFI shims, the page engine bridge, the fuzz driver |
# Lean's generated C) has one type in both: each pair compiles as one translation unit, since a
# linker compares names alone, so a changed calling convention (Lean dropped the `IO` world
# argument) would otherwise run as undefined behavior. The fuzz driver calls another function per
# target (`tools/fuzz.sh targets`; page = the bridge's).
c_abi() {
    local rc=0 first second define found targets ir=.lake/build/ir inc
    lean_pinned && targets="$(bash tools/fuzz.sh targets)" || return 1
    inc=(-I"$(lean --print-prefix)/include" -Ic/hacl -Ic/hacl/include -DKRML_VERIFIED_UINT128)
    while read -r first second define; do
        found="$(cc -fsyntax-only -w "${inc[@]}" "-D$define" -include "$first" "$second" 2>&1)" || {
            printf 'c-abi: %s disagrees with %s\n%s\n' "$first" "$second" "$found" >&2
            rc=1
        }
    done <<EOF
c/fvtrace_digest.c $ir/Fvtrace/Digest.c FVTRACE_ABI
c/fvtrace_files.c $ir/Fvtrace/Replace.c FVTRACE_ABI
c/page_engine.c $ir/Fvtrace/Snapshot.c FVTRACE_ABI
c/page_engine.c tools/fuzz/driver.c FVTRACE_FUZZ_PAGE
$(grep -vx page <<<"$targets" | sed "s|^|tools/fuzz/driver.c $ir/FvtraceFuzz.c FVTRACE_FUZZ_TARGET=|")
EOF
    return $rc
}

cli() { bash tests/cli/smoke.sh; }

# README's self-trace paragraph states its verdict counts in words (examples.md); the engine's
# counts decide them, and the paragraph covers every claim.
readme_verdicts() {
    local counts="$1" rc=0 n verdict want stated=0 total
    local -A number=([One]=1 [Two]=2 [Three]=3 [Four]=4 [Five]=5 [Six]=6 [Seven]=7 [Eight]=8
        [Nine]=9 [Ten]=10 [Eleven]=11 [Twelve]=12)
    local -A state=(["Fully supported"]=can [Conditional]=conditional
        ["Pending verification"]=open ["Claim not possible"]=cannot)
    while IFS='|' read -r n verdict; do
        want="$(jq -r --arg k "${state[$verdict]}" '.[$k]' <<<"$counts")"
        if [[ "${number[$n]:-}" != "$want" ]]; then
            printf 'examples: README says %s claims read %s; the self-trace has %s\n' "$n" "$verdict" "$want" >&2
            rc=1
        fi
        stated=$((stated + want))
    done < <(awk '/applies fvTrace to itself/ { on = 1 } on && /^$/ { exit } on' README.md | tr '\n' ' ' |
        grep -oE '[A-Z][a-z]+ (of its )?claims read \*\*(Fully supported|Conditional|Pending verification|Claim not possible)\*\*' |
        sed -E 's/^([A-Za-z]+) .*\*\*(.*)\*\*$/\1|\2/')
    total="$(jq '[.[]] | add' <<<"$counts")"
    if [[ "$stated" != "$total" ]]; then
        printf 'examples: README states verdicts for %s of the self-trace'"'"'s %s claims\n' "$stated" "$total" >&2
        rc=1
    fi
    return $rc
}

# fvTrace's own trace + the synthetic study: valid, every warning waived, every pin current. A changed
# file that the self-trace names (a proof, a spec, a test) fails until it is re-pinned.
examples() {
    local rc=0 home counts project trace bin="$root/.lake/build/bin/fvtrace"
    home="$(mktemp -d)"
    while read -r project trace; do
        FVTRACE_HOME="$home" "$bin" check --strict --trace "$trace" --project "$project" || rc=1
        # `check` reads the receipts of verified facts alone; a re-pinned copy equals the trace only
        # while every pin is current, a tested fact's too.
        cp -- "$trace" "$home/pinned.json"
        if ! { FVTRACE_HOME="$home" "$bin" pin --trace "$home/pinned.json" --project "$project" >/dev/null &&
            diff -u -- "$trace" "$home/pinned.json" >&2; }; then
            printf 'examples: %s pins another version of a file that it names (examples.md: re-pin)\n' "$trace" >&2
            rc=1
        fi
    done <<'EOF'
. examples/fvtrace/trace.json
examples/synthetic/project examples/synthetic/trace.json
EOF
    counts="$(FVTRACE_HOME="$home" "$bin" claims --json --trace examples/fvtrace/trace.json --project . |
        jq -c .counts)" && readme_verdicts "$counts" || rc=1
    rm -rf "$home"
    return $rc
}

# The exported page's engine (WebAssembly, run by the page's loader) answers every differential
# case byte for byte as the native engine does (`kernel.md` E-wasm); Chromium = e2e engine.spec.js.
# `node --test` over folders, each holding a `*.test.mjs` (an emptied folder would run nothing and
# read green). Green = every test ran: node exits 0 over skipped + todo tests, and counts a file
# that registers none (or whose names a filter leaves out) as one passed test named by its path.
node_tests() {
    local d
    node_pinned || return 1
    for d in "$@"; do
        compgen -G "$d*.test.mjs" >/dev/null || { printf 'no test file in %s\n' "$d" >&2; return 1; }
    done
    local out rc
    out="$(node --test "$@" 2>&1)"
    rc=$?
    printf '%s\n' "$out"
    if [[ "$(grep -cE '^ℹ (skipped|todo|cancelled) 0$' <<<"$out")" -ne 3 ]]; then
        printf 'node_tests: a test was skipped, left to do or cancelled\n' >&2
        rc=1
    fi
    if grep -E '^✔ .*\.test\.[cm]?js \(' <<<"$out" >&2; then
        printf 'node_tests: a file ran no test\n' >&2
        rc=1
    fi
    # ops.md: a suite names its three slowest parts (top-level tests, by their reported time; the
    # report repeats a failed one).
    sed -nE 's/^[✔✖] (.+) \(([0-9.]+)ms\)$/\2\t\1/p' <<<"$out" | awk '!seen[$0]++' |
        sort -t$'\t' -k1,1 -rn | head -3 | awk -F'\t' '{ printf "%s%s %.0f ms", (NR > 1 ? ", " : "slowest: "), $2, $1 } END { if (NR) print "" }'
    return "$rc"
}

engine() { node_tests tests/engine/; }

# The fuzz targets (FvtraceFuzz.lean) on the committed seed corpus + every pinned crash input
# (tests/fuzz/<target>/), unsanitized + without libFuzzer: the same Lean code the campaigns
# (tools/fuzz.sh; scheduled CI fuzz.yml) drive. A panic aborts the replay (LEAN_ABORT_ON_PANIC).
# The campaigns' targets (tools/fuzz.sh; its list = fuzz.yml's by `fanout`) = the replay's.
fuzz() {
    local out rc
    out="$(LEAN_ABORT_ON_PANIC=1 .lake/build/bin/fvtrace-fuzz replay tests/fuzz 2>&1)"
    rc=$?
    printf '%s\n' "$out"
    if ! diff <(bash tools/fuzz.sh targets | sort) \
        <(sed -n 's/^fuzz-replay \([^:]*\):.*/\1/p' <<<"$out" | sort -u) >&2; then
        printf 'fuzz: tools/fuzz.sh lists other targets than the replay\n' >&2
        rc=1
    fi
    return $rc
}

# What the engine stage reads, by name + content: the page's engine, its loader + worker, the native
# binaries it is compared with, its tests, their traces + pinned projects, the page target's fuzz
# inputs, the published schema, Node's version, the locked packages. The fast gate skips the stage while this key equals
# its last pass's; the full gate always runs it. An input that cannot be read → no key (rc 1), so
# nothing is skipped.
engine_key() {
    local files=() sums
    listed files git ls-files -z -co --exclude-standard -- web/engine.js web/worker.js \
        tests/engine tests/fixtures tests/fuzz/page examples schema .node-version package.json \
        pnpm-lock.yaml || return 1
    [[ ${#files[@]} -gt 0 ]] || return 1
    sums="$(sha256sum -- "${files[@]}" .lake/build/wasm/engine.b64 .lake/build/bin/fvtrace \
        .lake/build/bin/fvtrace-tests)" || return 1
    sha256sum <<<"$sums" | cut -d' ' -f1
}

# Claims ↔ proofs ↔ axioms ↔ escape hatches, then every proof's closure replayed through the
# independent kernels bundled with Lean (`lake check --paranoid`).
trust() { lean_pinned && bash tools/trust.sh; }

# NUL-separated: git quotes a name outside ASCII on its line output, and the tool then finds no file.
prettier_files() {
    git ls-files -z -co --exclude-standard -- '*.js' '*.mjs' 'web/*' 'tests/schema/*' 'tests/e2e/*' \
        'schema/*' '.github/*' ':(top,glob)*.json' ':(top,glob).*.json' ':!lake-manifest.json'
}

js_format() { node_pinned && prettier_files | xargs -0 prettier --check; }

js_lint() {
    local rc=0
    node_pinned || return 1
    oxlint --type-aware --deny-warnings web tests tools ./*.mjs || rc=1
    stylelint 'web/**/*.css' || rc=1
    html-validate web || rc=1
    return $rc
}

js_types() {
    local rc=0 p
    node_pinned || return 1
    for p in . web tests/e2e; do tsc -p "$p" || rc=1; done
    return $rc
}

# The FFI shims + the page engine's C bridge under clang's static analyzer, findings as errors
# (HACL* itself is verified upstream and compiled verbatim; `vendor` holds it byte-equal to the
# pinned release).
c_analyze() {
    local rc=0 src
    lean_pinned || return 1
    clang --analyze -Xclang -analyzer-werror -I"$(lean --print-prefix)/include" -Ic/hacl \
        -Ic/hacl/include -DKRML_VERIFIED_UINT128 c/fvtrace_digest.c -o /dev/null || rc=1
    for src in c/fvtrace_files.c c/page_engine.c; do
        clang --analyze -Xclang -analyzer-werror -I"$(lean --print-prefix)/include" "$src" \
            -o /dev/null || rc=1
    done
    return $rc
}

vendor() {
    local rc=0
    bash tools/vendor-hacl.sh --verify || rc=1
    bash tools/vendor-fvdep.sh --verify || rc=1
    return $rc
}

# The JSON Schema agrees with the decoder on tests/schema/cases/ (Tests/Schema.lean = other half);
# the GUI palette meets contrast + color-vision floors (tests/palette/); Renovate's regex managers
# extract the dependencies of their files (tests/renovate/); release.yml's archive guard refuses a
# set of files other than the release's (tests/release/).
js_test() { node_tests tests/schema/ tests/palette/ tests/deps/ tests/renovate/ tests/release/ tests/skill/; }

e2e() { node_pinned && playwright test; }

# Decides `pnpm audit --json` output: any advisory fails; split out so tools/gate-probe.sh can feed
# it a planted report. A missing `advisories` object (registry error) fails.
audit_policy() {
    local found
    found="$(jq -r '
        if (.advisories | type) != "object" then "no advisory report (registry error?)"
        else .advisories[]
            | "\(.github_advisory_id) \(.severity) \(.module_name) \(.vulnerable_versions)"
        end')" || {
        printf 'audit: unreadable advisory report\n' >&2
        return 1
    }
    if [[ -n "$found" ]]; then
        printf 'audit: %s\n' "$found" >&2
        return 1
    fi
    printf 'audit: no advisories\n'
}

# Lean code carries no third-party package (asserted on the manifest); fvdep has retracted none of the
# specifications in vendor/fvdep; the JS dev tree is audited against the npm advisory database.
audit() {
    local rc=0
    if [[ "$(jq '.packages | length' lake-manifest.json)" != 0 ]]; then
        printf 'audit: lake-manifest.json lists Lake packages; audit them before adding\n' >&2
        rc=1
    fi
    bash tools/vendor-fvdep.sh --retracted || rc=1
    { pnpm audit --json || true; } | audit_policy || rc=1
    return $rc
}

# History (merge commits' patches too: a secret added while resolving a merge sits in no other) +
# every tracked or untracked-unignored file. No network: the two `=false` flags override
# BETTERLEAKS_VALIDATE | BETTERLEAKS_ANALYZE, under which a found credential is sent to its provider.
secrets() {
    local rc=0 scan=(--no-banner --redact --validate=false --analyze=false)
    tools_local betterleaks || return 1
    betterleaks git "${scan[@]}" --include=merges . || rc=1
    git ls-files -co --exclude-standard -z | xargs -0 -r betterleaks fs "${scan[@]}" || rc=1
    return $rc
}

workflows() {
    local rc=0
    tools_local zizmor actionlint || return 1
    zizmor --no-progress .github/ || rc=1
    actionlint || rc=1
    return $rc
}

# CI runs the gate as one job per gate.yml matrix shard: a stage without a shard would pass a local
# run and never run in CI. The workflows' own wiring (the matrix = these shards, each job its shard's
# stages, the page engine's prerequisites on every shard that builds, caches, release + fuzz targets)
# = tools/workflow-lint.mjs on the parsed YAML.
fanout() {
    local rc=0
    node_pinned || return 1
    awk 'NF == 1 { print "fanout: stage " $1 " has no CI shard"; bad = 1 } END { exit bad }' \
        <<<"$STAGES" >&2 || rc=1
    node tools/workflow-lint.mjs "$(shard_names | paste -sd, -)" \
        "$(awk '$1 == "lean-build" { for (i = 2; i <= NF; i++) print $i }' <<<"$STAGES" | paste -sd, -)" || rc=1
    return $rc
}

# The spec's shape (spec-lint = the shared template's copy) + the repo's own instruction + state
# files (tools/meta-lint.mjs: rule frontmatter + globs, Artifacts paths, deferred acceptance,
# retired prototypes).
spec() {
    local rc=0
    node_pinned || return 1
    sh .agent/spec-lint .agent/spec.md || rc=1
    node tools/meta-lint.mjs || rc=1
    return $rc
}

# CLAUDE.md Authoring's filler words, cut from the human-facing text outside the GUI: README,
# SECURITY, the skill, the CLI's help + messages (the Lean sources). GUI copy = review judgment.
filler() {
    local hits rc
    hits="$(git grep --untracked -n -i -w -E 'simply|robust(ly)?|seamless(ly)?|leverag(e|es|ed|ing)' -- \
        README.md SECURITY.md skill Fvtrace Main.lean)"
    rc=$?
    [[ $rc -eq 1 ]] && return 0
    [[ $rc -eq 0 ]] || { printf 'filler: git grep failed (rc %d)\n' "$rc" >&2; return 1; }
    printf 'filler: words that human-facing text cuts (CLAUDE.md Authoring):\n%s\n' "$hits" >&2
    return 1
}

# Every shell script under the pinned ShellCheck (tools/tools.lock; after `tools` fetched it, so
# outside TOGETHER): `*.sh` + each other file whose shebang names sh or bash (`.agent/spec-lint`).
shell_files() {
    git ls-files -z -co --exclude-standard -- '*.sh' &&
        git ls-files -z -co --exclude-standard -- ':!*.sh' | xargs -0 awk 'FNR == 1 {
            if (/^#!(\/usr)?\/bin\/(env +)?(ba)?sh([ \t]|$)/) printf "%s%c", FILENAME, 0
            nextfile }'
}

shell() {
    local files=()
    tools_local shellcheck && listed files shell_files || return 1
    [[ ${#files[@]} -gt 0 ]] || { printf 'shell: no script selected\n' >&2; return 1; }
    shellcheck -- "${files[@]}"
}

# The version lives in two places Lake + the binary each read.
# One version in Fvtrace/Version.lean + lakefile.lean; README Install's floors = the ones
# tools/release.sh checks (release.md: moved together).
meta() {
    local lean lake glibc macos v rc=0
    lean="$(fvtrace_version)"
    lake="$(sed -n 's/^  version := v!"\(.*\)"$/\1/p' lakefile.lean)"
    if [[ -z "$lean" || "$lean" != "$lake" ]]; then
        printf 'meta: Fvtrace/Version.lean version "%s" != lakefile.lean version "%s"\n' "$lean" "$lake" >&2
        rc=1
    fi
    glibc="$(sed -n 's/^glibc_max=//p' tools/release.sh)"
    macos="$(sed -n 's/^macos_min=//p' tools/release.sh)"
    while read -r v; do
        [[ "$v" == "$glibc" ]] || {
            printf 'meta: README promises glibc %s; tools/release.sh checks %s\n' "$v" "$glibc" >&2
            rc=1
        }
    done < <(grep -oE 'with glibc [0-9.]+ or later' README.md | cut -d' ' -f3)
    while read -r v; do
        [[ "$v" == "${macos%.0}" ]] || {
            printf 'meta: README promises macOS %s; tools/release.sh checks %s\n' "$v" "$macos" >&2
            rc=1
        }
    done < <(grep -oE 'macOS [0-9.]+ or later' README.md | cut -d' ' -f2)
    if [[ "$(grep -cE 'with glibc [0-9.]+ or later|macOS [0-9.]+ or later' README.md)" -ne 3 ]]; then
        printf 'meta: README Install names 3 floors (2 glibc, 1 macOS)\n' >&2
        rc=1
    fi
    return $rc
}

# Untracked files outside .gitignore, sorted by byte (as `comm` below reads them on every coreutils).
untracked() { git ls-files --others --exclude-standard | LC_ALL=C sort; }

# A gate run leaves no untracked, unignored file: each new one = an output .gitignore lacks, or a
# stage that no longer cleans up after itself. $1 = `untracked` before the run.
leftovers() {
    local new now
    now="$(untracked)" || { printf 'leftovers: git cannot list the untracked files\n' >&2; return 1; }
    new="$(LC_ALL=C comm -13 <(printf '%s\n' "$1") <(printf '%s\n' "$now"))" || return 1
    [[ -z "$new" ]] && return 0
    printf 'leftovers: the run left files that are neither tracked nor ignored:\n%s\n' "$new" >&2
    return 1
}

main() {
    local start shard="" rows row name shards secs before
    if [[ $# -gt 0 ]]; then
        # Whole names, compared one by one: a line feed in the argument would read as several patterns.
        if [[ $# -eq 2 && "$1" == --shard ]]; then
            for name in $(shard_names); do [[ "$2" != "$name" ]] || shard="$name"; done
        fi
        if [[ -z "$shard" ]]; then
            printf 'usage: tools/gate.sh [--shard %s]\n' "$(shard_names | paste -sd'|' -)" >&2
            exit 2
        fi
    fi
    start="$(stamp)"
    before="$(untracked)" || { printf 'gate: git cannot list the untracked files\n' >&2; exit 1; }
    ledger_begin "gate${shard:+:$shard}"
    # An array, not a `while read` loop: stages keep the caller's stdin.
    mapfile -t rows <<<"$STAGES"
    local picked=() together=()
    for row in "${rows[@]}"; do
        read -r name shards <<<"$row"
        [[ -n "$name" && ( -z "$shard" || " $shards " == *" $shard "* ) ]] || continue
        if [[ " $TOGETHER " == *" $name "* ]]; then together+=("$name"); else picked+=("$name"); fi
    done
    together_start "${together[@]}"
    for name in "${picked[@]}"; do stage "$name" "${name//-/_}"; done
    together_finish
    stage leftovers leftovers "$before"
    printf '\n=== gate%s ===\n' "${shard:+ (shard $shard)}"
    secs="$(elapsed "$start")"
    if [[ ${#failed[@]} -ne 0 ]]; then
        ledger_add gate "$secs" 1
        printf 'FAILED: %s\n' "${failed[*]}"
        printf 'each red before a rerun: bash tools/gate-ledger.sh classify STAGE product|gate|flake|planted\n'
        printf 'gate rc=1 %ss\n' "$secs"
        exit 1
    fi
    ledger_add gate "$secs" 0
    printf 'gate rc=0 %ss\n' "$secs"
}

# Sourcing exposes the stage functions without running the gate (tools/fast-gate.sh, probes).
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
