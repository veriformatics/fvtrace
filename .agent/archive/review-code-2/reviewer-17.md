# reviewer-17 — M9 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-17-F3 reviewer-17-F4 reviewer-17-F5 reviewer-17-F6 reviewer-17-F7 reviewer-17-F8 reviewer-17-F9 reviewer-17-F11 reviewer-17-F12 reviewer-17-F13 reviewer-17-F14 reviewer-17-F15 reviewer-17-F16 reviewer-17-F17 | `bash tools/scale.sh --runs 1 --n 3` on all 13 shapes with both telemetry variables: 346 rows, all 329 rows on 12 valid shapes rc 0, the invalid shape’s 17 refusal/failure rows nonzero, no invalid GUI; 12 phase records, 32 host samples, 496 marks + identity and exit. Read the generator, shell/JS collectors, launch + answer paths, flags, transforms, page engine and app markers; additional injected cases below. |
| K | reviewer-17-F2 | Read the 14 M9 files + call sites, searched for callers and parallel state; the sampling order is intentional, and page + e2e share serve-link. Separate unavoidable format paths from repeated grading membership. |
| S | reviewer-17-F1 reviewer-17-F3 reviewer-17-F6 reviewer-17-F7 reviewer-17-F10 reviewer-17-F12 reviewer-17-F13 reviewer-17-F17 reviewer-17-F18 | Matched headers, comments, status messages, counters and Docs to shell, JS, CLI, tests + contracts, including the served/worker seams. |
| V | reviewer-17-F3 reviewer-17-F4 reviewer-17-F5 reviewer-17-F6 reviewer-17-F7 reviewer-17-F8 reviewer-17-F12 reviewer-17-F13 reviewer-17-F14 reviewer-17-F15 reviewer-17-F16 reviewer-17-F17 | `bash tools/gate-probe.sh scale compare` on vflab: rc 0, 37/37 (31 scale, 6 compare; 26 fires, 11 controls). Read the seven helper/probe files and `tools/gate-probe.sh:730–908` (manual route, outside the normal gate by ops.md). Extra controls show unguarded paths. Timing = measured under units.md:295, not a Lean mutation target. |
| L-fast4 | reviewer-17-F3 reviewer-17-F5 reviewer-17-F6 reviewer-17-F7 reviewer-17-F8 reviewer-17-F12 reviewer-17-F13 reviewer-17-F14 reviewer-17-F15 reviewer-17-F16 reviewer-17-F17 reviewer-17-F18 | Inspected all seven M9-touching commits after a476cf0, verified the fast-path commands, driver order, 3-run picker, host + phase telemetry, probe positives and blind spots. |
| L-fast5 | reviewer-17-F3 reviewer-17-F4 reviewer-17-F5 reviewer-17-F6 reviewer-17-F12 reviewer-17-F15 reviewer-17-F16 | Session, picker, shapes, details, spawn and oracle probes all passed. New plants: registry, items, bound, wc, RSS, stderr, worker, page output, late server exit. |
| L-ops8 | reviewer-17-F3 reviewer-17-F4 reviewer-17-F5 reviewer-17-F6 reviewer-17-F7 reviewer-17-F8 reviewer-17-F12 reviewer-17-F13 reviewer-17-F14 reviewer-17-F15 reviewer-17-F16 reviewer-17-F17 | Verified manual timing + parity routes outside the gate, exercised scale and compare probes; grades miss the required measurements or differences below. |
| F: Response time | reviewer-17-F3 reviewer-17-F4 reviewer-17-F12 reviewer-17-F13 reviewer-17-F14 reviewer-17-F15 reviewer-17-F16 reviewer-17-F17 | P-time rows on native, served, exported and GUI routes driven at small n; synthetic intervals on each U-time boundary. Grader defects, not reference-host slowdown claims. |
| F: GUI responsiveness (timings) | reviewer-17-F3 reviewer-17-F4 reviewer-17-F12 reviewer-17-F13 reviewer-17-F14 reviewer-17-F17 | Playwright with live binary and real exports: initial board, selection, details, symbol + startup; planted failure and frame delay, counted clicks + requests. |
| F: Memory | reviewer-17-F3 reviewer-17-F5 | Checked RSS growth, 1.5× cap, F5 comparator, GUI CDP after forced GC; both stock RSS probes fired; a failed server RSS read still passes. |

## Findings

All path:line references = frozen tree <reviewer-17-tree> (3a01d43). Rerun behavior probes below on the build host, in that tree, with `bash <work-tree>/.scratch/review/vf.sh reviewer-17 '<command>'` (quote as one shell argument). Each command block starts from this common prelude (temporary files + data folder, cleaned at exit):

```bash
set -u
d=$(mktemp -d) || exit 2
trap 'rm -rf -- "$d"' EXIT
export FVTRACE_HOME="$d/home" real="$PWD/.lake/build/bin/fvtrace"
```

