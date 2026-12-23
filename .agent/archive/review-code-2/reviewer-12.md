# reviewer-12 — M6 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-12-F5, reviewer-12-F6, reviewer-12-F7 | Traced builds, pinning, bridge, bundler, Worker and caller, test seams. 177/177 selected checks (FVTRACE_TEST_AREAS=wasm,wasm-native,export,export-native,assets) passed; supplemental reds below. |
| K | reviewer-12-F3 | Compared loader and suite lifetimes, fixtures, helper reuse, embedding, build parallelism and object order; two duplicate test blocks. |
| S | reviewer-12-F1, reviewer-12-F2, reviewer-12-F4 | Checked module text against build flags, state ownership, snapshot/Worker paths, tests, rules, README and E-*. See also wording in register. |
| V | reviewer-12-F4, reviewer-12-F7, reviewer-12-F8, reviewer-12-F9, reviewer-12-F10, reviewer-12-F12 | Test wiring, independent oracles, historical credit (6b4f3b0, 21ec97e, units.md; current audit MAIN B11), 4/4 loader tests, 24/24 Playwright tests and 19/19 expected controls versus additional plants below. |
| L-lean8 | reviewer-12-F11 | Lakefile declarations/testDriver and actual lake build lines use «…». Lean 4.37 accepts a bare build target, with no style check firing. |
| L-wasm1 | pass | Lake :64–90 traces closure, builder, pins, patch, bridge, license + Lake recipe, adds licenses hash; FvtraceEngine embeds both. Warm build rc 0 (284 jobs), wasm-build-step fired. Embed bytes and five licenses checked in assets. |
| L-wasm2 | pass | Traced all 20 app modules from Snapshot imports, no Std, Lean or extern (Snapshot exports found); temporary import Std → lake build FvtraceEngine rc 1, `undefined symbol: initialize_Std`. Restored, rc 0; old F74-3 caveat on unused extern stands. |
| L-wasm3 | pass | Build.emsdk/gitTree, manifest, Lock, pin-wasm.sh, version checks + seven pins; inspected curl/git stall flags on build fetches, verified lock + CMake paths (1.53.0), wasm-manifest fired. Re-pin procedure assigned to MAIN. |
| L-wasm4 | reviewer-12-F12 | Reviewed 4.36 → 4.37 runtime diff + patch, 92a8cd9/bcd93fc and Emscripten 7.0.5 upgrade inventory. Cached runtime io.cpp has getentropy and rename guards, zero-arg tempfile/dir, CMake v1.53.0. Engine uses WASI random_get. Shifted runtime hunks and removed old ABI warning exceptions match upstream. “any” stderr fails only for complete lines. |
| L-wasm5 | pass | Builder :239–240,316 and Binary :164–170: no LEAN_MIMALLOC, Emscripten mimalloc required and message mark scanned; dlmalloc probe wasm-allocator fired. Historical comparison = 590662b, not remeasured on 7.0.5. |
| L-wasm6 | reviewer-12-F9 | Actual built module imports eleven provided functions, exports memory and required functions. wasm-import and wasm-warning fired; separate import-list regression undetected. |
| L-wasm7 | reviewer-12-F1, reviewer-12-F6, reviewer-12-F10 | CMake + sorted Init + sorted app + bridge order, relative flags, $CFGDIR, both repro cmp calls. A generated header change can preserve all object keys. Gzip mutant fails loader but keeps fast key. |
| L-wasm8 | reviewer-12-F8 | Read composite, both callers, key, cleanup and provision. All 13 existing provision controls fired; composite skip deletion survives. |
| L-wasm9 | pass | bash tools/gate-probe.sh wasm provision engine rc 0, 19/19 fired at rc 1: manifest, import, warning, build-step, allocator, 13 provision plants and console.error panic. Supplemental cases separate. This does not cover writes without LF (reviewer-12-F12). |
| F: Sharing | reviewer-12-F5 | Real synthetic export --bundle, check --strict on copy rc 0; current O1 + EN1. Exported page mislabels legacy zero-raise actions. Ordinary offline stacked what-ifs and licenses passed. |
| F: Exported page engine in a Worker | pass | Read exported policy against E-page and Worker source/order. pnpm exec playwright test tests/e2e/export.spec.js tests/e2e/engine.spec.js --workers=2 rc 0, 24/24, Chromium 1915 answers equal (seed 20261022); separate case for selection while Worker answer held. |
| F: Stop | reviewer-12-F5 | A real Stop during a held legacy Worker request leaves recorded facts but loses the Stop notice. Ordinary symbol path passed. |
| F: Exported page without WebAssembly | reviewer-12-F5 | With WebAssembly disabled the legacy action replaces the prescribed explanation despite a visible recorded view. Ordinary disabled-browser detail test passed. |

