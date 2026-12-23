# reviewer-4 — M2 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-4-F2, reviewer-4-F3, reviewer-4-F4, reviewer-4-F5, reviewer-4-F6, reviewer-4-F10 | All 17 M2 files incl. a476cf0 delta. Followed decoder, lookup + answer records, CLI/session/evaluation and page-loader seams. No wrong final state found; one missing page answer and incorrect output explanations. |
| K | reviewer-4-F1 | Shared model + route/status rules, indexed seam and proof helper reuse reviewed; exact WF-need proof repeated. MAIN handles whole-tree unused lemmas. |
| S | reviewer-4-F3, reviewer-4-F4, reviewer-4-F5, reviewer-4-F6, reviewer-4-F7, reviewer-4-F10 | Compared Spec, proofs and shared definitions with WF, S, G1–G13 and Decisions. Diagnostic and closure text and property credit exceed the code. |
| V | reviewer-4-F4, reviewer-4-F7, reviewer-4-F8, reviewer-4-F10 | Tests.lean wires every M2 test through TestMain. FVTRACE_TEST_AREAS=check,engine,details,plan-scale .lake/build/bin/fvtrace-tests: 315/315. Read cycle graph oracle, lint matrix, regressions, Details comparisons, mutation ledger + reuse commits. Missing parser property and ineffective setups. |
| L-lean4 | reviewer-4-F9 | Clean audit 27 claims, no findings. Trust probe and direct native_decide Spec plant refused; separate helper passed. Lean 4.37 decide accepted string length and inequality, rejected splitOn as documented. |
| L-lean5 | pass | Model.mustVerifyAt decreases i; closureFuel/search/lexLt/joinParts use structural recursion. No partial in M2; clean audit 27 claims; bash tools/gate-probe.sh trust 8/8 incl. trust-escape-hatch rc 1 on planted partial. Logical totality ≠ bounded stack (F2). |
| F: FV stance | pass | Recorded synthetic (two current proof receipts) C1 Conditional, C2 Pending; stale fixture O1 current=false, only overridden as what-if. G1/G1b and review input read. |
| F: Only background conditions | reviewer-4-F5 | Reused result chain reaches tested ceiling and refuses assumption; cycles reported. Duplicate reuse reason can falsely classify a background source. |
| F: Claim state | pass | G1/G2/G5/G8/G9/G12 and intrinsic before final; native synthetic counts existing 0/1/1/0, prospective open 1, E3 → C3 Fully supported, conflict on S → two cannot. |
| F: Conditional | reviewer-4-F2 | Premises in needs order; G6 verifies sentence pieces, G12 + G13 the gate. Native sentence exact, but page engine fails on a long legal Conditional sentence. |
| F: Entailment | reviewer-4-F10 | WF-entail and G1/G5 distinguish sole result restatement vs reasoning need. Removing C2 entailment rejected; synthetic C3 restatement reaches can on E3. Wrong coverage advice on an open reasoning need. |
| F: Subjects | pass | WF-subject + G7; E3 moved only new data C3, S conflict left C3 open. Reuse carries the source rule across subjects, not its status. |
| F: Exclusions | pass | WF-exclusion, WF-consistent, G8a/b and G2b read; pinned current X1 under both endpoint orientations derived only when proved, never assumed or open. |
| F: Results + lints | pass | Tested the synthetic waiver: strict pass, deleting it rc 1 L-statistical. Read and ran 5 levels × 32 subsets; all five lint ids and waiver lookup. |
| F: Where FV pays | pass | WorkExact sorted by unlocks, gates, id. Under O1/EN1/EN2 proved, O2 ranked first and unlocked C2. Mixed and blocked cases in Engine.acceptanceTests. |
| F: Experiments | reviewer-4-F3 | Closure, join, flags, moves, counts and sorting: E3/E1/E4; E2 inherits result contingency. Presentation confuses the closure with a temporal ordering. |
| F: Outcome honesty | pass | All six must-verify kinds with empirical route: tested ceiling, no closability, rejected assumed success. Failure admits only violated or no entry. Actual scientific honesty remains review, not inferred. |
| F: Plans | reviewer-4-F10 | PlanSound + PlanOptimal and search_eq/best_eq_ref read. C2 plan E1+E4 Conditional on R1,R2; at 21 relevant tooLarge; cheaper then smaller id E4+Z0; conflict inconsistent. Native plan-scale exercises 20. Independent exhaustive sample agreed; wrong route advice. |