### reviewer-17-F1 · minor · README still counts seven graded shapes

`README.md:380` (S, P-bound): `It grades seven trace shapes.` vs `tools/scale.sh:55` `graded=" wide deep experiments exclusions outcomes prereqs whatif reuses "` (both `rg -Fn` matched). Four F5 shapes + outcomes, prereqs, whatif, reuses = eight. The older seven-shape scope in review-implement-whatifs G1 predates `1fa9643` adding reuses.

Fix → Name eight, or point to the enumerated contract instead of repeating the count.

### reviewer-17-F2 · minor · F5 membership duplicated inside the grader

`tools/scale.sh:55–56,243,353–356` (late.md Review, Cleanup: compute derivable state once): `f5=" wide deep experiments exclusions "` drives the text timing set, but `for f5 in wide deep experiments exclusions; do` independently selects the P-memory baseline, and `graded=" wide deep experiments exclusions outcomes prereqs whatif reuses "` repeats the same prefix (`rg -Fn` matched all three). Keeping the four in sync by hand lets the text, memory and overall grading sets diverge. Prior F52 centralized the full registry; these are three still-independent copies of its graded F5 subset.

Fix → Use one F5 array for membership, as a prefix for the graded shapes and in the baseline loop.

### reviewer-17-F3 · major · Shape discovery can fail green

`tools/scale.sh:58,223,365–367`; `tools/compare.sh:133–142` (P-evidence; V-cli + Acceptance what-ifs; late.md Verification integrity). `mapfile < <(node … shapes)` reports the reader’s status, discarding the producer exit. A failed registry times no shapes, or compares only the fixed inputs, and both tools certify success. F52 centralized the list but did not handle discovery failure; previous F70 guarded other empty checks only. Control: the actual registry emits all shape names. Expected: nonzero on both planted runs.

```bash
node() { if [[ $2 == shapes ]]; then echo 'planted registry error' >&2; return 7; fi; command node "$@"; }
export -f node
command node tools/scale.mjs shapes | wc -l
bash tools/scale.sh --assert --n 3 --runs 1; s=$?
bash tools/compare.sh "$real" "$real"; c=$?
echo "scale=$s compare=$c"
[[ $s != 0 && $c != 0 ]]
```

```text
13
planted registry error
binary <reviewer-17-tree>/.lake/build/bin/fvtrace sha256 43f058d219caccdf4d3db49cb013de2029d6ad817359db0b9d0c8df159c37bba
host vflab, 8 CPUs, load 14.77 23.76 27.99 at start
shape               n     bytes cmd                        rc      wall      user  rss_mib   out_bytes walls
load 14.77 23.76 27.99 at end
scale: every graded run within its bounds
planted registry error
compare: 193 runs, 0 differing outputs, 0 timeouts (<reviewer-17-tree>/.lake/build/bin/fvtrace vs <reviewer-17-tree>/.lake/build/bin/fvtrace)
scale=0 compare=0
[assertion rc=1]
```

Same omission in `tools/scale.sh:234–240,248–252`: failure reading the first items file silently shrinks the set of required details. Reuses should time two kinds × three paths. The real binary, real GUI + an unmodified control distinguish this from an invalid trace. Wide happened to fail on the later text plan (rc 2); reuses has no text plan. Validate the mandatory manifest as well as the registry.

```bash
bash tools/scale.sh --assert --runs 1 --n 3 reuses >"$d/control"; echo control-rc=$?
printf 'control detail timing rows='; grep -Ec ' +(serve:|page:)?details:(fact|claim) ' "$d/control"
node() { command node "$@" || return; if [[ $1 == */scale.mjs && $2 == reuses ]]; then rm -f "$4/items.txt"; fi; }
export -f node
bash tools/scale.sh --assert --runs 1 --n 3 reuses >"$d/log" 2>"$d/err"; rc=$?
head -n 1 "$d/err"; grep -E 'FAIL|^scale:' "$d/log"; printf 'detail timing rows='; grep -Ec ' +(serve:|page:)?details:(fact|claim) ' "$d/log"; echo rc=$rc
[[ $rc != 0 ]]
```

```text
control-rc=0
control detail timing rows=6
tools/scale.sh: line 223: /tmp/tmp.sVXS3vm7C1/reuses-3/items.txt: No such file or directory
scale: every graded run within its bounds
detail timing rows=0
rc=0
[assertion rc=1]
```

Fix → Capture the registry output with a checked command, validate it covers all mandatory shape groups, then fan out. Plant missing and partial discovery in both probes.

### reviewer-17-F4 · minor · A truncated GUI row inherits the ten-second default

`tools/scale.sh:213,279,316,333–335` (U-time; fast.md Graders fail closed). A lost seventh field sends a 500 ms selection through the generic 10 s bound instead of 100 ms. F84 checked the wall field, not the bound; no evidence that a current unmodified driver truncated a past row. Expected: malformed GUI row or selection over 0.1 s → rc 1.

