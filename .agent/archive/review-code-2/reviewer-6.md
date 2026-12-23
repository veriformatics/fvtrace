# reviewer-6 — M3 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-6-F4 | 19 M3 files; agreement covers all records, including unsupported inputs. Native, session + snapshot wiring use the indexed definitions. Compiled conditional sentence generation fails beyond the agreement boundary. |
| K | reviewer-6-F5, reviewer-6-F6, reviewer-6-F7, reviewer-6-F10 | Hot loops: active conflicts, per-question subjects, repeated gaps; repeated proof bodies confirmed by whole-file comparison + Lean specialization. Unused-lemma inventory reserved to MAIN. |
| S | reviewer-6-F1, reviewer-6-F2, reviewer-6-F3, reviewer-6-F5, reviewer-6-F6, reviewer-6-F9, reviewer-6-F10 | Compared test claims, P-shell, P-delta/forest and plan-summary statements with active definitions, emitted C and runner coverage. |
| V | reviewer-6-F1, reviewer-6-F2 | Tests/Differential, Tests/Scale + Gen, Harness, Tests.pure/native and gate dispatch; F1 unsupported property attribution; F2 aggregate-only checks. Proved semantics exempt from mutation per lean.md. vf.sh: FVTRACE_TEST_AREAS=differential,check-scale,eval-scale,decode .lake/build/bin/fvtrace-tests → 612/612, 1,693,628 comparisons; node --test tests/engine/engine.test.mjs → 2/2, 1,149 + 731 answers. |
| L-fast1 | pass | CLI/Session/Server + Snapshot, c/page_engine.c + lakefile closure use Answers.fast, Lookups.fast and Json.sortMembers. Gate lean-build + trust + examples. fvtrace-trust --proofs: 27 claims/0 findings, three roots found; #print axioms standard three. Three planted altered equality targets failed Lean elaboration. Self check --strict rc 0, C9 can with P10–P12/E9. |
| L-fast2 | reviewer-6-F10 | BindingIndex, memoAt, single walk and path closures, tuple reuse, mustVerifyAll + template edits verified. F47 fixed for cached details. The gaps text bypasses once-per-claim reuse. |
| L-fast3 | reviewer-6-F8 | Read rewrite sites and replayed dedup_fold on the imported body with distinct printed matchers; successful on Lean 4.37. |
| F: Engine speed | reviewer-6-F5, reviewer-6-F6, reviewer-6-F10 | Real perf stat paired probes for active exclusions, many questions and a one-gap claim. These are cost defects, not B8 limits claimed on ungraded shapes. Eight-shape checks below. |
| F: Capability first | reviewer-6-F4 | Native complete and on-demand outputs available. The page engine cannot return the same legal conditional claim details; genuine HTML export red. |
| F: Prerequisite chains | pass | Walk, attachment, fallback and raiser paths against proofs + differential. Native prereqs 1,500/3,000 chain tips light 500/1,000, star leaves two, creators zero, closures 500/1,000, two, one. CLI --action and --details checked; recorded POST byte-equal to CLI; cap timing left to B8. |
| F: Memory | pass | Single-sample CLI eval + served check below. Structure retains rows, persistent overlays for parents, not every closure; no B8 claim. |

## Findings

### reviewer-6-F1 · minor · S/V — the cited P-shell property never calls the parser

- `.agent/contracts/units.md:293`: `rg -Fn 'on both bodies' .agent/contracts/units.md` → “Tests/Differential `arbitraryOverrides` (seeded) on both bodies” for “`Overrides.parse` first refusal + normalized output, CLI grouping”. That audit row is not supported. P-shell + late.md Engineering Tests require a property for this tested input predicate.
- Control: `rg -Fc arbitraryOverrides Tests/Differential.lean` → 5 (definition + four uses); `rg -n 'parse|Cli\.' Tests/Differential.lean` → rc 1. The generator at :356 returns already-typed overrides, with deliberate duplicates + missing ids. :516–518 sends these to `withOverrides`; :530, :564, :586–591, :605 use them directly as scenarios. The end-to-end comparison at :524–526 starts at `Evaluate.envelopeWith`; that path never parses. The actual parser = `Fvtrace/Engine.lean:424–447`. Tests/Engine has refusal examples; engine differential compares two builds of the same parser, not an independent first-refusal/normalization oracle. Earlier R1.2 in review-implement-engine.md checked behavior separately; it does not show this committed generator reaches it. No wrong parse claimed.
- Fix: add a seeded property over raw entry sequences against a list oracle for ordered refusal + successful normalization; cite that test, and separate CLI grouping's actual coverage.

