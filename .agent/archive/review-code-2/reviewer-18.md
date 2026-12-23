# reviewer-18 — M10 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-18-F1–F11 | Read all M10 files plus the native, worker, DOM and fixture boundaries. Replayed the failures below; field shape and normal request/selection paths pass. |
| K | reviewer-18-F12, reviewer-18-F13 | Scanned exports and consumers, checked lookup cost, mounted-card signatures, lifetime of detail state and test helpers. |
| S | reviewer-18-F5, reviewer-18-F6, reviewer-18-F8, reviewer-18-F11, reviewer-18-F14 | Messages vs actual response, fresh model and rendered controls; test names vs their checks. API vs visible claim sentence is in Register. |
| V | reviewer-18-F14 | All 82 selected e2e passed; one planted End misplacement survived six tour tests. Data-tier examples per units.md:298–299. bb747a7 has throttle red + four overflow controls. No M10 test removed or disabled in a476cf0..3a01d43. |
| L-web1 | pass | Evaluate.lean and Present.lean → envelope.js → words, circuit, panels, key and groups; no verdict/ranking/plan is recomputed. Stale answers are tracked separately. |
| L-web2 | reviewer-18-F1–F6 | Compared both request paths with V-request/E-gui; native refreshes, delayed answers and an offline no-op expose failures not covered by normal stacks. |
| L-web3 | reviewer-18-F2, reviewer-18-F5 | Initial, selection and Back cases pass; two genuine 409s fail during pairs + refusal recovery. |
| L-web4 | reviewer-18-F3, reviewer-18-F7–F12 | Responsive suite: normal identity, keyboard, scrolling, coalescing and busy cases pass. Additional probes cover search, inspector focus, live refresh, question lists and per-card work. |
| L-web6 | pass | web/tsconfig.json strict flags, module imports and typed JSON narrowings. js_types + js_lint rc 0. Planted JS produced TS2532/2412/7006 and oxlint no-unsafe-assignment/return (rc 1 each). |
| L-web7 | pass | playwright.config.mjs:5,18–20. Bundled Chromium passed reduced motion plus offline engine checks. Negative CHROME path made smoke fail at launch, rc 1. |
| L-web8 | pass | 90/300/600 s and first-answer 60 s, scroll 120/180 s in config + specs; 11c1a1e and units.md:44 record load evidence. gate-probe.sh load passed fractional floor + interruption. No load sweeps here. |
| L-web12 | pass | app.js:1400–1405 follows the list/key initializers. Offline export.spec.js loads and renders in the module evaluation; no TDZ error. |
| L-web13 | pass | Present.lean State.verdict vs words.js. gate-probe.sh assets renamed open: Tests/Assets.lean:40–42 fired rc 1. panels.js:629–665 gates minus unlocks and gaps minus current fact; work rows e2e passed. |
| F: GUI responsiveness | reviewer-18-F3, reviewer-18-F4, reviewer-18-F7–F12 | On the real pages, delayed responses, search with case variants, hidden and unmounted selections and a valid multi-megabyte input. Functional checks only; U-time grading is B8. |
| F: GUI = claim diagrams (evidence bar, review line, record problems, lists, find, what-if refusals) | reviewer-18-F1–F3, reviewer-18-F5–F9, reviewer-18-F11 | Served and offline stacks, review and replay notices, lists, record errors and standard refusals pass. Changed studies, no-op links, failure and selective search exercise omissions. |

## Findings

