# reviewer-19 — M11 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-19-F2, reviewer-19-F3, reviewer-19-F4, reviewer-19-F5, reviewer-19-F6, reviewer-19-F7, reviewer-19-F9, reviewer-19-F10, reviewer-19-F11, reviewer-19-F12 | Reviewed circuit, panels, lazy, tour, index, CSS and palette end to end against envelope/engine, cache, app, DOM, lookups and gate callers. Browser, CLI and contrast witnesses below. |
| K | reviewer-19-F1 | Read all M11 definitions, signatures, DOM/CSS consumers, markers, observer lifetime, export bundle and template. Tree-wide search + previous F50/F55. |
| S | reviewer-19-F3, reviewer-19-F7, reviewer-19-F9, reviewer-19-F13, reviewer-19-F14 | Checked GUI copy and comments against rendering, tour targets, engine counts and optional outcomes. Kept the ruled key and evidence-bar wording (prior CLAIM-3 and CLAIM-4). |
| V | reviewer-19-F11, reviewer-19-F15 | Data tier: units.md:14,28,299 structural decoder + browser examples, not Lean theorem/mutation credit. Gate wiring and diff checked. Palette 3/3 and both normal probes fired. 15 selected gui.spec.js cases passed; CSS/JS positive controls fired; two silent regressions below. |
| L-web5 | pass | Creation and update through dom.js and element APIs. Gate js-lint, oxlint no-restricted-properties: six named property probes, six errors, rc 1. |
| L-web9 | reviewer-19-F11 | Palette code, all state pairs, linear-RGB Machado and WCAG tables read. Node 3/3; contrast + simulation probes 2/2; alpha plant false green. |
| L-web10 | reviewer-19-F3 | Stylesheet reviewed including hidden rules; gate js-lint stylelint planted #bad .bad .worse .bad: selector-max-id + selector-max-specificity, rc 2; separate real marker red. |
| L-web11 | reviewer-19-F8 | Read h/idButton/clickToOpen, card/row handlers and tabs. Claim drag + click checks pass; selection-guard plant fails e2e. Real desktop title drag failed. |
| L-web14 | reviewer-19-F14 | Gate e2e gui.spec.js:421 two-font cap-height + chip-height checks pass. A text-box:normal plant failed the test. Rule wording stale. |
| L-web15 | pass | Specifically web.md:26: e2e 30 tabs + 390px four-view width pass. Removed focus indicators and forced 1400px width in served stylesheet: both failed. Additional design-floor coverage issue under V. |
| L-web16 | reviewer-19-F2, reviewer-19-F10 | Read placement and compact selectors. Baseline tour walks pass; full-screen spot plant fails. Populated details, long scenario and late contact reds. |
| F: GUI = claim diagrams (labels, chips, key table, claim layout, details, tour, exclusions note, plain reasons) | reviewer-19-F2, reviewer-19-F3, reviewer-19-F4, reviewer-19-F5, reviewer-19-F6, reviewer-19-F7, reviewer-19-F8, reviewer-19-F9, reviewer-19-F10, reviewer-19-F12, reviewer-19-F13, reviewer-19-F16 | Synthetic study at both requested sizes; feature fixture in exclusion and plan probes: headline/exact wording, 8px chip spacing, key/statuses, asks, reasons, exclusions, E1 details, C2 plan, what-if + reset, text, keyboard tour. The findings affect seeing supporting conditions, available work, and guided navigation; no engine verdict changed. |

## Findings

### Reproduce the behavior findings

At 3a01d43 from the review worktree, use this one command for the browser cases and palette plant (the reduced-motion probe is separate). It extracts the exact batch below from this validator input and calls the build host. Each case starts a private served study through the existing harness (temporary FVTRACE_HOME, ephemeral port, shutdown); browser = bundled Playwright Chromium. The fixture edits affect temporary studies only. Report labels below refer to the output of this command (rc 1).

```bash
d=<work-tree>/.scratch/review/reviewer-19/verdicts.md
bash <work-tree>/.scratch/review/vf.sh reviewer-19 "$(sed -n '/^# M11-RED-START$/,/^# M11-RED-END$/p' "$d")"
```