### reviewer-6-F2 · minor · S/V — named scale checks discard the values they claim to pin

- `Tests/Scale.lean:123–126` (P-shared diagnostic order; late.md Verification integrity). `rg -Fn 'declared twice → listed' Tests/Scale.lean` → “10,000 ids declared twice → listed in the order of their second declaration”; `rg -Fn '·.message.length' Tests/Scale.lean` → :124. Even the reversed list has the exact same length. First and second declarations are also in the same order here, so comparing the string alone cannot distinguish first-order from second-order reporting on this input.
- Same mismatch (`rg -Fn` anchors, same file): :130 “entailment manifests name their claim” checks only a `{"claim"` prefix at :132, not its target; :192 “every even one breaks one claim” counts any n/2 rows at :193; :194 “order: lights, clears, cheaper effort, then id” checks the first id + last effort alone, all lights equal + no clears; :214 “the odd E_i unlock their claim” counts any n/2 nonempty lists at :215. Permuting these associations can preserve every measured aggregate. The agreement proofs + smaller differential comparisons are separate evidence; no wrong engine output claimed.
- Fix: compare the actual ordered ids with deliberately different first/second declaration orders, indexed claim ids in manifests, and keyed expectations per row (or name weaker checks accurately where intentional).

### reviewer-6-F3 · minor · S — wrong suite credited for the WebAssembly regression

- `.agent/contracts/kernel.md:147` P-evidence: `rg -Fn 'red witnesses where v1 fails' .agent/contracts/kernel.md` → “Tests/Scale = red witnesses where v1 fails (outcomes, prereqs, the new whatif, the page engine's call depth”. `Tests.lean:68–69` registers Scale's two native areas. `Tests/Scale.lean:110–296` exercises native checker, receipts, and envelope; no page engine. `rg -Fn '12,000 claims (past the wasm call depth)' tests/engine/cases.mjs` → :434 `manyClaims(12000)`, the E-wasm regression. The test exists; the evidence pointer is false.
- Fix: attribute just the call-depth witness to the engine differential, not Tests/Scale.

### reviewer-6-F4 · major · C / F: Capability first — exported details fail on a legal conditional claim

`Fvtrace/Present.lean:21–31` via `Fvtrace/Answers/Fast.lean:76`, `Fvtrace/Evaluate.lean:221–223`. V-details + Parity, E-request, Decisions Capability first: a conditional claim's sentence must be computable on request in the page just as it is natively. This valid 16,000-premise claim answers in the exported engine as recorded. When the same reader supposes E proved, native returns its full 340,913-character sentence; the same exported engine fails instead. The failure ends that engine for the session. `joinParts` recurses under two list constructors, once per premise; the generated `.lake/build/ir/Fvtrace/Present.c` contains `v___x_21_ = lp_fvtrace_Fvtrace_Scenario_joinParts(v_tail_15_);`. Earlier F81 (review-maintain-code-review.md) concerned timing of an open claim, not this state. The 12,000-claim differential has one premise per claim. My two reproductions: direct snapshot against the test hook, then this real export against the CLI (Node, no browser UI).

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-6 "$(cat <<'REVIEW6'
set -eu; t=$(mktemp -d); trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home"; fv=.lake/build/bin/fvtrace; node tools/scale.mjs deep 16000 "$t"
jq -c '(.facts[] | select(.kind=="statistical").status)="assumed"' "$t/trace.json" > "$t/input"
opts=(--trace "$t/input" --project "$t/project")
"$fv" export --html "$t/page" "${opts[@]}" >/dev/null
"$fv" eval --whatif E=proved --details claim:C0 "${opts[@]}" > "$t/native"
node --input-type=module - "$t" <<'JS'
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {startEngine} from './web/engine.js';
import {engineOfPage,snapshotOfPage} from './tests/engine/cases.mjs';
const read = f => readFileSync(process.argv[2]+'/'+f,'utf8');
const html=read('page'), native=read('native'), w=await startEngine(engineOfPage(html));
assert.equal(w.load(snapshotOfPage(html)),null);
const details=whatif=>w.request(JSON.stringify({whatif,details:'claim:C0'}));
console.log('recorded',JSON.parse(details('')).sentence,'conditional characters',JSON.parse(native).sentence.length);
assert.ok(details('E=proved') === native);
JS
REVIEW6
)"
```

3a01d43 rc 1, relevant lines:

```text
recorded Claim 0 holds. conditional characters 340913
EngineError: RangeError: Maximum call stack size exceeded
    at guarded (…/web/engine.js:154:46)
    at Object.request (…/web/engine.js:166:26)
