# reviewer-2 — M1 at 3a01d43

Scope fixed before inspection: all M1 paths in the ledger, plus each side of the codec's seams. Relative anchors and commands use the frozen reviewer tree (3a01d433b5096c6fc30f80ca933dd1c5d7a72cb0); project runs use the brief's vf.sh wrapper, one temporary FVTRACE_HOME per command. For each proof block start a fresh Bash in the tree with this prelude (the host has the build and toolchain):

```bash
d=$(mktemp -d); trap 'rm -rf -- "$d"' EXIT; export FVTRACE_HOME="$d/home"; fv=.lake/build/bin/fvtrace; set +e
```

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-2-F1, reviewer-2-F5, reviewer-2-F8 | Read parser, canonical and pretty forms, sorting proof, shape decoder/encoder, ABI, driver and caches with consumers. Focused native suite 249/249; controls expose the signature, omitted item diagnostics and incremental cache mismatches. |
| K | reviewer-2-F9, reviewer-2-F11 | Compared shared shape definitions, target lists and serializers. Screened declaration names against 196 tracked source/config files; `sortMembersAgree` is discovered by theorem type, not a dead helper. See register for nonblocking opportunities. |
| S | reviewer-2-F3, reviewer-2-F4, reviewer-2-F5, reviewer-2-F6, reviewer-2-F7, reviewer-2-F10 | Checked claims in comments, messages, skill, schema, kernel contract and units against code, real diagnostics and planted inputs. Only the sorting agreement is proved here, not the codec or shim. |
| V | reviewer-2-F2, reviewer-2-F3, reviewer-2-F7, reviewer-2-F8, reviewer-2-F11 | Traced both suites through `Tests.lean`, `TestMain`, `TestPure`, gate and fast gate, Ajv plus corpus replay. Reviewed Json/Decode/Encode mutation accounting in `units.md:302–316,327`, Digest M21 in the prior consultant table, and regression evidence including c056677. Proved false negatives under the stated plants. |
| L-lean9 | pass | `lakefile.lean:113–120` tracks the recursive `.h` set in both objects. `bash tools/gate-probe.sh c_headers fuzz`: 12/12, including `c-header-change` rc 1; restored hashes OK. |
| L-testing1 | reviewer-2-F7 | Reviewed generators, fixed seeds, failure labels, pinned regressions and theorem coverage. Planted period removal survives both schema suites even though the fixed id seed generates valid `q.`. |
| L-testing2 | reviewer-2-F3, reviewer-2-F8, reviewer-2-F11 | All five replay targets present and wired; 7+2+4+4+4 committed inputs pass. `fuzz` probe planted a newline change and failed with the named cause, rc 1. Decode oracle misses semantic loss. |
| F: Trace format | pass | The built `schema` output matched the tracked schema byte for byte (`cmp` rc 0); read all 67 shared cases. Node Ajv checks plus `Tests.Schema` passed, including the decoder-only 1.0 distinction. Diagnostic wording and coverage are separate findings. |
| F: Trace model | pass | Real `check`, `review`, `eval`, action and details through `web/envelope.js`; 5 routes × 2 kinds, restatement, headline, why, replay notice, review digest and experiment plan. Shape and semantic checks stay separate; no wrong scientific verdict observed. |

## Basis and scope