```bash
# M11-RED-START
node --input-type=module <<'M11JS'
import { chromium } from '@playwright/test';
import { serveFvtrace, serveScale, fvtrace } from './tests/e2e/fvtrace-server.js';
import assert from 'node:assert/strict';
const b = await chromium.launch();
async function check(name, server, run, width=390, height=844) {
 const s = await server;
 const p = await b.newPage({viewport:{width,height}, reducedMotion:'reduce'});
 const l = q=>p.locator(q);
 const ready = ()=>l('#inspector[data-details=ready]').waitFor();
 try {
  await p.goto(s.url);
  await l('article.circuit').first().waitFor();
  await run(p,l,s,ready);
  console.log(name, 'PASS');
 } catch(e) {console.log(name, 'FAIL:', e.message.split('Call log:')[0].slice(0,700)); process.exitCode = 1}
 finally { await p.close(); await s.close() }
}
try {
await check('tour',serveFvtrace(),async(p,l,s,ready)=>{
  await l('[data-key="claim:C1"]').focus(); await l('[data-key="claim:C2"]').waitFor();
 await l('[data-key="claim:C2"]').click(); await ready();
 await l('#tour-start').click();
 for(let i=0;i<8;i++)await p.keyboard.press('ArrowRight');
 assert.equal(await l('#tour-title').innerText(),'Details');
 const a=await l('.tour-spot').boundingBox(), c=await l('.tour-card').boundingBox();
 console.log('spot bottom',a.y+a.height,'card top',c.y);
 assert.ok(a.y+a.height<=c.y,'card overlaps Details');
});
await check('sentinels',serveScale('deep',120),async(p,l)=>{
 const list=l('.conditions-list').first();
 for(let i=0;i<8;i++)await list.locator('.ref').last().focus();
 const rows=await list.locator('.lazy-end[hidden]').evaluateAll(els=>els.map(e=>[e.innerText,getComputedStyle(e).display,e.offsetHeight]));
 console.log('sentinels',rows, 'mounted',await list.locator('.ref').count());
 assert.equal(rows.length,2); assert.ok(rows.every(x=>x[2]===0),'hidden list ends have visible boxes');
});
await check('plan',serveFvtrace('fixture'),async(p,l,s,ready)=>{
 const {plan}=JSON.parse(fvtrace(['eval','--details','claim:C2'],s.project,s.env));
 console.log('engine plan',plan);
  await l('[data-key="claim:C1"]').focus(); await l('[data-key="claim:C2"]').waitFor();
 await l('[data-key="claim:C2"]').click(); await ready();
 const panel=await l('#inspector').innerText();
 console.log('panel',panel);
 assert.equal(plan.result,'noImprovement'); assert.ok(plan.alternatives.length);
 for(const a of plan.alternatives)assert.ok(panel.includes(a.experiment+' sets '+a.status),'missing '+a.need+' alternative '+a.experiment);
});
for(const result of ['tooLarge','inconsistent'])await check(result,serveFvtrace('fixture',t=>{if(result==='tooLarge')for(let i=0;i<21;i++)t.experiments.push({...t.experiments[0],id:'More'+i})}),async(p,l,s,ready)=>{
 const spec=result==='inconsistent'?'O4=assumed,O5=assumed':'';
 if(spec){await p.evaluate(x=>{location.hash='whatif='+encodeURIComponent(x)},spec);await l('.hypothetical').waitFor()}
 const {plan}=JSON.parse(fvtrace(['eval',...(spec?['--whatif',spec]:[]),'--details','claim:C2'],s.project,s.env));
 assert.equal(plan.result,result); assert.ok(plan.alternatives.length);
 await l('[data-key="claim:C1"]').focus(); await l('[data-key="claim:C2"]').click(); await ready();
 const panel=await l('#inspector').innerText();
 console.log(result,plan.alternatives.length,'alternatives, uncovered',plan.uncovered,'plan text:',panel.split('Plan').at(-1));
 assert.ok(panel.includes('E1 sets checked'),'missing E1 alternative');
});
await check('derivations',serveFvtrace('synthetic',t=>{
 for(let i=0;i<80;i++) {
  t.facts.push({...t.facts[0],id:'Y'+i});
  (t.exclusions??=[]).push({id:'X'+i,subject:'S',between:['O2','Y'+i],text:'Cannot both hold.',status:'proved',route:'lean',evidence:t.facts[0].evidence});
 }
}),async(p,l,s,ready)=>{
 const info=JSON.parse(fvtrace(['eval'],s.project,s.env));
 assert.equal(info.facts.find(f=>f.id==='O2').derivedFrom.length,80);
 await p.evaluate(()=>{location.hash='select=fact:O2'}); await ready();
 const result=await l('#inspector').evaluate(e=>[e.getBoundingClientRect().top>innerHeight,e.querySelectorAll('[data-key^="ref:fact:Y"]').length,e.querySelectorAll('.lazy-end:not([hidden])').length]);
 console.log('offscreen, witnesses, markers',result);
 assert.ok(result[0] && result[1]<=40 && result[2]>0,'offscreen witnesses not mounted lazily');
});
await check('focus',serveFvtrace(),async(p,l,s,ready)=>{
 const {promise,resolve}=Promise.withResolvers();
 await p.route('**/api/answer',async r=>{await promise; await r.continue()});
  await l('[data-key="claim:C1"]').focus(); await l('[data-key="claim:C2"]').waitFor();
 await l('[data-key="claim:C2"]').click();
 await l('#inspector[data-details=pending]').waitFor();
 await p.keyboard.press('Tab');
 const active=()=>p.evaluate(()=>[document.activeElement.tagName,document.activeElement.dataset.key]);
 const before=await active(); resolve(); await ready(); const after=await active();
 console.log('focus',before,after); assert.ok(before[1]); assert.deepEqual(after,before);
});
await check('record change',serveFvtrace('synthetic',t=>{t.facts[0].evidence.replay={command:['true'],failed:{date:'2026-10-31',reason:'exit 1'}}}),async(p,l,s)=>{
 const {writeFile}=await import('node:fs/promises');
 await writeFile(fvtrace(['path'],s.project,s.env),'{}');
  await l('[data-key="claim:C1"]').focus(); await l('[data-key="claim:C2"]').waitFor();
 await l('[data-key="claim:C2"]').click();
 await p.getByRole('heading',{name:'This analysis cannot be shown'}).waitFor();
 const stale=await l('#analysis-summary:visible, #review:visible, #replays:visible').allInnerTexts();
 console.log('after invalidation',stale); assert.deepEqual(stale,[]);
});
await check('question',serveFvtrace('synthetic',t=>{t.questions[0].title='Question about treatment effects'}),async(p,l)=>{
 const q=l('.question-tab').first(); await q.scrollIntoViewIfNeeded();
 const r=await q.evaluate(e=>{const range=document.createRange();range.selectNodeContents(e.firstChild);return range.getBoundingClientRect().toJSON()});
 await p.mouse.move(r.left+2,r.y+r.height/2);await p.mouse.down();await p.mouse.move(r.right-2,r.y+r.height/2,{steps:12});await p.mouse.up();
 const text=await p.evaluate(()=>getSelection().toString()); console.log('question selected text',JSON.stringify(text)); assert.ok(text.includes('treatment'),'title drag selects nothing');
},1280,900);
await check('wire',serveFvtrace(),async(p,l)=>{
 await l('[data-key="claim:C1"]').focus(); await l('[data-key="claim:C2"]').waitFor();
 const y=await l('[data-row="claim:C2"] .contacts > li').evaluateAll(els=>els.map(e=>e.getBoundingClientRect().y));
 console.log('contact and terminal y:',y); assert.equal(y.length,7); if(await l('[data-row="claim:C2"] .contacts').evaluate(e=>getComputedStyle(e).flexDirection)==='row')assert.equal(new Set(y).size,1);
},900,900);
await check('long what-if',serveScale('deep',120),async(p,l,s)=>{
 const spec=Array.from({length:120},(_,i)=>'F'+i+(i%2?'=proved':'=assumed')).join(',');
 await p.evaluate(x=>{location.hash='whatif='+encodeURIComponent(x)},spec);
 await l('.hypothetical').waitFor();
 await l('#tour-start').click();
 for(let i=0;i<15 && await l('#tour-title').innerText()!=='Real or supposed';i++)await p.keyboard.press('ArrowRight');
 assert.equal(await l('#tour-title').innerText(),'Real or supposed');
 const a=await l('.tour-spot').boundingBox(), c=await l('.tour-card').boundingBox();
 console.log('scenario spot bottom',a.y+a.height,'card top',c.y);
 assert.ok(a.y+a.height<=c.y,'card overlaps what-if');
});
await check('ask-step',serveFvtrace('synthetic',t=>{
 t.claims.length=1;t.waivers=[];
 const claim=t.claims[0];
 t.facts.find(f=>f.id==='EN1').status='open';
 for(let i=0;i<60;i++){
  t.facts.push({id:'Z'+i,kind:'statistical',subject:'S',text:'An assumption.',route:'human-ruling',status:'assumed'});
  claim.needs.push('Z'+i);
 }
}),async(p,l,s)=>{
 const info=JSON.parse(fvtrace(['eval'],s.project,s.env));
 assert.ok(info.actions.some(a=>a.id==='suppose:EN1'));
 await l('#tour-start').click();
 const titles=[];
 for(let i=0;i<17;i++){
   const t=await l('#tour-title').innerText();titles.push(t);
   if(t==='End of the tour')break;
   await p.keyboard.press('ArrowRight');
 }
 await p.keyboard.press('Escape');
 for(let i=0;i<3;i++)await l('.contact button.switch').last().focus();
 assert.equal(await l('[data-key="switch:C1:EN1"]').getAttribute('aria-label'),'Suppose EN1 proved');
 console.log('tour titles',titles);
 assert.ok(titles.includes('Ask “what if?”'),'tour omitted available what-if');
});
await check('meaning',serveFvtrace('fixture'),async(p,l)=>{
 await p.evaluate(()=>{location.hash='whatif=O4%3Dassumed%2CO5%3Dassumed'});
 await l('.hypothetical').waitFor();
 const chip=l('.tag-soft.cannot').first();
 const wash=await chip.evaluate(e=>getComputedStyle(e).backgroundColor);
 console.log('cannot chip background',wash,'exclusion',await l('.conditions-why').first().innerText());
 assert.notEqual(wash,'rgba(0, 0, 0, 0)');
});
await check('retained pairs',serveFvtrace('fixture',t=>{t.claims[0].needs.push('O4','O5')}),async(p,l,s)=>{
 const {incompatible}=JSON.parse(fvtrace(['eval','--whatif','O2=checked','--details','claim:C1'],s.project,s.env));
 assert.deepEqual(incompatible,['X1']);
 await p.goto('about:blank');
 const gate=Promise.withResolvers(), held=Promise.withResolvers(), calls=[];
 await p.route('**/api/answer',async r=>{
   const req=r.request().postDataJSON();
   if(req.details!=='claim:C1')return r.continue();
   calls.push(req.whatif);
   if(calls.length>1)return r.continue();
   const response=await r.fetch(); held.resolve(); await gate.promise; await r.fulfill({response});
 });
 await p.goto(s.url); await l('[data-key="claim:C2"]').focus();
 const c=l('[data-row="claim:C1"]'); await c.waitFor(); await held.promise;
 await c.evaluate(el=>el.dataset.retained='yes');
 await l('[data-key="switch:C2:O2"]').click(); await l('.hypothetical').waitFor();
 gate.resolve(); await p.waitForFunction(()=>!document.body.hasAttribute('aria-busy'));
 const after=await c.locator('.exclusion-id').allTextContents();
 console.log('pair request specs',calls,'kept',await c.getAttribute('data-retained'),'wanted',incompatible,'shown',after);
 assert.deepEqual(after,incompatible);
},1280,900);
} finally {await b.close()}
M11JS
rc=$?
tmp=$(mktemp -d) || exit 2
trap 'rm -rf "$tmp"' EXIT
sed 's/--ink: #23354a;/--ink: #23354a00;/' web/style.css >"$tmp/transparent.css"
grep -F -- '--ink: #23354a00;' "$tmp/transparent.css" || exit 2
if FVTRACE_PALETTE_CSS="$tmp/transparent.css" node --test tests/palette/; then
 echo 'FAIL: palette accepted transparent ink'; rc=1
fi
exit "$rc"
# M11-RED-END
```

