# reviewer-25 — closing diff 3a01d43..HEAD, shipped code + its tests

Delivered as messages; order kept.

### msg Will relay verdict rows directly to you
My reviewer instructions explicitly prohibit writing report/findings .md files. The seeded closing.md is a report, and counting its remaining cells does not change that. I will send the rows and evidence to you directly as I adjudicate them for you to enter, leave the worktree untouched, and report any findings in the requested format.

### msg Closing rows with evidence and findings
H1 | yes | Digest shim arities 0/2/1; lean shard c-abi includes Digest.c with shim (ran green); probe c_abi restores world.
H2 | yes | joinParts → intersperse; engine and e2e cases.mjs manyPremises(24000) requests claim:C0 details.
H3 | yes | fd-scoped streaming decoder, finally flush at init/call; engine loader.test split é; engine-panic + engine-panic-line probes.
H4 | yes | legacy converts only refusal to missing action; e2e export.spec “an older action link says why” checks no-op, off and Stop.
H5 | yes | Both binary URLs → fileURLToPath in cases.mjs; file reads take URLs.
H6 | no | reviewer-25-F1
H7 | yes | E-snap Export.snapshot, E-state C slot, E-build mimalloc/gzip; wasm-repro copies pinned downloads with markers; Snapshot names E-request.
H8 | yes | Build.build toolchain includes Lock.manifest of lean/ and githash.h; compile keys read it, wasm-header probe.
H9 | no | reviewer-25-F2
H10 | yes | fanout workflow-lint.mjs:167 requires inputs.cache guard on composite action, provision-cache-switch.
H11 | no | reviewer-25-F3
H13 | yes | gate.sh:18 unsets FVTRACE_TEST_AREAS; Harness.area rejects zero checks + exec rejects absent names. empty-lean-focus/gate-inherited-focus probes.
H19 | yes | fuzz.sh:58,73 cc + Lean versions and c headers mixed into object stamp; fuzz-objects-header probe.
H22 | no | reviewer-25-F4
H30 | yes | TrustMain.axiomFindings walks all project declarations including opaque bodies; trust stage + trust-native-decide probe.
H94 | yes | spec meta-lint.mjs:171 walks TestM suites from Tests.lean; meta-lint-suite adds unregistered suite; lean.md distinguishes runIn from run.
H96 | yes | spec meta-lint.mjs:196 resolves literal embed to library needs, meta-lint-embed drops skillFiles.
H100 | yes | Tests/Wasm.lean:78 iterates contractExports once each; no parallel missing-answer plant.
H101 | yes | Engine and e2e engine.spec titles interpolate seed, observed 20261022.
H102 | yes | fileUrl byte quoting + shell uses dirname "$0"; ran wasm,wasm-native under TMPDIR containing both space and apostrophe, 90/90.
H103 | yes | lean-test wasm-native fetchTests records curl and Git fetch/checkout argv, asserts connect and stall options.
H133 | yes | examples stage pins copies then compares both; examples-stale-tested and meta-lint-pins probe Tests/Receipt.lean.
H142 | yes | js-test palette captures through semicolon and checks alpha=1, probe palette-alpha appends 00.
H151 | yes | lean-style rejects FvtraceFuzz except in FuzzMain.lean, layout-ships-fuzz plant.
Four planted misses follow. Runs via vf.sh reviewer-3. No target worktree edits.

### msg Four isolated red witnesses for H6/H9/H11/H22
### reviewer-25-F1 · minor · H6: rejecting an advertised action drops it from the oracle
tests/engine/engine.test.mjs:87–89,107. E-wasm: “every one-click action expanded (+ its envelope = the one for its what-if)”; requestsFor includes listed actions but the new filter excludes every problem. Both engines refusing the same listed action therefore passes; expansions > all.length does not demand all actions. Keep advertised requests distinct from planted invalid ones and require success for every advertised id. Red command (vf.sh reviewer-3 after source tools/gate.sh; fresh FVTRACE_HOME): set -o pipefail; sed -i '102s/=> Evaluate.expandWith/=> if a == "success:E1" then Except.error "planted" else Evaluate.expandWith/' Fvtrace/Snapshot.lean; grep -F 'planted' Fvtrace/Snapshot.lean; lake build fvtrace fvtrace-tests 2>&1 | grep -E "error:|Build completed"; if node --test tests/engine/engine.test.mjs; then echo 'FAIL H6: missed refusal of listed success:E1'; exit 1; fi
Observed: “Build completed successfully (286 jobs).” “engine differential (Node): 1921 answers on 23 snapshots equal, 188 actions = their what-ifs, seed 20261022” “pass 1” “FAIL H6: missed refusal of listed success:E1”, rc 1.

