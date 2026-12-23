# reviewer-26 — closing diff 3a01d43..HEAD

## Lenses over the slice's diff

| id | lens | verdict | basis (read, run) |
|---|---|---|---|
| B-C | Correctness: each hunk with its enclosing function, callers + callees; each deleted line's invariant holds elsewhere | reviewer-26-F1 reviewer-26-F2 reviewer-26-F3 reviewer-26-F4 reviewer-26-F5 reviewer-26-F6 reviewer-26-F7 reviewer-26-F8 reviewer-26-F9 reviewer-26-F10 reviewer-26-F11 reviewer-26-F12 reviewer-26-F13 reviewer-26-F15 | Read changed gate, probe, CI, release, build, mutation and timing paths against callers and prior invariants. Rebuilt the binaries used for the clean timing and ABI controls; red commands below. |
| B-K | Cleanup + Altitude: dead code left behind, a helper written twice, a special case on shared code | reviewer-26-F5 reviewer-26-F15 | Checked the shared closure walk, host/version/digest helpers, deleted parity transform and duplicated lists. The installed step bypasses the step guard and the ABI check special-cases digest instead of following the driver target set. |
| B-S | Claim soundness: rules, `units.md`, `kernel.md`, `spec.md`, tool usage texts vs what the changed tools do | reviewer-26-F1 reviewer-26-F2 reviewer-26-F4 reviewer-26-F5 reviewer-26-F6 reviewer-26-F7 reviewer-26-F8 reviewer-26-F9 reviewer-26-F10 reviewer-26-F11 reviewer-26-F12 reviewer-26-F13 reviewer-26-F14 reviewer-26-F15 | Compared current rules, kernel, unit evidence, Decisions, usage texts, declared versions and helper behavior. Read the acceptance anchors and compared test and probe outcomes below. |
| B-V | Verification integrity: each check still fails on the bad input that it is for; nothing loosened without evidence in its commit body | reviewer-26-F1 reviewer-26-F2 reviewer-26-F3 reviewer-26-F4 reviewer-26-F5 reviewer-26-F6 reviewer-26-F7 reviewer-26-F8 reviewer-26-F9 reviewer-26-F10 reviewer-26-F11 reviewer-26-F12 reviewer-26-F13 reviewer-26-F15 | Traced gate stages and controls, including replaced or removed checks and the stated reasons. Ran the targeted probes below and added independent plants. In particular, the old top-level release-age check rejected the null value now missed. |
| B-F | Spec fit: `Decisions`, `CLAUDE.md` + `.agent/law/late.md` clauses that bind the changed files | reviewer-26-F2 reviewer-26-F4 reviewer-26-F5 reviewer-26-F6 reviewer-26-F7 reviewer-26-F10 reviewer-26-F12 reviewer-26-F15 | Checked late.md Gate, CI gate, Verification integrity and deterministic checks, plus the Decisions timing and proof constraints. The missed work and false measurements do not meet those clauses. |

## Fixes against their acceptance (finding text + acceptance = `.agent/review.md` Findings)