- Read the 107 tracked M1 files: the source, tests and rules against the frozen contracts; every schema case (16 accepted, 50 rejected, 1 decoder-only), all 21 replay inputs plus the dictionary. Checked all fields and differences from the base fixtures, including the requests and bindings in the four binary page seeds. Reviewed the 32-file delta from a476cf0 and relevant archived rulings. The name-use scan was lexical, not MAIN's environment reachability check.
- On vflab: `FVTRACE_TEST_AREAS=json,decode,fields,schema,json-scale,digest,fields-native .lake/build/bin/fvtrace-tests` 249/249, `node --test --test-reporter=dot tests/schema/` rc 0, `LEAN_ABORT_ON_PANIC=1 .lake/build/bin/fvtrace-fuzz replay tests/fuzz` 21 inputs and zero failures, `bash tools/gate-probe.sh c_headers fuzz` 12/12 with both restored file hashes verified; `fvtrace schema` byte-equal to disk. Coverage of syntax bounds, diagnostics, property seeds and digest vectors comes from those suites, not a proof of correctness.
- Real CLI: synthetic `check --strict` rc 0 with two current receipts, recorded `eval` decoded by the GUI module: C1 conditional, C2 and C3 open. Details plan E1+E4; applying that plan makes C2 conditional, not verified. The codec preserves questions, evidence, gaps, potential outcomes and qualifiers, consistent with Intent. No LLM or GUI presentation change here; the skill and GUI decoder were checked as consumers.
- Additional host differential: Ajv2020 over the printed schema vs presence of `review` in `check --json` (included on decode even if WF fails, `Cli.lean:380–413`). 265 samples, 60 decode, 205 refused, zero differences. Input: decorated `valid-replay-failed-exit` with instantiation, variant and explicit false restates, delete or null individual members, null array slots, add extra keys, vary Unicode/title text and the exit-code boundary classes. I passed a valid trace covering two kinds and five routes through the GUI decoder and checked the resulting fields and ceilings; the recorded digest after `review` matched Node SHA-256 over the independently sorted trace without the notice. No per-input verdict claim outside these runs.
- Severity judgments: F2 is a false gate success under an inherited area filter; no claim that CI set it. F1 concerns the type of every live call, not an observed wrong hash. F3 and F7 are faulty individual assurances demonstrated on controls, not failures of the current encoder or schema. F6 concerns a contract overstatement; I favor preserving the existing documented-by-test precheck. F8 concerns the separate incremental helper and was tested with `cc`, not the sanitizer link. No user decision required.

## Findings

### reviewer-2-F1 — Digest shim takes a nonexistent IO argument

major · `c/fvtrace_digest.c:27`, `:37–38`, `:57` ↔ `Fvtrace/Digest.lean:20–28`

The earlier code review passed native digest comparisons; the new evidence checks declarations against generated calls. The public C definitions take 1/3/2 arguments; the pinned Lean 4.37 compiler emits direct calls with 0/2/1. Every normal digest call therefore uses an incompatible function type. Separate compilation hides the C diagnostic. The unused trailing argument explains why these tests can pass on this host; I did not observe a wrong digest. The oracle is the actual generated caller under the Stack ruling, not a model of HACL*.

```bash
cc -fsyntax-only -I"$(lean --print-prefix)/include" .lake/build/ir/Fvtrace/Digest.c
cc -fsyntax-only -I"$(lean --print-prefix)/include" -Ic/hacl -Ic/hacl/include -DKRML_VERIFIED_UINT128 -include c/fvtrace_digest.c .lake/build/ir/Fvtrace/Digest.c
```

Control rc 0. With the shim visible, rc 1 (diagnostic excerpts):

```text
.lake/build/ir/Fvtrace/Digest.c:31:14: error: conflicting types for ‘fvtrace_sha256_new’; have ‘lean_object *(void)’
./c/fvtrace_digest.c:27:26: note: previous definition of ‘fvtrace_sha256_new’ with type ‘lean_object *(lean_object *)’
.lake/build/ir/Fvtrace/Digest.c:33:14: error: conflicting types for ‘fvtrace_sha256_update’; have ‘lean_object *(lean_object *, lean_object *)’
./c/fvtrace_digest.c:37:26: note: previous definition of ‘fvtrace_sha256_update’ with type ‘lean_object *(lean_object *, lean_object *, lean_object *)’
.lake/build/ir/Fvtrace/Digest.c:35:14: error: conflicting types for ‘fvtrace_sha256_finish’; have ‘lean_object *(lean_object *)’
./c/fvtrace_digest.c:57:26: note: previous definition of ‘fvtrace_sha256_finish’ with type ‘lean_object *(lean_object *, lean_object *)’
```

Drop all three trailing `world` parameters + casts, declare `new(void)`, and compile-check the definitions against emitted calls on toolchain changes. This concerns the shim alone, not the vendored hash implementation.

### reviewer-2-F2 — Full Lean gate silently honors the focused-run selector

blocker · `Tests/Harness.lean:83–85,98–106`, `tools/gate.sh:176,179` (M1 verification seam, shared with M7)

The focused-run area filter flows from the environment into both general gate commands. Selecting a nonexistent area makes the actual lean-pure gate function pass without running the codec, schema or any other test. This violates Verification integrity and ops.md's full-gate contract. A valid area can also yield an unintended subset.

