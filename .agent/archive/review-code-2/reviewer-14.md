# reviewer-14 — M7 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-14-F3, reviewer-14-F4, reviewer-14-F5, reviewer-14-F6, reviewer-14-F7, reviewer-14-F8, reviewer-14-F9, reviewer-14-F10, reviewer-14-F11, reviewer-14-F12, reviewer-14-F13, reviewer-14-F14, reviewer-14-F16, reviewer-14-F17, reviewer-14-F18, reviewer-14-F19, reviewer-14-F20, reviewer-14-F21, reviewer-14-F22, reviewer-14-F24, reviewer-14-F25 | All 41 M7 files, dispatch + caller seams, deletion delta, error and cleanup paths. Red tests below; no full product-gate inference. |
| K | reviewer-14-F2, reviewer-14-F23 | Compared runner metadata, helper users and closure implementations; found unused exports and duplicated proof expansion. Existing F51 scope discussed in Register. |
| S | reviewer-14-F1, reviewer-14-F8, reviewer-14-F10, reviewer-14-F11, reviewer-14-F13, reviewer-14-F17, reviewer-14-F18, reviewer-14-F21 | Compared comments, rules, README, package and workflow claims against inputs, outputs and grading behavior. |
| V | reviewer-14-F3, reviewer-14-F4, reviewer-14-F5, reviewer-14-F6, reviewer-14-F8, reviewer-14-F9, reviewer-14-F10, reviewer-14-F11, reviewer-14-F13, reviewer-14-F14, reviewer-14-F15, reviewer-14-F16, reviewer-14-F17, reviewer-14-F18, reviewer-14-F19, reviewer-14-F20, reviewer-14-F21 | Checked registration, selector leaks, positive controls + changed tests/credit. Reconciled all 46 probe functions with dispatch, 24 Lean test source files with runner + helpers; no omission identified in the present Lean wiring. |
| L-lean1 | reviewer-14-F9, reviewer-14-F18, reviewer-14-F21 | Inspected import roots and audit, compiled positive/negative controls, checked current inventory. Security review stays with MAIN. |
| L-lean2 | reviewer-14-F9 | All style patterns and layout dispatch read. Lean accepted two invalid-by-rule fixtures that style passed. |
| L-lean3 | pass | `bash tools/gate-probe.sh trust trust_implemented_by` → 12/12 including constructor-only, all three alias forms and all four implementation controls. This names those specific tests, not all possible claims. |
| L-lean6 | reviewer-14-F9 | Checked shipped import policy against the real parser. TrustMain is dev-only; the style check misses a legal variant in a product source. |
| L-lean13 | reviewer-14-F17 | Compared scanner + probe with legal Lean inputs; official mutation-scanner probe passed. No campaign run. |
| L-ops1 | reviewer-14-F12, reviewer-14-F24, reviewer-14-F25 | Lean 4.37 guard and wrong-Lean controls passed; checked install, ZIP, retries, version pins and tooling. Failure at the download wrapper boundary, absent local Node check and incomplete explicit selection. |
| L-ops2 | reviewer-14-F3, reviewer-14-F4, reviewer-14-F5, reviewer-14-F8, reviewer-14-F9, reviewer-14-F10, reviewer-14-F11, reviewer-14-F14, reviewer-14-F16, reviewer-14-F18, reviewer-14-F20, reviewer-14-F21, reviewer-14-F22 | Read every stage and full/fast runner, CI workflow fanout, probes and package/tool configs; exercised individual controls and planted failures, not the full gate. |
| L-ops3 | reviewer-14-F7 | Traced both producers, CI row format, and class multiplicity; a real red disappears on a read error. |
| L-ops4 | reviewer-14-F6 | Inspected workflows and client; delayed third list of the same stub yields a false green. |
| L-ops5 | pass | Read bootstrap + CI setup order. Every vf invocation ran bootstrap first. Fresh clone with empty caches is MAIN’s baseline; mine started from prebuilt artifacts. |
| L-ops6 | reviewer-14-F3, reviewer-14-F13 | Read wrapper, stage inputs, key, skipped list and registry. The same key can mask a red engine stage. |
| L-ops7 | reviewer-14-F19 | Matched 46 probe functions to exactly 46 default registrations; real controls and synthetic missing engine inputs tested. See Obstacles for exact subset. |
| L-ops10 | reviewer-14-F15 | Read test/probe history at a476cf0..3a01d43 (33 commits; cap 100, not reached). E.g. `79e0637`, `4e3000a`, `75b3b00` record reds; `bf87c94` lacks a literal red. |
| F: Stack | reviewer-14-F8, reviewer-14-F18, reviewer-14-F21 | Native self-trace claims 7 can / 2 open, Lean 4.37.0; baseline audit 27/0, VersionWellFormed fingerprint. Controls show the formal coverage limit; no claim of a wrong current theorem. |

M7 = all 41 tracked files in the M7 group of the brief. All line numbers relative to `<reviewer-14-tree>` at `3a01d433b5096c6fc30f80ca933dd1c5d7a72cb0`. Run each shell block from that root via `bash <work-tree>/.scratch/review/vf.sh reviewer-14 '<block>'` (pass the block as one argument). Each block runs in its own subshell with this setup:

```bash
d=$(mktemp -d) || exit 2; export FVTRACE_HOME="$d/home" GATE_LEDGER=; trap 'rm -rf "$d"' EXIT
```

## Findings

### reviewer-14-F1 · minor · Stale replay, audit and linker-probe comments

