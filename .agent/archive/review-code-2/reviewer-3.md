# reviewer-3 — M2 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-3-F2, reviewer-3-F3, reviewer-3-F4, reviewer-3-F5 | Read all 17 M2 files, including all four proof files, and traced decoder → WF, Lookups/Answers → envelope, CLI + reader seams. No wrong computed claim found. Diagnostics and two text projections fail. |
| K | reviewer-3-F1 | Shared WF projections duplicated in isolation and plan pruning; fact-id lemma repeated. See F1. |
| S | reviewer-3-F2, reviewer-3-F3, reviewer-3-F4, reviewer-3-F5, reviewer-3-F6, reviewer-3-F7 | Spec propositions checked against WF, G1–G13 and the shared lists/joins. Repair, schedule, route and test-evidence assertions overreach; no contrary formal verdict found. |
| V | reviewer-3-F6, reviewer-3-F7 | Tests.lean:39–67 wires check, engine, details, plan-scale; native focused run 315/315. Fixture-precondition and parser coverage failures below; campaign ownership under Obstacles. |
| L-lean4 | reviewer-3-F8 | No use on target. Spec proof plant rejected; loaded auxiliary theorem outside the claims accepted. Literal length and nonempty decide reduced; splitOn did not. |
| L-lean5 | pass | No partial declarations in M2; structural recursion or Model:322 termination_by. Clean fvtrace-trust 27/0; planted partial reached from a claim rejected as opaque. |
| F: FV stance | pass | Synthetic check --strict: two current receipts. Rewording O1 made it stale, changing C1 from conditional to open. Verified and unverified states inspected through eval. |
| F: Only background conditions | reviewer-3-F2, reviewer-3-F3 | Reused result chain ceilings tested/tested vs assumed for a reused provenance; parsed and recorded violations, cycle rejection. False diagnostics, not incorrect acceptance. |
| F: Claim state | pass | Recorded final C1 conditional, C2 open, C3 open; success:E3 → can, failure:E1 → C2 cannot. Existing counts exclude C3. |
| F: Conditional | pass | G12/G13 + sentence parts; eval --details claim:C1 quotes R1 then R2 verbatim; plan:C2 reaches conditional. |
| F: Entailment | pass | Deleting C2 entailment fails WF-entail; C3 restates M1 without one. Human/empirical ceilings from G5 + assumptions test. |
| F: Subjects | pass | G7 + WF-subject. success:E3 lights only prospective C3, leaves C1/C2 unchanged; conflict on S leaves C3 open. |
| F: Exclusions | pass | Verified pinned relation O2/O1 derives O2 violated with witness; asserted pair in needs and conflict scope confirmed. Both sides recorded assumed fail WF-consistent. |
| F: Results + lints | pass | Five L-* rules × all 32 kind masks in Check suite; synthetic L-statistical waiver present, removing it fails check --strict. |
| F: Where FV pays | pass | WorkExact + order/ties in Engine suite. After success:E1 only O3 unlocks C2. Violated blockers checked separately. |
| F: Experiments | reviewer-3-F5 | Preview counts, breaks, result flag, trace closure and E3/E1/E4 ranking match. Creator dependency text invents chronology. |
| F: Outcome honesty | reviewer-3-F2 | WF-route/outcome status restrictions, invalid singleton case, failure:E1. A valid rerun/proof or a scientific counterexample is an author obligation, not inferred by the engine. Incorrect repair advice. |
| F: Plans | reviewer-3-F4 | G4a/b, closure, joins, pruning, exact fold and tie order read. C2 plan E1+E4; 20 identical candidates → K00 then 21 → tooLarge. Route hint conflicts with must-verify. |

## Findings

Reproduction: 3a01d43. File references are relative to the frozen reviewer tree. Each shell block runs from the review base; the driver runs in the isolated tree on the build host. For F2–F5 define the function below once, then run the indicated case. Each case is independent; expect rc 1 on this revision. Outputs omit traceback scaffolding and incidental paths.