```bash
(export FVTRACE_TEST_AREAS=schema; source tools/gate.sh; lean_pure); echo goodfilter=$?
(export FVTRACE_TEST_AREAS=not_an_area; source tools/gate.sh; lean_pure) >"$d/filter"; rc=$?
cat "$d/filter"; echo badfilter=$rc
if test "$rc" = 0 && grep -q '^0/0 checks passed' "$d/filter"; then echo 'FAIL empty suite passed'; exit 1; fi
```

Output on the frozen tree:

```text
68/68 checks passed (slowest: schema 368 ms)
goodfilter=0
0/0 checks passed (slowest: )
badfilter=0
FAIL empty suite passed
```

The assertion returned 1. The first call establishes that the schema checks exist. The second must run the entire gate suite or fail, never pass zero checks. Clear the filter at gate entry for both Lean stages, retaining opt-in focused execution outside the gate; reject empty selections in the harness. Witness ran the pure stage; the native path shares the same `area` + `report` and lacks an unset as well.

### reviewer-2-F3 — The decode replay checks a fixed point, not trace equality

minor · `FvtraceFuzz.lean:78–91` (gate replay and campaign), `.claude/rules/testing.md:22`

G-codec is `decode (encode t) = t`. The replay requires only a stable re-encoding plus equal counts of WF violations. A lost display field such as `why` meets both. This is a gap in the advertised replay oracle, not a claim that production currently loses that field. `Tests/Differential.lean:662–665` uses the correct stronger predicate separately. The old `review-implement.md` CORR-F5 ruling fixed outcome order, not this new replay.

Positive control using the committed restating-claim seed and exact target body, substituting a lossy encoder in a temporary test, never editing the source:

```bash
cat >"$d/Probe.lean" <<'EOF'
import FvtraceFuzz
open Fvtrace Fvtrace.Json
def loseWhy (x : Trace) : Value :=
  Encode.trace { x with facts := x.facts.map fun f => { f with why := none } }
EOF
sed -n '/^def decode (input/,/^$/p' FvtraceFuzz.lean | sed 's/Encode.trace/loseWhy/g' >>"$d/Probe.lean"
cat >>"$d/Probe.lean" <<'EOF'
def main : IO UInt32 := do
  let b ← IO.FS.readBinFile "tests/fuzz/decode/restates"
  let .ok t := decodeTrace b | return 2
  let .ok u := decodeTrace (loseWhy t).canonical.toUTF8 | return 2
  let code ← decode b
  IO.println s!"trace equality={u == t}, replay code={code}"
  return if (u != t && code == 0) then 1 else 0
EOF
lake env lean --run "$d/Probe.lean"
```

Result rc 1: `trace equality=false, replay code=0`. Expected nonzero replay code when a decoded trace changes. Compare `u != t` directly in the target, then exercise the WF checker separately.

### reviewer-2-F4 — Field diagnostics disagree with the accepted characters

minor · `Fvtrace/Decode.lean:83,87`, `Fvtrace/Cli.lean:606`, `skill/fvtrace/references/trace-format.md:3`

D-text and D-id, `kernel.md:9`. Exact anchors (`rg -Fn`): `text must be non-empty and free of control characters`; `letter, then letters, digits, _ . -`; `--reviewer and --note need non-empty text without control characters`; `Texts are non-empty and contain no control characters except newlines.` A string of three spaces is nonempty and control-free, yet fails. A line feed inside text passes, as does U+0085. A letter like é fails in an id. The error messages tell callers to supply values they already supplied.

```bash
"$fv" check --trace tests/schema/cases/invalid-space-only-text.json
"$fv" check --trace tests/schema/cases/invalid-id-non-ascii.json
for x in '   ' 'a\nb' 'a\u0085b'; do printf '{"fvtrace":1,"analysis":{"id":"A","title":"%s","summary":"S"},"subjects":[{"id":"S","title":"T","kind":"existing"}],"questions":[],"facts":[],"claims":[]}' "$x" >"$d/text"; "$fv" check --strict --trace "$d/text"; echo "text $x rc=$?"; done
"$fv" review --trace "$d/text" --reviewer '   '; echo blankreview=$?
"$fv" review --trace "$d/text" --reviewer $'a\nb'; echo multireview=$?
```