`tools/trust.sh:7` → `rg -Fn "CI's fresh checkout always replays" tools/trust.sh` matches. In fact `.github/workflows/gate.yml:59-70` restores `.lake/trust` in non-weekly Lean jobs; `tools/trust.sh:88-91` exits successfully on a key hit. `tools/gate-probe.sh:670` → `rg -Fn "warning outside the accepted two" tools/gate-probe.sh` matches. `FvtraceWasm/Build.lean:302-303,319-320` admits zero linker warning lines (sweep 9 F3, `597885b`). Both comments describe old behavior after a rule change. At the audit seam `Fvtrace/Spec/Version.lean:9` → `rg -Fn "their axioms and any escape hatch" Fvtrace/Spec/Version.lean` matches. `TrustMain.lean:142-144,262-267` checks axioms but only prints disallowed ones. The ordinary output is `claim Fvtrace.Spec.VersionWellFormed: Fvtrace.Proofs.versionWellFormed`, not an axiom listing.

Fix → State the CI hit condition and remove the obsolete warning allowance. Distinguish checking all axioms from printing only exceptions.

### reviewer-14-F2 · minor · Unused test-module exports

`tests/skill/frontmatter.test.mjs:31,62`. K (late.md Review): both functions have callers, both exports have none. `rg -n --hidden -F -e 'function scalar(' -e 'function frontmatter(' tests/skill` → expected two definitions, found 2, rc 0. `rg -n --hidden -g '!frontmatter.test.mjs' -e 'frontmatter[.]test|\b(scalar|frontmatter)\(' Fvtrace* Tests* tools tests web *.lean .github` → no match, rc 1. Broader symbol search `rg -n --hidden '(frontmatter\.test(\.mjs)?|\bfrontmatter\b|\bscalar\b)' Fvtrace* Tests* tools tests web *.lean .github` → no importer, just local use, unrelated prose + a probe name. Unlike earlier review F49 these are new in `eb91bd8`.

Fix → Keep the functions, remove the two export modifiers.

### reviewer-14-F3 · blocker · Inherited filter passes zero Lean tests

`Tests/Harness.lean:82-85,98-106`, `tools/gate.sh:176-179`: the mutation-only area selector reaches both gate suites. With a typo, neither runs even one check; even a valid inherited selector silently omits the other areas. `late.md` Verification integrity: green names checks run + passed, not missing checks; `ops.md` Gate requires native + FFI-free suites. Earlier F70 fixed empty stage inputs for Node + style, not this selector.

```bash
source tools/gate.sh
export FVTRACE_TEST_AREAS=typo
stage lean-test lean_test
stage lean-pure lean_pure
[[ ${#failed[@]} == 2 ]] || { echo 'FAIL: both Lean suites must not pass a filter selecting nothing'; exit 1; }
```

Red (rc 1): `0/0 checks passed (slowest: )`, `lean-test rc=0 2.4s`, then `0/0 checks passed (slowest: )`, `lean-pure rc=0 3.5s`, `FAIL: both Lean suites must not pass a filter selecting nothing`.

Fix → Clear or reject focus variables at both gate entry points. Fail a suite with zero outcomes and flag unmatched requested areas in focused runs.

### reviewer-14-F4 · blocker · A multi-line shard argument runs no gate stages

`tools/gate.sh:539,553,559-570`: `grep -x -F` reads a newline in the pattern as an OR of two valid shard names. Stage dispatch compares the whole string, so the selection is empty yet the script reports green. `ops.md` Gate + `late.md` Verification integrity require the requested shard to run; usage errors are rc 2 here.

```bash
bash tools/gate.sh --shard $'checks\nlean'; r=$?; echo rc=$r; test "$r" -eq 2
```

Red (rc 1): only `=== leftovers ===` / `leftovers rc=0 0.0s`, then `=== gate (shard checks` + `lean) ===`, `gate rc=0 0.3s`, `rc=0`.

Fix → Match exactly one registered name, reject control characters and require at least one selected stage before declaring success.

### reviewer-14-F5 · blocker · Fanout ignores what SHARD actually names

`tools/gate.sh:359-384`, `.github/workflows/gate.yml:32-33`: the matrix and literal shell invocation are checked separately, not the binding between them. All three jobs can run lean, omitting checks + e2e; even a direct local `fanout` approves. `ops.md` Gate + `ci.md` require one job per shard of the full gate. This extends the existing fanout-step probe to the environment line.

```bash
w=.github/workflows/gate.yml
cp "$w" "$d/w" || exit 2; trap 'cp "$d/w" "$w"; rm -rf "$d"' EXIT
source tools/gate.sh
fanout || exit 2
sed -i 's/^      SHARD: .*/      SHARD: lean/' "$w"
grep -Fx '      SHARD: lean' "$w" || exit 2
fanout; r=$?; echo fanout=$r; test "$r" -ne 0
```

Red (rc 1): control passed, plant printed `SHARD: lean`, `fanout=0`.

Fix → Verify the shard binding in the gate job with no step override, plus the run step and matrix. Test the constant-valued override as well.

### reviewer-14-F6 · blocker · Two equal early CI lists omit a required workflow

`tools/ci-gate.sh:50-62,96-104,134-148`: on a release branch the first two reads can contain only gate. The script then declares green before the red release run registers. `ops.md` CI gate: `release-…` adds release, `fuzz-…` adds fuzz; `late.md` CI gate asks for all runs. The stable-read rule of `2675e7a` is necessary but demonstrably insufficient: this extends the existing delayed-second-workflow probe by one list read. The stub is the repo’s own (`tests/tools/ci-gate-stub.sh:18-26,46-56`); it stubs **all** git push, gh and sleep calls. No network, push or branch deletion.

```bash
sed 's/\$n -ge 1/$n -ge 2/' tests/tools/ci-gate-stub.sh > "$d/stub"
chmod +x "$d/stub" || exit 2
for t in git gh sleep; do ln -s "$d/stub" "$d/$t" || exit 2; done
export CI_STUB_GIT=$(command -v git) GATE_LEDGER="$d/ledger" CI_STUB_RELEASE=failure CI_STUB_STATE="$d/read" PATH="$d:$PATH"
[[ $(command -v git) == "$d/git" ]] || exit 2
bash tools/ci-gate.sh release-probe; r=$?; echo client=$r
gh run list . | jq -r '.[].workflowName'; test "$r" -eq 1
```