```bash
red_m2() {
  local suffix
  suffix=$(cat)
  bash <work-tree>/.scratch/review/vf.sh reviewer-3 "$(cat <<'M2_HEADER'
set -eu; tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT; export FVTRACE_HOME="$tmp/home"; bin=.lake/build/bin/fvtrace; python3 -I - "$tmp" <<'PY'
import json, pathlib, subprocess, sys
x=json.load(open('examples/synthetic/trace.json'))
f=pathlib.Path(sys.argv[1])/'t.json'
def run(*args):
    f.write_text(json.dumps(x))
    return subprocess.run(['.lake/build/bin/fvtrace', *args, '--project','examples/synthetic/project','--trace',str(f)], text=True, capture_output=True)
def chk():
    p=run('check','--json'); d=json.loads(p.stdout)['errors']; print(p.returncode,[(a['code'],a['path'],a['message']) for a in d],flush=True);return d
M2_HEADER
)
$suffix
PY"
}
```

### reviewer-3-F1 · minor · K — duplicate well-formedness proof obligations

`Fvtrace/Proofs/Engine.lean:477–486` (subject isolation) and `Fvtrace/Proofs/Plan.lean:566–575` (pruning) independently recover each need's subject via WF-refs + WF-subject. The proof body is identical; only the trace parameter in the goal and `hres` differs. This duplicates the manual projection of fields from the WF conjunction, so changing the model requires the same repair twice. `.agent/law/late.md` Review: “near-duplicate blocks merged”. Witness: `rg -Fn 'have ⟨_, _, hneedsR, hentR, _⟩ := hwf.2.1.1 c hc' Fvtrace/Proofs` → Engine:479 + Plan:568. The same class: Engine:698–702 reconstructs `s.trace.factIds.Nodup` from WF-ids despite the new helper `Fvtrace/Proofs/Check.lean:408–416` (same list by definition, different proof). Prior review F54 fixed other engine duplicates, not these. Extract a single subject-of-need theorem in Proofs.Engine (Plan imports it); share Check.factIds_nodup or move that lemma to their common layer.

### reviewer-3-F2 · minor · WF-route recommends statuses or repairs the same checker refuses

`Fvtrace/Check.lean:205–220`: “omitting the entry is a valid repair for either” is false for the only success entry. `Tests/Check.lean:184–190` even calls that a repair on a singleton; the test checks only the wording. `kernel.md` WF-outcome requires a nonempty success (failure alone may be empty). Prior MAINTAIN review F6 fixed the failure-side suggestion; IMPLEMENT GUI CLAIM-5 fixed nonasserting choices. New witness F2a: take a valid singleton success, make it assumed, then do exactly what the diagnostic asks. This also affects a reused fact; WF-route quotes that reuse text in the contract, so preserve its specific premise and clarify the repair there too.

```text
0 []
1 [('WF-route', '/experiments/1', 'outcome "M1": an outcome cannot assume M1: facts of kind result must be verified; leave M1 out')]
1 [('WF-outcome', '/experiments/1/success', 'a success asserts at least one fact')]
AssertionError: recommended repair introduced a new violation
```

`Fvtrace/Check.lean:197–198`: “tested or a verified status” is also false advice for a must-verify fact on an empirical or human-ruling route. No verified status is allowed (§ Model, WF-route); changing the status to either verified value preserves WF-route, not just a missing receipt. F2b:

```text
1 [('WF-route', '/facts/1/status', 'O2 cannot be assumed: facts of kind result must be verified, so record open, tested or a verified status')]
1 [('WF-route', '/facts/1/status', 'proved exceeds route empirical'), ('WF-receipt', '/facts/1/evidence', 'a verified status needs artifacts with sha256, a verifier, a statement and a statementDigest')]
1 [('WF-route', '/facts/1/status', 'checked exceeds route empirical'), ('WF-receipt', '/facts/1/evidence', 'a verified status needs artifacts with sha256, a verifier, a statement and a statementDigest')]
AssertionError: no verified status permitted on empirical route
```

Fix: select advice by route, side and cardinality. If omitting the last assertion, the author must instead supply a valid assertion or remove the suggestion; recommend a verified status only where the route permits it.

