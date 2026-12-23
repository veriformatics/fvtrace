# reviewer-16 — M8 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-16-F4, reviewer-16-F5, reviewer-16-F6, reviewer-16-F7, reviewer-16-F8, reviewer-16-F9, reviewer-16-F10, reviewer-16-F11, reviewer-16-F16 | Read all workflows, packaging, Renovate, pin and refresh code with consumers; exercised Linux build outputs, install wrapper, lock and package-manager boundaries. |
| K | reviewer-16-F2 | Read all M8, lock structure, gate and provisioning helpers. The page-engine step is shared, matrices run in parallel, host mapping below still repeats. |
| S | reviewer-16-F1, reviewer-16-F3, reviewer-16-F4, reviewer-16-F15, reviewer-16-F16 | Compared release and CI comments and notices, dev version contract, RE2 syntax claims and scripts with implementations and control results. |
| V | reviewer-16-F5, reviewer-16-F6, reviewer-16-F7, reviewer-16-F10, reviewer-16-F11, reviewer-16-F12, reviewer-16-F13, reviewer-16-F14, reviewer-16-F15 | fanout, workflows, meta and js_test passed; 35 targeted gate probes passed. Additional plants below. Treated release_guard as an off-gate positive control per ops.md Probes, not a product test. |
| L-ci1 | reviewer-16-F3, reviewer-16-F10, reviewer-16-F12 | Read all five workflows, composite action, gate stages, install wrapper and consumers. fanout/workflows and 18 fanout/provision controls passed; ten additional mutations went unseen. |
| L-deps1 | reviewer-16-F14 | Root 7 days, deferred rows 5–7 and upgrade-3 inventory checked against the current pins. A rule-level exception is invisible to the gate; age history from the recorded sweep, not fresh external queries. |
| L-deps2 | pass | Scratch pnpm stub saw node_modules and lock removed, install, 10080 minutes and two separate scoped/unscoped exclusions. 677f0bc and b07a9b2 record real resolutions. |
| L-deps3 | pass | Read pin-tool.sh, pin-wasm.sh, vendor-hacl.sh; tag SHA and version comments agree across all workflow uses. Existing pin records b07a9b2, 2877bbf, 92a8cd9, bcd93fc + maintain-upgrade-3; re-pin and upstream identity not independently re-run. |
| L-deps4 | reviewer-16-F11 | 21 tool rows, 5 SDK rows, one runtime and one libuv. Read both lock readers. The two locks probes fire; URL substring exception below. |
| L-deps5 | pass | actionlint 1.7.12 passed the actual tree; removing the two labels produced rc 1 naming both ubuntu-26.04 and ubuntu-26.04-arm. |
| L-ops9 | pass | Dispatch reference: .claude/rules/ops.md CI workflows → ci.md, paths include .github/**; content review under L-ci1. |
| L-release1 | reviewer-16-F6, reviewer-16-F9, reviewer-16-F12 | Matrix, page-engine inputs, order, uploads, deployment floor and portability call inspected. Labels are correct but target architecture is unchecked. |
| L-release2 | reviewer-16-F12 | Read event/needs/if, main gate predicate, eight-file guard, attest/publish order, downloads and installed conditions. release_guard passed; upstream workflow changes in F12 pass the check. |
| L-release3 | reviewer-16-F5, reviewer-16-F6, reviewer-16-F7, reviewer-16-F8, reviewer-16-F9 | Real Linux package/check, meta floors, quoted TMPDIR, version and digest probes passed. Additional failure, machine, directory and path cases below. |
| L-release4 | reviewer-16-F4 | Compared three archived texts to the pinned Emscripten tree. Lean prefix, libuv, GMP route and index checked; 92a8cd9 records libuv equality. The compiled HACL notice is absent. |
| L-release5 | reviewer-16-F12 | All current calls use $/. Removing ignores fired on both composite and both reusable calls. No check that an ignored $/ workflow path actually names build.yml. |
| L-release6 | pass | release probes 5/5: real package and four expected refusals. Commit f973f9a records planted platform cases on CI 41192970514; not repeated here. |
| L-renovate1 | reviewer-16-F13, reviewer-16-F14, reviewer-16-F15 | Four baseline tests plus two committed plants passed; independent partial-capture, age-rule and escape cases disagree with gate. |
| L-renovate2 | pass | Strict check, time cutoff and RE2 fallback failure in tools/renovate.sh:17–49; 677f0bc recorded real success and red lookbehind, d96122d is the last config edit and records equivalent strict rc 0. Deliberately off gate per law. |
| L-renovate3 | pass | tools/renovate.sh:51–64, Node 24 local lookup, opt-in token, JSON log selection. d96122d records comparison, 0c250f2 the no-token path. No fresh registry or hosted lookup. |
| F | n/a no entry | Fixed check set: M8 owns no Decisions; no claim-evaluation semantics here. |

## Findings

Red blocks: from the frozen tree on Linux x86-64, via the brief’s vf.sh reviewer-16 (primed build). The shell is Bash, without errexit. Each block runs separately. Prefix F4–F9 with this shared setup (the unmodified package + check passes):

```bash
D=$(mktemp -d) || exit; trap 'rm -rf -- "$D"' EXIT; export FVTRACE_HOME="$D/home"
a=fvtrace-0.1.0-linux-x86_64
DIST="$D/dist" bash tools/release.sh package linux-x86_64 || exit 2
mkdir -p "$D/rep"; tar -xzf "$D/dist/$a.tar.gz" -C "$D/rep" || exit 2
check() { bash tools/release.sh check "$D/dist" linux-x86_64 0.1.0; }
```

### reviewer-16-F1 · minor · Stale explanation for checkout by commit

S · .github/workflows/release.yml:136. `rg -Fn 'tools/ci-gate.sh deletes a green' .github/workflows/release.yml` matches “tools/ci-gate.sh deletes a green `ci/release-*` branch early.” But `rg -Fn 'then deletes the branch when every run is green' tools/ci-gate.sh` matches :6; :96–109 + :134–147 wait for every discovered workflow (release included), then delete. .agent/archive/maintain-deferred-6.md:17 records the original failure; 2675e7a subsequently changed the wait, not this comment. Keep the SHA checkout (stable even for a rerun); explain immutability instead of claiming early deletion.

### reviewer-16-F2 · minor · Duplicate host-to-lock mapping

K · tools/release.sh:37–44 and tools/fetch-tools.sh:12–22. Both translate the same uname pair to the same five lock keys, down to the Linux and Windows aliases. This is a near-duplicate block under late.md Review: a new alias in the fetcher would install Lean but still fail packaging before copying its licenses. Share one source-only host-key helper, as for sha256.sh. (The independent Lean target-triple parser has different inputs.)

### reviewer-16-F3 · minor · The page engine is not a dependency of every other Lake target

S + L-ci1 · .claude/rules/ci.md:11: `rg -Fn 'of any target but' .claude/rules/ci.md` → “`lake build` of any target but `fvtrace-fuzz`”. In lakefile.lean:55–56,64–72,89–90 the engine fetches the `fvtrace-wasm` tool (`rg -Fn 'tool.exe.fetch' lakefile.lean`), not vice versa. Another counterexample: lakefile.lean:100–102, `rg -n '^(import|public import)' TrustMain.lean` → only `1:import Lean`. The current workflow choices are right: gate.sh:173 also builds FvtraceEngine, while fuzz.sh:68 builds fvtrace-fuzz alone. State the condition by job or actual dependency on engine/FvtraceEngine.

### reviewer-16-F4 · major · The archive leaves out HACL’s file-level notice

C, S, L-release4 · tools/release.sh:64, tools/release/NOTICES.md:3–4,11, README.md:66–67. The index advertises “Apache License 2.0 or MIT License” in hacl-star.txt. The copied c/hacl/LICENSE is Apache only. The actual compiled file (lakefile.lean:114–121; nm on the shipped ELF gives `T Hacl_Hash_SHA2_sha256_init`) has an MIT header, including its own copyright and permission notice. `rg -Fn 'The above copyright notice and this permission notice' c/hacl/Hacl_Hash_SHA2.c` → :13–14 require inclusion; `rg -Fn '2016-2022 INRIA, CMU and Microsoft Corporation' c/hacl/Hacl_Hash_SHA2.c` → :3, exactly one (control). `rg -Fn 'Apache License 2.0 or MIT License' tools/release/NOTICES.md` → :11. This concerns what the download actually contains, not an opinion on license choice. Previous review-maintain-code-review.md:183 passed L-rel4; new evidence = source header vs actual archive.

```bash
(cd "$D/rep/$a"; echo 'notice'; grep -Fn 'HACL* (SHA-256)' NOTICES.md; grep -n 'Apache License' licenses/hacl-star.txt | head -1; grep -Fl '2016-2022 INRIA, CMU and Microsoft Corporation' NOTICES.md README.md LICENSE licenses/*.txt; rc=$?; echo "notice-rc=$rc"; exit "$rc"); echo "notice-test=$?"
```

Output: `11:| HACL* (SHA-256) | the program | Apache License 2.0 or MIT License | …`, `1: … Apache License`, `notice-rc=1`, `notice-test=1` (expected 0). Include the exact vendored MIT header as well as the repository license. Sync the index and test for that notice in the packaged files.

### reviewer-16-F5 · blocker · A failed library inspection counts as a passed floor

C, V, L-release3 · tools/release.sh:89–95. The process substitution feeding the NEEDED loop loses the inspector’s status. A failing command with no output leaves zero libraries to inspect and a successful gate, despite release.sh:6–9,86 requiring only glibc libraries. Independent oracle: an inspector that never returns a library table cannot certify this floor.

```bash
( objdump() { if [[ $1 == -p ]]; then echo 'objdump -p rc=76' >&2; return 76; fi; command objdump "$@"; }; export -f objdump; check; rc=$?; echo "inspect-rc=$rc"; test "$rc" -ne 0 ); echo "inspect-test=$?"
```

Output: `objdump -p rc=76`, `release: glibc ≤ 2.17 (floor 2.17)`, `release: fvtrace-0.1.0-linux-x86_64.tar.gz passed`, `inspect-rc=0`, `inspect-test=1`. Control: real objdump -p returned 6 NEEDED entries. Same status loss by inspection at :103–108 (otool -L), :119–126 (both objdump -p calls; printf does not propagate substitution rc). Capture the table with a checked pipeline first, reject no entries for these builds, then validate and print it.

### reviewer-16-F6 · major · An x86-64 binary passes as the ARM64 download

C, V, L-release1/3 · tools/release.sh:51–59,152–154; tools/gate.sh:398–408. README.md:43–44 and release.md:13 require one archive per listed platform. TARGET sets the file name, not the architecture; Linux checks only libraries and that it runs on the packaging host. A mistaken ARM runner label in build.yml would survive the portability check. The current labels are correct.

```bash
file .lake/build/bin/fvtrace
( DIST="$D/label" bash tools/release.sh package linux-arm64; rc=$?; echo "machine-rc=$rc"; test "$rc" -ne 0 ); echo "machine-test=$?"
```

Output on x86-64: `ELF 64-bit LSB pie executable, x86-64`, `release: fvtrace-0.1.0-linux-arm64.tar.gz passed`, `machine-rc=0`, `machine-test=1`. The build.yml ARM → x86 runner plant below also leaves fanout green. Check executable machine type against TARGET before accepting the archive; validate both runner-to-target maps.

### reviewer-16-F7 · minor · A directory passes for a required license file

C, V, L-release3 · tools/release.sh:148–151. release.md:15 requires files, not just paths with positive stat size. Replace musl.txt with an empty directory and regenerate the archive checksum:

```bash
( set -e; p="$D/rep/$a/licenses/musl.txt"; rm "$p" && mkdir "$p"; tar -czf "$D/dist/$a.tar.gz" -C "$D/rep" "$a"; (cd "$D/dist" && sha256sum "$a.tar.gz" >"$a.tar.gz.sha256"); ls -ld "$p"; check && rc=0 || rc=$?; echo "folder-rc=$rc"; test "$rc" -ne 0 ); echo "folder-test=$?"
```

Output: `drwxr-xr-x … /licenses/musl.txt`, `release: fvtrace-0.1.0-linux-x86_64.tar.gz passed`, `folder-rc=0`, `folder-test=1`. Require a regular nonempty file for each text.

### reviewer-16-F8 · minor · A valid relative TMPDIR breaks the synthetic check

C, L-release3 · tools/release.sh:140,147,166–170. mktemp can return a relative path. Switching into examples/synthetic/project changes what both bin and home name. Previous F28 fixed quote handling, not this directory change. Expected the same successful check as the plain control.

```bash
( under=$(mktemp -d ./relative.XXXXXXXX); trap 'rm -rf -- "$under"' EXIT; TMPDIR="$under" check ); echo "relative-control=$?"
```

Output: `tools/release.sh: line 169: ./relative.i577zVTh/tmp.lOs8BfmvQd/fvtrace-0.1.0-linux-x86_64/fvtrace: No such file or directory`, `release: fvtrace check --strict failed on examples/synthetic`, `relative-control=1`. Make tmp absolute before deriving either path.

### reviewer-16-F9 · minor · Moving an archive pair can change its checksum verdict

C, L-release1/3 · tools/sha256.sh:5 → tools/release.sh:81,139. Under GNU sha256sum a backslash in the directory causes escaped-name mode: field one begins with a literal backslash. The script stores it as part of the digest. The same path passes locally, then the byte-identical pair fails in an ordinary download directory. release.md requires a digest of the file, independent of directory.

```bash
( d="$D/dir\hold"; DIST="$d" bash tools/release.sh package linux-x86_64 >"$D/out" || exit; cp -r "$d" "$D/elsewhere"; a=fvtrace-0.1.0-linux-x86_64.tar.gz; cmp "$d/$a" "$D/elsewhere/$a" && cmp "$d/$a.sha256" "$D/elsewhere/$a.sha256" && echo 'pair: cmp rc=0'; head -1 "$d"/*.sha256; bash tools/release.sh check "$D/elsewhere" linux-x86_64 0.1.0 ); echo "dist-backslash-move=$?"
```

Output: `pair: cmp rc=0`, `\553e3602dacd2fb31c7d0cf5033dcf3defcd5fefa0757d1fa06294c7ea02f2a4  fvtrace-0.1.0-linux-x86_64.tar.gz` (digest varies), `sha256 differs from fvtrace-0.1.0-linux-x86_64.tar.gz.sha256`, `dist-backslash-move=1` (expected 0). Compute single-file digests via stdin, not a filename-bearing record.

## CI and dependency witnesses

Fresh shell per block, same host. Prefix F10–F16 with:

```bash
D=$(mktemp -d) || exit; trap 'rm -rf -- "$D"' EXIT; export FVTRACE_HOME="$D/home"; source tools/gate.sh
```

### reviewer-16-F10 · major · Lean install timeout ends the wrapper but not its download

C, V, L-ci1 · tools/install-lean.sh:21–30,52 → tools/fetch-tools.sh:71–72. ci.md:11 bounds every attempt to 180 seconds. The shell gets TERM/KILL, not its curl child (own --max-time 300). A retry can write the same .part while that child is alive. Prior F32 fixed TERM resistance of the direct child. The new case uses the actual fetch wrapper, a four-second local stand-in for curl and tests/tools/install-bound.sh’s two-second limit. No wall-clock verdict: the child writes a marker after bounded returns.

```bash
( cd "$D" || exit; mkdir -p i/tools; cp "$root/tools/"{fetch-tools.sh,tools.lock,sha256.sh} i/tools/; cd i || exit; export MARK="$D/curl-ended"; printf '%s\n' '#!/bin/bash' 'sleep 4; echo ended >"$MARK"; exit 1' >curl; chmod +x curl; export PATH="$PWD:$PATH"; source <(sed -n '/^bounded() {/,/^}/p' "$root/tools/install-lean.sh"); attempt_secs=2; bounded bash tools/fetch-tools.sh elan-init; rc=$?; echo "install wrapper=$rc"; echo deadline >"$MARK"; timeout 6 bash -c 'until grep -q ended "$MARK"; do sleep 0.1; done'; echo "curl after deadline: $(cat "$MARK")"; test "$(cat "$MARK")" = deadline ); echo "bounded-test=$?"
```

Twice: `install wrapper=124`, `curl after deadline: ended`, `bounded-test=1` (expected marker `deadline`). Bound and reap the actual transfer, not only the shell that launches it. Check its descendants on each supported CI OS.

### reviewer-16-F11 · minor · A different release tag passes the tool URL check

C, V, L-deps4 · tools/fetch-tools.sh:29–33. deps.md:22 requires the URL to name the line’s version. `index($5,$2)` also accepts a prerelease of that version. Previous L-deps4 passed, and the two existing half-bump probes still fire. New case: keep the version columns consistent but change the tag alone, on a platform other than the one being fetched. This tests only the URL check, without a download.

```bash
mkdir -p "$D/w/tools" "$D/w/.tools/bin"
cp tools/{tools.lock,fetch-tools.sh,sha256.sh} "$D/w/tools/"
cp .tools/bin/{actionlint,.actionlint.stamp} "$D/w/.tools/bin/"
cd "$D/w" || exit 2
bash tools/fetch-tools.sh actionlint && echo 'control: pass'
sed -i '/^elan-init .* darwin-aarch64 /s|download/v4.5.0/|download/v4.5.0-rc.1/|' tools/tools.lock
grep '^elan-init .* darwin-aarch64 ' tools/tools.lock | cut -d' ' -f1-3,5
bash tools/fetch-tools.sh actionlint; rc=$?; echo "lock-rc=$rc"; test "$rc" -ne 0; echo "lock-test=$?"
```

Output: `control: pass`, `elan-init 4.5.0 darwin-aarch64 https://github.com/leanprover/elan/releases/download/v4.5.0-rc.1/elan-aarch64-apple-darwin.tar.gz`, `lock-rc=0`, `lock-test=1`. Parse the releases/download tag component and compare the complete version after stripping one optional v.

### reviewer-16-F12 · minor · Workflow checks do not validate what the jobs actually run

V, L-ci1, L-release1/2/5 · tools/gate.sh:349–453. The committed workflows currently have the intended values. The enforceable obligations below have no firing check (late.md Engineering, L: “none or silent = finding”). Previous F73.5/F74 wired provision, whose existing probes all fire. New plants preserve the strings it checks while breaking other explicit relations:

- gate.yml:8,33,69,104: restrict pushes to ci/test instead of ci/**, bind all three SHARD values to lean, remove the restore prefix, or call a nonexistent file in place of build.yml. In particular, if SHARD is constant the checks shard itself no longer runs in CI. The scoped actionlint ignore still lets a nonexistent $/ workflow pass.
- build.yml:27,74: put linux-arm64 on x86 or replace lake test with echo. F6 demonstrates that the wrong Linux runner can also produce an accepted wrong download.
- fuzz.yml:29: omit digest, despite tools/fuzz.sh:19 and testing.md requiring all five.
- release.yml:11,31,51: remove the dry-run branch trigger, disable release mode, or count completed rather than successful runs. Each is independently detectable from the workflow.

```bash
mkdir -p "$D/w/tools"; cp -R .github "$D/w/"; cp tools/release.sh "$D/w/tools/"
cd "$D/w" || exit 2
for pair in 'gate@s/^      SHARD: .*/      SHARD: lean/' \
 'gate@s/ci\/\*\*/ci\/test/' \
 'gate@/restore-keys:/,+1d' \
 'gate@s|workflows/build.yml$|workflows/other.yml|' \
 'build@s/run: lake test$/run: echo test/' \
 'build@s/ubuntu-26.04-arm$/ubuntu-26.04/' \
 'fuzz@s/page, digest/page/' \
 'release@s/release: true$/release: false/' \
 'release@s/--status success/--status completed/' \
 'release@s/ci\/release-\*/ci\/unused-*/'; do
 f=".github/workflows/${pair%%@*}.yml"; cp "$f" "$D/base"; sed -i "${pair#*@}" "$f" || exit 2
 echo "$pair"; cmp -s "$f" "$D/base" && exit 2
 fanout; x=$?; actionlint -config-file .github/actionlint.yaml .github/workflows/*.yml; y=$?
 zizmor --no-progress .github/ >"$D/out" 2>&1; z=$?; echo "fanout=$x actionlint=$y zizmor=$z"
 test "$((x+y+z))" -ne 0; echo "plant-test=$?"; cp "$D/base" "$f"
done
```

All ten independent mutations: `fanout=0 actionlint=0 zizmor=0`, `plant-test=1`. This is the fanout stage and the workflow linters, not GitHub execution. Extend the structural check and its probes to bind actual triggers, matrix-to-env/runner values, cache fallback, invocations and release conditions. Keep the existing positive controls.

Common test for F13–F15 in order (one independent mutation each; the last two are F15):

```bash
for expr in '.customManagers[0].matchStrings[0]="leanprover/lean4:v(?<currentValue>[0-9]+)"' '.packageRules[0].minimumReleaseAge="0 days"' '.packageRules[0].matchPackageNames=["/\\x/"]' '.packageRules[0].matchPackageNames=["/\\v/"]'; do
 echo "$expr"; jq "$expr" renovate.json >"$D/r.json" || exit 2
 FVTRACE_RENOVATE_JSON="$D/r.json" node --test tests/renovate/ >"$D/log"; rc=$?
 echo "suite rc=$rc"; grep -E 'pass [0-9]|fail [0-9]|RE2 refuses|minimumReleaseAge' "$D/log" | head -5
done
```

Control: `node --test tests/renovate/` 4/4. Also ran `FVTRACE_RENOVATE_JSON="$D/r.json" js_test` with each of the first three plants through the gate function (all 76 passed; both committed renovate probes fire).

### reviewer-16-F13 · minor · Renovate test accepts a truncated pin

V, L-renovate1 · tests/renovate/renovate.test.mjs:38–57. The dependency assertion reads depName alone. For lean-toolchain it expects the empty string, so any version fragment suffices. The first plant yielded `suite rc=0`, `pass 4`, `fail 0`; expected failure because the manager must extract the dependency on file, not just a version prefix. Independent extraction:

```bash
cat lean-toolchain; jq '.customManagers[0].matchStrings[0]="leanprover/lean4:v(?<currentValue>[0-9]+)"' renovate.json >"$D/r.json"
node -e 'const fs=require("fs"), rex=JSON.parse(fs.readFileSync(process.argv[1])).customManagers[0].matchStrings[0]; console.log("capture",new RegExp(rex).exec(fs.readFileSync("lean-toolchain","utf8")).groups.currentValue)' "$D/r.json"
```

Output: `leanprover/lean4:v4.37.0` but `capture 4`. The previous LAW-F6 covered no match; this is a wrong match. Compare the full currentValue and dependency identity to independently parsed file fields for each manager.

### reviewer-16-F14 · minor · An npm age override escapes the seven-day check

V, L-renovate1, L-deps1 · tests/renovate/renovate.test.mjs:175–182. deps.md:19 and renovate.md:10 set a seven-day floor. The second plant sets minimumReleaseAge to zero for the npm package rule at renovate.json:8–11, with no release-specific exception. The gate reads only the root value. Output: `suite rc=0`, `pass 4`, `fail 0` (expected red). Previous F73.2 added a root-level plant; check rule-level overrides too. This demonstrates a static-check gap, not that today’s pins are too new.

### reviewer-16-F15 · minor · RE2 checker accepts an invalid escape and rejects a valid one

S, V, L-renovate1 · tests/renovate/renovate.test.mjs:89–93,131–136,150; .claude/rules/renovate.md:10 (`rg -Fn 'escapes such as' .claude/rules/renovate.md`). Plants 3/4 above: bare `\x` → `suite rc=0`, 4 passed; `\v` → `suite rc=1`, 3 passed, 1 failed, `AssertionError [ERR_ASSERTION]: RE2 refuses "\\v" in "\\v"`. Contrary oracle: Google RE2 via its Python binding (not Renovate’s Node binding), controlling also for a valid group and F79’s known invalid repetition:

```bash
UV_CACHE_DIR="$D/cache" uv --no-config pip install --target "$D/lib" --only-binary :all: --exclude-newer 2026-12-15 google-re2 && python3 -I -c 'import sys; sys.path.insert(0,sys.argv[1]); import re2
for s in [r"\x",r"\v",r"(?P<value>[^ ]+)",r"x{1001}"]:
 try: re2.compile(s);print(s,"ok")
 except Exception as e: print(s,"REJECT",str(e))' "$D/lib"
```

Installed `google-re2==1.1.20261208` in temporary storage. Results: `\x REJECT b'invalid escape sequence: \\x'`, `\v ok`, named group ok, `x{1001} REJECT`. The latter agrees with F79; the new evidence concerns different branches. Check actual escape syntax (including required hexadecimal digits) and correct the rule’s example. Keep the full validator recipe.

### reviewer-16-F16 · minor · Dev Node range no longer fits the locked dependencies

C, S · package.json:8–10 and renovate.json:13. `rg -Fn '"node": ">=24"' package.json` and `rg -Fn 'engines = the dev requirement' renovate.json`. The lock requires ^24.15.0 or >=26 within that range for stylelint and configs (pnpm-lock.yaml:747,753,759,779), and >=24.8 for html-validate (:619). The earlier Renovate engines ruling (maintain-deferred-5.md:22) keeps the range rather than pinning to a single release. b07a9b2 changed the intersection. Independent oracle: pnpm 12.29.0’s engine check with the candidate version configured, not a substitute Node runtime.

```bash
app=$(mktemp -d "$PWD/.engine-review.XXXXXXXX") || exit; trap 'rm -rf -- "$D" "$app"' EXIT; cp package.json pnpm-lock.yaml "$app/"
( cd "$app" || exit 2; for n in 24.0.0 25.0.0 26.15.0; do echo "NODE=$n"; pnpm install --offline --frozen-lockfile --ignore-scripts --config.engine-strict=true --config.node-version="$n" >"$D/log" 2>&1; echo "pnpm=$?"; head -10 "$D/log"; done )
```

Results: `24.0.0` rc 1 `ERR_PNPM_UNSUPPORTED_ENGINE` (html-validate@11.29.0), `25.0.0` rc 1 (stylelint@18.2.0, wanted `^22.22.2 || ^24.15.0 || >=26.0.0`), `26.15.0` rc 0 (60 packages reused). Which incompatible package prints first can vary. Advertise the supported intersection (e.g. `^24.15.0 || >=26`) and check the dev requirement on each refresh. CI’s exact Node pin works.

## Register

- tools/renovate.sh:61–63: a stub returning one unrelated JSON message and rc 0 gave lookup rc 0 with zero output bytes. Consider requiring the update record; no live missing-record case established.
- .claude/rules/ci.md:11: read the opening trigger list as gate.yml’s, not CodeQL’s (codeql.yml:7 has main alone for pushes). Naming gate.yml there would remove ambiguity.
- .agent/deferred.md:6: security → MAIN

## Obstacles and coverage decisions

- Ran via the assigned vf.sh wrapper on vflab’s prepared Linux x86-64 build. The first run exceeded the shell’s 120 s foreground window during initial provisioning; its background log finished rc 0 after 8 min 53 s. `bash tools/gate-probe.sh release release_tmpdir release_guard provision fanout locks install meta renovate` → 35 passed, 0 failed. release-guard standalone → 6/6. fanout, workflows, meta and js_test rc 0 (76/76); zizmor reported default offline mode, not all audits available. Workflow permissions and scanner policy read only against the explicit rules.
- Scope: all M8 files, lockfiles via bounded structure/version queries (119 package/integrity entries in two pnpm documents; importer specs and Node constraints, not all transitive edges or upstream contents). Focused git history including a476cf0..3a01d43. Long combined output clipped; recovered missing kernel and gate portions by range, narrowed broad archive matches to relevant rulings. Tag commit identities, asset bytes and publication dates not re-fetched; checked local consistency, upgrade records and deferred holds. No independent advisory determination. No proof-bearing source changes or new product-test mutation campaign here; existing probe tests treated as positive controls per ops.md. M8 has no F decision entry.
- Not run by this reviewer: full gates, full probe suite, scale/timings, fuzz/mutation campaigns, CI, real publish/dry run/re-check, official repins and external Renovate validation/lookup (MAIN’s baselines). No macOS, Windows or ARM execution. Read workflow paths and historical run evidence instead. The archive fixture uses primed outputs, not a clean rebuild. No legal conclusion from F4. No remote services started.
- Refresh: checked argument forwarding and pre-resolution cleanup with a pnpm stub, plus malformed argument rc 2 and inputs intact. No live refresh or dependency upgrade. Renovate stubs proved date selection, successful JSON extraction and fallback rejection; live manager/registry behavior and actual Node 24 lookup unconfirmed. The host lacked Go, g++, an RE2 executable, system library, Python and Node bindings; ldconfig was outside PATH (checked /usr/sbin/ldconfig). Used temporary google-re2 via uv; F15 does not assert the hosted app’s precise binding version. The first pnpm offline control under /tmp could not access the normal store (ERR_PNPM_NO_OFFLINE_TARBALL for 26.15). Repeated in a fresh project-side scratch directory on its store filesystem: control passed. Node versions in F16 are pnpm’s engine-check inputs, not three installed runtimes.
- No other unresolved access or decision. Local and remote git status clean at close; proof scratch removed. Findings: 1 blocker, 3 major, 12 minor.

reviewer-16-DONE-1
