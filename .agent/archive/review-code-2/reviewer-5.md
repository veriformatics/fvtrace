# reviewer-5 — M3 at 3a01d43

Targets: `Fvtrace/Answers.lean`, `Fvtrace/Lookups.lean`, `Fvtrace/Index.lean`, `Fvtrace/PTree.lean`, `Fvtrace/Answers/Delta.lean`, `Fvtrace/Answers/Fast.lean`, `Fvtrace/Answers/Forest.lean`, `Fvtrace/Spec/Fast.lean`, `Fvtrace/Proofs/Answers.lean`, `Fvtrace/Proofs/Walk.lean`, `Fvtrace/Proofs/Forest.lean`, `Fvtrace/Proofs/Agree.lean`, `Fvtrace/Proofs/PTree.lean`, `Fvtrace/Proofs/Index.lean`, `Fvtrace/Proofs/Lookups.lean`, `Fvtrace/Proofs/Positions.lean`, `Fvtrace/Proofs/Singleton.lean`, `Tests/Differential.lean`, `Tests/Scale.lean`. All rows span these files; L + F keyed to the frozen ledger. References relative to `<reviewer-5-tree>`.

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-5-F1 | All-domain record equalities, first matches, ordering, duplicate overrides, off-trace claims, overlay bounds, singleton and fallback plans trace correctly. Conditional sentence recursion breaks compiled page details. |
| K | reviewer-5-F2, reviewer-5-F3, reviewer-5-F4, reviewer-5-F5 | Repeated active-list and subject traversals, duplicate id indexes, need/relevance scans and proof blocks. No independent unused-lemma search (MAIN). |
| S | reviewer-5-F2, reviewer-5-F3, reviewer-5-F6, reviewer-5-F7 | P-claims matches proof statements; forest and grouping cost, scale labels and page-test attribution overstate evidence. |
| V | reviewer-5-F6 | Native 612 checks passed; all generated families, 1,693,628 comparisons. Three scale assertions do not pin their labels. Proved semantics exempt from mutation by lean.md. |
| L-fast1 | reviewer-5-F8 | Shipped + generated code uses the proved constants, proof audit/strict self-trace pass, mismatch rejected. Missing paths on new mirror and singleton proof. |
| L-fast2 | reviewer-5-F4 | Need lists rebuilt within a scenario. Closure path, memoAt, lazy incompatible lookup, mustVerifyAll, BindingIndex and template-before-inlining present; scaled tests pass. |
| L-fast3 | pass | Proofs/{Answers,Agree}.lean: six pair lambdas; named helpers, exact/rfl or RHS only. `rw [contingent_eq]` matches its projection LHS. No pattern needed across rewrite targets. Gate = Lean elaboration. |
| F: Engine speed | reviewer-5-F2, reviewer-5-F3, reviewer-5-F4 | Shipped constants and equivalence verified. Base eval (whatif: its ω) + action on each graded shape sampled, native suites pass. Findings concern cost formulas and repeated work, not a reference-host bound. |
| F: Capability first | reviewer-5-F1 | Real CLI vs actual exported engine: claim:C0 conditional details trap on a valid trace; small and recorded controls succeed. |
| F: Prerequisite chains | pass | walk/step + Singleton + closureWith; differential + timed native prereqs row, CLI prereqs 500 chain/root/leaf/creator details and action match expected states. No n-cap grade. |
| F: Memory | pass | Persistent overlays and no retained closure table. Sampled eval and served memory below; no reference-host RSS or cap inference. |

## Findings

### reviewer-5-F1 · major · C + F: Capability first

`Fvtrace/Present.lean:24` (`joinParts`) → `Fvtrace/Answers/Fast.lean:76` (`sentence`) → `Fvtrace/Evaluate.lean:222` (claim details). A long conditional sentence ends an exported page's engine instead of returning the details. Under kernel.md Sentences + V-details + E-request + Parity the sentence includes all the premises and the answer equals native. Capability first keeps details available on request. No claim of a P-time violation. The original deep shape keeps some needs open: it does not exercise that branch. The earlier stack fix (units.md:94, `List.zip` on claims) covers a different recursion. Search review-*/maintain-* for `joinParts`, `RangeError`, `call depth` found no ruling accepting this.

`3a01d43` red (Node and the actual exported engine):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-5 "$(cat <<'M3'
set -euo pipefail
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
export FVTRACE_HOME="$d/home"
f=.lake/build/bin/fvtrace
for n in 100 24000; do
  node tools/scale.mjs deep "$n" "$d"
  node --input-type=module - "$d/trace.json" <<'JS'