## Findings

### reviewer-4-F1 · minor · K · repeated WF proof

`Fvtrace/Proofs/Engine.lean:477–486` (subject isolation) + `Fvtrace/Proofs/Plan.lean:566–575` (pruning) repeat the proof that every need of a claim in a WF trace is on its subject. This is the same projection from WF-refs + WF-subject, right down to `rw [hsub, hwf.2.2.1.1 c hc n hn sub hsub]` (`rg -Fn` matches both :486 and :575); only the trace argument changes. Breaks `late.md` Review: merge near-duplicates. Factor a single theorem over t and c in Proofs.Engine (already imported by Proofs.Plan).

### reviewer-4-F2 · major · C, F Conditional · long Conditional details stop the page engine

`Fvtrace/Present.lean:24`: `q :: "; " :: joinParts qs` recurses once per premise before constructing its output (also visible at `.lake/build/ir/Fvtrace/Present.c:200`, `v___x_21_ = lp_fvtrace_Fvtrace_Scenario_joinParts(v_tail_15_);`). Called on every Conditional sentence by `Fvtrace/Answers/Fast.lean:76` → `Fvtrace/Evaluate.lean:222` claim details. A legal 4,378,291-byte trace with one claim and 40,000 assumed statistical needs loads; its open details work. Supposing only EN1 proved, the page's verdict is Conditional and the native sentence is correct, but requesting that claim's details from the page then throws and ends the instance (`web/engine.js:149–155`). Not a timing red. Breaks kernel.md V-details, E-request (Parity), Sentences and Decisions Capability first. Test uses the snapshot and Wasm from a real `fvtrace export --html` via the actual loader in Node v26.15.0. No Chromium run here. No prior ruling found on long premise sentences. Use a stack-bounded traversal, e.g. fold into reversed pieces then reverse; retain G6 and compare the boundary case across engines.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
node --input-type=module <<'JS'
import { startEngine } from './web/engine.js';
import { readFileSync, writeFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
for (const n of [10,40000]) {
  const t=JSON.parse(readFileSync('tests/fixtures/synthetic.trace.json','utf8'));
  const fs=Array.from({length:n},(_,i)=>({...t.facts[2],id:'A'+i,text:'x'}));
  t.claims=[{...t.claims[0],needs:fs.map(f=>f.id),text:'c'}];
  t.facts=fs.concat({...t.facts[5],status:'open',evidence:undefined}); t.subjects.length=1;
  delete t.experiments; delete t.exclusions; delete t.waivers;
  const file=process.env.FVTRACE_HOME+'-'+n+'.json', page=file+'.html';
  const trace=JSON.stringify(t); writeFileSync(file,trace);
  const cli=(...args)=>execFileSync('.lake/build/bin/fvtrace',[...args,'--trace',file],
    { encoding:'utf8', maxBuffer:16777216 });
  cli('export','--html',page);
  const html=readFileSync(page,'utf8');
  const block=id=>html.split('id="fvtrace-'+id+'">')[1].split('</script>')[0];
  const e=await startEngine(block('engine')); const problem=e.load(block('snapshot'));
  if(problem) throw Error(problem);
  const ask=(whatif,details)=>JSON.parse(e.request(JSON.stringify({whatif,details})));
  console.log(n,'premises',trace.length,'bytes, open sentence:',ask('','claim:C1').sentence);
  const spec='EN1=proved', want='Assuming '+fs.map(()=>'“x”').join('; ')+': c';
  const native=JSON.parse(cli('eval','--whatif',spec,'--details','claim:C1'));
  if(native.sentence!==want)throw Error('native wrong');
  console.log('native sentence OK, page verdict:',ask(spec).claims[0].final);
  if(ask(spec,'claim:C1').sentence!==want) throw Error('wrong conditional sentence');
  console.log('conditional sentence OK');
}
JS
VF_END
)"
```

```text
10 premises 1531 bytes, open sentence: c
native sentence OK, page verdict: conditional
conditional sentence OK
40000 premises 4378291 bytes, open sentence: c
native sentence OK, page verdict: conditional
EngineError: RangeError: Maximum call stack size exceeded
    at guarded (…/web/engine.js:154:46)
    at Object.request (…/web/engine.js:166:26)