| id | fix commit | holds? | basis |
|---|---|---|---|
| H33 | 076ef27 | yes | Gate main compares the complete argument to each shard; probe empty_inputs / gate-shard-lines passes two names joined by LF and expects usage. |
| H34 | d54434a | yes | gate-ledger.sh ledger_here + unclassified check file type, propagate read errors and pop the newest open row per key; ledger-unread and ledger-same-key probes. |
| H35 | d54434a | no | reviewer-26-F4. Missing workflows and skipped jobs fail; failed ledger writes still permit a retry. |
| H36 | 076ef27 | yes | Gate clears NODE_OPTIONS. Both node_tests callers require zero skipped, pending and cancelled and reject an empty file; empty-node-skip, empty-node-file, gate-inherited-focus. See separate color-report issue. |
| H37 | 076ef27 | yes | js-test runs tests/skill/frontmatter.test.mjs: unprintable and nonString on keys, with examples U+0001, U+0085, U+2028, U+FEFF and YAML 1.1 keys on and yes. Ran both tests: 2 passed. |
| H38 | 333f029 | yes | Lean AST scanner uses byte ranges and literal/operator nodes; nested interpolation and compact forms tested. Ran mutate (1/1). Site recount in 333f029, credit reassessment in 64e9e86 (264 mutants) and the 29-row reviewer-24 table; not an independent campaign or survivor ruling. |
| H39 | 91660c1 | yes | lean-style uses Lean --deps-json. Trust builds the audited library and binary first; audit reduces declaration types and checks source ranges and unimported modules. Probes layout, trust-claim-*, trust-spec-theorem, trust-unimported, trust-unbuilt. |
| H40 | d54434a | no | reviewer-26-F5. The named probe plants are covered, but fanout accepts valid YAML dropping a whole shard or installed check. |
| H41 | 076ef27 | yes | spec → meta-lint normalizes BOM/CRLF, checks root names + the first deferred entry and requires nonblank acceptance. Probes meta-lint-root-file, -crlf, -deferred-first. |
| H42 | 076ef27 | yes | fetch-retry now requires exactly three local requests and cmp of installed bytes. restore tests absent paths and links after removal and exits 3 on failure. |
| H43 | b7ddf24 | yes | trust.sh key comment and Build.lean:310 now match the cache and no-warning policy. Spec headings, audit output, canonical digest wording, entry paths and replays.log, Verify writes, release ref, DetailsView and units.md WF-kind checked against the changed hunks. No security assessment. |
| H44 | 91660c1 | yes | trust → statements requires each distinct proved statement atom to have its own statement.sh replay and a 64-hex output before verify --run. P1–P12 match; trust-replay-absent, -other, -unpinned. |
| H45 | 076ef27 | yes | filler uses git grep --untracked and accepts no matches only on rc 1. Both snapshots check untracked rc with pipefail. Probes filler-new-file and empty-filler/-leftovers. |
| H46 | 91660c1 | yes | TrustMain.lean:41,94,161,319: closure handles the worklist; proof and statement readers share meaning, axiom checks pass their own edges. |
| H47 | 650faea | yes | units.md:362 records 3a01d43, the command, rc 1 and the named implemented_by witness for trust-ctoridx-pair. |
| H48 | 1e23147 | no | reviewer-26-F8. The named pin_tool probes passed but an extra digest-less asset for a covered platform is written. |
| H49 | 076ef27 | yes | js_lint now scans web tests tools plus root modules, including the six js_test folders and tests/skill. Root tsconfig covers tests/**/*.mjs. |
| H50 | 5a8f263 | yes | Ran the exact scale-pass control on the rebuilt binary, wide + outcomes at n=2,4, --loose 100 --max-ratio 100; rc 0, load 10.41→13.22 on 8 CPUs. Separate breach plants retain their ordinary limits. |
| H52 | 91660c1 | yes | trust.sh replay_policy allows nonzero only for rc 1 with a documented decline. replay-killed gives that same log rc 137. |
| H53 | 1e23147 | yes | Ran install-attempt-bound successfully, including the child that ignores TERM and writes after timeout. Delayed polling is a separate new regression (F7). |
| H54 | 12afa5b | yes | The skill parser and web/panels.js kindTag are local functions. The refs list creates an unclassed span. |
| H55 | 650faea | yes | units.md:363 records the 3a01d43 provision command, six named Lake plants, rc 1 and diagnostics. |
| H56 | 076ef27 | yes | shell and lean-style read git -z into mapfile -d; Prettier reads through xargs -0. Probe shell-name expects SC2086 on planted-é.sh. |
| H57 | 076ef27 | no | reviewer-26-F1. Only the tools stage refuses it; node-pin tests that helper. |
| H58 | 1e23147 | yes | fetch-tools.sh records all found names then checks each requested one. lock-tools-missing demands the absent name and code exits 1. |
| H59 | b7ddf24 | yes | Decision text drops the obsolete head-symbol clause and Roles date; install-lean’s header now states the bound without the incident. Probe and test comments no longer give former finding labels. |
| H60 | b7ddf24 | yes | deferred.md:9 leaves the clamp trigger, acceptance and pointers to CLAUDE.local.md and the archive. |
| H61 | b7ddf24 | yes | README.md:146 and Fvtrace/Cli.lean:101 both qualify what-ifs by WebAssembly; README.md:276 explains the fallback. |
| H62 | 650faea | yes | ops.md Env explicitly overrides project-local installation for the revision-keyed Playwright browser cache. |
| H63 | 076ef27 | yes | spec → meta-lint checks rule tool paths, signs and blank unit cells. Probes meta-lint-rule-tool, -sign and -unit-cell. |
| H64 | ruled: `ops.md` is bare, so it reaches e | yes | Ruling applies: ops.md starts with `# Operations`, no paths filter. It names the spec, ledger, probe + fast-gate routes. |
| H65 | 076ef27 | yes | Ran both GUI focus-ring tests through playwright.config.mjs: 2 passed; slowest printed both titles (1.8 s, 1.5 s). tests/e2e/slowest.js sorts descending and takes at most three. |
| H66 | 650faea | yes | testing.md explicitly scopes fuzz targets: HTTP framing vs request bytes, replay tail property and build-owned wasm reader examples. |
| H67 | 650faea | yes | engine → tests/engine/corpus.test.mjs passes the corpus as raw bytes to the exported C load and answer functions before UTF-8 comparison; counts refused, answered and non-text cases. |
| H68 | 12afa5b | yes | Read gui.spec.js focusRings, painted and the badge-gap e2e case plus .tag-id .ref CSS. Inspected <work-tree>/.scratch/review/shots/g/ring.png; an opaque ring clears C1’s badge on every side. 12afa5b records the transparent-outline red. Both focus-ring e2e tests passed here. |
| H70 | 650faea | yes | kernel.md:3,53,62,121,127,133,141,144,174 now cite the toolchain, receipt reasons, changed writes, expandWith vs actionsWith, paired comparisons, Stop, Engine.load, the three plan paths and the membership premise. |
| H71 | b7ddf24 | yes | Decisions GUI: “the head's one verdict symbol sits in its chip”; the diagram end is separate. |
| H72 | 076ef27 | yes | spec → meta-lint requires table content under both headings. Probe meta-lint-units-audit renames Mutation credit. |
| H105 | 1e23147 | yes | package.json pins ^24.15.0 or >=26. js-test ran tests/deps against both lock documents and the active pin; engines-wide and engines-pin both fired. |
| H106 | 1e23147 | yes | tools/lib.sh host_platform is shared by fetch and release; fvtrace_version by gate, probes, release and release.yml. No live sha256.sh reference in tools or workflows. |
| H107 | 1e23147 | yes | Release package copies GPL v3 and extracts the compiled source’s MIT notice. check requires both files, markers and NOTICES links. Linux package passed; release-license-text substitutes the wrong MIT file. |
| H108 | 1e23147 | yes | release.sh check_machine, library_list with pipefail and has_text; release-machine, release-libraries and release-license-folder plants. Linux x86_64 package passed. Other OS runs recorded in H108, not repeated. Ran the release probes after building the reviewed revision. |
| H109 | 1e23147 | yes | fetch-tools.sh validates field count, digest, platform uniqueness, one version and the exact release tag. locks probes URL prefix, prerelease tag, sixth field and duplicate platform. |
| H110 | 1e23147 | yes | Ran renovate-re2, -age, -rule-age, -version: all fired. js-test cases cover the two former RE2 misses and escapes. Separate regression on null (F10). |
| H111 | 1e23147 | no | reviewer-26-F9. The lookup now fails, but renovate-lookup-empty recorded rc 5 instead of 1. |
| H112 | d54434a | yes | ci.md:11 keys triggers to gate.yml and names default lake build + building shards, with fuzz’s separate closure. |
| H113 | 1e23147 | yes | Absolute mktemp output before changing directory; lib.sh hashes stdin. release_tmpdir probes quoted and relative paths and the backslash-folder digest. Ran all five; passed. |
| H114 | 5a8f263 | yes | README.md:400–401 states eight shapes, fastest of three; scale.sh:56–57,285,408 reuse f5 for grading, text commands and RSS cap. |
| H115 | 5a8f263 | no | reviewer-26-F12. New grader reads missing measurements, session rc, shapes and items; failing instruments that still emit a number escape on serve. |
| H116 | 5a8f263 | yes | Raw cmp of all three streams, verify listing, all small-input items and actions plus combined pairs. The unsupported v1 transform is gone; compare.test.mjs plants each difference. Additional JSON coverage gap: F13. |
| H117 | 5a8f263 | yes | scale.mjs:504–512 removes all three optional files before repopulating. scale-stale-files writes invalid, whatif and receipts into one folder. |
| H118 | 5a8f263 | no | reviewer-26-F14. scale.mjs documents odd n and scale-host.mjs defines its population, but fast.md still says every process. |
| H119 | 5a8f263 | yes | serve-link.mjs waits for LF; ran serve-link.test.mjs: split port 8+718 delivered as a single complete line. |
| H120 | 5a8f263 | yes | Ran rebuilt GUI interval probes and action/selection smoke. Double frame for first paint, error guard, precise grading, select-busy and action rows. STATE.md:4 records graded B8 on 225cf08, rc 0; scale files + GUI unchanged since. No independent reference timing. |