```bash
cat >"$d/g.mjs" <<'JS'
for (const mode of ['served','page'])
  for (const step of ['first','select','details','busy','whatif',...(mode==='page'?['startup']:[])]) {
    const row = 'gui:'+mode+':'+step;
    console.log(row, row==='gui:served:select' ? '0 0.500 - 1024 0' : '0 0.001 - 1024 0 0.1');
  }
JS
bash tools/scale.sh --assert --runs 1 --n 3 --gui "$d/g.mjs" wide >"$d/log"; rc=$?
grep -E 'FAIL|gui:served:select|^scale:' "$d/log"; echo rc=$rc
[[ $rc != 0 ]]
```

```text
wide                3      1240 gui:served:select           0     0.500         -        1           0 0.500
scale: every graded run within its bounds
rc=0
[assertion rc=1]
```

Fix → Own the U-time limits by step in the grader; reject incomplete or mismatched driver rows.

### reviewer-17-F5 · major · Missing byte or RSS samples bypass growth checks

`tools/scale.sh:103,117–119,298–307,319–322,357–361` (P-memory, P-bytes, P-evidence; fast.md Graders). Only `PIPESTATUS[0]` counts, so a failed `wc -c` leaves a successful eval with no byte count. A failed `VmHWM` read becomes zero. `doubling` silently omits a ratio without two positive inputs, and zero also passes the absolute RSS cap. C6-F1 in review-implement-whatifs fixed the analogous GUI read failure, not these CLI + server failures. Expected: each instrument failure must disqualify the run.

```bash
wc() { command wc "$@" >/dev/null; return 7; }; export -f wc
bash tools/scale.sh --assert --runs 1 --n '3 6' --max-ratio 100 wide >"$d/log"; rc=$?
grep -E 'FAIL| eval |^scale:' "$d/log"; echo rc=$rc
[[ $rc != 0 ]]
```

```text
wide                3      1240 eval                        0      0.00      0.00       14             0.00
wide                6      2242 eval                        0      0.00      0.00       15             0.00
scale: every graded run within its bounds
rc=0
[assertion rc=1]
```

The byte-test last field above is wall spread, not a byte count. Independently fail only the VmHWM read (the GUI stand-in supplies valid rows).

```bash
cat >"$d/gui.mjs" <<'JS'
for (const m of ['served','page']) for (const s of ['first','select','details','busy','whatif','experiment',...(m==='page'?['startup']:[])])
  console.log('gui:'+m+':'+s+' 0 0.010 - 1024 0 0.1');
JS
awk() { if [[ $* == *VmHWM* ]]; then return 7; fi; command awk "$@"; }; export -f awk
bash tools/scale.sh --assert --gui "$d/gui.mjs" --n '3 6' --runs 1 --max-ratio 100 wide outcomes >"$d/log"; rc=$?
grep -E 'FAIL|^outcomes .* serve |^scale:' "$d/log"; echo rc=$rc
[[ $rc != 0 ]]
```

```text
outcomes            3      1459 serve                       0      0.04      0.00        0        6864 0.04
outcomes            6      2503 serve                       0      0.04      0.00        0       12330 0.04
scale: every graded run within its bounds
rc=0
[assertion rc=1]
```

Fix → Check both pipeline exits and all mandatory metrics before selecting fastest; propagate failed reads, require positive RSS and eval bytes, and report unavailable ratios.

### reviewer-17-F6 · major · Same-format stderr is filtered before comparison

`tools/compare.sh:33–34,38–40` (README:385–389; fast.md; V-cli). The historical refusal-usage carve-out becomes unconditional deletion of the first usage line and everything after it, even on a successful v2 `check`. F21 restored stderr comparison only after this loss. Expected: a successful v2 command with extra stderr differs, independent of recognized refusal wording.

```bash
cat >"$d/old" <<'SH'
#!/bin/bash
if [[ $1 == eval && $2 == --trace ]]; then
  printf '%s\n' '{"schema":"fvtrace.evaluation/2","actions":[{"id":"suppose:E0"}],"claims":[{"id":"C0"}],"experiments":[],"facts":[]}'
fi
if [[ $0 == */new ]]; then
  [[ $1 == check ]] && printf 'usage: fvtrace UNEXPECTED\nchanged diagnostics\n' >&2
fi
exit 0
SH
cp "$d/old" "$d/new"; chmod +x "$d/old" "$d/new"
"$d/new" check
bash tools/compare.sh "$d/old" "$d/new"; rc=$?; echo rc=$rc
[[ $rc != 0 ]]
```

```text
usage: fvtrace UNEXPECTED
changed diagnostics
compare: 1064 runs, 0 differing outputs, 0 timeouts ($d/old vs $d/new)
rc=0
[assertion rc=1]
```

