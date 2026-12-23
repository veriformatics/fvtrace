# reviewer-13 — M7 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-13-F1, reviewer-13-F2, reviewer-13-F3, reviewer-13-F4, reviewer-13-F5, reviewer-13-F6, reviewer-13-F7, reviewer-13-F8, reviewer-13-F9, reviewer-13-F10, reviewer-13-F11, reviewer-13-F12, reviewer-13-F13, reviewer-13-F14, reviewer-13-F15, reviewer-13-F17, reviewer-13-F18, reviewer-13-F19, reviewer-13-F22, reviewer-13-F23, reviewer-13-F24 | Read all 41 M7 files + hand-offs, including three tsconfig files; inspected 21 changed files a476cf0..3a01d43. Isolated gate, CLI, CI stub and script failures below. |
| K | reviewer-13-F20 | Checked dependency walks and registration tables. Parallel stage result collection works, incl. together-red. |
| S | reviewer-13-F1, reviewer-13-F4, reviewer-13-F5, reviewer-13-F6, reviewer-13-F8, reviewer-13-F9, reviewer-13-F10, reviewer-13-F11, reviewer-13-F12, reviewer-13-F13, reviewer-13-F14, reviewer-13-F15, reviewer-13-F16, reviewer-13-F17, reviewer-13-F18, reviewer-13-F19, reviewer-13-F22, reviewer-13-F23, reviewer-13-F24 | Checked README, spec, rules, tool comments, diagnostics, and historical claims against code + probes. |
| V | reviewer-13-F1, reviewer-13-F2, reviewer-13-F5, reviewer-13-F6, reviewer-13-F7, reviewer-13-F8, reviewer-13-F9, reviewer-13-F10, reviewer-13-F11, reviewer-13-F12, reviewer-13-F13, reviewer-13-F14, reviewer-13-F15, reviewer-13-F17, reviewer-13-F18, reviewer-13-F19, reviewer-13-F21, reviewer-13-F23, reviewer-13-F24 | 73 parameterless TestM entry points reachable directly or through suite helpers. Every named probe group is in dispatch; the red controls here expose gaps the committed controls miss. |
| L-lean1 | reviewer-13-F10, reviewer-13-F11, reviewer-13-F24 | Layout; 27 explicit claim definitions pair with 27 named proof roots on the baseline. Public underscore and private plants leave that count unchanged. |
| L-lean2 | reviewer-13-F10 | lean_style and layout probes fire on canonical spelling; Lean accepts spacing and attributes that style misses. |
| L-lean3 | pass | trust and trust_implemented_by: all 12 controls fired with the named cause, including aliases, constructor dependencies and all four replacement cases. |
| L-lean6 | reviewer-13-F10 | TrustMain is the sole current direct Lean import. The shipped-module detector missed another legal spelling. |
| L-lean13 | reviewer-13-F9 | Mutation suite passes, but --list on legal Lean misses binary + and real hex constants, and changes string data. |
| L-ops1 | pass | Pinned host Lean 4.37.0 and Node 26.15.0 match, bootstrap by vf.sh, lean_version fires in all five stages. Read tool, CI setup and path helper. Retry-test weakness under ops7. |
| L-ops2 | reviewer-13-F1, reviewer-13-F2, reviewer-13-F7, reviewer-13-F8, reviewer-13-F10, reviewer-13-F11, reviewer-13-F12, reviewer-13-F14, reviewer-13-F17, reviewer-13-F18, reviewer-13-F23, reviewer-13-F24 | Gate, wiring, checkers, workflows and stage result handling; stub runs prove missing, skipped and failed work can read green. |
| L-ops3 | reviewer-13-F3, reviewer-13-F4, reviewer-13-F6 | ledger controls pass; invalid input path, same-key different duration, and skipped CI job probes contradict the promised accounting. |
| L-ops4 | reviewer-13-F5, reviewer-13-F6, reviewer-13-F12 | Recorded CI fixture and eight ci_gate controls; added late registration and skipped required job without contacting GitHub. |
| L-ops5 | pass | Read fresh-host recipe and wrappers; bootstrap executed at each remote start. The reviewer workspace began primed, not an independent cold install. |
| L-ops6 | reviewer-13-F1, reviewer-13-F13 | fast_engine and together passed; synthetic export fixture changes behavior with an identical key. The same Lean filter reaches the fast stages. |
| L-ops7 | reviewer-13-F15, reviewer-13-F19 | Probe registry reconciled. No-op downloader and failed removal allowed false confidence. |
| L-ops10 | reviewer-13-F21 | Tracked changed M7 test/probe commits for witnesses. Confirmed one missing record; no claim about pre-a476cf0 history. |
| F: Stack | reviewer-13-F11, reviewer-13-F17, reviewer-13-F24 | Stack requires audit + replay. Ran the actual audit, self-trace strict check and statements path; unproved claims can disappear and zero self-replays can pass. No claim that any of the current 27 roots lack a proof. |

