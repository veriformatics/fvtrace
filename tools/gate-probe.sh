#!/usr/bin/env bash
# Positive controls for the purpose-built checks (upstream tools carry their own suites): each
# probe plants one failing input, runs the owning check, and demands a nonzero rc whose output
# names the expected cause. Targets are restored after every probe + on exit, then re-verified by
# sha256. Usage: tools/gate-probe.sh [probe...] (default: all). `git status --porcelain` after a
# run = the restore check.
set -uo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd -- "$root" || exit 1
export PATH="$root/.tools/bin:$root/node_modules/.bin:$PATH"
# shellcheck source=tools/gate.sh
source tools/gate.sh
# shellcheck source=tools/trust.sh
source tools/trust.sh

backup="$(mktemp -d)"
declare -A saved=()
restore() {
    local f
    for f in "${!saved[@]}"; do
        if [[ "${saved[$f]}" == absent ]]; then
            rm -rf -- "$f"
            [[ ! -e "$f" && ! -L "$f" ]]
        else
            # A planted link goes first: cp would write through it.
            if [[ -L "$f" ]]; then rm -- "$f"; fi
            cp --preserve=mode "$backup/$(printf '%s' "$f" | tr '/' '_')" "$f"
            [[ "$(sha256sum "$f" | cut -d' ' -f1)" == "${saved[$f]}" ]]
        fi || {
            printf 'probe: %s did not restore\n' "$f" >&2
            exit 3
        }
    done
    saved=()
}
trap 'restore; rm -rf "$backup"' EXIT
keep() {
    local f="$1"
    if [[ -e "$f" ]]; then
        cp --preserve=mode "$f" "$backup/$(printf '%s' "$f" | tr '/' '_')"
        saved[$f]="$(sha256sum "$f" | cut -d' ' -f1)"
    else
        saved[$f]=absent
    fi
}

passed=0
failures=()
# One probe: runs the command, checks its result against the wanted one, counts it, restores every
# planted target. `pattern` empty = a negative control (the command must pass). rc 126 + 127 = the
# command never ran, so no check fired.
probe() {
    local name="$1" pattern="$2" out rc
    shift 2
    out="$("$@" 2>&1)"
    rc=$?
    if [[ -z $pattern && $rc -eq 0 ]]; then
        printf 'probe %s: passed as expected\n' "$name"
        passed=$((passed + 1))
    elif [[ -n $pattern && $rc -ne 0 && $rc -ne 126 && $rc -ne 127 ]] && grep -q -E -- "$pattern" <<<"$out"; then
        printf 'probe %s: fired (rc=%d)\n' "$name" "$rc"
        passed=$((passed + 1))
    else
        printf 'probe %s: %s (rc=%d)\n%s\n' "$name" \
            "$([[ -z $pattern ]] && echo 'FAILED a valid input' || echo 'DID NOT FIRE')" "$rc" \
            "$(tail -5 <<<"$out")" >&2
        failures+=("$name")
    fi
    restore
}
# expect <probe> <regex> <command...>: the command must fail with output matching regex.
expect() { probe "$@"; }
# allow <probe> <command...>: a negative control; the command must pass.
allow() { probe "$1" "" "${@:2}"; }

# A build failure prints its errors, so a plant that no longer compiles reads as such.
trust_build() { lake build Fvtrace «fvtrace-trust» 2>&1 | grep -E '^error' ; lake exe fvtrace-trust; }
# Fvtrace/Proofs.lean imports the Spec submodules alone; a proof of a claim planted in the
# aggregate Fvtrace/Spec.lean needs that module imported.
plant_import() { sed -i '1i import Fvtrace.Spec' Fvtrace/Proofs.lean; }

probe_lean_style() {
    keep Fvtrace/Version.lean
    printf '\tdef plantedTab : Nat := 0\n' >>Fvtrace/Version.lean
    expect lean-style-tab 'tab$' lean_style
    keep Fvtrace/Version.lean
    printf 'def plantedTrailing : Nat := 0 \n' >>Fvtrace/Version.lean
    expect lean-style-trailing 'trailing whitespace' lean_style
    keep Fvtrace/Version.lean
    printf 'def plantedLong : String := "%s"\n' "$(printf 'x%.0s' {1..90})" >>Fvtrace/Version.lean
    expect lean-style-long 'longer than 100' lean_style
    keep Fvtrace/Version.lean
    printf 'def plantedNoNewline : Nat := 0' >>Fvtrace/Version.lean
    expect lean-style-newline 'no final newline' lean_style
}

# The workflows' wiring (tools/workflow-lint.mjs, run by fanout): one plant per relation. $1 the
# probe, $2 workflow file, $3 sed script, $4 the wanted cause.
workflow_plant() {
    local f=".github/$2"
    keep "$f"
    sed -i -E "$3" "$f"
    if [[ "$(sha256sum "$f" | cut -d' ' -f1)" == "${saved[$f]}" ]]; then
        printf 'probe %s: its plant changed nothing\n' "$1" >&2
        failures+=("$1")
        restore
        return
    fi
    expect "$1" "$4" fanout
}
# shellcheck disable=SC2016 # the workflows' literal expression text
probe_provision() {
    local g=workflows/gate.yml b=workflows/build.yml r=workflows/release.yml f=workflows/fuzz.yml
    local a=actions/page-engine/action.yml
    workflow_plant provision-targets $b '/^          - os: windows-2025$/,/^            target: windows-x86_64$/d' 'build.yml: targets is \["linux-arm64","linux-x86_64","macos-arm64"\]'
    workflow_plant provision-runner $b 's/^(          - os: ubuntu-26.04)-arm$/\1/' 'build.yml runs linux-arm64 on ubuntu-26.04$'
    workflow_plant provision-test $b 's/run: lake test$/run: echo lake test/' 'build.yml: 0 steps are .lake test., not 1'
    workflow_plant provision-install-bound $b 's/timeout-minutes: 10$/timeout-minutes: 55/' 'build.yml: the Lean install is bounded at 55 min'
    workflow_plant provision-macos $r 's/^          - os: macos-15$/          - os: macos-26/' 'the runner of macos-arm64 is macos-26, not macos-15'
    workflow_plant provision-suffix $r 's/linux-arm64.tar.gz/linux-arm64.zip/' 'release.yml: the published archives is .*linux-arm64.zip'
    workflow_plant provision-dry-run $r 's/release: true$/release: false/' 'release.yml: job build is .*"release":false'
    workflow_plant provision-green $r 's/--status success/--status completed/' 'release.yml publishes without a green gate on main'
    workflow_plant provision-branches $r 's|ci/release-\*|ci/unused-*|' 'release.yml: on.push is .*ci/unused'
    workflow_plant provision-fuzz $f 's/, digest\]/]/' 'fuzz.yml: targets is \["json","decode","request","page"\]'
    workflow_plant provision-python $a '/uses: actions\/setup-python@/d' '0 steps are .actions/setup-python., not 1'
    workflow_plant provision-cache-key $a "s/, 'FvtraceWasm\/\*\*'//" 'the engine cache key is '
    workflow_plant provision-cache-switch $a "s/^(      if: )inputs.cache == 'true'$/\1always()/" 'action.yml: step .actions/cache. runs if always\(\)'
    workflow_plant provision-skip $g "s/^        if: matrix.shard != 'checks'$/        if: matrix.shard != 'lean'/" "page-engine. runs if matrix.shard != 'lean', not matrix.shard != 'checks'"
    workflow_plant provision-release-cache $b 's/cache: \$\{\{ !inputs.release && /cache: \$\{\{ /' 'build.yml: the engine cache switch is '
    workflow_plant provision-order $b '/uses: \$\/.github\/actions\/page-engine$/d' 'build.yml: 0 steps are .\$/.github/actions/page-engine'
    workflow_plant provision-lake-weekly $g "s/^        if: matrix.shard != 'checks' && github.event_name != 'schedule'$/        if: matrix.shard != 'checks'/" "step .actions/cache. runs if matrix.shard != 'checks', not"
    workflow_plant provision-lake-weekly-or $g "s/^(        if: matrix.shard != 'checks') && (github.event_name != 'schedule')$/\1 || \2/" "step .actions/cache. runs if .* \|\| "
    workflow_plant provision-lake-key $g 's/-\$\{\{ hashFiles\([^)]*\) \}\}-(\$\{\{ github.sha \}\})$/-\1/' 'the Lake cache key is '
    workflow_plant provision-lake-sha $g 's/^(          key: lake-.*-)\$\{\{ github.sha \}\}$/\1/' 'the Lake cache key is '
    workflow_plant provision-lake-restore $g '/^          restore-keys:/,+1d' "the Lake cache's restore-keys is null"
    workflow_plant provision-lake-paths $g '/!.lake\/build\/wasm$/d' "the Lake cache's paths is "
    workflow_plant provision-lake-release $b 's|^          path: dist/fvtrace-\*$|          path: dist/fvtrace-* .lake/build/*|' 'build.yml caches the Lake build'
    workflow_plant provision-lake-late $g '/^      - name: Cache the Lake build$/,/^            lake-/d; $ s/$/ /' 'gate.yml: 0 steps are .actions/cache.'
    workflow_plant provision-installed-off $r 's/^( *)- name: Check the archive$/&\n\1  if: false/' 'the list of conditions is .*step \\"Check the archive\\": false'
    workflow_plant provision-installed-echo $r 's/^( *)(bash tools\/release.sh check dist )/\1echo \2/' 'release.yml checks no installed archive'
    workflow_plant provision-failure $b 's/^( *)run: lake test$/&\n\1continue-on-error: true/' 'build.yml: job build, step "[^"]*" lets its failure pass'
    workflow_plant provision-path $g 's|workflows/build.yml$|workflows/other.yml|' '\$/.github/workflows/other.yml names no file'
}

# CI runs one job per gate.yml matrix shard: a stage without a shard, a shard the matrix lacks, or
# a job that never runs its own shard would leave stages unrun in CI.
# shellcheck disable=SC2016 # the workflows' literal expression text
probe_fanout() {
    local table="$STAGES" g=workflows/gate.yml
    STAGES+=$'planted\n'
    expect fanout-unsharded 'fanout: stage planted has no CI shard' fanout
    STAGES="$table"
    workflow_plant fanout-matrix $g 's/^( +shard: \[)lean, /\1/' 'the shard matrix is \["checks","e2e"\], not \["checks","e2e","lean"\]'
    workflow_plant fanout-exclude $g 's/^( +)shard: \[.*/&\n\1exclude: [{ shard: lean }]/' "gate.yml: job gate's matrix excludes a job that it lists"
    workflow_plant fanout-binding $g 's/^      SHARD: .*/      SHARD: checks/' 'gate.yml: SHARD is checks, not \$\{\{ matrix.shard \}\}'
    workflow_plant fanout-trigger $g 's|branches: \[main, "ci/\*\*"\]|branches: [main]|' 'on.push.branches is \["main"\]'
    workflow_plant fanout-portability $g '/^  portability:$/,$d' 'gate.yml: portability is null'
    workflow_plant fanout-step $g 's/--shard "\$SHARD"/--shard lean/' '0 steps are .bash tools/gate.sh --shard "\$SHARD"., not 1'
    workflow_plant fanout-step-comment $g 's/run: bash tools\/gate.sh --shard "\$SHARD"/run: echo skipped # &/' '0 steps are .bash tools/gate.sh'
    workflow_plant fanout-step-if $g 's/^( *)run: bash tools\/gate.sh --shard "\$SHARD"$/\1if: false\n&/' 'gate.sh --shard "\$SHARD". runs if false'
    workflow_plant fanout-step-heredoc $g 's/^( *)run: bash tools\/gate.sh --shard "\$SHARD"$/\1run: |\n\1  cat <<'\''LABEL'\''\n\1  run: bash tools\/gate.sh --shard "$SHARD"\n\1  LABEL/' '0 steps are .bash tools/gate.sh'
    workflow_plant fanout-override $g 's/^( *)run: bash tools\/gate.sh --shard "\$SHARD"$/\1env: { SHARD: checks }\n&/' 'a step sets SHARD itself'
}

probe_meta() {
    keep lakefile.lean
    sed -i 's/^  version := v!".*"$/  version := v!"9.9.9"/' lakefile.lean
    expect meta-version 'meta: .* != lakefile.lean version "9.9.9"' meta
    keep README.md
    sed -i "s/^| Linux on ARM64, with glibc 2\\.17/| Linux on ARM64, with glibc 2.16/" README.md
    expect meta-glibc-floor 'meta: README promises glibc 2.16; tools/release.sh checks 2.17' meta
    keep README.md
    sed -i 's/^| macOS 15 or later/| macOS 14 or later/' README.md
    expect meta-macos-floor 'meta: README promises macOS 14; tools/release.sh checks 15.0' meta
}

probe_trust() {
    # A plain `def` named like a generated equation lemma is still a claim.
    keep Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Spec\ndef eq_987654 : Prop := Fvtrace.version = "planted"\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    expect trust-unproven 'eq_987654: no proof' trust_build

    # The claim's type may reduce to Prop through either reducible or ordinary definitions.
    local alias name
    for alias in abbrev def '@[irreducible] def'; do
        case "$alias" in
            abbrev) name=trust-alias ;;
            def) name=trust-alias-def ;;
            *) name=trust-alias-irreducible ;;
        esac
        keep Fvtrace/Spec.lean
        printf 'namespace Fvtrace.Spec\n%s PlantedProp := Prop\ndef PlantedAlias : PlantedProp := by unfold PlantedProp; exact Fvtrace.version = "planted"\nend Fvtrace.Spec\n' \
            "$alias" >>Fvtrace/Spec.lean
        expect "$name" 'PlantedAlias: no proof' trust_build
    done

    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    printf 'namespace Fvtrace.Spec\ndef PlantedAxiom : Prop := Fvtrace.version = "planted"\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\naxiom planted : False\ntheorem plantedAxiom : Spec.PlantedAxiom := planted.elim\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-axiom 'Fvtrace.Proofs.planted: an axiom beyond .*used by Fvtrace.Proofs.plantedAxiom$' trust_build

    keep Fvtrace/Version.lean
    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    printf 'namespace Fvtrace\npartial def plantedLoop (n : Nat) : Nat := plantedLoop n\nend Fvtrace\n' \
        >>Fvtrace/Version.lean
    printf 'namespace Fvtrace.Spec\ndef PlantedPartial : Prop := Fvtrace.plantedLoop 0 = Fvtrace.plantedLoop 0\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedPartial : Spec.PlantedPartial := rfl\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-escape-hatch 'reaches (partial|opaque) Fvtrace.plantedLoop' trust_build

    # The inductive's own type omits the constructor's opaque dependency.
    keep Fvtrace/Version.lean
    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    cat >>Fvtrace/Version.lean <<'PLANT'
