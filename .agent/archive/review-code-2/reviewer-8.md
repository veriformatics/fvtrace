# reviewer-8 — M4 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-8-F4, reviewer-8-F5, reviewer-8-F7, reviewer-8-F8, reviewer-8-F9, reviewer-8-F13 | Read M4, callers and consumers. Exercised receipt binding, CLI replay, history, real HTTP and browser refreshes. |
| K | reviewer-8-F1 | Read production and test helpers, use sites and cache paths; matched repeated branches and assertions. |
| S | reviewer-8-F2, reviewer-8-F3, reviewer-8-F6, reviewer-8-F10 | Compared comments, user-facing texts, guidance and evidence claims with tests, observed behavior and kernel contracts. |
| V | reviewer-8-F2, reviewer-8-F11, reviewer-8-F12 | Traced native, interpreted, fuzz and browser wiring, diff and recorded mutation credit. Corrupted batch payloads in an isolated test input; missing generated/wording checks. |
| L-lean11 | reviewer-8-F10 | Lean 4.37: checked signatures, a deprecated String.mk use under warningAsError, five declaration names, early nested action (counter became 1 despite false left side), M4 layout via compiled imports. |
| L-server1 | reviewer-8-F5, reviewer-8-F9 | Assets 36/36; an extra web module causes 35/36. Verified answer route, record messages and stale-view precedence with live requests. |
| L-server2 | pass | Native Server.nativeTests: directory in place of cache, planted I/O fault → 500 io. Live missing/unreadable/invalid → 409 with recovery. |
| L-server3 | pass | Order and codes only. Pure native method, host, route, content type and refusal cases plus prebind 405, 421 and real 413 tests. |
| L-server4 | pass | Cli.serveLoopback + bindHint; simulated v6 conflicts in bindTests, busy real sockets and no-interface cases in CliStore.serveTests, --port 0 in browser runs. |
| L-server5 | pass | Read browserOpener, openBrowser, serveCmd, smoke flags and serve-link helper; real --port 0 --no-browser and --token-file with the proxy suite. |
| L-server6 | pass | app.js takeToken before readHash, answerOf sequencing and cleanup; proxy.spec.js credential ordering, storage and subpath checks green. |
| L-server7 | reviewer-8-F3, reviewer-8-F11 | Matched documented strings on live GET / and framing exception in the real 413 test. Gate does not assert handler wording. |
| L-server8 | pass | Traced Cli.serveCmd publication and Server.handler. A Lean fixture passed an empty then populated host list: GET / 421 → 200, wrong method 405 before binding. |
| L-server9 | pass | Read fixture, helper, gate ordering and teardown; close used on browser cases. Forced normal worker exit without close → listener refused and no temp fixture folder. |
| F: Evidence binding + replay | reviewer-8-F4, reviewer-8-F7, reviewer-8-F13 | Reviewed pin → changed verifier output → notice, strict failure and unchanged judgments → passing replay, same envelope and four log events. Root-project and log edge cases red. |
| F: Review | pass | Real review: notice-only changes preserve review; a new headline stales only review; claim text also stales the entailment. Verified hypothetical labels and native review tests. |
| F: GUI access | pass | Native decisions and real proxy plus network readers; all three record problem texts verified on shared and local modes. |
| F: Envelope lists | reviewer-8-F8, reviewer-8-F9 | Verified counts, moved lists, title vs creator id and CLI sentences; Chromium reproduced two missing-pair paths. |
| F: Batch path | pass | Four CLI scenarios (recorded, override, plan, stacked action) × 14 items: exact item order and payload equal standalone details; envelope equal eval; incompatible flags exit 2. |

Target: `<reviewer-8-tree>` (all source paths below relative to that root). All program runs via `bash <work-tree>/.scratch/review/vf.sh reviewer-8 CMD`. C, K, S, V each cover M4 production, Lean tests and e2e, including the seven changed files since `a476cf0`. L-access/header scope = order, status codes and wording only.

## Checks