### reviewer-25-F2 · minor · H9: the new loader oracle reads an unkeyed engine input
tests/engine/loader.test.mjs:76 + tools/gate.sh:322–326. late.md Gate: “a verdict reused for an input closure byte-identical to a green one”. H9 fixed the old inputs but b011ed0 adds a direct read of FvtraceWasm/Binary.lean. Binary hashes are not a proxy for source text. Source-only change after rebuilding leaves the skip key equal while the engine test fails. Red F2 + F3 command below, first half: “Build completed successfully (302 jobs).” “FAIL H9: key unchanged after lean_build” “loader rejected EXTRA” (assertion actual starts “EXTRA clock_time_get”). Include the source or switch H11 to the compiled list.

### reviewer-25-F3 · minor · H11: sorted words are not an exact set of import pairs
tests/engine/loader.test.mjs:76–80. E-build + H11 specify (module, name) pairs. Matching quoted text ignores how Lean constructs its list and which function belongs to which module. Adding the reverse of every pair allows nonexistent imports while the oracle stays green. F2 + F3 combined command, after source tools/gate.sh + temporary FVTRACE_HOME: set -o pipefail; lean_build | tail -2; t=FvtraceWasm/Binary.lean; k=$(engine_key); sed -i 's/^  (\["proc_exit"/  (\["proc_exit"/;s/"random_get"\].map/"random_get"].map -- "EXTRA"/' "$t"; grep -F EXTRA "$t"; lean_build | tail -2; if test "$k" = "$(engine_key)"; then echo 'FAIL H9: key unchanged after lean_build'; else echo 'key changed'; fi; if node --test --test-name-pattern='link check allows' tests/engine/loader.test.mjs >"$FVTRACE_HOME/out" 2>&1; then echo 'loader accepted EXTRA'; else grep -F 'EXTRA' "$FVTRACE_HOME/out" | head -1; echo 'loader rejected EXTRA'; fi; sed -i 's/ -- "EXTRA"//;s/^  \[("env",/  let ok := [("env",/;s/^  (\["proc_exit"/    (["proc_exit"/;s/^    "environ_sizes_get"/      "environ_sizes_get"/;s/^    ("wasi_snapshot_preview1", ·))/      ("wasi_snapshot_preview1", ·))\n  ok ++ ok.map Prod.swap/' "$t"; grep -A5 '^def allowedImports' "$t"; lake build fvtrace fvtrace-tests | tail -4; if node --test --test-name-pattern='link check allows' tests/engine/loader.test.mjs; then echo 'FAIL H11: wrong import pairs not detected'; fi; exit 1
Second half: “Build completed successfully (286 jobs).” “✔ the link check allows exactly the imports that the loader provides” “FAIL H11: wrong import pairs not detected”, rc 1. Compare evaluated pairs to pairs observed by recorded().

### reviewer-25-F4 · minor · H22: campaign parity stops at the shell list, not the replay
tools/workflow-lint.mjs:287–294. H22: “holds the campaign targets to the replay's”. provision-fuzz detects workflow-only drops but checks no edge to FvtraceFuzz.targets. Dropping digest from the shell and matrix leaves a green fanout and green replay with a target omitted from all campaigns. After lake build fvtrace-fuzz + source tools/gate.sh: sed -i 's/ page digest)/ page)/' tools/fuzz.sh; sed -i 's/, digest]/]/' .github/workflows/fuzz.yml; if fanout && fuzz | grep digest; then echo 'FAIL H22: no digest campaign'; exit 1; fi
Observed “targets=(json decode request page)” “target: [json, decode, request, page]” “fuzz-replay digest: 4 inputs, 0 failed” “FAIL H22: no digest campaign”, rc 1. Control fanout passed.

### msg Three CLI regressions and duplicated helper
### reviewer-25-F5 · minor · H15/H152: review and text diagnostics still misstate D-text
Fvtrace/Cli.lean:619 anchor “--reviewer and --note need text, without control characters”. Decode.validText accepts LF and requires a character besides space or LF. Review states neither. D-text excludes C0 except LF, not all control characters. Fvtrace/Decode.lean:91 “no control character except”, skill/fvtrace/references/trace-format.md:3 “It contains no control characters except newlines.” still incorrectly exclude C1. Real CLI below.