## Findings

In the frozen tree 3a01d433b509, rerun behavioral witnesses with the build wrapper (each aggregate red script returns 1). CI APIs and pinning responses are simulated, with no push or live release changes.

    bash <work-tree>/.scratch/review/vf.sh reviewer-13 "$(cat <work-tree>/.scratch/review/reviewer-13/red.sh)"
    bash <work-tree>/.scratch/review/vf.sh reviewer-13 "$(cat <work-tree>/.scratch/review/reviewer-13/controls.sh)"
    bash <work-tree>/.scratch/review/vf.sh reviewer-13 "$(cat <work-tree>/.scratch/review/reviewer-13/integration.sh)"
    bash <work-tree>/.scratch/review/vf.sh reviewer-13 'source tools/gate.sh; js_lint; echo gate=$?; oxlint --type-aware --deny-warnings tests/skill/'

File:line references resolve under <reviewer-13-tree>. Previous rulings searched in .agent/archive/review-*.md and maintain-*.md. No current root failed proof audit; false greens below are isolated counterexamples, not a claim that the released verdicts are wrong.

### reviewer-13-F1 · blocker · Tests/Harness.lean:84,106; tools/gate.sh:176,179

An inherited mutation filter suppresses both Lean suites. late.md Verification integrity requires green to mean tests run + passed. red.sh:13–16: FVTRACE_TEST_AREAS=args → 10/10 checks passed; typo → 0/0 checks passed (slowest: ), filter-native rc=0, filter-pure rc=0. Validate selectors and reject zero checks; full/fast gates must clear or reject focus. integration.sh:11–16 proves the same with legitimate names: notices-codec or notices separately → 0/0 rc0, notices,notices-codec → 104/104. Nested filtering at Tests.lean:73 and Tests/Notices.lean:631–640 suppresses either name alone.

### reviewer-13-F2 · blocker · tools/gate.sh:539,553

grep treats newline in a shard as alternative patterns; dispatcher matches it literally. ops.md Gate: each shard runs its stages. red.sh:18: --shard $'lean\nmisspelled' → leftovers rc=0 0.0s, gate rc=0 0.2s; no listed stage. Compare whole strings, require nonempty dispatch.

### reviewer-13-F3 · minor · tools/gate-ledger.sh:24,34–35,59

Unreadable ledger reads clean. ops.md Step ledger, late.md Gate: no evidence ≠ no red. red.sh:20: GATE_LEDGER=$tmp (directory) → awk: warning: command line argument … is a directory: skipped, ledger-directory rc=0. Distinguish absent from unreadable/non-file; propagate awk failures.

### reviewer-13-F4 · minor · tools/gate-ledger.sh:22,29,51

The command promises newest first, but matching skips the oldest red for a same-second collision. red.sh:21–24: append same D T probe unit reds of 1.0s then 2.0s; classify once → collision rc=1: D T probe unit 2.0 red, expected 1.0. Replay classifications as stack pops or add a unique key. Existing probe uses two identical rows.

### reviewer-13-F5 · blocker · tools/ci-gate.sh:53–58

Two identical reads can both predate an expected workflow. ops.md CI gate requires release on release-* and fuzz on fuzz-*. red.sh:26–48: 101 gate from read 1, red 102 release from read 3 → ci-gate: green; ci/release-plant deleted; late rc=0; workflow list reads=2. Simulation, not a claim about live GitHub latency. Require branch-triggered workflow names before stability counts. 2675e7a covers a second-read arrival only.