## Findings

All paths below are relative to the assigned work tree at `178e984`. Run command bodies separately via `bash <work-tree>/.scratch/review/vf.sh reviewer-7 '<body>'` (shell-quote the body; the wrapper sources lean-env). Plants only in that disposable workspace. Plain `spec` there skips the retired-tag check because its clone holds no prototype tags.

### reviewer-26-F1 · minor · Node stages still accept a runtime different from the pin

`tools/gate.sh:152-156,285-305,377`. H57: “the Node stages refuse another version; probe”. The tools stage fails, so an entire local gate fails. But lean and e2e shards do not select tools; node-pin calls node_pinned alone, not a Node stage. The original js_test witness still passes for a different valid pin.

```bash
source tools/gate.sh
bad=0
fail(){ echo "red: $1"; bad=1; }
sed -i 's/^.*$/26.15.1/' .node-version
node_pinned && exit 2
js_test | tail -8 && fail 'js_test on a different Node version'
exit "$bad"
```

rc 1: `is Node v26.15.0, .node-version pins 26.15.1`; `ℹ pass 85`, `ℹ fail 0`, `red: js_test on a different Node version`.

### reviewer-26-F2 · major · Commenting out a Lean suite passes the new registration check

`tools/meta-lint.mjs:175,189-193`. lean.md Tests: “an unwired one fails gate `spec`”. The registry strips line comments; the subsequent search of reached suite bodies counts comments as calls. `Tests/Wasm.lean:380` is the only call of fetchTests. The rest of nativeTests still runs, so it is not an empty area.