Red (rc 1): `gate (lean) success 60s`, `ci-gate: green; ci/release-probe deleted`, `client=0`, then the next list already says `release` / `gate` (release configured `failure`).

Fix → Require the expected workflow set for this branch before stabilizing, or time out with no green. Also require exact workflow name equality, not a gate prefix.

### reviewer-14-F7 · major · An unreadable ledger hides a known unclassified red

`tools/gate-ledger.sh:24,34-35,59`: an existing but unreadable file is treated like a fresh ledger and even an `awk` error from `unclassified` is ignored by `reds`. `ops.md` Step ledger: until classified a red is listed, rc 1. An I/O error must not count as no pending reds.

```bash
export GATE_LEDGER="$d/ledger"
printf 'D	T	probe	red-job	0.1	red
' | bash tools/gate-ledger.sh append || exit 2
bash tools/gate-ledger.sh; echo readable=$?
chmod 000 "$GATE_LEDGER"; ! test -r "$GATE_LEDGER" || exit 2
bash tools/gate-ledger.sh; r=$?; echo unreadable=$r; test "$r" -ne 0
```

Red (rc 1, non-root): `D T probe red-job 0.1 red` (tabs), `readable=1`, `unreadable=0`. The test refuses to grade while the file remains readable.

Fix → Treat only a missing ledger as fresh; propagate read/parse errors in reds, classify and summary.

### reviewer-14-F8 · blocker · A declined feature masks an interrupted independent replay

`tools/trust.sh:20-31,97-102` accepts **any** nonzero `lake check` rc once either optional backend mentions an unsupported feature and the four mandatory backends have printed acceptance. It can record a green key even if the checker was killed and another backend never finished. Sweep 9 `maintain-deferred-9.md:22` kept the explicit “may decline, never reject” policy. This is not a request to require six accepts: an unsupported-feature diagnostic is not evidence of normal process completion. `late.md` Verification integrity, `ops.md` trust and `tools/trust.sh:4-7` require a pass before reuse.

```bash
source tools/trust.sh
for k in 'Lean default' 'Lean paranoid' lean4lean nanoda; do echo "$k kernel accepts the solution"; done > "$d/log"
echo 'con-ron: declined: unsupported Nat.div/mod environment' >> "$d/log"
echo 'con-ron kernel rejected the solution' >> "$d/log"
replay_policy "$d/log" 137; r=$?; echo killed=$r; test "$r" -ne 0
```

Red (rc 1): `killed=0`. This directly drives the same grader with the decline text from `probe_replay_policy` and an independently supplied SIGKILL exit code. No actual kernel was killed.

Fix → Limit the exception to a normal, documented decline exit; reject signals, unrelated failures and incomplete results. Keep the existing explicitly supported decline case.

### reviewer-14-F9 · blocker · Lean layout check recognizes only one spelling

`tools/lean-style.sh:28-38` matches one ASCII space and unadorned, column-zero declarations. `lean.md` Layout, Style and imports prohibit Spec→Proofs, a theorem in a Spec file, and an import of Lean in shipped code. Lean accepts repeated spaces after `import` and declaration attributes. Existing F73 / `layout` covers only the canonical forms.

```bash
source tools/gate.sh
p=Fvtrace/Spec/ReviewFourteen.lean; test ! -e "$p" || exit 2; trap 'rm -f "$p"; rm -rf "$d"' EXIT
printf 'import  Fvtrace.Proofs.Version
@[simp] theorem planted (n : Nat) : n + 0 = n := rfl
' > "$p"
lake env lean "$p" || exit 2; git ls-files -co --exclude-standard -- "$p"; lean_style; r=$?; echo lean_style=$r; test "$r" -ne 0
```

Red (rc 1): Lean accepted the file, git listed `Fvtrace/Spec/ReviewFourteen.lean`, `lean_style=0`. Same for a shipped-module import:

```bash
source tools/gate.sh
p=Fvtrace/ReviewFourteen.lean; test ! -e "$p" || exit 2; trap 'rm -f "$p"; rm -rf "$d"' EXIT
printf 'import  Lean.Data.Json
' > "$p"
lake env lean "$p" || exit 2; git ls-files -co --exclude-standard -- "$p"; lean_style; r=$?; echo lean_style=$r; test "$r" -ne 0
```

Red (rc 1): `Fvtrace/ReviewFourteen.lean`, `lean_style=0`. Both are parser + style checks, not rebuilds of the product.

Fix → Read imports and declaration kinds from Lean, or tokenize legal layout and modifiers independently of spacing. Retain the simple positive controls.

### reviewer-14-F10 · blocker · Missing top-level artifact paths do not reach the path check

`tools/meta-lint.mjs:73-80` only tests paths whose first component already exists. A missing top-level source, or a typo in its first directory, can never fail this test. `ops.md` Gate `spec`: every path Artifacts names exists. Prior F69 + `6c2c0d9` fixed checks under a known directory + section fences, not this selection.

```bash
p=.agent/spec.md; cp "$p" "$d/spec" || exit 2; trap 'cp "$d/spec" "$p"; rm -rf "$d"' EXIT
source tools/gate.sh
sed -i 's/`Main.lean`/`Misspelled.lean`/g' "$p"
grep -o 'Misspelled.lean' "$p" || exit 2; spec; r=$?; echo spec=$r; test "$r" -ne 0
```

Red (rc 1): `Misspelled.lean`, `meta-lint: no prototype-* tags in this clone; tag check skipped`, `spec=0`. The tag check is a separate branch.

Fix → Recognize path references independently of existence, distinguishing documented non-path tokens and generated outputs. Assert missing top-level source and missing directory fixtures.

### reviewer-14-F11 · blocker · The YAML subset changes the meaning of metadata keys