```bash
red_m2 <<'M2_CASE'
s=x['experiments'][1]['success']; assert not chk()
s['M1']='assumed'; d=chk(); assert [e['code'] for e in d]==['WF-route']
if 'leave M1 out' in d[0]['message']:
    del s['M1']; assert not chk(), 'recommended repair introduced a new violation'
M2_CASE
```

```bash
red_m2 <<'M2_CASE'
fct=x['facts'][1]; assert fct['id']=='O2'; fct.update(route='empirical',status='assumed')
x['experiments']=[e for e in x['experiments'] if e['id']!='E1']; d=chk()
fct['status']='proved'; chk(); fct['status']='checked'; chk()
assert not any('or a verified status' in e['message'] for e in d), 'no verified status permitted on empirical route'
M2_CASE
```

### reviewer-3-F3 · minor · A repeated id can falsely classify the second record’s source

`Fvtrace/Check.lean:199–202,223–225`. WF-route uses the first fact with an id (`kernel.md` § Model), but `disallowed` uses the later record’s source to explain that decision. A second O2 reusing the assumable R1 gets “O2 reuses R1, which must be verified”. The input is correctly rejected for WF-ids; the extra sentence is false. Compare `Tests/Check.lean:82–88`, which exercises only the no-source duplicate. New evidence beyond the malformed-collection equality reviews: renaming **only** the second id makes the reuse legal. F3:

```text
1 [('WF-ids', '', 'ids declared more than once: O2'), ('WF-route', '/facts/8/status', 'O2 reuses R1, which must be verified, so O2 cannot be assumed.')]
0 []
AssertionError: R1 is an assumable provenance fact
```

Fix: account for a repeated declaration before naming a reuse source (the “listed first” fallback already exists). Keep the WF predicate and first-position rule.

```bash
red_m2 <<'M2_CASE'
x['subjects'].append(dict(id='T',title='Other study',kind='existing'))
r=dict(id='O2',subject='T',kind='instantiation',instantiates='R1',text='Repeated.',status='assumed',route='human-ruling')
x['facts'].append(r); d=chk()
r['id']='I2'; assert not chk()
assert not any('R1, which must be verified' in e['message'] for e in d), 'R1 is an assumable provenance fact'
M2_CASE
```

### reviewer-3-F4 · major · A plan tells users to get a ruling for facts that must be verified

`Fvtrace/Cli.lean:856–866` (also `web/panels.js:297–333`) treats *closable* as *may be raised by a ruling*. `kernel.md` § Model, G12/G13 and Decisions “Only background conditions may be assumed” forbid this for O2 (result) and EN2 (entailment). Their ceilings are checked and proved, respectively. Removing just E1 from the synthetic study is valid; the plan must not present a ruling as a route for those needs. `Tests/CliStore.lean:248–250` actually pins “It needs a new experiment or a ruling.” for EN2. Prior IMPLEMENT GUI REG-1 + f9ca480 separated violated needs; this trace has none.

```text
0 []
C2 Pending verification [draft]: If the treatment did nothing, a difference this large would arise by chance in fewer than 1 in 20 random assignments.
  No set of suggested experiments raises this claim.
  No suggested experiment raises O2, EN2. They need a new experiment or a ruling.
  Stays as it is: R1, R2 (no route allows a stronger status).

AssertionError: a ruling cannot verify either O2 or EN2
```

Fix: use an engine-owned route-aware hint (including reuse chains), or omit the indiscriminate ruling suggestion. Update the contradictory oracle. The plan JSON’s coverage is correct.

```bash
red_m2 <<'M2_CASE'
x['experiments']=[e for e in x['experiments'] if e['id']!='E1']; assert not chk()
p=run('plan','C2'); print(p.stdout,flush=True); assert 'or a ruling' not in p.stdout,'a ruling cannot verify either O2 or EN2'
M2_CASE
```

### reviewer-3-F5 · major · The experiment list gives a circular execution order for a valid creator prerequisite