import fs from 'node:fs'; const p=process.argv[2], t=JSON.parse(fs.readFileSync(p));
for(const f of t.facts) if(f.id!='E') f.status='assumed';
fs.writeFileSync(p,JSON.stringify(t));
JS
  a=(--project "$d/project" --trace "$d/trace.json")
  "$f" eval "${a[@]}" --whatif E=proved --details claim:C0 > "$d/cli"
  "$f" export "${a[@]}" --html "$d/$n.html"
  node --input-type=module - "$d/$n.html" "$d/cli" <<'JS'
import fs from 'node:fs'; import assert from 'node:assert/strict';
import {startEngine} from './web/engine.js';
import {snapshotOfPage,engineOfPage} from './tests/engine/cases.mjs';
const html=fs.readFileSync(process.argv[2],'utf8'),cli=fs.readFileSync(process.argv[3],'utf8');
const e=await startEngine(engineOfPage(html));assert.equal(e.load(snapshotOfPage(html)),null);
assert.match(JSON.parse(cli).sentence,/^Assuming /);console.log('CLI bytes',Buffer.byteLength(cli));
for(const whatif of ['', 'E=proved']){
 const answer=e.request(JSON.stringify({whatif,details:'claim:C0'}));
 console.log(whatif||'recorded', Buffer.byteLength(answer)); if(whatif) assert.equal(answer,cli);
}
JS
done
M3
)"
```

rc 1, relevant output (export path + loader frames elided):

```text
CLI bytes 5371
recorded 3040
E=proved 5371
CLI bytes 1359171
recorded 746240
EngineError: RangeError: Maximum call stack size exceeded
Node.js v26.15.0
```

Reason: `q :: "; " :: joinParts qs` is not tail recursive. Generated `.lake/build/ir/Fvtrace/Present.c:200` calls `lp_fvtrace_Fvtrace_Scenario_joinParts(v_tail_15_)` before constructing the result; :326 calls it for conditional sentences. With only the JS loader's catch changed in memory to rethrow, the 24,000-case stack repeats `wasm-function[4356]:0x164c2b` (numeric frame; symbol not verified directly).

Fix direction: stack-bounded conditional-sentence assembly, preserve the exact G6 pieces by equality; pin a conditional deep details request in the page differential.

### reviewer-5-F2 · minor · S + K

`Fvtrace/Answers/Delta.lean:181` vs `.agent/contracts/kernel.md:140,143` P-delta, P-forest. Text anchors: `per-subject validity + active counts`, `Cost ∝ initialization + Σ over nodes` vs `activeCount := fun sub => (conflicts sub).length`. The base array (:171) holds lists, not counts. The forest cost formula omits a potentially quadratic scan. With n independent roots, one changed need and one affected claim per root, no exclusions touching those needs, n unrelated conflicts on their common subject and no validity flips, each root calls `Node.recount` (`Forest.lean:248,227`) and reads the base count through the empty overlay (:153–157). That is n traversals of n list cells, even ignoring `δ.valid` (:228 → Delta:337). This contradicts the stated cost, not the graded P-time numbers or answers. Also :140's ``per-fact tables (`eff1`, `eff`)`` overstates what is stored: Delta:160–167 defines `eff1` by lookup, only `effArr` holds per-fact values. No earlier ruling on activeCount found; F54's touched-subject fix covered `Shifts`, not this base.

Corroborating measurement, not a wall-time grade: same number of subjects, exclusions, overrides + affected claims. Put 1 vs n active exclusions on S and the remainder on T; S is always conflicted. n = 1k, 2k, 4k, 8k → extra instructions 45,453,312; 181,676,515; 727,685,453; 2,911,954,647 (×4.00, 4.01, 4.00). Generated count closure calls `l_List_lengthTR___redArg`. Reproducer (rc 0; the defect is the cost claim vs implementation):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-5 "$(cat <<'M3'
set -euo pipefail
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
export FVTRACE_HOME="$d/home"
f=.lake/build/bin/fvtrace
python3 -I - "$d" <<'PY'
import sys,subprocess as p,json,pathlib
D=pathlib.Path(sys.argv[1]); f=D/'trace.json'
for n in (1000,2000,4000,8000):
 p.run(['node','tools/scale.mjs','experiments',str(n),D],check=True)
 t=json.loads(f.read_text()); t['subjects'].append(dict(id='T',title='Other',kind='existing'))
 for s in 'ST': t['facts'].append(dict(t['facts'][0],subject=s,id='H'+s))
 ins=[]
 for k in (1,n):
  fs=t['facts'].copy(); xs=[]; w=[]
  for i in range(n):
   b='B'+str(i); s='S' if i<k else 'T'; w.append(b+'=assumed')
   fs.append(dict(fs[0],subject=s,id=b,status='open'))
   xs.append(dict(id='X'+str(i),subject=s,text='Exclusive.',between=['H'+s,b],route='human-ruling',status='assumed'))
  f.write_text(json.dumps(dict(t,facts=fs,exclusions=xs)))
  r=p.run(['perf','stat','-x,','-e','instructions:u','.lake/build/bin/fvtrace','eval','--project',D/'project','--trace',f,'--whatif',','.join(w)],check=True,capture_output=True)
  e=json.loads(r.stdout); assert e['counts']['cannot']==n and len(e['subjects'][0]['conflicts'])==k
  ins.append(int(r.stderr.split(b',')[0]))
 print(n,*ins,ins[1]-ins[0])
PY
l=.lake/build/ir/Fvtrace/Answers/Delta.c; grep -A10 -F 'lp_fvtrace_Fvtrace_Answers_Core_build___lam__6(lean_object* v' "$l" | sed -n '1,11p'

M3
)"
```