```

Fix direction: make the sentence join stack-safe (tail fold + reverse preserving exact pieces), keep G6, and require successful long conditional details in the engine differential.

### reviewer-6-F5 · minor · K / S / F: Engine speed — the base counts active exclusions again on every query

- `Fvtrace/Answers/Delta.lean:181`, `rg -Fn 'activeCount := fun sub => (conflicts sub).length' Fvtrace/Answers/Delta.lean`. The memo contains the list, not its length. P-delta/P-forest (kernel.md:140,143) count a node's entries, affected claims, exclusions and validity flips, not repeated scans of unrelated active exclusions. Each forest root falls back to the base's active count (:156 of Forest.lean); `Node.recount` (:227–228) asks for it before and through `δ.valid` (Delta.lean:337) after its step. For n experiments with one distinct claim each and n already-active exclusions unrelated to any experiment, this adds n² list visits despite no touched exclusions or validity flips. Not a verdict error or a B8 timing claim.
- Compiled red below (first FAIL is F6). Paired CLI check: `experiments` shape without failures, n extra assumed exclusions between H and each F, toggle H from tested to assumed. At n=4,000/8,000/16,000 the number of active exclusions goes from 0 to n. Extra user instructions (assumed − tested) = 445,797,103 / 2,126,185,055 / 9,217,731,441 while the assumed answers are actually smaller (10,393,493 / 20,813,493 / 41,803,495 bytes). Single samples on the loaded host, supplementary to the actual loop, not a timing threshold.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-6 "$(cat <<'REVIEW6'
set -eu; t=$(mktemp -d); trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home"; fv=.lake/build/bin/fvtrace; for n in 4000 8000 16000; do
  node tools/scale.mjs experiments "$n" "$t"
  jq -c '.facts += [(.facts[0] | .id="H" | .status="open")] | .exclusions = [.claims | keys[] | {id:("X"+tostring),subject:"S",between:["H",("F"+tostring)],text:"Exclusive",status:"assumed",route:"human-ruling"}] | del(.experiments[].failure)' "$t/trace.json" >"$t/x"
  for state in tested assumed; do
    LC_ALL=C perf stat -x , -o "$t/log" -e instructions:u -- "$fv" eval --trace "$t/x" --project "$t/project" --whatif "H=$state" > "$t/out"
    echo "$n $state $(awk -F, '/instructions:u/{print $1}' "$t/log") $(jq -c '[.subjects[0].conflicts|length, .[0]]' "$t/out") $(wc -c <"$t/out")"
  done
done
REVIEW6
)"
```

- Fix: memoize the count with the conflict list in Core.build; retain the off-trace answer. Extend `activeCount_eq` and the loaded-base differential case.

### reviewer-6-F6 · minor · K / S / F: Engine speed — per-question CLI grouping copies all subjects