Fix → Compare raw stderr for same-format runs. Scope any old-usage normalization to the exact old refusal case.

### reviewer-17-F7 · major · Two promised parity paths never run

`tools/compare.sh:99–128,144–158,168–186` vs `.agent/contracts/kernel.md:127` (V-cli: `verify` and `--action` + `--details` together). The input loop lacks `verify`; the oracle loops ask for expansions and details separately. The stand-ins below disagree on verify and on joint action/details only. Both flags are meaningful together under V-request. Expected: a nonzero comparison and both differences reported.

```bash
cat >"$d/old" <<'SH'
#!/bin/bash
if [[ $1 == eval ]]; then
  if [[ $0 == */new ]]; then
    if [[ " $* " == *' --details '* ]]; then echo '{"raisedBy":[]}'
    else echo '{"schema":"fvtrace.evaluation/2","facts":[{"id":"E0","ceiling":"proved","route":"lean"}],"claims":[],"actions":[{"id":"suppose:E0","kind":"suppose","target":"E0"}],"experiments":[]}'; fi
  else echo '{"schema":"fvtrace.evaluation/1","facts":[{"id":"E0","route":"lean"}],"claims":[],"actions":[{"id":"suppose:E0","kind":"suppose","target":"E0","overrides":[]}],"experiments":[]}'; fi
elif [[ $1 == verify && $0 == */new ]]; then echo different; exit 8
elif [[ " $* " == *' --json '* ]]; then echo '{"schema":"fvtrace.evaluation/2"}'
fi
if [[ $0 == */new && " $* " == *' --action '* && " $* " == *' --details '* ]]; then exit 9; fi
exit 0
SH
cp "$d/old" "$d/new"; chmod +x "$d/old" "$d/new"
"$d/new" verify; echo verify=$?
"$d/new" eval --action suppose:E0 --details fact:E0; echo joint=$?
bash tools/compare.sh "$d/old" "$d/new" >"$d/log"; rc=$?; tail -3 "$d/log"; echo rc=$rc
[[ $rc != 0 ]]
```

```text
different
verify=8
{"raisedBy":[]}
joint=9
compare: 1021 runs, 0 differing outputs, 0 timeouts ($d/old vs $d/new)
rc=0
[assertion rc=1]
```

Fix → Exercise verify listing without replay; compare combined expansion + item details on small inputs, using v1’s expanded view as oracle.

### reviewer-17-F8 · minor · The v1 details oracle escapes JSON twice

`tools/compare.sh:116–123` (V-cli: every v1 full plan, sentence and experiment list preserved structurally; D-text allows LF). `tojson` then `@tsv` doubles backslashes; `read -r` keeps both, so a valid sentence LF becomes literal backslash-n. The stub emits the identical sentence on both sides. Expected: one pair compared, zero differences.

```bash
work="$d"; old="$d/old"; new="$d/new"; limit=10; runs=0 diffs=0 timeouts=0
source <(sed -n '/^run_one() {/,/^inputs=(/{ /^inputs=(/!p; }' tools/compare.sh)
cat >"$old" <<'SH'
#!/bin/bash
echo '{"schema":"fvtrace.evaluation/1","actions":[],"experiments":[],"claims":[{"id":"C1","sentence":"line1\nline2","plan":{},"incompatible":[]}],"facts":[]}'
SH
cat >"$new" <<'SH'
#!/bin/bash
echo '{"schema":"fvtrace.details/1","item":"claim:C1","sentence":"line1\nline2","plan":{},"incompatible":[]}'
SH
chmod +x "$old" "$new"
oracles test . trace; echo "runs=$runs diffs=$diffs"
[[ $runs == 1 && $diffs == 0 ]]
```

```text
DIFF test details claim:C1  (json)
4c4
<   "sentence": "line1\\nline2"
---
>   "sentence": "line1\nline2"
runs=1 diffs=1
[assertion rc=1]
```

Fix → Use a lossless per-record transport (compact JSON with jq extraction, or a raw id and a JSON payload separated by a literal tab).

### reviewer-17-F9 · minor · Shape sidecars leak into the next generation

`tools/scale.mjs:500–508` vs its output contract and fast.md Graders. The generator accepts an existing output directory. It writes optional files only on positive branches; regenerating receipts after invalid and whatif leaves all three false markers. The last trace is valid with no actions, yet looks boardless and offers a stale what-if. The default harness uses separate fresh folders, so this is the standalone generator path. Expected: none of these files after receipts.

```bash
for s in invalid whatif receipts; do node tools/scale.mjs "$s" 3 "$d/t" || exit; done
ls "$d/t"; "$real" eval --project "$d/t/project" --trace "$d/t/trace.json" | jq '[(.claims|length),(.actions|length)]'
[[ ! -f "$d/t/action.txt" && ! -f "$d/t/no-board.txt" && ! -f "$d/t/whatif.txt" ]]
```