Fix direction: cache counts beside conflict lists, prove by count/list agreement; distinguish indexed lookups from stored values in P-delta.

### reviewer-5-F3 · minor · S + K, shared CLI seam

`Fvtrace/Cli.lean:696,726,734` vs `.agent/contracts/kernel.md:141` P-shell, anchors `CLI question + subject grouping` and `linear in their output`. `let subjects := t.subjects.toArray` is inside `prospectiveGroups`, called once per question (`prospectiveGroups sc.trace`), even for empty groups. Therefore Q questions and S subjects cause Q × S subject copies irrespective of the number of claims or output. Generated `.lake/build/ir/Fvtrace/Cli.c:17624` calls `lean_array_mk(v_subjects_4888_)` there; :18567 calls the helper in the loop. Earlier review-implement-engine R1.2 covered original grouping results, not this cost. The supplementary questions shape is ungraded: no P-time claim.

Instruction corroboration, same printed claims (`cmp` rc 0 within each pair), n extra questions and 1 vs n unused subjects. n=1000,2000,4000,8000; output bytes 21,142/43,142/87,142/175,142. Instructions for n subjects 155,761,236 / 453,273,465 / 1,483,777,242 / 5,278,547,365 vs 43,041,614 / 82,799,067 / 163,652,218 / 326,100,050 for one. Reproducer (rc 0, text claim vs code):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-5 "$(cat <<'M3'
set -euo pipefail
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT
export FVTRACE_HOME="$d/home"
f=.lake/build/bin/fvtrace
node tools/scale.mjs wide 1 "$d"
cp "$d/trace.json" "$d/base"
for n in 1000 2000 4000 8000; do
  for k in 1 "$n"; do
    node --input-type=module - "$d" "$n" "$k" <<'JS'
import fs from 'node:fs';const [d,n,k]=process.argv.slice(2),t=JSON.parse(fs.readFileSync(d+'/base'));
for(let i=0;i<n;i++) t.questions.push({id:'Q'+i,title:'Title',text:'Question'});
for(let i=0;i<k;i++) t.subjects.push({id:'S'+i,title:'Title',kind:'existing'});
fs.writeFileSync(d+'/trace.json',JSON.stringify(t));
JS
    perf stat -x, -e instructions:u "$f" claims --trace "$d/trace.json" --project "$d/project" >"$d/out$k" 2>"$d/i"
    echo "$n $k $(wc -c < "$d/out$k") $(cut -d, -f1 "$d/i")"
  done
  cmp "$d/out1" "$d/out$n"
done
sed -n '17616,17632p' .lake/build/ir/Fvtrace/Cli.c