C/K/S/V scope (each row covers the four groups): build: Lake, FvtraceWasm + WasmMain, scripts/pins/patch, FvtraceEngine; export: Fvtrace/Export and the CLI, files, snapshot it consumes; runtime: C, loader, Worker and caller; tests: Tests/{Export,Wasm}, tests/engine, both e2e specs + their gate paths.

Rerun each bash block separately via `bash <work-tree>/.scratch/review/vf.sh reviewer-12 "$(cat COMMAND_FILE)"`. COMMAND_FILE = this preamble, then the block between `(` and `)` on separate lines (the subshell lets restore traps coexist with outer temporary cleanup):

    d=$(mktemp -d) || exit; export FVTRACE_HOME="$d/home"; trap 'rm -rf "$d"' EXIT;

Each plant runs on the remote copy or in its temporary folder. Paths relative to the frozen tree; commands via the brief's vf.sh reviewer-12 on vflab, with temporary FVTRACE_HOME.

## Findings

### reviewer-12-F1 · minor · tools/wasm-repro.sh:6 — copied pins are not freshly verified

S, wasm.md Determinism. `rg -Fn 'the build verifies them again' tools/wasm-repro.sh` matches line 6. Lines 17–20 copy the extracted folders **and** their `.verified` siblings. FvtraceWasm/Build.lean:94–98,153–156,194 then reuse them on stamp equality, not content verification. This proves independent C/object/module builds from trusted cached inputs; it does not re-check their bytes. State that distinction.

### reviewer-12-F2 · minor · .agent/contracts/kernel.md:153 — snapshot builder, state owner + allocator differ from the implementation

S, E-state/E-build. ``rg -Fn 'a Lean `IO.Ref`' .agent/contracts/kernel.md`` → 153. c/page_engine.c:15,48–51,67–73 instead stores a static `lean_object *` and replaces it with the first field of the pure pair returned by Fvtrace/Snapshot.lean:129–130. `rg -Fn 'no GMP, no mimalloc' .agent/contracts/kernel.md` → 156: true of Lean’s own config (Build.lean:239–240), false of the link (Build.lean:316; .claude/rules/wasm.md Allocator requires Emscripten mimalloc). Same line, `gzip layer not compared`: tools/wasm-repro.sh:36–40 compares both engine.wasm and engine.b64. Describe the C slot and distinguish Lean macros from the linked allocator, and the minimum determinism target from the additional gzip comparison. Also E-snap: `rg -Fn 'Snapshot.ofLoaded' .agent/contracts/kernel.md` → 151; the actual builder is `Export.snapshot` at Fvtrace/Export.lean:131. Fvtrace/Snapshot.lean:7 names retired `E-eval` instead of E-request.

### reviewer-12-F3 · minor · tests/engine/engine.test.mjs:44–60,98–115 — duplicated differential harness

K, late.md Review (merge near-duplicate blocks). Both tests save + monkey-patch console.error, instantiate an engine per snapshot, load, compare refusals to native, check the console, restore it in `finally` (also :84–88 vs :151–155). The two branches differ in their request sequences and in what the native refusal probe receives. Share the setup, load/refusal, console and teardown code, keeping both sequence oracles. Tests/Wasm.lean:74–76 separately plants the identical missing `fvtrace_answer` case generated at :81–83: the `("fvtrace_answer", 0)` tuple is already in :35. Keep the generated case. Earlier review F49 covered different duplication.