`tests/skill/frontmatter.test.mjs:82-101`: plain scalar values go through the non-string guard but mapping keys do not. Two distinct metadata keys collapse into one Boolean key under the YAML 1.1 reading the file claims to check (lines 1-5,18-20; `ops.md` js-test; `maintain-deferred-8.md:11`). This is not the date-value case already fixed in R5.

```bash
sed '/^metadata:$/a\  on: check\
  yes: duplicate' skill/fvtrace/SKILL.md > "$d/skill"
FVTRACE_SKILL_MD="$d/skill" node --test tests/skill/; r=$?; echo skill=$r
python3 -I -c 'import yaml,sys; print(yaml.safe_load(open(sys.argv[1]).read().split("---")[1])["metadata"])' "$d/skill"; test "$r" -ne 0
```

Red (rc 1): `pass 2`, `fail 0`, `skill=0`. PyYAML 6.0.3 reads `{True: 'duplicate', 'fvtrace': '0.1.0'}`: the first entry disappeared. Another invalid YAML input the same parser accepted:

```bash
sed $'s/^description: .*/description: first\x01second/' skill/fvtrace/SKILL.md > "$d/input"
FVTRACE_SKILL_MD="$d/input" node --test tests/skill/; r=$?; echo invalid=$r
od -An -c "$d/input" | grep '001' | head -1; test "$r" -ne 0
```

Red (rc 1): `pass 2`, `fail 0`, `invalid=0`; `od` showed `i   r   s   t 001   s   e   c   o   n   d`.

Independent oracle for that second plant (same verdict: rc 1):

```bash
sed $'s/^description: .*/description: first\x01second/' skill/fvtrace/SKILL.md > "$d/input"
FVTRACE_SKILL_MD="$d/input" node --test tests/skill/; r=$?; echo invalid=$r
python3 -I -c 'import yaml,sys; yaml.safe_load(open(sys.argv[1]).read().split("---")[1])' "$d/input" 2>&1 | tail -2; test "$r" -ne 0
```

`invalid=0` vs `yaml.reader.ReaderError: unacceptable character #x0001: special characters are not allowed`.

Fix → Check keys under the same implicit-scalar rules as values. Reject characters outside the YAML input repertoire before parsing.

### reviewer-14-F12 · major · Install attempt returns before the download process stops

`tools/install-lean.sh:19-36,52`: `bounded` kills the direct PID only. Its actual command `bash tools/fetch-tools.sh elan-init` runs `curl` as a child (`tools/fetch-tools.sh:72`, 300 s). The next attempt may race the old writer on the same `.part` file. `ci.md` requires every download attempt bounded to 180 s. Earlier F32 and `tests/tools/install-bound.sh` exercise a single `exec sleep` rather than the wrapper + worker shape.

```bash
source <(sed -n '/^bounded() {/,/^}/p' tools/install-lean.sh)
attempt_secs=2
bounded bash -c 'bash -c "sleep 3; echo finished > \"$1\"" & wait' _ "$d/after"
echo bounded=$?; for i in {1..40}; do [[ ! -e "$d/after" ]] || break; sleep .1; done
if [[ -s "$d/after" ]]; then echo 'FAIL: worker completed a write past bounded'; exit 1; fi
```

Red (rc 1): `bounded=124`, `FAIL: worker completed a write past bounded`. The test uses the shipped function with a 2 s budget and a separate 3 s child writer. No live download and no timing inference from a slow command: the write itself proves survival.

With the real fetch script and a local stand-in for curl, the same late write occurs. No network requests.

```bash
source <(sed -n '/^bounded() {/,/^}/p' tools/install-lean.sh)
attempt_secs=2
mkdir -p "$d/tools" "$d/bin"; cp tools/{fetch-tools,sha256}.sh "$d/tools"
printf 'x 1.0 linux-x86_64 bogus https://invalid.invalid/x-1.0.tar.gz\n' > "$d/tools/tools.lock"
cat > "$d/bin/curl" <<'CURL'
#!/bin/bash
printf 'started\n' > "$MARK"
sleep 3; printf 'finished\n' >> "$MARK"; exit 0
CURL
chmod +x "$d/bin/curl"; export MARK="$d/after" PATH="$d/bin:$PATH"
[[ $(command -v curl) == "$d/bin/curl" ]] || exit 2
bounded bash "$d/tools/fetch-tools.sh" x; echo bounded=$?; grep -Fx started "$MARK" || exit 2
for i in {1..40}; do grep -Fx finished "$MARK" && { echo 'FAIL: writer still ran after timeout'; exit 1; }; sleep .1; done; exit 0
```

Red (rc 1): `bounded=124`, `started`, `finished`, `FAIL: writer still ran after timeout`.

Fix → Stop and reap the attempt’s entire process tree on all supported hosts, or put a stricter bound inside the worker and ensure no retry can overlap it.

### reviewer-14-F13 · blocker · Fast-gate engine reuse misses actual differential inputs

`tools/gate.sh:228-234,243,250-257`, `tools/fast-gate.sh:25-34`: Node discovers `*.test.js` as well as `*.mjs`; the key reads only `tests/engine/*.mjs`. It also omits `FVTRACE_ENGINE_SEED` (`tests/engine/engine.test.mjs:22,39`), and does not hash the actual `fvtrace` + `fvtrace-tests` binaries used by `tests/engine/cases.mjs`. `late.md` Gate requires a byte-identical input closure. Earlier F75 allowed skipping on unchanged inputs; here the key stays equal while the suite really fails.

```bash
source tools/gate.sh
p=tests/engine/reviewer14.test.js; test ! -e "$p" || exit 2
trap 'rm -f "$p"; rm -rf "$d"' EXIT
key=$(engine_key) || exit 2
echo 'import test from "node:test"; test("added differential", () => {throw Error("planted");});' > "$p"
engine > "$d/log" 2>&1; r=$?; grep -F 'added differential' "$d/log" || exit 2
key2=$(engine_key) || exit 2
echo engine=$r "$key $key2"; test "$key" != "$key2"
```