M3
)"
```

Fix direction: build the subjects array once beside `subjectIx` and pass it to the helper. State the preprocessing and sort costs separately from the printed-list traversal.

### reviewer-5-F4 · minor · K + L-fast2

`Fvtrace/Answers/Delta.lean:85–95,104–105`, `Fvtrace/Lookups.lean:123–133,147–158`, `Fvtrace/Answers/Forest.lean:267–292,349–351`. late.md Review (derivable state, hot paths), P-index (once per consumer batch), fast.md:43 (`appends on every call → once per claim`). The same scenario has two owners for the same arrays + id indexes: `Ctx.build` eagerly stores them and constructs `L := Lookups.fast t`, which creates a second, lazy set. Compare `Index.ofKeys compare (t.facts.map (·.id))` at Delta:94 and Lookups:129, likewise subjects, experiments, claims. The second set is not merely potential: on the recorded wide shape `effArr` → `effAt` → `eff1` → `cx.L.fact?` forces the lazy fact index and array independently of the eager ones; the envelope then reads `core.eff` via `cx.factIx`. Likewise `Ctx`'s experiment positions + `cx.L.experiment?` in closure building. Not every lazy field is always forced.

The same per-claim work is split too. Delta:85,87 build two projections over freshly appended `c.needsAll` (Model:155); :377 and Fast:17 append again in the memo and view. The forest batch computes `relevantPositions cx core m.needs c.subject` independently in both attachments and presummaries (:274,289; :349,351 invoke both for dense traces). Each includes the success-index scan + sort, not just a field read. Earlier F47 fixed immutable binding reuse and F54 fixed repeated memo inputs; these different producers remain.

Fix direction: share the positional arrays/indexes with the lookup builder, form the indexed claim needs once and fuse the two relevance classifications (retain only singleton positions + summary tags, not full cross-products). Keep reference and fast instances independent.

### reviewer-5-F5 · minor · K

`Fvtrace/Proofs/Answers.lean:367–383,582–604` (`derive_eq` / `derive_gen`), :873–901 vs `Fvtrace/Proofs/Walk.lean:689–712` (`delta_final` / `delta_counts`), Answers:1072–1091 vs Walk:715–733 (`valid_unchanged` / `activeCount_off`). late.md Review: merge near-duplicate blocks. Each repeats the general case's proof for its specialization: same filtered-position argument (`rw [exclAt_group, ← List.filterMap_filterMap]`), occurrence patch, and zero-shift argument respectively. The unchanged active count implies unchanged validity by the zero test. Also Answers:1397–1406 repeats :1407–1417 verbatim through the proof of `have hx : x ∉ (s.raised ids).map (·.1)`; Walk:76–78 specializes Answers:1751–1753 again. F54's earlier helper deletions do not remove these copies.

Fix direction: place the general obligations in Answers before both users; specialize them instead of reproving the same steps.

### reviewer-5-F6 · minor · S + V

`Tests/Scale.lean:123–126,194–196,214–215` vs their own assertions (late.md Verification integrity, P-shared order + multiplicity). The named checks are stronger than the predicates they run:

- `listed in the order of their second declaration` compares `map (·.message.length)` to the length of the expected string. Reversing every id preserves that value. The second declarations are also already in first-declaration order (:120–122), so even comparing the full message here would not distinguish the two orders.
- `order: lights, clears, cheaper effort, then id` checks only the first id and last effort. All light one claim and clear zero in this shape; swapping any middle pair leaves the check green.
- `the odd E_i unlock their claim` checks only `(work.filter (items · "unlocks" != [])).length`. Moving the nonempty lists to even rows or changing all claim ids passes.

The agreement proofs and Differential's smaller examples are separate checks, not evidence for these exact scale assertions. Earlier review-maintain-code-review V-lean-kernel credited differential and check rows in a different audit; the counterexamples above concern these named assertions, not a wrong engine result. Fix direction: permute second declarations and compare the full message; compare the ordered id vector by expected effort + id and the actual per-fact unlock lists. Scope each label to the dimensions the fixture varies.

### reviewer-5-F7 · minor · S

`.agent/contracts/kernel.md:147` P-evidence credits `Tests/Scale = red witnesses where v1 fails` with `the page engine's call depth`. But `Tests/Scale.lean:110,161–296` checks native traces; `Tests.lean` runs it in native areas only. There is no page engine in those checks. The actual witness = `tests/engine/cases.mjs:434`, `12,000 claims (past the wasm call depth)`, via `tests/engine/engine.test.mjs` + Chromium, as units.md:94 says. Earlier review-implement-whatifs R4-F1 restored outcomes, prereqs and whatif checks, not a page test in Scale. Fix direction: attribute each witness to its actual runner.

### reviewer-5-F8 · minor · L-fast1