### reviewer-12-F4 · minor · tests/engine/cases.mjs:142 — claimed action coverage exceeds the differential

S/V, E-wasm. `rg -Fn 'every one-click action expanded' .agent/contracts/kernel.md` → 155 promises expansion **and** action vs its what-if equality, plus every item’s details. `rg -Fn 'large ? xs.slice(0, 3) : xs' tests/engine/cases.mjs` → 153 samples three actions and three of each item kind (:161–167) on the 4 MB + 12,000-claim cases. The latter alone has 12,000 Eᵢ actions and 24,000 facts (:354–388). On small cases `actionSpecs` computes non-empty specs (:190–199) but does not compare the two envelopes. `rg -Fn 'first four one-click actions' tests/engine/engine.test.mjs` → 135: only that prefix gets a direct equality check (:141–149), native-only. A wrong expansion common to both builds can agree on both requests. Compare action/spec pairs throughout the ordinary fixtures, use the contract to explicitly scope large-case sampling (all 12,000 full envelopes would be costly), and state the actual coverage. Native Tests/Snapshot.lean:53–67 compares a different path (pre-expanded actions vs expected), not this equality.

### reviewer-12-F5 · major · web/app.js:663 — a legacy action erases the reason for fallback

C, F (Sharing, Stop, exported page without WebAssembly). `legacy` infers refusal from empty `view.spec` after `await load(...)`. A valid zero-raise action has precisely that result (V-action: success raising nothing → recorded, overrides `[]`). Also `engineFailure` clears that field on Stop or failure (:379), so an existing action linked by an older export gets the same invented “no what-if” error instead of the mandated Stop or unavailable notice. Distinguish accepted, refused, failed/stopped and superseded requests explicitly; only a current refusal gets the refusal text. Prior CORR-F9/CORR-5 tested malformed references and damage, not these cases.

Oracle: native eval below lists and accepts success:E1 (R1 already assumed), E-gui requires translating a recognized action to `whatif=`. U-busy and Decisions Stop/Exported page without WebAssembly fix the two notices. In an offline Chromium page the last two cases link a real `suppose:O2`. The last holds the reply until the genuine Stop control appears.

```bash
f=.lake/build/bin/fvtrace; cp -a examples/synthetic/project "$d/project"
jq '.experiments[0].success={R1:"assumed"}' examples/synthetic/trace.json >"$d/trace.json"
args=(--project "$d/project" --trace "$d/trace.json")
"$f" eval "${args[@]}" --action success:E1 | jq '{mode,overrides,action:(.actions[]|select(.id=="success:E1"))}'
"$f" export "${args[@]}" --html "$d/page.html" || exit 4
node --input-type=module - "$d/page.html" <<'JS'
import {chromium} from '@playwright/test';
import {pathToFileURL} from 'node:url';
const browser=await chromium.launch();
try {
 const open=async(action,mode)=>{
  const page=await browser.newPage({offline:true});
  if(mode==='disabled')await page.addInitScript(()=>Object.defineProperty(globalThis,'WebAssembly',{value:undefined}));
  if(mode==='stop')await page.addInitScript(()=>{globalThis.Worker=class extends Worker{postMessage(m){if(m.op!=='request')super.postMessage(m)}}});
  await page.goto(pathToFileURL(process.argv[2]).href+'#action='+encodeURIComponent(action));
  if(mode==='stop')await page.locator('#stop').click({timeout:30000});
  await page.waitForFunction(()=>!document.body.hasAttribute('aria-busy')&&document.querySelector('#analysis-title').textContent==='Synthetic study');
  const state=await page.evaluate(()=>({msg:document.querySelector('#error').hidden?'':document.querySelector('#error').textContent, hash:location.hash, recorded:document.querySelector('#scenario-text').textContent.includes('as recorded')}));
  console.log(mode,action,state); await page.close();return state;
 };
 const a=await open('success:E1','noop');
 const b=await open('suppose:O2','disabled');
 const c=await open('suppose:O2','stop');
 if(a.msg||!a.hash.includes('whatif=')||!b.msg.includes('cannot run')||!c.msg.includes('You pressed Stop')){console.error('FAIL: legacy result was inferred from an empty what-if');process.exitCode=1}
}finally{await browser.close()}
JS
```