```bash
source tools/gate.sh
bad=0
fail(){ echo "red: $1"; bad=1; }
sed -i 's/^  fetchTests$/  -- fetchTests/' Tests/Wasm.lean
spec && fail 'spec accepted a commented-out fetchTests'
exit "$bad"
```

rc 1: `red: spec accepted a commented-out fetchTests`. Control: replace the same call with `pure ()` → spec rc 1, `Tests/Wasm.lean: no suite of Tests.lean runs fetchTests`.

### reviewer-26-F3 · minor · Color output turns passing Node tests red

`tools/gate.sh:294-304`. late.md Gate: a gate red without a product fault is a gate bug. The new skip check matches only uncolored text. FORCE_COLOR changes no test or selection; it inserts control sequences before ℹ.

```bash
source tools/gate.sh
bad=0
fail(){ echo "red: $1"; bad=1; }
FORCE_COLOR=1 node_tests tests/skill/ | tail -8 || fail 'color changed test results'
exit "$bad"
```

rc 1: `ℹ pass 2`, `ℹ fail 0`, `ℹ cancelled 0`, `ℹ skipped 0`, `ℹ todo 0` (color escapes omitted); `node_tests: a test was skipped, left to do or cancelled`; `red: color changed test results`. Control without FORCE_COLOR: rc 0.

### reviewer-26-F4 · major · The CI rerun still proceeds when recording or classifying its red failed

`tools/ci-gate.sh:102-104,152-156`. H35 and ops.md CI gate: “each on record + classified before its rerun”. The append failure becomes the status of printf; classify’s rc is ignored. The stub test protects the happy path only. Here all push, watch and rerun operations are doubles; the ledger is a directory, the same failure as ledger-unread.