### reviewer-19-F1 · minor · Dormant presentation hooks

`web/panels.js:449` exports `kindTag`; its only calls are internal, lines 464 + 547. The wrapper at `web/panels.js:54` carries an unused `refs` class. K / late.md Review: remove unused exports and CSS hooks. Prior review F55 + F50 retired a different inert class (feed) and other dead code. On 3a01d43, expected positive control = 4 matches (one class, definition + two calls), then no external consumer:

```bash
rg -n --hidden '"refs"|\bkindTag\b' web/panels.js; echo positive=$?
rg -n --hidden '"refs"|\bkindTag\b' --glob '!web/panels.js' --glob '!**/.git/**' .; echo rest=$?
rg -n --hidden '[.]refs\b' web tests tools .github; echo class=$?
```

Observed 54, 449, 464, 547; positive=0, rest=1, class=1, no matches outside the defining file. The unfiltered `.refs` search over Fvtrace* + Tests also matches Lean's unrelated WF-refs; no markup use. Remove the export keyword and class, keeping the function + wrapper.

### reviewer-19-F2 · minor · The docked tour covers the selected claim or a long what-if

`web/tour.js:121` + `:111`, `:289-293`, `:340-345`. Neither Details nor Real or supposed supplies a compact target. The phone keeps a minimum 200 px card even when less space remains. L-web16 (`.claude/rules/web.md:27`) requires a clear spotlight and a compact target for a tall step. Prior F25 fixed this only for contacts; opening C2 or E1 before the tour is new evidence.