```

### reviewer-4-F3 · major · C, S, F Experiments · a creator and its prerequisite each run after the other

`Fvtrace/Cli.lean:825–826` (`Runs after:`), `web/panels.js:477–478` (`"Runs after "`), `README.md:161` (`gives the experiments that must run first`) treat every *other* member of `Scenario.closure` as an earlier experiment. Closure (`Fvtrace/Engine.lean:201–224`) is a set to include, not a schedule. The creator's own prerequisite also includes the creator by this rule. This case is expressly supported: kernel.md WF-outcome, Experiments and R2-C1; `Tests/Engine.lean:180–199`. E3 requires E0, so E0 runs first. Yet E0's CLI output tells the opposite. Earlier ruling CORR-F2/GAP-F2 (review-implement.md) requires earlier `requires`; this example satisfies it. Say “Also includes” for the rest of the closure, reserving “Runs after” for actual prerequisites. Check both displays. CLI reproduced; same GUI cause read statically.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
python3 -I - "$t" <<'PY'
import json,sys,subprocess,pathlib
T=json.load(open('tests/fixtures/synthetic.trace.json')); p=pathlib.Path(sys.argv[1])/'trace.json'
e=T['experiments'][2]; T['experiments'].insert(2,dict(e,id='E0',title='Prepare',success={'EN3':'proved'})); e['requires']=['E0']; p.write_text(json.dumps(T))
r=subprocess.run(['.lake/build/bin/fvtrace','experiments','--trace',str(p)],capture_output=True,text=True,check=True); print(r.stdout)
assert 'Runs after: E3.' not in r.stdout, 'E0 must run before E3 by explicit requires'
PY
VF_END
)"
```

```text
E0 Prepare (wet, months; on new data)
      Runs after: E3.
…
  E3 Collect a new cohort (wet, months; creates new data)
      Runs after: E0.
…
AssertionError: E0 must run before E3 by explicit requires
```

### reviewer-4-F4 · minor · C, S, V · the recommended repair creates a new error

`Fvtrace/Check.lean:205–220`: `omitting the entry is a valid repair for either`. For the sole forbidden success, `leave O2 out` changes the only WF-route error into WF-outcome: a success may not be empty (`kernel.md` WF-outcome, `Fvtrace/Check.lean:239`). `Tests/Check.lean:187` even names the message `a repair a success can take` on exactly this fixture; :109 expects the same advice on a singleton reuse. See review-implement-gui CLAIM-5 and review-maintain-code-review F6: both ruled out advising fixes that the outcome side disallows; the new evidence is a singleton success, not a failure. Keep the ruled refusal for reuses but qualify the omission advice for a sole success: replace it with an allowed assertion or remove/rework the experiment. Exercise the actual repair, including a must-verify fact with no asserting route.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
python3 -I - "$t" <<'PY'
import json,sys,subprocess,pathlib
T=json.load(open('tests/fixtures/synthetic.trace.json')); p=pathlib.Path(sys.argv[1])/'trace.json'
def check():
 p.write_text(json.dumps(T)); a=subprocess.run(['.lake/build/bin/fvtrace','check','--trace',str(p),'--json'],capture_output=True,text=True); print(a.returncode,json.loads(a.stdout)['errors']); return a.returncode, json.loads(a.stdout)["errors"]
assert check()[0]==0
s=T['experiments'][0]['success']; s['O2']='assumed'; rc,errs=check(); assert rc==1 and errs[0]['code']=='WF-route'
if errs[0]['message'].endswith('leave O2 out'):
 del s['O2']; assert check()[0]==0, 'following the only proposed repair does not satisfy WF-outcome'