Red (rc 1): `✖ added differential (1.502198ms)`, `engine=1 928a6fc173e01ce8e1003ec1b7df8093e2da3df0a3dc2d2755f872741b5bd249 928a6fc173e01ce8e1003ec1b7df8093e2da3df0a3dc2d2755f872741b5bd249`. Direct stage + both keys, not a fast gate run. Additional red (rc 1): two seeds, the same pair of hashes.

```bash
source tools/gate.sh
k1=$(FVTRACE_ENGINE_SEED=100 engine_key) || exit 2
k2=$(FVTRACE_ENGINE_SEED=101 engine_key) || exit 2
echo "$k1 $k2"; test "$k1" != "$k2"
```

Fix → Hash a framed list of all discovered test files, effective seed, runtime and actual consumer artifacts; bypass reuse if a key input could not be read.

### reviewer-14-F14 · blocker · Filler check ignores new files in the gated tree

`tools/gate.sh:468-474` uses `git grep` on the index set only. A new, not yet staged Lean source can already be in the working tree the gate builds and hashes (`ledger_begin:37-39`); `ops.md` Gate `filler` + Authoring require checking Lean messages. This is pre-commit only: committed files are covered. Earlier F69 plants an edit of an already tracked file.

```bash
source tools/gate.sh
p=Fvtrace/ReviewFourteen.lean; test ! -e "$p" || exit 2; trap 'rm -f "$p"; rm -rf "$d"' EXIT
printf 'def msg : String := "simply leverage this"
' > "$p"
git ls-files -co --exclude-standard -- "$p"; filler; r=$?; echo filler=$r; test "$r" -ne 0
```

Red (rc 1): git’s tracked + untracked selection prints `Fvtrace/ReviewFourteen.lean`, yet `filler=0`.

Fix → Select tracked and nonignored new files, and distinguish no matches from a grep error.

### reviewer-14-F15 · minor · Missing per-test red evidence in recorded history

`tools/gate-probe.sh:123` → `rg -Fn "gate.yml restores the Lake build on the weekly run" tools/gate-probe.sh` matches lines 123 + 134. `bf87c94` introduced the first test (`git show -U0 bf87c94 -- tools/gate-probe.sh`). Both then and now `.claude/rules/ops.md:12` says `Commit body records the red witness for each new test` including its failing output. `git show -s --format=%B bf87c94` records the probe names + green `11/11` only. Control: `git show -s --format=%B bf87c94 | rg -F "Checks:" -` expects 1, finds 1; `git show -s --format=%B bf87c94 | rg -F "gate.yml restores the Lake build on the weekly run" -` finds none, rc 1. I read the whole body; it gives no alternative failure output either. The previous review scoped this clause out (line 222), but L-ops10 explicitly includes it here. This is an evidence gap, not evidence that the probe was never run.

Fix → Backfill the concrete red in the next evidence record without rewriting history. If a committed named positive control is intended to substitute for literal failing output, make the exception explicit.

### reviewer-14-F16 · blocker · Node suite reports success with every test skipped

`tools/gate.sh:228-240`: the stage only checks whether a file name matches and whether the Node process succeeded. When each test is skipped, the gate green row still says the suite passed. `late.md` Verification integrity: skipped or demoted cases require a ruling or deferred row; green names checks run + passed. Earlier F70 guarded an empty directory rather than an empty run. I did not find intentional skips in the shipped tests.

```bash
source tools/gate.sh
mkdir "$d/skipped"; echo 'import test from "node:test"; test.skip("must run", () => { throw Error("failed"); });' > "$d/skipped/one.test.mjs"
node_tests "$d/skipped/"; r=$?; echo rc=$r; test "$r" -ne 0
```

Red (rc 1): `﹣ must run (1.3199ms) # SKIP`, `tests 1`, `pass 0`, `fail 0`, `skipped 1`, `rc=0`.

Stronger regression: the **same** red test becomes green, not even a skipped count, when the runner inherits a name filter.

```bash
source tools/gate.sh; mkdir "$d/test"; echo 'import test from "node:test"; test("prop", () => { throw Error("must fail"); });' > "$d/test/x.test.mjs"
node_tests "$d/test/" > "$d/red" 2>&1; r=$?; echo red=$r; grep -F 'must fail' "$d/red" || exit 2
NODE_OPTIONS='--test-name-pattern=nomatch' node_tests "$d/test/"; r=$?; echo filtered=$r; test "$r" -ne 0
```

Red (rc 1): `red=1`, `Error: must fail`, then `✔ …/test/x.test.mjs`, `pass 1`, `fail 0`, `skipped 0`, `filtered=0`. Reject inherited execution filters before running Node, since summary counts alone did not detect this.

Fix → Check per-directory execution counts and skips/todos, not just discovery. Allow only explicitly ruled exceptions.

### reviewer-14-F17 · major · Mutation sites miss operators and include string contents

`tools/mutate.mjs:107-116,137-140`. Spaced ASCII regexes miss ordinary Lean operators in `n+1` and the prefix on a Greek identifier. The first quote inside `s!` terminates the mask, so the next string literal becomes source. `lean.md` Mutation credit + `tools/mutate.mjs:6-7` require binary arithmetic, prefix before a name and no string-content sites. This is distinct from previous F31 (raw strings).

```bash
cat > "$d/M.lean" <<'LEAN'
def f (n : Nat) := n+1
def g (δ : Bool) := !δ
def h := s!"{String.append "true 13" "other"}"
LEAN
lake env lean "$d/M.lean" || exit 2
node tools/mutate.mjs "$d/M.lean" --list | tee "$d/list"
grep '1 + → -' "$d/list" && grep '2 ! → ' "$d/list" && ! grep ':3 ' "$d/list"
```