```text
action.txt
items.txt
no-board.txt
project
trace.json
whatif.txt
[
  6,
  0
]
[assertion rc=1]
```

Fix → Remove each optional marker on the negative branch or explicitly refuse a nonempty destination.

### reviewer-17-F10 · minor · Odd exclusion sizes contradict the shape description

`tools/scale.mjs:19` (`rg -Fn` matched `even i assumed (raising E_i makes the subject conflict)`) vs lines 215–217,225–226 and S-conflict. At odd n the last even i wraps to F0, which is open. No conflict follows from raising E_i; n=1 has no exclusion at all. This affects the declared exclusions cap 25,597, not just toy n. Expected under the comment: both raised even E’s invalidate the subject. Actual `valid` differs.

```bash
node tools/scale.mjs exclusions 3 "$d/e"
for i in 0 2; do "$real" eval --action "suppose:E$i" --trace "$d/e/trace.json" --project "$d/e/project" | jq -c '[.overrides,.subjects[0].valid]'; done
```

```text
[[{"fact":"E0","status":"proved"}],false]
[[{"fact":"E2","status":"proved"}],true]
```

Same check as an assertion against the comment:

```bash
node tools/scale.mjs exclusions 3 "$d/e"
for i in 0 2; do "$real" eval --action "suppose:E$i" --trace "$d/e/trace.json" --project "$d/e/project" | jq -c '[.overrides,.subjects[0].valid]'; done | jq -es 'length==2 and all(.[]; .[1] == false)'
```

```text
false
[assertion rc=1]
```

Fix → Qualify the wrap and n=1 exceptions in the comment; no change to the fixed workload needed.

### reviewer-17-F11 · minor · Partial stdout can resolve the server link early

`tools/serve-link.mjs:23–28` (serve helper’s `link` contract; server.md Link; used by scale-gui + tests/e2e/fvtrace-server.js). In multiline mode `$` matches the current buffer end, not only the complete line. The stub sends a single well-formed line in two chunks, releasing the second chunk only after the first was consumed. Expected: the complete URL.

```bash
cat >"$d/stub" <<'SH'
#!/bin/bash
printf 'Open http://fvtrace.localhost:8'
until [[ -f "$0.go" ]]; do sleep 0.01; done
printf '718/#token=sample\n'
SH
chmod +x "$d/stub"
node --input-type=module - "$d/stub" <<'JS'
import {serve} from './tools/serve-link.mjs';
import {writeFileSync} from 'node:fs';
const stub=process.argv[2], s=serve(stub,[],{});
s.server.stdout.once('data',()=>writeFileSync(stub+'.go','go\n'));
try {
 const actual=await s.link; console.log('complete link?',actual==='http://fvtrace.localhost:8718/#token=sample');
 if(actual!=='http://fvtrace.localhost:8718/#token=sample') process.exitCode=1;
} finally {await s.stop()}
JS
```

```text
complete link? false
[assertion rc=1]
```

Fix → Parse newline-terminated records, optionally process a last unterminated record at EOF, and retain the spawn/exit cleanup.

### reviewer-17-F12 · major · A failed what-if counts as a fast successful answer

`tools/scale-gui.mjs:78–84,291–294` + `web/app.js:374–385,634–636` (U-time and E-gui). The existing R4-F4 condition checks only scenario text change and idle. From an existing what-if the worker failure path restores recorded facts, changing the scenario text, too. On the real exported page the worker reply below fails instead of returning an answer; the timer still records one. Expected: failure or absent timing, never a success interval.

```bash
node tools/scale.mjs whatif 6 "$d/t"
"$real" export --html "$d/page.html" --trace "$d/t/trace.json" --project "$d/t/project" >/dev/null || exit
node --input-type=module - "$d" <<'JS'
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {chromium} from '@playwright/test';
const dir=process.argv[2], s=readFileSync('tools/scale-gui.mjs','utf8');
const src=s.slice(s.indexOf('async function timed('),s.lastIndexOf('/**',s.indexOf('async function heap(')));
const {first,timed}=await import('data:text/javascript,'+encodeURIComponent('const patience=5000;'+src+';export {first,timed};'));
const b=await chromium.launch();
try {
  const p=await b.newPage();
  const url=pathToFileURL(dir+'/page.html').href;
  const spec=readFileSync(dir+'/t/whatif.txt','utf8');
  await p.addInitScript(()=>{
    const send=Worker.prototype.postMessage;
    Worker.prototype.postMessage=function(msg,...rest){
      if(window.plant && msg.op==='request') {
        setTimeout(()=>this.dispatchEvent(new MessageEvent('message',{data:{id:msg.id,failed:'planted'}})),250);
        return;
      }
      return send.call(this,msg,...rest);
    };
  });
  await p.goto(url+'#whatif='+encodeURIComponent(spec));
  await p.waitForSelector('#scenario.hypothetical');
  await p.evaluate(()=>{window.plant=true});
  const [busy,answer]=await timed(p,[{kind:'busy'},{kind:'answered'}],()=>p.locator('article.circuit button.switch:not([aria-disabled="true"])').first().click());
  console.log('busy?',Number.isFinite(busy),'answer?',Number.isFinite(answer),'message:',await p.locator('#error').textContent());
  if (Number.isFinite(answer)) process.exitCode=1;
} finally {await b.close()}
JS
```