```bash
source tools/ci-gate.sh
export GATE_LEDGER="$PWD/tools"; git(){ case "$1" in status|push) : ;; rev-parse) command git "$@";; *) return 2;; esac; }; runs_of(){ printf '101\tgate\n'; }; wait_run(){ :; }; gh(){ case "$2" in view) cat tests/tools/ci-run.json;; rerun) echo 'FAIL: rerun requested with unwritten ledger'; return 2;; *) return 2;; esac; }; main probe
```

rc 1: `ci-gate: the ledger lacks run 101`, `gate-ledger: cannot read …/tools`, `FAIL: rerun requested with unwritten ledger`, then `no runner in 4 attempts (classified flake)`. The rerun was reached despite neither prerequisite succeeding.

### reviewer-26-F5 · major · Workflow checks count an excluded shard and a disabled archive check

`tools/workflow-lint.mjs:98-101,281-285`. H40, ops.md fanout: “each job runs its own shard once, unconditionally”; release.md: each archive checked on its platform. The new parsed check reads matrix.shard without matrix.exclude. GitHub creates no excluded job, so ci-gate’s skipped-job check cannot see it. For installed it looks only for a substring of run, ignoring if. Both plants keep the expected text but remove the work.

```bash
source tools/gate.sh
bad=0
fail(){ echo "red: $1"; bad=1; }
fanout || exit 2
sed -i '/^        shard: /a\        exclude: [{shard: lean}]' .github/workflows/gate.yml
actionlint .github/workflows/gate.yml || exit 2
fanout && fail 'fanout accepted an excluded lean shard'
sed -i '/^        exclude: /d' .github/workflows/gate.yml
sed -i '/^      - name: Check the archive$/a\        if: false' .github/workflows/release.yml
fanout && fail 'fanout accepted a disabled installed check'
exit "$bad"
```

rc 1: `red: fanout accepted an excluded lean shard`, `red: fanout accepted a disabled installed check`. Control fanout + actionlint on the matrix plant both rc 0 (fanout control before planting).

### reviewer-26-F6 · major · A failing input enumeration can produce a reusable engine key

`tools/gate.sh:322-327`, `tools/fast-gate.sh:27-34`. ops.md: “or an input cannot be read”; late.md Gate permits reusing only an identical input closure. Process substitution loses git’s rc. If git emits even one name before an error, two successive partial lists can reuse a passing key over changed tests.

```bash
source tools/gate.sh
bad=0
fail(){ echo "red: $1"; bad=1; }
git() { printf 'web/engine.js\0'; echo 'git: failed mid-list' >&2; return 2; }; k=$(engine_key) && fail 'engine key produced from a partial list'; echo "key=$k"; sed -i '1i// changed' tests/engine/decoder.test.mjs; k2=$(engine_key); echo "key2=$k2"; unset -f git; sed -i '1d' tests/engine/decoder.test.mjs; git diff --stat; exit "$bad"
```

rc 1: `git: failed mid-list`, `red: engine key produced from a partial list`; both keys `eefccf0bb0e52f2322a206a1cdb515cc793d1ff1df1b415de3b35a27ead9000b` despite the changed decoder test.


### reviewer-26-F7 · major · An install attempt can miss both termination signals

`tools/install-lean.sh:27-36`. ci.md: each attempt ≤ 180 s, KILL at the deadline. If polling resumes after the one-second TERM window, the new loop exits with termed=0, skips KILL and blocks in wait. The old loop checked the absolute deadline independently. Simulate a delayed poll with the same two-second budget as the project test. The child uses real sleep; only the polling shell overrides it.

```bash
source <(sed -n '/^bounded() {/,/^}/p' tools/install-lean.sh)
attempt_secs=2
sleep(){ command sleep 2.2; }
bounded bash -c 'sleep 3; exit 7'; rc=$?; echo "rc=$rc; expected 124"; test "$rc" = 124
```

rc 1: `rc=7; expected 124`. The child ran to its own three-second exit. A hung download would instead last until the outer job timeout. This is distinct from H53’s child-writer probe, which passed.

### reviewer-26-F8 · minor · A duplicate asset without a digest corrupts the rewritten lock

`tools/pin-tool.sh:28-39`. H48 exact platform set; deps.md “one asset each”. The per-platform count includes only lines with a valid digest, but the write includes every line, even the malformed extra one. The later fetch would reject this result. Run with the local curl double below.

