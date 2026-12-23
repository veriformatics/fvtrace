# reviewer-15 — M8 at 3a01d43

15 merge findings: 2 blocker, 3 major, 10 minor. F5/F6 = explicit release verification can report success without establishing the target CPU or completing library inspection. F4 = omissions in an otherwise valid archive. No claim that the current workflow uses a wrong runner or that an existing published binary has the wrong CPU. Short ids in the table share prefix `reviewer-15-`. Paths and line numbers refer to the frozen tree.

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-15-F4 F5 F6 F7 F8 F9 F14 | Archive construction/check + failure paths; CI and install subprocesses; tools/wasm + pnpm pin readers and writers; Renovate config + shell wrappers. Linux real runs and fixture tests below. |
| K | reviewer-15-F3 | Compared scripts, caller paths, dependencies, both matrices and published names, shared action and guard fixtures; fixture targets deliberately independent. Repeated host key logic. |
| S | reviewer-15-F1 F2 F4 F15 | Compared declarations, comments, README, notices, rules and claim/evidence rows with consumers and output. False-green evidence → V. |
| V | reviewer-15-F5 F6 F7 F8 F9 F10 F11 F12 F13 | Checked runner selection and mutations in temporary copies; 35 targeted positive controls passed; additional failures below. No M8 Lean proofs or Lean mutation scope. |
| F | n/a no M8 Decisions entry | Review ledger M8: F explicitly n/a; Intent-facing claims (archive + install) covered by C, S. |
| L-ci1 | reviewer-15-F8 F13 F15 | Read 5 workflows + composite, 17 external SHA references, four local calls, triggers, permissions as stated only, caches, shard setup and targets. install/fanout/provision probes passed; extra plants expose omissions. |
| L-deps1 | reviewer-15-F12 | Read 7-day root setting, counted 119 lock resolutions (17 + 102 by section), b07a9b2, 2877bbf, 92a8cd9, maintain-upgrade-3 and deferred dates. Root plant red. No independent registry timestamps. |
| L-deps2 | pass | refresh-lock.sh:11–20 + fresh temp fixture: bad argument refused before deletion, pnpm spy saw both paths removed, 10080 minutes + separate pinned pnpm and scoped exe flags. b07a9b2 records real resolution. No new registry resolution. |
| L-deps3 | pass | Read pin-tool, pin-wasm, vendor-hacl, all tool URL/platform keys, both workflow-action SHA forms, 2877bbf, b07a9b2, 92a8cd9. Recipes match writers. Live tag lookups and byte reruns → MAIN B7. |
| L-deps4 | reviewer-15-F9 | Both shipped half-bump probes fired. The additional version-prefix and malformed line cases passed unexpectedly. |
| L-deps5 | pass | Without runner label exceptions actionlint 1.7.12 rejects ubuntu-26.04 and ubuntu-26.04-arm; with them it still rejects planted ubuntu-26.05 (rc 1). |
| L-ops9 | pass | ops.md:11 points to ci.md; ci.md:2–7 scopes .github/**, install, CI gate and Renovate. Concrete policy → L-ci1. |
| L-release1 | reviewer-15-F5 F13 | build and installed matrices currently agree with publish. Existing provision probes fire. Real Linux binary mislabeled by target and missing workflow enforcement. |
| L-release2 | reviewer-15-F13 | Read tag/branch/manual conditions, main gate requirement, archive guard before attest/publish, installed sources. Guard 6/6; wrong suffix caught by probe but not per-commit gate. No hosted run. |
| L-release3 | reviewer-15-F5 F6 F7 | Packaged the prebuilt binary, checked, unpacked and repacked on Linux; real synthetic strict check, meta floors + release/tmp probes passed. Missing CPU/type validation and masked inspection failure. |
| L-release4 | reviewer-15-F4 | Traced source copy paths and notice index; actual x86_64 archive lacks the SHA-256 source notice and GPL v3 text referenced by the GMP terms. 92a8cd9 records libuv text equality, not re-downloaded. |
| L-release5 | pass | Both workflow calls + both local action calls use $/; scoped actionlint exceptions. Plant owner/repo/.github/workflows/build.yml without ref → actionlint rc 1 [workflow-call], zizmor refuses to parse. |
| L-release6 | pass | Ran gate-probe release: package control ok, digest/version/license/glibc plants rc 1; release_guard + quoted TMPDIR controls ok. macOS/Windows outside host: f973f9a records planted CI 41192970514, later Mac floor plant in maintain-deferred-6.md:14. |
| L-renovate1 | reviewer-15-F10 F11 F12 | Clean suite 4/4; both existing probe plants fired. New partial match, two regexes and npm rule override each remained 4/4. |
| L-renovate2 | pass | Option validity explicitly manual. Last edit d96122d records strict validator rc 0 without fallback (command predates wrapper); 677f0bc records wrapper + planted lookbehind. No later config diff. |
| L-renovate3 | reviewer-15-F14 | Offline release-time and pnpm log fixtures: version sort, Node 24, managers and expected filter match checked, missing record silent. No live lookup. |

## Findings

### reviewer-15-F1 · minor · S · package.json:9, renovate.json:13

The stated Node range exceeds the locked dev tools' own ranges. Anchors (here and below: `rg -Fn '<bytes>' <file>`): `"node": ">=24"`, `package.json engines = the dev requirement (a floor)`. Compare `pnpm-lock.yaml:757–759` (`stylelint@18.2.0:` → `engines: {node: ^22.22.2 || ^24.15.0 || >=26.0.0}`) and :617–619 (`html-validate@11.29.0:` → `engines: {node: ^22.22.0 || >= 24.8.0}`). Node 24.0 fits the advertised floor but neither dependency; 25 fits the floor but not stylelint. These run in gate `js-lint`. No claim that a particular install aborts. d96122d's rationale (disable Renovate replacing a range by one pin) stands; the direct dependency upgrades in b07a9b2 and their locked ranges are the new evidence. CI's 26.15.0 fits.

Fix → retain a range agreeing with all required tools (e.g. `^24.15.0 || >=26` if the remaining dev tools agree) and keep the exact CI pin separate.

### reviewer-15-F2 · minor · S · .github/workflows/release.yml:136

Stale reason for a correct checkout-by-commit: `tools/ci-gate.sh deletes a green` … `branch early.` But `tools/ci-gate.sh:3–6,108–135,146–147` waits for every discovered run including release, refuses any red, then deletes. See `git show 2675e7a -- tools/ci-gate.sh` (single gate wait → all workflows); `ops.md` CI gate agrees. A rerun after the branch is gone still warrants the SHA; early deletion while a known release runs is not the normal lifecycle.

Fix → name immutable checkout + reruns after branch deletion, not early deletion.

### reviewer-15-F3 · minor · K · tools/release.sh:37–44 and tools/fetch-tools.sh:12–22

The same five-way uname → lock key map lives twice (anchor both: `Linux-aarch64 | Linux-arm64)`; macOS clauses merely reordered). These keys must agree for the same host and platform vocabulary. `late.md` Review, Cleanup: merge near-duplicate blocks. Separate errors and callers do not require duplicating the map. Earlier F52 merged CI's duplicated engine bootstrap; this is a different pair.

Fix → source one shell platform-key helper; keep callers' own diagnostics. Include the helper in the isolated fetch probe fixtures.

### reviewer-15-F4 · major · C/S/L-release4 · tools/release.sh:64, tools/release/NOTICES.md:4,11

The real archive's index points to `licenses/hacl-star.txt` for `Apache License 2.0 or MIT License`. But `cp c/hacl/LICENSE` ships only Apache 2.0 (see `c/hacl/LICENSE:1–2`); the SHA-256 C that `lakefile.lean:115–121` compiles carries `/* MIT License` and the copyright + permission notice, including `The above copyright notice and this permission notice shall be included in all` (`c/hacl/Hacl_Hash_SHA2.c:1–23`). This concerns the promised texts and actual shipped notices, not a legal opinion on dual licensing. Earlier review L-rel4 counted seven files; this compares the bytes with the compiled source.

Proof: runner F4. Package + `sha256sum -c` pass; source copyright positive control expected 1, got `1`; `cmp` against the Apache-only file rc 0; searching all seven archive license texts gives `FAIL F4: archive copyright grep rc=1`. Fix → ship the vendored source's actual MIT notice beside the project-level text, name it in the index and test the contents.

Same packaging assumption, GMP (tools/release.sh:63, NOTICES.md:16–19). The archive itself says `fvTrace links GMP statically.` (this Linux binary: 518 symbols beginning `__gmp`). The copied `licenses/lean-toolchain.txt` declares LGPL v3 at :1176 and states in §4(b), :1269–1270, `Accompany the Combined Work with a copy of the GNU GPL and this license` / `document.` The archive contains the LGPL text but not the referenced GPL v3 text. This is a missing document, not a judgment on the other terms. Include the referenced text, index it, and check for it too.

Additional F4 witness (Bash, same host, shell block separate from the aggregate runner). Positive control: exactly one LGPL version line in the toolchain file. Actual: `1176:The GNU MP library is distributed under the GNU LGPL license v3:`, `1269:   b) Accompany the Combined Work with a copy of the GNU GPL and this license`, `1`, `FAIL F4: GPL heading grep rc=1`, rc 1.

```sh
set -euo pipefail
D=$(mktemp -d); trap 'rm -rf -- "$D"' EXIT; export FVTRACE_HOME="$D/home"
DIST="$D" bash tools/release.sh package linux-x86_64 >/dev/null
a=fvtrace-0.1.0-linux-x86_64
(cd "$D" && tar xzf "$a.tar.gz")
cd "$D/$a"
grep -nF 'The GNU MP library is distributed under the GNU LGPL license v3:' licenses/lean-toolchain.txt
grep -nF 'Accompany the Combined Work with a copy of the GNU GPL' licenses/lean-toolchain.txt
grep -cF 'Version 3, 29 June 2007' licenses/lean-toolchain.txt
if grep -iE '^[[:space:]]*GNU GENERAL PUBLIC LICENSE[[:space:]]*$' LICENSE README.md NOTICES.md licenses/*.txt; then exit 0; else rc=$?; echo "FAIL F4: GPL heading grep rc=$rc"; exit 1; fi
```

### reviewer-15-F5 · blocker · C/V/L-release1/L-release3 · tools/release.sh:51–59,152–163; .github/workflows/build.yml:27–28

The target string selects an archive name and OS family but never constrains the binary's CPU. README Install:43–44 and release.md:13 promise Linux x86-64 and ARM64 archives for their respective systems. The build check certifies a mislabeled archive. In this workflow `installed` can detect it only after publication if the second matrix is correct. The current checked-in runner pair is correct.

Proof: runner F5. `objdump -f` → `file format elf64-x86-64`; packaging those exact build outputs as ARM64 → `release: fvtrace-0.1.0-linux-arm64.tar.gz passed`, `FAIL F5: rc=0, wanted refusal`. F13-runner separately shows a plausible matrix typo escaping static checks. Fix → check the actual machine type against an exact release target before declaring success, not only that this runner can execute it.

### reviewer-15-F6 · blocker · C/V/L-release3 · tools/release.sh:89–95,103–109,119–126

Library inspection can fail while the archive passes, contrary to `no library beyond the platform's own` (:7) and release.md:15. A failing process substitution feeds an empty loop; its exit status is not the loop's. The separate Linux symbol-version scan cannot establish the missing dependency list. The same pattern appears on macOS and Windows; the Windows repeat is inside printf. Only Linux exercised.

Proof: runner F6 sends a failure only for `objdump -p` and delegates other calls; `planted objdump -p rc=42`, `release: fvtrace-0.1.0-linux-x86_64.tar.gz passed`, `FAIL F6: rc=0, wanted refusal`. Fix → collect the import list with pipeline status checked (including empty/unparseable results); then inspect it and reuse it for logging.

### reviewer-15-F7 · minor · C/V/L-release3 · tools/release.sh:148–150

`-s` tests size, not file type. On this host a directory at a license path passes. release.md:15 requires files; README:66–67 and NOTICES.md:3–4 promise the texts. The existing license probe removes a path; it does not replace it with another type.

Proof: runner F7 replaces the packaged `licenses/musl.txt` by an empty directory and recomputes the archive digest → `release: fvtrace-0.1.0-linux-x86_64.tar.gz passed`, `FAIL F7: rc=0, wanted refusal`. Fix → require nonempty regular files for all required texts; add a type-substitution case.

### reviewer-15-F8 · major · C/V/L-ci1 · tools/install-lean.sh:20–35,52; tools/fetch-tools.sh:71–73

`ci.md:11` says `each attempt ≤ 180 s` and `a download that ignores TERM still ends`. `bounded` signals only the direct child, here bash, not the downloader that bash is waiting for. Its curl has a 300 s bound. The next attempt may start while the previous download still writes the same .part. Earlier F32 and today's install probe cover a direct child, not the real wrapper's child.

Proof: runner F8 uses the shipped functions and actual fetch script with a 2 s scaled budget (like tests/tools/install-bound.sh), replacing only curl by a 3 s marker writer. At return started exists but done does not. Output: `bound_rc=124`, then `FAIL F8: download completed after timeout`. This is positive completion evidence, not a wall-clock red on the loaded host. Fix → terminate and reap the whole attempt or bound the download directly with the remaining budget before retry.

### reviewer-15-F9 · minor · C/V/L-deps4 · tools/fetch-tools.sh:29–33

`deps.md:22` requires one version for all lines of a name and matching versions in its URLs. The checker tests substring containment, and silently skips non-comment lines unless they have exactly five fields. It can accept a line whose tag and asset name both contradict its version or an inconsistent line on another platform. Earlier L-deps4 and the shipped probes demonstrate a simple single-line version edit, not either case here.

Proof: runner F9. The clean lock passes; all four actionlint tokens 1.7.12 → 1.7.1, keeping all URLs at v1.7.12 → `FAIL F9-url: rc=0, wanted refusal`. One Darwin row 9.9.9 plus an extra field → `FAIL F9-format: rc=0, wanted refusal`. The all-row check runs before filtering for the already installed elan-init. The ordinary 9.9.9 edit without the sixth field was refused. Fix → reject malformed rows and compare the complete release tag (with optional v), not an arbitrary substring; retain generic fixture URLs for the local fetch probes.

### reviewer-15-F10 · minor · V/L-renovate1 · tests/renovate/renovate.test.mjs:37–57

The extraction test compares only depName; for lean-toolchain even that is the fallback empty string. It does not require that the version was extracted. `renovate.md:10` and `ci.md:11` require extraction of the actual pins. LAW-F6 repaired a no-match case; a partial match now gives the same green as a complete one.

Proof: runner F10 uses a valid named capture of the first digit only. Independent oracle = `lean-toolchain:1` (`leanprover/lean4:v4.37.0`). Actual `extracted 4`, suite `pass 4`, `fail 0`, `FAIL F10: rc=0, wanted refusal`. Renaming the currentValue group to discarded also passed in a separate trial. Fix → derive expected names, versions and package references from the lock columns and toolchain format, independently of the regex, and assert the full extraction.

### reviewer-15-F11 · minor · V/L-renovate1 · tests/renovate/renovate.test.mjs:94–98,109–127

`renovate.md:10`: the gate must reject syntax RE2 refuses. Prior F79 added a nested count product but a zero-count outer group cancels a prohibited inner count; count >1000 is invalid in its own right (:5,153–159). Also, for JS's empty negated class the scanner skips the closing bracket and stays in the class, hiding the following lookahead. The actual config is not implicated.

Proof: runner F11. `(a{1001}){0}` and `[^](?=x)` both give `pass 4`, `fail 0`, `FAIL F11-count: rc=0, wanted refusal` and `FAIL F11-look: rc=0, wanted refusal`. The pinned actionlint's Go regexp parser (independent cross-check, not Renovate itself) returns rc 3 on both, respectively ``invalid repeat count: `{1001}` `` and `missing closing ]`. A plain `a{1001}` was refused by the suite. Prior reviewer-51 F2 records the real RE2 restriction; here the contract also explicitly lists lookaround. Fix → enforce a static accepted subset including individual repetition bounds and valid character classes, or compile with RE2 as part of this check.

### reviewer-15-F12 · minor · V/L-deps1/L-renovate1 · tests/renovate/renovate.test.mjs:175–182

The test reads only the top-level minimumReleaseAge. A package rule can set a shorter age for an entire manager. `deps.md:19` and `renovate.md:10` require the seven-day floor, subject to explicit exceptions. The existing F73 probe plants only at the top level; this is a new scope, not evidence of a short-lived pin already adopted.

Proof: runner F12 puts `minimumReleaseAge: "1 day"` on the npm rule at `renovate.json:8–11`, keeping the top-level seven days. Actual `pass 4`, `fail 0`, `FAIL F12: rc=0, wanted refusal`. Fix → hold every explicit override to the same bound or constrain exceptions to named, justified releases.

### reviewer-15-F13 · major · V/L-ci1/L-release1/L-release2 · tools/gate.sh:359–454,303

The gate checks scattered workflow lines rather than the required wiring. `late.md` Engineering requires a firing deterministic check for decidable rules; `ci.md:11`, `release.md:13–14` give the relations. The current workflows implement them, but the gate accepts losing entire jobs, platform coverage, or the release suffix agreement. In particular `provision` strips both suffixes before comparison, and the test that already catches that error runs only through `tools/gate-probe.sh:1080`, outside the per-commit gate. This is distinct from F73's missing matrix entries and the later R7 key/weekly-skip fixes, whose shipped probes still fire.

Proof: runner F13. On an isolated copy (target restored between plants): Prettier + fanout (including provision) + actionlint + zizmor all exit 0. Each row emits `FAIL F13-<name>: rc=0, wanted refusal`:

| name | one edit, lines in .github/workflows/ |
|---|---|
| trigger | gate.yml:8 drops ci/** pushes |
| shard | gate.yml:33 always routes to checks despite 3 matrix entries |
| restore | gate.yml:69–70 drops the prefix for previous commits; exact key includes the SHA |
| paths | gate.yml:66 loses the wasm exclusion |
| portability | gate.yml:103–104 loses every release build on normal pushes |
| timeout | build.yml:64 changes the install step bound from 10 to 55 minutes |
| runner | build.yml:27 runs the Linux ARM target on x86-64 (see F5) |
| test | build.yml:74 replaces lake test by echo skip |
| fuzz | fuzz.yml:29 loses the digest campaign, still in tools/fuzz.sh:19 |
| suffix | release.yml:68 expects a .zip instead of .tar.gz for Linux ARM64 |

On suffix, running the probe test itself separately changes `pass 6`, `fail 0` to `pass 1`, `fail 5`, rc 1 (`release: no dist/fvtrace-0.1.0-linux-arm64.zip`). Fix → check the effective events, jobs, bindings, steps, cache fields and platform pairs including archive extensions. Wire the guard test into a gate runner. Pin these plants in the probe suite.

### reviewer-15-F14 · minor · C/L-renovate3 · tools/renovate.sh:60–63

`renovate.md:12`: lookup prints the `packageFiles with updates` record. jq filters every other line and returns success on zero matches. A successful producer with changed logging can give an apparently successful lookup with no evidence. This concerns handling an absent record, not an assertion that today's service changed its log format.

Proof: runner F14 uses offline stand-ins for npm and pnpm. The control prints `"msg": "packageFiles with updates"`. Same rc 0 from pnpm, only a different msg → no record and `FAIL F14: rc=0, wanted refusal`. Fix → require at least one matching record (for example, jq -e), with a clear failure if none was read.

### reviewer-15-F15 · minor · S/L-ci1 · .claude/rules/ci.md:11

`lake build` of `any target but` fvtrace-fuzz is too broad a description of what reaches the page engine. `lakefile.lean:100–102` (`lean_exe «fvtrace-trust»`, root TrustMain) plus `TrustMain.lean:1` (only `import Lean`) has no dependency on `FvtraceEngine` or its `needs := #[engine]` (:90). Also `fvtrace-wasm` is an input to engine (:55–56,65–72), not dependent on it. The actual mixed build in `tools/gate.sh:173` includes FvtraceEngine and does need provisioning; current job placement is correct.

Fix → name the CI builds that reach the engine (the default build and the gate's two building shards), not a rule about every non-fuzz target.

### Red witness runner · F4–F14

At 3a01d43 in the primed Linux x86_64 tree with Lean on PATH, run this block as Bash. From the review-base checkout: `bash .scratch/review/vf.sh reviewer-15 "$(sed -n '/^```bash$/,/^```$/{ /^```/!p; }' .scratch/review/reviewer-15/verdicts.md)"`. It uses temporary copies; `reject` counts a passing bad input as a failure. Only an exit 0 on the unmodified control is valid evidence.

```bash
set -euo pipefail
D=$(mktemp -d)
trap 'rm -rf -- "$D"' EXIT
export D FVTRACE_HOME="$D/home"
source tools/gate.sh
fails=0
reject() {
  local id=$1; shift
  if "$@"; then echo "FAIL $id: rc=0, wanted refusal"; fails=$((fails+1)); else echo "ok $id refused: rc=$?"; fi
}
# F4–7: control = actual packaged binary, not a placeholder.
a=fvtrace-0.1.0-linux-x86_64
DIST="$D" bash tools/release.sh package linux-x86_64
(cd "$D" && sha256sum -c "$a.tar.gz.sha256" && tar xzf "$a.tar.gz")
check() { bash tools/release.sh check "$D" linux-x86_64 0.1.0; }
notice='Copyright (c) 2022-2023 HACL* Contributors'
grep -Fc "$notice" c/hacl/Hacl_Hash_SHA2.c
cmp c/hacl/LICENSE "$D/$a/licenses/hacl-star.txt" && echo apache-only-copy || :
if grep -F "$notice" "$D/$a/licenses/"*.txt; then :; else
  rc=$?; echo "FAIL F4: archive copyright grep rc=$rc"; fails=$((fails+1))
fi
objdump -f .lake/build/bin/fvtrace | sed -n '1,4p'
reject F5 env DIST="$D" bash tools/release.sh package linux-arm64
objdump() { if [[ $1 == -p ]]; then echo 'planted objdump -p rc=42' >&2; return 42; fi; command objdump "$@"; }
export -f objdump
reject F6 check
unset -f objdump
(cd "$D" && rm "$a/licenses/musl.txt" && mkdir "$a/licenses/musl.txt" &&
 tar czf "$a.tar.gz" "$a" && sha256sum "$a.tar.gz" >"$a.tar.gz.sha256")
reject F7 check
# F8: the real nested bash → curl path; time scaled as in tests/tools/install-bound.sh.
mkdir -p "$D/tools" "$D/bin"
cp tools/{fetch-tools.sh,tools.lock,sha256.sh} "$D/tools/"
source <(sed -n '/^bounded() {/,/^}/p' tools/install-lean.sh)
attempt_secs=2
printf '%s\n' '#!/bin/bash' 'echo started >"$D/start"' 'sleep 3' 'echo late >"$D/done"' 'exit 1' >"$D/bin/curl"
chmod +x "$D/bin/curl"
PATH="$D/bin:$PATH" bounded bash "$D/tools/fetch-tools.sh" elan-init || echo bound_rc=$?
[[ -f "$D/start" && ! -f "$D/done" ]] || { echo bad-control; exit 2; }
for n in {1..40}; do [[ ! -f "$D/done" ]] || break; sleep .1; done
if [[ -f "$D/done" ]]; then echo 'FAIL F8: download completed after timeout'; fails=$((fails+1)); fi
# F9: exercise the all-lines check with a warm, unrelated requested tool to avoid network.
mkdir -p "$D/.tools/bin"; cp .tools/bin/{.elan-init.stamp,elan-init} "$D/.tools/bin/"
bash "$D/tools/fetch-tools.sh" elan-init
sed 's/^actionlint 1.7.12 /actionlint 1.7.1 /' tools/tools.lock >"$D/tools/tools.lock"
reject F9-url bash "$D/tools/fetch-tools.sh" elan-init
sed '/^actionlint .* darwin-aarch64 /{s/1\.7\.12 /9.9.9 /;s/$/ extra/;}' tools/tools.lock >"$D/tools/tools.lock"
reject F9-format bash "$D/tools/fetch-tools.sh" elan-init
# F10–12: exercise the gate's own reader with the override its probe uses.
node --test tests/renovate/
variant() {
  jq "$2" renovate.json >"$D/m.json"
  reject "$1" env FVTRACE_RENOVATE_JSON="$D/m.json" node --test tests/renovate/
}
variant F10 '.customManagers[0].matchStrings=["leanprover/lean4:v(?<currentValue>[0-9])"]'
node -e 'const m=require(process.argv[1]).customManagers[0]; console.log("extracted",new RegExp(m.matchStrings[0]).exec(require("fs").readFileSync("lean-toolchain","utf8")).groups.currentValue)' "$D/m.json"
variant F11-count '.packageRules[0].matchPackageNames=["/(a{1001}){0}/"]'
variant F11-look '.packageRules[0].matchPackageNames=["/[^](?=x)/"]'
for re in '(a{1001}){0}' '[^](?=x)'; do
  printf 'paths:\n  .github/workflows/**/*.yml:\n    ignore:\n      - "%s"\n' "$re" >"$D/a.yaml"
  actionlint -config-file "$D/a.yaml" .github/workflows/fuzz.yml || echo regexp_oracle_rc=$?