PY
VF_END
)"
```

```text
0 []
1 [{'code': 'WF-route', 'path': '/experiments/0', 'message': 'outcome "O2": an outcome cannot assume O2: facts of kind result must be verified; leave O2 out'}]
1 [{'code': 'WF-outcome', 'path': '/experiments/0/success', 'message': 'a success asserts at least one fact'}]
AssertionError: following the only proposed repair does not satisfy WF-outcome
```

### reviewer-4-F5 · minor · C, S, F Only background conditions · wrong reason on a duplicate reuse

`Fvtrace/Check.lean:200`: `reuses {src}, which must be verified`. Model + WF-route read `mustVerify` from the **first** fact with the id. The diagnostic uses the **current** fact's source whenever one is present, even when it is not the reason for refusal. Appending an assumed reuse of statistical O3 is valid. Giving just that reuse the already taken id O2 (first = a result) makes the diagnostic claim O3 must be verified. `Tests/Check.lean:81–87` covers a duplicate **without** a source; sweep 7's reuse rulings hold here and O3 remains assumable. Name the duplicate/first fact when it drives the rule; reserve the source message for a source that actually forces verification.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
python3 -I - "$t" <<'PY'
import json,sys,subprocess,pathlib
T=json.load(open('tests/fixtures/synthetic.trace.json')); p=pathlib.Path(sys.argv[1])/'trace.json'
T['subjects'].append(dict(id='T',kind='existing',title='Other'))
a=dict(id='I',subject='T',kind='instantiation',instantiates='O3',text='reuse',status='assumed',route='human-ruling'); T['facts'].append(a)
def check():
 p.write_text(json.dumps(T)); r=subprocess.run(['.lake/build/bin/fvtrace','check','--trace',str(p),'--json'],capture_output=True,text=True); errs=json.loads(r.stdout)['errors']; print(r.returncode,errs); return errs
assert not check(); a['id']='O2'; errs=check(); assert errs[0]['code']=='WF-ids'
assert all('O3, which must be verified' not in x['message'] for x in errs), 'O3 is statistical and may be assumed'
PY
VF_END
)"
```

```text
0 []
1 [{'code': 'WF-ids', 'path': '', 'message': 'ids declared more than once: O2'}, {'code': 'WF-route', 'path': '/facts/9/status', 'message': 'O2 reuses O3, which must be verified, so O2 cannot be assumed.'}]
AssertionError: O3 is statistical and may be assumed
```

### reviewer-4-F6 · minor · C, S · path diagnostic asserts a false location