namespace Fvtrace
opaque plantedCtorBound : Nat := 3
inductive PlantedCtorBox where
  | box : Fin plantedCtorBound → PlantedCtorBox
end Fvtrace
PLANT
    printf 'namespace Fvtrace.Spec\ndef PlantedCtor : Prop := ∀ x : PlantedCtorBox, x = x\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedCtor : Spec.PlantedCtor := by intro x; rfl\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-ctor 'reaches opaque Fvtrace.plantedCtorBound' trust_build

    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    printf 'namespace Fvtrace.Spec\ndef PlantedVacuous : Prop := 1 + 1 = 2\nend Fvtrace.Spec\n' >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedVacuous : Spec.PlantedVacuous := rfl\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-vacuous 'PlantedVacuous: statement reaches no shipped code' trust_build

    # A claim under any spelling of its name, private ones too.
    local claim
    for claim in 'private def PlantedHidden' 'def _PlantedHidden' 'structure PlantedHidden'; do
        keep Fvtrace/Spec.lean
        if [[ $claim == structure* ]]; then
            printf 'namespace Fvtrace.Spec\n%s : Prop where\n  v : Fvtrace.version = "planted"\nend Fvtrace.Spec\n' "$claim"
        else
            printf 'namespace Fvtrace.Spec\n%s : Prop := Fvtrace.version = "planted"\nend Fvtrace.Spec\n' "$claim"
        fi >>Fvtrace/Spec.lean
        expect "trust-claim-${claim%% *}${claim//[^_]/}" 'PlantedHidden: no proof' trust_build
    done

    keep Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Spec\n@[simp] theorem planted (n : Nat) : n + 0 = n := rfl\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    expect trust-spec-theorem 'Fvtrace.Spec.planted: a theorem in a spec module' trust_build

    # A proof that no claim rests on keeps to the standard axioms too.
    keep Fvtrace/Proofs.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedNative : Fvtrace.version.length > 0 := by native_decide\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-native-decide 'an axiom beyond .*used by Fvtrace.Proofs.plantedNative$' trust_build

    keep Fvtrace/Spec/Planted.lean
    printf 'namespace Fvtrace.Spec\ndef PlantedApart : Prop := 1 = 2\nend Fvtrace.Spec\n' >Fvtrace/Spec/Planted.lean
    expect trust-unimported 'Fvtrace.Spec.Planted: import Fvtrace does not reach it' trust_build

    # The stage's own script, over a claim that no build has seen.
    lake build Fvtrace >/dev/null 2>&1
    keep Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Spec\ndef PlantedUnbuilt : Prop := Fvtrace.version = "planted"\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    expect trust-unbuilt 'PlantedUnbuilt: no proof' bash tools/trust.sh

    lake build Fvtrace «fvtrace-trust» >/dev/null 2>&1
}

# The self-trace's statement replays (`statements`): a proved statement that no fact replays.
probe_trust_replays() {
    local t=examples/fvtrace/trace.json
    keep "$t"
    jq 'del(.facts[].evidence.replay)' "$t" >"$backup/trace" && cp "$backup/trace" "$t"
    expect trust-replay-absent 'replays no statement of .*Fvtrace.Spec.PlanSound' statements
    keep "$t"
    jq '(.facts[] | select(.id == "P3").evidence.replay) = (.facts[] | select(.id == "P4").evidence.replay)' \
        "$t" >"$backup/trace" && cp "$backup/trace" "$t"
    expect trust-replay-other 'replays no statement of Fvtrace.Spec.RecordedCanIsVerified$' statements
    keep "$t"
    jq 'del(.facts[] | select(.id == "P3").evidence.replay.output)' "$t" >"$backup/trace" &&
        cp "$backup/trace" "$t"
    expect trust-replay-unpinned 'replays no statement of Fvtrace.Spec.RecordedCanIsVerified$' statements
}

probe_capability() {
    # Capabilities (fvtrace-trust), each planted in a module without them: a file read, a handle
    # opened with a mode passed in as a value, a socket (its Lean name moved between releases), a
    # temporary file, an environment variable in a module that reads the local time (whose library
    # code reads one), a C function of the project's own, an OS primitive on no list, a listed
    # capability no definition uses.
    # plant MODULE CODE [IMPORT]
    plant() {
        keep "Fvtrace/$1.lean"
        [[ -z "${3:-}" ]] || sed -i "0,/^import /s//import $3\nimport /" "Fvtrace/$1.lean"
        printf 'namespace Fvtrace.%s\n%s\nend Fvtrace.%s\n' "$1" "$2" "$1" >>"Fvtrace/$1.lean"
    }
    # caught PROBE MODULE CAPABILITY DEFINITION
    caught() { expect "$1" "Fvtrace.$2: uses $3 outside the capability list \(Fvtrace.$2.$4\)" trust_build; }
    plant Server 'def plantedRead (p : System.FilePath) : IO String := IO.FS.readFile p'
    caught trust-capability Server read plantedRead
    plant Server 'def plantedOpen (p : System.FilePath) (m : IO.FS.Mode) : IO IO.FS.Handle := IO.FS.Handle.mk p m'
    caught trust-capability-mode Server write plantedOpen
    plant Export 'def plantedSocket : IO Std.Async.TCP.Socket.Client := Std.Async.TCP.Socket.Client.mk' \
        Std.Async.TCP
    caught trust-capability-socket Export network plantedSocket
    plant Server 'def plantedTemp : IO System.FilePath := return (← IO.FS.createTempFile).2'
    caught trust-capability-temp Server write plantedTemp
    plant Cli 'def plantedEnv : IO (Option String) := IO.getEnv "HOME"'
    caught trust-capability-env Cli environment plantedEnv
    plant Server '@[extern "system"] opaque plantedSystem (cmd : @& String) : IO UInt32'
    caught trust-capability-extern Server 'C system' plantedSystem
    plant Server 'def plantedHost : IO String := Std.Internal.UV.System.osGetHostname'
    caught trust-capability-unclassified Server 'unclassified C function lean_uv_os_gethostname' plantedHost
    keep TrustMain.lean
    # shellcheck disable=SC2016 # the backticks quote Lean names
    sed -i 's/^  \[(`Fvtrace.Cli, /  [(`Fvtrace.Engine, ["process"]), (`Fvtrace.Cli, /' TrustMain.lean
    expect trust-capability-unused \
        'Fvtrace.Engine: capability list names process, which it no longer uses' trust_build
    lake build Fvtrace «fvtrace-trust» >/dev/null 2>&1
}

probe_replay_policy() {
    local log="$backup/check.log" accepts kernel
    accepts="$(for kernel in 'Lean paranoid' lean4lean nanoda con-leche con-ron 'Lean default'; do
        printf '%s kernel accepts the solution\n' "$kernel"
    done)"
    printf '%s\n' "$accepts" >"$log"
    allow replay-accepted replay_policy "$log" 0
    printf '%s\n' "${accepts/lean4lean kernel accepts/lean4lean kernel rejected}" >"$log"
    expect replay-required-kernel 'lean4lean kernel did not accept' replay_policy "$log" 1
    printf '%s\n' "${accepts/con-leche kernel accepts/con-leche kernel rejected}" >"$log"
    expect replay-optional-kernel-rejects 'con-leche rejected the export' replay_policy "$log" 1
    printf '%s\n' "${accepts/con-ron kernel accepts/con-ron: declined: unsupported Nat.div/mod environment
con-ron kernel rejected}" >"$log"
    allow replay-optional-kernel-declines replay_policy "$log" 1
    # A kill after the decline, before or after the last kernel's verdict.
    expect replay-killed 'lake check failed \(rc=137\)' replay_policy "$log" 137
    sed -i '/^con-leche/d' "$log"
    expect replay-optional-kernel-silent 'con-leche gave no verdict' replay_policy "$log" 1
}

# A passing record covers export + receipt consumer bytes; a missing consumer cannot key a pass.
probe_trust_cache() {
    local keyfile="$backup/replayed" export="$backup/export.ndjson" key
    printf '{"planted":1}\n' >"$export"
    key="$(replay_key "$export")"
    printf '%s\n' "$key" >"$keyfile"
    allow trust-cache-hit replay_cached "$keyfile" "$key"
    keep .lake/build/bin/fvtrace
    printf '\nplanted replay consumer\n' >>.lake/build/bin/fvtrace
    expect trust-cache-changed-consumer 'replay needed' \
        replay_cached "$keyfile" "$(replay_key "$export")"
    keep .lake/build/bin/fvtrace
    rm .lake/build/bin/fvtrace
    expect trust-cache-missing-consumer 'fvtrace: No such file' replay_key "$export"
    printf '{"planted":2}\n' >"$export"
    expect trust-cache-changed-export 'replay needed' replay_cached "$keyfile" "$(replay_key "$export")"
    rm -f "$keyfile"
    expect trust-cache-no-record 'replay needed' replay_cached "$keyfile" "$key"
}

probe_audit() {
    keep lake-manifest.json
    jq '.packages = [{"name": "planted"}]' lake-manifest.json >"$backup/m.json" && cp "$backup/m.json" lake-manifest.json
    expect audit-lake-packages 'lists Lake packages' audit
    local open
    open='{"advisories":{"1":{"github_advisory_id":"GHSA-plnt-0000-0000","severity":"low","module_name":"planted","vulnerable_versions":"<2","patched_versions":">=2"}}}'
    expect audit-open-advisory 'GHSA-plnt-0000-0000 low planted' audit_policy <<<"$open"
    # fvdep's feed, each document valid but for the last two.
    local feed="$backup/feed.json" v0 v1 against
    fvdep_feed() {
        printf '{"notices":[%s],"operations":[%s],"profiles":[],"removed":[%s],"schema":1,"toolchain":"leanprover/lean4:v4.35.0"}\n' \
            "$@" >"$feed"
    }
    v0='{"compat":null,"id":"base64.encode","version":"1.0.0"}'
    v1='{"compat":null,"id":"base64.encode","version":"1.0.1"}'
    against='{"id":"base64.encode","reason":"planted","replacement":"1.0.1","version":"1.0.0"}'
    fvdep_feed "$against" "$v0,$v1" ''
    expect audit-fvdep-retracted 'base64.encode@1.0.0 is retracted: planted \(replacement: 1.0.1\)' \
        bash tools/vendor-fvdep.sh --retracted "file://$feed"
    fvdep_feed '{"id":"base64.encode","reason":"planted","replacement":"1.0.0","version":"1.0.1"}' "$v0,$v1" ''
    allow audit-fvdep-other-version bash tools/vendor-fvdep.sh --retracted "file://$feed"
    fvdep_feed "$against" "$v1" '{"id":"base64.encode","kind":"operation","last_commit":"0000000000000000000000000000000000000000","toolchain":"leanprover/lean4:v4.35.0","version":"1.0.0"}'
    expect audit-fvdep-removed 'base64.encode@1.0.0 is not on its list' \
        bash tools/vendor-fvdep.sh --retracted "file://$feed"
    # No document at all, and one whose notices are no list: neither says "no notice".
    : >"$feed"
    expect audit-fvdep-empty 'notices of fvdep cannot be read' \
        bash tools/vendor-fvdep.sh --retracted "file://$feed"
    printf '{"notices":{},"operations":[%s],"schema":1}\n' "$v0" >"$feed"
    expect audit-fvdep-shape 'notices of fvdep cannot be read' \
        bash tools/vendor-fvdep.sh --retracted "file://$feed"
    expect audit-registry-error 'no advisory report' audit_policy <<<'{"error":{"code":"ERR_PNPM_AUDIT_BAD_RESPONSE"}}'
}

probe_vendor() {
    keep c/hacl/Hacl_Hash_SHA2.h
    printf '// planted\n' >>c/hacl/Hacl_Hash_SHA2.h
    expect vendor-edited-file 'Hacl_Hash_SHA2.h does not match its pinned sha256' vendor
    keep c/hacl/planted.h
    printf '// planted\n' >c/hacl/planted.h
    expect vendor-unpinned-file 'unpinned file in c/hacl: planted.h' vendor
    local spec=vendor/fvdep/Fvdep/Base64/Rfc4648/V1_0_0.lean
    keep "$spec"
    sed -i 's|0123456789+/|0123456789+-|' "$spec"
    expect vendor-fvdep-edited 'Rfc4648/V1_0_0.lean does not match its pinned sha256' vendor
    keep "$spec"
    mv "$spec" "$backup/linked.lean" && ln -s "$backup/linked.lean" "$spec"
    expect vendor-fvdep-linked 'Rfc4648/V1_0_0.lean is a link' vendor
    keep vendor/fvdep/planted.lean
    printf '%s\n' '-- planted' >vendor/fvdep/planted.lean
    expect vendor-fvdep-unpinned 'unpinned file in vendor/fvdep: planted.lean' vendor
}

probe_cli() {
    local stub="$backup/fvtrace-ignores-home"
    printf '#!/usr/bin/env bash\nunset FVTRACE_HOME\nexec %q "$@"\n' "$root/.lake/build/bin/fvtrace" >"$stub"
    chmod +x "$stub"
    expect cli-data-folder 'FAIL FVTRACE_HOME holds the trace' \
        env FVTRACE_SMOKE_BIN="$stub" bash tests/cli/smoke.sh
    # A binary that adds an empty folder to the project (a file is no harder to see).
    local mkdir="$backup/fvtrace-adds-folder"
    printf '#!/usr/bin/env bash\nmkdir -p fvtrace-planted-folder\nexec %q "$@"\n' \
        "$root/.lake/build/bin/fvtrace" >"$mkdir"
    chmod +x "$mkdir"
    expect cli-project-folder 'FAIL project folder unchanged' \
        env FVTRACE_SMOKE_BIN="$mkdir" bash tests/cli/smoke.sh
}