```text
busy? true answer? true message: This browser cannot run the what-ifs on this page, so it shows the facts as recorded.
[assertion rc=1]
```

Fix → Require the clicked result, including expected normalized overrides and no error/off/stop state; surface failure as a failed step.

### reviewer-17-F13 · major · First view stops before paint

`web/app.js:1068–1072` + `tools/scale-gui.mjs:154–174` (U-time: navigation → board painted). The mark runs in the first requestAnimationFrame callback after mutations. Chromium can still be inside that pre-paint callback while the reported timestamp is already fixed. F86 fixed the start of this interval only. A controlled delay after the mark in the same callback on the actual export proves the timer is early, independent of host speed. Expected: no earlier than the end of the callback before paint.

```bash
node tools/scale.mjs whatif 6 "$d/t"
"$real" export --html "$d/page.html" --trace "$d/t/trace.json" --project "$d/t/project" >/dev/null || exit
node --input-type=module - "$d" <<'JS'
import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {chromium} from '@playwright/test';
const dir=process.argv[2], s=readFileSync('tools/scale-gui.mjs','utf8');
const src=s.slice(s.indexOf('async function timed('),s.lastIndexOf('/**',s.indexOf('async function heap(')));
const {first,timed}=await import('data:text/javascript,'+encodeURIComponent('const patience=5000;'+src+';export {first,timed};'));
const b=await chromium.launch();
try {
  const p=await b.newPage();
  const url=pathToFileURL(dir+'/page.html').href;
  const spec=readFileSync(dir+'/t/whatif.txt','utf8');
  await p.addInitScript(()=>{
    const mark=performance.mark.bind(performance);
    performance.mark=(name,...args)=>{
      const r=mark(name,...args);
      if(name==='fvtrace:painted') {
        const until=performance.now()+250;
        while(performance.now()<until) {}
        window.beforePaint=performance.now();
      }
      return r;
    };
  });
  const ms=await first(p,url);
  const before=await p.evaluate(()=>window.beforePaint);
  console.log({reported:ms,stillInFrameCallback:before});
  if (ms<before) process.exitCode=1;
} finally {await b.close()}
JS
```

```text
{ reported: 111.3999999910593, stillInFrameCallback: 361.5 }
[assertion rc=1]
```

Fix → Use a post-paint barrier, e.g. a second animation frame after the frame that first sees the board, with a regression probe that delays the first frame.

### reviewer-17-F14 · major · Rounded samples are graded instead of measured durations

`tools/scale-gui.mjs:49–52`; `tools/scale-page.mjs:26`; `tools/scale.sh:99,298–299,319–335` (P-time, P-evidence, U-time). Before `fastest` and `doubling` can grade them the GUI loses sub-ms, the page/server lose sub-centisecond precision; GNU time `%e` is also coarse. VI-2 corrected the ratio’s final rounding, not its already-rounded operands. Below, the exact production GUI serializer reports all three U-time values 0.4 ms over their limits as equal to them. Expected: each above-bound sample must fail (or be reported ungradable), not a pass.

```bash
sed -n '/^function row(/,/^}/p' tools/scale-gui.mjs >"$d/round.mjs"
cat >>"$d/round.mjs" <<'JS'
for(const m of ['served','page']) {
  row('gui:'+m+':first',40,10,1048576);
  row('gui:'+m+':select',100.4,.1,1048576);
  row('gui:'+m+':details',1000.4,1,1048576);
  row('gui:'+m+':busy',90,.1,1048576);
  row('gui:'+m+':whatif',10000.4,10,1048576);
}
row('gui:page:startup',50,10,1048576);
JS
bash tools/scale.sh --assert --runs 1 --n 3 --gui "$d/round.mjs" wide >"$d/log"; rc=$?
grep -E 'FAIL|gui:served:(select|details|whatif)|^scale:' "$d/log"; echo rc=$rc
[[ $rc != 0 ]]
```

```text
wide                3      1240 gui:served:select           0     0.100         -        1           0 0.100
wide                3      1240 gui:served:details          0     1.000         -        1           0 1.000
wide                3      1240 gui:served:whatif           0    10.000         -        1           0 10.000
scale: every graded run within its bounds
rc=0
[assertion rc=1]
```