```bash
set -uo pipefail
bad=0; fail(){ echo "red: $1"; bad=1; }
export FVTRACE_HOME="$(mktemp -d)"; trap 'rm -rf -- "$FVTRACE_HOME"' EXIT
curl(){ jq -n '{assets: [ ["linux_amd64", "linux_arm64", "darwin_amd64", "darwin_arm64", "linux_x86_64"][] as $n | {name: ($n+".tar.gz"), digest: (if $n=="linux_x86_64" then null else "sha256:"+"a"*64 end), browser_download_url: ("https://example.invalid/releases/download/v8.0.0/"+$n+".tar.gz")} ]}'; }; export -f curl
cp tools/tools.lock "$FVTRACE_HOME/control"; bash tools/pin-tool.sh actionlint 8.0.0 && fail 'accepted duplicate platform with null digest'; awk '$1=="actionlint" { print $1,$2,$3,NF }' tools/tools.lock; cp "$FVTRACE_HOME/control" tools/tools.lock
exit "$bad"
```

rc 1: `pin-tool: actionlint pinned to 8.0.0`, `red: accepted duplicate platform with null digest`; the field counts include `actionlint 8.0.0 linux-x86_64 4` and `actionlint 8.0.0 linux-x86_64 5`.

### reviewer-26-F9 · minor · No Renovate lookup record returns 5, not 1

`tools/renovate.sh:63-64`. renovate.md and H111 explicitly require rc 1. jq error propagates its own rc. The probe accepts any ordinary nonzero and printed `probe renovate-lookup-empty: fired (rc=5)`.

```bash
set -uo pipefail
bad=0; fail(){ echo "red: $1"; bad=1; }
export FVTRACE_HOME="$(mktemp -d)"; trap 'rm -rf -- "$FVTRACE_HOME"' EXIT
npm(){ echo '{"1.0.0":"2020-01-01T00:00:00Z"}'; }; pnpm(){ echo '{"msg":"planted"}'; }; export -f npm pnpm
bash tools/renovate.sh lookup regex; rc=$?; test "$rc" -eq 1 || fail "no lookup record: rc=$rc, not 1"
exit "$bad"
```

rc 1: `Renovate logged no "packageFiles with updates" record`; `red: no lookup record: rc=5, not 1`. No external lookup ran.

### reviewer-26-F10 · major · The release-age gate now accepts a missing duration

`tests/renovate/renovate.test.mjs:83-87,215-217`. deps.md and renovate.md require a minimum of seven days wherever set. The top-level check asks only for the key. entries ignores nonstrings, so null passes vacuously; the previous gate treated nonstrings as zero. This is a static gate defect, not a claim about a live hosted update.

```bash
set -uo pipefail
bad=0; fail(){ echo "red: $1"; bad=1; }
export FVTRACE_HOME="$(mktemp -d)"; trap 'rm -rf -- "$FVTRACE_HOME"' EXIT
sed -i 's/"minimumReleaseAge": "7 days"/"minimumReleaseAge": null/' renovate.json
node --test tests/renovate/ | tail -9 && fail 'null minimumReleaseAge passed'
exit "$bad"
```

rc 1: `✔ minimumReleaseAge holds the 7-day floor everywhere it is set (deps.md)`, `ℹ pass 4`, `red: null minimumReleaseAge passed`.

### reviewer-26-F11 · minor · The archive check accepts a different project’s license text

`tools/release.sh:25,185`. release.md requires “each license text with words that only it holds”. `Microsoft Corporation` is also in the HACL source notice. Keep the correct file names and package the HACL notice twice in place of mimalloc’s license.

```bash
set -uo pipefail
bad=0; fail(){ echo "red: $1"; bad=1; }
export FVTRACE_HOME="$(mktemp -d)"; trap 'rm -rf -- "$FVTRACE_HOME"' EXIT
unset -f curl; export DIST="$FVTRACE_HOME/dist"
bash tools/release.sh package linux-x86_64 || exit 2
sed -i 's|^    cp "\$em/system/lib/mimalloc/LICENSE"|    cp "$stage/licenses/hacl-star-mit.txt"|' tools/release.sh
grep 'mimalloc.txt' tools/release.sh
bash tools/release.sh package linux-x86_64 && fail 'HACL notice accepted in place of mimalloc license'
exit "$bad"
```