Red (rc 1): `lake env lean` accepted; `M.lean:1 1 → 2`, `M.lean:3 true → false`, `M.lean:3 13 → 14`, `mutants: 3`. The actual arithmetic and negation sites were absent; both line-3 sites are inside a nested string.

This affects actual files: the decimal-only pattern ignores four hexadecimal integer-site obligations on a tested JSON line. The independently readable expression contains two additions, two subtractions and four literals (8 sites).

```bash
sed -n '143p' Fvtrace/Json.lean
node tools/mutate.mjs Fvtrace/Json.lean --list --lines 143-143 | tee "$d/sites"
grep -F 'mutants: 8' "$d/sites"
```

Red (rc 1): `let cp := 0x10000 + (hi - 0xD800) * 0x400 + (lo - 0xDC00)`, just `+ → -`, `- → +`, `+ → -`, `- → +`, `mutants: 4`. The sweep-7 reconciliation with `--list` in `units.md:304` cannot catch missing sites in `--list` itself. Another example:

```bash
sed -n '242,243p' FvtraceWasm/Build.lean
node tools/mutate.mjs FvtraceWasm/Build.lean --list --lines 242-243 | tee "$d/sites"
grep -F ':243 1 → 2' "$d/sites" && grep -F ':243 2 → 3' "$d/sites"
```

Red (rc 1): `Build.lean:242 0 → 1`, `Build.lean:243 0 → 1` twice. The index arguments `1` and `2` inside the interpolations were not listed; their quoted `"0"` fallbacks were.

Fix → Tokenize Lean literals, interpolation and operators; reconcile the affected tested files against the corrected site list before granting credit.

### reviewer-14-F18 · blocker · Name filtering silently removes genuine Spec claims

`TrustMain.lean:115-123`: `!n.isInternal` removes even a **public** `_PlantedProbe : Prop` and a private Prop definition from an imported spec module. Both were accepted by Lean; the ordinary name fails as required. `lean.md` Layout, `TrustMain.lean:9-15` and Decisions Stack require a proof for each claim. The name-filter ruling in `review-implement.md` GAP-F8 and type-alias fix F35 emphasize declaration kind over spelling. A skipped claim gets no audit or replay. This demonstrates incomplete coverage, not a bad shipped theorem.

```bash
p=Fvtrace/Spec.lean; cp "$p" "$d/base" || exit 2
trap 'cp "$d/base" "$p"; lake build Fvtrace «fvtrace-trust» >/dev/null; rm -rf "$d"' EXIT
for name in 'def NormalProbe' 'private def PrivateProbe' 'def _PlantedProbe'; do
  cp "$d/base" "$p"; echo "$name"
  printf 'namespace Fvtrace.Spec\n%s : Prop := Fvtrace.version = "bad"\nend Fvtrace.Spec\n' "$name" >> "$p"
  lake build Fvtrace «fvtrace-trust» > "$d/build" 2>&1 || { tail "$d/build"; exit 2; }
  lake exe fvtrace-trust > "$d/output" 2>&1; r=$?; grep -E 'Probe|trust: ' "$d/output"; echo rc=$r
  if [[ $r == 0 ]]; then missed=1; fi
done
test "${missed:-0}" = 0
```

Red (rc 1): ordinary control `FAIL Fvtrace.Spec.NormalProbe: no proof`, `trust: 28 claims, 1 findings`, `rc=1`. Both `private def PrivateProbe` and `def _PlantedProbe` give `trust: 27 claims, 0 findings`, `rc=0`. The trap restores the aggregate and rebuilds it.

Fix → Do not silently exclude user definitions by spelling. Identify compiler artifacts by provenance, or reject unaccounted declarations and reserve those naming forms explicitly.

### reviewer-14-F19 · blocker · Engine-key probe passes a broken key generator

`tools/gate-probe.sh:995-1003` compares command-substitution stdout but ignores `engine_key` failure. Missing files still produce a digest of the readable subset (`tools/gate.sh:253-256`). In particular, the probe on an incomplete checkout passes even when the key command itself fails. It also does not plant a changed engine despite the existing F75 acceptance (“a wasm change”). `ops.md` Probes require positive controls that check their named input.

```bash
mkdir -p "$d/tools" "$d/tests/engine"; cp tools/{gate,trust,lean-env,gate-probe}.sh "$d/tools/"; cp tests/engine/loader.test.mjs "$d/tests/engine/"
bash "$d/tools/gate-probe.sh" fast_engine; r=$?; echo fast_engine=$r
bash -c 'source "$1/tools/gate.sh"; engine_key' _ "$d"; echo key_rc=$?; test "$r" -ne 0
```

Red (rc 1): `probes: 2 passed, 0 failed`, `fast_engine=0`, then `key_rc=10` for the very same incomplete tree. Secondary test: mutate the key to omit the engine altogether, with every input present.

```bash
mkdir -p "$d/tools" "$d/tests/engine" "$d/.lake/build/wasm" "$d/web" "$d/examples/t" "$d/tests/fixtures" "$d/Fvtrace" "$d/Tests"; cp tools/{gate,trust,lean-env,gate-probe}.sh "$d/tools/"; cp tests/engine/loader.test.mjs "$d/tests/engine/"
(cd "$d" && touch .lake/build/wasm/engine.wasm web/{engine,worker}.js examples/t/trace.json tests/fixtures/a.json Fvtrace/{Export,Snapshot}.lean Tests/Snapshot.lean TestMain.lean lean-toolchain)
sed -i 's@cat .lake/build/wasm/engine.wasm @cat @' "$d/tools/gate.sh"
bash "$d/tools/gate-probe.sh" fast_engine; r=$?; echo fast_engine=$r; test "$r" -ne 0
```

Red (rc 1): still `probes: 2 passed, 0 failed`, `fast_engine=0`.

Fix → Require each key invocation to complete successfully, including in `tools/fast-gate.sh:26`. Plant both an actual engine change and a missing-input case in addition to the loader edit.

### reviewer-14-F20 · blocker · First deferred item escapes validation without a preamble