- `Fvtrace/Cli.lean:696,726,734`. P-shell (kernel.md:141): “CLI question + subject grouping” … “linear in their output”. `rg -Fn 'let subjects := t.subjects.toArray' Fvtrace/Cli.lean` is inside `prospectiveGroups`, called inside `for q in qs do`. The caller builds the subject-position index once, but the helper reconstructs the entire parallel array for every question. The shipped `questions(n)` fixture has n questions, one claim apiece and n+1 subjects: n(n+1) list elements copied to produce n groups. Earlier R1.2 (review-implement-engine.md) checked meanings and order, not this cost.
- At n=4,000/8,000/16,000, `claims` emitted 634,133 / 1,278,133 / 2,620,133 bytes and used 3,593,833,427 / 9,584,302,900 / 28,619,268,688 user instructions. `check` control: 1,506,140,834 / 3,051,772,585 / 6,222,329,478. Single samples, no assertion against P-time (questions is ungraded).

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-6 "$(cat <<'REVIEW6'
set -eu; t=$(mktemp -d); trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home"; fv=.lake/build/bin/fvtrace; for n in 4000 8000 16000; do
  node tools/scale.mjs questions "$n" "$t"
  for cmd in claims check; do
    LC_ALL=C perf stat -o "$t/perf" -x , -e instructions:u -- "$fv" "$cmd" --trace "$t/trace.json" --project "$t/project" >"$t/out"
    printf '%s %s instructions=%s bytes=%s\n' "$n" "$cmd" "$(cut -d, -f1 "$t/perf")" "$(wc -c <"$t/out")"
  done
done
REVIEW6
)"
```

- Fix: pass one subject array beside the already shared position index, outside the loop.

#### F5 + F6 compiled structural red, 3a01d43, Lean 4.37

The two forbidden loops above violate the cost clauses, irrespective of wall-clock noise. This probe inspects the emitted C for those specific operations inside repeated queries; it is not a portable growth grader.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-6 "$(cat <<'REVIEW6'
set -eu; t=$(mktemp -d); trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home"; fv=.lake/build/bin/fvtrace; python3 -I - <<'PY'
from pathlib import Path
root = Path('.lake/build/ir/Fvtrace')
bad = 0
for file, func, op, reason in [
 ('Cli','Cli_prospectiveGroups(', 'lean_array_mk(v_subjects_', 'P-shell: full subject list copied by per-question helper'),
 ('Answers/Delta','Answers_Core_build___lam__', 'l_List_lengthTR', 'P-forest: per-subject query counts conflicts by traversal')]:
    c = (root / (file+'.c')).read_text()
    bodies = [b for b in c.split('LEAN_EXPORT lean_object* lp_fvtrace_Fvtrace_') if b.startswith(func) and b.splitlines()[0].endswith('{')]
    assert bodies, 'missing function: '+func
    for body in bodies:
        if file == 'Answers/Delta' and 'lean_apply_1(v_conflicts_' not in body: continue
        if op in body: print('FAIL',reason); bad = 1; break
raise SystemExit(bad)
PY
REVIEW6
)"
```

rc 1:

```text
FAIL P-shell: full subject list copied by per-question helper
FAIL P-forest: per-subject query counts conflicts by traversal
```

### reviewer-6-F7 · minor · K — duplicate proofs of the same delta facts

- late.md Review Cleanup. `Fvtrace/Proofs/Answers.lean:367–384` (`derive_eq`) repeats :582–604 (`derive_gen`) for the specific choice `e1 = s.eff1`. Unlike mere syntactic resemblance, the stronger theorem alone discharges the weaker one: `lake env lean --stdin` with the following input gave rc 0. The other specialization `derive_after` already uses it (:606–609).

```lean
import Fvtrace.Proofs.Agree
open Fvtrace Fvtrace.Proofs.Answers
example (s : Scenario) (id : String) : Answers.derive (cxOf s) s s.eff1 id = s.derivations id := derive_gen s s.eff1 id
```

