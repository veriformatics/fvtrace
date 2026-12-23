# reviewer-22 — T at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| T1 | reviewer-22-F5 | `tools/{bootstrap,lean-env,fetch-tools}.sh`, `.gitignore`, `ops.md:3`, `gate.yml`, Lake + Node installation. G:145–161 `tools` fired on a missing local actionlint; P `fast_tools` refused host copies. Dry-run exposed a browser-tool exception. |
| T2 | pass | G:523–559 `leftovers`: P:631–639 untracked plant rc 1, clean rc 0. Checked `.gitignore`, `git check-ignore -v` for 9 outputs, source destinations (Lake, scanner and Node tools, CI ledger, tests, scale/load, comparison, mutation, pin/release and temporary paths), clean status after probes. Caller-selected outputs not implicit leftovers. Not a full Artifacts run. |
| T3 | reviewer-22-F6 | `ops.md:4,8`: full + fast gate names match `tools/{gate,fast-gate}.sh`. G `spec` accepts deletion or a broken command; no equivalent config guard. |
| T4 | reviewer-22-F1, reviewer-22-F3, reviewer-22-F6 | Judgment on live prose sample + tracked sign inventory (`git grep -nE` as below). Stale prose + deterministic gap; previous F63/F64 kept domain context, not outdated statements. |
| T5 | reviewer-22-F1 | Judgment: all rules, live state, contracts, dated/origin-marker scan and comment sample; active time limits, due dates, technical sources and evidence differ from origin stories. |
| T6 | pass | Judgment: all 12 rules + the skill procedure and references, including review, project writes, upgrade age and proof requirements. They direct a concrete operation; prohibitions identify specific actions or states. |
| T7 | reviewer-22-F2 | Judgment: `CLAUDE.md`, phase/design law, rules, specs/contracts, deferrals vs supplied machine guidance. Product decisions, contract predicates and run recipes have distinct roles. `CLAUDE.local.md` ignored at `.gitignore:14`; active exception below. |
| T8 | reviewer-22-F7, reviewer-22-F8 | 12 rules: bare ops as shared reference, 11 scoped, 116 globs. G:462 + meta-lint:20–38 green; P `meta_lint` malformed-list and dead-glob controls fired. Missing scoped records and delimiter bypass. Setup, locks and release scripted. |
| T9 | reviewer-22-F4 | Judgment over human-facing sample: simple instructions, named controls, shared terms; one unsupported promise. G:468–475 `filler`, P:546–549 README plant rc 1, clean rc 0. GUI wording exempt by Decisions; `fvtrace export --help` rc 0 + fallback e2e passed (1/1). |
| T10 | reviewer-22-F3 | Judgment: sampled comment strata below, notably snapshot caching, JSON fuel, GUI lazy lists, controller lifetime, retries and C. Kept test-oracle/edge-case and machine-read JSDoc apart from repetition, per prior F63/F64 (472378e). |
| T11 | reviewer-22-F1, reviewer-22-F7 | G:459–464 `spec`; `.agent/spec-lint:22–50` passed current file, rejected Extra/Tasks, deleted pointer and appended Phase history (rc 1 each). Five sections, empty work queue except pointer, MAINTAIN state. Read Artifacts + Decisions; top-level filename bypass and stale references below. |
| T12 | reviewer-22-F7 | All 5 `.agent/deferred.md` entries have substantive acceptance and pending triggers at target time (3 version holds, service contract, hardware event); compared `.agent/archive/maintain-{deferred-7,deferred-8,deferred-9,upgrade-3}.md` records. G `spec` caught absent marker but not empty criterion. |
| T13 | pass | Direct, external comparison: `cmp` rc 0 × 14, `CLAUDE.md`, all 3 `.agent/law/`, all 9 `.claude/agents/`, `.agent/spec-lint` vs `~/.local/app/agents/claude/{CLAUDE.project.md,law/,agents/,spec-lint}`. No copy or file-set drift; repo adaptations keyed in rules (e.g. `lean.md:28`). Upstream template not shipped to CI; see decisions. |
| T14 | reviewer-22-F9 | G:17–65,106–137,228–243,545–570, `Tests/Harness.lean:79–105`, `tools/{fast-gate,gate-ledger}.sh`. P `ledger`/`together` and palette timings passed. E2e lacks timing. No open-ended fuzz or mutation sweep in per-commit gate; cost sample below. |
| T15 | reviewer-22-F10, reviewer-22-F11 | `gate.yml`, `fuzz.yml`, G:359–454, `ci-gate.sh`, ledger + stub. P `fanout`, `provision`, `ci_gate`, `ledger` passed. Daily campaign + three shards as committed; unchecked binding and actual retry-order error. Historical fixes sampled, no live CI. |
| T16 | reviewer-22-F5, reviewer-22-F6, reviewer-22-F7, reviewer-22-F8, reviewer-22-F9, reviewer-22-F10, reviewer-22-F11, reviewer-22-F12, reviewer-22-F13, reviewer-22-F14 | `late.md:13–17` over T: G registry + check sources and P dispatch, rule owner/glob matrix, tests and cases below. Current probes do not cover these failures. Full probe suite belongs to MAIN B2; other modules’ L/V checks not recertified. |
| T17 | reviewer-22-F11, reviewer-22-F12, reviewer-22-F13 | G:248 `fuzz`: 21/21 inputs (7/2/4/4/4); deleting digest from a corpus copy → `fuzz-replay digest: FAIL no inputs`, rc 1. `tools/fuzz.sh:69–90` + daily workflow: five ASan/UBSan libFuzzer jobs. `Tests/Differential.lean:29` fixed seed, Node/Chromium engine suites fixed 20261022 default with explicit override. |
| T18 | reviewer-22-F6 | `.agent/contracts/units.md`: 205 unit rows across 19 tables with declarations or non-build markers; evidence sampled. Committed pin/vendor scripts, generated engine, replays and scale graders. Two `fvtrace pin` calls on a synthetic trace copy rc 0; outputs `cmp` rc 0. Tier deletion undetected. |
| T19 | reviewer-22-F14 | G:274,303,305 `js-lint`, `js-test`, `e2e`; `stylelint.config.mjs:5–6` ID/specificity plant rc 2, P `palette` contrast + Machado plants rc 1. `gui.spec.js:385,396,489` clean 3/3; disabling focus, 1400px body at 390px and 2s transition under reduce each failed; transparent-outline control passed incorrectly. |
| L-lean14 | reviewer-22-F6 | `git grep -nE '⇒\|≥\|≈' -- ':!.agent/archive' ':!c/hacl' ':!*.lock'`: 28 lines. Only template literals, operators or operator table, test data, GUI symbol, and sanctioned comments (`Delta:593`, `Cli:345`, `Proofs/Engine:559`, `style.css:337,1346`); no changed sign lines since `2675e7a`. Live queue plant goes undetected. |

