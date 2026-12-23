# reviewer-11 — M6 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-11-F5, reviewer-11-F6, reviewer-11-F11, reviewer-11-F12, reviewer-11-F13, reviewer-11-F15 | All M6 sources and tests + export/receipt/CLI/Worker/ABI/CI seams. Actual bundle and HTML, rebuilds, native and browser tests, fault controls below. |
| K | reviewer-11-F4 | Read module, test and builder call sites. Parallel fetch + compile, request serialization and per-snapshot lifetime fit; duplicate test case. |
| S | reviewer-11-F1, reviewer-11-F2, reviewer-11-F3, reviewer-11-F10 | Checked state transfer, marker reuse, E-build link flags and differential coverage vs source + actual ABI. Historical measurements not rerun. |
| V | reviewer-11-F7, reviewer-11-F8, reviewer-11-F9, reviewer-11-F10, reviewer-11-F11, reviewer-11-F14 | Read Lean/native, Node + Chromium runner wiring; ran 19 probes; inspected test history and property/mutation records. Added isolated red controls. |
| L-lean8 | pass | Quoted declarations, driver, `lake build` sites. Removing driver guillemets fired `lake test` (“invalid test driver”); both CLI spellings build as prior L-lean6 found. |
| L-wasm1 | reviewer-11-F5, reviewer-11-F12 | Lake traces builder + closure + declared inputs; `wasm-build-step` fired. Atomic license publication and downstream object invalidation fail independent controls. |
| L-wasm2 | pass | Traversed Snapshot import graph (20 local modules); no Std or FFI import. Read Lake transImports + generated C paths; prior F74-3 separates unreachable externs from link failures. |
| L-wasm3 | reviewer-11-F14 | All five platform lines, runtime, libuv, SHA manifests, patch and CMake tag inspected; manifest and archive plants fire, but disabling transfer bounds passes both Wasm areas. |
| L-wasm4 | reviewer-11-F11 | Patch byte-equal to the 4.37 runtime diff; module imports random_get. Console-line probe fires; partial stderr is missed. |
| L-wasm5 | pass | Verified generated header omits LEAN_MIMALLOC and `-sMALLOC=mimalloc` link requirement. `wasm-allocator` fired rc 1 on dlmalloc. E-build text conflict → F3. |
| L-wasm6 | reviewer-11-F8 | Actual module 11 permitted imports and required memory + 6 functions present; bridge signature matches generated C. `wasm-import` + `wasm-warning` fire; import oracle plant survives. |
| L-wasm7 | reviewer-11-F12 | Read link order, relative flags, gzip and deterministic-build script. Gzip MTIME plant fired; changed generated header reused 735 objects. Restored wasm 90ee2d6e… matches bcd93fc. |
| L-wasm8 | reviewer-11-F7 | Checked both workflow callers, composite action, `provision` probe and own unconditional-cache plant. |
| L-wasm9 | pass | `bash tools/gate-probe.sh provision engine wasm` → 19/19 (each plant rc 1), including all five wasm probes + console-line panic; see separate differential coverage finding. |
| F: Sharing | reviewer-11-F5 | Synthetic export, real CLI pin + two bundle copies, cmp with and without final-write failure. |
| F: Exported page engine in a Worker | reviewer-11-F15 | Real page: Playwright 24/24 passes (one Worker, selection during pending answer, CSP, offline + failure cases). Malformed details crosses the queue guard. |
| F: Stop | reviewer-11-F6 | Real exported page, pending legacy request, clicked Stop after the button appeared. |
| F: Exported page without WebAssembly | reviewer-11-F6 | Real exported page without WebAssembly, same legacy action as the successful control. |

At 3a01d433b5096c6fc30f80ca933dd1c5d7a72cb0. All file:line anchors relative to <reviewer-11-tree>. Runs via `bash <work-tree>/.scratch/review/vf.sh reviewer-11 '…'` with `FVTRACE_HOME` under a fresh `mktemp -d`, removed at EXIT. Scope = M6 from the fixed ledger: export + bundles, engine + Worker, Lake + build/pins + tests.

Counts: 0 blocker · 4 major · 11 minor. For a red command, pass one `bash` block verbatim as argument 2 to the runner above (`bash <work-tree>/.scratch/review/vf.sh reviewer-11 "$(cat /absolute/path/to/block)"`). Each `text` block quotes the relevant output, including the per-test rc printed by the wrapper. For text findings use `rg -Fn` on the literal quoted fragment. No tracked edit is required locally.

### File groups × lens

| M6 group | C | K | S | V | F |
|---|---|---|---|---|---|
| Export, bundle, asset embeds + CLI seam | F5 | pass | F2 | pass | F5 |
| Lake, builder, lock, pinning, runtime patch + CI cache | F5 F12 | pass | F1 F3 | F7 F8 F14 | F5 |
| C entry, JS host, Worker + page consumer | F6 F11 F15 | pass | F2 | F11 | F6 F15 |
| Lean Export/Wasm tests + Node/Chromium suites | F13 | F4 | F10 | F8 F9 F10 F11 F14 | n/a — tests are evidence |