Batch `tour` (390×844, selected C2, synthetic example, step 9, reduced motion): `spot bottom 944.421875 card top 632`, `tour FAIL: card overlaps Details`. Both rectangles share x space. The screenshot shows the card over the plan. `long what-if` (deep, n=120): `scenario spot bottom 923.1875 card top 632`, `long what-if FAIL: card overlaps what-if`. In both cases the spotlight must end at or above the card.

Fix: Apply a compact fallback to every tall target, including the visible title or lead of these sections, then test already-populated panels.

### reviewer-19-F3 · minor · A finished list still tells the reader to keep scrolling

`web/style.css:1399` sets `display: grid` on all condition-list items. That includes the `.lazy-end` elements hidden by `web/lazy.js:246-252`. The browser renders their obsolete count anyway, in the first 30 px grid column. `.moves li` (`web/style.css:923`) also overrides the native hidden display. L-web10 (`web.md:21`), Decisions GUI responsiveness: end messages name real remaining rows only. Previous L-web10 pass did not exercise the last row of a nested list.

Batch `sentinels` (deep 120, keyboard mount to the end): `mounted 61` but the hidden lower marker has `[ 'Showing 60 of 61 facts. More appear as you scroll.', 'grid', 309 ]`, `sentinels FAIL: hidden list ends have visible boxes`. Expected zero height for each hidden end. In the phone screenshot this stale count is a column of broken words.