Reproducers at `3a01d43`: the JS fixture below is input to Node (Playwright's bundled Chromium + the built binary, served or file:// offline). In this folder’s tree save it to `.probe/m10.mjs`, then run `bash <work-tree>/.scratch/review/vf.sh reviewer-18 'unset CHROME; node .probe/m10.mjs CASE'` with CASE replaced by each case name below (or several names together). `serveFvtrace` sets a temporary FVTRACE_HOME, pins its trace and uses --port 0 --no-browser. The probes change temporary studies, never tracked files. The combined replay, then `large-questions` with an exception capture, each rc 1. All FAIL lines below are from the target.

Archived decisions checked with `rg -in` against `.agent/archive/{review,maintain}-*.md` (including request order, refusal, hash, focus, questions, pairs, find, legacy actions, coverage and unused state). Where older fixes touch the same code, the different witness is named below.

### reviewer-18-F1 · blocker · web/app.js:733–744 — A rejected what-if leaves its verdict in place

Decisions → What-if refusals; S-override; Intent (do not overstate). After a trace edit invalidates an active override, selecting a claim asks for details with that override. `Session.bindPrepared` rejects the what-if **before** the view check (`Fvtrace/Server.lean:183–187,206`). The page handles the 400 only as a detail problem, keeps the obsolete verdict on the board and keeps the rejected what-if in the address. The probe changes O2’s route + E1’s outcome in a valid trace. C2 still reads Conditional even after the refusal; the engine’s recorded verdict from a fresh `eval` is Pending verification. This is a GUI verdict error, not a Lean-engine disagreement.

`stale-spec`:

```text
FAIL stale-spec actual ["Conditional",null] expected ["Pending verification","O2 cannot reach checked by route lean. This page shows the facts as recorded instead."]
```

Fix → handle current-view what-if refusals from details as from evaluations: reload recorded, update the address and report the engine message.

### reviewer-18-F2 · major · web/app.js:685–689 — Pair requests ignore record and view problems

V-serve, U-select; web.md record problem. A visible card’s request for excluded pairs drops every problem reply. Removing the record between the evaluation and this request yields a genuine `409 no-trace`; the GUI still offers the obsolete study, no error. A 409 `view` also takes this branch rather than refreshing.

`recover-pairs`:

```text
FAIL pair 409 actual ["Synthetic study",null] expected ["This analysis cannot be shown","This project has no claims and facts on record yet. To start, run fvtrace init in the project folder."]
```

Fix → route current-generation pair requests through the same record-problem and view-refresh policy as selection details.

### reviewer-18-F3 · major · web/app.js:630–632,1144–1147 — A kept card loses its exclusion explanation

Decisions → Envelope lists on request, GUI exclusions; U-update. During the first request for C2’s excluded pair, suppose M1 on C3. Adoption clears `pairsAsked` and supersedes the old response. C2’s signature is unchanged (no pairs yet), so its element is reused, `make` never asks again, and the card gives no pair to explain Claim not possible, even after all requests settle. `review-implement-whatifs.md` R1-F4 correctly drops an old answer; the new evidence is a kept card lacking a replacement request.

`pairs-pending`:

```text
FAIL pair names after unrelated update actual [] expected ["X"]
```

Fix → schedule outstanding pair requests per mounted card and adopted view, including reused cards, without weakening the generation check.

### reviewer-18-F4 · major · web/app.js:734–737 — An earlier details refresh cancels a newer action

U-coalesce, E-gui; web.md newest request wins. Select E3 after a file change. Before the selection’s real 409 arrives, press “Suppose it succeeds”. The subsequent 409 handler calls `load()` without the action, increments `evaluations` and discards the correct E3 answer. E3’s sole success is M1=checked. This differs from previous review F39 (the action’s input); here the action is sent but its result never appears.

`newer-action`:

```text
PASS view refreshed actual 409 expected 409
FAIL action after 409 actual null expected "M1=checked"
```

Fix → coordinate automatic refresh with the latest user evaluation; if one already supersedes the stale view let it supply the new envelope.

### reviewer-18-F5 · minor · web/app.js:606–607 — A failed fallback says recorded facts are showing

Decisions → What-if refusals; web.md record problem. The refused-spec path always overwrites the error after `await load()`, including when the recorded fallback could not open a now missing record. The title says the analysis cannot be shown, while the error says that the page shows it and omits the server’s next step.

`fallback-error`:

```text
FAIL failed fallback actual "O2 cannot be assumed: facts of its kind must be verified. This page shows the facts as recorded instead." expected "This project has no claims and facts on record yet. To start, run fvtrace init in the project folder."
```

Fix → propagate the fallback’s success and generation; append the recorded-view notice only for an adopted, current fallback.

### reviewer-18-F6 · minor · web/app.js:663 — Accepted no-op legacy action reported as missing

E-gui and V-action explicitly allow a successful action from recorded that raises nothing. The legacy adapter equates an empty normalized spec with refusal. A valid success reasserting R1=assumed yields `mode: recorded` (native `eval --action success:EA`); the exported page says it has no such what-if. Without WebAssembly the same branch overwrites the engine notice even for the normal O2 action.

`empty-action failed-legacy valid-legacy`:

```text
PASS valid action actual "recorded" expected "recorded"
FAIL empty-action actual "This page holds no what-if \"success:EA\", so it shows the facts as recorded." expected null
FAIL legacy failure actual "This page holds no what-if \"suppose:O2\", so it shows the facts as recorded." expected "This browser cannot run the what-ifs on this page, so it shows the facts as recorded."
PASS valid action hash actual "#whatif=O2%3Dchecked" expected "#whatif=O2%3Dchecked"
PASS valid action notice actual null expected null
```

Fix → distinguish accepted, refused, superseded and failed requests by outcome rather than the resulting spec’s truthiness.

### reviewer-18-F7 · minor · web/find.js:37–47 — Exact ids can be absent from the results

Decisions → GUI responsiveness (exact id first, Enter takes first), D-id and WF-ids. Ids differing by case are distinct in the trace. A case-insensitive comparison puts all 32 forms of abcde in one bucket. With abcde last in the file it falls outside the first 20, even when typed exactly. Enter selects a different fact. Case-insensitive search is useful but cannot displace an exact id.

`exact-id`:

```text
FAIL exact id selected actual "fact:ABCDE" expected "fact:abcde"
FAIL results include exact actual 0 expected 1
```

Fix → rank literal id equality first; retain case-insensitive matching after it, before the cap.

### reviewer-18-F8 · major · web/app.js:355–360,855–881,1088–1093 — Visible search results keep an earlier question and claim

Decisions → Find + Review (verbatim claims); web.md find entries per envelope. Invalidating `entries` does not redraw the visible list. Switching tabs keeps “In another question” for the active question. A valid edit of C2’s headline followed by selection (real 409 refresh) updates the board and inspector but leaves the old words in the search result. Earlier Q10 (`review-implement-whatifs.md`) fixed choosing the match only, not navigation outside Find or a new envelope.

`find-stale`:

```text
FAIL active question actual 1 expected 0
FAIL fresh claims actual "Treated samples show a rise that chance alone rarely produces.In another question: Other" expected "Revised claim."
```

Fix → refresh nonempty search results after adoption and every question change, preserving keyboard focus.

### reviewer-18-F9 · minor · web/app.js:841–853,1233–1247 — An experiment selection need not mount its row

U-long, U-select, U-access; web.md find choice mounts and focuses. A Dry filter hides E3. Find offers it, but Enter leaves the row absent and sends focus to the inspector. Independently a valid link selecting the last of 303 unfiltered experiments shows its inspector but no selected row. Unlike `renderBoard`, `renderExperiments` never passes a selection key to the lazy window. Previous F45 covered reordered claim cards only.

`filter linked-experiment`:

```text
FAIL filtered experiment actual [0,"inspector"] expected [1,"experiment:E3"]
PASS inspector actual "Experiment Z299" expected "Experiment Z299"
FAIL linked experiment mounted actual 0 expected 1
```

Fix → reconcile the filter with an explicit Find choice, persist that change, and keep or reveal the selected experiment when building its list.

### reviewer-18-F10 · minor · web/app.js:755,1219 — Completing details clears keyboard focus

U-access (focus stays on its item across re-renders). C2 has a 303-gap list. Select C2, focus F0 in its summary while the details reply waits, then release that reply. Replacing the entire inspector drops focus to the body, although F0 still exists. `render` refocuses some items, but the separate `renderInspector` path on arrival never does. This is not R1-F2’s diagram contact.

`focus`:

```text
FAIL focus stays actual "" expected "ref:fact:F0"
```

Fix → retain the summary nodes or restore the focused item in the rebuilt inspector, mounting that row first.

### reviewer-18-F11 · major · web/dom.js:75; web/app.js:1078–1103 — A valid question list prevents any board from rendering

D-json, U-long, web.md long lists, Decisions → Capability first. A 5,494,583-byte valid study with 140,000 short questions passes `check`. Chrome receives HTTP 200, then `fill` spreads the entire list into `replaceChildren` as separate arguments. The render exception is caught as a network failure. No claim appears. The stack below came from the actual catch via an observation hook (port varies); the failure also occurred without the hook.

`large-questions` (rc 1):

```text
question bytes 5494583
caught [
  'RangeError: Maximum call stack size exceeded',
  '    at fill (//fvtrace.localhost:45987/dom.js:75:6)',
  '    at renderQuestions (//fvtrace.localhost:45987/app.js:1078:3)',
  '    at render (//fvtrace.localhost:45987/app.js:1042:3)',
  '    at load (//fvtrace.localhost:45987/app.js:632:5)'
]
FAIL long questions actual ["The server did not answer. Is fvtrace serve still running?",false] expected ["",true]
```

Fix → bound argument counts with DOM fragments/chunks and render long question navigation on demand. Separate response/transport failures from render errors.

### reviewer-18-F12 · minor · web/app.js:672–675,1146 — Every mounted card serializes all overrides

U-lookups + web.md (no per-card scans); late.md Cleanup (hot paths). Before checking whether a card has any pairs, `askPairs` calls `whatifSpec`, which enumerates the entire override map. The JS probe counts just those iterator calls in the real page; even the three pair-free synthetic cards scan it once each. On a large stack the otherwise unused work grows as cards × overrides.

`hot-path`:

```text
FAIL pair-free cards scan zero override maps actual 3 expected 0
```

Fix → move the guards before serialization; cache the normalized shown spec once per adopted envelope for actual detail requests.

### reviewer-18-F13 · minor · web/app.js:51,718–753 — DetailsView retains a spec no consumer reads

late.md Cleanup (dead and derivable state). Each detail state retains the complete `spec` string even after its only use as a request argument. Matching uses generation, the view header and overrides instead. Previous F50 removed other unused state, not this one.

`rg -n 'DetailsView|spec, state:' Fvtrace* Tests tools tests web lakefile.lean .github` → definitions and assignments in app.js + type references only in panels.js. Positive control, five writes expected: `rg -c -F 'spec, state:' web/app.js` → 5, rc 0. `rg -n -F 'details.spec' Fvtrace* Tests tools tests web lakefile.lean .github` → rc 1; `rg -n -F '.spec' web -g '*.js'` reads only `view.spec`. Reviewed sole consumer `web/panels.js:137–143`: state, value and message only.

Fix → remove the retained field and its five writes; keep the local string for the request.

### reviewer-18-F14 · minor · tests/e2e/gui.spec.js:346–355 — The phone docking test exercises only Welcome

Decisions → Guided tour; late.md Verification integrity. `rg -Fn 'on a phone every tour card docks at the bottom' tests/e2e/gui.spec.js` names every card, but checks the first only. The other walks test overlap, which an untargeted final step cannot fail. Previous V16 (`review-implement-gui.md`) specifically fixed Welcome **and End**. Displacing End alone by CSSOM leaves every matching test green. This is a regression-coverage defect, not a current CSS defect.

Plant and run (disposable copy, no tracked edit):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-18 "$(cat <<'END_DOCK'
T=$(mktemp -d); export FVTRACE_HOME="$T/home"; unset CHROME
f=tests/e2e/m10_control.spec.js
[[ ! -e $f && ! -L $f ]] || exit 3
trap 'rm -f "$f"; rm -rf "$T"' EXIT
cp tests/e2e/gui.spec.js "$f"
cat >> "$f" <<'JS'
test.beforeEach(async ({page})=>{
 await page.addInitScript(() => addEventListener('DOMContentLoaded',()=>{
   const sheet=document.styleSheets[0];
   sheet.insertRule('@media (width <= 760px) { .tour-card.centered:has(.tour-buttons > :nth-child(3)) { bottom: 100px !important } }');
 }));
});
test('independent end dock check',async ({page})=>{
 web=await serveFvtrace(); await page.setViewportSize({width:390,height:844});
 await page.goto(web.url); await card(page,'C1').waitFor(); await page.click('#tour-start');
 const n=Number((await page.textContent('.tour-count')).split(' of ')[1]);
 await pressTimes(page,'ArrowRight',n-1); await expect(page.locator('#tour-title')).toHaveText('End of the tour');
 expect(await page.locator('.tour-card').evaluate(el=>el.getBoundingClientRect().bottom)).toBeGreaterThan(844-16);
});
JS
pnpm exec playwright test "$f" -g 'tour|spotlight|independent end' --workers=1 --reporter=dot --output="$T/out"
END_DOCK
)"
```

The six matching shipped tests all passed; only the independent End check failed (rc 1):

```text
Running 7 tests using 1 worker
······F

  1) tests/e2e/m10_control.spec.js:963:1 › independent end dock check ──────────────────────────────

    Error: expect(received).toBeGreaterThan(expected)

    Expected: > 828
    Received:   744

      966 |  const n=Number((await page.textContent('.tour-count')).split(' of ')[1]);
      967 |  await pressTimes(page,'ArrowRight',n-1); await expect(page.locator('#tour-title')).toHaveText('End of the tour');
    > 968 |  expect(await page.locator('.tour-card').evaluate(el=>el.getBoundingClientRect().bottom)).toBeGreaterThan(844-16);
          |                                                                                           ^
      969 | });
      970 |
        at <reviewer-18-tree>/tests/e2e/m10_control.spec.js:968:91