## Findings

### reviewer-11-F1 — The reproducibility script reuses verified inputs, not fresh verification (minor)

`tools/wasm-repro.sh:6` says `the build verifies them again`. Lines 17–19 copy the extracted folders **and** their `.verified` siblings (`emsdk-*`, `lean-runtime-*`, `libuv-*`). `FvtraceWasm/Build.lean:94–98,153–156,194` accepts these by folder + matching marker, before hashing either download or tree. E-build permits this. The two builds test deterministic compilation and linking from shared trusted inputs, not a repeat of input verification. Fix → describe marker reuse in the script.

### reviewer-11-F2 — The snapshot and bridge descriptions still name a different adapter (minor)

`.agent/contracts/kernel.md:151,153` → `Snapshot.ofLoaded`, ``a Lean `IO.Ref` `` do not describe this adapter. `Fvtrace/Export.lean:131` defines `def snapshot (l : Session.Loaded)`; `Fvtrace/Snapshot.lean:72–116` passes pure state; `c/page_engine.c:15,48–51,70–73` stores and replaces `static lean_object *engine = NULL;`. `Fvtrace/Snapshot.lean:7` points to `E-snap, E-eval` (now E-request + E-state). `c/page_engine.c:3` says `a NUL inside a what-if must reach Lean as it does from the command line`; argv cannot hold NUL, as E-request + `TestMain.lean:7` (`a command line cannot carry`) state. The same C header (:1) says `compiled to WebAssembly alone`, but `tools/fuzz.sh:82,89` now compiles and links this very file for the native page campaign (`tools/fuzz/driver.c:36,55,62`). Fix → distinguish production and test builds; name `Export.snapshot`, C instance state and JSON test hook; remove obsolete E-eval reference.

### reviewer-11-F3 — The allocator contract contradicts the build (minor)

`.agent/contracts/kernel.md:156` E-build says `no GMP, no mimalloc`. `FvtraceWasm/Build.lean:316` requires `-sMALLOC=mimalloc`; `:436` explicitly rejects modules without its marker. `.claude/rules/wasm.md` Allocator distinguishes the two settings. Fix → specify no `LEAN_MIMALLOC` runtime mode, **with** Emscripten mimalloc at link.

### reviewer-11-F4 — One missing-export plant runs twice (minor)

`Tests/Wasm.lean:74–76` hard-codes the missing `fvtrace_answer` case. Lines 80–83 generate the identical label, module and expectation for each contract export, including `fvtrace_answer` at :35; :84–88 run both. K / late.md Cleanup. Prior F65 required an independent literal export list, not a duplicate. Fix → retain the full independent map; remove the redundant item.

### reviewer-11-F5 — Bundle and license output report success after buffered writes fail (major)

`Fvtrace/Export.lean:206–213,237` ends `copyFile` without flushing `o`. A short last block can stay buffered until handle teardown; that error never reaches `Fvtrace/Cli.lean:1004`. Decisions Sharing + `README.md:262` promise copies, and `Tests/Export.lean:164` requires byte equality. Linux file-size limit below the final short block reproduces a failed final write without filling a disk. The unrestricted control compares equal; with the limit, `export` still claims success and truncates the pinned artifact. Original intact. Prior F15 covers temporary cleanup on reported failures, not this lost error. Fix → flush explicitly before declaring success; propagate failure as I/O rc 2 and check all bundle outputs.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
f=.lake/build/bin/fvtrace
cp -r examples/synthetic/project "$t/p"
cp tests/fixtures/synthetic.trace.json "$t/trace"
a=proofs/Contrast.lean
truncate -s 17000 "$t/p/$a"
args=(--project "$t/p" --trace "$t/trace")
"$f" pin "${args[@]}"
"$f" export --bundle "$t/good" "${args[@]}"
cmp "$t/p/$a" "$t/good/project/$a"
(trap '' XFSZ; ulimit -f 16; "$f" export --bundle "$t/out" "${args[@]}") || exit 0
echo 'export rc=0'
wc -c "$t/p/$a" "$t/out/project/$a"
cmp "$t/p/$a" "$t/out/project/$a"
```

```text
/tmp/tmp.FsqpyV96Mm/trace: pinned against /tmp/tmp.FsqpyV96Mm/p
Wrote the bundle /tmp/tmp.FsqpyV96Mm/good.
Wrote the bundle /tmp/tmp.FsqpyV96Mm/out.
export rc=0
17000 /tmp/tmp.FsqpyV96Mm/p/proofs/Contrast.lean
16384 /tmp/tmp.FsqpyV96Mm/out/project/proofs/Contrast.lean
33384 total
cmp: EOF on ‘/tmp/tmp.FsqpyV96Mm/out/project/proofs/Contrast.lean’ after byte 16384, in line 2
bundle rc=1
```

Same failure at `Fvtrace/Export.lean:239–240`: Lean 4.37 `Init/System/IO.lean` implements `IO.FS.writeFile` with `Handle.mk` + `h.putStr content`, no flush. A nominally successful bundle contains a truncated JSON document (the bundle is unreadable):

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
f=.lake/build/bin/fvtrace
args=(--project examples/synthetic/project --trace tests/fixtures/synthetic.trace.json)
"$f" export --bundle "$t/good" "${args[@]}"
wc -c "$t/good/trace.json"
(trap '' XFSZ; ulimit -f 4; "$f" export --bundle "$t/out" "${args[@]}") || exit 0
echo 'export rc=0'
wc -c "$t/out/trace.json"
cmp "$t/good/trace.json" "$t/out/trace.json"
```