probe_lean_pure() {
    keep TestPure.lean
    sed -i 's/^def main : IO UInt32 := do$/def main : IO UInt32 := do\n  let _ ← Fvtrace.Digest.ofString "planted"/' TestPure.lean
    expect lean-pure-ffi 'Could not find native implementation' lean_pure
}

probe_palette() {
    local css="$backup/palette.css"
    sed 's/--conductor: #506984;/--conductor: #b0bfce;/' web/style.css >"$css"
    expect palette-contrast 'conductor on --paper' env FVTRACE_PALETTE_CSS="$css" node --test tests/palette/
    # The former shades: 8.2 apart under protan simulated on gamma-coded RGB (passes), 6.9 in
    # linear RGB, where Machado's matrices apply: the check must simulate in linear RGB.
    sed -e 's/--verified: #[0-9a-f]*;/--verified: #005e32;/' \
        -e 's/--assumption: #[0-9a-f]*;/--assumption: #8a6000;/' web/style.css >"$css"
    expect palette-simulation 'protan: --verified vs --assumption ΔE 6\.9 < 8' \
        env FVTRACE_PALETTE_CSS="$css" node --test tests/palette/
    # Its color alone reads as dark ink; drawn, it shows the paper.
    sed -E 's/--ink: (#[0-9a-f]{6});/--ink: \100;/' web/style.css >"$css"
    expect palette-alpha '--ink is opaque' env FVTRACE_PALETTE_CSS="$css" node --test tests/palette/
}

# Tools install project-local (gate `tools`): a pinned name missing from .tools/bin (a fetch that
# wrote elsewhere) resolves to another copy on PATH, or to none.
probe_install_dir() {
    keep .tools/bin/actionlint
    rm .tools/bin/actionlint
    expect tools-project-local 'tools: actionlint resolves to "[^"]*", not .*/\.tools/bin/actionlint' tools_local
}

# tools/fetch-tools.sh retries a failed download: a local server answers the first request for a
# pinned asset with HTTP 618 (GitHub's release download can give it; outside curl's transient set),
# the second with 503 + Retry-After: 6000 (no wait that long: 60 s bound), then
# the asset.
probe_fetch_retry() {
    local dir="$backup/fetch" plat pid port="" i
    local srv="$dir/srv/releases/download/v1.0.0"
    mkdir -p "$srv" "$dir/pkg"
    printf '#!/bin/sh\necho planted\n' >"$dir/pkg/planted"
    chmod +x "$dir/pkg/planted"
    tar -czf "$srv/planted-1.0.0.tar.gz" -C "$dir/pkg" planted
    python3 -I -c '
import http.server, sys
seen = []
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s, *a, **k): super().__init__(*a, directory=sys.argv[1], **k)
    def do_GET(s):
        seen.append(s.path)
        open(sys.argv[3], "w").write(str(len(seen)))
        if len(seen) == 1:
            s.send_response(618)
            s.end_headers()
        elif len(seen) == 2:
            s.send_response(503)
            s.send_header("Retry-After", "6000")
            s.end_headers()
        else:
            super().do_GET()
    def log_message(s, *a): pass
srv = http.server.HTTPServer(("127.0.0.1", 0), H)
open(sys.argv[2], "w").write(str(srv.server_port))
srv.serve_forever()' "$dir/srv" "$dir/port" "$dir/requests" &
    pid=$!
    for ((i = 0; i < 50; i++)); do
        [[ -s "$dir/port" ]] && port="$(<"$dir/port")" && break
        sleep 0.1
    done
    keep tools/tools.lock
    keep .tools/bin/planted
    keep .tools/bin/.planted.stamp
    keep .tools/cache/planted-1.0.0.tar.gz
    keep .tools/cache/planted-1.0.0.tar.gz.part
    for plat in linux-x86_64 linux-aarch64 darwin-x86_64 darwin-aarch64; do
        printf 'planted 1.0.0 %s %s http://127.0.0.1:%s/releases/download/v1.0.0/planted-1.0.0.tar.gz\n' "$plat" \
            "$(sha256sum "$srv/planted-1.0.0.tar.gz" | cut -d' ' -f1)" "$port" >>tools/tools.lock
    done
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow fetch-retry timeout 60 bash -c 'bash tools/fetch-tools.sh planted &&
        cmp "$1/pkg/planted" .tools/bin/planted && [[ "$(<"$1/requests")" == 3 ]]' _ "$dir"
    kill "$pid" 2>/dev/null
    wait "$pid" 2>/dev/null || true
}

# A pinned `.zip` (Windows' elan-init) unpacks with no `unzip` on PATH (GitHub's Windows image
# dropped it): PATH = links to every program on it but unzip; the archive waits in the cache.
probe_fetch_zip() {
    local dir="$backup/zip" links="$backup/no-unzip" plat d
    local -a dirs
    mkdir -p "$dir" "$links"
    printf '#!/bin/sh\necho planted\n' >"$dir/planted"
    (cd "$dir" && python3 -I -m zipfile -c planted-1.0.0.zip planted)
    IFS=: read -ra dirs <<<"$PATH"
    for d in "${dirs[@]}"; do ln -s "$d"/* "$links/" 2>/dev/null; done
    rm -f "$links/unzip"
    keep tools/tools.lock
    keep .tools/bin/planted
    keep .tools/bin/.planted.stamp
    keep .tools/cache/planted-1.0.0.zip
    cp "$dir/planted-1.0.0.zip" .tools/cache/
    for plat in linux-x86_64 linux-aarch64 darwin-x86_64 darwin-aarch64; do
        printf 'planted 1.0.0 %s %s https://planted.invalid/releases/download/v1.0.0/planted-1.0.0.zip\n' "$plat" \
            "$(sha256sum "$dir/planted-1.0.0.zip" | cut -d' ' -f1)" >>tools/tools.lock
    done
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow fetch-zip env PATH="$links" bash -c '
        ! command -v unzip && bash tools/fetch-tools.sh planted && cmp "$1" .tools/bin/planted' \
        _ "$dir/planted"
}

# The Lean stages refuse a `lean` at another version than lean-toolchain's before any build: a
# planted `lean` (version 9.9.9) goes first on PATH after gate.sh's own PATH setup, so a
# project-local elan cannot shadow it.
probe_lean_version() {
    local fake="$backup/lean-fake" stage
    mkdir -p "$fake"
    printf '#!/bin/sh\necho "Lean (version 9.9.9, x86_64-unknown-linux-gnu, commit 0, Release)"\n' \
        >"$fake/lean"
    chmod +x "$fake/lean"
    for stage in lean_build lean_test lean_pure trust c_analyze; do
        expect "lean-version-${stage//_/-}" 'is Lean 9\.9\.9, lean-toolchain pins [0-9]' \
            with_path "$fake" "$stage"
    done
}
with_path() { PATH="$1:$PATH" "${@:2}"; }

# So do the Node stages, at another version than .node-version's.
probe_node_version() {
    local stage
    for stage in js_format js_lint js_types js_test engine e2e fanout spec; do
        keep .node-version
        printf '9.9.9\n' >.node-version
        expect "node-version-${stage//_/-}" 'node: .* is Node v[0-9.]+, \.node-version pins 9\.9\.9' "$stage"
    done
}

# The skill's frontmatter as agent hosts read it (YAML): an unquoted value holding ": " (a strict
# parser reads a nested mapping) and a release the binary does not carry each fail js-test.
probe_skill_frontmatter() {
    local copy="$backup/SKILL.md"
    sed 's/^description: .*/description: a: b/' skill/fvtrace/SKILL.md >"$copy"
    expect skill-frontmatter-colon 'SKILL\.md:3: description: a plain value holds ": "' \
        env FVTRACE_SKILL_MD="$copy" node --test tests/skill/
    sed 's/^description: .*/description: 2026-12-01/' skill/fvtrace/SKILL.md >"$copy"
    expect skill-frontmatter-date 'SKILL\.md:3: description: a plain value YAML reads as a non-string' \
        env FVTRACE_SKILL_MD="$copy" node --test tests/skill/
    sed 's/^  fvtrace: .*/  fvtrace: "9.9.9"/' skill/fvtrace/SKILL.md >"$copy"
    expect skill-frontmatter-version 'metadata.fvtrace "9\.9\.9" != Fvtrace/Version.lean' \
        env FVTRACE_SKILL_MD="$copy" node --test tests/skill/
}

# An implemented_by in a proof's closure fails unless it is Lean's own `T.ctorIdx` → its `_impl`
# tag read (TrustMain `coreCtorIdxImpl`, Lean 4.36+): a hand-written one, and one named like
# Lean's on a definition that is no inductive.
probe_trust_implemented_by() {
    keep Fvtrace/Version.lean
    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    printf 'namespace Fvtrace\ndef plantedImpl (n : Nat) : Nat := n + 1\n@[implemented_by plantedImpl] def plantedImplemented (n : Nat) : Nat := n\nend Fvtrace\n' \
        >>Fvtrace/Version.lean
    printf 'namespace Fvtrace.Spec\ndef PlantedImplementedBy : Prop := Fvtrace.plantedImplemented 0 = 0\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedImplementedBy : Spec.PlantedImplementedBy := rfl\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-implemented-by 'reaches implemented_by Fvtrace.plantedImplemented' trust_build

    keep Fvtrace/Version.lean
    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    printf 'namespace Fvtrace\ndef plantedBox (n : Nat) : Nat := n\ndef plantedBox.ctorIdx._impl (n : Nat) : Nat := n + 1\n@[implemented_by plantedBox.ctorIdx._impl] def plantedBox.ctorIdx (n : Nat) : Nat := n\nend Fvtrace\n' \
        >>Fvtrace/Version.lean
    printf 'namespace Fvtrace.Spec\ndef PlantedCtorIdx : Prop := Fvtrace.plantedBox.ctorIdx 0 = 0\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedCtorIdx : Spec.PlantedCtorIdx := rfl\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-ctoridx-name 'reaches implemented_by Fvtrace.plantedBox.ctorIdx' trust_build

    # A hand-written pair on a real inductive (Lean's own generation off): both sides read, refused.
    keep Fvtrace/Version.lean
    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    cat >>Fvtrace/Version.lean <<'PLANT'
namespace Fvtrace
set_option genCtorIdx false in
inductive PlantedTag where
  | a | b
def PlantedTag.ctorIdx._impl : PlantedTag → Nat := fun _ => 7
@[implemented_by PlantedTag.ctorIdx._impl] def PlantedTag.ctorIdx : PlantedTag → Nat
  | .a => 0
  | .b => 1
end Fvtrace
PLANT
    printf 'namespace Fvtrace.Spec\ndef PlantedFakeCtorIdx : Prop := Fvtrace.PlantedTag.ctorIdx .a = 0\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedFakeCtorIdx : Spec.PlantedFakeCtorIdx := rfl\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-ctoridx-pair 'reaches implemented_by Fvtrace.PlantedTag.ctorIdx' trust_build

    # Lean's shape on both sides, but the logical side cases on a constant, not the bound value:
    # the kernel reads 0 for every value while the compiled tag read gives 1 for `.b`.
    keep Fvtrace/Version.lean
    keep Fvtrace/Spec.lean
    keep Fvtrace/Proofs.lean
    plant_import
    cat >>Fvtrace/Version.lean <<'PLANT'
namespace Fvtrace
set_option genCtorIdx false in
inductive PlantedTwo where
  | a | b
unsafe def PlantedTwo.ctorIdx._impl (x : PlantedTwo) : Nat := getObjTagNat x
@[implemented_by PlantedTwo.ctorIdx._impl]
def PlantedTwo.ctorIdx (_x : PlantedTwo) : Nat := PlantedTwo.casesOn PlantedTwo.a (nat_lit 0) (nat_lit 1)
end Fvtrace
PLANT
    printf 'namespace Fvtrace.Spec\ndef PlantedOtherCase : Prop := Fvtrace.PlantedTwo.ctorIdx .b = 0\nend Fvtrace.Spec\n' \
        >>Fvtrace/Spec.lean
    printf 'namespace Fvtrace.Proofs\ntheorem plantedOtherCase : Spec.PlantedOtherCase := rfl\nend Fvtrace.Proofs\n' \
        >>Fvtrace/Proofs.lean
    expect trust-ctoridx-case 'reaches implemented_by Fvtrace.PlantedTwo.ctorIdx' trust_build
    lake build Fvtrace «fvtrace-trust» >/dev/null 2>&1
}

probe_filler() {
    keep README.md
    printf '\nThis robust tool helps you simply leverage the results.\n' >>README.md
    expect filler '^README\.md:[0-9]+:This robust tool' filler
    keep Fvtrace/Planted.lean
    printf 'def planted : String := "simply"\n' >Fvtrace/Planted.lean
    expect filler-new-file '^Fvtrace/Planted\.lean:1:' filler
}