- Same specialization duplication: `Fvtrace/Proofs/Walk.lean:76–78` (`countP_map_pair`) is `Fvtrace/Proofs/Answers.lean:1751–1753` (`countP_pairs`) at β=Status. Walk:689–712 (`delta_counts`) generalizes the count-patch proof in Answers:873–898 (`delta_final`); Walk:715–734 (`activeCount_off`) proves the stronger list-length fact needed by Answers:1072–1092 (`valid_unchanged`). The former F54 merged runtime delta helpers; these are the remaining proof bodies, not an unused-lemma claim.
- Fix: place the stronger lemmas before first use in Answers, specialize from the shared proofs and preserve the distinct core vs node predicates.

### reviewer-6-F8 · minor · L-fast3 — projection rule contradicted by a successful cross-module rewrite

- `.claude/rules/fast.md:44`, `rg -Fn 'fails to match it across definitions' .claude/rules/fast.md`. `Fvtrace/Proofs/Positions.lean:42–43` uses `fun (acc, last) p` in `dedup_fold`'s statement. At :55–56 it unfolds `dedupSorted` from `Fvtrace/Answers/Delta.lean:26` (same pair pattern) and uses `rw [dedup_fold]`. Unlike the earlier L-fast3 pass, this is a rewrite against a matcher in a different imported module, not just a local lambda. Both matchers really are distinct, but the rewrite succeeds. The projection advice can help; the rule's absolute claim does not hold on the pinned Lean.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-6 "$(cat <<'REVIEW6'
set -eu; t=$(mktemp -d); trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home"; fv=.lake/build/bin/fvtrace; lake env lean --stdin <<'LEAN' | grep -E 'dedupSorted.|dedup_fold.|^ok:|error:'
import Fvtrace.Proofs.Positions
open Fvtrace Fvtrace.Answers Fvtrace.Proofs.Positions
set_option pp.all true in
#print dedupSorted
set_option pp.all true in
#check @dedup_fold
example (l : List Nat) : dedupSorted l = dedupRef none l := by
  unfold dedupSorted
  rw [dedup_fold]
  simp