```text
Wrote the bundle /tmp/tmp.WTRlqsOzlL/good.
5282 /tmp/tmp.WTRlqsOzlL/good/trace.json
Wrote the bundle /tmp/tmp.WTRlqsOzlL/out.
export rc=0
4096 /tmp/tmp.WTRlqsOzlL/out/trace.json
cmp: EOF on ‘/tmp/tmp.WTRlqsOzlL/out/trace.json’ after byte 4096, in line 180
trace rc=1
```

`FvtraceWasm/Build.lean:356` uses the same writer inside `writeAtomic`, so the temporary can replace **a complete licenses.txt** with a truncated one. E-page requires a complete text per license. `Build.licenses` first writes the normal file to a scratch directory and `cmp` passes. With a limit at the last full 4 KiB block it again returns success, replacing that file with a shorter one. Audit sibling `IO.FS.writeFile` uses in the builder (:155,180–181,213,239–247,269,312); I did not separately force failures there.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
cat >"$t/Lic.lean" <<'LEAN'
import FvtraceWasm
open FvtraceWasm System
def main (args : List String) : IO Unit := do
  let [lean, install, out] := args | throw (IO.userError "args")
  let cfg : Build.Config := { root := ".", cache := ".", lean, leanSrc := ".",
                              out, githash := "", appC := #[] }
  Build.licenses cfg install
LEAN
export LEAN_PATH="$PWD/.lake/build/lib/lean"
args=(--run "$t/Lic.lean" "$(lean --print-prefix)/bin/lean" .lake/build/wasm/emsdk-*/install "$t/engine.b64")
lean "${args[@]}"
file=.lake/build/wasm/licenses.txt
cmp "$file" "$t/licenses.txt"
blocks=$(( $(wc -c < "$file") / 4096 * 4 ))
(trap '' XFSZ; ulimit -f "$blocks"; lean "${args[@]}") || exit 0
echo 'Build.licenses rc=0'
wc -c "$file" "$t/licenses.txt"
cmp "$file" "$t/licenses.txt"
```

```text
Build.licenses rc=0
34019 .lake/build/wasm/licenses.txt
32768 /tmp/tmp.npWFsHJzmH/licenses.txt
66787 total
cmp: EOF on ‘/tmp/tmp.npWFsHJzmH/licenses.txt’ after byte 32768, in line 583
rc=1
```

### reviewer-11-F6 — Legacy action links overwrite Stop, fallback and valid empty expansions (major)

`web/app.js:656–665`: `legacy` infers a refused action from `!view.spec` after `await load`. An absent engine, Stop and a successful expansion to the recorded state all leave the spec empty. The handler replaces the required engine notice or valid result with a false claim that the action does not exist. Breaks E-gui, V-action (`ω′ = []` is success), U-busy and Decisions Stop + Sharing. Earlier CORR-2 and CORR-5 concern precedence and damage, not this branch. Fix → route the legacy refusal text only on an actual `action` problem for the current request; preserve valid empty results, terminal notices and newer requests. Control below: the real engine on this link works.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
node --input-type=module <<'JS'
import {chromium} from '@playwright/test';
import {writeFileSync} from 'node:fs';
import {exportedPage} from './tests/engine/cases.mjs';
const b=await chromium.launch();
try {
 const html=process.env.FVTRACE_HOME+'.html';
 writeFileSync(html,exportedPage());
 for(const mode of ['real','off','stop']) {
   const p=await b.newPage({offline:true});
   await p.addInitScript(mode=>{
     if(mode==='off') Object.defineProperty(globalThis,'WebAssembly',{value:undefined});
     if(mode==='stop') globalThis.Worker=class extends Worker {
       postMessage(m){ if(m.op!=='request') super.postMessage(m); }
     };
   },mode);
   await p.goto('file://'+html+'#action=suppose%3AO2');
   if(mode==='stop') await p.locator('#stop').click({timeout:30000});
   await p.waitForFunction(()=>!document.body.hasAttribute('aria-busy'));
   const e=await p.locator('#error').innerText();
   console.log(mode,new URL(p.url()).hash,JSON.stringify(e));
   if(mode==='real'?!p.url().includes('whatif=O2%3Dchecked'):
       !e.startsWith(mode==='off'?'This browser cannot run':'You pressed Stop')) process.exitCode=1;
   await p.close();
 }
} finally {await b.close()}
JS
```

```text
real #whatif=O2%3Dchecked ""
off #q=Q1 "This page holds no what-if \"suppose:O2\", so it shows the facts as recorded."
stop #q=Q1 "This page holds no what-if \"suppose:O2\", so it shows the facts as recorded."
legacy rc=1
```

Same root without a fault: E1 raises nothing because its successful fact already holds. `eval --action success:E1` accepts the action, returning the recorded envelope; the page denies it exists.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
f=.lake/build/bin/fvtrace
p=examples/synthetic/project
jq '.experiments[0].success={O1:"proved"}' examples/synthetic/trace.json > "$t/trace.json"
"$f" eval --project "$p" --trace "$t/trace.json" --action success:E1 | jq -c '{mode,overrides}'
"$f" export --project "$p" --trace "$t/trace.json" --html "$t/home.html"
node --input-type=module <<'JS'
import {chromium} from '@playwright/test';
const b=await chromium.launch();
try {
 const p=await b.newPage({offline:true});
 await p.goto('file://'+process.env.FVTRACE_HOME+'.html#action=success%3AE1');
 await p.waitForFunction(()=>!document.body.hasAttribute('aria-busy'));
 const msg=await p.locator('#error').innerText();
 console.log(new URL(p.url()).hash,JSON.stringify(msg));
 if(msg.includes('no what-if')) process.exitCode=1;
} finally {await b.close()}
JS
```

```text
{"mode":"recorded","overrides":[]}
Wrote /tmp/tmp.XWNTQ38BFS/home.html: the claims of <reviewer-11-tree>/examples/synthetic/project. Its what-ifs run in the browser.
#q=Q1 "This page holds no what-if \"success:E1\", so it shows the facts as recorded."
noop rc=1
```

### reviewer-11-F7 — The weekly cache gate inspects the caller but not the step that restores the cache (minor)

`tools/gate.sh:413–420,438–442` (`provision` under `fanout`) verifies the cache key, paths and inputs supplied by workflows, not that `.github/actions/page-engine/action.yml:25` honors the cache switch. L-wasm8 says weekly runs skip the cache and that `fanout` checks skipped runs. With the actual cache step unconditional, the gate check still passes. Prior F74-2 checked missing key parts, not the composite action condition. Fix → check that the cache step is gated by the input and that a miss triggers cleanup; plant broken conditions. This is a test gap; the shipped workflow has the guard.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
a=.github/actions/page-engine/action.yml
cp "$a" "$t/saved"
trap 'cp "$t/saved" "$a"; rm -rf -- "$t"' EXIT
run(){ bash -c 'source tools/gate.sh; fanout'; }
run || exit 2
sed -i "s/^      if: inputs.cache == 'true'$/      if: always()/" "$a"
grep -n 'if: always()' "$a"
if run; then echo FAIL-weekly-cache; exit 1; fi
```

```text
25:      if: always()
FAIL-weekly-cache
cache rc=1
```

### reviewer-11-F8 — The import oracle is derived from the list under test (minor)

`Tests/Wasm.lean:30,61–66` constructs the passing import set **and** its expected count from `Binary.allowedImports`; :68–73 checks only one alien name and one wrong kind. Prior F65 corrected the parallel export issue (contract list at :33–35). `kernel.md` E-build and `web/engine.js:65–113` enumerate the permitted imports. Adding another name to the checker causes it to accept that unsupported import while all 66 pure checks pass. Plant below renames the copied namespace, adds one name, then points the same suite to the copy. Fix → compare the production set directly to an independent contract literal and test rejection of non-members.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
{
 head -2 Tests/Wasm.lean
 sed 's/FvtraceWasm.Binary/FvtraceWasm.Plant/g; s/\[("env", "emscripten_notify_memory_growth")\]/[("env", "emscripten_notify_memory_growth"), ("env", "notProvided")]/' FvtraceWasm/Binary.lean
 tail -n +3 Tests/Wasm.lean | sed 's/Binary\./Plant./g'
 cat <<'LEAN'
def main : IO UInt32 := do
  let r ← Tests.exec Tests.Wasm.pureTests
  let rc ← Tests.report r
  let extra := Tests.Wasm.importFn "env" "notProvided"
  let bad := Tests.Wasm.moduleOf [extra] Tests.Wasm.goodExports
  let missed := (Tests.Wasm.problemsOf bad).toOption == some []
  IO.println s!"accepted env.notProvided={missed}; pureTests rc={rc}"
  return if missed && rc == 0 then 1 else 0
LEAN
} >"$t/Test.lean"
lake env lean --run "$t/Test.lean"
```

```text
66/66 checks passed (slowest: )
accepted env.notProvided=true; pureTests rc=0
importer rc=1
```

### reviewer-11-F9 — Differential failures do not print their random seed (minor)

`tests/engine/engine.test.mjs:22,89–91,156`, `tests/e2e/engine.spec.js:16,105`: the effective seed is logged only after success. `testing.md:21` requires the fixed seed to be printed on failures; E-wasm also calls for the seed + count. An exception on call 50 hits a generated synthetic case (five page specs, then the synthetic case with 12 one-click actions and 21 fixed specs before the random draws). Control `grep` first requires the planted exception; expect the failure output to contain the seed at least once. It contains it zero times. Fix → record seed in the test title or failure context before generating and evaluating cases.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
cat >"$t/bad.mjs" <<'JS'
const real=WebAssembly.instantiate.bind(WebAssembly);let calls=0;
WebAssembly.instantiate=async(b,i)=>{
 const {module,instance}=await real(b,i), x=instance.exports;
 return {module,instance:{exports:{...x,fvtrace_answer(...a){
    if(++calls===50)throw Error('seed-probe'); return x.fvtrace_answer(...a);
 }}}};
};
JS
FVTRACE_ENGINE_SEED=7766554 node --import "$t/bad.mjs" --test --test-name-pattern='every case' tests/engine/engine.test.mjs >"$t/red" 2>&1
rc=$?; echo test-rc=$rc; grep -F 'seed-probe' "$t/red" || exit 2
grep -cF '7766554' "$t/red"
```

```text
test-rc=1
  AssertionError [ERR_ASSERTION]: synthetic, what-if "M1=assumed": the engine failed (Error: Error: seed-probe)
0
seed rc=1
```

### reviewer-11-F10 — The coverage description omits action and item sampling (minor)

`.agent/contracts/kernel.md:155` promises `every one-click action expanded (+ its envelope = the one for its what-if), the details of every item of each kind` on the examples, fixtures and large input. `tests/engine/cases.mjs:152–167,463–465` selects `large ? xs.slice(0, 3) : xs` for actions, claims, experiments and facts on both large cases. The 12,000-claim case lists 12,000 actions on the native engine here. `tests/engine/engine.test.mjs:135–148` compares action and expanded-spec envelopes only on `the first four one-click actions` and only natively. `actionSpecs` (:190–199) generates specs for small cases but makes no equality assertion. `tests/e2e/engine.spec.js:54–57,98–102` compares the sampled sequence to native, not every action to its expansion. Fix → describe measured coverage exactly; check action vs spec on every small case and explicitly bound the large-case sample. Retain exhaustive native comparisons in their own scopes.

### reviewer-11-F11 — The differential misses engine stderr without a trailing newline (minor)

`web/engine.js:81–89` keeps the tail of `fd_write(2, …)` in `pending[2]` forever if there is no LF. `tests/engine/engine.test.mjs:45–47,84–85,99–101,151–152` and `tests/e2e/engine.spec.js:23–26,104` observe only `console.error`, so a real accepted byte is invisible. E-wasm + L-wasm4 require no output at all. Earlier F67 checks up to the last load, but only complete lines; `tools/gate-probe.sh:708` calls `console.error` directly and skips the delivery path. Plant takes the same seventh-answer approach but invokes the real WASI host function with byte X and no newline. Fix → observe all nonempty fd 2 writes at the loader boundary in both differential tests, without requiring the production console to print one line per chunk. Exercise that route in the probe.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
cat >"$t/partial.mjs" <<'JS'
const real=WebAssembly.instantiate.bind(WebAssembly); let calls=0;
WebAssembly.instantiate=async(bytes,imports)=>{
 const {module,instance}=await real(bytes,imports), x=instance.exports;
 return {module,instance:{exports:{...x,fvtrace_answer(...args){
   if(++calls===7){
     const a=x.fvtrace_alloc(16), v=new DataView(x.memory.buffer);
     v.setUint32(a,a+12,true); v.setUint32(a+4,1,true); v.setUint8(a+12,88);
     const rc=imports.wasi_snapshot_preview1.fd_write(2,a,1,a+8);
     console.log('fd_write stderr: rc='+rc+' written='+v.getUint32(a+8,true));
     x.fvtrace_free(a);
   }
   return x.fvtrace_answer(...args);
 }}}};
};
JS
if node --import "$t/partial.mjs" tests/engine/engine.test.mjs; then echo FAIL-accepted-stderr; exit 1; fi
```

```text
fd_write stderr: rc=0 written=1
engine differential (Node): 1149 answers on 22 snapshots equal, seed 20261022
✔ the exported page's engine answers every case as the native engine does (35384.158954ms)
engine requests (Node): 731 answers equal, seed 20261022
✔ the engine answers every request sequence as the native engine does (163065.144779ms)
ℹ tests 2
ℹ suites 0
ℹ pass 2
ℹ fail 0
ℹ cancelled 0
ℹ skipped 0
ℹ todo 0
ℹ duration_ms 198501.315714
FAIL-accepted-stderr
stderr rc=1
```

### reviewer-11-F12 — Generated runtime headers do not invalidate cached engine objects (major)

`FvtraceWasm/Build.lean:235–248,408–418`: `headers` rewrites `lean/config.h`, `lean/version.h` and `githash.h` on each build. The object key includes the include **directory name** but omits the generated contents. A change in the generator reruns the Lake step but reuses all 735 objects. E-build + L-wasm7 require objects from the right source, flags and toolchain; the comment at :408 explicitly says `Everything a header or the compiler contributes`. Fresh compilation must reject the `#error` directive in a header that Lean C includes. The incremental build accepts it. Prior F33 fixed another instance (native HACL headers), not these WebAssembly objects. Fix → hash the emitted header texts into the toolchain key. Rebuild after restoring the generator.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
b=FvtraceWasm/Build.lean
cp "$b" "$t/build"
trap 'cp "$t/build" "$b"; rm -rf -- "$t"' EXIT
lake build FvtraceEngine >/dev/null
sed -i 's/#define LEAN_IS_STAGE0 0/#error header-change-is-live/' "$b"
lake build FvtraceEngine >"$t/out" 2>&1 || { tail -10 "$t/out"; exit 0; }
grep -F 'header-change-is-live' .lake/build/wasm/include-*/lean/config.h
grep -F 'compiled,' "$t/out"
echo FAIL-unchanged-objects; exit 1
```

```text
#error header-change-is-live
fvtrace-wasm: 36 runtime + 699 C sources: 0 compiled, 735 reused
FAIL-unchanged-objects
header rc=1
```

Independent preprocessor control (compiles nothing; declared includes bind the same header):

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
rt=$(find .lake/build/wasm -maxdepth 1 -type d -name 'lean-runtime-*' | head -1)
incs=$(find .lake/build/wasm -maxdepth 1 -type d -name 'include-*' | head -1)
cp -r "$incs/lean" "$t/"
sed -i 's/#define LEAN_IS_STAGE0 0/#error header-change-is-live/' "$t/lean/config.h"
grep -nF 'lean/config.h' "$rt/src/include/lean/lean.h"
cc -E -I"$t" -I"$rt/src/include" c/page_engine.c >/dev/null
```

```text
31:#include <lean/config.h>
headercontrol rc=1
In file included from .lake/build/wasm/lean-runtime-8ace68f13a4e75a6379035dc8cb6366221ca8c1d/src/include/lean/lean.h:31,
                 from c/page_engine.c:4:
/tmp/tmp.LePbVpyeC4/lean/config.h:3:2: error: #error header-change-is-live
    3 | #error header-change-is-live
      |  ^~~~~
```

### reviewer-11-F13 — Test paths cross URL and shell boundaries as raw text (minor)

`tests/engine/cases.mjs:12–13` hands URL `.pathname` to `execFileSync`; a checkout with a space spawns a literal `%20` path. Conversely, `Tests/Wasm.lean:295` emits an unescaped temporary filename in a `file://` URL, so `curl` rejects a normal temp directory containing a space. These are false reds, not product behavior. C: paths + encoding; late.md Gate usefulness. Ordinary-path controls: WebAssembly suite 88/88 and real page generation succeeded. Fix → use `fileURLToPath` in Node and a correctly encoded file URL or local curl test double in Lean.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
p="$t/checkout space"
mkdir -p "$p/tests/engine"
cp tests/engine/cases.mjs "$p/tests/engine/"
ln -s "$PWD/.lake" "$PWD/examples" "$p/"
test -x "$p/.lake/build/bin/fvtrace"
MOD="$p/tests/engine/cases.mjs" node --input-type=module <<'JS'
const {exportedPage}=await import(process.env.MOD);
if(!exportedPage().includes('id="fvtrace-engine"')) throw Error('no page');
JS
```

```text
<ref *1> Error: spawnSync /tmp/tmp.lh6poFoaCq/checkout%20space/.lake/build/bin/fvtrace ENOENT
    at run (file:///tmp/tmp.lh6poFoaCq/checkout%20space/tests/engine/cases.mjs:24:7)
    at exportedPage (file:///tmp/tmp.lh6poFoaCq/checkout%20space/tests/engine/cases.mjs:25:5)
spaces rc=1
```

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
mkdir -p "$t/tmp dir"
TMPDIR="$t/tmp dir" FVTRACE_TEST_AREAS=wasm,wasm-native .lake/build/bin/fvtrace-tests
```

```text
FAIL wasm: a fresh cache fetches, checks + extracts the pinned Emscripten: fvtrace-wasm: curl -fsSL --retry 3 --connect-timeout 30 --speed-limit 1024 --speed-time … exited with 3:
curl: (3) URL rejected: Malformed input to a URL function
87/88 checks passed (slowest: wasm-native 364 ms, wasm 54 ms)
tmpwithspace rc=1
```

`Tests/Wasm.lean:338` additionally writes `printf x >>'{calls}'` into its shell stub. An apostrophe in a valid temp directory breaks the script (prior F28 fixed a release helper, not this fixture). Pass the output path as data, e.g. derive it beside the stub.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
mkdir -p "$t/tmp'dir"
TMPDIR="$t/tmp'dir" FVTRACE_TEST_AREAS=wasm,wasm-native .lake/build/bin/fvtrace-tests
```

```text
/tmp/tmp.CryDftBh1v/tmp'dir/tmp.XXq9hBue/lean-stub: 4: Syntax error: Unterminated quoted string
84/85 checks passed (slowest: wasm-native 98 ms, wasm 15 ms)
quotedtmp rc=1
```

### reviewer-11-F14 — The build’s transfer bounds have no firing check (minor)

`FvtraceWasm/Build.lean:167–168,201` currently sets the required bounds. `Tests/Wasm.lean:289–330` exercises fetches, not these settings. L-wasm3 + late.md Engineering require a check for tool-decidable rules. The control below drops both speed limits and the curl connect timeout, rebuilds the actual tool and runs both gate-owned Wasm areas; they still pass. `rg -n 'lowSpeedLimit|speed-limit|speed-time|connect-timeout' Tests/ tools/ tests/ .github/` finds a separate scanner downloader but no check of the engine fetch commands. Earlier L-wasm3 pass confirmed the actual settings; the new plant addresses enforcement. Fix → exercise curl + git invocation arguments with local stubs, including the checkout that fetches sparse blobs.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
set -e
b=FvtraceWasm/Build.lean
cp "$b" "$t/build"
trap 'cp "$t/build" "$b"; rm -rf -- "$t"' EXIT
sed -i 's/"--connect-timeout", "30"/"--connect-timeout", "0"/;s/"--speed-limit", "1024"/"--speed-limit", "0"/;s/http.lowSpeedLimit=1024/http.lowSpeedLimit=0/' "$b"
grep -nE 'speed-limit|connect-timeout|http.lowSpeedLimit' "$b"
FVTRACE_TEST_AREAS=wasm,wasm-native lake test || exit 0
echo FAIL-no-stall-check; exit 1
```

```text
167:    discard <| run "curl" #["-fsSL", "--retry", "3", "--connect-timeout", "0",
168:      "--speed-limit", "0", "--speed-time", "60", "-o", archive.toString, e.url]
201:      "-c", "http.lowSpeedLimit=0", "-c", "http.lowSpeedTime=60"] ++ args)
88/88 checks passed (slowest: wasm-native 168 ms, wasm 26 ms)
FAIL-no-stall-check
transfer rc=1
```

### reviewer-11-F15 — A malformed details answer leaves a busy panel and the engine running (major)

`web/envelope.js:486–502` treats every item other than an `experiment:` or `claim:` as a fact, accepting even `bogus:O2`. The object below is not a V-details answer (invalid kind; also missing `mode` and `trace`), so E-gui requires engine-off and no later call. Instead `web/app.js:437,725–731` discards the mismatch only after releasing the request queue. The inspector stays busy, without a failure notice, then a click enters that engine again. Prior F37 covered `{}` and fatal problems; this plant gets past shape checks. Fix → require a recognized V-details item + valid shape before releasing the request queue. Distinguish malformed output from a valid stale response.

```bash
t=$(mktemp -d) || exit; trap 'rm -rf -- "$t"' EXIT; export FVTRACE_HOME="$t/home";
node --input-type=module <<'JS'
import {chromium} from '@playwright/test';
import {writeFileSync} from 'node:fs';
import {exportedPage} from './tests/engine/cases.mjs';
const file=process.env.FVTRACE_HOME+'.html';writeFileSync(file,exportedPage());
const b=await chromium.launch();
try{
 const p=await b.newPage({offline:true});
 await p.addInitScript(()=>{
   globalThis.calls=0;
   globalThis.Worker=class extends Worker {
     postMessage(m){
       if(m.op==='request' && ++globalThis.calls===1){
         const value=JSON.stringify({schema:'fvtrace.details/1',item:'bogus:O2',overrides:[],raisedBy:[]});
         queueMicrotask(()=>this.dispatchEvent(new MessageEvent('message',{data:{id:m.id,value}})));
       } else super.postMessage(m);
     }
   };
 });
 await p.goto('file://'+file+'#select=fact%3AO2');
 await p.waitForFunction(()=>calls===1&&!document.body.hasAttribute('aria-busy'));
 const before=await p.evaluate(()=>({notice:document.querySelector('#error').textContent,busy:document.querySelector('#inspector').ariaBusy}));
 await p.getByRole('button',{name:'Suppose O2 checked'}).first().click();
 await p.waitForFunction(()=>!document.body.hasAttribute('aria-busy'));
 const n=await p.evaluate(()=>calls);console.log(before,'calls=',n);
 if(n!==1||!before.notice.startsWith('This browser cannot run')) process.exitCode=1;
}finally{await b.close()}
JS
```

```text
{ notice: '', busy: 'true' } calls= 3
malformed rc=1
```

## Register

- `FvtraceWasm/Build.lean:69` → move ``Runs `tasks` `` docstring down from `errorOf` (:71, unwraps an error) to `parallel` (:75, schedules the tasks).
- `web/app.js:282–288,396–415` → U-busy measures page requests; speculative Worker startup alone is not counted. I used the explicit U-busy request rule and did not grade an idle page against the looser phrase “engine work”.
## Checks and limits

- Baseline (<reviewer-11-tree>): Lean 4.37.0, Emscripten 7.0.5 (block 501,692 bytes), libuv 1.53.0, Node 26.15.0, Linux x86_64. `FVTRACE_TEST_AREAS=wasm,wasm-native,export,export-native,assets,snapshot,snapshot-native .lake/build/bin/fvtrace-tests`: 236/236. `node --test tests/engine/loader.test.mjs`: 4/4. `pnpm exec playwright test tests/e2e/export.spec.js tests/e2e/engine.spec.js --reporter=dot --workers=2`: 24/24 (1,915 differential answers, seed 20261022). Node differential in F11 was **planted**, not an unmodified rerun. Probes `provision engine wasm`: 19/19.
- Read all 22 assigned files (lock by bounded columns including all 7 entries), the full a476cf0..3a01d43 target delta apart from lock text (pinned versions + commits checked separately), neighboring callers, gate predicates, E-* + U-* and related units. Read changes in 92a8cd9, 597885b and bcd93fc against pinned build: 4.37 no longer needs the old tempfile exceptions, 7.0.5 keeps the expected module surface. No vendor archives fetched separately.
- Scope limits: MAIN owns full gate and all probes, scale/time + memory grading, clean two-folder build, live re-pin, mutation campaigns, CI, non-Linux packaging and release checks. No independent confirmation here of historical percentages (allocator, platform/archive sizes, performance), Lean upstream CI status or remote cache hits. Consulted wasm.md, upgrade records and target history. Full fuzzing and independent proof replay not performed here; read native bridge driver/wiring and test records. Security review left to MAIN.
- `git -C "$rt" diff -- src/runtime | cmp tools/wasm/lean-runtime.patch -` matched the fetched tree, including the 4.37 errno/rename changes. The generated initializer takes `uint8_t builtin` as declared. Actual 1,963,327-byte wasm imports 11 listed functions; loader proxy, gzip check and CSP assertions passed. Planted gzip MTIME 123456 → `AssertionError [ERR_ASSERTION]: MTIME = 0`, rc 1. `FVTRACE_TEST_AREAS=wasm lake test` after removing testDriver guillemets → `invalid test driver`; restored. After the transfer-bound plant, original `FVTRACE_TEST_AREAS=wasm,wasm-native lake test` passed 88/88. The working tree remained on 3a01d43.
- Rulings: treat Lake build CLI quoting as the previously accepted style convention, the driver as mandatory; small vs large differential action sampling as a coverage mismatch, not a request to evaluate 12,000 giant envelopes. A synthetic plant that exposes an incomplete check rather than a wrong verdict on current input is minor here (as prior F65/F67). No user decision taken. Prior-ruling searches covered both required archive globs by topic. Some displayed history/grep rows were shortened; decisive matches were checked at their cited lines.

## Obstacles

- LSP `documentSymbol`: JS + C returned symbols; Lean returned none on `Fvtrace/Export.lean`. Used the source + `rg`. A shell search with an escaped control was refused; repeated with literal-safe strings. Long combined logs were clipped; re-read the pertinent ranges from cached files.
- Local command-line inspection only. A history query lost its cosmetic `printf` separators (leading `--`); commit labels checked separately. Used the actual committed checkout and approved vflab runner for execution.
- Initial remote prime and longer runs moved to background; all completed. I read the regular output files and their per-run statuses, not the truncated task notices. Scope limits and the checks left to MAIN are above. No missing module file or blocked project execution.

reviewer-11-DONE-1