`Fvtrace/Cli.lean:821–826` and `web/panels.js:476–478` read every other member of the success closure as something that runs *before* this experiment. `kernel.md` WF-outcome and § Experiments distinguish explicit earlier prerequisites from the creator added for a prospective subject. R2-C1 expressly allows the creator’s own prerequisites; `Tests/Engine.lean:180–196` exercises the right closure, not the schedule. For E3 requiring Prep, both closures include both ids, but Prep must precede E3. New evidence beyond IMPLEMENT GAP-F4: the program asks for both orders on the same validated input.

```text
0 []
  E3 Collect a new cohort (wet, months; creates new data)
      Runs after: Prep.
  Prep Plan collection (dry, months; on new data)
      Runs after: E3.
AssertionError: Prep is an explicit prerequisite of E3
```

Fix: keep the closed set for previews and plans; describe co-membership as such, not as chronology. Reserve “Runs after” for actual order constraints; include this case in presentation tests.

```bash
red_m2 <<'M2_CASE'
x['facts'].append(dict(id='N0',subject='N',kind='numerical',text='The design is checked.',status='open',route='lean'))
x['experiments'][1]['requires']=['Prep']
x['experiments'].insert(1,dict(x['experiments'][1],id='Prep',title='Plan collection',kind='dry',method='Check design.',requires=[],success=dict(N0='proved'),failure={}))
assert not chk()
p=run('experiments'); assert p.returncode==0
print('\n'.join(l for l in p.stdout.splitlines() if 'Runs after' in l or 'collection' in l or 'cohort' in l),flush=True)
assert 'Runs after: E3.' not in p.stdout, 'Prep is an explicit prerequisite of E3'
M2_CASE
```

### reviewer-3-F6 · minor · Three regression assertions do not reach the precondition they advertise

`Tests/Engine.lean:92–94,130–131,331–339`. `.agent/law/late.md` Verification integrity and `kernel.md` Regression witnesses require observed contract behavior, not an unrelated green. Tested the exact fixture used by those rows:

- “a weaker success never lowers a fact (R2-P2b)” applies E5 to `s`, which has no E5; even in `ss` it targets O4, not O1. IMPLEMENT GAP-F4 added a real two-source witness at :152–179. Keep that witness; the original assertion still passes on an empty change.
- “duplicate what-if is rejected” uses `O2=checked,O2=assumed`. The second value is intrinsically invalid, so the rejection precedes the duplicate check (`Fvtrace/Engine.lean:435–440`). `tests/e2e/gui.spec.js:214–218` independently tests two permitted statuses. This is not a claim that duplicates actually pass.
- “R3-K2” changes O2 to empirical but leaves E1 setting it checked: an illegal outcome. It tests closability, work and actions, not the required “its plan coverage lists it as uncovered” (`kernel.md:219`); with this fixture the opposite is true. The other O2-uncovered check (:206–211) keeps O2’s runtime-checker route. Control: on examples/synthetic with O2 empirical and E1 removed, check passed and eval --details claim:C2 gave uncovered [R1,R2,O2,EN2]. O2 had ceiling tested, no action, no work row. The product passes this case.

```text
weaker success pairs: []
empirical WF violations: ["outcome \"O2\": checked exceeds route empirical"]
empirical uncovered: ["O3", "EN2"]
O2 cannot be assumed: facts of its kind must be verified
O2 appears twice in the what-if
<stdin>:3:0: error: fixture does not exercise advertised cases
```

Fix: use a weaker outcome actually touching the verified fact, two valid duplicate entries with the exact rejection reason, and a WF empirical fixture without the illegal success. Assert membership in uncovered. Keep the independently credited cases.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-3 "$(cat <<'M2_RED'
lake env lean --stdin <<'LEAN'
import Tests.Engine
open Tests Fvtrace
#eval show IO Unit from do
  let t ← fixture
  let s : Scenario := { trace := t, current := fun _ => true }
  let weaken := s.withOverrides [("O1", .proved)]
  let emp := mapFact t "O2" fun f => { f with route := .empirical }
  let se : Scenario := { s with trace := emp }
  let cov := se.coverage (Tests.Engine.claimNamed emp "C2")
  IO.println s!"weaker success pairs: {repr (weaken.successPairs ["E5"])}"
  IO.println s!"empirical WF violations: {repr ((Check.violations emp).map (·.message))}"
  IO.println s!"empirical uncovered: {repr cov.uncovered}"
  for spec in ["O2=checked,O2=assumed", "O2=checked,O2=checked"] do
    match Overrides.parse t spec with
    | .error m => IO.println m
    | .ok _ => IO.println "accepted"
  unless (weaken.successPairs ["E5"]).any (·.1 == "O1") && cov.uncovered.contains "O2" do
    throw <| IO.userError "fixture does not exercise advertised cases"