- Read all 18 M4 files and the complete M4 diff vs `a476cf0`; traced CLI, store, model, encoder, browser, test and host-runner seams. Checked earlier review and maintenance ledgers for each issue.
- Shared host, frozen binaries: `.lake/build/bin/fvtrace-tests` 1994/1994 (1,693,628 differential comparisons), `pnpm exec playwright test tests/e2e/proxy.spec.js --workers=1` 3/3, `access.spec.js -g "declared body"` 1/1, `gui.spec.js -g "replay notices|details follow the evidence|claims and facts with errors|no claims and facts yet"` 6/6. Scope of access tests limited to order, codes and wording.
- Independent control cases: repeated envelope and a stacked detail agree with CLI JSON; a changed notice alone, or evidence alone, invalidates the served view. Cache recovered after each missing, unreadable or malformed trace. Two nested reuses of a must-verify fact on empirical routes both top out at tested, neither is closable. SIGTERM of a verifier gave exit 143; malformed log line gave rc 1. Compiled C confirms the server cache hit bypasses envelope printing and Snapshot.current captures the index, not the old engine.
- No tracked edits or source rebuild. Standalone controls ran via the target compiler or test executable. The red commands below reproduce individual cases; they ran in batches with a distinct rc per case. Native and proxy checks, the 413 test, three notice cases, the live evidence edit and two local problem cases passed before the added probes. Each shell block also passed `bash -n`.
- V history: prior `review-maintain-code-review.md` V-mutation, `units.md` mutation credit (Snapshot 5/5), `eb07121` server copy hand-mutants, `75b3b00` tightened missing-program expectations and `1fa9643` reuse-chain changes. These are recorded results, not new mutation runs. The gate invokes `Tests.all` via `lake test`, `Tests.pure` separately, and Playwright after `lean-build`. No M4 skip/xfail newly introduced in the diff.

## Findings

### reviewer-8-F1 · minor · Duplicate server checks and matching branches

`late.md` Review, Cleanup: merge near-duplicates; compute shared state once. In `Tests/Server.lean:108-113` both checks execute the exact same POST decision with the same host and expectation (`rg -Fn '(host := some "evil.example:8718")))).1 421' Tests/Server.lean` matches 110 and 113). Lines 32–37 and 43–48 decode the same problem object twice, differing only in the requested field (`rg -Fn 'some (.obj [("problem", .obj ps)])' Tests/Server.lean`). Prior review F49 merged a duplicate problem decoder; `eb07121` added a second one for the message. Production: `Fvtrace/Server.lean:176-178` and `:179-181` duplicate fresh decode/prepare and clearing on failure (`rg -Fn '| .ok tr => pure (tr, ← Session.prepare tr)' Fvtrace/Server.lean` → 177, 180).

Fix: exercise a different case with the second assertion; extract a parameterized field decoder and a single cache-miss arm.

### reviewer-8-F2 · minor · Property-test audit claims more than the named tests check

`.agent/contracts/units.md:287-289,293-294`; S and V, `late.md` Tests and Verification integrity. Exact `rg -Fn` anchors in this file:

- `each covered field's rewording stales`: `Tests/Receipt.lean:92-104` mutates a fact and need, claim text and an exclusion endpoint. `Tests/Fields.lean:61-71,131-145` covers restating claims and display fields. Neither attempts to reword the source of an instantiation, although `Fvtrace/Receipt.lean:50-53` explicitly includes that source. Positive control: `rg -Fc 'statement-changed' Tests/Receipt.lean Tests/Fields.lean` expects 4 and 1; `rg -in 'instantiat' Tests/Receipt.lean Tests/Fields.lean` has no match (rc 1).
- `file-system states (changed, missing, symlink escape, unreadable) enumerated`: `Tests/Receipt.lean:71-91` exercises a directory and a dangling link; the unreadable paths in `Tests/CliStore.lean:39,375-376` are traces, not regular artifacts that metadata can inspect but the process cannot read.
- `Tests/Replay 227 lines, Tests/Notices 644 lines`: `wc -l Tests/{Replay,Notices}.lean` → 233, 642.
- `Tests/Differential` `arbitraryOverrides` (293): the generator at `Tests/Differential.lean:356` returns already constructed overrides, not parser inputs. Calls at 516, 530, 586, 605 feed engine comparisons; there is no parser call (`rg -nF arbitraryOverrides Tests/Differential.lean` → 5 expected references; `rg -nF Overrides.parse Tests/Differential.lean` → rc 1). `Tests/Engine.lean:124-135` covers examples, not a generated first-refusal/normalization oracle.
- `each answer byte-compared`: `Tests/Server.lean:161-217` compares CLI bytes for successes and an edited trace. It does not even create an unreadable trace; `nativeTests` at 229, 266–272 checks status/problem kind for errors, not bytes.

Fix: exercise the missing field and file states, generate parser inputs against an independent refusal/normalization oracle, and compare each promised cache transition to a fresh answer. State exactly which states and oracles run; omit the unstable source line counts.

### reviewer-8-F3 · minor · Current module comments still describe superseded interfaces

S, `late.md` Review (claims vs code). Exact `rg -Fn` anchors:

- `Fvtrace/Server.lean:15,63`: `the run's random token` omits `Fvtrace/Cli.lean:1140-1152` file mode. `Headers every response carries.` conflicts with `.claude/rules/server.md:13,19` and `tests/e2e/access.spec.js:122-160`: the framing 413 precedes the handler. F19 of the prior code review explicitly settled this exception.
- `Fvtrace/Evaluate.lean:71`: `notice-free envelope keeps its v1 bytes`; its tag at 257 is `fvtrace.evaluation/2`. `kernel.md:117-119,127` lists the v1 → v2 member changes, which do not depend on notices.
- `Fvtrace/Snapshot.lean:7` names `E-snap, E-eval`. `.agent/contracts/kernel.md:151` names `Snapshot.ofLoaded`. The request clause is now `E-request` (152); the function is `Fvtrace/Export.lean:131`, `def snapshot (l`, used at 188. Positive controls: one each `rg -Fn -- '- E-request a request' .agent/contracts/kernel.md` and `rg -Fn 'def snapshot (l' Fvtrace/Export.lean`; `rg -Fn E-eval .agent/contracts/kernel.md` and `rg -Fn 'def ofLoaded' Fvtrace Fvtrace*.lean Tests` both rc 1.

Fix: name both input modes, limit the header statement to handler responses, use “pre-notice v2” and cite today’s symbols.

### reviewer-8-F4 · major · A successful append makes two replay events disappear from history

`Fvtrace/Cli.lean:255-261`, read at 501–518. `kernel.md:64` Replay Log and Decisions Evidence binding: each attempted replay appends one line, each event stays readable, including after interruption. The reader accepts a final JSON event without LF. The next append locks correctly but writes another object immediately after it. The reader now skips the joined objects as one invalid line. Both events remain recoverable by editing the log, but neither can be read by `verify --log`. Prior `review-maintain-fvapi-readiness.md` L2.1/L2.2 covered concurrent writes and blank lines, not a final line without LF.

Fix: under the same exclusive writer lock, insert a separator only if the nonempty file has no final LF. Preserve existing bytes and count a malformed fragment separately.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
z=$(mktemp -d)
trap 'rm -rf "$z"' EXIT
export FVTRACE_HOME="$z/home"
b=$PWD/.lake/build/bin/fvtrace
cp -R examples/synthetic/project "$z/p"
fv(){ "$b" "$@" --project "$z/p"; }
fv init >/dev/null
p=$(fv path)
cp examples/synthetic/trace.json "$p"
python3 -I - "$p" <<'PY'
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]); t=json.loads(p.read_text()); t['facts'][0]['evidence']['replay']={'command':['true']}; p.write_text(json.dumps(t))
PY
fv pin --replay >/dev/null
f=$(dirname "$p")/replays.log
truncate -s -1 "$f"
fv verify --log --json | python3 -I -c 'import sys,json; a=json.load(sys.stdin)["runs"]; print("before",len(a)); assert len(a)==1'
fv verify --run >/dev/null
echo run=$?
rc=0; fv verify --log --json >"$z/log" 2>"$z/err" || rc=$?
echo log=$rc
python3 -I -c 'import sys,json; a=json.load(sys.stdin)["runs"]; print("after",len(a)); assert len(a)==2, "expected two readable replay events"' <"$z/log"
CASE
)"
```

Failure (salient lines):

```text
before 1
run=0
log=1
AssertionError: expected two readable replay events
after 0
```

### reviewer-8-F5 · minor · A refused action bypasses the view mismatch check

`Fvtrace/Server.lean:198` returns `400 action` despite computing an unexpanded view that does not match the requested one. It never reaches the comparison at 206. V-serve (`kernel.md:128`), `server.md:13` and the function’s own comment at 159 require 409 `view` when the state it answers from differs. Prior F20 / `6bcedea` made action refusals report v0; `Tests/Server.lean:190-194` pins the matching-view case only. The test changes a previously closable fact so the same action becomes unavailable. It verifies 400 for no header and for a matching header.

Fix: apply the same view guard to each response with a computed view, using v0 when expansion fails and the final view when it succeeds.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
z=$(mktemp -d)
trap 'rm -rf "$z"' EXIT
export FVTRACE_HOME="$z/home"
b=$PWD/.lake/build/bin/fvtrace
cp -R examples/synthetic/project "$z/p"
fv(){ "$b" "$@" --project "$z/p"; }
fv init >/dev/null
p=$(fv path)
cp examples/synthetic/trace.json "$p"
python3 -I - "$b" "$p" "$z/p" <<'PY'
import json,pathlib,subprocess,sys,http.client,urllib.parse,socket
b,p,project=sys.argv[1:]; p=pathlib.Path(p)
s=subprocess.Popen([b,'serve','--project',project,'--port','0','--no-browser'],stdout=subprocess.PIPE,text=True)
try:
    u=urllib.parse.urlsplit(next(line[5:].strip() for line in s.stdout if line.startswith('Open ')))
    def ask(req,view=None):
        c=http.client.HTTPConnection('127.0.0.1',u.port, timeout=30)
        headers={'Content-Type':'application/json','Authorization':'Bearer '+urllib.parse.parse_qs(u.fragment)['token'][0]}
        if view is not None: headers['X-Fvtrace-View']=view
        c.request('POST','/api/answer',json.dumps(req),headers); r=c.getresponse(); data=r.read(); c.close(); return r.status,r.getheader('X-Fvtrace-View'),json.loads(data)
    def brief(r): return r[0], r[2].get('problem',{}).get('kind'),r[1] is not None
    base={'whatif':''}
    st,v,e=ask(base); assert st==200 and v and any(a['id']=='suppose:O2' for a in e['actions'])
    withAction={**base,'action':'suppose:O2'}
    assert ask(withAction)[0]==200
    t=json.loads(p.read_text()); t['facts'][1]['status']='violated'; p.write_text(json.dumps(t))
    plain=ask(withAction); print('without header',brief(plain)); assert plain[0]==400 and plain[1]!=v
    same=ask(withAction,plain[1]); print('matching header',brief(same)); assert same[0]==400
    stale=ask(withAction,v); print('stale header',brief(stale)); assert brief(stale)==(409,'view',True), 'a request naming another view must refresh'
finally:
    s.terminate(); s.wait(timeout=10)
    if 'u' in locals():
        with socket.socket() as sock: assert sock.connect_ex(('127.0.0.1',u.port))!=0
PY
CASE
)"
```