done
variant F12 '.packageRules[0].minimumReleaseAge="1 day"'
# F13: isolated copies. Use the same two workflow scanners (explicit workflow paths outside Git).
cp -R .prettierrc.json .github "$D/"; cp tools/release.sh "$D/tools/"
g=.github/workflows/gate.yml
b=.github/workflows/build.yml
r=.github/workflows/release.yml
f=.github/workflows/fuzz.yml
static_checks() (
  cd "$D" || exit 2
  prettier --check "$1" && fanout && actionlint -config-file .github/actionlint.yaml .github/workflows/*.yml &&
    zizmor --no-progress .github/
)
plant() {
  sed "$3" "$2" >"$D/$2"
  if cmp -s "$2" "$D/$2"; then echo bad-plant; exit 2; fi
  reject "F13-$1" static_checks "$2"
  cp "$2" "$D/$2"
}
static_checks "$g"
plant trigger "$g" 's/branches: .*/branches: [main]/'
plant shard "$g" 's/^      SHARD: .*/      SHARD: checks/'
plant restore "$g" '/^          restore-keys:/,+1d'
plant paths "$g" '/!.*wasm$/d'
plant portability "$g" '/^  portability:/,+1d'
plant timeout "$b" 's/timeout-minutes: 10$/timeout-minutes: 55/'
plant runner "$b" 's/ubuntu-26.04-arm$/ubuntu-26.04/'
plant test "$b" 's/run: lake test/run: echo skip/'
plant fuzz "$f" 's/, digest]/]/'
plant suffix "$r" 's/linux-arm64.tar.gz/linux-arm64.zip/'
node --test tools/probes/release-guard.test.mjs
sed 's/linux-arm64.tar.gz/linux-arm64.zip/' "$r" >"$D/$r"
reject guard-control bash -c 'cd "$D" && node --test "$1/tools/probes/release-guard.test.mjs"' _ "$root"
# F14: no network. Stub npm's release inventory and pnpm's log, with a successful match first.
cp tools/renovate.sh "$D/tools/"
printf '%s\n' '#!/bin/sh' 'echo "{\"6.0.0\":\"2000-01-01\"}"' >"$D/bin/npm"
printf '%s\n' '#!/bin/sh' 'echo "{\"msg\":\"packageFiles with updates\"}"' >"$D/bin/pnpm"
chmod +x "$D/bin/"{npm,pnpm}
lookup() { env -u GITHUB_COM_TOKEN PATH="$D/bin:$PATH" bash "$D/tools/renovate.sh" lookup regex,npm; }
lookup
sed -i 's/packageFiles with updates/no packages read/' "$D/bin/pnpm"
reject F14 lookup
printf 'failed assertions: %d\n' "$fails"
test "$fails" = 0
```

## Register

`tools/release.sh:53`, `.github/workflows/release.yml:160`, `tools/gate.sh:496`, `tools/gate-probe.sh:915,1083`: one identical sed expression extracts the version five times. Consider sharing it in script callers; the tagged checkout used by re-check must still work.

## Obstacles and coverage

- Scope: 20 tracked M8 files (18 read whole, 2 locks by bounded queries including all 21 tool records and the pnpm direct specifiers, counts and engine declarations). Compared a476cf0..3a01d43, checked relevant cross-module consumers and previous ledger rulings. No unread target file. F follows the ledger's explicit n/a. Read ci.md's default triggers as gate.yml's (9a87c29), not a requirement to run CodeQL on unit branches. No review beyond stated workflow permissions and scanner policy.
- Host: the first vf.sh call exceeded the foreground tool timeout during shared-host priming, then completed successfully in 8 min 46 s. Linux x86_64, Lean 4.37.0, Node 26.15.0, pnpm 12.29.0. With FVTRACE_HOME temporary, `bash tools/gate-probe.sh release release_guard release_tmpdir provision fanout meta renovate install locks` → 35 passed, 0 failed, rc 0. Clean `source tools/gate.sh; fanout; meta; workflows` rc 0; zizmor's default offline warning applies. Archive control + synthetic strict check passed; shell wrapper checks used stand-ins, including a refused RE2 fallback. Aggregate red runner rc 1, `failed assertions: 22`; extra GMP witness rc 1. No repo commit, branch, push or retained probe files.
- No hosted CI/publish, non-x86 Linux, macOS or Windows execution. macOS/Windows import-loop behavior is inferred from the code. No fresh build, full gate/probe sweep, mutation campaign or timings (MAIN baseline). External publication dates, Action tag resolution, scanner/SDK re-pins and libuv upstream equality rely on repo records, not fresh network checks. Lock refresh validated with a pnpm argument spy, not a real re-resolution. No live Renovate service, config-validator download, registry lookup or token. The primed host lacked Go and rg in PATH, ldconfig and Python re2, and no re2.node turned up under .tools. Used the written RE2 exclusions, prior F79 compiler evidence and the actionlint Go regexp parser; did not run the native Renovate RE2 compiler. License checks compare specified texts, not legal adequacy or relinking.
- Several long inspection displays and the first complete red driver output lost middle lines. Recovered relevant excerpts from saved results or targeted queries; reran the final driver with output filtered to every assertion, suite counts, controls and status. An initial overbroad or malformed history/anchor search, a command rejected for a stray control character, and a nonmatching draft edit were corrected; none supplied evidence. No unresolved tool failure affecting the reported reproductions. No open brief decision.

reviewer-15-DONE-1