```text
{
  "mode": "recorded",
  "overrides": [],
  "action": {
    "id": "success:E1",
    "kind": "success",
    "target": "E1"
  }
}
Wrote /tmp/tmp.zLDC2jzsVY/page.html: the claims of /tmp/tmp.zLDC2jzsVY/project. Its what-ifs run in the browser.
noop success:E1 {
  msg: 'This page holds no what-if "success:E1", so it shows the facts as recorded.',
  hash: '#q=Q1',
  recorded: true
}
disabled suppose:O2 {
  msg: 'This page holds no what-if "suppose:O2", so it shows the facts as recorded.',
  hash: '#q=Q1',
  recorded: true
}
stop suppose:O2 {
  msg: 'This page holds no what-if "suppose:O2", so it shows the facts as recorded.',
  hash: '#q=Q1',
  recorded: true
}
FAIL: legacy result was inferred from an empty what-if
legacy rc=1
```

### reviewer-12-F6 · major · FvtraceWasm/Build.lean:288–291,409–415 — generated headers absent from the object cache key

C, L-wasm7; E-build + late.md Gate (reuse a verdict only for identical inputs). Generated `config.h`, `version.h`, `githash.h` (:235–248) are compiler inputs. Their contents are not in the digest. It uses source, flags (relative include **paths** only), archives/manifests, patch and Lean commit; changing the header generator re-runs the builder but reuses obsolete objects. C bridge c/page_engine.c:4 includes lean/lean.h, whose pinned line 31 reads `#include <lean/config.h>`. Independent C oracle: `#error` in included `lean/config.h` must prevent compilation. Same class as old F33 on native HACL headers, different object store. Mix all generated header bytes into the toolchain digest.

Warm the cache, then change only the generated `config.h` content. The initial build and the mutated build reported the same module hash.

```bash
lake build FvtraceEngine >/dev/null || exit 3
b=FvtraceWasm/Build.lean
[[ $(readlink -f "$b") == "$PWD/$b" ]] || exit 4
cp "$b" "$d/before"
trap 'cp "$d/before" "$b"; true' EXIT
sed -i 's/#define LEAN_IS_STAGE0 0/#error TOOK_NEW_HEADER/' "$b"
lake build FvtraceEngine >"$d/res" 2>&1; rc=$?
tail -15 "$d/res"; echo incremental_rc=$rc
grep -H TOOK_NEW_HEADER .lake/build/wasm/include-*/lean/config.h || exit 5
if [ "$rc" = 0 ]; then echo 'FAIL: generated header changed; incremental engine still accepted'; exit 1; fi
```

```text
✔ [66/69] Built «fvtrace-wasm»:exe (1.1s)
ℹ [68/72] Built fvtrace/engine (23s)
info: stdout:
fvtrace-wasm: 36 runtime + 699 C sources: 0 compiled, 735 reused
fvtrace-wasm: engine.wasm 1963327 bytes, sha256 90ee2d6e7c96f4715b67d5d05da75c896c6fd9029e3732178e1b763b33e8ffb2
Build completed successfully (72 jobs).
incremental_rc=0
.lake/build/wasm/include-8ace68f13a4e75a6379035dc8cb6366221ca8c1d/lean/config.h:#error TOOK_NEW_HEADER
FAIL: generated header changed; incremental engine still accepted
header rc=1
```

### reviewer-12-F7 · minor · tests/engine/cases.mjs:12–13 — the differential cannot run under a path with spaces

C/V, late.md Gate + E-wasm. URL.pathname is still percent-encoded; `execFileSync` treats it as a filesystem path (:24,117–121). Both Node and Chromium tests share this. In a normal checkout path containing a space the binary exists but the stage dies before evaluating a case. Use `fileURLToPath` for both executables (or `join` with `import.meta.dirname`). The test copies the exact JS fixture helper into that path; the examples and built bin tree link to their originals.