Failure (salient lines):

```text
without header (400, 'action', True)
matching header (400, 'action', True)
stale header (400, 'action', True)
AssertionError: a request naming another view must refresh
```

### reviewer-8-F6 · minor · The receipt rule misstates file permission failures

`.claude/rules/lean.md:26`: `rg -Fn 'an unreadable artifact = ' .claude/rules/lean.md` promises missing → stale. `Fvtrace/Receipt.lean:70,89,126`: if metadata resolves but the regular file itself cannot be read, the read throws. `Cli.withIOErrors` returns 2. This is a stale rule, not a recommendation to mask a read error: `review-implement.md` CORR-F7/F8 and `server.md` I/O allow unexpected I/O failures. `units.md:288` overstates coverage (F2).

Fix: distinguish a failed presence/resolution probe from a subsequent read failure; pin the latter in a non-root test or with an injected reader.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
z=$(mktemp -d)
trap 'rm -rf "$z"' EXIT
export FVTRACE_HOME="$z/home"
b=$PWD/.lake/build/bin/fvtrace
cp -R examples/synthetic/project "$z/p"
fv(){ "$b" "$@" --project "$z/p"; }
fv init >/dev/null
p=$(fv path)
cp examples/synthetic/trace.json "$p"
fv check --strict >/dev/null
echo before=$?
chmod 000 "$z/p/proofs/Contrast.lean"
rc=0; fv check --json >"$z/report" 2>"$z/errors" || rc=$?
echo check=$rc
sed -e "s#$z#TEMP#g" "$z/errors" | head -c 350
python3 -I - "$z/report" <<'PY'
import json, pathlib, sys
p=pathlib.Path(sys.argv[1]); assert p.stat().st_size>0, 'expected missing artifact in receipt'; print([r for r in json.loads(p.read_text())['receipts'] if r['id']=='O1'])
PY
CASE
)"
```

Failure (salient lines):

```text
before=0
check=2
fvtrace: permission denied (error code: 13)   file: TEMP/p/proofs/Contrast.lean
AssertionError: expected missing artifact in receipt
```

### reviewer-8-F7 · minor · The history document resolves the directory, not the log

`Fvtrace/Cli.lean:522`, `kernel.md:64` Replay Log: `log` must be its real path. An existing redirected log is read correctly, yet `verify --log --json` reports its alias. Independent oracle: Python `Path.resolve()` on that same existing file. Prior `review-maintain-fvapi-readiness.md` L2.3 concerned the trace field inside an event, not this top-level path.

Fix: resolve the existing file itself; use the resolved parent fallback if the log does not exist.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
z=$(mktemp -d)
trap 'rm -rf "$z"' EXIT
export FVTRACE_HOME="$z/home"
b=$PWD/.lake/build/bin/fvtrace
cp -R examples/synthetic/project "$z/p"
fv(){ "$b" "$@" --project "$z/p"; }
fv init >/dev/null
p=$(fv path)
cp examples/synthetic/trace.json "$p"
python3 -I - "$p" <<'PY'
import json,pathlib,sys
p=pathlib.Path(sys.argv[1]); t=json.loads(p.read_text()); t['facts'][0]['evidence']['replay']={'command':['true']}; p.write_text(json.dumps(t))
PY
fv pin --replay >/dev/null
f=$(dirname "$p")/replays.log
mv "$f" "$z/actual.log"
ln -s "$z/actual.log" "$f"
fv verify --log --json | python3 -I -c 'import sys,json,pathlib; d=json.load(sys.stdin); p=pathlib.Path(d["log"]); print("events",len(d["runs"]),"real-log-path",p.resolve()==p); assert p.resolve()==p, "expected log to name its real path"'
CASE
)"
```