First two rc 1, respectively `error invalid-text /facts/0/text: text must be non-empty and free of control characters` and `error invalid-id /claims/0/id: "Cé" is not an id (letter, then letters, digits, _ . -; ≤ 64)`. Loop rc per check 1/0/0, reviewer rc 2/0. Name ASCII explicitly for ids. For text say that a character other than a space or line feed is needed and that the only C0 control permitted is a line feed. Use the same rule in review and the skill.

### reviewer-2-F5 — A wrong-length exclusion hides its item errors

minor · `Fvtrace/Decode.lean:304–311,379–380` ↔ `schema/trace.schema.json:193–199`

The decoder promises `otherwise every shape error is` listed. D-id + the schema apply to each array slot independently of minItems/maxItems. Given three malformed entries it reports only the length; deleting the last one reveals errors in the two unaltered entries. It knows the member type even when the length is wrong.

```bash
printf '%s' '{"fvtrace":1,"analysis":{"id":"A","title":"T","summary":"S"},"subjects":[{"id":"S","title":"T","kind":"existing"}],"questions":[],"facts":[],"claims":[],"exclusions":[{"id":"X","subject":"S","between":["0",false,"!!"],"text":"X","status":"open","route":"lean"}]}' >"$d/pair"
"$fv" check --trace "$d/pair"; echo overlength=$?
sed 's/,"!!"//' "$d/pair" >"$d/pair2"; "$fv" check --trace "$d/pair2"; echo exactpair=$?
"$fv" check --trace "$d/pair" >"$d/got"; test $? = 1 || exit 2
for key in 'length /exclusions/0/between:' 'invalid-id /exclusions/0/between/0:' 'type /exclusions/0/between/1:' 'invalid-id /exclusions/0/between/2:'; do
    grep -F "$key" "$d/got" || { echo "missing $key"; exit 1; }
done
```

Test rc 1. First output: `error length /exclusions/0/between: expected exactly two fact ids` alone. Control: `invalid-id /exclusions/0/between/0` and `type /exclusions/0/between/1`. Assertion: `missing invalid-id /exclusions/0/between/0:`. Report length from the raw list, then check each present item at its index even when the length is wrong.

### reviewer-2-F6 — The contract promises an unreachable UTF-8 diagnostic

minor · `.agent/contracts/kernel.md:7` ↔ `Fvtrace/Json.lean:122,164,288`, `Tests/Json.lean:83–86`

D-json includes `invalid UTF-8 in string` among token errors at the token's first byte and says these errors are pinned in Tests/Json. Instead, `if !input.validateUTF8 then .error { offset := 0` short-circuits the whole document. The existing test explicitly expects `(0, "input is not UTF-8")`. This does not affect rejection, but the message and position are different for any such token after byte 0. Sweep 8 R6 (`maintain-deferred-8.md:12`) fixed the statement for token errors; the new witness distinguishes global validation from a token error.

```bash
printf '{\n "x": "\377"\n}' >"$d/invalid"
"$fv" check --trace "$d/invalid"; echo badbytes=$?
"$fv" check --trace "$d/invalid" >"$d/out"; test $? = 1 || exit 2
grep -F 'line 2, column 7: invalid UTF-8 in string' "$d/out" || { cat "$d/out"; exit 1; }
```

Test rc 1; actual `error syntax : line 1, column 1: input is not UTF-8`, expected by the contract `line 2, column 7: invalid UTF-8 in string` (the opening quote of the value). Keep the tested whole-document precheck and correct D-json's list and precedence; alternatively implement and test the stated position.

### reviewer-2-F7 — Seeded field properties do not compare to the published patterns

minor · `Tests/Decode.lean:149–191,246–253,279–285`, `tests/schema/schema.test.mjs:14–34` ↔ `.agent/contracts/kernel.md:9`

D-id, D-text, D-date, D-sha: `Each = the schema's pattern` and `held equal by seeded properties`. The generated cases compare Lean against handwritten Lean predicates. Neither side reads the schema. Only the fixed corpus reaches Ajv. The replay-failure reason pattern uses the same approach. The patterns agree today; this is an untested contract dependency. Prior F7 (`review-maintain-code-review.md:234`) corrected particular regexes; the new witness changes a different character class that the existing seed actually exercises.