```bash
mkdir -p "$d/dir space/tests/engine"; cp tests/engine/cases.mjs "$d/dir space/tests/engine/"; for i in examples .lake; do ln -s "$PWD/$i" "$d/dir space/$i"; done
node --input-type=module - "$d/dir space" <<'JS'
import {pathToFileURL} from 'node:url';
import {existsSync} from 'node:fs';
const root=process.argv[2];
console.log('real binary exists:',existsSync(root+'/.lake/build/bin/fvtrace'));
const mod=await import(pathToFileURL(root+'/tests/engine/cases.mjs'));
console.log('html bytes',mod.exportedPage().length);
JS
```

```text
real binary exists: true
<ref *1> Error: spawnSync /tmp/tmp.zLDC2jzsVY/dir%20space/.lake/build/bin/fvtrace ENOENT
    at run (file:///tmp/tmp.zLDC2jzsVY/dir%20space/tests/engine/cases.mjs:24:7)
    at Module.exportedPage (file:///tmp/tmp.zLDC2jzsVY/dir%20space/tests/engine/cases.mjs:25:5)
space rc=1
```

### reviewer-12-F8 · minor · tools/gate.sh:411–424,439–441 — cache skip checked on callers only

L-wasm8/V. `.claude/rules/wasm.md` CI cache says `Key parts, paths + the skipped runs = gate` (fanout → provision). `.github/actions/page-engine/action.yml:25` consumes the skip; deleting its `if:` leaves the valid key and caller text unchanged but enables cache on the weekly run. `fanout` still returns 0. F74-2 covered missing key parts; this plant keeps them all. Check the cache step guard and partial-restore condition in the composite, adding plants there too. The unchanged action does contain its guard; this is a missing check, not a live weekly-cache report.

```bash
source tools/gate.sh
mkdir -p "$d/config/tools";cp -r .github "$d/config/";cp tools/release.sh "$d/config/tools/"
cd "$d/config" || exit 2; f=.github/actions/page-engine/action.yml
fanout || exit 2
sed -i '/^      if: inputs.cache == .true.$/d' "$f"
grep -A2 '^      id: engine-cache' "$f" || exit 3
fanout; rc=$?; echo cache_guard_removed_rc=$rc
if [ "$rc" = 0 ]; then echo 'FAIL: cache unconditionally enabled despite weekly skip rule'; exit 1; fi
```

```text
id: engine-cache
      uses: actions/cache@55cc8345863c7cc4c66a329aec7e433d2d1c52a9 # v6.1.0
      with:
cache_guard_removed_rc=0
FAIL: cache unconditionally enabled despite weekly skip rule
skip rc=1
```

### reviewer-12-F9 · minor · Tests/Wasm.lean:30,61–66 — the positive import oracle mirrors the checker

L-wasm6/V. E-build allows a fixed set and wasm.md Link contract ties it to the loader. `goodImports` **and** the expected count derive from `Binary.allowedImports`. The named negative plant rejects `env.probe`, but adding a different nonexistent function to that list makes the positive sample include and accept it. The actual production module need not request that function yet, so instantiation does not check the list’s upper bound. Earlier F65 fixed the analogous **export** oracle only. Assert the exact import set independently, including module + field pairs, and compare with the loader’s supplied functions.

The plant prints what the checker reports for the forbidden import before running the pure suite unchanged. Expected a non-empty problems list and a suite kill.

```bash
b=FvtraceWasm/Binary.lean
[[ $(readlink -f "$b") == "$PWD/$b" ]] || exit 4
cp "$b" "$d/normal"
trap 'cp "$d/normal" "$b"' EXIT
sed -i 's/("env", "emscripten_notify_memory_growth")/("env", "emscripten_notify_memory_growth"), ("env", "absent_from_loader")/' "$b"
grep absent_from_loader "$b" || exit 3
lake build Tests.Wasm >/dev/null || exit 3
printf '%s\n' 'import Tests.Wasm' 'def main : IO UInt32 := do' '  IO.println (repr (Tests.Wasm.problemsOf (Tests.Wasm.moduleOf [Tests.Wasm.importFn "env" "absent_from_loader"] Tests.Wasm.goodExports)))' '  Tests.report (← Tests.exec Tests.Wasm.pureTests)' >"$d/wasm.lean"
lake env lean --run "$d/wasm.lean"; rc=$?
if [ "$rc" = 0 ]; then echo 'FAIL: the link oracle accepts an import the loader lacks, and its whole pure suite is green'; exit 1; fi
```