Failure (salient lines):

```text
AssertionError: expected log to name its real path
events 1 real-log-path False
```

### reviewer-8-F8 · major · An unchanged visible card can lose its only explanation

`web/app.js:629-633,671-691,1145-1149` at the V-details seam. Decisions Envelope lists on request + GUI Exclusions require the card to name its excluded needs. An unrelated what-if resets pairs and increments the generation. When the first answer is outstanding, C1 has exactly the same signature, so the retained card never runs `make` and never requests its pairs under the new view. The older answer is correctly discarded; nothing replaces it. The native engine reports X1. The page finishes with no exclusion line. `review-implement-whatifs.md` R1-F4 and `tests/e2e/responsive.spec.js:275` protect against an old answer overwriting a newer one, but they change the affected card itself. Here O2 affects C2 only. `review-implement-gui.md` CLAIM-3 expressly relies on this reason line.

Fix: schedule pair reads for mounted cards still missing their pairs after each adoption, including reused nodes. Keep the generation guard.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
node --input-type=module <<'NODE'
import {chromium} from '@playwright/test';
import {serveFvtrace, fvtrace} from './tests/e2e/fvtrace-server.js';
import {card} from './tests/e2e/selectors.js';
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const browser=await chromium.launch();
const web=await serveFvtrace('fixture',t=>t.claims[0].needs.push('O4','O5'));
try {
 const page=await browser.newPage();
 const file=fvtrace(['path'],web.project,web.env);
 const tr=JSON.parse(readFileSync(file,'utf8'));
 const idle=async()=>{await page.waitForFunction(()=>!document.body.hasAttribute('aria-busy')); await page.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));};
 let release,requests=0;
 const hold=new Promise(r=>release=r);
 await page.route('**/api/answer',async route=>{
   if(route.request().postDataJSON().details==='claim:C1' && ++requests===1){
    const response=await route.fetch(); assert.deepEqual((await response.json()).incompatible,['X1']);await hold; await route.fulfill({response});
   } else await route.continue();
 });
 const asked=page.waitForRequest(q=>q.url().endsWith('api/answer') && q.postDataJSON().details==='claim:C1');
 await page.goto(web.url); await asked;
 await page.locator('[data-key="switch:C2:O2"]').click();
 await page.waitForFunction(()=>document.querySelector('#scenario-text').textContent.includes('suppose O2'));
 release(); await idle();
 const current=JSON.parse(fvtrace(['eval','--whatif','O2=checked','--details','claim:C1'],web.project,web.env));
 const shown=await card(page,'C1').locator('.exclusion-id').allTextContents();
 console.log({requests,shown,expected:current.incompatible});assert.deepEqual(shown,current.incompatible);
} finally {await browser.close(); await web.close();}
NODE
CASE
)"
```

Failure (salient lines):

```text
{ requests: 1, shown: [], expected: [ 'X1' ] }
AssertionError [ERR_ASSERTION]: Expected values to be strictly deep-equal:
+ actual - expected