```bash
cat >"$d/Gen.lean" <<'EOF'
import Tests.Decode
open Tests Tests.Decode
def main : IO Unit := do
  let xs := sample seed (listOf 2000 genId)
  IO.println s!"generated valid ids with periods: {repr ((xs.filter fun s => Fvtrace.Decode.validId s && s.contains '.').take 5)}"
EOF
lake env lean --run "$d/Gen.lean"
mkdir -p "$d/schema" "$d/tests"
cp -R tests/schema "$d/tests/"
ln -s "$PWD/node_modules" "$d/node_modules"
sed 's/0-9_.-/0-9_-/' schema/trace.schema.json >"$d/schema/trace.schema.json"
node --test --test-reporter=dot "$d/tests/schema/schema.test.mjs"; echo ajv=$?
FVTRACE_TEST_AREAS=decode,schema .lake/build/bin/fvtrace-tests; echo lean=$?
sed 's/"C1"/"q."/g' tests/schema/cases/valid-restating-claim.json >"$d/example"
"$fv" check --strict --trace "$d/example"; echo cli=$?
node --input-type=module - "$d" <<'JS'
import {Ajv2020} from 'ajv/dist/2020.js'; import {readFileSync} from 'node:fs';
const parse=f=>JSON.parse(readFileSync(f)); const d=process.argv[2];
const ok=f=>new Ajv2020({strict:true}).compile(parse(f))(parse(d+'/example'));
const old=ok('schema/trace.schema.json'), plant=ok(d+'/schema/trace.schema.json');
console.log({old,plant}); if(old&&!plant)process.exitCode=1;
JS
```

`generated valid ids with periods: ["q.", "Z.", "Z.", "Aaz.", "qA."]`. With periods removed from the *copy* of the published id pattern, Node still reports `ajv=0`, the Lean decoder + schema areas report `122/122 checks passed` and `lean=0`. The CLI accepts the generated id (`cli=0`); the final independent check prints `{ old: true, plant: false }`, rc 1. The asset test checks only embedded bytes against disk; this is not a claim to have rebuilt the entire application with the planted schema. Feed the generated strings and decoder verdicts to Ajv using the actual schema in the gate.

### reviewer-2-F8 — The tooling object cache does not track headers

minor · `tools/fuzz.sh:52–61,77–80`

The documented build can silently reuse the old shim or HACL* object after replacing a header with changed contents. The same class as `review-maintain-code-review.md:260` F33, in a newer independent compiler cache; Lake correctly tracks its own files (L-lean9), but those are not the objects this script links. This breaks Correctness and the test-form requirement to use the current shim. Fresh CI builds do not rely on this cache.

```bash
cc=cc; source <(sed -n '/^compile() {/,/^}/p' tools/fuzz.sh)
cp -R c/hacl "$d/hacl"
flags=(-I"$(lean --print-prefix)/include" -I"$d/hacl" -I"$d/hacl/include" -DKRML_VERIFIED_UINT128)
compile c/fvtrace_digest.c "$d/digest.o" "${flags[@]}"; echo first=$?
test -f "$d/digest.o" || exit 2
printf '\n#error M1_HEADER_MUST_REBUILD\n' >>"$d/hacl/Hacl_Hash_SHA2.h"
compile c/fvtrace_digest.c "$d/digest.o" "${flags[@]}"; echo cached=$?
cc "${flags[@]}" -c c/fvtrace_digest.c -o "$d/fresh.o"
```

Original helper, actual shim, a temporary header copy. Output: `first=0`, `cached=0`; direct compile rc 1, `Hacl_Hash_SHA2.h:204:2: error: #error M1_HEADER_MUST_REBUILD`. Both recompilations should fail on that input. Track header dependencies (or just rebuild these small objects); include the compiler identity in cache validity.

### reviewer-2-F9 — The outcome schema is copied twice

minor · `schema/trace.schema.json:251–259,260–268`

Cleanup (late.md Review): `success` and `failure` are the identical map shape. `cmp <(sed -n '252,258p' schema/trace.schema.json) <(sed -n '261,267p' schema/trace.schema.json)` returns 0. Both have the same `"propertyNames":` id and choice of status; the extra status restrictions are in WF-outcome, not either schema. Both decoder paths use `outcome` already (`Fvtrace/Decode.lean:295–296`). As with the duplicate date pattern in prior F46, define one `$defs/outcome` and reference it in both places.