1 failed
6 passed (42.6s)
```

Control: replace `bottom: 100px` with `bottom: 12px`, filter `-g 'independent end'` → 1 passed, rc 0.

Fix → measure the same bottom bound in the existing phone step walk, including both untargeted steps.

## Executed checks

- Vflab via `vf.sh reviewer-18`, bundled headless Chromium, temporary FVTRACE_HOME and output, `pnpm exec playwright test tests/e2e/{gui,responsive,smoke,export}.spec.js --workers=2 --reporter=dot` → 82 passed (rc 0). Test counts are for those four specs, not all e2e. No Playwright rerun on a baseline failure.
- Six disposable spec-copy controls (same assertions, rc 1, 6 failed as intended). In-memory edits to JS delivered to the browser: `gui.spec.js:150` change first verdict → expected Conditional, got plant (L-web1); `:214` drop linked spec → duplicate-spec notice missing (L-web2); `:689` wrong record-problem title → got plant (L-web3); `responsive.spec.js:63` suppress highlight → circuit lacks selected (L-web4); `gui.spec.js:285` retain O2 in the other gaps → “together with O2, O3 and EN2” (L-web13). `export.spec.js:74` inject a temporal-dead-zone exception when building the first key table → missing Pending verification card (L-web12; tested the symptom, not a source reorder).
- `source tools/gate.sh; js_types; js_lint` passed; `tsc -p web` and typed oxlint rejected a disposable JS file (unchecked index, explicit undefined, untyped parameter, raw response JSON access). `CHROME=<absent>` failed launching smoke. `bash tools/gate-probe.sh load assets` → 4 passed, 0 failed. `prior-feedback` passed (a successful newer evaluation hid the old notice); F5 concerns the failed fallback.
- Rerun the JS input after extraction (CASE optional; no arguments = all incl. the sentence interpretation in Register):

```bash
r=<work-tree>/.scratch/review/reviewer-18
mkdir -p "$r/tree/.probe"
awk '/^```js$/{copy=1;next} /^```$/{if(copy)exit} copy' "$r/verdicts.md" > "$r/tree/.probe/m10.mjs"
bash <work-tree>/.scratch/review/vf.sh reviewer-18 'unset CHROME; node .probe/m10.mjs'
```

## Probe input

```js
import {chromium} from '@playwright/test';
import {serveFvtrace, fvtrace} from '../tests/e2e/fvtrace-server.js';
import {readFile, writeFile, rm} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
const b = await chromium.launch();
const same = (id, actual, expected) => {
 const ok=JSON.stringify(actual)===JSON.stringify(expected);
 console.log(ok ? 'PASS' : 'FAIL',id, 'actual',JSON.stringify(actual),'expected',JSON.stringify(expected));
 if(!ok) process.exitCode=1;
};
const run=async(id, fn, edit, kind='synthetic')=>{
 if(process.argv.length>2&&!process.argv.includes(id)) return;
 const w=await serveFvtrace(kind,edit);
 const p=await b.newPage(); p.setDefaultTimeout(45000);
 const cli=(...args)=>fvtrace(args,w.project,w.env);
 const file=cli('path');
 const change=async f=>{const t=JSON.parse(await readFile(file,'utf8'));f(t);await writeFile(file, JSON.stringify(t));cli('check')};
 const idle=async()=>{await p.waitForFunction(()=>!document.body.hasAttribute('aria-busy'));await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));};
 const open=async(hash='')=>{await p.goto(w.url+hash);await p.waitForSelector('article.circuit');await idle()};
 const key=id=>'[data-key="'+id+'"]';
 const find=async q=>{await p.fill('#find',q);await p.press('#find','Enter');await idle()};
 const focus=()=>p.evaluate(()=>document.activeElement.dataset.key??document.activeElement.id);
 const visibleError=()=>p.evaluate(()=>document.querySelector('#error:not([hidden])')?.textContent??null);
 const exportPage=async hash=>{const path=w.project+'/../export.html';cli('export','--html',path);await p.context().setOffline(true);await p.goto(pathToFileURL(path).href+hash);await p.waitForSelector('article.circuit');await idle()};
 try{await fn({w,p,key,open,change,cli,find,focus,visibleError,exportPage,idle})}
 catch(e){console.log('HARNESS',id,e.message.split('\n')[0].replace(/#token=\S+/g,'#'));process.exitCode=2}
 finally{await p.close();await w.close()}
};
try{
await run('stale-spec',async({p,open,key,change,cli,idle,visibleError})=>{
 await open('&whatif=O2%3Dchecked,O3%3Dchecked,EN2%3Dproved');
 const label=()=>p.textContent('article:has('+key('claim:C2')+') .tag-soft .cap-trim');
 same('before',await label(),'Conditional');
 await change(t=>{t.facts.find(f=>f.id==='O2').route='lean'; t.experiments.find(e=>e.id==='E1').success.O2='proved'});
 const response=p.waitForResponse(r=>r.url().endsWith('/api/answer'));
 await p.click(key('claim:C2')); const message=(await (await response).json()).problem.message;await idle();
 const fresh=JSON.parse(cli('eval')).claims.find(c=>c.id==='C2').label.verdict;
 same('stale-spec',[await label(),await visibleError()],[fresh,message+'. This page shows the facts as recorded instead.']);
});
await run('filter',async({p,open,find,focus})=>{
 await open(); await p.click('[data-filter=dry]');await find('E3');
 same('filtered experiment',[await p.locator('.experiment-row.selected').count(),await focus()],[1,'experiment:E3']);
});
await run('find-stale',async({p,open,change,key,idle})=>{
 await open();await p.fill('#find','C2');
 await p.click(key('question:Q2'));same('active question',await p.locator('#find-results .find-question').count(),0);
 await change(t=>{t.claims[1].headline='Revised claim.'});await p.click(key('claim:C2'));await idle();
 same('fresh claims',await p.textContent('#find-results .find-text'),'Revised claim.');
},t=>{t.questions.push({id:'Q2',title:'Other',text:'Why?'});t.claims[1].question='Q2'});
await run('exact-id',async({p,open,find,focus})=>{
 await open();await find('abcde');same('exact id',await focus(),'inspector');
 same('exact id selected',new URLSearchParams(new URL(p.url()).hash.slice(1)).get('select'),'fact:abcde');
 same('results include exact',await p.locator('[data-key="find:fact:abcde"]').count(),1);
}, t=>{for(let i=0;i<32;i++) t.facts.push({id:[...'abcde'].map((c,n)=>i&(1<<n)?c:c.toUpperCase()).join(''),subject:'S',kind:'statistical',text:'A fact',route:'lean',status:'open'})});
await run('empty-action',async({p,cli,exportPage,visibleError})=>{
 const action='success:EA';same('valid action',JSON.parse(cli('eval','--action',action)).mode,'recorded');
 await exportPage('#action=success%3AEA');same('empty-action',await visibleError(),null);
}, t=>t.experiments.push({...t.experiments[0],id:'EA',success:{R1:'assumed'}}));
await run('recover-pairs',async({p,w,idle,visibleError})=>{
 let intervened=false;
 await p.route('**/api/answer',async route=>{
 if(route.request().postDataJSON().details==='claim:C2'&&!intervened){intervened=true;await rm(fvtrace(['path'],w.project,w.env))}
 await route.continue()});
 const wait=p.waitForResponse(r=>r.status()===409);
 await p.goto(w.url);const msg=(await (await wait).json()).problem.message;await idle();
 same('pair 409',[await p.textContent('#analysis-title'),await visibleError()],['This analysis cannot be shown',msg]);
}, t=>t.exclusions=[{id:'X',subject:'S',between:['O2','O3'],status:'assumed',text:'Not together.',route:'human-ruling'}]);
await run('fallback-error',async({p,w,visibleError,idle})=>{
 await p.route('**/api/answer',async route=>{if(!route.request().postDataJSON().whatif)await rm(fvtrace(['path'],w.project,w.env));await route.continue()});
 const wait=p.waitForResponse(r=>r.status()===409);await p.goto(w.url+'&whatif=O2%3Dassumed');const msg=(await (await wait).json()).problem.message;await idle();
 same('failed fallback',await visibleError(),msg);
});
await run('focus',async({p,open,key,focus})=>{
 await open();let release, reached;const ready=new Promise(r=>reached=r);
 await p.route('**/api/answer',async route=>{await new Promise(r=>{release=r;reached()});await route.continue()});
 await p.click(key('claim:C2'));await ready;const ref=p.locator('#inspector '+key('ref:fact:F0')).first();await ref.focus();same('before',await focus(),'ref:fact:F0');
 release();await p.waitForSelector('#inspector[data-details=ready]');same('focus stays',await focus(),'ref:fact:F0');
},t=>{for(let i=0;i<300;i++) {t.facts.push({id:'F'+i,subject:'S',kind:'statistical',text:'A fact',route:'lean',status:'open'});t.claims[1].needs.push('F'+i)}});
await run('pairs-pending',async({w,p,idle,key})=>{
 let release, hits=0, ready, reached=new Promise(r=>ready=r);
 await p.route('**/api/answer',async r=>{if(r.request().postDataJSON().details==='claim:C2'&&++hits===1){const response=await r.fetch();await new Promise(r=>{release=r;ready()});await r.fulfill({response})}else await r.continue()});
 await p.goto(w.url);await reached;await p.click(key('switch:C3:M1'));await p.waitForSelector('#scenario.hypothetical');release();await idle();
 same('pair names after unrelated update',await p.locator('.circuit .exclusion-id').allTextContents(),['X']);
}, t=>t.exclusions=[{id:'X',subject:'S',between:['O2','O3'],status:'assumed',text:'Not together.',route:'human-ruling'}]);
await run('newer-action',async({p,open,key,idle,change,cli})=>{
 await open();await change(t=>t.analysis.title='Revision 2');
 let release,intercept=1,start,held=new Promise(r=>start=r),signal,sent=new Promise(r=>signal=r);
 await p.route('**/api/answer',async r=>{
 const d=r.request().postDataJSON();if(d.details==='experiment:E3'&&intercept--===1){const response=await r.fetch();same('view refreshed',response.status(),409);await new Promise(r=>{release=r;start()});return r.fulfill({response})}
 if(d.action){signal();await p.waitForResponse(r=>r.status()===409);await p.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))))}
 return r.continue()});
 await p.click(key('experiment:E3'));await held;await p.click(key('action:success:E3'));await sent;release();await idle();
 same('action after 409',new URLSearchParams(new URL(p.url()).hash.slice(1)).get('whatif'),'M1=checked');
});
await run('linked-experiment',async({p,open,key})=>{
 await open('&select=experiment%3AZ299');same('inspector',await p.textContent('#inspector .reference'),'Experiment Z299');
 same('linked experiment mounted',await p.locator('.experiment-row.selected '+key('experiment:Z299')).count(),1);
},t=>{for(let i=0;i<300;i++)t.experiments.push({...t.experiments[0],id:'Z'+String(i).padStart(3,'0'),effort:'months'})});
await run('prior-feedback',async({p,open,idle,visibleError,w})=>{
 await open();let reset,given;const seen=new Promise(r=>given=r);
 await p.route('**/api/answer',async r=>{if(!r.request().postDataJSON().whatif)await new Promise(r=>{reset=r;given()});await r.continue()});
 await p.evaluate(()=>location.hash='whatif=O2%3Dassumed');await seen;
 await p.click('[data-key="switch:C2:O3"]');reset();await idle();same('superseded feedback',await visibleError(),null);
});
await run('large-questions',async({p,w,idle})=>{
 const t=JSON.parse(await readFile(fvtrace(['path'],w.project,w.env),'utf8'));
 t.questions=Array.from({length:140000},(_,i)=>({id:'Q'+(i+1),title:'T',text:'Q'}));const json=JSON.stringify(t);console.log('question bytes',Buffer.byteLength(json));
 await writeFile(fvtrace(['path'],w.project,w.env),json);fvtrace(['check'],w.project,w.env);
 await p.addInitScript(()=>{Object.defineProperty(Error,Symbol.hasInstance,{value(v){if(this.name==='DecodeError'&&v?.name==='RangeError')globalThis.failure=v.stack;return Function.prototype[Symbol.hasInstance].call(this,v)}})});
 await p.goto(w.url);await p.waitForSelector('article.circuit,#error:not([hidden])',{timeout:120000});await idle();
 console.log('caught',await p.evaluate(()=>globalThis.failure?.split('\n').slice(0,5).map(l=>l.replace(/http:.*?\//g,'/'))));same('long questions',[await p.textContent('#error'),await p.locator('article.circuit').count()>0],['',true]);
});
await run('hot-path',async({p,w,idle})=>{
 await p.addInitScript(()=>{
 const native=Map.prototype[Symbol.iterator];globalThis.scans=0;
 Map.prototype[Symbol.iterator]=function(){if(this.size>0&&new Error().stack.includes('whatifSpec')&&new Error().stack.includes('askPairs'))globalThis.scans++;return native.call(this)};
 });
 await p.goto(w.url+'&whatif=O2%3Dchecked');await p.waitForSelector('[data-key="claim:C3"]');await idle();
 same('pair-free cards scan zero override maps',await p.evaluate(()=>globalThis.scans),0);
});
await run('failed-legacy',async({p,exportPage,visibleError})=>{
 await p.addInitScript(()=>Object.defineProperty(globalThis,'WebAssembly',{value:undefined}));
 await exportPage('#action=suppose%3AO2');await p.waitForSelector('#error:not([hidden])');
 same('legacy failure',await visibleError(),'This browser cannot run the what-ifs on this page, so it shows the facts as recorded.');
});
await run('valid-legacy',async({p,exportPage,visibleError})=>{
 await exportPage('#action=suppose%3AO2');same('valid action hash',new URL(p.url()).hash,'#whatif=O2%3Dchecked');same('valid action notice',await visibleError(),null);
});
await run('detail-sentence',async({p,open,key,idle,cli})=>{
 await open();await p.click(key('claim:C1'));await idle();const sentence=JSON.parse(cli('eval','--details','claim:C1')).sentence;
 same('conditional sentence returned by native details',sentence.startsWith('Assuming '),true);
 same('conditional sentence in claim details',(await p.textContent('#inspector')).includes(sentence),true);
});
}finally{await b.close()}
```

## Register

- `web/envelope.js:499`, `web/panels.js:369–425`, `.agent/spec.md:43,53`: `detail-sentence` found `PASS conditional sentence returned by native details actual true expected true` and `FAIL conditional sentence in claim details actual false expected true`. The inspector shows the exact claim and assumption ids, not `Assuming …`. I interpret “claim details” in Review as the details document (V-details), not a demand for new UI copy: GUI layout specifies the breakdown and ac76680 (previous F50) explicitly checked and discarded the sentence. Clarify the visible vs API wording if that is the intent.
- `web/app.js:838,853`: Find sends a fact to the inspector; `web.md:15` describes row focus without that exception. A fact can have several rows or none. I treated inspector focus for a fact as deliberate and scored F9 only for experiments with a designated row.
- `tests/e2e/responsive.spec.js:202,370`: the two old-reply checks use fixed delays after release. Waiting for delivery plus idle would remove the uncertainty on a loaded host; I did not demonstrate an actual escape here.
- `web/envelope.js:258–263,297–302`: the same four plan-result tokens appear twice; share the enumeration on next edit.

## Obstacles

- Initial *independent* docking check timed out at 90 s waiting for C2 (the second, lazy card on a phone), after all six shipped checks passed. Changed the probe to await C1, reproducing the intended red; control green. The first CDP exception observer returned no stack; the error-type observation hook in the saved probe captured it.
- No additional engines, manual visual sweep, exact reference timing or load-generation runs; bundled Chromium only. No security audit (MAIN). Individual lens decisions: no full JSON-schema claim for `decodeEnvelope` (structural check of what the page consumes); no mutation-coverage claim for browser code; F1 means a stale verdict on the GUI after the server has explicitly refused its premise, not an erroneous proof. Historical receipts cited as recorded evidence, not re-run as historical commits.

- First Playwright command ran past shell foreground limit while copying the 3.2 GB workspace; its original background job completed rc 0 (82 passed in 1.9 min, no skips) after priming. Build host lacks `rg` (one diagnostic filter: `bash: rg: command not found`); `tail` recovered the expected missing-CHROME launch failure. Local shell rejected backspace escape sequences and one malformed quotation; two rg patterns lost an opening-parenthesis escape. Relevant searches repeated with literal patterns. Large tool displays: re-read cut source ranges and kept source text via Read. No target file missing.

- Scope: M10 at `3a01d43` (all 11 files). Measurements (U-time, reference machine), full gate, campaigns and CI left to MAIN per brief. GUI = data (`units.md` U5/U8): example + structural checks, not Lean mutation campaigns. Chromium via `vf.sh`; shared loaded host, no threshold decisions on wall time.
- LSP `findReferences` returned zero on the declaration while `hover` at the call and `rg -n -F 'askPairs(c)' web/app.js` confirmed the declaration at 671 and the call at 1146; negative reference conclusions rest on scoped searches and direct reads, not the LSP result.
- The JS block extracted with the given awk command compared byte-equal to the run script before cleanup. Only this validator input remains. Local git diff and status clean at `3a01d43`; a final `vf.sh` sync verified the disposable JS and spec copies absent.

reviewer-18-DONE-1