#eval IO.println "ok: replayed"
LEAN
REVIEW6
)"
```

rc 0: `Fvtrace.Answers.dedupSorted.match_1.{1}`, `Fvtrace.Proofs.Positions.dedup_fold.match_1.{1}`, `ok: replayed`. The probe is a counterexample to the rule text, not a failed proof. Fix: state projections as advice for an actual rewrite miss, or give the specific condition under which this matters.

### reviewer-6-F9 · minor · S — the plan-summary contract omits a fast path and overstates what all paths avoid

- `.agent/contracts/kernel.md:144` P-plan-local, `rg -Fn 'Every other claim keeps' .agent/contracts/kernel.md`, also “The summary path builds no full plan, coverage cross-product or closure.” `Fvtrace/Answers/Forest.lean:281–292,351–352` prefill inconsistent, zero-relevant and above-limit trace claims without `planOf`, separately from singleton attachments. Conversely a trace claim with two relevant experiments (e.g. the synthetic C2) reaches `Fvtrace/Answers/Fast.lean:64`, `(planOf cx closure s core c).summary`: `Fvtrace/Answers/Delta.lean:597,611,618–632` computes coverage, closure and a plan. The generated Fast.c also calls `lp_fvtrace_Fvtrace_Answers_planOf` in that fallback. `summary_of_walk` proves equality, not that cost statement.
- Fix: name the prefilled, attached and search fallback cases; restrict the no-full-plan statement to the first two.

### reviewer-6-F10 · minor · K / L-fast2 / F: Engine speed — linear “Needed by” output rereads the whole claim per fact

- `Fvtrace/Cli.lean:766–775,790–794` (`rg -Fn 'let others := (A.gaps c)' Fvtrace/Cli.lean` and `match A.final c`). For every gated claim not unlocked, these queries rebuild and scan `c.needsAll` (`Fvtrace/Answers/Fast.lean:47,85` → `Fvtrace/Answers/Delta.lean:205–212,532–533`; append = `Fvtrace/Model.lean:155`). P-shell (kernel.md:141) requires “Needed by” sets linear in their output; fast.md:43 says “once per claim”. The P-time/Engine speed deep exemption concerns many *open* needs and output that grows by design. This example has exactly **one** open need E; n assumed statistical facts on the lean route can each rise, none unlocks the claim. n constant-size “Needed by C0, together with E.” lines trigger n full scans of n+1 needs. No B8 or clock-based failure claimed.
- Red query counter: same fast answers, two fields wrapped for counting only. With one claim the current code reruns the complete gaps and final queries 20 times rather than reusing each result. A future fix can cache in the caller or the answers; the counter specifically detects requests at this boundary.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-6 "$(cat <<'REVIEW6'
set -eu; t=$(mktemp -d); trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home"; fv=.lake/build/bin/fvtrace; lake env lean --stdin > "$t/answer" 2> "$t/calls" <<'LEAN' || { cat "$t/answer"; cat "$t/calls"; exit 2; }
import Tests.Scale
import Fvtrace.Cli
open Fvtrace
def checkRows (n : Nat) : Nat := Id.run do
  let t := Tests.Scale.deep n
  let t := { t with facts := t.facts.map fun f => if f.kind == .statistical then
    { f with status := .assumed, route := .lean } else f }
  let A := Answers.fast { trace := t, current := fun _ => true }
  let B := { A with
    gaps := fun c => dbgTrace ("scan-gaps:" ++ c.id) (fun _ => A.gaps c)
    final := fun c => dbgTrace ("scan-final:" ++ c.id) (fun _ => A.final c) }
  return ((B.work ()).flatMap (Cli.neededBy B)).length
#eval checkRows 20
LEAN
cat "$t/answer" >> "$t/calls"
tail -3 "$t/calls"
n=$(grep -c '^scan-gaps:C0' "$t/calls" || true); m=$(grep -c '^scan-final:C0' "$t/calls" || true)
echo "one claim, one gap: calls to gaps=$n final=$m"
if (( n > 1 || m > 1 )); then echo 'FAIL: recomputes full needs for each output row'; exit 1; fi
REVIEW6
)"
```

rc 1:

```text
20
one claim, one gap: calls to gaps=20 final=20
FAIL: recomputes full needs for each output row
```

- CLI corroboration at n=300 / 600 / 1,200: 300 / 600 / 1,200 such lines; 18,290 / 36,590 / 73,590 bytes; 584,177,551 / 2,389,299,822 / 9,989,488,102 user instructions vs `eval`'s 54,431,650 / 107,349,394 / 216,260,050 (single samples). Every `eval` reported `["E"]` as the gaps of C0.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-6 "$(cat <<'REVIEW6'
set -eu; t=$(mktemp -d); trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home"; fv=.lake/build/bin/fvtrace; for n in 300 600 1200; do
 node tools/scale.mjs deep "$n" "$t"
 jq -c '(.facts[]|select(.kind=="statistical")) |= (.status="assumed" | .route="lean")' "$t/trace.json" > "$t/in"
 for cmd in gaps eval; do
   LC_ALL=C perf stat -o "$t/p" -x , -e instructions:u -- "$fv" "$cmd" --trace "$t/in" --project "$t/project" >"$t/out"
   echo "$n $cmd $(awk -F, '/instructions:u/{print $1}' "$t/p") $(wc -c < "$t/out") bytes"
   if [ "$cmd" = gaps ]; then grep -Fc 'Needed by C0, together with E.' "$t/out"; else jq -c '[.claims[0].gaps,(.work|length)]' "$t/out"; fi
 done