Fix → Keep high resolution through grading, round only for display, and explicitly handle sub-resolution growth denominators.

### reviewer-17-F15 · major · An empty or broken page answer passes

`tools/scale-page.mjs:43–48` (E-request; P-evidence and Acceptance: the page engine answers at the graded sizes). A string lacking the leading problem signature is treated as success. The production `ask` below counts a problem as failed (control), but accepts an empty answer and non-JSON. This bypasses the page measurement even if the ordinary differential suite would catch the same fault on smaller inputs. Expected: all three fail.

```bash
node --input-type=module >"$d/rows" <<'JS'
import {readFileSync} from 'node:fs';
const s=readFileSync('tools/scale-page.mjs','utf8');
const {ask}=await import('data:text/javascript,'+encodeURIComponent(s.slice(s.indexOf('const mark ='),s.lastIndexOf('const m = mark();'))+';export {ask};'));
for(const out of ['{"problem":{}}','', 'not JSON']) ask('page:action',{request:()=>out},{whatif:'',action:'suppose:E0'});
JS
cat "$d/rows"; awk '$2==0{exit 1}' "$d/rows"
```

```text
page:action 1 0.00 0.00 56752 14
page:action 0 0.00 0.00 56752 0
page:action 0 0.00 0.00 56752 8
[assertion rc=1]
```

Fix → Validate one expected answer document + kind and requested item outside the measured interval; fail malformed/empty output.

### reviewer-17-F16 · major · Server process failure is discarded after the last answer

`tools/scale.sh:157–159,194–198,207–212` (P-evidence; fast.md session exit precedence). Unlike page/gui, the serve session never records its exit status. A server returns its last 200 then exits 7. `wait` is ignored, every request passes, the session counts as success. F21 covered late page/gui failure only. Expected: abnormal server death disqualifies this session; the deliberate shutdown signal alone is normal.

```bash
cat >"$d/bin" <<'SH'
#!/bin/bash
if [[ $1 != serve ]]; then exec "$real" "$@"; fi
exec python3 -I - <<'PY'
import os,signal
from http.server import BaseHTTPRequestHandler,HTTPServer
signal.alarm(10); signal.signal(signal.SIGTERM,signal.SIG_IGN)
class H(BaseHTTPRequestHandler):
 def do_POST(self):
  import json
  req=json.loads(self.rfile.read(int(self.headers['Content-Length'])))
  self.send_response(200); self.end_headers(); self.wfile.write(b'{}')
  if 'action' in req:
   open(os.environ['FAILFILE'],'w').write('exiting 7')
   raise SystemExit(7)
 def log_message(self,*args): pass
s=HTTPServer(('127.0.0.1',0),H)
print(f'Open http://fvtrace.localhost:{s.server_port}/#token=00',flush=True)
s.serve_forever()
PY
SH
chmod +x "$d/bin"
cat >"$d/gui.mjs" <<'JS'
for (const m of ['served','page']) for (const s of ['first','select','details','busy','whatif',...(m==='page'?['startup']:[])])
  console.log('gui:'+m+':'+s+' 0 0.010 - 1024 0 0.1');
JS
FAILFILE="$d/failed" bash tools/scale.sh --assert --bin "$d/bin" --gui "$d/gui.mjs" --n 3 --runs 1 wide >"$d/log"; rc=$?
grep -E 'FAIL| serve:action |^scale:' "$d/log"; echo rc=$rc; cat "$d/failed"; echo
[[ $rc != 0 ]]
```

```text
wide                3      1240 serve:action                0      0.01      0.01       19           2 0.01
scale: every graded run within its bounds
rc=0
exiting 7
[assertion rc=1]
```

Fix → Distinguish an intentional shutdown from a failed child exit; apply serve.rc to every row and run mark.

### reviewer-17-F17 · major · U-time omits action clicks and selection during evaluation

`tools/scale-gui.mjs:262–314` (U-time, Decisions GUI responsiveness + Exported page engine in a Worker). The selection waits for idle, the driver clicks only a symbol for a what-if, and the fresh-page startup click times just the answer. The real outcomes trace has an experiment action. Observing all clicks and served requests shows no claim selection during an active request and no action request. `tests/e2e/export.spec.js:307–325` checks a held answer functionally at 1 s, not U-time’s 0.1 s at cap. Expected: these bounded paths are exercised, not left unmeasured.