### reviewer-25-F6 · minor · H24: the proposed removal can invalidate a creator reference
Fvtrace/Check.lean:216–217 “remove this experiment”; kernel.md:35 “A repair a message names leaves no new error”. Synthetic E3 is subject N's creator. Tests/Check removes requires references as an extra unmentioned step, and ignores createdBy. Real CLI command + outputs for F5/F6/F7 below.

### reviewer-25-F7 · minor · H75: concurrent repair appends a blank line and breaks verify --log
Fvtrace/Cli.lean:260. kernel.md:64 one line per replay, valid unterminated line + next event both readable, no malformed line when all complete (Tests/Notices.cutLogTests). endsMidLine releases shared lock before taking append lock. Two writers both see a missing newline, both insert one; the second inserts an extra blank line. Red via vf.sh reviewer-3 with fresh FVTRACE_HOME (includes F5/F6 CLI):
set -o pipefail; lake build fvtrace fvtrace-tests | tail -2; b=.lake/build/bin/fvtrace; p=examples/synthetic/project; s=examples/synthetic/trace.json; f="$FVTRACE_HOME/a.json"; cp "$s" "$f"; "$b" review --trace "$f" --project "$p" --reviewer $'A\nB' | head -3; echo "newline rc=$?"; "$b" review --trace "$f" --project "$p" --reviewer '   ' || echo "spaces rc=$?"; jq '(.experiments[] | select(.id=="E3").success.M1)="assumed"' "$s" > "$f"; "$b" check --trace "$f" --project "$p" || echo "assumed rc=$?"; jq 'del(.experiments[] | select(.id=="E3"))' "$s" > "$f"; "$b" check --trace "$f" --project "$p" || echo "removed rc=$?"; jq '(.facts[]|select(.id=="O1").evidence.replay)={command:["true"]}' "$s" > "$f"; "$b" pin --replay --project "$p" --trace "$f"; python3 -I - "$b" "$p" "$f" <<'PY'
import os, sys, fcntl, subprocess as sp, pathlib, time
b,p,f=sys.argv[1:]
run=[b,'verify','--project',p,'--trace',f]
log=next(pathlib.Path(os.environ['FVTRACE_HOME']).glob('*/replays.log'))
log.write_bytes(log.read_bytes().rstrip(b'\n'))
with log.open() as h:
 fcntl.flock(h,fcntl.LOCK_SH)
 ps=[sp.Popen([*run,'--run'],stdout=sp.DEVNULL) for _ in range(2)]
 for i in range(500):
  blocked=[x for x in open('/proc/locks') if '->' in x and any(' %d '%p.pid in x for p in ps)]
  if len(blocked)==2: break
  time.sleep(.01)
 print('blocked writers',len(blocked),flush=True)
print('statuses',[p.wait() for p in ps],flush=True)
r=sp.run([*run,'--log'],capture_output=True,text=True)
print(r.returncode, r.stdout, r.stderr,flush=True)
assert r.returncode==0 and len(r.stdout.splitlines())==3
PY
/tmp/tmp.rwnKhIv7TM/a.json: reviewed by A\u{0a}B
newline rc=0
fvtrace: --reviewer and --note need text, without control characters
spaces rc=2
  error WF-route /experiments/1: outcome "M1": an outcome cannot assume M1: facts of kind result must be verified; set M1 to checked if this experiment verifies it, assert another fact instead, or remove this experiment
assumed rc=1
  error WF-refs /subjects/1/createdBy: no experiment "E3"
removed rc=1
blocked writers 2; statuses [0, 0]; verify --log rc 1, three passed entries then “1 line(s) of …/replays.log are not replay log entries; they were skipped.” AssertionError. Serialize the read-through-append under one lock; avoid re-reading the whole unbounded log for every event.

### reviewer-25-F8 · minor · The new checked text writer is duplicated verbatim
Fvtrace/Store.lean:47–52 + FvtraceWasm/Build.lean:103–108. A-K / late.md: “existing helpers reused”, “near-duplicate blocks merged”. rg -nF 'leaves the last block to the handle' hits both; identical implementation opening .write, putStr, flush; both introduced here (04ccf94, e973c80). One small shared IO module would keep the flush invariant in one place without a dependency on Store from the builder.