# tools/ci-gate.sh on recorded + stubbed GitHub answers: a job cancelled before any step (no
# runner) is named so; a job with steps prints its normal line; the wait outlasts a `gh run watch`
# that returns before the run completes (stub: watch fails, status in_progress once); a second
# workflow's run that registers after the first read is judged too: green beside the gate's passes,
# red fails (tests/tools/ci-gate-stub.sh). A run whose only reds got no runner is asked again, each
# such red classified on the spot (the ledger holds one per attempt + no job twice), 4 attempts at
# most; one real red beside it → no rerun.
probe_ci_gate() {
    local stub="$backup/gh-stub" ghstate="$backup/gh-state" name
    mkdir -p "$stub"
    # shellcheck disable=SC2016 # the stub's own expansions
    printf '#!/usr/bin/env bash\ncase "$1 $2" in\n"run watch") exit 1 ;;\n"run view") n="$(cat %q 2>/dev/null || echo 0)"; echo $((n + 1)) >%q; if [[ $n -ge 1 ]]; then echo completed; else echo in_progress; fi ;;\nesac\n' \
        "$ghstate" "$ghstate" >"$stub/gh"
    chmod +x "$stub/gh"
    allow ci-no-runner bash -c 'source tools/ci-gate.sh; summary <tests/tools/ci-run.json |
        grep -qxF "portability / build (macos-arm64) cancelled 901s no runner"'
    allow ci-runner-line bash -c 'source tools/ci-gate.sh; summary <tests/tools/ci-run.json |
        grep -qxF "gate (lean) success 574s"'
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow ci-wait-early env PATH="$stub:$PATH" bash -c 'source tools/ci-gate.sh; sleep() { :; }
        wait_run 1 1 && [[ "$(cat "$1")" == 2 ]]' _ "$ghstate"
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow ci-runnerless bash -c 'source tools/ci-gate.sh; real=".jobs |= map(if .name == \"gate (lean)\" then .conclusion = \"failure\" else . end)"
        [[ "$(runnerless <tests/tools/ci-run.json)" == "portability / build (macos-arm64)" &&
            -z "$(jq "$real" tests/tools/ci-run.json | runnerless)" ]]'
    rm -f "$ghstate" "$stub/gh"
    for name in gh git sleep; do ln -s "$root/tests/tools/ci-gate-stub.sh" "$stub/$name"; done
    local run=(env PATH="$stub:$PATH" CI_STUB_GIT="$(command -v git)" CI_STUB_STATE="$ghstate"
        GATE_LEDGER="$backup/ci-ledger.tsv")
    allow ci-second-green "${run[@]}" CI_STUB_RELEASE=success bash tools/ci-gate.sh probe
    rm -f "$ghstate"
    expect ci-second-red 'ci-gate: release run 102: red' "${run[@]}" CI_STUB_RELEASE=failure bash tools/ci-gate.sh probe
    # The release run registers after two equal reads; it never registers; a gate job is skipped.
    rm -f "$ghstate"
    expect ci-late-red 'ci-gate: release run 102: red' "${run[@]}" CI_STUB_RELEASE=failure CI_STUB_LATE=3 \
        bash tools/ci-gate.sh release-probe
    rm -f "$ghstate"
    expect ci-workflow-missing 'ci-gate: within 5 min, no run of: release' "${run[@]}" CI_STUB_LATE=99 \
        bash tools/ci-gate.sh release-probe
    rm -f "$ghstate"
    expect ci-skipped-job 'ci-gate: gate run 101: skipped: gate \(e2e\)' "${run[@]}" CI_STUB_RELEASE=success \
        CI_STUB_SKIP='gate (e2e)' bash tools/ci-gate.sh probe
    rm -f "$ghstate" "$backup/ci-ledger.tsv"
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow ci-runner-again "${run[@]}" CI_STUB_RELEASE=success CI_STUB_RUNNERLESS=2 bash -c 'bash tools/ci-gate.sh probe &&
        bash tools/gate-ledger.sh && [[ "$(cut -f6 "$GATE_LEDGER" | sort | uniq -c | xargs)" == "2 class:flake 3 green 2 red" ]]'
    rm -f "$ghstate" "$ghstate".* "$backup/ci-ledger.tsv"
    expect ci-runner-never 'ci-gate: release run 102: no runner in 4 attempts' "${run[@]}" CI_STUB_RELEASE=success \
        CI_STUB_RUNNERLESS=9 bash tools/ci-gate.sh probe
    rm -f "$ghstate" "$ghstate".*
    # A ledger that takes no row: the red stays unruled, so no rerun hides it.
    mkdir "$backup/ci-unwritable"
    expect ci-unrecorded 'release run 102: no runner, and the ledger holds no class of it, so no rerun' \
        "${run[@]}" GATE_LEDGER="$backup/ci-unwritable" CI_STUB_RELEASE=success CI_STUB_RUNNERLESS=1 \
        bash tools/ci-gate.sh probe
    rm -f "$ghstate" "$ghstate".*
}

# tools/meta-lint.mjs (gate `spec`): one plant per shape it holds.
probe_meta_lint() {
    keep .claude/rules/web.md
    sed -i '0,/^paths:$/s//paths:\n  - [broken/' .claude/rules/web.md
    expect meta-lint-frontmatter 'web.md:3: not a quoted glob:   - \[broken' spec
    keep .claude/rules/web.md
    sed -i '0,/^paths:$/s//paths:\n  - "missing-planted\/**"/' .claude/rules/web.md
    expect meta-lint-glob '"missing-planted/\*\*" matches no tracked file' spec
    keep .agent/spec.md
    # shellcheck disable=SC2016 # backticks = the spec's literal text
    sed -i '0,/^- `lakefile.lean` = /s//- `tools\/missing-planted.sh` + `lakefile.lean` = /' .agent/spec.md
    expect meta-lint-artifact 'Artifacts: tools/missing-planted.sh matches no tracked file' spec
    # A fenced `## ` line is no section heading (spec-lint skips it): Artifacts goes on past it.
    keep .agent/spec.md
    # shellcheck disable=SC2016 # backticks = the spec's literal text
    sed -i -e '0,/^## Artifacts$/s//## Artifacts\n\n```\n## Planted inside a fence\n```\n/' \
        -e '0,/^- `lakefile.lean` = /s//- `tools\/missing-planted.sh` + `lakefile.lean` = /' .agent/spec.md
    expect meta-lint-fence 'Artifacts: tools/missing-planted.sh matches no tracked file' spec
    keep .agent/spec.md
    # shellcheck disable=SC2016 # backticks = the spec's literal text
    sed -i 's/tag `prototype-lint`/tag `prototype-planted`/' .agent/spec.md
    expect meta-lint-tag 'tag prototype-planted does not exist' spec
    keep .agent/deferred.md
    printf -- '- A planted entry with no check.\n' >>.agent/deferred.md
    expect meta-lint-deferred 'no "Acceptance:" in "A planted entry' spec
    # The first byte of the file, an empty check.
    keep .agent/deferred.md
    printf -- '- A planted first entry. Acceptance:\n' >.agent/deferred.md
    expect meta-lint-deferred-first 'no "Acceptance:" in "A planted first' spec
    keep .agent/spec.md
    # shellcheck disable=SC2016 # backticks = the spec's literal text
    sed -i 's/`TestMain.lean`/`TestMissing.lean`/' .agent/spec.md
    expect meta-lint-root-file 'Artifacts: TestMissing.lean matches no tracked file' spec
    keep .claude/rules/web.md
    # shellcheck disable=SC2016 # backticks = the rule's literal text
    printf '\xef\xbb\xbf---\r\npaths:\r\n  - "missing-planted/**"\r\n---\r\n- `tools/missing-planted.sh` holds a \xe2\x89\xa5 b.\r\n' >.claude/rules/web.md
    expect meta-lint-crlf 'web.md:3: "missing-planted/\*\*" matches no tracked file' spec
    keep .claude/rules/web.md
    # shellcheck disable=SC2016 # backticks = the rule's literal text
    printf -- '- `tools/missing-planted.sh` holds it.\n' >>.claude/rules/web.md
    expect meta-lint-rule-tool 'web.md: tools/missing-planted.sh matches no tracked file' spec
    keep .claude/rules/web.md
    printf -- '- a \xe2\x89\xa5 b\n' >>.claude/rules/web.md
    expect meta-lint-sign 'web.md:[0-9]+: a sign that costs several tokens' spec
    keep .agent/contracts/units.md
    sed -i '0,/| kernel |/s//| |/' .agent/contracts/units.md
    expect meta-lint-unit-cell 'units.md:[0-9]+: an empty cell' spec
    keep .agent/contracts/units.md
    sed -i 's/^## Mutation credit/## Mutants/' .agent/contracts/units.md
    expect meta-lint-units-audit 'no table under "## Mutation credit"' spec
    keep Tests/Planted.lean
    printf 'import Tests.Harness\nnamespace Tests.Planted\ndef tests : TestM Unit := check "planted" false\nend Tests.Planted\n' >Tests/Planted.lean
    expect meta-lint-suite 'Tests/Planted.lean: no suite of Tests.lean runs tests' spec
    # A call left in a comment, a string or both runs nothing.
    keep Tests/Wasm.lean
    sed -i 's|^  fetchTests$|  -- fetchTests\n  check "fetchTests -- /- fetchTests" true|' Tests/Wasm.lean
    expect meta-lint-suite-comment 'Tests/Wasm.lean: no suite of Tests.lean runs fetchTests' spec
    keep lakefile.lean
    sed -i '/^  needs := #\[skillFiles\]$/d' lakefile.lean
    expect meta-lint-embed "FvtraceSkill.lean: embeds skill/fvtrace/SKILL.md, which no input in FvtraceSkill's needs traces" spec
    keep .claude/rules/examples.md
    sed -i '/^  - "Tests\/Receipt.lean"$/d' .claude/rules/examples.md
    expect meta-lint-pins 'examples.md: no paths: glob matches Tests/Receipt.lean' spec
    keep prototype/planted.txt
    mkdir -p prototype && printf 'planted\n' >prototype/planted.txt
    # The index by git's own path: in a linked worktree `.git` is a file.
    cp "$(git rev-parse --git-path index)" "$backup/index"
    GIT_INDEX_FILE="$backup/index" git add -f prototype/planted.txt
    expect meta-lint-prototype 'prototype/planted.txt: a retired prototype tree stays tracked' \
        env GIT_INDEX_FILE="$backup/index" bash -c 'source tools/gate.sh; spec'
    rm -f "$backup/index"
    rmdir prototype 2>/dev/null || true
}

# A gate run leaves no untracked, unignored file (gate.sh `leftovers`, closing every run).
probe_leftovers() {
    local before
    before="$(untracked)"
    keep planted-leftover.txt
    printf 'planted\n' >planted-leftover.txt
    expect leftovers '^planted-leftover\.txt$' \
        leftovers "$before"
    allow leftovers-clean leftovers "$before"
}

# Renovate's config (js-test): a lookbehind (JS accepts it, the hosted app's RE2 refuses it) + a
# release-age floor under 7 days, each planted in a copy the test reads through its override.
probe_renovate() {
    local cfg="$backup/renovate.json"
    jq '.customManagers[0].matchStrings[0] |= "(?<!PLANTED)" + .' renovate.json >"$cfg"
    expect renovate-re2 'RE2 refuses "\(\?<!" in "\(\?<!PLANTED' env FVTRACE_RENOVATE_JSON="$cfg" node --test tests/renovate/
    jq '.minimumReleaseAge = "0 days"' renovate.json >"$cfg"
    expect renovate-age 'minimumReleaseAge "0 days" is under 7 days' \
        env FVTRACE_RENOVATE_JSON="$cfg" node --test tests/renovate/
    jq '.packageRules[0].minimumReleaseAge = null' renovate.json >"$cfg"
    expect renovate-age-unset 'minimumReleaseAge null is under 7 days' \
        env FVTRACE_RENOVATE_JSON="$cfg" node --test tests/renovate/
    jq '.packageRules[0].minimumReleaseAge = "1 day"' renovate.json >"$cfg"
    expect renovate-rule-age 'minimumReleaseAge "1 day" is under 7 days' \
        env FVTRACE_RENOVATE_JSON="$cfg" node --test tests/renovate/
    jq 'del(.packageRules[] | select(.matchManagers == ["nodenv"]))' renovate.json >"$cfg"
    expect renovate-node-age 'Node waits 8 days' \
        env FVTRACE_RENOVATE_JSON="$cfg" node --test tests/renovate/
    jq '.customManagers[0].matchStrings[0] = "leanprover/lean4:v(?<currentValue>[0-9]+)"' renovate.json >"$cfg"
    expect renovate-version 'every pin of each file, whole' \
        env FVTRACE_RENOVATE_JSON="$cfg" node --test tests/renovate/
    # A lookup whose log lacks the record it prints (stand-ins for npm + pnpm).
    local stubs="$backup/renovate"
    mkdir -p "$stubs"
    printf '#!/bin/sh\necho %q\n' '{"1.0.0": "2020-01-01T00:00:00Z"}' >"$stubs/npm"
    printf '#!/bin/sh\necho %q\necho plain line\n' '{"msg": "planted"}' >"$stubs/pnpm"
    chmod +x "$stubs/npm" "$stubs/pnpm"
    # shellcheck disable=SC2016 # the inner script's own expansions
    expect renovate-lookup-empty 'Renovate logged no "packageFiles with updates" record; rc=1$' \
        env PATH="$stubs:$PATH" bash -c 'out="$(bash tools/renovate.sh lookup regex 2>&1)"; rc=$?
            printf "%s; rc=%d\n" "$out" "$rc"; exit "$rc"'
    printf '#!/bin/sh\necho %q\necho plain line\n' '{"msg": "packageFiles with updates"}' >"$stubs/pnpm"
    allow renovate-lookup env PATH="$stubs:$PATH" bash tools/renovate.sh lookup regex
}

# package.json's Node range against the locked packages' own (js-test, tests/deps/).
probe_engines() {
    keep package.json
    sed -i 's/"node": ".*"/"node": ">=24"/' package.json
    expect engines-wide 'admits versions that .* refuses' node --test tests/deps/
    keep .node-version
    printf '25.1.0\n' >.node-version
    expect engines-pin '25\.1\.0 is outside "' node --test tests/deps/
}

# The GUI's verdict words held equal to the engine's (Tests/Assets) + the skill's example trace held
# well-formed (Tests/Check): both run in the native suite, rebuilt after each plant.
assets_test() { lake build «fvtrace-tests» >/dev/null 2>&1; .lake/build/bin/fvtrace-tests; }

probe_assets() {
    keep web/words.js
    sed -i 's/^  open: "Pending verification",$/  open: "Not yet",/' web/words.js
    expect assets-verdict-words 'web/words.js names open as the engine does' assets_test
    keep skill/fvtrace/assets/example.trace.json
    jq '(.facts[] | select(.id == "O2") | .status) = "assumed"' \
        skill/fvtrace/assets/example.trace.json >"$backup/example.json" &&
        cp "$backup/example.json" skill/fvtrace/assets/example.trace.json
    expect assets-skill-example "the skill's example trace is well-formed" assets_test
    lake build «fvtrace-tests» >/dev/null 2>&1
}