LEAN
M2_RED
)"
```

### reviewer-3-F7 · minor · The property-test ledger credits a parser test that bypasses parsing

`.agent/contracts/units.md:293`: ``Tests/Differential `arbitraryOverrides` (seeded) on both bodies`` is the evidence for “Overrides.parse first refusal + normalized output”. `Tests/Differential.lean:356–361` returns ready-made lists, not strings. Lines 516–518 test `Answers.withOverrides`; :564, :591 and :605 put those lists directly into scenarios. The tests of the two bodies exercise neither `Overrides.parseWith` nor first-refusal order. `Tests/Snapshot.lean:85–93` consults the same parser for its expected problem, and the page/native differential compares the same implementation on two platforms. Direct tests in `Tests/Engine.lean:124–142,340–366` are examples. No generated independent parser oracle found in `Tests/` or `tests/`. P-shell is explicitly tested, not proved; see `.claude/rules/testing.md` and `.agent/law/late.md` Engineering, Tests.

Witness: `rg -Fn 'private def arbitraryOverrides' Tests/Differential.lean` → :356, `rg -Fn 'overrides := o' Tests/Differential.lean` → :564, :591. `rg -n 'arbitraryOverrides|Overrides[.]parse|parseWith' Tests/Differential.lean` → five hits, all generator definition/call sites :356,516,530,586,605. The historical P-shell mutation ruling about sorting distinct keys is unaffected.

Fix: generate strings with multiple possible first errors plus valid permutations; use a simple left-to-right oracle, and cite the test that runs it in the audit.

### reviewer-3-F8 · minor · L-lean4 — the source ban is wider than the implemented audit

`.claude/rules/lean.md:18` says “native_decide” is “banned in proofs”; Review L + `.agent/law/late.md` Engineering require a firing check for decidable rules. No M2 source currently uses it. The problem is coverage: `TrustMain.lean:132–144` calls `collectAxioms p` only for proofs of Spec claims. The normal 27 claims are checked and a planted Spec proof **does** fail; a plain theorem elsewhere need not feed such a proof. `tools/lean-style.sh` does not check this. Prior MAINTAIN L-lean2 passed; the new control distinguishes a loaded proof helper outside every claim’s dependency tree. This is not evidence of a bad shipped verdict.

The probe compiles a temporary copy of the import root with one extra theorem; the existing modules remain untouched. The source appears in the style selection and the audit executable’s statement dump confirms the loaded helper. Expected: at least one check rejects the nonstandard axiom. Actual (rc 1 from the assertion, both checks returned 0):

```text
'Fvtrace.Proofs.helperOutsideSpec' depends on axioms: [helperOutsideSpec._native.native_decide.ax_1_1]
.audit-m2.nRNG8E/Fvtrace.lean
fvtrace-statement 1 4.37.0 Fvtrace.Proofs.helperOutsideSpec
trust: 27 claims, 0 findings
FAIL: both checks accepted native_decide in a proof helper
```

Fix: enforce the source ban for all project proofs (and add a planted helper regression), or explicitly narrow the law if it is intended only for declared claims.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-3 "$(cat <<'M2_RED'
set -eu
p=$(mktemp -d "$PWD/.audit-m2.XXXXXX"); trap 'rm -rf "$p"' EXIT
export LEAN_PATH=$(lake env printenv LEAN_PATH)
cp Fvtrace.lean "$p/Fvtrace.lean"
cat >> "$p/Fvtrace.lean" <<'END'
namespace Fvtrace.Proofs
theorem helperOutsideSpec : 2 + 2 = 4 := by native_decide
#print axioms helperOutsideSpec
end Fvtrace.Proofs
END
lean -R "$p" -o "$p/Fvtrace.olean" "$p/Fvtrace.lean"
ln -s "$PWD/.lake/build/lib/lean/Fvtrace" "$p/Fvtrace"
set -o pipefail
export LEAN_PATH="$p:$LEAN_PATH"
git ls-files -co --exclude-standard -- '*.lean' | grep -Fx "$(realpath --relative-to=. "$p/Fvtrace.lean")"
if .lake/build/bin/fvtrace-trust --statement Fvtrace.Proofs.helperOutsideSpec >"$p/stmt"; then
  head -1 "$p/stmt"
  if .lake/build/bin/fvtrace-trust | tail -1 && bash tools/lean-style.sh; then
    echo 'FAIL: both checks accepted native_decide in a proof helper'; exit 1
  fi
fi
M2_RED
)"
```