```bash
node tools/scale.mjs outcomes 4 "$d/t"
"$real" export --html "$d/page.html" --trace "$d/t/trace.json" --project "$d/t/project" >/dev/null || exit
node --input-type=module - "$real" "$d/t" "$d/page.html" <<'JS'
import {chromium} from '@playwright/test';
const launch=chromium.launch.bind(chromium);
let selectedBusy=0,actions=0,selects=0;
chromium.launch=async opts=>{
 const b=await launch(opts);
 const newContext=b.newContext.bind(b);
 b.newContext=async opts=>{
  const c=await newContext(opts);
  await c.exposeFunction('probeClick',(busy,isClaim)=>{if(isClaim){selects++; if(busy) selectedBusy++}});
  await c.addInitScript(()=>{
   document.addEventListener('click',e=>window.probeClick(document.body.hasAttribute('aria-busy'),!!e.target.closest('article.circuit .claim-head .tag-id .ref')),true);
  });
  c.on('request',r=>{if(r.method()==='POST' && r.postDataJSON().action)actions++});
  return c;
 };
 return b;
};
await import('./tools/scale-gui.mjs');
console.log({selects,selectedBusy,servedActions:actions});
if (!selectedBusy || !actions) process.exitCode=1;
JS
```

```text
gui:served:first 0 0.103 - 2802 0 10
gui:served:select 0 0.028 - 2802 0 0.1
gui:served:details 0 0.047 - 2802 0 1
gui:served:busy 0 0.033 - 2802 0 0.1
gui:served:whatif 0 0.047 - 2802 0 10
gui:served:experiment 0 0.047 - 2802 0 1
gui:page:first 0 0.094 - 2884 0 10
gui:page:select 0 0.029 - 2884 0 0.1
gui:page:details 0 0.047 - 2884 0 1
gui:page:busy 0 0.032 - 2884 0 0.1
gui:page:whatif 0 0.047 - 2884 0 10
gui:page:experiment 0 0.047 - 2884 0 1
gui:page:startup 0 0.096 - 2230 0 10
{ selects: 4, selectedBusy: 0, servedActions: 0 }
[assertion rc=1]
```

Control: the same trace actually offers actions.

```bash
node tools/scale.mjs outcomes 4 "$d/t"; "$real" eval --project "$d/t/project" --trace "$d/t/trace.json" | jq -c '.actions | map(.id)'
```

```text
["suppose:E0","suppose:E1","suppose:E2","suppose:E3","success:R0","plan:C0","plan:C1","plan:C2","plan:C3"]
```

Fix → Grade selection with an evaluation in flight and the busy/result pair of an actual action where offered; retain idle selections and the present startup row.

### reviewer-17-F18 · minor · The host log does not rank all processes

`tools/scale-host.mjs:9` and `.claude/rules/fast.md:45` both say `the 3 busiest processes` (`rg -Fn`). Actual `tools/scale-host.mjs:144–148` iterates only PIDs present at the end of the sampling window; `j - (last.procs.get(pid)?.[1] ?? j)` (matched) assigns zero to every new PID. Any short-lived process can consume the whole window and be invisible. The telemetry is not graded; this affects claims about what it can explain.

Fix → Describe top as CPU deltas for the busiest other processes visible at both samples; state the short-process blind spot.

## Register

- `.claude/rules/fast.md:45`: clarify whether “a change here” includes the timing tools themselves (e.g. 3974ae3 checks its ungraded shapes + probes, not two revisions of the unchanged binary).

## Obstacles

- Scope: vflab only, small n; no reference-host result, full gate, full probe suite, CI, release or mutation campaign (MAIN). Shell archive search rejected control-character escapes in initial word-boundary patterns; repeated as plain alternation against both specified globs (rc 0).
- An auxiliary git grep expression lost an escaped parenthesis; recovered the same evidence by filtering the full responsive.spec.js read. Initial diff/contract result display cut: recovered omitted ranges from the saved strings; ancillary history and caller output filtered to M9.
- L-fast4: inspected all seven M9-touching commits since a476cf0. Treated before/after binary evidence as applying to fast-path changes, not a binary-unchanged adjustment to supplemental workloads. Reuses: 1fa9643 recorded parity and deferred reference timing; maintain-deferred-7 records the reference close. Did not rebenchmark earlier revisions.
- The first custom browser test slice used a multiline comment as a one-line boundary and included driver startup (`ReferenceError: mkdtempSync is not defined`). Neither result counted; corrected the boundary before `heap`, then both real-export tests ran (F12–F13). The first missing-items test used wide: its later plan exited 2, so it did not certify success. Reuses has no text plan; F3 gives the valid control and false green.
- Proof scope: successful controls exercise the real 3a01d43 binary; stand-ins and plants are named in each witness. No original v1 binary was used; its oracles are tested with stand-ins. The native pair for F3 is the same revision with a failed registry; before/after binaries and full unmodified parity are MAIN’s checks. This is a review of the evidence path, not proof that any past timing decision changed. Temporary comparison paths shortened to `$d` in output.
- Severity follows the earlier F21/F84 treatment: these are outside the per-commit gate (ops.md:10), not a demonstrated product-verdict defect. No new scope, timing threshold or sampling method chosen. No additional access, sign-in or toolchain blocker.

reviewer-17-DONE-1