```text
[("env", "emscripten_notify_memory_growth"), ("env", "absent_from_loader")] ++
Except.ok []
66/66 checks passed (slowest: )
FAIL: the link oracle accepts an import the loader lacks, and its whole pure suite is green
imports rc=1
```

### reviewer-12-F10 · major · tools/gate.sh:253–256 — a changed, invalid compressed engine keeps the fast-gate success key

L-wasm7/V, ops.md Fast gate + late.md Gate. The engine stage reads the *exported* block, not raw engine.wasm. `engine_key` hashes only the uncompressed module for this input. If only compression changes, tools/fast-gate.sh:25–29 can report “its inputs = its last pass’s” and skip a failing check. F75 added memoization for an unchanged engine; this plant changes the consumed bytes, not the wasm. The full gate runs engine unconditionally. Add the actual `.lake/build/wasm/engine.b64` (or the exact exported bytes) to the key, with a same-wasm/different-gzip probe.

Oracle: wasm.md Determinism and tests/engine/loader.test.mjs:20 require MTIME 0, independently passed on the unmutated loader suite. The block below drives the key function and gzip test directly, not the full fast gate.

```bash
source tools/gate.sh
lake build fvtrace >"$d/key-baseline" 2>&1 || exit 2
b=FvtraceWasm/Build.lean; [[ $(readlink -f "$b") == "$PWD/$b" ]] || exit 4
cp "$b" "$d/normal-builder"; trap 'cp "$d/normal-builder" "$b"' EXIT
key=$(engine_key); before=$(sha256sum .lake/build/wasm/engine.b64)
sed -i 's/mtime=0/mtime=1/' "$b"
lake build fvtrace >"$d/key-mutant" 2>&1 || { tail -8 "$d/key-mutant"; exit 2; }
echo "$before"; sha256sum .lake/build/wasm/engine.b64; echo "old=$key new=$(engine_key)"
node --test --test-name-pattern='engine block is gzip' tests/engine/loader.test.mjs >"$d/gzip" 2>&1; rc=$?
head -30 "$d/gzip"; echo loader_rc=$rc
if [[ $rc != 0 && $(engine_key) == "$key" ]]; then echo 'FAIL: same fast-gate engine key for green and red blocks'; exit 1; fi
```

```text
493fc28810f37ccc9d52da2209cc40b2af729c60e86eb678c9ae4dd8b19781ee  .lake/build/wasm/engine.b64
5d337d14a3c197c57e85fef39188428f7c65cda465e7dbc0d56ff63d4442c8df  .lake/build/wasm/engine.b64
old=928a6fc173e01ce8e1003ec1b7df8093e2da3df0a3dc2d2755f872741b5bd249 new=928a6fc173e01ce8e1003ec1b7df8093e2da3df0a3dc2d2755f872741b5bd249
AssertionError [ERR_ASSERTION]: MTIME = 0
1 !== 0
loader_rc=1
FAIL: same fast-gate engine key for green and red blocks
key rc=1
```

### reviewer-12-F11 · minor · .claude/rules/lean.md:22 — unguarded build-target spelling rule

L-lean8. `rg -Fn 'wherever Lake parses a name' .claude/rules/lean.md` includes `lake build`. The tracked build invocations and testDriver do use the required spelling. However, under Lean 4.37 both `lake build fvtrace-wasm` (29 jobs, rc 0) and the gate build below accept a bare CLI target. The previous review’s L-lean6 pass checked the spelling; a planted violation now passes. Keep the Lean identifier quoting where syntax requires it; narrow the rule for CLI arguments or enforce it in a deterministic check (late.md Engineering). This tests the CLI spelling, not a changed testDriver.