## Findings

### reviewer-22-F1 · minor · T4/T5/T11 · superseded prose + provenance in live guidance

`CLAUDE.md:28–29,58`: a live line must still bind; drop dates, discovery events + superseded text. Exact `rg -Fn` anchors at the target:
- `.agent/spec.md:25` “supersedes the 60 s in Engine speed”: Engine speed (:23) already points at Response time and contains no such bound. `.agent/spec.md:53` “finalists were tried and dropped” is history, not the label rule that follows it. `.agent/spec.md:54` “Roles (user ruling, 2026-12-05;” dates the ruling, not its applicability.
- `Tests/Notices.lean:556` “reviewer-1 boundaries:”, `Tests/CliStore.lean:461` “(reviewer-3 R4)”, `tools/install-lean.sh:5` “install once held a job until its 60 min timeout”, `tools/gate-probe.sh:367` “an answer GitHub's release download gave CI runs”. Remove the origin labels/stories, not the tests’ boundary conditions, current timeout/HTTP reason, binding user decisions, data timestamps or evidence in `units.md`. Prior review F69(3) pruned this class; these occurrences remain, including new work since that review.

### reviewer-22-F2 · minor · T7 · live machine runbook duplicated in tracked queue

`.agent/deferred.md:9`, `rg -Fn 'EC asserts external PROCHOT' .agent/deferred.md` and `rg -Fn 'journalctl -t ac-power' .agent/deferred.md`. This is not merely a historical measurement: a tracked, active work instruction records one host's owner-specific charger/adapter setup, runbook, service, physical checks, and ignored evidence path. `CLAUDE.md:31` routes project facts true only on this machine to `CLAUDE.local.md`, whose reference-host/clamp section already carries the runbook (launch instructions). Prior F10 retired the general portability scan and left **history** alone; new evidence is the active clamp row introduced after that review (see `.agent/archive/maintain-deferred-7.md:31`), not an archive or a ban on all host labels. Keep the trigger, acceptance and local runbook pointer here. Route local facts and remedies to the local section alone.

### reviewer-22-F3 · minor · T4/T10 · stale C build comment

`c/page_engine.c:1` (`rg -Fn 'compiled to WebAssembly alone' c/page_engine.c`) contradicts the native page campaign: `tools/fuzz.sh:81–90` (“compile c/page_engine.c”, “extra=(”), `tools/fuzz/driver.c:51–68`. `39f6756` added the native target after the last bridge edit. The production target is WebAssembly, but the same C also builds natively. Qualify the claim or omit it; keep the embedded-NUL rationale. `CLAUDE.md:28,39` + S: no obsolete comments.

### reviewer-22-F4 · minor · T9 · an exported page cannot evaluate what-ifs in every browser

`rg -Fn 'opens in any browser' Fvtrace/Cli.lean README.md` → `Fvtrace/Cli.lean:98–99` “opens in any browser and” / “evaluates what-ifs there, offline”, `README.md:142` “opens in any browser, also offline, and computes what-ifs there.” Both summaries promise interactive offline computation without the condition. `README.md:258–259` says “without what-ifs”; `.agent/spec.md:32` and `kernel.md:158` E-gui require recorded-only fallback, also when DecompressionStream is missing. `tests/e2e/export.spec.js:188–205` even presses a fact in that state and expects the recorded view. State the engine condition in the command table + help; distinguish offline viewing from interactive computation.

### reviewer-22-F5 · minor · T1/T16 · bootstrap installs browser tools outside the checkout

`tools/bootstrap.sh:23` “pnpm exec playwright install chromium-headless-shell” installs executable tooling (not a package-store copy of a project install). No Playwright browser path is set for bootstrap or tests. G:145–161 guards scanner names only. `CLAUDE.md:14` requires project-local installation. Prior F69(1) checked scanner placement; this is a different executable. Red witness: ask Playwright itself for both destinations. Expected all paths under the checkout, observed `FAIL: browser tool outside checkout` twice, `2 installs` and `playwright-default=1`, control `2 installs` + `playwright-control=0`. Set the same local install and lookup path in bootstrap and all consumers; probe it.

```sh
pwpath() { pnpm exec playwright install --dry-run chromium-headless-shell | awk -v root="$PWD/" '/Install location:/ { sub(/^.*Install location:[[:space:]]*/, ""); n++; if (!index($0,root)) { print "FAIL: browser tool outside checkout"; bad++ } } END { if (!n) exit 2; print n " installs"; exit (bad>0) }'; }
pwpath; echo "playwright-default=$?"; PLAYWRIGHT_BROWSERS_PATH=0 pwpath; echo "playwright-control=$?"
```


### reviewer-22-F6 · minor · T3/T4/T16/T18/L-lean14 · decidable live-law checks never installed

`CLAUDE.md:19,28`; `late.md:13,16`. G:459–475 (`spec` / `filler`) and `tools/meta-lint.mjs:20–105` check some metadata but do not require the recorded commands, permitted symbols in agent prose, or nonempty unit tiers. The current gate descriptions and symbol exceptions are correct. The planted regressions below nevertheless pass. L-T2/L-T17 passed the former state; the command and unit cells are present **now**, not protected. `2675e7a` added the symbol rule; `lean.md:28` exempts five unchanged shipped comments and code, not a new queue sentence.

Each command below uses `plant` (common harness below); expected check rc 1, observed `<path> spec rc=0` (also `.agent/deferred.md filler rc=0` for the symbol plant), `FAIL: accepted plant`, wrapper rc 1. Compare the existing `P meta_lint` and `P filler` controls. Check the two named commands against their scripts, disallowed signs in live agent prose with code/legacy exceptions, and at least the presence of each tier field in the unit tables. Keep editorial quality, table content and tier fitness as judgments.

```sh
plant .claude/rules/ops.md '/^- Gate =/d' spec
plant .claude/rules/ops.md '/^- Fast gate/d' spec
plant .claude/rules/ops.md 's|bash tools/fast-gate.sh|bash tools/planted.sh|g' spec
plant .agent/deferred.md '5s/$/ A ⇒ B./' spec
plant .agent/contracts/units.md '257s/kernel-adjacent tooling (dev-only; readers of other people.s bytes)//' spec
```


### reviewer-22-F7 · minor · T8/T11/T12/T16 · metadata guards accept broken live inputs

`CLAUDE.md:32,58` and `ops.md:4` (“every path Artifacts names exists”, “each deferred entry carries” its acceptance); `late.md:13`. Earlier F69(5) wired the checker and sweep 7 fixed fences; the following are different inputs not covered by those probes:
- `tools/meta-lint.mjs:24–25` tests for a byte-exact LF opening delimiter. An opening BOM before a rule with an invalid list, or a CRLF conversion of the same malformed frontmatter, bypasses the entire check. Same malformed list with LF and no BOM: `not a quoted glob:   - [bad`, rc 1. `.gitattributes` normalizes CRLF on add, not the BOM or a dirty local run.
- `tools/meta-lint.mjs:76–80` ignores absent top-level files because `tops.has(first)` can only be true if the file already exists. A renamed top-level Lean entrypoint passes; control `Fvtrace/T22missing.lean matches no tracked file`, rc 1.
- `tools/meta-lint.mjs:100–102` tests the marker, not that a criterion follows it. A blank `Acceptance:` passes; deleting the marker fires `no "Acceptance:"`, rc 1.

All four invalid inputs below return `<path> spec rc=0` / `FAIL: accepted plant`, wrapper rc 1. Expect G `spec` rc 1 each. Normalize rule line endings/BOM before testing the delimiter (or reject them), recognize code files independent of existing top-level names, require acceptance text, add corresponding probes.

```sh
plant .claude/rules/web.md '1s/^/\xEF\xBB\xBF/;3s/.*/  - [bad/' spec
plant .agent/spec.md 's/`Main.lean`/`T22missing.lean`/' spec
plant .agent/deferred.md '$a- Probe, no criterion. Acceptance:   ' spec
plant .claude/rules/web.md '3s/.*/  - [bad/; s/$/\r/' spec
```


### reviewer-22-F8 · minor · T8/T16 · probe records missing on checker paths

`late.md:13` requires a firing record in a `paths:` rule on the check's files. No scoped rule covers `tools/meta-lint.mjs:20` (P:595), `tools/gate-ledger.sh:23` (P:954), `tools/mutate.mjs:132` (P:1074), `tools/fast-gate.sh:16` (P:1008). `ops.md:4–9` is bare and `lean.md:27` mentions mutation but omits its script from paths. Prior F69(7), fix `96d77b7`, explicitly kept G's stages in bare ops and added other specific globs. These are separate tools including the later meta-linter. Add the checker paths + specific firing records to scoped rules. Test: expect at least one owner per source. Observed `116 globs`, `tools/lean-style.sh [ 'lean.md' ]` control; others `[]`, `scope_status=1`.

```sh
node --input-type=module <<'NODE'
import {matchesGlob} from 'node:path'; import {readdirSync,readFileSync} from 'node:fs';
let glob = readdirSync('.claude/rules').flatMap(n=>[...readFileSync('.claude/rules/'+n,'utf8').matchAll(/^  - "([^"]+)"$/gm)].map(m=>[n,m[1]]));
console.log(glob.length, 'globs'); for (let p of ['tools/lean-style.sh','tools/meta-lint.mjs','tools/gate-ledger.sh','tools/mutate.mjs','tools/fast-gate.sh']) { const names=glob.filter(([n,g])=>matchesGlob(p,g)).map(([n])=>n); console.log(p,names); if(!names.length) process.exitCode=1; }
NODE
echo scope_status=$?
```


### reviewer-22-F9 · minor · T14/T16 · e2e omits slowest tests

`playwright.config.mjs:16` “reporter: "line"”, G:305 “e2e() { playwright test; }”. `late.md:7` + `ops.md:4` require “suites add their three slowest areas”. Prior F73(6) fixed Node tests in `21bc866`, not Playwright. With exactly three tests all should have times. Observed `ui-times rc=0`, three numbered names only, `3 passed (14.8s)` and `No per-test times` (grep rc 1). Control: G `node_tests tests/palette/` reported three names with 5/2/0 ms. Print three slowest tests at Playwright completion and pin the ordering with a fixture.

```sh
test ! -d "$r/e2eout" || exit 33
CI=1 FORCE_COLOR=0 playwright test --workers=1 --output="$r/e2eout" tests/e2e/gui.spec.js -g 'every control the Tab|a phone shows every|reduced motion:' > "$r/ui-times" 2>&1
rc=$?; echo "ui-times rc=$rc"; tr '\r' '\n' < "$r/ui-times" | grep -E '(Running|\[./3\]|passed|failed|slowest)' | sed -E 's/#token=[[:alnum:]-]+/#token=.../g' | cut -c1-155; grep -E 'slowest|[0-9](ms|s)\)' "$r/ui-times" | grep -v 'passed (' || echo 'No per-test times'
```


### reviewer-22-F10 · major · T15/T16 · CI retries before classifying the red

`tools/ci-gate.sh:119` asks GitHub to rerun; `:125–129` append and classify only afterwards. A stop between the two loses the first attempt's red after a replacement has already been requested. `ops.md:5` says “before any rerun”; `late.md:9` requires the classified ledger entry. `7cbae32` and P:586–590 test final counts, not order. Instrument the existing stub at rerun time (all pushes, GitHub and sleeps stubbed): expected prior red classified. Observed `asked for a runner again (attempt 2 of 4)`, `stub rc=0`, one eventual class, `FAIL: rerun before class:flake`, `order-assert=1`. Record and classify before the call, handle write/rerun failures without double counting, test call order.

```sh
mkdir "$r/stub" || exit 1
sed '/^"gh run rerun 102 --failed")$/a\    if [[ ! -f $GATE_LEDGER ]] || ! grep -q "class:flake" "$GATE_LEDGER"; then echo "FAIL: rerun before class:flake" >> "$CI_STUB_STATE.order"; fi' tests/tools/ci-gate-stub.sh > "$r/stub/spy"
chmod +x "$r/stub/spy"; for n in gh git sleep; do ln -s spy "$r/stub/$n" || exit 1; done
[[ $(PATH="$r/stub:$PATH" command -v git) == "$r/stub/git" && $(PATH="$r/stub:$PATH" command -v gh) == "$r/stub/gh" ]] || exit 1
CI_STUB_GIT=$(command -v git) CI_STUB_STATE="$r/state" CI_STUB_RUNNERLESS=1 CI_STUB_RELEASE=success GATE_LEDGER="$r/jobs" PATH="$r/stub:$PATH" bash tools/ci-gate.sh probe; echo "stub rc=$?"; grep -c 'class:flake' "$r/jobs"; if [[ -f $r/state.order ]]; then cat "$r/state.order"; (exit 1); else echo 'in order'; fi; echo order-assert=$?
```


### reviewer-22-F11 · minor · T15/T16/T17 · CI fanout checks names, not the effective shard or campaign set

G:359–384 checks matrix text and the command, not the binding at `.github/workflows/gate.yml:33`. The first plant sends e2e to lean: the jobs run lean/lean/checks. The second removes the page campaign at `.github/workflows/fuzz.yml:29`, leaving five replay targets but four scheduled targets. `late.md:8,14` + `ci.md:11` + `testing.md:22` require full fanout and campaigns. Prior F73(5) covers provisioning, not these bindings. On both, `fanout rc=0` and `actionlint rc=0`, `FAIL: accepted plant` (wrapper rc 1); even `fuzz rc=0` reports `page: 4 inputs, 0 failed` for the second. Expect fanout rc 1. Validate the SHARD assignment, campaign target set + binding and add probes.

```sh
plant .github/workflows/gate.yml "s/^      SHARD:.*/      SHARD: \x24{{ matrix.shard == 'e2e' \&\& 'lean' || matrix.shard }}/" fanout
plant .github/workflows/gate.yml "s/^      SHARD:.*/      SHARD: \x24{{ matrix.shard == 'e2e' \&\& 'lean' || matrix.shard }}/" actionlint
plant .github/workflows/fuzz.yml 's/, page, digest/, digest/' fanout
plant .github/workflows/fuzz.yml 's/, page, digest/, digest/' fuzz
plant .github/workflows/fuzz.yml 's/, page, digest/, digest/' actionlint
```


### reviewer-22-F12 · minor · T17/T16 · coverage-guided targets omit byte readers and the protocol handler

`late.md:14` names untrusted **or byte-level** readers, including protocol handlers. `tools/fuzz.sh:37–50,71–83` compiles the closure of `FvtraceFuzz.lean:1–4` + C shims. The request JSON reader is covered; `Fvtrace/Server.lean:222,248` (body and handler), `Fvtrace/Replay.lean:44,111` (byte decoding of command stderr) and `FvtraceWasm/Binary.lean:122` (WebAssembly byte parser called by `FvtraceWasm/Build.lean:433`) cannot be reached. Earlier sweep 7 `39f6756` enumerated five targets, not a waiver. The latter two are developer-selected or build inputs, included because of the explicit byte-reader clause. Check actual closure: expect Request once and each required module present. Observed `request 1 replay 0 wasm 0 server 0`, `closure_rc=1`. Add coverage and smoke inputs or expressly key a narrower project scope to the clause.

```sh
( source <(sed -n '37,50p' tools/fuzz.sh)
  closure | awk '/^Fvtrace[.]Request$/{req++} /^Fvtrace[.]Replay$/{rep++} /^FvtraceWasm[.]Binary$/{wasm++} /^Fvtrace[.]Server$/{serv++} END { print "request", req+0, "replay", rep+0, "wasm", wasm+0, "server",serv+0; if(req!=1)exit 2; if(!rep||!wasm||!serv)exit 1 }' ); echo closure_rc=$?
```


### reviewer-22-F13 · minor · T17/T16 · page replay misses the campaign's C entry points

`tools/fuzz/driver.c:51–68` invokes `fvtrace_load` / `fvtrace_answer`; `FvtraceFuzz.lean:125–132` calls only the Lean bindings. The G:248 binary has no native page bridge (`lakefile.lean:107–121`). A bridge-only regression would not be exercised by adding its input to `tests/fuzz/page/`. `late.md:14` requires replay of the campaign seeds + crashes. `testing.md:22` and `39f6756` describe the split, but no rule exempts the native path from replay. Check the binary against the actual entry points: expect 2, positive control one digest update symbol. Observed `digest=1, page bridge=0`, `bridge_rc=1` on the unstripped build despite G reporting four page inputs. Reuse the native page driver for corpus replay. No claim that a current crash exists.

```sh
v=.lake/build/bin/fvtrace-fuzz
nm "$v" | awk '/ [Tt] fvtrace_sha256_update$/ {n++} / [Tt] fvtrace_(answer|load)$/ {m++} END{ print "digest=" n+0 ", page bridge=" m+0; if (n!=1)exit 2; if(m!=2)exit 1 }'; echo bridge_rc=$?
```


### reviewer-22-F14 · minor · T19/T16 · invisible focus passes the visibility check

`tests/e2e/gui.spec.js:104–107,388–390` accepts a 2px+ outline regardless of color. `design.md:3` requires visible focus, not merely a width; `web.md:26` calls for a ring. Prior F69(2) added a check catching no outline (confirmed: `button "Take the tour"` in bare controls, rc 1), but not transparent paint. Inject a transparent outline after navigation and log computed style without changing assertions: expected test failure. Observed `30 t22-paint solid 3px rgba(0, 0, 0, 0) none`, `t22-bare 0`, `1 passed (12.3s)`, `FAIL: accepted plant`, `focus-plant=1`. Check visible paint, including transparent shadows, and add the control. This concerns the test; shipped CSS `web/style.css:47–49` uses ink.

```sh
export CI=1 FORCE_COLOR=0
plant tests/e2e/gui.spec.js '/await page.goto(web.url);/a\    await page.evaluate(() => {const s=new CSSStyleSheet();s.replaceSync(":focus-visible{outline:3px solid transparent !important;box-shadow:none !important}");document.adoptedStyleSheets=[s]});
/    const shown =$/i\    console.log("t22-paint",s.outlineStyle,s.outlineWidth,s.outlineColor,s.boxShadow);
/    expect(bare).toEqual/i\    console.log("t22-bare",bare.length);
/    const { bare, seen } = await focusRings/i\    page.on("console",m=>{if(m.text().startsWith("t22-paint")) console.log(m.text())});' playwright test --workers=1 --output="$r/output" tests/e2e/gui.spec.js -g 'every control the Tab' > "$r/fres" 2>&1; rc=$?
tr '\r' '\n' < "$r/fres" | sed -E 's/.*(t22-(bare|paint) .*)/\1/' | grep -E '(^t22-|FAIL:|[0-9] passed|[0-9] failed|error:)' | sort | uniq -c; echo "focus-plant=$rc"
```


## Register

- `tools/gate.sh:43–51` reports ledger write failures without altering a stage verdict by design (see `units.md:144`). A caller needs stderr as well as status to know if the history is complete.

## Checks + decisions

- Frozen tree `3a01d433b5096c6fc30f80ca933dd1c5d7a72cb0`, paths relative to its root; `T1–19` + `L-lean14` = the ledger’s combined row set (C/K/S/V/L/F as applicable). `G` = `tools/gate.sh`, `P` = `tools/gate-probe.sh`, `rules/` = `.claude/rules/`. Runtime commands in the reviewer’s remote workspace via `bash <work-tree>/.scratch/review/vf.sh reviewer-22 '<command>'`, temporary `FVTRACE_HOME` for binary calls. No product edit. Earlier review = `.agent/archive/review-maintain-code-review.md` unless specified. Reviewed `rg` hits in `.agent/archive/{review-,maintain-}*.md` by topic; checked prior decisions + closing commits where relevant. All text anchors below are literal `rg -Fn` searches in the named file.
- T13 compares against an external source. As in prior review L-T14, this is a direct refresh check, not a CI comparison with the current workstation. The source is not part of a clean checkout; a check of hashes recorded alongside copies would certify internal agreement, not freshness.
- Text sample: all 12 rules, live spec + queue, both contracts, template law; human-facing README, SECURITY, CLI help blocks + selected diagnostics, `web/{index.html,words.js,tour.js,app.js,panels.js}`, skill + references. Comment sample: `Fvtrace/{Args,Cli,Json,Model,Snapshot,Request,Answers/Delta,Proofs/Engine}.lean`, `Tests/{Harness,Notices}.lean`, `FvtraceFuzz.lean`, `web/{lazy.js,style.css}`, both C shims, `tools/{gate,gate-probe,bootstrap,install-lean,ci-gate,refresh-lock,fuzz}.sh`, fuzz driver. Judgment is not an assertion about every string or comment.
- `bash tools/gate-probe.sh install_dir leftovers filler ledger fanout provision ci_gate palette`: 38/38 (including controls). `bash tools/gate-probe.sh fast_tools together`: 5/5. `bash tools/gate-probe.sh meta_lint`: 7/7 with the tag-list fixture below. Clean G `tools_local`, `fanout`, `spec`, `filler`, `fuzz`, actionlint rc 0. Deliberate bad-input codes below are the commands’ own results, not the combined shell’s status.
- Shared Bash harness: prepend this block to each red command in a clean reviewer copy. Each `plant` checks and restores its file, returning 1 with `FAIL: accepted plant` if a regression passes. These are scoped checks, not full mutated builds.

```sh
set -uo pipefail
source tools/gate.sh
r=$(mktemp -d); export FVTRACE_HOME="$r/data"; mkdir "$FVTRACE_HOME"
trap 'rm -rf "$r"' EXIT
plant() (
  f=$1; edit=$2; shift 2
  [[ -f "$f" && $(realpath -e "$f") == "$PWD/$f" ]] || exit 3
  cmp "$f" <(git show HEAD:"$f") || exit 4
  cp -p "$f" "$r/before" || exit 5
  trap 'cp -p "$r/before" "$f"; cmp "$f" <(git show HEAD:"$f") || exit 6' EXIT
  sed -i "$edit" "$f"; ! cmp -s "$r/before" "$f" || exit 7
  "$@"; rc=$?; echo "$f $* rc=$rc"; ((rc != 0)) || { echo 'FAIL: accepted plant'; exit 1; }
)
```

- T14–15: `git show -s --format=%B 2675e7a` records 383.6 s full gate: engine 105 s, e2e 97 s, lean-test 88 s; trust 21 s warm vs 476 s cold on an earlier tree. Trust already keyed; insufficient data for long-run uniqueness or a dominant-step claim. Sweep 9 records fixes for Windows unpack, ShellCheck, vendor collation and phone e2e; `7cbae32` added runnerless handling. No unresolved gate-bug row found in the queue. Classifier history outside tracked state unconfirmed.
- T18: excluding headers and the audit/credit tables, leading tier labels: kernel 124, data 42, docs 22, gate tool 10, kernel-adjacent 1, spike/review “—” 6. Counted mixed rows by first label. Treated supplemental tooling labels as descriptions, not proof exemptions. Inspected evidence especially `.agent/contracts/units.md:245–355` and closing/operational rows. Scripts `tools/{pin-tool,pin-wasm,vendor-hacl,refresh-lock,wasm-repro}.sh` checked for regeneration paths; no all-platform re-pin, historical re-adjudication or real release performed.

## Obstacles

- A first archive regex lost its escaped parenthesis (rg rc 2); three search commands containing JS backspace escapes were rejected before execution. Corrected the escapes and used direct queries; the retained searches succeeded. Long tool output elided portions on display; used the in-memory full reads + smaller slices for deciding evidence. Before the first write, an end-of-line precondition rejected the shell’s trailing-newline trim; verified the seed length and 20 rows and corrected the guard. A shell quote error in an inventory command (rc 2) was corrected; the failed optional string search was unnecessary. A draft REPL script had a quoting parse error before executing; split and corrected it.
- First `vf.sh` batch moved into the background after 120 s. Retrieved its regular log and rc 0 after the initial remote build-copy wait (8 min 56.588 s including controls). Remote clone has no prototype tags: baseline `spec` announced that part skipped. For `P meta_lint` only, a temporary Git shim returned exactly the source checkout’s `git tag -l 'prototype-*'` names (prototype-gui, prototype-gui-iterate, prototype-lint) on `git tag --list`; all other calls used real Git. No refs changed.
- Per BRIEF, no full gate, full probe run, load/campaign work, fresh-host install, real CI, release, production data or mutation run; those are MAIN's baseline. No claim that I ran every Artifacts command or inspected the operator’s ignored historic ledger. No independent check of external release timestamps, fvapi delivery or the physical reference host; used the frozen tree’s recorded triggers + archives. No assertion about a remediated revision.
- The first combined CSS failure excerpt ended after 24 selected lines; repeated phone/motion separately (both failed on the expected assertions; motion expected 0, received 1), then sampled all 30 computed focus styles. Only these floor cases and the no-WebAssembly case were run here; no general screenshot review. Source-only review of sanitizer build and scheduling; no live campaign, memory fault test or server-state audit. Seed review covers default settings, not a caller's explicit override.

reviewer-22-DONE-1