### msg Closing rows with evidence and findings
H15 | no | reviewer-25-F5
H16 | yes | Decode.pair reports length then array ident per entry, Tests/Decode exclusion pair cases passed.
H24 | no | reviewer-25-F6
H25 | yes | Check.disallowed filters source by L.mustVerify, Tests/Check.reuseTests duplicate O2→O3 passed.
H26 | yes | CLI coverage and web/panels coverage partition by ceiling=assumed; cli-store adviceTests passed, gui.spec “each plan result”.
H27 | yes | Evaluate.requiredBy reverse prerequisite pass, runsAfter separates creator from predecessors; orderProperty over 400 graphs and cli-store adviceTests passed; gui.spec “prepares new data”.
H31 | yes | ById shared, needs and relevances single pass, counts stored per subject, subjects hoisted. P-index/P-delta/P-shell; e2a664f reports 28.26→9.62 G and 9.20→6.62 G, not independently remeasured. Differential area passed.
H51 | yes | Check.path states slash form and dot segments; Tests/Check ./README.md passed.
H69 | yes | ClaimReads thunk by position consumed outside printWork loop; cli workReadTests got 20 lines, 1 gaps, 1 final.
H73 | yes | problemField, GUI vs POST 421 tests, filtered cache arm, completeWith runs, logRun shared; server and details passed.
H74 | yes | Target.ownFile rejects cache, log, project record and aliases by real path; cli-store ownFileTests passed.
H75 | no | reviewer-25-F7 (sequential cutLogTests passed)
H76 | yes | runReplay flushes both streams first; CLI smoke child greps announcement on text and JSON, passed.
H77 | yes | Server.answer compares moved v0 before badAction. server-native answerTests 409+view+header passed.
H78 | yes | urlHost compresses first longest zero run and prints hex, bindTests WHATWG examples passed.
H82 | yes | access.spec checks an exact header set for eight replies, including 409. Coverage limit: server.md says every status; no 400/500 in the matrix. MAIN pointer only.
H83 | yes | cleanup.spec checks live→closed listener+dir and 1ms nested overrun exit 1 followed by cleanup. Gate e2e.
H84 | yes | showLog resolves log itself before parent; notices-log linked log JSON passed.
H88 | yes | Store.within drops terminal empty component; receipt tests pin under / plus path component table, passed.
H89 | yes | Args.Spec.exclusive and usage “ | ” checked by Tests.Cli.exclusiveTests for all three commands, passed.
H90 | yes | cli-store labelTests now creates Q2 and asserts rc 0, both positive and negative controls on each selection; passed.
H92 | yes | Args.parse checks exclusive before withLoaded reads; CLI exclusiveTests absent.json + exact pointer rc 2 passed.
H93 | yes | withIOErrors and copy/write helpers flush; Linux CLI smoke /dev/full and 4 KiB bundle passed.
H95 | yes | coverage called under every plan result incl. noImprovement; cli-store adviceTests E1 passed; e2e gui.spec covers all three non-planned results.
H97 | yes | Store.recordedProject refuses missing folder or malformed record unless explicit project, cli-store recordTests passed including outside-home controls.
H98 | yes | Rows zip with Replay.targets after; Replay.updateAt preserves positions. e973c80 reports 1.98× per doubling; no perf rerun.
H99 | yes | README:174 + Cli.exitText include “cannot read or write”.
H147 | yes | review calls writeOver; notices-refusal injects an edit in sign and checks rc 2+unchanged bytes, passed.
H148 | yes | Args.parse names missing positional and refuses command flags as values; args and cli-store review --reviewer --note and plan cases passed.
H150 | yes | Atomic load+strong CAS protects class pointer. Original two-thread witness inspected; e973c80 reports no shim race (four runtime allocator reports remain), TSAN not independently rerun.
H152 | no | reviewer-25-F5; artifacts optional and Encode defaults fixed.
H153 | yes | validId/date bound bytes before toList, validText scans without list; e973c80 reports 72 MB each incl. validSha, not independently remeasured. decode tests passed.
Checked on restored HEAD: 1,505/1,505 assertions (22 areas, see later full command); cli smoke OK; examples passed; js-test 85 passed. Engine stage still in progress last read. Pointers for MAIN: server.md claims exact status coverage beyond the access.spec matrix (400,500); Store.ownFile compares real paths, consider same-file aliases without path equality. No security review.