`Fvtrace/Check.lean:265`: `leaves the project folder`. WF-path is a syntax check, not a location test. `./README.md` points to this project's own README, but `.` is a forbidden segment. The rejection is correct; the explanation is not. State the path grammar or the violated condition. No change to path acceptance. No prior ruling on this message found.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
python3 -I - "$t" <<'PY'
import json,sys,subprocess,pathlib
T=json.load(open('tests/fixtures/synthetic.trace.json')); p=pathlib.Path(sys.argv[1])/'trace.json'
assert pathlib.Path('./README.md').resolve()==pathlib.Path.cwd()/'README.md'
T['facts'][0]['evidence']['artifacts'][0]['path']='./README.md'; p.write_text(json.dumps(T))
a=subprocess.run(['.lake/build/bin/fvtrace','check','--trace',str(p),'--json'],capture_output=True,text=True); errs=json.loads(a.stdout)['errors']; print(a.returncode,errs); assert errs[0]['code']=='WF-path'
assert 'leaves' not in errs[0]['message'], 'a forbidden dot segment does not leave the project'
PY
VF_END
)"
```

```text
1 [{'code': 'WF-path', 'path': '', 'message': 'artifact path "./README.md" leaves the project folder'}]
AssertionError: a forbidden dot segment does not leave the project
```

### reviewer-4-F7 · minor · V, S · the cited property bypasses the parser

`.agent/contracts/units.md:293`: ``Tests/Differential `arbitraryOverrides` (seeded) on both bodies`` is credited as a property of `Overrides.parse` first refusal and normalized output. That parser lives in `Fvtrace/Engine.lean:424–447`, not Evaluate. In `Tests/Differential.lean:356–361` the generator already returns typed `Overrides`. Its outputs go directly into `Scenario` or `Answers.withOverrides` (:516–518, :530, :586–595, :605). They never meet parsing, normalization, refusal precedence or CLI grouping. Control expected one: `rg -Fn 'private def arbitraryOverrides' Tests/Differential.lean` → :356, rc 0. `rg -nF -e 'Overrides.parse' -e 'Overrides.normalize' -e 'parseWith' -e 'Cli.' Tests/Differential.lean` → no matches, rc 1. The raw random specs in `tests/engine/cases.mjs` check the *same* parser across native and Wasm (`tests/engine/engine.test.mjs:61–80`), not shared parser mistakes. Engine and CLI pin individual examples. Earlier review-implement-engine R1.2 recorded 20,716 comparisons, not a committed test here. Add a fixed-seed or exhaustive string property against a separate simple refusal/order + normalized-key oracle, then correct the row (testing.md Test form; late.md Engineering Tests).

### reviewer-4-F8 · minor · V · three engine tests miss their stated preconditions

`Tests/Engine.lean:332–339` changes result O2 to empirical but leaves E1 asserting it checked. This fails WF-route and leaves O2 **out** of uncovered. Kernel.md Regression witnesses R3-K2 explicitly asks for O2 in uncovered too, but this test does not check it. The four existing `cov.uncovered` assertions (:103, :210, :217, :266) on other scenarios do not cover it. A separate valid CLI control on the synthetic example (set O2 empirical and remove O2 from E1's multi-entry success) did list O2 as uncovered. Repair the fixture and assert this; this is a test defect, not a wrong plan on a WF trace.

Same test-precondition defect: :92–94 uses `s.withOverrides` on a fixture without E5, so no weaker success occurs. The E5 in `ss` at :89 affects O4, not O1. Earlier GAP-F4 (review-implement.md) remains addressed by the later witness :152–179; remove the redundant no-op. At :130–131 the purported duplicate `O2=checked,O2=assumed` fails the result assumption rule before the duplicate check; use two independently allowed statuses and assert the reason. E2E `tests/e2e/gui.spec.js:217` does check the duplicate reason. All three are acceptance setups in Tests/Engine, not a reason to weaken the product rules. Contract: late.md Verification integrity (observable behavior) + R3-K2, R2-P2b, S-override.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
cat > "$t/CheckTests.lean" <<'END'
import Tests.Engine
open Fvtrace Tests
def main : IO UInt32 := do
  let t ← Tests.fixture
  let s : Scenario := { trace := t, current := fun _ => true }
  IO.println s!"E5 in base: {(t.experiment? "E5").isSome}; effects: {repr (s.successPairs ["E5"])}"
  IO.println s!"duplicate attempt: {repr (Overrides.parse t "O2=checked,O2=assumed")}"
  let emp := mapFact t "O2" fun f => { f with route := .empirical }
  let se : Scenario := { s with trace := emp }
  let cov := se.coverage (Tests.Engine.claimNamed emp "C2")
  IO.println s!"R3-K2 errors: {(Check.violations emp).map (·.rule.code)}; uncovered: {cov.uncovered}"
  let probes := [(t.experiment? "E5").isSome, cov.uncovered.contains "O2",
    match Overrides.parse t "O2=checked,O2=assumed" with
    | .error m => m == "O2 appears twice in the what-if"
    | .ok _ => false]
  IO.println s!"E5 present, O2 uncovered, duplicate reason: {probes}"
  return if probes.all id then 0 else 1
END
lake env lean --run "$t/CheckTests.lean"
VF_END
)"
```

```text
E5 in base: false; effects: []
duplicate attempt: Except.error "O2 cannot be assumed: facts of its kind must be verified"
R3-K2 errors: [WF-route]; uncovered: [O3, EN2]
E5 present, O2 uncovered, duplicate reason: [false, false, false]
```

### reviewer-4-F9 · minor · L-lean4 · proof-module helper outside the claim audit