rc 1: valid control and planted archive both print `release: fvtrace-0.1.0-linux-x86_64.tar.gz passed`; `red: HACL notice accepted in place of mimalloc license`. The current packaging copies the correct license; the new check does not enforce it.


### reviewer-26-F12 · major · Failed server instruments still count as successful measurements

`tools/scale.sh:125-128,156-157`. H115, fast.md Graders and kernel.md P-evidence: a failed measurement outranks any fast result. CLI reads PIPESTATUS, but serve ignores awk and wc exit status when they also write a number. Both doubles return 7; the false RSS remains a valid integer. This is a function check on the rebuilt binary, not a reference timing.

```bash
set -uo pipefail
export FVTRACE_HOME=$(mktemp -d); trap 'rm -rf -- "$FVTRACE_HOME"' EXIT
wc(){ if [[ -f /dev/stdin && $1 == -c ]]; then command wc "$@"; echo 'wc failure with output' >&2; return 7; fi; command wc "$@"; }; export -f wc
awk(){ if [[ $* == *VmHWM* ]]; then echo 512; return 7; fi; command awk "$@"; }; export -f awk
if bash tools/scale.sh --assert --n 3 --runs 1 --loose 100 wide; then echo 'FAIL: server measurements passed despite instrument errors'; exit 1; fi
```

rc 1: four `wc failure with output` lines, four serve rows with rc 0 and RSS shown as 0 MiB, `scale: every graded run within its bounds`, `FAIL: server measurements passed despite instrument errors`. The existing scale-no-rss and scale-no-bytes plants suppress all output.

### reviewer-26-F13 · minor · The new verify comparison omits its JSON output

`tools/compare.sh:7,96-102` promises `each with --json where it takes it`. `Fvtrace/Cli.lean:58,357-358,606` accepts verify --json and prints fvtrace.verify/1. A difference confined to that form is invisible. Extend the existing stand-ins with one JSON-only difference:

```bash
sed -i '/^  \["the replays listed",/a\  ["the replays in JSON", "[[ $1 == verify && $2 == --json ]] && echo x", "DIFF self verify --json (out)"],' tools/probes/compare.test.mjs
node --test --test-name-pattern='replays in JSON' tools/probes/compare.test.mjs
```

rc 1: `AssertionError [ERR_ASSERTION]: compare: 188 runs, 0 differing outputs, 0 timeouts`, `0 !== 1`. The text listing and joint action/details paths of H116 are present.

### reviewer-26-F14 · minor · The timing rule still overstates the sampled process set

`.claude/rules/fast.md:47`: `the 3 busiest processes; its own CPU at exit`. H118 explicitly asks for both texts. The script header was corrected but the rule still overstates coverage. `tools/scale-host.mjs:10`: `one born inside it goes unseen`. At :146–147 the default of `last.procs.get(pid)?.[1] ?? j` gives such a process zero jiffies; it is then filtered out. These anchors match with rg -Fn.


### reviewer-26-F15 · major · The ABI gate checks one of the four non-page driver variants

`tools/gate.sh:221`. ops.md Gate requires “each C function that the FFI shims, the page engine bridge, the fuzz driver or Lean’s generated C name twice has one type”. tools/fuzz.sh compiles the driver for json, decode, request and digest; the gate instantiates only digest. Change just the exported json signature while leaving the ordinary Lean function and its callers alone. Check syntax only, no invocation of the altered API.

```bash
set -uo pipefail
source tools/gate.sh; export FVTRACE_HOME=$(mktemp -d); trap 'rm -rf -- "$FVTRACE_HOME"' EXIT
lake build fvtrace-fuzz 2>&1 | tail -2 || exit 2
c_abi || exit 2
j(){ cc -fsyntax-only -w -I"$(lean --print-prefix)/include" -DFVTRACE_FUZZ_TARGET=json -include tools/fuzz/driver.c .lake/build/ir/FvtraceFuzz.c; }
j || exit 2
sed -i 's/^@\[export fvtrace_fuzz_json\]$/@[export fvtrace_fuzz_json]\ndef plantedJson (b : ByteArray) (_extra : Bool) : IO UInt8 := pure b.size.toUInt8\n/' FvtraceFuzz.lean
lake build fvtrace-fuzz 2>&1 | tail -6 || exit 2
j 2>&1 | head -8; echo json_rc=$?
c_abi; rc=$?; echo c_abi=$rc; test "$rc" -ne 0
```