### reviewer-13-F6 · blocker · tools/ci-gate.sh:115,134

A successful workflow with a skipped required job is green. ops.md CI gate = every shard + portability. red.sh:26–49: gate (lean) skipped 574s and ledger skipped → ci-gate: green; ci/plant deleted, skipped rc=0. Require each mandatory job present + successful; allow intentional release dry-run publish skip.

### reviewer-13-F7 · blocker · tools/gate.sh:228–240

Checking a *.test.mjs filename does not prove any case ran. late.md Verification integrity, earlier F70. red.sh:50–53: throw in test.skip → tests 1, pass 0, skipped 1, node-skipped rc=0. Reject unexpected skips, TODOs and empty test runs via structured reporter.

### reviewer-13-F8 · minor · tests/skill/frontmatter.test.mjs:31–57,75–101

ops.md js-test promises YAML accepted as read by hosts. red.sh:54–57: literal byte 01 in description (od: 70 6c 65 01 76 61) → pass 2, skill-control rc=0. YAML c-printable excludes U+0001. Reject nonprintable source before scalar reading. Sweep 8 R5 deals with scalar resolution, not character validity.

### reviewer-13-F9 · major · tools/mutate.mjs:107–114,137–140

lean.md Mutation credit + module comment: binary +/- and integer literals, string content never mutated. red.sh:58–62: Fvtrace/Json.lean:143 contains four hex integers + four operators; --list prints four operators alone (mutants: 4). Valid Lean fixture (syntax rc=0): n+1 lists only 1; s! interpolation with if true then "3" else "4" lists 3 → 4 and 4 → 5, not true. Use token-aware sites and reassess credit. Earlier F31 fixed raw strings, not these cases. red.sh:111–115 explicitly fails with “RED Json.lean:143 expected 8 mutants, got mutants: 4” and “RED wrong operator or string site”.

### reviewer-13-F10 · blocker · tools/lean-style.sh:30–37

lean.md Layout + Style: ban Spec importing Proofs or theorem, shipped Lean imports. red.sh:63–70: double separator spaces after import and @[simp] theorem, both accepted by lake env lean rc=0; layout rc=0. Prior F73 only single-spaced unannotated forms. Inspect imported modules/declarations via Lean, retain text formatting checks.

### reviewer-13-F11 · blocker · TrustMain.lean:118–122

Excluding isInternal discards genuine unproved Prop defs, including a public _-prefixed one. lean.md Layout, TrustMain:9, spec Stack. red.sh:71–80 (corrected fixture; baseline 27 claims/0 findings): append to aggregate Spec the same false statement Fvtrace.version = "planted"; def Control → FAIL Fvtrace.Spec.Control: no proof, 28 claims 1 finding rc1. private def InternalClaim and def _InternalClaim each → trust: 27 claims, 0 findings rc0. Detect authored definitions structurally or prohibit these names at the boundary. Earlier F35 addressed aliases only.

### reviewer-13-F12 · blocker · tools/gate.sh:359–384, .github/workflows/gate.yml:33

fanout compares matrix + step but not SHARD binding; all three jobs can run checks and omit lean and e2e. ops.md Gate. red.sh:87–91 changes one line of the otherwise current workflow → 33: SHARD: checks; lost-shards rc=0. Validate the binding inside gate job and one-to-one matrix dispatch. Earlier F73 wiring and provisioning probes miss this.

### reviewer-13-F13 · major · tools/gate.sh:253–256; tools/fast-gate.sh:26–33

Engine key omits examples/synthetic/project that the actual differential reads (tests/engine/cases.mjs:21). late.md Gate cache = byte-identical input closure, F75. red.sh:92–103: exportedPage produced HTML length 756424 rc=0; removing that folder in the copy → ENOENT, lstat …/examples/synthetic/project rc=1, both keys rc=0 and RED engine key unchanged for a now-failing oracle. Hash a name+content manifest of every read (including binaries and effective seed), reject failed key reads.