`.claude/rules/lean.md:18` says `banned in proofs`, not only Spec claims. The frozen M2 sources obey this ban. A fresh helper in `Fvtrace/Proofs.lean` proved with `native_decide` nonetheless passes lean-style, build, and the audit. `TrustMain.lean:127–142` only collects axioms for proofs rooted at a Spec claim (anchors `if let .const c [] := t.type then`, `for c in claims do`). The stage exports those roots alone. Earlier review-maintain-code-review L-lean2 passed; the new plant tests a theorem in the proof module **not used by a claim**. Positive control: a direct proof of a new Spec claim by the same tactic on the same statement was refused: `FAIL Fvtrace.Spec.PlantedNative: Fvtrace.Proofs.plantedNative uses axiom Fvtrace.Proofs.plantedNative._native.native_decide.ax_1_1`, rc 1. Thus no production claim shown unsound; this is a deterministic rule coverage gap (late.md Engineering). Cover helpers too, or explicitly scope the rule to the audited claim proofs and their dependencies.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
test "$(realpath Fvtrace/Proofs.lean)" = "$PWD/Fvtrace/Proofs.lean"
sha256sum -c <<'HASH'
ea3af99a22fb7590d18a01ecc7ef388241112be538a51ee971b6ce1ce1d2572c  Fvtrace/Proofs.lean
HASH
cp Fvtrace/Proofs.lean "$t/backup"; trap 'cp "$t/backup" Fvtrace/Proofs.lean; rm -rf "$t"' EXIT
cat >> Fvtrace/Proofs.lean <<'END'
namespace Fvtrace.Proofs
theorem auxCheck : Fvtrace.version.length > 0 := by native_decide
end Fvtrace.Proofs
END
set -o pipefail; if ! bash tools/lean-style.sh; then exit 0; fi
lake build Fvtrace «fvtrace-trust» | tail -1
printf 'import Fvtrace.Proofs
#print axioms Fvtrace.Proofs.auxCheck
' > "$t/probe.lean"
lake env lean "$t/probe.lean"; set +e; lake exe fvtrace-trust --proofs "$t/proofs" | tail -1; rc=$?; set -e
cp "$t/backup" Fvtrace/Proofs.lean; lake build Fvtrace «fvtrace-trust» | tail -1
if test "$rc" != 0; then exit 0; fi
echo 'FAIL: no refusal of native_decide in helper proof'; exit 1
VF_END
)"
```

```text
Fvtrace/Proofs.lean: OK
Build completed successfully (149 jobs).
'Fvtrace.Proofs.auxCheck' depends on axioms: [propext,
 Classical.choice,
 Quot.sound,
 Fvtrace.Proofs.auxCheck._native.native_decide.ax_1_1]
trust: 27 claims, 0 findings
Build completed successfully (149 jobs).
FAIL: no refusal of native_decide in helper proof
```

### reviewer-4-F10 · major · C, S, V, F Entailment + Plans · coverage advice asks for a ruling on reasoning

`Fvtrace/Engine.lean:295` (`a ruling or a new method`) → `Fvtrace/Cli.lean:858–864` and `web/panels.js:300–322` (`a new experiment or a ruling.`). Every uncovered closable need gets the same suggestion. EN2 is the claim's reasoning fact. A human ruling can neither verify nor make it an admissible premise; on that route its ceiling is tested and its gap cannot close (Decisions Only background conditions, Conditional; WF-route and G5). The CLI suggests exactly the ruling that the engine refuses. `Tests/CliStore.lean:249` pins that advice. Earlier review-implement-gui REG-1 and f9ca480 separated violated needs; here EN2 is **open**. Base the hint on the engine's verification requirement, including transitive reuse, or give neutral advice that works for all routes. CLI reproduced; parallel GUI wording read, not driven.

Run from the frozen tree (expected test rc 0; actual rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-4 "$(cat <<'VF_END'
set -eu; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; export FVTRACE_HOME="$t/home"; f=.lake/build/bin/fvtrace
a=(--trace tests/fixtures/synthetic.trace.json --project examples/synthetic/project --whatif O1=proved)
"$f" plan C2 "${a[@]}" > "$t/plan"
cat "$t/plan"
"$f" plan C2 "${a[@]}" --json | python3 -I -c 'import json,sys; v=json.load(sys.stdin); print(v["plan"]);assert "EN2" in v["plan"]["uncovered"] and v["claim"]["entailment"]=="EN2"'
rc=0; "$f" eval --trace tests/fixtures/synthetic.trace.json --whatif EN2=assumed >/dev/null || rc=$?; test "$rc" = 2
if grep -Fq 'a new experiment or a ruling' "$t/plan"; then echo 'FAIL: a human ruling cannot verify EN2'; exit 1; fi
VF_END
)"
```