rc 1: `Build completed successfully (77 jobs).`, `error: conflicting types for ‘fvtrace_fuzz_json’; have ‘lean_object *(lean_object *, uint8_t)’`, `previous declaration of ‘fvtrace_fuzz_json’ with type ‘lean_object *(lean_object *)’`, `json_rc=2`, `c_abi=0`. The clean controls for both compiled before planting.


## Register

- `tools/gate.sh:322` pre-existing cache omission: switching `package.json` type from module to commonjs left engine_key identical on the rebuilt tree; `node --test tests/engine/loader.test.mjs` failed with “Named export 'EngineError' not found”. The original key also omitted the package manifest. Recheck the manifest and lock inputs now that decoder.test.mjs imports ajv.

## Pointers

- MAIN’s exclusions: security-specific changes, including CodeQL, the OS capability list and the file replacement implementation, are outside this assessment.

## Checks and limits

- Revision `178e984ff983f9053df52a309cf9e16e5a1eded4`; 54 H rows, 47 yes and 7 no. The five lens rows cover the assigned non-security slice. I treated the explicit H criteria as binding: H57 applies at the stage, not just the whole gate; H111 specifies the exact status; H118 names both texts. An existing positive control passing is not enough where the same named failure still passes. I kept separate new issues apart from the narrower original acceptance cases, e.g. H53’s child writer vs F7’s missed polling window. No further choice required.
- Via vf.sh on Linux x86_64: `lake build fvtrace` and `lake build fvtrace-fuzz` succeeded. The primed binary (43f058d2…) initially gave 9/10 timing-helper passes: “reported 173.40000000596046 ms, the frame's callbacks end at 425.90000000596046”. After rebuilding (bb4afd59…) all 10 passed: scale-page, scale-gui and serve-link. Both scale shell helpers passed. The exact scale-pass control passed on the loaded host; not a performance grade. F12 was repeated on the rebuilt binary. The F6 key value and F11 wrong-license plant used the primed build; the former hashes the binary but never executes it, the latter tests the archive recipe. The clean archive package and release probes also passed with bb4afd59…. The workspace restored after the ABI plant; both C checks passed again on the clean build.
- `js_test` 85/85; two targeted Playwright tests 2/2. Gate-probe batches: renovate engines pin_tool install 12/12; ledger ci_gate fanout provision replay_policy fetch_retry fast_engine 70/70; release release_tmpdir layout skill_frontmatter filler leftovers 25/25; mutate 1/1; c_abi 1/1. Counts are the probe summaries; for the 70 and 25 batches, logs were filtered to tails. The compare red ran one added case only. Negative plants in the findings were run in grouped commands, shown as independent excerpts. The sample gate, test and release plants used no live CI push or live Renovate lookup.
- Source-only unless named above. No full gate or full probe run, trust/kernel replay, wasm rebuild pair, complete test suites, mutation or fuzz campaign, full cross-version comparison, hosted CI, publish, external re-pin, other OS or independent reference-host timing. H120’s graded run = the lead’s STATE.md:4 record on 225cf08 (768 rows, 379 doublings, rc 0); not the external run log. At 178e984 the GUI/timing sources are unchanged since that grade; Decode.quoted changed. H38’s reassessment = site comparison, 64e9e86 and reviewer-24’s table, not independent validation of each survivor. B8 and B11 are still pending entries in the assigned tree’s review ledger. I did not independently verify the recorded macOS and Windows CI failures.
- Read the changed contract and rule clauses with their surrounding sections; checks outside this slice are not a fresh product-wide audit. Inspected H68’s ring capture only. Used bounded lockfile queries and the two-document engines test, not a transitive package audit. System GPL copies were absent at /usr/share/licenses/common/GPL3/license.txt and /usr/share/common-licenses/GPL-3; cmp against the supplied review copy passed, no independent upstream download or legal opinion. Long output cuts were followed by narrower reads for the review evidence; shell quoting errors in inspection queries were resolved with fixed strings or direct reads. No remaining tool blocker. The retired-tag check was skipped as noted above.