### reviewer-13-F14 · minor · tools/meta-lint.mjs:73–80

ops.md spec stage: every Artifacts path exists. Checking only known top segments ignores every missing root file. red.sh:81–86: change TestMain.lean to TestMainGONE.lean in Artifacts → missing-artifact rc=0 (no prototype tags on host; unrelated skip announced). Prior F69 plant under tools/ is caught. Recognize source path syntax independently of current files and check tracked existence.

### reviewer-13-F15 · major · tools/gate-probe.sh:370–413

fetch_retry checks only rc. ops.md tools + Probes: enforce retry after 618 and 503, install after the third request. red.sh:104–107 substitutes a no-op fetch-tools.sh that only writes the marker skipped; probe fetch-retry: passed as expected, probes: 1 passed, 0 failed, no-download rc=0, skipped. Require the request sequence and installed bytes; sweep 8 R1 only checked a downloader that actually tried.

### reviewer-13-F16 · minor · tools/trust.sh:7; tools/gate-probe.sh:670

Stale comments (S). rg -Fn anchors: “fresh checkout always replays” vs .github/workflows/gate.yml:60–70 restores .lake/trust even on a fresh checkout and trust.sh:88–91 reuses passes (bf87c94). “warning outside the accepted two” vs FvtraceWasm/Build.lean:300–303,320 no accepted warnings (597885b). Update both texts.

### reviewer-13-F17 · blocker · tools/trust.sh:50–58,101; Fvtrace/Cli.lean:553–554,598

No self-trace replay still earns pass. Stack + Evidence binding, examples.md: each P* replays its statement fingerprint. controls.sh:12–23: delete .facts[].evidence.replay in a copy; baseline statement replays=12; after removal statement replays=0; real check --strict rc=0; statements prints “No fact or exclusion declares a replay command.” and statements-removed rc=0. Keep optionality for user traces; require every P* to name and execute the expected pinned verifier in the self-trace check. F71 addressed the cache key, not replay-set absence.

### reviewer-13-F18 · blocker · tools/gate.sh:470–472,524,530–531

filler and leftovers accept a failed file selection. late.md Verification integrity; ops.md filler + leftovers. controls.sh:24–27 supplies git returning 2 with “cannot list project files”; git-grep-failure rc=0 and git-list-failure rc=0. Distinguish no matches from git errors; capture and check both file lists and comm status.

### reviewer-13-F19 · major · tools/gate-probe.sh:22–23,32

Only preexisting targets have verified restoration. ops.md Probes: targets restored. controls.sh:28–42, isolated custom probe: new directory instead of regular file → rm: cannot remove … Is a directory, probes: 1 passed, 0 failed, incomplete-restore rc=0; regular file with failing rm → simulated rm failure, absent-restore rc=0, RED probe left a regular file behind. Check rm status and absence before discarding restoration state.

### reviewer-13-F20 · minor · TrustMain.lean:136–138,145–147,233–235

late.md Review Cleanup. Three identical closure expansion functions across audit and fingerprint; “some (meaningDeps ci)” anchors all three via rg -Fn. These should always follow the same graph; F30 previously arose from divergent walks. Extract the non-core dependency expansion once.

### reviewer-13-F21 · minor · tools/gate-probe.sh:520; .claude/rules/ops.md:12

New test witness absent in 6099db8. rg -Fn anchor “trust-ctoridx-pair” → one at :520; git show 6099db8 --format= -- tools/gate-probe.sh | rg -Fn trust-ctoridx-pair → one added expect. Positive body control: git show -s --format=%B 6099db8 | rg -nF trust-ctoridx-pair → one “trust-ctoridx-pair ships here.” Inspect full body: no command or failing output; git show -s --format=%B 6099db8 | rg -ni 'gate-probe|probe_trust|probe trust|^red:|reaches implemented_by|implemented_by Fvtrace\.Planted' → rc1. 4a2a157 defers that case; 11e6076 records a different case (trust-ctoridx-case). Record retrospective mutated-grade witness, not history rewrite.

### reviewer-13-F22 · major · tools/pin-tool.sh:24–38