`tools/meta-lint.mjs:97-102` assumes `split` gives a non-item first segment, then discards it. At byte zero the first item is that segment. `ops.md` Gate `spec` + Session flow require acceptance on every item, not just entries after heading text. No rule mandates preamble text. F69 did not exercise this position.

```bash
p=.agent/deferred.md; cp "$p" "$d/base"; trap 'cp "$d/base" "$p"; rm -rf "$d"' EXIT
printf '%s\n' '- Planted task with no acceptance' > "$p"; source tools/gate.sh
head -1 "$p"; spec; r=$?; echo spec=$r; test "$r" -ne 0
```

Red (rc 1): `- Planted task with no acceptance`, `meta-lint: no prototype-* tags in this clone; tag check skipped`, `spec=0`.

Fix → Iterate item matches, rather than discarding a presumed preamble. Validate an item at byte zero and one following a heading.

### reviewer-14-F21 · blocker · A compiled but unimported Spec module goes unaudited

`TrustMain.lean:244` imports `Fvtrace` alone; no check establishes that it reaches every `Fvtrace.Spec.*` file. A new module with a public claim and no proof can be on disk **and** built (`.olean` exists) but absent from the successful audit. This differs from F18: its module is missing rather than its declaration filtered. `lean.md` Layout and `TrustMain.lean:9-13` define claims by the Spec module, not registration in `Fvtrace/Spec.lean`.

```bash
source tools/gate.sh
p=Fvtrace/Spec/NotInRoot.lean; test ! -e "$p" || exit 2; test -z "$(find .lake/build -name 'NotInRoot.*' -print -quit)" || exit 2; trap 'find .lake/build -type f -name "NotInRoot.*" -delete; rm -f "$p"; rm -rf "$d"' EXIT
printf 'import Fvtrace.Version\nnamespace Fvtrace.Spec\ndef NotInRoot : Prop := Fvtrace.version = "bad"\nend Fvtrace.Spec\n' > "$p"
lake build Fvtrace Fvtrace.Spec.NotInRoot «fvtrace-trust» > "$d/build" 2>&1 || { tail "$d/build"; exit 2; }
find .lake/build/lib/lean/Fvtrace/Spec -name 'NotInRoot.olean'
lake exe fvtrace-trust > "$d/result" 2>&1; r=$?; grep -E 'NotInRoot|trust: ' "$d/result"; echo rc=$r; test "$r" -ne 0
```

Red (rc 1): `.lake/build/lib/lean/Fvtrace/Spec/NotInRoot.olean`, `trust: 27 claims, 0 findings`, `rc=0`. F18’s ordinary-name control reached the audit after being added through the registered aggregate. No current omission inferred: all 27 simple `def … : Prop :=` declarations from the four existing Spec leaf files match the baseline count.

Fix → Enforce inventory equality (all project Spec files vs imported modules) before auditing; require the same registration for new proof files or check their reach explicitly.

### reviewer-14-F22 · minor · A valid non-ASCII shell filename fails the gate

`tools/gate.sh:483-488` reads printable git output instead of filenames. With default git quoting, `π` is passed as octal escapes inside literal quote marks, so the pinned scanner fails to open an existing valid script. `ops.md` Gate `shell` requires scanning all shell scripts. The same line-delimited selection idiom occurs in `tools/lean-style.sh:9` and `tools/gate.sh:264-269`; those other cases are a sweep direction, not separately tested.

```bash
source tools/gate.sh
p=review14-π.sh; test ! -e "$p" || exit 2; trap 'rm -f "$p"; rm -rf "$d"' EXIT
printf '#!/bin/bash\ntrue\n' > "$p"
shellcheck "$p" || exit 2; echo direct=0
shell; r=$?; echo shell=$r; test "$r" -eq 0
```

Red (rc 1): `direct=0`, `"review14-\317\200.sh": "review14-\317\200.sh": openBinaryFile: does not exist (No such file or directory)`, `shell=2`. With an SC2086 plant under the same name the direct scanner reported SC2086 (1); `shell` still reported that file error (2), not a false green.

Fix → Collect paths with `git ls-files -z` and NUL-safe readers throughout. Check the enumeration rc as well.

### reviewer-14-F23 · minor · Three copies of the proof-closure expansion

`TrustMain.lean:136-138,145-147,233-235` repeat the same `env.find?`, core-stop rule and `meaningDeps` traversal. After selecting only theorems with type exactly `.const c []` at lines 125-129 and not traversing theorem bodies (49-54), the second traversal even visits the statement again for each proof. `late.md` Review K requires reusing helpers and deriving, not repeating, state. Earlier F30 was drift between these very traversals, now fixed in `meaningDeps`.

Fix → Share the non-core closure helper across audit + fingerprint. For an exact claim constant proof use the computed statement closure plus its theorem node, preserving issue attribution.

### reviewer-14-F24 · minor · Local gate does not enforce its Node pin

`tools/gate.sh:11-13,228-240`, `tools/bootstrap.sh:12-23`. `ops.md:3` says `Node per` `.node-version`. CI provisions that pin, but neither local gate checks it. Check-set L asks for a firing check on such tool-decidable clauses. Control: `rg -Fn "node-version-file: .node-version" .github/workflows/gate.yml` expects one and finds line 80. `rg -n --hidden -e '\.node-version' -e 'process\.(versions\.node|version)' -e 'node (-v|--version)' tools tests package.json` → rc 1, no runtime guard. `package.json` only requests Node at least 24. This is an enforcement gap, not a claim about the correctness of a particular Node release.

```bash
p=.node-version; cp "$p" "$d/nodepin" || exit 2; trap 'cp "$d/nodepin" "$p"; rm -rf "$d"' EXIT
printf '99.0.0\n' > "$p"; source tools/gate.sh
printf 'required='; cat "$p"; printf 'running='; node --version
js_test > "$d/result" 2>&1; r=$?; tail -9 "$d/result"; echo js_test=$r; test "$r" -ne 0
```