```bash
a=tools/gate.sh
[[ $(readlink -f "$a") == "$PWD/$a" ]] || exit 4
cp "$a" "$d/orig"; trap 'cp "$d/orig" "$a"' EXIT
sed -i 's/«fvtrace-wasm»/fvtrace-wasm/' "$a"
grep 'lake build .* fvtrace-wasm ' "$a" || exit 3
source tools/gate.sh
lean_build >"$d/lake" 2>&1; rc=$?; tail -6 "$d/lake"; echo lean_build_rc=$rc
lean_style; style=$?; echo style_rc=$style
shell; shell_rc=$?; echo shell_rc=$shell_rc
if (( rc == 0 && style == 0 && shell_rc == 0 )); then echo 'FAIL: bare build target is accepted, not guarded'; exit 1; fi
```

```text
lake build Fvtrace fvtrace «fvtrace-tests» «fvtrace-trust» fvtrace-wasm FvtraceEngine «fvtrace-fuzz»
ℹ [122/299] Replayed fvtrace/engine
info: stdout:
fvtrace-wasm: 36 runtime + 699 C sources: 0 compiled, 735 reused
fvtrace-wasm: engine.wasm 1963327 bytes, sha256 90ee2d6e7c96f4715b67d5d05da75c896c6fd9029e3732178e1b763b33e8ffb2
Build completed successfully (299 jobs).
lean_build_rc=0
style_rc=0
shell_rc=0
FAIL: bare build target is accepted, not guarded
target rc=1
```

### reviewer-12-F12 · blocker · web/engine.js:81–88 — a nonempty stderr write can pass the entire engine stage

V, L-wasm4, E-wasm. The acceptance is **no engine output on standard error**, not just “no complete lines.” The loader emits complete lines alone. It keeps a final fragment in `pending[fd]` and never flushes or reports it. Both tests/engine/engine.test.mjs:45–48,99–102 and tests/e2e/engine.spec.js:23–26 see only console errors. The official `engine-panic` probe fires because it calls console.error directly. Prior HARD-3/F67 checked a terminated line and the last refused load. This probe instead writes one byte, no LF, through the real loader’s WASI fd 2 during a successful answer and verifies the byte count. All six tests still report green. No evidence that the unmodified shipped engine itself prints on stderr.

Count writes or bytes independently of line rendering; require zero in both drivers. Exercise fd_write itself in the panic probe with and without LF. The isolated loader tests intentionally emit a line, so the zero-output assertion belongs in the differential.

A focused `--test-name-pattern="answers every case"` version was also green despite the injection (1149 answers); full `engine` stage command with preload:

```bash
cat >"$d/tail.mjs" <<'JS'
const real=WebAssembly.instantiate.bind(WebAssembly);
let injected=0;
WebAssembly.instantiate=async(bytes,imports)=>{
 const {module,instance}=await real(bytes,imports), e=instance.exports;
 return {module, instance:{exports:{...e, fvtrace_answer(...args){
  if(!injected){
   const p=e.fvtrace_alloc(16);const v=new DataView(e.memory.buffer);
   v.setUint32(p,p+12,true);v.setUint32(p+4,1,true);v.setUint8(p+12,65);
   const rc=imports.wasi_snapshot_preview1.fd_write(2,p,1,p+8);
   if(rc!==0||v.getUint32(p+8,true)!==1)throw Error('write failed');
   injected++;console.log('positive control: wrote 1 byte on fd 2, no LF');e.fvtrace_free(p);
  }return e.fvtrace_answer(...args);
 }}}};
};
JS
node --import "$d/tail.mjs" --test tests/engine/; rc=$?
if [ "$rc" = 0 ]; then echo 'FAIL: differential accepted a byte on stderr'; exit 1; fi
```