# The page engine build (fvtrace-wasm, run by `lake build FvtraceEngine`): a pinned manifest digest
# that the fetched tree does not match, an import the page's loader does not provide, a linker
# warning, a changed build step in lakefile.lean (Lake traces no target's
# own step, so the engine target traces the file; else a cached engine would replay), a link with
# dlmalloc. Each plant relinks (about 1 min); a failed build leaves the embedded engine as it was.
engine_build() { lake build FvtraceEngine 2>&1; }

probe_wasm() {
    keep tools/wasm.lock
    sed -i -E "s/^(libuv [^ ]+ [^ ]+ )[0-9a-f]{64}/\1$(printf '0%.0s' {1..64})/" tools/wasm.lock
    expect wasm-manifest 'libuv: manifest sha256 [0-9a-f]+, but tools/wasm.lock pins 0{64}' engine_build
    keep c/page_engine.c
    sed -i -e 's/^int fvtrace_init(void) {$/__attribute__((import_module("env"), import_name("probe"))) void fvtrace_probe(void);\nint fvtrace_init(void) {\n  fvtrace_probe();/' c/page_engine.c
    expect wasm-import 'imports env.probe \(kind 0\), which the page does not provide' engine_build
    keep c/page_engine.c
    sed -i -e 's/^lean_object \*initialize_fvtrace_Fvtrace_Snapshot(uint8_t builtin);$/lean_object *initialize_fvtrace_Fvtrace_Snapshot(void);/' \
        -e 's/initialize_fvtrace_Fvtrace_Snapshot(1);/initialize_fvtrace_Fvtrace_Snapshot();/' c/page_engine.c
    expect wasm-warning 'unexpected linker warnings' engine_build
    keep lakefile.lean
    sed -i -e 's/ "--githash", lean.githash,//' lakefile.lean
    expect wasm-build-step 'usage: fvtrace-wasm' engine_build
    keep FvtraceWasm/Build.lean
    sed -i 's/"-sMALLOC=mimalloc"/"-sMALLOC=dlmalloc"/' FvtraceWasm/Build.lean
    expect wasm-allocator 'links an allocator other than mimalloc' engine_build
    # The generated headers are part of every object's key.
    keep FvtraceWasm/Build.lean
    sed -i 's/#define LEAN_IS_STAGE0 0/#error planted-header/' FvtraceWasm/Build.lean
    expect wasm-header '#error planted-header|error: planted-header' engine_build
}

# The page engine's differential (gate stage `engine`) also fails on any engine output to standard
# error: a panic returns a default value that may still equal the native answer. The plant writes
# a panic line on one answer, as the loader routes the engine's fd_write, and answers correctly.
probe_engine() {
    local plant="$backup/plant-panic.mjs" end
    cat >"$plant" <<'PLANT'
const real = WebAssembly.instantiate.bind(WebAssembly);
let calls = 0;
WebAssembly.instantiate = async (bytes, imports) => {
  const { module, instance } = await real(bytes, imports);
  const answer = instance.exports.fvtrace_answer;
  const exports = {
    ...instance.exports,
    fvtrace_answer: (...args) => {
      if (++calls === Number(process.env.PLANT_CALL ?? 7)) {
        const { fvtrace_alloc: alloc, fvtrace_free: free, memory } = instance.exports;
        const text = new TextEncoder().encode("PANIC planted" + (process.env.PLANT_END ?? ""));
        const at = alloc(text.length + 16);
        const iov = (at + text.length + 3) & ~3;
        new Uint8Array(memory.buffer, at, text.length).set(text);
        new DataView(memory.buffer).setUint32(iov, at, true);
        new DataView(memory.buffer).setUint32(iov + 4, text.length, true);
        imports.wasi_snapshot_preview1.fd_write(2, iov, 1, iov + 8);
        free(at);
      }
      return answer(...args);
    },
  };
  return { module, instance: { exports } };
};
PLANT
    # A panic line, then the same text without a line end: either one is engine output.
    for end in $'\n' ''; do
        expect "engine-panic${end:+-line}" 'fvTrace engine: PANIC planted' \
            env PLANT_END="$end" node --import "$plant" tests/engine/engine.test.mjs
        expect "engine-panic-corpus${end:+-line}" 'output of the engine' \
            env PLANT_END="$end" PLANT_CALL=1 node --import "$plant" tests/engine/corpus.test.mjs
    done
}

probe_examples() {
    keep Fvtrace/Proofs/Plan.lean
    printf '\n-- planted\n' >>Fvtrace/Proofs/Plan.lean
    expect examples-stale-receipt 'receipt P6: stale \(changed Fvtrace/Proofs/Plan.lean' examples
    # T2 is tested, not verified: `check` reads no receipt of it.
    keep Tests/Receipt.lean
    printf '\n-- planted\n' >>Tests/Receipt.lean
    expect examples-stale-tested 'examples/fvtrace/trace.json pins another version of a file' examples
    keep README.md
    sed -i 's/to itself\. Seven of its claims read/to itself. Eight of its claims read/' README.md
    expect examples-readme-count 'README says Eight claims read Fully supported; the self-trace has 7' examples
    keep README.md
    sed -i 's/^Two claims read \*\*Pending verification\*\*/Two claims read **Conditional**/' README.md
    expect examples-readme-verdict 'README says Two claims read Conditional; the self-trace has 0' examples
}