+ []
- [
-   'X1'
- ]
```

### reviewer-8-F9 · major · Details problems can leave the old view visible after an edit

`web/app.js:679-689,726-744` at the V-serve seam. Unlike the inspector, `askPairs` drops a current-generation 409 `view` instead of re-evaluating (U-select, `kernel.md:164`). The first probe changes the study title between the envelope and the first excluded-pair request. Neither an updated envelope nor a second detail request follows. Prior R1-F4 covers an answer from an *earlier* generation, not this 409.

The second probe changes a valid fact route while viewing a what-if. The inspector receives 400 `what-if` before a view exists (`Fvtrace/Server.lean:183-187`). It shows a local problem but leaves the obsolete what-if on screen. Decisions GUI What-if refusals requires a return to recorded facts with an explanation. Prior F20 distinguished this pre-evaluation error from a computed-view refusal; this case needs handling on the page, not a fabricated header.

Fix: share problem handling between detail consumers. For the current generation, coalesce refresh on 409 view; on an invalidated what-if use the same recorded fallback and explanatory message as `load`. Preserve the newer-click guard.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
node --input-type=module <<'NODE'
import {chromium} from '@playwright/test';
import {serveFvtrace, fvtrace} from './tests/e2e/fvtrace-server.js';
import {card} from './tests/e2e/selectors.js';
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const browser=await chromium.launch();
const web=await serveFvtrace('fixture',t=>t.claims[0].needs.push('O4','O5'));
try {
 const page=await browser.newPage();
 const file=fvtrace(['path'],web.project,web.env);
 const tr=JSON.parse(readFileSync(file,'utf8'));
 const idle=async()=>{await page.waitForFunction(()=>!document.body.hasAttribute('aria-busy')); await page.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));};
 let first=true,log=[];
 await page.route('**/api/answer',async route=>{
   if(first&&route.request().postDataJSON().details==='claim:C1'){
     first=false;tr.analysis.title='Updated study'; writeFileSync(file,JSON.stringify(tr));
   }
   const response=await route.fetch(); log.push(response.status()); await route.fulfill({response});
 });
 const stale=page.waitForResponse(r=>r.status()===409);
 await page.goto(web.url); const staleAnswer=await stale; assert.equal((await staleAnswer.json()).problem.kind,'view');await idle();
 const shown=await page.locator('#analysis-title').textContent();
 console.log({log,shown});assert.equal(shown,tr.analysis.title);
} finally {await browser.close(); await web.close();}
NODE
CASE
)"
```

Failure (salient lines):

```text
{ log: [ 200, 409 ], shown: 'Synthetic study' }
AssertionError [ERR_ASSERTION]: Expected values to be strictly equal:
+ actual - expected

+ 'Synthetic study'
- 'Updated study'
```

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
node --input-type=module <<'NODE'
import {chromium} from '@playwright/test';
import {serveFvtrace, fvtrace} from './tests/e2e/fvtrace-server.js';
import {card} from './tests/e2e/selectors.js';
import {readFileSync,writeFileSync} from 'node:fs';
import assert from 'node:assert/strict';
const browser=await chromium.launch();
const web=await serveFvtrace();
try {
 const page=await browser.newPage();
 const file=fvtrace(['path'],web.project,web.env);
 const tr=JSON.parse(readFileSync(file,'utf8'));
 const idle=async()=>{await page.waitForFunction(()=>!document.body.hasAttribute('aria-busy')); await page.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));};
 await page.goto(web.url+'&whatif=O2%3Dchecked');await card(page,'C1').waitFor();await idle();
 tr.analysis.title='Updated study';tr.facts[1].route='lean';tr.experiments[0].success.O2='proved';writeFileSync(file,JSON.stringify(tr));
 fvtrace(['check'],web.project,web.env);
 const answer=page.waitForResponse(r=>r.url().endsWith('api/answer'));
 await card(page,'C1').locator('.contact-label').filter({hasText:'O1'}).click();
 const response=await answer;await idle();
 const title=await page.locator('#analysis-title').textContent();const bar=await page.locator('#scenario-text').textContent();
 console.log({status:response.status(),title,bar});assert.equal(title,tr.analysis.title);assert.match(bar,/facts as recorded/);
} finally {await browser.close(); await web.close();}
NODE
CASE
)"
```

Failure (salient lines):

```text
  status: 400,
  title: 'Synthetic study',
  bar: 'Showing a what-if: suppose O2 is verified by a checker. Nothing has been recorded.'
AssertionError [ERR_ASSERTION]: Expected values to be strictly equal:
```

### reviewer-8-F10 · minor · Lean 4.37 accepts given as an identifier

`.claude/rules/lean.md:25`, L-lean11. ``rg -Fn '`unless`, `given` are keywords' .claude/rules/lean.md`` misclassifies `given`. With the pinned compiler and warning-as-error, `at`, `by`, `open` and `unless` each fail as declaration names (rc 1); `given` is valid after imports Init, Std, Std.Http, Fvtrace, Fvtrace.Server, Tests and Lean.

Fix: remove `given` from the keyword list.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
rc=0;printf '%s\n' 'import Fvtrace.Server' 'set_option warningAsError true' 'def given := 1' '#eval given' | lake env lean --stdin || rc=$?
printf 'given rc=%s\n' "$rc"; test "$rc" -ne 0 || { echo 'FAIL: given is an accepted identifier'; exit 1; }
CASE
)"
```