`.claude/rules/fast.md:2–31,42–44`, CLAUDE.md Authoring (paths on the area a rule binds). The fast-path rule names `Lookups.mustVerifyAll`, but an edit of the reference it mirrors alone does not load the rule: the one-pass reuse change introduced `Fvtrace/Model.lean:312,348` (`mustVerifyAt` / `Trace.mustVerify`), read directly by Lookups:73, proved against at Proofs/Lookups:263–332. Also `Fvtrace/Proofs/Singleton.lean` supplies the plan optimization proof used at Proofs/Walk:1406; its path, unlike the other P-forest proofs, is absent. No broader glob covers either. Previous review-implement-engine R5-F3 fixed missing mirror paths; the reuse change and singleton optimization postdate that fix.

Check: expected one control line, `rg -nF Fvtrace/Proofs/Walk.lean .claude/rules/fast.md` → :24 only, rc 0. `rg -nF -e Fvtrace/Proofs/Singleton.lean -e Fvtrace/Model.lean .claude/rules/fast.md` → no lines, rc 1. `rg -nF 'mustVerify := t.mustVerify' Fvtrace/Lookups.lean` → :73; `rg -nF Singleton.search_singleton Fvtrace/Proofs/Walk.lean` → :1392,1406. Fix direction: include the two paths so these edits get mirror/proof + evidence guidance.

## Register

- `Fvtrace/Proofs/Lookups.lean:316`: the doc comment `every index answer = the original expression` attaches to `thunk_get_mk` at :317, not `fast_eq_reference` at :319. Move it to the agreement theorem.
- `Tests/Differential.lean:622`: `the optional records its generator leaves out` includes a review and waiver, but :142–143 already supply waivers and sometimes a review. Decorated copies replace these records.
- `.agent/contracts/kernel.md:144`: read `The summary path builds no full plan` as the specialized walk/presummary cases only. Otherwise Fast:64–65 explicitly calls `planOf`, whose eager Delta:597 builds coverage before projection. Compiler C confirms planOf then PlanResult_summary. Clarify scope.
- `Fvtrace/Answers/Forest.lean:50`: prospective chains requiring the immediate predecessor also add their subject creator. `onPath` can follow the whole ancestry for each successive creator check. A useful supplemental shape; the ruling grades the existing prereqs sample, not every graph.
- `Fvtrace/Answers/Delta.lean:107`: `bothNeeded` materializes claim/exclusion position pairs before details. The all-pairs shape of V-env has cubic such positions but quadratic input. P-bytes is about the serialized envelope, and this is outside P-memory's named shapes; consider a space test separately.

## Checks