Fix: Exclude `.lazy-end` from item display rules or give hidden markers an explicit display rule. Keep a visible marker full-width and verify after the last mount.

### reviewer-19-F4 · major · A claim with no improving plan loses its per-fact alternatives

`web/panels.js:354-365`. Only `planned` renders `alternatives`; `noImprovement` drops them and the two other negative results drop uncovered facts too. No complete improvement is not the same as no experiment for an individual gap. Decisions Plans: “alternatives per fact + remaining premises listed”; `kernel.md:105,122` every result carries coverage; `web.md:13` shows the engine’s lists when ready. `Fvtrace/Evaluate.lean:30-43` emits them, `web/envelope.js:276-284` decodes them. This finding is about the GUI; text `plan` has the same branch split at `Fvtrace/Cli.lean:873-883`.

Batch `plan` on unmodified `fixture` C2: `result: 'noImprovement'`, `alternatives: [ { need: 'O2', experiment: 'E1', status: 'checked' } ]` from `eval --details claim:C2`. Ready inspector shows “No set of suggested experiments raises this claim.” and the EN2 and O3 notes only. `plan FAIL: missing O2 alternative E1`. Also `tooLarge 22 alternatives, uncovered [ 'O3', 'EN2' ]`, `tooLarge FAIL: missing E1 alternative`; `inconsistent 1 alternatives, uncovered [ 'O3', 'EN2' ]`, `inconsistent FAIL: missing E1 alternative`. Each shows only the negative-plan message.

Fix: Render coverage for each result separately from the optimal-plan action. Keep individual alternatives distinct from coherent plans.

### reviewer-19-F5 · minor · Violation witnesses bypass the long-list mechanism

`web/panels.js:185` builds every `derivedFrom` link at once via `flatMap`, with no `listOf`, position, size or end marker. U-long, U-access, `web.md:15`: nested long lists start with 40 entries. F26 repaired the analogous work-row list, not this fact detail.

Batch `derivations`: the pinned synthetic variant has 80 verified witnesses in `eval`. `offscreen, witnesses, markers [ true, 80, 0 ]`, `derivations FAIL: offscreen witnesses not mounted lazily`. Expected at most the initial 40 plus an end marker offscreen.

Fix: Use the existing inline list helper, keyed by exclusion, preserving all witness references and separators.

### reviewer-19-F6 · minor · A details reply discards keyboard focus

`web/app.js:755,1219` replaces every inspector child when the reply arrives, including already-focused summary references made at `web/panels.js:391`. U-access (`kernel.md:170`): focus stays on its item across re-renders. Earlier F45 and R1-F2 kept focus on board cards and contacts, not inside this panel.

Batch `focus`: hold the real C2 detail reply, Tab to O1, then release it. `focus [ 'BUTTON', 'ref:fact:O1' ] [ 'BODY', undefined ]`, `focus FAIL: Expected values to be strictly deep-equal`. The same reference still exists in the same summary after the response.

Fix: Keep the summary node or restore focus in the same panel and list by item key when a pending response becomes ready.

### reviewer-19-F7 · minor · Replay links survive when the record becomes unreadable

`web/style.css:1590-1600` and `web/app.js:548-553` hide the board, tour and inspector but leave the previous analysis summary, review and replay links visible. The instruction to open a fact now points into the hidden inspector. `web.md:14`: the record problem replaces the view; the stylesheet promises “the title + the reason stay”. Prior F27 fixed only the active tour.