The asset-count check accepts duplicate platforms and drops another pin, contrary to deps.md Bump recipes “every platform line + digest”. integration.sh:17–26 mocks four release assets with two Linux x86_64 variants but no Linux Arm: pin-tool: actionlint pinned to 8.0.0; missing-platform rc=0, diff -linux-aarch64 +linux-x86_64. Compare exact platform multiset and digest shape before replacing any pin; simulated release, no claim about live upstream.

### reviewer-13-F23 · blocker · tools/gate.sh:273

Typed lint skips tests/skill/, present in js-test, js-format and tsconfig. ops.md js-lint + late.md deterministic checks; no grading exemption. Run source tools/gate.sh; js_lint; echo gate=$?; oxlint --type-aware --deny-warnings tests/skill/ in vf.sh. Gate js-lint rc=0, direct rc=1 “Found 0 warnings and 6 errors.” tests/skill/frontmatter.test.mjs:36 no-unsafe-assignment, :106 and :134 no-floating-promises, :108 prefer-set-has, :129 no-base-to-string, :135 consistent-function-scoping. Derive file lists from JS suites; fix the errors.

### reviewer-13-F24 · major · tools/trust.sh:79–88; TrustMain.lean:244; lakefile.lean:100–102

Standalone audit loads stale .oleans. README:318–320, lean.md Layout. integration.sh:29–45: isolated built graph 27 claims, 0 findings. Add a public unproved UnbuiltClaim in Fvtrace/Spec.lean; rebuild fvtrace-trust only and run lake exe fvtrace-trust --proofs as trust.sh does → trust: 27 claims, 0 findings; edited audit rc=0. Compile the changed module → FAIL Fvtrace.Spec.UnbuiltClaim: no proof; trust: 28 claims, 1 findings; refreshed audit rc=1. Ensure Fvtrace + consumer are built before standalone audit/export. The normal full gate already orders lean-build first. This test ran the real audit command, not the entire kernel replay/cache flow.

## Register

- tools/gate.sh:311,334; TrustMain.lean:170,202 — security → MAIN.
- tools/gate-probe.sh:654 — assets_test runs the prior test executable even after a failed rebuild. I did not establish a matching stale failure.
- tools/gate.sh:101, tools/fast-gate.sh:16–46 — parallel and serial execution and the fast gate's ran list are kept separately. Derive skip reporting from actual dispatch if that list grows.

## Obstacles and coverage

- Frozen tree inspected read-only. All 41 M7 files, including the three TypeScript configurations. Some long tool display results were clipped; retrieved missing M7 text from the complete Read results. History review focused on a476cf0..3a01d43 and explicit earlier rulings; no exhaustive claim about older commits. No cold install or non-Linux system run. No direct Lean LSP; used the pinned remote Lean and Lake; shell, JS and Python LSP supported. One malformed search regex and one control-character command rejection were corrected with raw literals.
- The first remote startup finished after 7 min 5 s. Local rg used for searches; the remote shell resolved jq but not rg. The first claim fixture covered too little of the module tree (“Fvtrace.olean … does not exist”); I rebuilt that fixture over a full copy of the compiled library. The remote workspace has no prototype tags, so the unrelated meta-lint tag check reported a skip. No live GitHub run or upstream API sample; F5, F6 and F22 are controlled responses. No real cache-hit standalone trust run for F24. The 12 committed trust probes and audit executable were run, not the full six-kernel replay.
- Project controls passed: 96 distinct checks from 28 of 46 named groups (61+18+12+5). Not run here: capability, audit, cli, lean_pure, palette, meta_lint, renovate, assets, wasm, engine, scale, compare, release, locks, c_headers, release_guard, release_tmpdir, fuzz. MAIN owns the full gate, full probes, browser/scale checks, campaigns, CI and release runs, and security review. Individual checks here were not a replacement. A 12,000-site mutation list produced all 12,001 expected lines; no output-loss finding.
- Decisions: count a missing required workflow/job as red even if the listing has stabilized; allow intentional publish skip on a dry run. Require exact proof-replay coverage on the self-trace alone; keep optionality on user traces. Do not infer a product verdict error from a failed gate control.

reviewer-13-DONE-1