```text
C2 Pending verification [what-if, draft]: Treatment raises the marker.
  No set of suggested experiments raises this claim.
  No suggested experiment raises EN2. It needs a new experiment or a ruling.
  Stays as it is: O3 (no route allows a stronger status).
…
{'result': 'noImprovement', 'premises': ['O3'], 'gaps': ['O2', 'EN2'], 'uncovered': ['O3', 'EN2'], 'alternatives': [{'need': 'O2', 'experiment': 'E1', 'status': 'checked'}]}
fvtrace: EN2 cannot be assumed: facts of its kind must be verified
To see the options, run fvtrace eval --help.
FAIL: a human ruling cannot verify EN2
```

## Register

- `Fvtrace/Engine.lean:349–357`: skips comment omits pruning whenever the upper rank is strictly lower even with cheaper seeds. The condition correctly implements kernel.md Plans.

- `Fvtrace/Check.lean:336–339`: the cycle walk visits each position once, but preparing the successors sorts a second id index and performs binary searches. “Linear” applies to the walk after setup, not the entire diagnostic.

- `Fvtrace/Spec/Engine.lean:120–124` G10 is an identity on an arbitrary input list, not a proof about selection of existing claims in `Fvtrace/Evaluate.lean:250–270` or the JSON serializer. G8b :77–81 states final cannot; intrinsic follows from the incompatible list + G2b. Keep those distinctions when describing evidence.

- `Fvtrace/Cli.lean:869–883` + `web/panels.js:353–365`: coverage survives all plan variants in JSON, while text and UI omit alternatives outside planned, and text also omits post-plan premises as a dedicated list. Consider exposing them: I treated the kernel payload requirement as binding on JSON and did not infer an identical layout requirement for all text.

## Obstacles

- Scope at `3a01d43`: M2 only. MAIN owns unused-lemma reachability, full gates, full probe suite, scale, mutation campaigns, CI and releases; none run by this reviewer.
- Local inspection: two archive/range search expressions had bad escapes (a control byte and an unclosed character class); corrected with plain alternatives and fixed-string searches. An initial jq fixture count lacked grouping; corrected to 9 facts, 3 experiments. Long output previews cut part of a contract line and archive search; read the line from the held file and filtered the held full search by subject. No M2 source skipped.
- All project runs on the shared build host via vf.sh, temporary FVTRACE_HOME. Initial checksum preflight failed before testing (a missing newline read Version.leanH); corrected and verified all 3 hashes. The first failed preflight created an empty mktemp directory before setting a trap, whose random name was not printed, so cleanup of that one directory is unconfirmed. Two ancillary regex queries (README and proof-gate search) had bad escaping; replaced by held README text and a fixed-string search.
- Sampling: independent Python oracle (seed 98763) vs native `plan --json`, 96 traces / 4,400 subsets before prerequisite filtering: 65 noImprovement, 18 planned (same state and ids), 13 inconsistent; 0 disagreements. One existing subject, 6 facts, a random 1–7 experiments, explicit DAG prerequisites, mixed effort, assuming or proving successes, assumed exclusions, typed what-ifs; not all shapes. Separate CLI checks exercised prospective creation, verified exclusions and the 21-relevant limit. No full performance claim.
- Browser not run: F2 uses the shipped Wasm via the Node loader; F3/F10 use the real CLI and the GUI source. Gated tests run here = the four named native areas and the trust audit + individual trust probe only. No independent-kernel replay or fresh mutation campaign by this reviewer. No claim about the truth of real-world evidence; receipts and human interpretations remain the stated boundary.
- Build-host checks included batched subshells; rc values above are each probe’s own, not the batch’s trailing echo. Checked after the plants: build-host git status clean at `3a01d43` and SHA-256 matched the starting Spec.lean, Proofs.lean and Version.lean. No change to local tracked sources. Open interpretation: I applied `lean.md` “banned in proofs” to helpers (F9); the narrower interpretation and the plan-display distinction are stated above.

reviewer-4-DONE-1