```text
positive control: wrote 1 byte on fd 2, no LF
engine differential (Node): 1149 answers on 22 snapshots equal, seed 20261022
✔ the exported page's engine answers every case as the native engine does (14926.457357ms)
engine requests (Node): 731 answers equal, seed 20261022
✔ the engine answers every request sequence as the native engine does (36611.374494ms)
✔ the engine block is gzip with no time, name or comment (8.944225ms)
positive control: wrote 1 byte on fd 2, no LF
✔ every call frees its two buffers and the engine's output (423.490213ms)
✔ after a NULL answer no call enters the instance, a free included (97.74618ms)
✔ a panic line the engine writes reaches the console (85.376071ms)
ℹ tests 6
ℹ suites 0
ℹ pass 6
ℹ fail 0
ℹ cancelled 0
ℹ skipped 0
ℹ todo 0
ℹ duration_ms 51868.071874
FAIL: differential accepted a byte on stderr
all-node-stderr rc=1
```

## Register

- c/page_engine.c:3 `a NUL inside a what-if must reach Lean as it does from the command line` → argv cannot carry a NUL (E-request, kernel.md:152); the differential uses JSON files + the native test hook.
- tools/gate-probe.sh:670 `warning outside the accepted two` → Build.linkerWarnings accepts none at 4.37; probe itself demands the warning rejection.
- FvtraceWasm/Build.lean:69–75 the doc on running parallel tasks is attached to errorOf rather than parallel.
- Fvtrace/Export.lean:28,32 inlines the whole engine loader twice (page + Worker); web/app.js:10 needs EngineError alone. Avoid a full second copy if changing the loader layout.
- tools/pin-wasm.sh:79 `while ($1 != "GIT_TAG") getline` has no EOF check. A future CMake file with a repository but no following tag could leave re-pin waiting. Static future-format observation only; the 4.37 file has a tag, and no altered-upstream re-pin ran.

## Obstacles

- Full gate, full probes, CI/release, scale timings, mutation campaigns, cold reproducibility + full re-pin assigned to MAIN (B1–B12); no independent cross-OS or alternate-browser measurements here.
- First vf.sh ran past the shell foreground limit (120 s) during workspace priming; followed its original task log. Several long Read displays were truncated by the UI; re-opened the omitted module sections from the complete stored strings; lock inspected by wc + lines 1–18 (13 lines). Three local rg expressions lost their parentheses escapes; reran with fixed strings or stored text, not treated as negative results. One shell query misquoted a backtick; corrected with literal escaping.
- No fresh feature-set/size/instruction A/B run. Checked relevant changes against 92a8cd9, bcd93fc, .agent/archive/maintain-upgrade-3.md, cached Lean and SDK code and upstream text (webtext rc 0): https://raw.githubusercontent.com/leanprover/lean4/v4.37.0/.github/workflows/ci.yml (commented `//   "wasm": true,` in this workflow; not an independent inventory of all upstream jobs), https://raw.githubusercontent.com/emscripten-core/emscripten/7.0.5/ChangeLog.md (6.0.13 → 7.0.5 entries: “mimalloc was updated to 3.7.1.”, “libcxx, libcxxabi, libunwind and compiler-rt were updated to LLVM 23.1.3.”; despite the tag its top heading still reads “7.0.5 (in development)”), https://lean-lang.org/doc/reference/latest/releases/v4.37.0/ (targeted process, runtime, libuv and 32-bit entries: “#16357 bumps the libuv version to 1.53.0 across all platforms.”, “fixes eight FFI functions whose definitions took one parameter more, or one fewer, than the generated C passes.”). Lean notes: urllib3 optional PySocks warning in normal and --js modes; text returned both times.
- Scope calls: cache-skip, fast-key and GUI failures included where the failing seam lies outside M6. Timing graded by MAIN, not these loaded-host browser runs. Node coverage here: clean loader suite, console panic plant, one focused + one full WASI plant; no separate clean full Node run (MAIN’s full gate). Each grouped remote invocation ended at cleanup/status, so the embedded commands’ own rc lines, not the outer wrapper rc, are the failure evidence.
- All red-test bodies checked against the executed commands. Restored files after plants: vflab and local revision 3a01d43, git status --short clean. Review input is the only local edit.

reviewer-12-DONE-1