Batch `record change`: load a pinned example with a failed replay, then replace its temporary trace with `{}` and select C2. After “This analysis cannot be shown”, `record change FAIL: Expected values to be strictly deep-equal`: expected `[]`, actual still includes `Not reviewed yet.` and `O1's check was run again and failed. Open O1 to see when and why.`

Fix: Hide old per-analysis text and the replay bar in the unavailable state, restore them with the next valid envelope.

### reviewer-19-F8 · minor · The scientific question title cannot be copied

`web/app.js:1081-1101`, desktop nav in `web/index.html:55`. The page puts `q.title` in the button itself. L-web11 (`web.md:22`): “no sentence, title or fact text inside a `<button>`”. Prior F74 exercised the claim-head selection guard, not question titles. V20 applies to counts in the phone selector, not to copying a desktop question title.

Batch `question`: drag across “Question about treatment effects” at 1280×900. `question selected text ""`, `question FAIL: title drag selects nothing`. The existing claim-head drag and active-selection tests passed. This is the question title from the trace, not the separate, selectable question text.

Fix: Use a selectable title with a dedicated accessible activation control, or explicitly narrow the rule if tab titles are meant to be exempt.

### reviewer-19-F9 · minor · A tablet-width claim diagram disconnects the terminal

`web/style.css:743-755` wraps a short diagram according to viewport width, not available card width; the terminal has no row-to-row connection. The comment `rg -Fn 'the wire runs through every contact into the lamp' web/style.css` at :603 and `web/circuit.js:1-2` specify one connected series. Design floor: responsive layout. Prior F55 consolidated CSS but compared 1280 and 390, not an intermediate width.

Batch `wire`: 900×900, synthetic C2. The six contacts have y=1674.828125; the terminal alone has y=1765.40625. `wire FAIL: Expected values to be strictly equal: 2 !== 1`. The absolute scroll offset can vary. The captured image shows the short end stroke stranded at the far left of the next line. In a horizontal diagram with only horizontal strokes every contact and the terminal need the same line.

Fix: Base the horizontal form on available space; switch to the connected vertical form before a row wraps.

### reviewer-19-F10 · minor · The tour can omit its only available what-if

`web/tour.js:101,189-194,223` builds the step list from mounted elements alone, once. A long diagram can have no enabled contact in its first 40 even though a later fact has an action. Decisions GUI Guided tour requires a what-if step with a spotlight. Earlier V16 fixed targeting an inert symbol, not omitting an available step.

Batch `ask-step`: one claim with its only enabled contact late in the list. The engine offers `suppose:EN1`, and keyboard mounting confirms “Suppose EN1 proved”. The step sequence runs from `The facts it needs` directly to `Real or supposed`: `ask-step FAIL: tour omitted available what-if`.

Fix: Discover eligible targets from the view data and mount the relevant contact before spotlighting it, without eagerly mounting the entire board.

### reviewer-19-F11 · major · Transparent ink passes every palette check

`tests/palette/palette.test.mjs:14-24`: the regex reads only the first 3–6 lowercase hex digits and does not require the end of the value. It reads valid `#23354a00` as opaque `#23354a`. L-web9 (`web.md:20`), design floor and V: a text contrast check must catch less than 4.5:1. Alpha zero leaves the underlying paper unchanged, ratio 1:1. Prior F68 fixed Machado’s input color space; this is an extraction defect, not simulation.

Batch palette tail: `--ink: #23354a00;`, `tests 3`, `pass 3`, `fail 0`, `FAIL: palette accepted transparent ink`. Original CSS 3/3, existing contrast and simulation probes both fired. This is a false pass on the plant, not a claim that the current opaque shades fail contrast or that every other gate would accept the plant.

Fix: Parse complete color values; reject unhandled alpha or composite before measuring. Add an alpha-zero rejection probe.

### reviewer-19-F12 · major · A retained claim can lose its exclusion explanation permanently

`web/app.js:630-632,671-691,1145-1147` × `web/lazy.js:118` × `web/circuit.js:223,281`. A new evaluation clears the pending-pair state and correctly drops the stale reply. The new request, however, starts only in `make`. An unchanged mounted claim with its old request still pending has the same signature (`pairs=[]`), so `make` never runs. The card still shows Claim not possible, without the excluded pair explaining why. Decisions Envelope lists on request + GUI Exclusions. Prior R1-F4 required dropping stale answers; its test changes C’s own inputs. Here another claim changes while C1 stays identical.