## Register

- `Fvtrace/Proofs/Plan.lean:410` (anchor “Applying more successes never lowers a fact.”): qualify as eff1 strength. A different fact can still be derived violated after an exclusion, as the lowerT case in Tests/Engine demonstrates. No change to the proposition.

## Obstacles

- Reviewer scope: no full gate, full probe suite, reference timing, mutation campaign, CI/release or unused-lemma sweep (MAIN owns B1–B12). I inspect the proof arguments, not a fresh independent-kernel replay.
- One auxiliary search had an unescaped regex group (rg rc 2); reran with fixed character classes and got both `hneeds` blocks and both fact-id proofs. A clipped diff excerpt is covered by whole-file reads; no finding relies on that clipping.
- The first build-host run queued through a 120 s terminal timeout, then completed in 7:59; its rc 1 was expected for the two planted claims. A miniature isolated project omitted production modules, so its 16 findings include unrelated capability-list entries; only the two named failures count here. The subsequent helper-only control uses all 27 original claims.
- Probe setup corrected: an early CLI wrapper treated rc 1 JSON as stderr (IndexError), the first creator case inherited a self-prerequisite (WF-outcome), and an initial temporary Lean import lacked Assets.olean. Corrected runs succeeded or reached their intended assertion above. The first validator input had NUL quote placeholders: one Write rejected the binary and one rejected a stale read. Replaced those characters and read back the UTF-8 file.
- One line-number search was rejected before running (a JS escape introduced a control character). Used retained Read contents and fixed-string searches instead. Early archive previews were capped to 800 columns or sliced; repeated focused searches without a line cap on `.agent/archive/review-*.md` and `.agent/archive/maintain-*.md`, not their nested reports. No files missing in M2.
- Checks: all 17 M2 sources read whole. `FVTRACE_TEST_AREAS=check,engine,details,plan-scale .lake/build/bin/fvtrace-tests` → 315/315, rc 0. Synthetic CLI sample: 28 rc checks plus a pin, with assertions for the F rows; the separate empirical control passed. No GUI launch here: F4/F5 were reproduced in the binary, their GUI counterparts checked in source only. `rg` over the 17 files: control `termination_by i` exactly once (Model:322, rc 0); `native_decide|partial def` none (rc 1). Named plants: `uses axiom Fvtrace.Proofs.m2native._native.native_decide.ax_1_1`, `reaches opaque Fvtrace.m2loop`. Literal decide probes: length and nonempty succeeded; splitOn “failed to reduce” as documented. `bash -n` accepted the replay blocks; their seven extracted driver payloads equal the seven executed bodies.
- Mutation scope: units.md U4/U5 + sweep 7 list historical campaigns; 1fa9643 records red tests and a graph oracle for reuseCycles, not a complete current campaign for it. I could not confirm mutation credit for every unproved change from units.md, the archive and the change log. B11 remains MAIN’s. I do not infer scientific truth from a recorded status. No additional design choice required.

reviewer-3-DONE-1