### msg Send focus and corpus findings with NUL correction
### reviewer-25-F9 · minor · Refocusing skips a still-connected control that was detached and reinserted
web/app.js:1031 + :1273. U-access: “focus stays on its item across re-renders”. If a refresh adds a claim group, fill removes and reinserts all sections. The unchanged focused button is connected again but is no longer active. New keepFocus returns on isConnected; 3a01d43 refocus(key) checked document.activeElement instead. Real linked server repro via vf.sh reviewer-3, after lake build:
node --input-type=module <<'JS'
import { chromium } from '@playwright/test';
import { serveFvtrace, fvtrace } from './tests/e2e/fvtrace-server.js';
import { readFile,writeFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
const w=await serveFvtrace(), b=await chromium.launch();
try {
 const p=await b.newPage();
 await p.goto(w.url+'&filter=dry&select=experiment%3AE3');
 await p.waitForSelector('#inspector[data-details=ready]');
 console.log('linked selected rows:',await p.locator('#experiment-list .selected').count());
 const button=p.locator('[data-key="claim:C1"]').first(); await button.focus();
 const file=fvtrace(['path'],w.project,w.env), t=JSON.parse(await readFile(file,'utf8'));
 t.claims.find(c=>c.id==='C2').latent=true;
 await writeFile(file,JSON.stringify(t));
 await p.evaluate(()=>{window.old=document.activeElement; location.hash='whatif=O2%3Dchecked'});
 await p.waitForFunction(()=>document.querySelector('#scenario-text').textContent.includes('suppose O2'));
 const got=await p.evaluate(()=>[window.old.dataset.key, window.old.isConnected, document.activeElement.dataset.key??document.activeElement.tagName]);
 console.log(got); assert.deepEqual(got,['claim:C1',true,'claim:C1']);
} finally {await b.close(); await w.close()}
JS
rc 1 AssertionError: actual [ 'claim:C1', true, 'BODY' ], expected [ 'claim:C1', true, 'claim:C1' ]. The filter+link case in this probe is separate: see Register.

### reviewer-25-F10 · minor · The new page corpus check misses diagnostics without LF
tests/engine/corpus.test.mjs:88. H3 + E-wasm: “no engine output on standard error”. pass calls raw wasm exports, not the wrapper that flushes pending text (web/engine.js). Its assert.deepEqual(said, []) therefore passes over a panic from the same instance if it lacks a newline. Control and red test: use engine-panic from tools/gate-probe.sh on first answer rather than seventh (vf.sh reviewer-3 after lake build):
plant="data:text/javascript;base64,$(sed -n '/^const real = WebAssembly.instantiate.bind/,/^PLANT$/{ /^PLANT$/!p; }' tools/gate-probe.sh | sed 's/++calls === 7/++calls === 1/' | base64 -w0)"; for end in $'\n' ''; do PLANT_END="$end" node --import "$plant" --test tests/engine/corpus.test.mjs >"$FVTRACE_HOME/out" 2>&1 && rc=0 || rc=$?; echo "newlineBytes=${#end} rc=$rc"; grep -E 'PANIC planted|pass [0-9]+|fail [0-9]+' "$FVTRACE_HOME/out" | head -5; done; test "$rc" -ne 0
“newlineBytes=1 rc=1” “fvTrace engine: PANIC planted” vs “newlineBytes=0 rc=0” “pass 7” “fail 0”; test rc 1. Count bytes directly at fd_write when exercising raw exports.

### reviewer-25-F11 · minor · H21: C bridge still claims command-line NUL parity
c/page_engine.c:4 rg -nF 'as it does from the command line'. kernel.md E-request “Requests argv cannot carry (an embedded NUL)” and TestMain.lean:7 use the JSON test hook, not argv. The new header fixes native linking but retains this explicit part of r2-F10.
Register: web/app.js:1305 an explicit filter=dry plus linked select=experiment:E3 still gives 0 selected rows even though the inspector shows the wet experiment. Present at base, not the two independent H125 cases. H3 acceptance for the original loader holds, F10 is a new test in a later commit.

### msg Report lost effort check, docking and tour counts
### reviewer-25-F12 · minor · Replacing the scale ordering check lost the effort-field assertion
Tests/Scale.lean:198–202. A-V: nothing loosened without reason. 650faea checks all ids (stronger for order), but no longer checks the last experiment actually reports months. 3a01d43 checked that value; the commit discusses order only. A constant effort still passes eval-scale. Via vf.sh reviewer-3, set -o pipefail; sed -i 's/("effort", .str e.effort.name)/("effort", .str "days")/' Fvtrace/Evaluate.lean; grep '"effort"' Fvtrace/Evaluate.lean; FVTRACE_TEST_AREAS=eval-scale lake test 2>&1 | tail -4; sed -i '/let xs := items e "experiments"/a\  checkEq "previous last effort" (xs.getLast? |>.bind (field · "effort")) (some (.str "months"))' Tests/Scale.lean; FVTRACE_TEST_AREAS=eval-scale lake test 2>&1 | tail -8
Planted: “35/35 checks passed”. Restoring the removed condition: “FAIL previous last effort: got some (Fvtrace.Json.Value.str "days"), want some (Fvtrace.Json.Value.str "months")” (sed inserts at both experiments bindings), rc 1. Compare expected effort alongside each ranked id. H32's named three strengthened assertions themselves hold.

### reviewer-25-F13 · minor · H129: a tour card below the screen passes the docking check
tests/e2e/gui.spec.js:44. web.md Tour: all cards dock at the bottom on phones; “innerHeight - c.bottom < 16” accepts any negative gap. Plant final card 100px below instead of 100px above the bottom, vf.sh reviewer-3:
sed -i '38i\    if(innerWidth===390 \&\& document.querySelector("#tour-title").textContent==="End of the tour") document.querySelector(".tour-card").style.bottom="-100px";' tests/e2e/gui.spec.js; sed -i '/const { spot, card: c } = step;/a\  if (step.title === "End of the tour") console.log("end bottom", step.card.bottom, "viewport height", page.viewportSize().height);' tests/e2e/gui.spec.js; if pnpm exec playwright test tests/e2e/gui.spec.js -g 'no tour card covers the part' --reporter=line; then echo 'FAIL: offscreen final card not detected'; exit 1; fi
“end bottom 944 viewport height 844”, “1 passed (18.7s)”, “FAIL: offscreen final card not detected” rc 1. Demand a nonnegative gap too.

### reviewer-25-F14 · minor · H143: the card counts breaks on failure, not all changes
web/tour.js:150 rg -Fn 'Each card counts the claims that change if the experiment succeeds or fails.' kernel.md:100 defines breaks = failure moves into cannot, not every failure move. A failed experiment can release a conflict and raise a claim instead. web/panels.js:590 impact shows only breaks for failure. On the feature fixture with E2 failing O4, real CLI (temporary FVTRACE_HOME): f="$FVTRACE_HOME/t.json"; jq '.experiments[1].failure={O4:"violated"}' tests/fixtures/synthetic.trace.json > "$f"; .lake/build/bin/fvtrace eval --complete --trace "$f" --project examples/synthetic/project --whatif O4=assumed,O5=assumed | jq -c '[.envelope.experiments[] | select(.id=="E2") | {lights,clears,lowers,breaks}],[.items[] | select(.item=="experiment:E2") | .losses]'
Observed [{"lights":0,"clears":0,"lowers":0,"breaks":0}] [[{"claim":"C1","from":"cannot","to":"open"},{"claim":"C2","from":"cannot","to":"open"}]]. Two changes on failure, card counts none.

### msg Closing rows with evidence and findings
H85 | yes | askPairs on mounted rows after set; responsive.spec held old C1 request, then asks again at O2=checked.
H86 | yes | viewProblem handles both sites with load, cannotShow and fallBack. responsive.spec “a card’s own request”, “a selection finds”, “a record that is gone”.
H104 | yes | decodeDetails(json,item) demands the requested identity. export.spec fatal details fact:O1 requires engine notice, recorded view and no next call.
H121 | yes | viewProblem marks outdated during flying; adopt clears it. responsive.spec “older request leaves the newer action its answer” holds E3 action.
H122 | yes | fallBack adds suffix only after shown; responsive.spec removes record at 400 before fallback and checks exact replacement error.
H123 | yes | find.search exact id before case-folded matches. responsive.spec 32 case variants plus Enter.
H124 | yes | showQuestion refreshes find on adoption and question change; responsive.spec “open matches follow” checks tab change and revised text.
H125 | yes | Find clears hiding filter and writes hash; selected experiment supplied as LazyList keep. responsive.spec dry filter + independent Z299 link. Combined case in Register.
H126 | yes | keepFocus(renderInspector) uses region + keyed lazy rows, responsive.spec focuses F55 through pending→ready. Different regression F9 concerns board regrouping.
H127 | yes | put appends one at a time. responsive.spec uses 201 real questions and 140,000 DOM text children; independently ran served 140,000-question study and counted 140,000 tabs and 140,000 options, board rendered.
H128 | yes | askPairs guards first; instrumented served Chromium on 140,000 questions with O2=checked, 6 askPairs calls and 0 whatifSpec calls.
H129 | no | reviewer-25-F13
H136 | yes | spotlight bounds target; mountSymbol uses drawnFacts, pressable and mountKeyed. gui.spec filled panel, 150 suppositions, late EN after 45 inert rows.
H137 | yes | Grid on .condition not all li, .lazy-end[hidden] display none; responsive.spec deep 3000 + 120, asserts final hidden height zero.
H138 | yes | inspectFact listOf by witness source; responsive.spec 80 exclusions checks 40 mounted, end line, then 80.
H139 | yes | unavailable CSS hides intro-text + review. responsive.spec “a record that is gone” checks summary, review, replays and error.
H140 | yes | web.md:22 now exempts a control label including question tabs. No independent record of user consultation found in Decisions or review ledger; relying on adopted rule and 12afa5b.
H141 | yes | 600px circuit container query, gui.spec six contacts + end checks seven viewport widths incl. 900px column.
H143 | no | reviewer-25-F14; web.md font-stack correction holds.
H144 | yes | gui.spec unhides Working and tests computed durations for both pseudo-elements; 12afa5b records DIV.working::before red.
H145 | yes | tag-soft.cannot ink-wash; gui.spec exact RGB and palette ink row; js-test passed.
Wired Playwright checks cited above are e2e stage, not a claim I reran the suite. I ran focused browser probes (F9, F13, H127/H128). Engine stage passed 14/14 with seed 20261022.

### msg Closing rows with evidence and findings
H12 | yes | lean.md:22 distinguishes bare command from Lean token. Ran lake build fvtrace-tests successfully.
H14 | yes | FvtraceFuzz.decode rejects u != t (property 2), not a second encoding; 650faea records dropped why red. fuzz stage replayed both decode inputs.
H17 | yes | kernel.md:7 and Json.parse:288 specify UTF-8 validation first at offset 0; string helper notes the unreachable fallback.
H18 | yes | engine decoder.test compares Ajv vs check --json error paths over 3,000 facts and checks both verdicts for each field. Passed seed 20261022.
H20 | yes | schema:251 both arms now reference #/$defs/outcome at :329. js-test + Lean schema area passed.
H21 | no | reviewer-25-F11; split owner and native-build wording fixed.
H23 | yes | Spec diff G12/Fast/Version changes comments only. Per proof exception did not read proof bodies; 52716ee documents shared lemmas and 27 replays, units.md:381. Lake build passed, independent trust not rerun.
H28 | yes | Tests/Engine uses two allowed statuses for a duplicate, checks empirical WF and uncovered, leaves R2-P2b in witnessTests with two real successes. Engine area passed.
H29 | yes | Tests/Engine.parseProperty actually calls Overrides.parse on 4,000 generated lists vs first invalid entry or ordered permutation. units.md:294, engine area passed.
H32 | yes | check-scale and eval-scale passed: reverse duplicate order, manifest claim id, ranked ids and breaks plus matching unlock ids. P-evidence directs depth to cases.mjs, fast.md includes both files and conditional rewrite advice. Separate A-V loss F12.
H79 | yes | kernel.md:53, lean.md:26 and Tests/Receipt distinguish missing from unreadable bytes. receipt area passed; branch conditional on platform permissions.
H80 | yes | Unbound cell forces notice re-encode; complete items compared with details; reused source edited one field at a time; same running server vs fresh plus stale-view 409. notices-codec, details, receipt and server-native passed. Mutant reds in 650faea not rerun.
H81 | yes | kernel.md:64 limits log-only to stderr tail, argv in replay.command. units.md:53 narrows to pairs of suppose actions, :289 removes moving line counts.
H87 | yes | lean.md:25 keyword list at, by, open, unless; given removed.
H130 | yes | README:111–114 optional headline and reason, :213 unpinned output exception, :248 XDG_DATA_HOME, :359 omits Lean library; matches code.
H131 | yes | Synthetic:72 and skill asset:70 give every split of those sizes equal chance. EN1/EN2/E1 count those splits, examples stage passed.
H132 | yes | README:24 and :333 and stance “On the facts as recorded” limit current-receipt guarantee to recorded facts, consistent with Spec.Engine G1.
H134 | yes | stance “Pending verification at best”; SKILL:32 restated result uses own evidence, :38 all five --whatif commands.
H135 | yes | faithfulness:166 adds pp.all for numeral types and qualifies replay by output. README:198–205 stable script output and progress to stderr. b7ddf24 records cold replay pass and Nat→Int rc 1, no independent rerun of scratch recipe.
H146 | yes | tests/fixtures/synthetic.trace.json:6 enumerates exclusion, waiver, prerequisite and prospective subject instead of claiming exhaustiveness.
H149 | yes | 225cf08 removes the unused derived instances; verified diff and build. B12 external scan result 37→0 per commit, script outside repo not independently available.
H154 | yes | js-test asserts decoder-only entries exist and validate. Tests/Digest appends d to finished abc and checks abcd twice. Both passed.
### reviewer-25-F15 · minor · The e2e title overstates the question list actually tested
tests/e2e/responsive.spec.js:993 rg -Fn '140,000 questions'. At :999 only 200 questions are added to one. The 140,000-case at :1006 is rg -Fn 'Array(140000).fill("T")': bare text children passed to dom.h and fill on a detached div. This is a useful limit check but is not a 140,000-question e2e. Name the two checks separately or actually serve that many. I did serve 140,000 independently; they render. H127 behavior itself passes.

### msg Closing rows with evidence and findings
A-C | reviewer-25-F6, reviewer-25-F7, reviewer-25-F9 | Traced the changed CLI, log, engine, server and UI paths; actual creator repair, simultaneous append, and regrouping/focus failed.
A-K | reviewer-25-F8 | Shared indexes, closure reuse, test consolidations and dead-instance removals reviewed. Checked writer duplicated across Store and WebAssembly builder.
A-S | reviewer-25-F5, reviewer-25-F6, reviewer-25-F11, reviewer-25-F14, reviewer-25-F15 | Compared examples, docs, help, checks, tour and test names against behavior and contracts.
A-V | reviewer-25-F1, reviewer-25-F2, reviewer-25-F3, reviewer-25-F4, reviewer-25-F10, reviewer-25-F12, reviewer-25-F13 | New tests and changed assertions against actual controls, seeds and named probes. See remote plants.
A-F | reviewer-25-F7, reviewer-25-F9 | Replay event integrity and U-access keyboard focus across regrouping. No reversal of other Decisions identified.
88 yes / 11 no, 99 H rows + five lenses. 15 minor findings, no major/blocker. Checks at 178e984: via vf.sh reviewer-3 + temporary FVTRACE_HOME, lake build and c_abi green, baseline fanout green, wasm + wasm-native TMPDIR quote+space 90/90. set -o pipefail; FVTRACE_TEST_AREAS=cli,cli-write,cli-help,cli-store,receipt,notices-log,notices-cut-log,notices-refusal,decode,check,details,args,server,server-native,engine,eval-scale,plan-scale,differential,replay,snapshot,snapshot-native,digest lake test | tail -5; cli; examples | tail -6; js_test | tail -8; engine | tail -8 → rc 0, Lean 1,505/1,505 including 1,693,628 differential comparisons; smoke OK, both examples + pinned-copy checks green, 85 JS tests, 14 engine tests, no skips reported. set -o pipefail; FVTRACE_TEST_AREAS=check-scale,notices-codec,replay-pure,schema,json,assets lake test 2>&1 | tail -5; lake build fvtrace-fuzz 2>&1 | tail -2; fuzz; echo RUNTIME_CHECKS_OK; pnpm exec playwright test tests/e2e/gui.spec.js tests/e2e/responsive.spec.js tests/e2e/cleanup.spec.js --reporter=line -g 'a card kept across|a card.s own request|a record that is gone|selection finds that|refused what-if over|older request leaves|the id as typed|open matches follow|Find or a link|leave the keyboard focus|runs in one line or one column|long lists of causes|a closed server leaves|runs out of time leaves' | tail -10 → rc 0, 313/313 Lean, 7+2+4+6+4 fuzz inputs, 14/14 browser tests. Focus, large-render and CLI probes as reported, plants remote only. No local worktree edits. Coverage: checked in-scope diffs per commit and relevant HEAD definitions, callers and tests by targeted reads, not every unchanged file or security reading. Some large tool displays elided middle portions; followed up on the relevant sections. Git diff --exit-code HEAD over slice rc 0 (89 changed files vs base). No rerun of full gate, full e2e, campaigns/CI/platforms, proof replay or benchmark/sanitizer measurements (H23/31/98/149/150/153, H135 historical scratch trial, H80 mutant outcomes rely on cited run records). No independent proof of user consultation H140. Early shell regex/escaping errors corrected; initial gate plant stopped on a grep quoting error before H22, isolated rerun confirmed it. First H6 plant did not compile (build tail named Snapshot; typed Except.error succeeded); two 120 s foreground windows expired, both background tasks completed and outputs read (clean suites rc 0 and intentional scale red rc 1). No outstanding runs. No file edits: .md review reports disallowed in my reviewer context, all 104 row verdicts and findings sent to you. Please populate the seeded validator from these messages.