- Read 19 M3 files (8,610 lines) via Read, counts against wc; full M3 diff a476cf0..3a01d43. Changes: one-pass reuse order + kind/ceiling, Lean-order proof maintenance, generator migration, codec and reuse-scale tests.
- Compared record field names to compareAnswers + compareLookups: 37 Answers, 22 Lookups, all represented in both got and want including lookups nested in Answers. BindingIndex is a separate equality (not a field); envelope comparison shares its implementation.
- Build-host native `FVTRACE_TEST_AREAS=decode,check-scale,eval-scale,differential .lake/build/bin/fvtrace-tests`: rc 0, 612/612; fixed seed 19798168526996293, 212 trace cases (including malformed and two variants per prerequisite size), 511 scenarios, 1,693,628 comparisons. All 21 prerequisite families reported, including 0–21, 24 relevant, 200/257 outcomes, paired creators, lattice, dangling, ties, ancestor failures, outside arguments and conflicts. The seed selects statuses, ordering, clauses + overrides within authored families, not arbitrary graphs. `lake env .lake/build/bin/fvtrace-trust`: 27 claims, 0 findings including the three agreement proofs. `fvtrace check --strict --project . --trace examples/fvtrace/trace.json` rc 0.
- Generated C under `.lake/build/ir/Fvtrace`: call sites ` = lp_fvtrace_Fvtrace_Answers_fast(` in Cli 4 / Session 3 / Snapshot 2 / Server 2 / Evaluate 2. Lookups.fast calls in Check, Lint, Engine, Session, Cli, Receipt and Answers/Delta. Snapshot checks via Check.violations; exports loadExport + answerExport use Engine.load/answer.
- Lean check (`lake env lean` on a temporary file importing Fvtrace): typed `Proofs.Answers.answersAgree`, `Proofs.Lookups.lookupsAgree`, `Proofs.Json.sortMembersAgree` at the exact three Spec types; planted `example (s : Scenario) : ({Answers.fast s with valid := fun _ => false} : Answers) = Answers.reference s := by exact Proofs.Answers.answers_agree s` rejected with `error: Type mismatch`. Deliberate failure as expected; no tracked source edit.
- Vflab function samples (all remote programs via vf.sh reviewer-5, private temporary FVTRACE_HOME and scratch directory removed on exit): generated `tools/scale.mjs` eight P-bound shapes, eval at 250/500 (whatif's own ω), bytes ratios 1.986–2.004. n=500 each shape's action succeeded; reuses I499 ceiling tested, refused assumption rc 2 naming I498. Prereqs R165/R166/R331/Y499 closure sizes 166/1/2/1 and lights = wins lengths 166/1/2/0, success:R165 gave 166 conditional claims; outcomes success:R0 gave 500. Served prereqs and outcomes both sizes on 127.0.0.1, ephemeral port, one POST each matched CLI bytes via cmp; terminated and checked connection refusal. VmHWM KiB 31,320→33,348 and 31,252→31,152. Independent CLI `/usr/bin/time -f %M` n=1000/2000 KiB: prereqs 38,864→59,444, outcomes 36,832→42,980, whatif 30,884→39,600, F5 worst at 2k 49,348. Single samples, not P-bound timings.
- L-fast3: Lean 4.37 `lake env lean` probe, simple list-map pattern rewrite and `unfold Answers.fast; dsimp only; rw [withOverrides_eq]` both succeeded. Hence the rule is a trap to avoid, not a universal impossibility. For `Pair := Nat × Nat`, `byPat : Pair → Nat := fun (k, st) => k + st`, `byPat_lemma (p : Pair) : (match p with | (k, st) => k + st) = p.2 + p.1`, goal `byPat x = x.2 + x.1`, `dsimp only [byPat]; rw [byPat_lemma x]` failed rc 1, `Tactic ‘rewrite’ failed: Did not find an occurrence of the pattern`; projection definition + projection-head lemma succeeded. Lean elaboration, rather than a ban on pair patterns, decides whether the needed rewrite matches.
- Archive searches: M3 subjects in .agent/archive/review-*.md + maintain-*.md, no contrary accepted ruling found. The earlier cases cited above concern distinct witnesses or fixed instances.
- Scope decisions: response-cost contradictions F2/F3 use exact text anchors plus counted operations and instructions (no wall-time assertion). Interpreted L-fast3 as rewrite-site guidance; P-plan-local and non-graded shapes as noted in Register. Reported F1 + F3 at cross-module consumers per brief. No fixes attempted.

## Obstacles

- By assignment: MAIN owns the full gate, probes, mutation campaigns, unused-lemma reachability, reference-host `tools/scale.sh --assert`, CI + release. No independent reference-host timing or RSS grade.
- Lean LSP `documentSymbol` on `Fvtrace/Answers.lean` returned no symbols; used whole source, `rg` + direct call tracing.
- First `rg` caller query rejected before execution (JS string contained a backspace). Reissued with a raw regex; inspected CLI, Session, Server, Snapshot and Evaluate.
- Remote first call crossed the shell 120 s foreground threshold during shared workspace setup. Continued as b5eq3mv7f, completed rc 1 (F1, not a timing failure); read the regular task log. One duplicate-index regex query had an unmatched group; corrected via a quoted literal.
- First generated-C query looked for an obsolete symbol prefix and used an unmatched `grep -E` parenthesis (rc 2 before any suite ran). Corrected prefix to `lp_fvtrace_Fvtrace_`, used `grep -F` and ran checks. The first instruction comparison moved *all* conflicts (verdict changes); replaced with the matched 1 vs n comparison in F2.
- Smoke harness: Python warned about a non-raw backslash-d regex; all four port extractions + requests succeeded. Initial wait4 RSS sampled after Python fork can reflect the parent; superseded by separate GNU time samples. One further `rg` command contained a JS backspace; used a simple expression instead.
- Pair-matcher first negative control unexpectedly accepted (including the real withOverrides_eq); a second probe using direct lambda applications failed both the control and pattern cases after beta simplification. Switched to the matched-head control recorded above.
- No independent replay of every kernel, statement replay, all-project suites, old-binary compare, CI or browser run. Used the actual exported page engine via Node, not the GUI. Numeric frame in F1 not independently mapped to a symbol. No claim about historical wall times, other machines, or untested graph families. Read outputs cut by terminal limits were revisited in slices for the target + contract; archive checks were topic searches, not an archive-wide review.

reviewer-5-DONE-1