# tools/scale.sh --assert (the F5 acceptance, run by hand on an idle host) grades rc, timeout, wall
# time + per-doubling ratio of each row's fastest run, a failed run outranking. A stub stands in for
# fvtrace: it sleeps STUB_K × n² s (n from its trace folder's name) and exits STUB_RC.
# stand_in PROGRAM SCRIPT: puts a stand-in ($real = the program itself) into a folder of its own +
# prints a PATH that finds it first.
stand_in() {
    local dir
    dir="$(mktemp -d -p "$backup")"
    printf '#!/usr/bin/env bash\nreal=%q\n%s\n' "$(command -v "$1")" "$2" >"$dir/$1"
    chmod +x "$dir/$1"
    printf '%s' "$dir:$PATH"
}
probe_scale() {
    allow scale-session-exits bash tests/tools/scale-session.sh
    allow scale-gui-intervals node --test tools/probes/scale-gui.test.mjs
    allow scale-link-whole node --test tools/probes/serve-link.test.mjs
    allow scale-spawn-cleanup node --test tools/probes/scale-spawn.test.mjs
    allow scale-browser-first node --test tools/probes/scale-order.test.mjs
    allow scale-runs-pick bash tests/tools/scale-runs.sh
    allow scale-shapes-board node --test tools/probes/scale-shapes.test.mjs
    local stub="$backup/fvtrace-stub"
    cat >"$stub" <<'STUB'
#!/usr/bin/env bash
# Stand-in fvtrace: sleeps k·n², prints STUB_B·n² bytes and holds STUB_M·n² MiB (STUB_SHAPE: that
# shape alone), n = the size in the trace folder's name; exits STUB_RC (STUB_ONLY: for that command
# alone). `export` writes a page
# whose engine cannot start; `serve` with STUB_SERVE = a server that answers with that HTTP status
# after k·n² s (STUB_EMPTY: an empty document; STUB_DIES: it exits 7 once it answered the action). STUB_COUNT = a folder counting each command's runs per n: on run STUB_FAIL_RUN
# it exits 3, and with STUB_SLOW_RUN it sleeps on that run alone.
trace=""
for ((i = 1; i < $#; i++)); do [[ ${!i} == --trace ]] && { j=$((i + 1)); trace="${!j}"; }; done
dir="${trace%/trace.json}" n="${dir##*-}" shape="${dir##*/}"
if [[ $1 == serve && -n "${STUB_SERVE:-}" ]]; then
    exec python3 -c '
import http.server, json, os, sys, time
class Answer(http.server.BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        time.sleep(float(os.environ.get("STUB_K", "0")) * int(sys.argv[1]) ** 2)
        self.send_response(int(os.environ["STUB_SERVE"]))
        self.end_headers()
        kind = "details/1" if "details" in body else "evaluation/2"
        answer = {} if "STUB_EMPTY" in os.environ else {"schema": f"fvtrace.{kind}"}
        self.wfile.write(json.dumps(answer).encode())
        if "STUB_DIES" in os.environ and "action" in body:
            self.wfile.flush()
            os._exit(7)
    def log_message(self, *args):
        pass
s = http.server.HTTPServer(("127.0.0.1", 0), Answer)
print(f"Open http://fvtrace.localhost:{s.server_port}/#token=00", flush=True)
s.serve_forever()' "$n"
fi
if [[ -n "${STUB_COUNT:-}" ]]; then
    c="$STUB_COUNT/$1-$n"
    run=$(($(cat "$c" 2>/dev/null || echo 0) + 1))
    echo "$run" >"$c"
    [[ $run == "${STUB_FAIL_RUN:-}" ]] && exit 3
    [[ -n "${STUB_SLOW_RUN:-}" && $run != "$STUB_SLOW_RUN" ]] && STUB_K=0
fi
sleep "$(awk -v n="$n" -v k="${STUB_K:-0}" 'BEGIN { printf "%.3f", k * n * n }')"
[[ $1 == export ]] && printf '%s' '<script type="application/json" id="fvtrace-data">{"snapshot":{}}</script><script type="application/octet-stream" id="fvtrace-engine">AAAA</script>' >"$3"
[[ -n "${STUB_B:-}" ]] && head -c "$((STUB_B * n * n))" /dev/zero
if [[ -n "${STUB_M:-}" && ( -z "${STUB_SHAPE:-}" || $shape == "${STUB_SHAPE}"-* ) ]]; then
    exec python3 -c "import sys; b = bytearray($((STUB_M * n * n)) << 20); sys.exit(${STUB_RC:-0})"
fi
[[ -n "${STUB_ONLY:-}" && $1 != "${STUB_ONLY}" ]] && exit 0
exit "${STUB_RC:-0}"
STUB
    chmod +x "$stub"
    # A server that exits before it prints its link: the driver reports it. Bounded,
    # since a driver that misses the exit waits for a link that never comes (rc 124, no cause).
    STUB_RC=3 expect scale-gui-serve-exit 'fvtrace serve exited' \
        timeout 60 node tools/scale-gui.mjs "$stub" "$backup/wide-2" "$backup/page.html"
    # A stand-in GUI driver: the real one would wait a minute per step for a page that never comes.
    local gui="$backup/scale-gui-stub.mjs"
    cat >"$gui" <<'STUB'
const steps = ["first", "select", "details", "busy", "whatif", "select-busy"].flatMap((s) => [`served:${s}`, `page:${s}`]);
for (const s of [...steps, "page:startup"])
  process.stdout.write(`gui:${s} 0 ${s === "served:select" ? "0.500" : "0.010"} - 1024 0\n`);
STUB
    local run=(bash tools/scale.sh --assert --bin "$stub" --gui "$gui" --n "2 4" wide)
    STUB_RC=3 expect scale-rc 'FAIL wide check n=2: rc 3' "${run[@]}"
    STUB_RC=3 STUB_ONLY=plan expect scale-text 'FAIL wide plan n=2: rc 3' "${run[@]}"
    STUB_K=0.02 expect scale-ratio 'FAIL wide check n=2→4: ratio [0-9.]+ > 2.5 per doubling' "${run[@]}"
    STUB_K=0.02 expect scale-wall 'FAIL wide check n=4: wall [0-9.]+ s > 0.1 s' "${run[@]}" --max-wall 0.1
    STUB_K=0.2 expect scale-timeout 'FAIL wide check n=4: timeout after 1 s' "${run[@]}" --timeout 1
    STUB_M=20 expect scale-rss 'FAIL wide check n=2→4: rss ratio [0-9.]+ > 2.5 per doubling' "${run[@]}"
    STUB_B=100000 expect scale-bytes 'FAIL wide eval n=2→4: bytes ratio [0-9.]+ > 2.2 per doubling' \
        "${run[@]}"
    STUB_M=10 STUB_SHAPE=outcomes expect scale-rss-cap 'FAIL outcomes eval: rss [0-9]+ MiB > 1.5' \
        "${run[@]}" outcomes --max-ratio 100
    # The serve rows: a server that exits, one that never prints its link, one that answers an
    # error, one past the time limit; the page rows: an engine that cannot start.
    STUB_RC=3 expect scale-serve-exit 'FAIL wide serve n=2: rc 3' "${run[@]}"
    STUB_K=0.2 expect scale-serve-start 'FAIL wide serve n=4: timeout after 1 s' "${run[@]}" --timeout 1
    STUB_SERVE=500 expect scale-serve-status 'FAIL wide serve:action n=2: rc 500' "${run[@]}"
    STUB_SERVE=200 STUB_K=0.2 expect scale-serve-timeout 'FAIL wide serve:action n=4: timeout after 1 s' \
        "${run[@]}" --timeout 1
    STUB_SERVE=200 STUB_EMPTY=1 expect scale-serve-empty 'FAIL wide serve:action n=2: rc 1' "${run[@]}"
    STUB_SERVE=200 STUB_DIES=1 expect scale-serve-dies 'FAIL wide serve:whatif|FAIL wide serve:action n=2: rc 7' \
        "${run[@]}"
    expect scale-page 'FAIL wide page n=2: rc 2' "${run[@]}"
    allow scale-page-answers node --test tools/probes/scale-page.test.mjs
    # An instrument that fails (its exit status alone tells) fails the run it measured; the
    # generator's failure is no empty list of shapes, and a shape without items times nothing.
    # shellcheck disable=SC2016 # the stand-ins' own scripts
    {
        PATH="$(stand_in wc '"$real" "$@" >/dev/null; exit 7')" \
            expect scale-no-bytes 'FAIL wide check n=2: no output size' "${run[@]}"
        STUB_SERVE=200 PATH="$(stand_in awk '[[ $* == *VmHWM* ]] && exit 7; exec "$real" "$@"')" \
            expect scale-no-rss 'FAIL wide serve n=2: no memory reading' "${run[@]}"
        # Each instrument prints its reading, then fails.
        STUB_SERVE=200 PATH="$(stand_in wc '"$real" "$@"; exit 7')" \
            expect scale-bad-bytes 'FAIL wide serve n=2: no output size' "${run[@]}"
        STUB_SERVE=200 PATH="$(stand_in awk '"$real" "$@"; rc=$?; [[ $* == *VmHWM* ]] && exit 7; exit $rc')" \
            expect scale-bad-rss 'FAIL wide serve n=2: no memory reading' "${run[@]}"
        STUB_SERVE=200 PATH="$(stand_in awk '"$real" "$@"; rc=$?; [[ $* == *"%.6f\", b - a"* ]] && exit 7; exit $rc')" \
            expect scale-bad-wall 'FAIL wide serve n=2: no wall time' "${run[@]}"
        PATH="$(stand_in node '[[ $1 == */scale.mjs && $2 == shapes ]] && { echo wide; exit 7; }; exec "$real" "$@"')" \
            expect scale-no-shapes 'the generator lists no shape wide' \
            bash tools/scale.sh --assert --bin "$stub" --n 2
        PATH="$(stand_in node '"$real" "$@" || exit; [[ $1 == */scale.mjs && $# -eq 4 ]] && rm -f "$4/items.txt"; exit 0')" \
            expect scale-no-items 'wide names no item to time' "${run[@]}"
    }
    # A trace written over another shape's keeps none of its optional files.
    # shellcheck disable=SC2016 # the check's own script
    allow scale-stale-files bash -c 'for s in invalid whatif receipts; do node tools/scale.mjs "$s" 3 "$1" || exit 2; done
        ! ls "$1" | grep -E "^(action|whatif|no-board).txt$"' _ "$backup/reused"
    # Runs: a failure on the second run fails the row; a slow first run fails one run alone and
    # passes as the fastest of three.
    STUB_COUNT="$(mktemp -d -p "$backup")" STUB_FAIL_RUN=2 expect scale-runs-failed \
        'FAIL wide check n=2: rc 3' "${run[@]}"
    STUB_COUNT="$(mktemp -d -p "$backup")" STUB_SLOW_RUN=1 STUB_K=0.02 expect scale-runs-one \
        'FAIL wide check n=4: wall [0-9.]+ s > 0.1 s' "${run[@]}" --max-wall 0.1 --runs 1
    # shellcheck disable=SC2016 # the check's own script
    STUB_COUNT="$(mktemp -d -p "$backup")" STUB_SLOW_RUN=1 STUB_K=0.02 allow scale-runs-fastest \
        bash -c 'out="$("$@")"; grep -Eq "^wide +4 .* check +0 " <<<"$out" &&
            ! grep -q "FAIL wide check n=4: wall" <<<"$out"' _ "${run[@]}" --max-wall 0.1
    # The stand-in GUI driver's served selection takes 0.5 s against its 0.1 s bound; the other's
    # passes the bound by less than the table shows.
    local gclose="$backup/scale-gui-close.mjs"
    expect scale-gui-bound 'FAIL wide gui:served:select n=2: wall 0.500 s > 0.1 s' "${run[@]}"
    sed 's/"0.500"/"0.100400"/' "$gui" >"$gclose"
    expect scale-gui-close 'FAIL wide gui:served:select n=2: wall 0.100400 s > 0.1 s' \
        "${run[@]}" --gui "$gclose"
    local gexit="$backup/scale-gui-exit.mjs"
    sed 's/s === "served:select" ? "0.500" : "0.010"/"0.010"/' "$gui" >"$gexit"
    printf 'process.exit(Number(process.env.GUI_RC));\n' >>"$gexit"
    GUI_RC=3 expect scale-gui-session-rc 'FAIL wide gui:served:select n=2: rc 3' \
        bash tools/scale.sh --assert --bin "$stub" --n 2 --gui "$gexit" wide
    GUI_RC=124 expect scale-gui-session-timeout 'FAIL wide gui:served:select n=2: timeout after' \
        bash tools/scale.sh --assert --bin "$stub" --n 2 --gui "$gexit" wide
    # A shape whose page shows no board (no-board.txt: invalid) demands no GUI row; wide demands them
    # from the same driver (one that times nothing: each demanded row reads rc 3).
    # shellcheck disable=SC2016 # the inner script's own expansions
    GUI_RC=3 allow scale-no-board bash -c 'o="$(bash tools/scale.sh --runs 1 --bin "$1" --n 2 --gui "$2" wide invalid)"
        grep -qE "^wide +2 .* gui:page:startup +3 " <<<"$o" && grep -qE "^invalid +2 .* serve " <<<"$o" &&
            ! grep -qE "^invalid .* gui:" <<<"$o"' _ "$stub" "$gexit"
    # A row that exits 0 without a wall time fails (fastest picks such a run: scale-runs-pick).
    local gnowall="$backup/scale-gui-nowall.mjs"
    sed 's/"0.500"/"-"/' "$gui" >"$gnowall"
    expect scale-gui-no-wall 'FAIL wide gui:served:select n=2: no wall time' \
        bash tools/scale.sh --assert --bin "$stub" --n 2 --gui "$gnowall" wide
    # A GUI session whose second run exits 3: every step of that session fails.
    local gflaky="$backup/scale-gui-flaky.mjs"
    cat >"$gflaky" <<'STUB'
import { readFileSync, writeFileSync } from "node:fs";
let run = 1;
try { run += Number(readFileSync(process.env.GUI_COUNT, "utf8")); } catch {}
writeFileSync(process.env.GUI_COUNT, String(run));
const steps = ["first", "select", "details", "busy", "whatif", "select-busy"].flatMap((s) => [`served:${s}`, `page:${s}`]);
for (const s of [...steps, "page:startup"]) process.stdout.write(`gui:${s} 0 0.010 - 1024 0\n`);
process.exit(run === 2 ? 3 : 0);
STUB
    GUI_COUNT="$backup/gui-count" expect scale-runs-session 'FAIL wide gui:served:select n=2: rc 3' \
        bash tools/scale.sh --assert --bin "$stub" --n 2 --gui "$gflaky" wide
    # A shape with experiments adds the experiment + action steps: its row is graded at its own 1 s
    # bound, and a driver that times no action fails.
    local gexp="$backup/scale-gui-experiment.mjs"
    cat >"$gexp" <<'STUB'
const steps = ["first", "select", "details", "busy", "whatif", "select-busy", "experiment"];
for (const s of [...steps.flatMap((x) => [`served:${x}`, `page:${x}`]), "page:startup"])
  process.stdout.write(`gui:${s} 0 ${s === "served:experiment" ? "1.500" : "0.010"} - 1024 0\n`);
STUB
    expect scale-gui-experiment 'FAIL outcomes gui:served:experiment n=2: wall 1.500 s > 1 s' \
        bash tools/scale.sh --assert --bin "$stub" --n "2 4" --gui "$gexp" outcomes
    expect scale-gui-action 'FAIL outcomes gui:served:action n=2: rc 1' \
        bash tools/scale.sh --assert --bin "$stub" --n 2 --gui "$gexp" outcomes
    # The real binary + driver: every demanded row is there and answered. Its times say nothing here
    # (the host may be loaded), so each bound is wide.
    allow scale-pass bash tools/scale.sh --assert --n "2 4" --max-ratio 100 --loose 100 wide outcomes
}

# tools/compare.sh (cross-revision byte equality): stand-ins that differ in one place each
# (tools/probes/compare.test.mjs), one compared with itself, a run past the time limit.
probe_compare() {
    allow compare-differences node --test tools/probes/compare.test.mjs
    local same="$backup/same-json"
    cat >"$same" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' '{"schema":"fvtrace.evaluation/2","actions":[{"id":"a"}],"experiments":[],"claims":[{"id":"c"}],"facts":[]}'
STUB
    chmod +x "$same"
    allow compare-same bash tools/compare.sh "$same" "$same"
    # Equal partial output proves nothing: both stall alike.
    local slow="$backup/slow-whatif"
    { cat "$same"; printf '[[ " $* " != *" O9=proved "* ]] || sleep 3\n'; } >"$slow"
    chmod +x "$slow"
    expect compare-timeout 'TIMEOUT new self eval --whatif O9=proved' \
        bash tools/compare.sh --timeout 1 "$slow" "$slow" wide
    # shellcheck disable=SC2016 # the stand-in's own script
    PATH="$(stand_in node '[[ $2 == shapes ]] && exit 7; exec "$real" "$@"')" \
        expect compare-no-shapes 'the generator lists no shape' bash tools/compare.sh "$same" "$same"
}

# tools/release.sh check (each CI build's archive + each downloaded release archive): a digest that
# differs, an archive whose program reports another version, a missing license text, a Linux binary
# past the glibc floor. The macOS + Windows floors fire on their own platforms alone (CI plants).
probe_release() {
    local dist="$backup/dist" version a
    version="$(fvtrace_version)"
    a="fvtrace-$version-linux-x86_64"
    allow release-package env DIST="$dist" bash tools/release.sh package linux-x86_64
    keep "$dist/$a.tar.gz.sha256"
    sed -i -E 's/^[0-9a-f]{64}/'"$(printf '0%.0s' {1..64})"'/' "$dist/$a.tar.gz.sha256"
    expect release-digest "$a.tar.gz: sha256 differs" bash tools/release.sh check "$dist" linux-x86_64 "$version"
    # Repacked as 9.9.9 (its program still says $version), then without one license text.
    local tree="$backup/repack"
    mkdir -p "$tree" && tar -xzf "$dist/$a.tar.gz" -C "$tree" && mv "$tree/$a" "$tree/fvtrace-9.9.9-linux-x86_64"
    repack() {
        (cd "$tree" && tar -czf "$dist/fvtrace-9.9.9-linux-x86_64.tar.gz" fvtrace-9.9.9-linux-x86_64)
        (cd "$dist" && sha256sum fvtrace-9.9.9-linux-x86_64.tar.gz >fvtrace-9.9.9-linux-x86_64.tar.gz.sha256)
    }
    repack
    expect release-version "fvtrace --version printed \"fvtrace $version\", not \"fvtrace 9.9.9\"" \
        bash tools/release.sh check "$dist" linux-x86_64 9.9.9
    local texts="$tree/fvtrace-9.9.9-linux-x86_64/licenses"
    cp "$texts/hacl-star-mit.txt" "$backup/mit" && echo planted >"$texts/hacl-star-mit.txt" && repack
    expect release-license-text 'licenses/hacl-star-mit.txt is not the one license text with "HACL\* Contributors"' \
        bash tools/release.sh check "$dist" linux-x86_64 9.9.9
    cp "$texts/mimalloc.txt" "$backup/mimalloc" && cp "$backup/mit" "$texts/mimalloc.txt" && cp "$backup/mit" "$texts/hacl-star-mit.txt" && repack
    expect release-license-twice 'is not the one license text with ' \
        bash tools/release.sh check "$dist" linux-x86_64 9.9.9
    cp "$backup/mimalloc" "$texts/mimalloc.txt"
    cp "$backup/mit" "$texts/hacl-star-mit.txt" && rm "$texts/musl.txt" && mkdir "$texts/musl.txt" && repack
    expect release-license-folder 'fvtrace-9.9.9-linux-x86_64.tar.gz lacks licenses/musl.txt' \
        bash tools/release.sh check "$dist" linux-x86_64 9.9.9
    rmdir "$texts/musl.txt" && repack
    expect release-license 'fvtrace-9.9.9-linux-x86_64.tar.gz lacks licenses/musl.txt' \
        bash tools/release.sh check "$dist" linux-x86_64 9.9.9
    # This host's program under another CPU's name, then an inspector that cannot list its libraries.
    expect release-machine 'fvtrace is a program for "elf64-x86-64", not elf64-littleaarch64' \
        env DIST="$dist" bash tools/release.sh package linux-arm64
    mkdir -p "$backup/no-objdump"
    # shellcheck disable=SC2016 # the stub's own expansions
    printf '#!/bin/sh\n[ "$1" = -p ] && exit 42\nexec %q "$@"\n' "$(command -v objdump)" >"$backup/no-objdump/objdump"
    chmod +x "$backup/no-objdump/objdump"
    expect release-libraries 'cannot read the libraries that fvtrace needs' \
        env PATH="$backup/no-objdump:$PATH" bash tools/release.sh check "$dist" linux-x86_64 "$version"
    keep tools/release.sh
    sed -i 's/^glibc_max=.*/glibc_max=2.16/' tools/release.sh
    expect release-glibc 'needs GLIBC_2\.17, newer than the floor 2\.16' \
        bash tools/release.sh check "$dist" linux-x86_64 "$version"
}

# The lock checks (tools/wasm.lock in fvtrace-wasm, tools/tools.lock in tools/fetch-tools.sh)
# refuse a half-bumped lock: Renovate PR #5's edit = one line's version token alone.
probe_locks() {
    keep tools/wasm.lock
    sed -i -E 's/^emsdk [^ ]+ (linux-x86_64 )/emsdk 99.0.0 \1/' tools/wasm.lock
    expect lock-wasm-half-bump 'tools/wasm.lock: emsdk lines name versions .*99\.0\.0' engine_build
    keep tools/tools.lock
    sed -i -E 's/^actionlint [^ ]+ (linux-x86_64 )/actionlint 99.0.0 \1/' tools/tools.lock
    expect lock-tools-half-bump 'fetch-tools: actionlint lines name versions' bash tools/fetch-tools.sh
    # Every line of the tool bumped, its URLs left; a pre-release tag on another platform's line; a line
    # with a sixth field; a second line for a platform; a name without a pin beside one that has.
    keep tools/tools.lock
    sed -i -E 's/^actionlint 1\.([0-9]+)\.([0-9])[0-9]* /actionlint 1.\1.\2 /' tools/tools.lock
    expect lock-tools-url-prefix 'actionlint linux-x86_64: .* is not in the release of version' bash tools/fetch-tools.sh
    keep tools/tools.lock
    sed -i -E '/^elan-init .* darwin-aarch64 /s|(download/v[0-9.]+)/|\1-rc.1/|' tools/tools.lock
    expect lock-tools-url-tag 'elan-init darwin-aarch64: .* is not in the release of version' bash tools/fetch-tools.sh
    keep tools/tools.lock
    sed -i -E '/^zizmor .* darwin-x86_64 /s/$/ planted/' tools/tools.lock
    expect lock-tools-line 'tools.lock:[0-9]+: not NAME VERSION PLATFORM SHA256 URL' bash tools/fetch-tools.sh
    keep tools/tools.lock
    sed -i -E 's/^(shellcheck .*) darwin-x86_64 /\1 darwin-aarch64 /' tools/tools.lock
    expect lock-tools-twice 'shellcheck has two lines for darwin-aarch64' bash tools/fetch-tools.sh
    expect lock-tools-missing 'no pinned tool matches [a-z0-9_-]+ planted-absent$' \
        bash tools/fetch-tools.sh actionlint planted-absent
}

# tools/pin-tool.sh over a planted release (a `curl` that prints it): one asset per pinned platform.
probe_pin_tool() {
    local d="$backup/pin-tool" asset
    mkdir -p "$d/tools" "$d/bin"
    cp tools/{pin-tool.sh,tools.lock} "$d/tools/"
    printf '#!/bin/sh\ncat %q\n' "$d/release.json" >"$d/bin/curl"
    chmod +x "$d/bin/curl"
    # One "OS ARCH" asset per argument.
    release() {
        for asset in "$@"; do
            jq -n --arg n "actionlint_8.0.0_${asset/ /_}.tar.gz" --arg d "sha256:$(printf 'a%.0s' {1..64})" \
                '{name: $n, digest: (if $n | test("none") then null else $d end), browser_download_url: "https://github.com/rhysd/actionlint/releases/download/v8.0.0/\($n)"}'
        done | jq -s '{assets: .}' >"$d/release.json"
    }
    release 'linux amd64' 'linux x86_64' 'darwin amd64' 'darwin arm64'
    expect pin-tool-platforms 'actionlint 8.0.0 has no single asset with a digest for linux-aarch64' \
        env PATH="$d/bin:$PATH" bash "$d/tools/pin-tool.sh" actionlint 8.0.0
    # A second asset of a platform, without a digest.
    release 'linux amd64' 'linux arm64' 'darwin amd64' 'darwin arm64' 'linux x86_64_none'
    expect pin-tool-no-digest 'actionlint 8.0.0 has no single asset with a digest for linux-x86_64' \
        env PATH="$d/bin:$PATH" bash "$d/tools/pin-tool.sh" actionlint 8.0.0
    allow pin-tool-kept cmp tools/tools.lock "$d/tools/tools.lock"
    release 'linux amd64' 'linux arm64' 'darwin amd64' 'darwin arm64' 'windows amd64'
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow pin-tool env PATH="$d/bin:$PATH" bash -c 'bash "$1/tools/pin-tool.sh" actionlint 8.0.0 &&
        [[ "$(grep -c "^actionlint 8.0.0 " "$1/tools/tools.lock")" -eq 4 ]]' _ "$d"
}

# The step ledger (tools/gate-ledger.sh): a red stage stays listed until a class rules it, the
# green beside it never is; a class outside the four is refused; the summary counts both rows,
# the green one's measured seconds + the red one's class.
probe_ledger() {
    local log="$backup/ledger.tsv" lg=(env GATE_LEDGER="$backup/ledger.tsv" bash tools/gate-ledger.sh)
    (ledger="$log" && ledger_begin probe && stage planted-red false && stage planted-green sleep 0.2) >/dev/null
    expect ledger-unclassified $'\tprobe\tplanted-red\t' "${lg[@]}" reds
    expect ledger-class 'class must be product, gate, flake or planted' "${lg[@]}" classify planted-red bogus
    "${lg[@]}" classify planted-red planted
    allow ledger-classified "${lg[@]}" reds
    # Columns after the step: runs seconds reds product gate flake planted unclassified.
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow ledger-summary bash -c '
        s="$("$@" summary)" || exit 1
        grep -E "^planted-green +1 +(0\.[2-9]|[1-9][0-9]*\.[0-9]) +0 " <<<"$s" &&
            grep -E "^planted-red +1 +[0-9.]+ +1 +0 +0 +0 +1 +0$" <<<"$s"' _ "${lg[@]}"
    # Two runs begun in the same second on one tree share a row key: one class rules the newer one.
    printf 'D\tT\tprobe\tsame-key\t%s\tred\n' 1.0 2.0 | "${lg[@]}" append
    "${lg[@]}" classify same-key product
    expect ledger-same-key $'\tprobe\tsame-key\t1.0\t' "${lg[@]}" reds
    # A ledger that cannot be read holds unknown reds.
    rm -f -- "$log"
    mkdir "$log"
    expect ledger-unread 'gate-ledger: cannot read ' "${lg[@]}" reds
    rmdir "$log"
    allow ledger-none "${lg[@]}" reds
    # Every stage's closing line names its verdict + wall-clock (.agent/law/late.md Gate).
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow stage-line bash -c 'source tools/gate.sh; ledger=""; stage planted true | grep -qxE "planted rc=0 [0-9]+\.[0-9]s"'
}

probe_c_headers() {
    local cc="$backup/cc" log="$backup/cc.log" count
    printf '#!/usr/bin/env bash\nprintf "compile\\n" >>%q\nexec cc "$@"\n' "$log" >"$cc"
    chmod +x "$cc"
    : >"$log"
    allow c-header-baseline env CC="$cc" lake build fvtracec
    keep c/hacl/Hacl_Hash_SHA2.h
    printf '\n#error PROBE_C_HEADER_MUST_REBUILD\n' >>c/hacl/Hacl_Hash_SHA2.h
    expect c-header-change 'PROBE_C_HEADER_MUST_REBUILD' env CC="$cc" lake build fvtracec
    allow c-header-restored env CC="$cc" lake build fvtracec
    count="$(wc -l <"$log")"
    allow c-header-compiled test "$count" -gt 0
    allow c-header-unchanged env CC="$cc" lake build fvtracec
    allow c-header-cached test "$(wc -l <"$log")" -eq "$count"
}

# A shim definition with a parameter that Lean's generated C passes no argument for.
probe_c_abi() {
    keep c/fvtrace_digest.c
    sed -i 's/^LEAN_EXPORT lean_obj_res fvtrace_sha256_new(void)/LEAN_EXPORT lean_obj_res fvtrace_sha256_new(lean_obj_arg world)/' \
        c/fvtrace_digest.c
    expect c-abi 'conflicting types for .fvtrace_sha256_new' c_abi
    # One fuzz target's own export (the driver reads one per build).
    keep .lake/build/ir/FvtraceFuzz.c
    sed -i -E 's/(fvtrace_fuzz_json\(lean_object\*)( v_input[a-z0-9_]*)?\)/\1\2, uint8_t)/' .lake/build/ir/FvtraceFuzz.c
    expect c-abi-fuzz 'conflicting types for .fvtrace_fuzz_json' c_abi
}

# The fast gate skips the engine stage while `engine_key` holds: a changed engine input must change
# the key, an untouched tree must keep it.
probe_fast_engine() {
    # shellcheck disable=SC2016 # the inner script's own expansions
    local key f same=(bash -c 'source tools/gate.sh; k="$(engine_key)" || { echo "engine input unread"; exit 2; }
        [[ "$k" == "$1" ]] || { echo "engine inputs changed"; exit 1; }' _)
    key="$(bash -c 'source tools/gate.sh; engine_key')" || return 1
    allow fast-engine-key-stable "${same[@]}" "$key"
    for f in tests/engine/loader.test.mjs examples/synthetic/project/proofs/Contrast.lean \
        tests/fuzz/page/plan schema/trace.schema.json .lake/build/wasm/engine.b64 .lake/build/bin/fvtrace; do
        keep "$f"
        printf '// planted\n' >>"$f"
        expect "fast-engine-key-${f##*/}" 'engine inputs changed' "${same[@]}" "$key"
    done
    keep tests/engine/planted.test.js
    printf 'throw Error("planted");\n' >tests/engine/planted.test.js
    expect fast-engine-key-new-test 'engine inputs changed' "${same[@]}" "$key"
    keep .lake/build/wasm/engine.b64
    rm .lake/build/wasm/engine.b64
    expect fast-engine-key-unread 'engine input unread' "${same[@]}" "$key"
    # shellcheck disable=SC2016 # the stand-in's own script
    PATH="$(stand_in git '[[ $1 == ls-files ]] && { printf "web/engine.js\0"; exit 2; }; exec "$real" "$@"')" \
        expect fast-engine-key-cut 'engine input unread' "${same[@]}" "$key"
}

# Every pinned scanner missing from .tools/bin (a fetch that installs none) while the host holds
# each: the fast gate's scanner stages + `workflows` fail, and no host copy runs.
probe_fast_tools() {
    local d="$backup/fast-tools" name run
    mkdir -p "$d/tools" "$d/host"
    cp tools/{gate.sh,lean-env.sh,lib.sh,fast-gate.sh,tools.lock} "$d/tools/"
    : >"$d/tools/fetch-tools.sh"
    while read -r name; do
        printf '#!/bin/sh\necho %s >>%q\n' "$name" "$d/ran" >"$d/host/$name"
        chmod +x "$d/host/$name"
    done < <(awk 'NF && $1 !~ /^#/ { print $1 }' tools/tools.lock | sort -u)
    cat >>"$d/tools/gate.sh" <<'STUB'
for name in $(stage_names); do
    case $name in
        tools | secrets | shell | workflows) ;;
        *) eval "${name//-/_}() { :; }" ;;
    esac
done
engine_key() { echo key; }
STUB
    run=(env GATE_LEDGER= PATH="$d/host:$PATH" bash)
    expect fast-gate-host-scanner '^FAILED: tools secrets shell$' "${run[@]}" "$d/tools/fast-gate.sh"
    # shellcheck disable=SC2016 # the inner script's own expansions
    expect workflows-host-scanner 'tools: zizmor resolves to "[^"]*/host/zizmor", not ' \
        "${run[@]}" -c 'source "$1/tools/gate.sh"; workflows' _ "$d"
    allow host-scanner-unrun test ! -e "$d/ran"
}