Failure (salient lines):

```text
1
given rc=0
FAIL: given is an accepted identifier
```

### reviewer-8-F11 · minor · No gate assertion pins the handler header wording

`.claude/rules/server.md:19`, L-server7 and `late.md` Engineering: the handler’s fixed strings are tool-decidable. Production wording is correct on a live GET / (200). `Fvtrace/Server.lean:64-68,241-244` contains and attaches the values. Prior F19 settled the exception for the framing 413; `tests/e2e/access.spec.js:146,160` checks an absent CSP there, never a handler response’s actual header wording. No assertion names even the `Cache-Control` header or its value.

Text anchors: `rg -Fn 'Every response the handler makes' .claude/rules/server.md` and `rg -Fn '"Cache-Control", "no-store"' Fvtrace/Server.lean`. Positive control expects one source line. Search in tests, tools and workflows for the fixed names/values below → only the 413 test; the narrower search → rc 1.

```bash
git grep -nF 'Cache-Control' -- Fvtrace/Server.lean
git grep -inE 'cache-control|no-store|nosniff|fixedHeaders|X-Frame-Options|Cross-Origin-(Opener|Resource)-Policy|frame-ancestors|no-referrer|content-security-policy' -- Tests tests tools .github FvtraceFuzz.lean TestMain.lean TestPure.lean lakefile.lean
git grep -iE 'cache-control|no-store' -- Tests tests tools .github FvtraceFuzz.lean TestMain.lean TestPure.lean lakefile.lean
```

Fix: assert the exact documented wording on real handler responses in a wired spec. This is a coverage finding, not a policy assessment.

### reviewer-8-F12 · minor · The batch payload has no effective detail oracle in the gate

`Tests/Details.lean:46-52`, `Tests/CliStore.lean:401-404`, `.agent/contracts/units.md:292`. V-complete (`kernel.md:125`) defines each item’s content and order. `late.md` Tests requires a property for the relation. The detail oracle checks the batch’s envelope and number of items, but not what any item contains; CLI checks the schema and rc. `rg -nF -e completeWith -e --complete -e fvtrace.complete/1 Tests tests tools/compare.sh` shows the campaign comparison at `tools/compare.sh:170` is outside the gate; the page-engine differential exercises individual requests, not the CLI-only batch. The test below pipes a scratch copy of the suite to the interpreter, substituting null for every batch item **after** calling the real implementation. It changes no assertions. All 144 still pass. This is a gap in verification, not an observed product mismatch: my separate 56 comparisons passed.

Fix: for generated traces/scenarios, compare each item in the specified order to its standalone details response minus common fields. Check the inverted raiser lists too.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -euo pipefail
python3 -I - <<'PY' | lake env lean --stdin
from pathlib import Path
s=Path('Tests/Details.lean').read_text()
needle='  let all := Evaluate.completeWith sc A [] "digest" .draft'
assert s.count(needle)==1
print(s.replace(needle,needle+'''
  let all := match all with
    | .obj pairs => Value.obj (pairs.map fun (k,v) =>
      (k, if k == "items" then match v with
        | .arr xs => .arr (xs.map fun _ => Value.null)
        | _ => v
      else v))
    | v => v'''))