Red (rc 1): `required=99.0.0`, `running=v26.15.0`, `pass 76`, `fail 0`, `js_test=0`. This plants a different required version, not a fake executable.

Fix → Guard the shared Node stages against a mismatched runtime, or explicitly scope the rule to provisioning/CI if alternate local runtimes are intentional.

### reviewer-14-F25 · minor · A multi-name tool install silently accepts missing names

`tools/fetch-tools.sh:50-57,104-107` counts all matching rows together. `tools/fetch-tools.sh:4` advertises `tools/fetch-tools.sh [name...]`; a nonexistent request rejected alone succeeds alongside an existing pin. This affects the explicit list interface, not the present gate’s default invocation.

```bash
bash tools/fetch-tools.sh absent; echo unmatched=$?
bash tools/fetch-tools.sh actionlint absent; r=$?; echo mixed=$r; test "$r" -ne 0
```

Red (rc 1): `fetch-tools: no pinned tool matches linux-x86_64 absent`, `unmatched=1`, then `mixed=0`. The runner had already bootstrapped the existing named tool.

Fix → Track the set of explicitly requested names that resolved on the selected platform. Report each missing name and fail if any are missing.

## Register

- `TrustMain.lean:170-205`, `tools/gate.sh:309-335` → security → MAIN.
- `tools/fast-gate.sh:16-24,41-43`: `ran` still lists stages a second time despite deriving skipped names from the registry (`8ca0704`, earlier F51); recording actual dispatch makes new fast stages harder to omit. No missing stage shown for the present list.
- `tools/gate.sh:273` lists tests/engine, schema, palette and renovate but omits `tests/skill/` from oxlint, despite inclusion in `tsconfig.json:22`, Prettier and js-test. No policy specifically granting that lint scope found. Tested by creating a fresh `tests/skill/reviewer14.test.mjs` containing `export const x = new Promise(() => {}); x.then(() => {});` and comparing `oxlint --type-aware --deny-warnings tests/skill/reviewer14.test.mjs` (1: `promise(always-return)` + `typescript(no-floating-promises)`) with `source tools/gate.sh; js_lint` (0: `Found 0 warnings and 0 errors.`). Removed by trap.

## Obstacles

- Scope: 41 M7 files read whole; `tools/tools.lock` bounded counts, `c/hacl/` only through the vendor manifest. Project code via `vf.sh` only. No whole gate, probe suite, actual CI push, release, scale, loaded-host run, or mutation campaign (MAIN’s baseline). No security assessment; pointers above.
- A combined symbol query initially included escaped control characters and did not run; three local follow-up regex searches (symbols, history, engine executable references) were malformed (`rg` 2). Corrected fixed-string/escaped searches completed. Some long history + units excerpts were bounded in the conversation display; full source files were retained in memory and the 41 M7 line counts matched disk.
- Initial priming took 8 min 3 s on the build host; the shell passed the still-running command to a background task after 120 s. It completed; its final output + rc, not the timeout, are F3.
- Build-host snapshot: Lean 4.37.0, Node 26.15.0, PyYAML 6.0.3, 496 tracked files, zero prototype tags. The tag check explicitly skipped in this clone. The 20 selected groups `lean_style layout replay_policy trust_cache ci_gate ledger install mutate empty_inputs fast_engine fanout provision together dispatch lean_version skill_frontmatter leftovers filler fast_tools meta` passed 74/74 controls. The anti-empty Node control exercises an empty folder, unlike F16. A clean `node_tests tests/skill/` passed 2/2 and printed both timings.
- Local history: a476cf0..3a01d43 (33 test/probe commits from `Tests/ Tests.lean tests/ tools/gate-probe.sh tools/probes/`; excerpts and selected full bodies, not a full historical re-execution or a pre-range credit audit). Coverage of adjacent modules is limited to deciding seams. Harmless title changes and strengthened checks (Windows replay, all linker warnings, removal of the obsolete advisory exception) not counted as demotions. Mutation campaigns and project-wide reachability are MAIN’s B11/B12.
- First batch and follow-ups ran as isolated subshells; each printed its own rc. Wrapper success means the batch completed, not that the reds above passed. The trusted-base test was a policy fixture, not an actual interrupted independent kernel replay. Native claims JSON was observed for the self-trace; status of a piped/tail-only smoke command is not treated as a full gate pass.
- Ran 92 controls in 27/46 registered groups, all passed (74 above + 5 install_dir/fetch_zip/fetch_retry/vendor + 1 lean_pure + 12 trust/trust_implemented_by). Did not repeat MAIN’s remaining 19 groups: capability, audit, cli, palette, meta_lint, renovate, assets, wasm, engine, examples, scale, compare, release, locks, c_headers, load, release_guard, release_tmpdir, fuzz. In particular, meta_lint’s tag control needs tags not on this build host. No external fetch in my timeout reproducer. No macOS/Windows execution, loaded-host timing, full independent replay or all self-trace replays. Baselines I did run: `lake exe fvtrace-trust` → 27 claims / 0 findings; `bash tools/statement.sh Fvtrace.Spec.VersionWellFormed` → version 4.37.0 header, Fvtrace.version 0.1.0.
- `source tools/gate.sh; examples` (`FVTRACE_HOME` temporary) passed, rc 0: self-trace + synthetic study valid with waived warnings and draft review. The separate self-trace `claims --json` observation returned `{ "can":7, "conditional":0, "open":2, "cannot":0 }`. Linter scope was checked separately with a local, temporary skill-test input. All test batches completed.
- Decision rule: a false green in a specifically promised gate predicate is a blocker, even where the misgraded input is a plant. A runtime precondition not checked locally, optional-helper behavior or stale wording without such a pass is lower. I infer no erroneous current scientific verdict from these controls. No policy change or waiver assumed.

reviewer-14-DONE-1