done
REVIEW6
)"
```

- Fix: share each trace claim's final + ordered gaps across work rows, without running a plan search just to populate that cache.

## Register

- `Fvtrace/Answers/Forest.lean:46–51`: for a prospective chain with creator E0 and each Eᵢ requiring Eᵢ₋₁, `onPath` verifies the implicit E0 by following i−1 links per node. Consider an ancestor index or shortcut if this becomes graded. The graded `prereqs` separates single creators from chains; this is an unmeasured source-level cost, not a P-bound failure.
- `Fvtrace/Answers/Delta.lean:85–107`: Ctx builds its own fact/subject/experiment positions alongside the lookups’ lazy position indexes (`Fvtrace/Lookups.lean:132–151`). Sharing the backing data may reduce memory; no cap violation established.
- `Fvtrace/Answers/Forest.lean:274,289`: attachments and presummaries both compute relevant positions for consistent claims, followed by `planOf` on fallback. Consider one classification pass; possible overhead, not a measured failure.
- `Tests/Differential.lean:622–624`: “the optional records its generator leaves out” really adds or replaces records; :135–143 already assign waivers + sometimes a review. The 60 codec cases still run.
- `Fvtrace/Proofs/Lookups.lean:316–319`: the “every index answer” docstring attaches to `thunk_get_mk` instead of `fast_eq_reference`; move it with that theorem.

## Obstacles
- Scope: frozen 3a01d43; M3 ledger C/K/S/V, L-fast1–3 + F. Full gate, full probe suite, B8 reference-host timings, new mutation campaigns, CI/release + B12 unused lemmas = MAIN per brief. Loaded build host cannot certify reference-host limits.
- vf.sh first command moved into background at 120 s; it completed rc 0 after priming. The first synthetic probe used examples/synthetic instead of examples/synthetic/project (non-current receipts, two open); corrected run gave one conditional, one open + 14 items. Remote rg unavailable (bash: rg: command not found); grep confirmed generated C instead. One local query with a backspace in the regex was refused before execution; repeated using literal word boundaries.
- One more local regex with an escaped backspace was rejected and re-run literally. The first Lean probe failed on my unqualified derive and unapplied List.length_map; the corrected control elaborated, the three planted false targets failed by type mismatch. First compiled-loop probe had malformed Python escaping; replaced it with the string-based probe shown above. Remote which gdb returned no path; no debugger needed.
- Scope decisions: classified the F4 presentation seam here per the brief. Counted cost mismatches against P-shell/P-forest separately from workload limits. Checked stale evidence and rule text even when the underlying proof/test passes. `Fvtrace.Proofs.Answers` is the namespace in Agree.lean, so comments referring to it are not a wrong proof name. No schema, gate, or frozen-source edits.
- Scope of real-run checks: CLI generated by `node tools/scale.mjs SHAPE N DIR`, one sample each at n=1,500 and 3,000 on vflab. `eval` read `whatif.txt` for whatif. All eight open counts matched. GNU time peak KiB (1,500 → 3,000): wide 32,692 → 59,576; deep 28,600 → 32,768; experiments 45,092 → 65,452; exclusions 42,948 → 63,488; outcomes 40,936 → 61,356; prereqs 47,012 → 83,884; whatif 38,944 → 57,468; reuses 38,916 → 59,476. Discarded the initial Python wait4 CLI readings because repeated identical peaks suggested parent-process carryover. `serve --port 0 --no-browser` recorded POST matched native bytes, VmHWM KiB outcomes 45,640 → 74,412 and prereqs 53,780 → 90,756; four processes stopped and port refusal confirmed each time. These samples cannot certify limits at N_cap on the reference host. Browser UI/Chromium not run; the export comparison used the actual embedded engine in Node.
- A third archive regex hit the same backspace guard and one gate regex had an unclosed group; both corrected with plain text matches. First gaps probe passed a function instead of a string to dbgTrace; corrected form printed both counts. Full target files were read; long combined terminal results were viewed in parts, searches for earlier rulings used subject-specific patterns, with long matching lines previewed and decisive lines inspected directly. The proof controls used imported project modules on Lean stdin, not a rebuild of mutated production files. Independent kernel replays, all-host coverage and old-vs-new comparisons remain outside this run.
- Seven embedded shell commands passed `bash -n`; the F4 output excerpt abbreviates the stack paths. The F4 cause follows the recorded vs conditional control and emitted recursive call; no patched engine was tested. The register’s extra path-work and memory suggestions were not benchmarked.

reviewer-6-DONE-1