print('''
#eval show IO Unit from do
  let code ← Tests.report (← Tests.exec Tests.Details.tests)
  if code == 0 then throw (IO.userError "FAIL: null in place of every batch item passed")
''')
PY
CASE
)"
```

Failure (salient lines):

```text
144/144 checks passed (slowest: )
<stdin>:119:0: error: FAIL: null in place of every batch item passed
```

### reviewer-8-F13 · blocker · A filesystem-root project gets a wrong verdict for unchanged receipts

`Fvtrace/Receipt.lean:74`, `kernel.md:52-53` Receipts + S-bind + S-state, Decisions Evidence binding. The POSIX root is a valid project folder. Its Lean path components are `["", ""]`, not a prefix of `["", "tmp", …]` (checked with Lean 4.37). Both regular files are inside the project, resolve to the identical files and keep their hashes. Paths are not in the statement manifest. C1 should remain Conditional (O1 and EN1 verified; R1 and R2 assumed), but both proof files are classified as outside and C1 becomes Pending verification. The error is conservative and the project choice uncommon, but it is an incorrect verdict under the brief’s severity rule. No other file in / is used as evidence.

Fix: make the proper-descendant comparison root-aware; test the actual root’s components and a regular project.

Command (run in the target; rc 1):

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-8 "$(cat <<'CASE'
set -eu
z=$(mktemp -d); trap 'rm -rf "$z"' EXIT
export FVTRACE_HOME="$z/home"
b=$PWD/.lake/build/bin/fvtrace
cp -R examples/synthetic/project "$z/p"
cp examples/synthetic/trace.json "$z/t.json"
"$b" check --strict --trace "$z/t.json" --project "$z/p" >/dev/null
echo before=$?
python3 -I - "$z/t.json" "$z/p" <<'PY'
from pathlib import Path
import json,sys
t,project=map(Path,sys.argv[1:]); data=json.loads(t.read_text())
for f in data['facts']:
    for a in f.get('evidence',{}).get('artifacts',[]):
        p=(project/a['path']).resolve();assert p.is_file(); a['path']=str(p.relative_to('/'))
t.write_text(json.dumps(data))
PY
"$b" eval --trace "$z/t.json" --project / | python3 -I -c 'import sys,json; e=json.load(sys.stdin); print(e["claims"][0]["final"],[(f["id"],f["receipt"]["reasons"][0].split()[0] if f["receipt"]["reasons"] else "current") for f in e["facts"] if "receipt" in f]); assert e["claims"][0]["final"]=="conditional", "same in-project receipts must stay current"'
CASE
)"
```

Failure (salient lines):

```text
before=0
AssertionError: same in-project receipts must stay current
open [('O1', 'outside'), ('EN1', 'outside')]
```

## Register

- `.agent/contracts/kernel.md:64` security → MAIN.
- `Fvtrace/Cli.lean:219` security → MAIN.
- `Tests/Notices.lean:250-274,367-368` — the two immediate repeat checks still assume the same day, and two failures must share a date. `daysOf` bounds one run, not consecutive runs. Consider a controlled clock. I did not reproduce a midnight crossing.
- `Tests/Notices.lean:126-133` — generated notices on an already pinned fact can exercise decoding without a write (`Cli.lean:477`). One compact input using the first generated code stayed byte-identical after `pin`; make the round-trip test force encoding.
- `Fvtrace/Evaluate.lean:93-98` — labelJson constructs an experiment-title qualifier only to turn it back into a token. A very long shared title could cost repeated work. Not benchmarked; no speed claim.

## Obstacles

- Initial bookkeeping guard expected 21 table lines with a space after the pipe; the seed has 20 (19 verdicts and the column headings). Corrected the guard before writing. Two shell queries rejected embedded control characters from JavaScript escapes; repeated with literal patterns. Long CLI/browser display slices were cut; read the omitted spans from the retained full sources.
- First host setup and baseline (10 min 8 s) outlasted the tool foreground limit; the run and both completion watches finished with rc 0. A selector search had a shell escape error; read the selector file whole. A first generated-C search missed the symbols; explicit extended-regex lookup and branch inspection succeeded. The first temporary Assets runner picked another Lean from the temporary cwd (`Init.olean, incompatible header`); invoking the exact project compiler passed the clean fixture and failed the plant.
- A temporary notice probe initially had a Python newline quoting error; the corrected case ran and `cmp` passed. A report-generator quoting error prevented one write; the corrected version wrote and validated. No outstanding tool failure, missing module file or inaccessible required source.
- Limits: Linux x86-64 and Playwright Chromium only. No Windows or macOS run, real desktop opener, full access spec, full gate, full probe suite, mutation campaign, reference timing, CI, release or sanitizer run. Reviewed other access cases only for the assigned order, codes and wording. No actual listener race was forced: L-server8 used a pure pre-publication fixture. No exact Playwright timeout injection: L-server9 used normal process exit before explicit close plus the recorded timeout probe. No forced midnight for the register item.
- Auxiliary searches used bounded displays; a broad archive regex was corrected and narrowed before ruling, and relevant archive rows were rematched. The full M4 source and diff were not sampled. The CLI batch oracle covers the synthetic study’s four specified scenarios, not every trace. Historical campaign coverage is not independently confirmed; MAIN owns the current campaign and baseline.
- Review decisions: treat the read-permission discrepancy as stale rule text in light of CORR-F7/F8. Treat the incorrect root verdict as a blocker per the stated rubric, and the log boundary as major because its bytes remain repairable. Treat view refresh failures in the GUI as M4 seam issues. No product policy choice was taken.

reviewer-8-DONE-1