### reviewer-2-F10 — Page test and bridge comments misstate the byte boundary

minor · `FvtraceFuzz.lean:115–116`, `c/page_engine.c:1–3` (M1/M6 seam)

Exact bytes: `split: a NUL inside a what-if` describes a split in `c/page_engine.c`; `compiled to WebAssembly alone` and `as it does from the command line` describe that bridge. It is the test wrapper `tools/fuzz/driver.c:52–62` that splits the two payloads (`const uint8_t *nul = size ? memchr`). The bridge takes separate buffers on separate calls. `tools/fuzz.sh:82,89` also compiles and links it natively; `kernel.md:152` says `Requests argv cannot carry (an embedded NUL)`. Name the test driver as owner of that framing; distinguish native tests from the shipped page, and the native test hook from CLI argv.

### reviewer-2-F11 — Campaign coverage is a manually synchronized list

minor · `FvtraceFuzz.lean:148–150`, `tools/fuzz.sh:19`, `.github/workflows/fuzz.yml:29`, `tools/gate.sh:248,359–395`

The three target lists agree at this revision. Whether the scheduled campaign names all five targets in `testing.md` is mechanically decidable (L, late.md Engineering). Nothing compares the campaign roster to the replay and launcher lists. `fanout` checks other matrices; `fuzz` exercises the replay list alone. Removing a target from the workflow silently drops its campaign from a valid matrix.

```bash
source tools/gate.sh
cp -R .github "$d/"
for item in tools .lake tests; do ln -s "$PWD/$item" "$d/$item"; done
(cd "$d" && fanout) || exit 2
bash tools/fuzz.sh targets | paste -sd, -
sed -i 's/, digest\]/]/' "$d/.github/workflows/fuzz.yml"
grep 'target: \[' "$d/.github/workflows/fuzz.yml"
(cd "$d" && fanout); a=$?
(cd "$d" && fuzz); b=$?
echo "fanout=$a replay=$b"
if ((a == 0 && b == 0)); then echo 'FAIL omitted target undetected'; exit 1; fi
```

Baseline fanout passes. Plant output: `json,decode,request,page,digest`, `target: [json, decode, request, page]`, `fuzz-replay digest: 4 inputs, 0 failed`, `fanout=0 replay=0`, `FAIL omitted target undetected` rc 1. Compare the three sets in a gate check with an omission control (or derive them from one definition). This checks roster consistency only; it does not run a campaign.

## Register

- `.agent/contracts/kernel.md:64` — security → MAIN.
- `Fvtrace/Decode.lean:40,45,51`: temporary character lists for id, text and date checks. Consider cheap length guards and streaming string predicates for long values; I did not benchmark this.
- `tests/schema/cases/valid-minimal.json:36`: “valid” means decodable, not necessarily well-formed. The fixture’s assumed entailment cannot pass WF-route. The tests intentionally grade decoding only.

## Obstacles

- Lean LSP hover on `Fvtrace/Json.lean:286` returned no result. Used the source, `rg` callers and Lean via the build host.
- Full gates, verification replay, CI, campaign runs, release and reference timings belong to MAIN; these are not local all-clear claims. The vendored library is not a target; checked its public declarations and shim handoff only.

- The first vf.sh command passed the shell’s two-minute foreground limit. It finished in the background, rc 0, with all 12 controls. The first run copied the build cache. The status filter on `offload status` did not show this tree; completion and the saved log established the result. A REPL reset cleared local variables, not the review file or remote results.
- Corrected during review: a local `rg` expression had an unmatched parenthesis; a temporary Python byte-fixture command had an unterminated string (then a missing file, rc 2); one combined shell command lacked a newline after its heredoc delimiter (rc 2). Reran the search, generated bytes with `printf`, reran both outstanding controls. Earlier broad displays were cut; used whole source reads, narrower ranges and structural fixture comparisons for decisions. History display slices were leads, not exhaustive history checks.
- Did not rerun historical timings, authoring-time discovery counts, mutation campaigns, proof audit, sanitizer campaigns or cross-platform builds; checked the recorded evidence and wiring. No browser session, full CLI sweep or numerical scaling claim: GUI seam tested in Node, command tests sampled as above. No claim about behavior on other ABIs, multi-gigabyte single updates, or other projects.

reviewer-2-DONE-1