Batch `retained pairs`: the fixture adds O4 and O5 to C1. Hold the real C1 detail reply, suppose O2 on C2, release, wait for idle. `pair request specs [ '' ] kept yes wanted [ 'X1' ] shown []`, `retained pairs FAIL: Expected values to be strictly deep-equal`. `eval --whatif O2=checked --details claim:C1` still lists X1.

Fix: Request missing pairs for every mounted claim of each adopted view, independently of whether the row was newly created. Keep generation checks and deduplication.

### reviewer-19-F13 · minor · The tour promises information and actions that experiment cards lack

`web/tour.js:147`. S: a reader is told the cards identify the claims and that both outcomes can be supposed for every experiment. `web/panels.js:528-556` cards show counts, not claim identities. The details show effects; `:492-499` adds failure only for a non-empty failure set (V-env actions). E2 in `tests/fixtures/synthetic.trace.json:185-200` has a success and no failure.

Text anchors: `rg -Fn -e 'Each card says which claims' -e 'Select one to suppose either outcome.' web/tour.js` → :147. `rg -Fn -e 'e.failure.length' -e 'count(e.lights' web/panels.js` → :492, :530. Earlier F72 corrected the key-count step only.

Fix: Say that cards summarize effects. Select one for details and to try the outcomes it lists.

### reviewer-19-F14 · minor · The font rule names the wrong last fallback

`.claude/rules/web.md:25`. L-web14 requires live rule text. F74 added the two-font check; the current declaration does not end at system-ui.

Text: `rg -Fn 'the stack ends in' .claude/rules/web.md` → :25, “the stack ends in `system-ui`”; `rg -Fn 'font-family:' web/style.css` → :20, `font-family: "Segoe UI", system-ui, Arial, sans-serif;`. The alignment test itself passed unmodified and failed with cap trim removed.

Fix: Describe system-ui as a platform-dependent member of the stack, not as the last entry.

### reviewer-19-F15 · minor · The reduced-motion gate cannot see the working spinner

`tests/e2e/gui.spec.js:495-505`: it inspects element styles, never `::before`. The spinner is the animation at `web/style.css:104-112`. The current reduced-motion override at `:1580-1587` disables it correctly; the defect is a silent planted regression. V, design floor, kernel U-busy, late.md Engineering. F69 covered focus and phone width, not this animation.

Isolated rerun, rc 1. A temporary copy runs the gate test with Working visible. First plant (element transition): `spinner none`, `Expected: 0`, `Received: 1`, `1 failed`. Second plant (only spinner): `spinner spin`, `1 passed`, `FAIL: spinner animation plant passed`. Expected a test failure also on the second run.

```bash
d=<work-tree>/.scratch/review/reviewer-19/verdicts.md
bash <work-tree>/.scratch/review/vf.sh reviewer-19 "$(sed -n '/^# MOTION-START$/,/^# MOTION-END$/p' "$d")"
```

```bash
# MOTION-START
set -eu
export PATH="$PWD/node_modules/.bin:$PATH"
tmp=$(mktemp -d)
spec=$(mktemp tests/e2e/probeM11XXXXXX.spec.js)
trap 'rm -f "$spec"; rm -rf "$tmp"' EXIT
for kind in top spinner; do
  PLANT="$kind" node --input-type=module >"$spec" <<'PLANT'
import {readFileSync} from 'node:fs';
const css=process.env.PLANT==='top'?'.top {transition: opacity 1s !important;}':'.working::before {animation: spin .8s linear infinite !important;}';
const change=
 'await context.route("**/style.css", async route=>{const res=await route.fetch();await route.fulfill({response:res,body:(await res.text())+" '+css+'"})});';
const text=readFileSync('tests/e2e/gui.spec.js','utf8');
const anchor='const context = await browser.newContext({ reducedMotion: "reduce" });';
if(!text.includes(anchor))throw Error('missing context');
console.log(text.replace(anchor,anchor+' '+change).replace('const moving = await page.evaluate(', 'await page.evaluate(()=>{document.querySelector("#working").hidden=false});const moving = await page.evaluate(').replace('expect(moving).toBe(0);',
 'console.log("spinner", await page.evaluate(()=>{const el=document.querySelector("#working");return getComputedStyle(el,"::before").animationName}));expect(moving).toBe(0);'));
PLANT
  node --check "$spec" || exit 2
  if playwright test "$spec" --reporter=list --output "$tmp/$kind" -g 'reduced motion: no transition' ; then
    echo "FAIL: $kind animation plant passed"; exit 1
  fi
done
# MOTION-END
```

Fix: Check the visible Working pseudo-element under reduced motion too. Use a positive control that it does animate without the preference.

### reviewer-19-F16 · minor · The Claim not possible chip has no state wash