# The side-by-side group (tools/gate.sh TOGETHER): a red stage in it reaches `failed`, its log + rc
# print, a green one stays green.
probe_together() {
    # shellcheck disable=SC2016 # the inner script's own expansions
    local run=(env GATE_LEDGER= bash -c 'source tools/gate.sh; ledger_begin probe
        code="$1"; meta() { echo "planted meta failure"; return "$code"; }
        together_start meta spec; together_finish
        [[ ${#failed[@]} -eq 0 ]] || { echo "failed: ${failed[*]}"; exit 1; }' _)
    allow together-green "${run[@]}" 0
    expect together-red '^failed: meta$' "${run[@]}" 3
}

# A stage is green only over checks that ran: an empty selection, a suite whose tests were all
# skipped or left out by a filter, a focus on no area, an argument that names no shard, a list that
# git could not read each fail.
probe_empty_inputs() {
    local empty="$backup/empty-tests/" repo="$backup/empty-repo"
    mkdir -p "$empty" "$repo"
    git -C "$repo" init -q
    mkdir -p "$repo/tools" && cp tools/{lean-style,lib}.sh "$repo/tools/"
    # shellcheck disable=SC2016 # the inner script's own expansions
    expect empty-node-tests 'no test file in' \
        bash -c 'source tools/gate.sh; node_tests "$1"' _ "$empty"
    expect empty-lean-style 'no Lean file selected' bash "$repo/tools/lean-style.sh"
    printf 'import { test } from "node:test";\nvoid test.skip("planted", () => { throw Error("planted"); });\n' \
        >"$empty/skip.test.mjs"
    # shellcheck disable=SC2016 # the inner script's own expansions
    local nodes=(bash -c 'source tools/gate.sh; node_tests "$1"' _ "$empty")
    expect empty-node-skip 'a test was skipped' "${nodes[@]}"
    printf 'export {};\n' >"$empty/skip.test.mjs"
    expect empty-node-file 'a file ran no test' "${nodes[@]}"
    keep tests/e2e/planted.spec.js
    printf 'import { test } from "@playwright/test";\ntest.skip("planted", () => {});\n' >tests/e2e/planted.spec.js
    expect empty-e2e-skip '1 skipped: every test runs' playwright test tests/e2e/planted.spec.js
    expect empty-lean-focus 'FVTRACE_TEST_AREAS: this suite has no area typo' \
        env FVTRACE_TEST_AREAS=typo .lake/build/bin/fvtrace-tests
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow gate-inherited-focus env FVTRACE_TEST_AREAS=args NODE_OPTIONS=--test-name-pattern=none \
        bash -c 'source tools/gate.sh; [[ -z "${FVTRACE_TEST_AREAS+set}${NODE_OPTIONS+set}" ]]'
    expect gate-shard-lines 'usage: tools/gate.sh' env GATE_LEDGER= bash tools/gate.sh --shard $'checks\nlean'
    printf '#!/bin/sh\necho planted git failure >&2\nexit 2\n' >"$backup/git" && chmod +x "$backup/git"
    expect empty-filler 'filler: git grep failed' with_path "$backup" filler
    expect empty-leftovers 'git cannot list the untracked files' with_path "$backup" leftovers ''
    expect empty-shell 'shell_files: its list is incomplete' with_path "$backup" shell
    expect empty-lean-list 'git: its list is incomplete' with_path "$backup" lean_style
    rm "$backup/git"
    keep planted-é.sh
    # shellcheck disable=SC2016 # the planted script's text
    printf '#!/bin/sh\necho $1\n' >planted-é.sh
    expect shell-name 'planted-.*SC2086|SC2086' shell
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow node-colored env FORCE_COLOR=1 bash -c 'source tools/gate.sh; node_tests tests/skill/'
}

# lean.md layout: a Spec file importing Proofs or holding a theorem + a shipped module importing
# Lean each fail lean-style.
probe_layout() {
    # Two spaces after `import`: any spelling that Lean reads counts.
    keep Fvtrace/Spec/Fast.lean
    printf 'import  Fvtrace.Proofs.Answers\n' | cat - Fvtrace/Spec/Fast.lean >"$backup/spec" &&
        cp "$backup/spec" Fvtrace/Spec/Fast.lean
    expect layout-spec-imports-proofs '^Fvtrace/Spec/Fast.lean: imports the proofs' lean_style
    keep Fvtrace/Render.lean
    printf 'import  Lean.Data.Json\n' | cat - Fvtrace/Render.lean >"$backup/render" &&
        cp "$backup/render" Fvtrace/Render.lean
    expect layout-shipped-lean '^Fvtrace/Render.lean: shipped module imports Lean.Data.Json$' lean_style
    keep Fvtrace/Render.lean
    printf 'import "Lean"\n' | cat - Fvtrace/Render.lean >"$backup/render" &&
        cp "$backup/render" Fvtrace/Render.lean
    expect layout-unread '^Fvtrace/Render.lean: Lean cannot read its imports$' lean_style
    keep Main.lean
    printf 'import FvtraceFuzz\n' | cat - Main.lean >"$backup/main" && cp "$backup/main" Main.lean
    expect layout-ships-fuzz '^Main.lean: imports the fuzz targets' lean_style
}

probe_mutate() { allow mutation-scanner node --test tools/probes/mutate.test.mjs; }
probe_install() { allow install-attempt-bound bash tests/tools/install-bound.sh; }
probe_load() {
    allow load-fractional-floor bash tests/tools/load-floor.sh
    allow load-interrupt-cleanup python3 -I tests/tools/load-cleanup.py
}
probe_release_tmpdir() {
    local dist="$backup/dist" tmp="$backup/tmp'quoted" version
    version="$(fvtrace_version)"
    mkdir -p "$tmp"
    allow release-tmpdir-package env DIST="$dist" bash tools/release.sh package linux-x86_64
    allow release-tmpdir-quoted env TMPDIR="$tmp" bash tools/release.sh check "$dist" linux-x86_64 "$version"
    allow release-tmpdir-clean test -z "$(ls -A "$tmp")"
    keep .planted-tmp
    mkdir .planted-tmp
    allow release-tmpdir-relative env TMPDIR=./.planted-tmp \
        bash tools/release.sh check "$dist" linux-x86_64 "$version"
    # A digest names the file alone: written under a folder with a backslash, right in any other.
    local slash="$backup/a\\b"
    mkdir -p "$slash" && cp "$dist"/*.tar.gz "$slash/"
    # shellcheck disable=SC2016 # the inner script's own expansions
    allow release-digest-folder bash -c 'source tools/lib.sh
        [[ "$(sha256 "$1/$3")" == "$(sha256 "$2/$3")" ]]' _ "$dist" "$slash" \
        "fvtrace-$version-linux-x86_64.tar.gz"
}

# Gate `fuzz` (fvtrace-fuzz replay over tests/fuzz): a planted parser bug + its crash input fail it
# naming the target + file; a folder naming no target, an emptied target + a run without
# LEAN_ABORT_ON_PANIC fail it too. The bug plant rebuilds fvtrace-fuzz's closure (about 1 min), then
# the restored tree rebuilds + replays clean.
fuzz_rebuilt() { lake build «fvtrace-fuzz» >/dev/null && fuzz; }
# $1 = 1 when a campaign build must compile the digest shim, 0 when it must reuse it; the compiler =
# probe_fuzz's stand-in.
fuzz_compiles() {
    local cc="$backup/fuzz-cc" log="$backup/fuzz-cc.log"
    : >"$log"
    FUZZ_CC="$cc" FUZZ_CXX="$cc" FUZZ_CC_LOG="$log" FUZZ_OUT="$backup/fuzz-out" \
        bash tools/fuzz.sh build digest || return 2
    printf 'compiled %s\n' "$(tr '\n' ' ' <"$log")"
    [[ "$(grep -c '^c/fvtrace_digest.c$' "$log")" == "$1" ]]
}
probe_fuzz() {
    local corpus="$backup/fuzz" replay=(env LEAN_ABORT_ON_PANIC=1 .lake/build/bin/fvtrace-fuzz replay)
    cp -R tests/fuzz "$corpus"
    allow fuzz-clean "${replay[@]}" "$corpus"
    mkdir "$corpus/bogus" && printf x >"$corpus/bogus/x"
    expect fuzz-unknown-target 'FAIL .*/bogus: no target is named bogus' "${replay[@]}" "$corpus"
    rm -r "$corpus/bogus" "$corpus/digest"
    expect fuzz-empty-target 'fuzz-replay digest: FAIL no inputs' "${replay[@]}" "$corpus"
    keep tools/fuzz.sh
    sed -i 's/^\(targets=(.*\) digest)$/\1)/' tools/fuzz.sh
    expect fuzz-campaign-targets 'tools/fuzz.sh lists other targets than the replay' fuzz
    expect fuzz-panic-env 'set LEAN_ABORT_ON_PANIC=1' env -u LEAN_ABORT_ON_PANIC \
        .lake/build/bin/fvtrace-fuzz replay tests/fuzz
    # The campaign build recompiles what a changed header reaches (a stand-in compiler that writes
    # down each source it compiles: the sanitizers' runtime is no part of the question).
    local cc="$backup/fuzz-cc"
    cat >"$cc" <<'STUB'
#!/usr/bin/env bash
if [[ $1 == --version ]]; then echo stand-in; exit; fi
while (($#)); do
    case "$1" in
    -c) printf '%s\n' "$2" >>"$FUZZ_CC_LOG" ;;
    -o) : >"$2" ;;
    esac
    shift
done
STUB
    chmod +x "$cc"
    allow fuzz-objects-built fuzz_compiles 1
    allow fuzz-objects-reused fuzz_compiles 0
    keep c/hacl/Hacl_Krmllib.h
    printf '\n// planted\n' >>c/hacl/Hacl_Krmllib.h
    allow fuzz-objects-header fuzz_compiles 1
    keep Fvtrace/Json.lean
    keep tests/fuzz/json/planted-crash
    sed -i 's/| some 110 => out := out.push 10; j := j + 2/| some 110 => out := out.push 11; j := j + 2/' \
        Fvtrace/Json.lean
    printf '"a\\u000ab"' >tests/fuzz/json/planted-crash
    expect fuzz-crash-input 'fuzz-replay json: FAIL tests/fuzz/json/planted-crash: property' fuzz_rebuilt
    allow fuzz-restored fuzz_rebuilt
}

# tools/repo-settings.sh reads GitHub through gh: a stub gh answers each path from a file under
# GH_STUB (no file = the request fails, as GitHub's 404 does).
# repo_settings_state DIR ADMIN SCANNING REPORTING ALERTS: what the stub's repository o/r answers.
repo_settings_state() {
    local api="$1/api/repos/o"
    mkdir -p "$api/r"
    printf '{"permissions":{"admin":%s},"security_and_analysis":{"secret_scanning":{"status":"%s"},' \
        "$2" "$3" >"$api/r.json"
    printf '"secret_scanning_push_protection":{"status":"enabled"}}}\n' >>"$api/r.json"
    printf '{"enabled":%s}\n' "$4" >"$api/r/private-vulnerability-reporting.json"
    rm -f "$api/r/vulnerability-alerts.json"
    [[ "$5" == off ]] || : >"$api/r/vulnerability-alerts.json"
}
repo_settings_run() {
    env GH_STUB="$1/api" PATH="$1/bin:$PATH" bash tools/repo-settings.sh o/r
}
probe_repo_settings() {
    local dir="$backup/repo-settings"
    mkdir -p "$dir/bin"
    cat >"$dir/bin/gh" <<'STUB'
#!/usr/bin/env bash
# gh api [--silent] PATH: the file of that path under $GH_STUB, or rc 1.
[[ "${1:-}" == api ]] || exit 2
path="" silent=0
for a in "${@:2}"; do
    [[ "$a" == repos/* ]] && path="$a"
    [[ "$a" == --silent ]] && silent=1
done
[[ -f "$GH_STUB/$path.json" ]] || exit 1
[[ $silent -eq 1 ]] || cat "$GH_STUB/$path.json"
STUB
    chmod +x "$dir/bin/gh"
    repo_settings_state "$dir" true enabled true on
    allow repo-settings-on repo_settings_run "$dir"
    repo_settings_state "$dir" true enabled false on
    expect repo-settings-reporting 'OFF  private vulnerability reporting' repo_settings_run "$dir"
    repo_settings_state "$dir" true disabled true on
    expect repo-settings-scanning 'OFF  secret scanning \(read: disabled\)' repo_settings_run "$dir"
    repo_settings_state "$dir" true enabled true off
    expect repo-settings-alerts 'OFF  Dependabot alerts' repo_settings_run "$dir"
    repo_settings_state "$dir" false enabled true on
    expect repo-settings-hidden 'may not administer o/r' repo_settings_run "$dir"
}

# tools/ci-state.sh reads the runs through gh: a stub gh answers `gh run list … --event E …` from
# $GH_STUB/E.json (no file = the request fails), and refuses a call that names another repository
# or branch or leaves runs in progress in the list.
# ci_state_runs DIR EVENT ROW…: ROW = WORKFLOW:CONCLUSION:DAY:ID, in the order given.
ci_state_runs() {
    local file="$1/api/$2.json" row name conclusion day id sep=""
    shift 2
    {
        printf '['
        for row in "$@"; do
            IFS=: read -r name conclusion day id <<<"$row"
            printf '%s{"workflowName":"%s","conclusion":"%s","createdAt":"%sT06:17:00Z","databaseId":%s}' \
                "$sep" "$name" "$conclusion" "$day" "$id"
            sep=,
        done
        printf ']\n'
    } >"$file"
}
ci_state_run() {
    env GH_STUB="$1/api" PATH="$1/bin:$PATH" bash tools/ci-state.sh o/r
}
probe_ci_state() {
    local dir="$backup/ci-state"
    mkdir -p "$dir/bin" "$dir/api"
    cat >"$dir/bin/gh" <<'STUB'
#!/usr/bin/env bash
args=" $* "
for want in " run list " " -R o/r " " --branch main " " --status completed " " --event "; do
    [[ "$args" == *"$want"* ]] || exit 2
done
event="${args#* --event }"
event="${event%% *}"
[[ -f "$GH_STUB/$event.json" ]] || exit 1
cat "$GH_STUB/$event.json"
STUB
    chmod +x "$dir/bin/gh"
    # A workflow's newest run decides, wherever the list holds it: an older red one stays unnamed.
    ci_state_runs "$dir" push gate:failure:2026-01-08:11 gate:success:2026-01-09:12 codeql:success:2026-01-09:13
    ci_state_runs "$dir" schedule fuzz:success:2026-01-09:14 gate:success:2026-01-05:15
    allow ci-state-green ci_state_run "$dir"
    ci_state_runs "$dir" schedule fuzz:failure:2026-01-09:16 fuzz:success:2026-01-08:14 gate:success:2026-01-05:15
    expect ci-state-scheduled \
        '^RED    fuzz schedule 2026-01-09 16 \(failure\)\. To read it: gh run view 16 -R o/r --log-failed$' \
        ci_state_run "$dir"
    ci_state_runs "$dir" schedule fuzz:success:2026-01-09:14
    ci_state_runs "$dir" push gate:cancelled:2026-01-09:12 codeql:success:2026-01-09:13
    expect ci-state-cancelled '^RED    gate push 2026-01-09 12 \(cancelled\)' ci_state_run "$dir"
    ci_state_runs "$dir" push
    ci_state_runs "$dir" schedule
    expect ci-state-empty 'ci-state: no completed run of o/r on main' ci_state_run "$dir"
    ci_state_runs "$dir" push gate:success:2026-01-09:12
    rm -f "$dir/api/schedule.json"
    expect ci-state-unread 'ci-state: cannot read the schedule runs of o/r' ci_state_run "$dir"
}

probe_dispatch() {
    expect dispatch-unknown 'unknown probe: __missing__' bash tools/gate-probe.sh __missing__
    local envfile="$backup/probe-env"
    printf 'probe_planted() { printf "planted failure\\n"; return 7; }\n' >"$envfile"
    expect dispatch-function-failure 'probe planted failed \(rc=7\)' \
        env BASH_ENV="$envfile" bash tools/gate-probe.sh planted
    # shellcheck disable=SC2016 # the planted probe's own text
    printf 'probe_planted() { echo "${{x}}"; }\nprobe_later() { :; }\n' >"$envfile"
    expect dispatch-expansion 'FAILED: planted later$' env BASH_ENV="$envfile" bash tools/gate-probe.sh planted later
}

probes=("$@")
[[ ${#probes[@]} -gt 0 ]] ||
    probes=(lean_style fanout meta trust trust_implemented_by capability trust_replays replay_policy trust_cache audit vendor cli lean_pure palette assets engine examples wasm scale compare release locks pin_tool dispatch mutate install release_tmpdir c_headers c_abi load ledger fast_engine fast_tools together empty_inputs layout renovate engines provision install_dir fetch_retry fetch_zip lean_version node_version skill_frontmatter leftovers filler ci_gate meta_lint repo_settings ci_state fuzz)
ended=0
for p in "${probes[@]}"; do
    if ! declare -F "probe_$p" >/dev/null; then
        printf 'unknown probe: %s\n' "$p" >&2
        failures+=("$p")
    else
        "probe_$p"
        rc=$?
        if [[ $rc -ne 0 ]]; then
            printf 'probe %s failed (rc=%d)\n' "$p" "$rc" >&2
            failures+=("$p")
        fi
    fi
    ended=$((ended + 1))
done

# A bad expansion ends the loop, not the script: that probe + the ones after it never ended.
[[ $ended -eq ${#probes[@]} ]] || {
    printf 'probe %s never ended\n' "$p" >&2
    failures+=("${probes[@]:ended}")
}

printf '\nprobes: %d passed, %d failed\n' "$passed" "${#failures[@]}"
[[ ${#failures[@]} -eq 0 ]] || {
    printf 'FAILED: %s\n' "${failures[*]}"
    exit 1
}