`web/style.css:567-590`. Decisions GUI requires each verdict chip outlined in its state color on its wash. Three variants set a background. The fourth has only its ink-colored border and text over the unmodified white panel. Prior review reviewer-46 row 7 reported a state wash on the synthetic cards; the recorded synthetic three do not include this state.

Batch `meaning`, a real conflicting what-if on the feature fixture: `cannot chip background rgba(0, 0, 0, 0)`, `meaning FAIL: Expected "actual" to be strictly unequal to: 'rgba(0, 0, 0, 0)'`. I read “on its wash” as a visible state background, not an uncolored panel. No particular shade is specified.

Fix: Assign an ink wash to `.tag-soft.cannot`, using a contrast-checked surface.

## Register

- `web/panels.js:31-36` and `web/circuit.js:14-17` restate the same handler fields. Consider composing the wider handler type from the narrower one when either next changes. The two modules intentionally need different subsets.
- `web/panels.js:412-418`: the claim panel repeats “Not needed” as a heading and again at the start of each waiver. The latter is ruled wording; removing the heading is a readability option, not a behavior fix.

## Obstacles

- Scope: M11 data tier. Read the seven target files at 3a01d43. No web/ delta from a476cf0; the palette test diff renames the three tests. Review all M11 code against current contracts, with M10 callers and the changed GUI tests. Baseline suites, CI, scale timing and campaigns belong to MAIN, not this run.
- vf.sh primer backgrounded; the task finished rc 0 (palette 3/3, both planted probes fired). Several local search strings were rejected for JS backspace escapes; one rg expression had an unclosed class. Reran with literal strings or simpler alternatives. Initial .probe directory absent as expected. Some large tool displays clipped; used cached full reads + narrower numbered ranges for M11.
- First 390px script waited 30 s for unmounted C2 (views, tour and focus). Per the phone test and lazy-list code, focus C1 first to mount the next row. These paths then ran. A first long scenario attempted proved on human-ruling facts and never entered what-if; corrected to assumed on the even ids. No timeout is a finding.
- The first temporary reduced-motion spec had an unterminated string (no tests ran); corrected quoting, added node --check, and verified the positive failure and silent spinner case separately.
- Browser coverage: bundled headless Chromium on vflab, real served temporary studies. Copied and inspected all 15 PNGs in `screens/review19shots/` and `screens2/review19more/` beside this input: desktop 1280×900 and phone 390×844 intro, C2 diagram and details, selected text what-if, key tour and populated E1 details tour; phone C2 details tour and deep markers; 900×900 split wire. The main views fit at both requested widths. The recorded diagram is legible, and the phone stacks the key. F2, F3 and F9 identify visible defects. Supplemental 64-character fact id at 390px: scroll width 390. The parent width of the lazy marker alone passed, but the count text, measured separately by its rendered box and read in the screenshot, still wraps into the first grid column.
- Commands scoped by the brief: `node --test tests/palette/`, `bash tools/gate-probe.sh palette`, `playwright test tests/e2e/gui.spec.js --workers=2 -g 'no tour card covers|every tour card docks|sideways|focus ring|centers on its words|a click ending|a claim.s words select|reduced motion|a conflicting what-if|a plan names|a claim that needs both|the recorded view shows|details: a fact|the tour walks|plain click opens'` (15 passed, rc 0). Positive controls: transient spec with Playwright response overrides, matching existing gate assertions. Removed cap trim → “symbol vs capitals”; removed click guard → `#q=Q1&select=claim%3AC1`; suppressed focus → Take the tour among bare buttons; forced 1400px body → all four phone views +1010px; full-viewport spotlight → both sizes reported overlaps, rc 1. Planted diagnostics were filtered; reran the font, width and click subset for causes omitted by the first output cap. The live script status above is separate from wrapper rc values where a later command succeeded.
- Coverage limits and choices: served Chromium only; did not separately drive the exported Worker, run axe or a full e2e suite, other browsers or device hardware. Inspected embed and export source for the shared GUI. No claim about every font, input size, timing envelope, or whole-gate outcome. K, S, C, V, L and F read against the corresponding seeded rows; looked for rulings in both requested review and maintain archive globs. Prior decisions retained for the key and evidence-bar wording. F4 treats coverage as a separate list even when there is no optimal plan. F8 reads the title rule literally. F16 treats a state wash as distinct from the plain panel. These are review readings, not new design decisions. No source unavailable.
- Final check: reran the extracted M11 batch, rc 1 with 14 named browser assertion failures and the transparent-ink false pass. The separate visible-spinner probe returned rc 1 as documented. Temporary spec files were removed; the frozen local worktree remains clean at 3a01d43.

reviewer-19-DONE-1
