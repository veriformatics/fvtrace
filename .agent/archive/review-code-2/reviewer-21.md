# reviewer-21 — M13 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | n/a prose | M13 checks claims about code; runtime contradictions appear under F. |
| K | reviewer-21-F1, reviewer-21-F6, reviewer-21-F13, reviewer-21-F15, reviewer-21-F16 | Repeated authority across Decisions, contract, helpers and evidence is justified where it pins independent acceptance. Stale copies and superseded wording identified below. |
| S kernel:1 Kernel contract | reviewer-21-F1 | Stack + lean-toolchain vs contract version; audited declarations below. |
| S kernel:5 Decode | reviewer-21-F12 | Parser + Decode fields, command shape, bounded read, diagnostic properties; UTF-8 guard/test differs. |
| S kernel:14 Model | pass | Model enums, structures, mustVerifyAt and Lookups.mustVerifyAll agree with the declared rule. |
| S kernel:29 Well-formedness | pass | All 15 conjuncts checked against Spec/WellFormed, including the ordered-source rule + its reuse theorem. Check proofs at 391,396,420. |
| S kernel:46 Lints | pass | Lint.rules + warningsWith vs Tests/Check.lintTableTests, CliStore strict and the waived warning on the synthetic example. |
| S kernel:50 Receipts | reviewer-21-F3 | factManifest, exclusionManifest, bindings, fileDigest + pin compared with Tests/Receipt and Fields. |
| S kernel:56 Replay | reviewer-21-F14 | Replay reasons, changes, write guard, notices and log vs Tests/Replay and Notices plus a real echo pin/verify/review. Separate pointer in Register. |
| S kernel:69 Effective status | pass | Engine.eff0/eff1/derivations/valid, valid override predicate and G8a both orientations. Parser coverage separate below. |
| S kernel:76 Claim state | pass | Engine.intrinsic/final, four filters, G2 + CannotExplained, Present.changedByWhatif and Evaluate counts. |
| S kernel:85 Sentences | pass | Present.sentenceWith and qualifiersWith vs G6 SentenceVerbatim + CanVerdictExact; G6 covers text parts and the verdict test, not I/O. |
| S kernel:92 Ranking + blockers | pass | Engine.closable/gates/unlocks/workBefore/work vs WorkExact, with WF required for distinct ids. |
| S kernel:97 Experiments | pass | closure, merged, raised, applyFailure, MovesExact, CountsPartition and experimentBefore. breaks is tested; see Tests/Evaluate. |
| S kernel:102 Plans | pass | Engine:313–382: rank, tie-break, override choices, skip and branch order; Plan proofs search_eq, best_eq_ref, planSound, planOptimal. Historical times not remeasured. |
| S kernel:109 Review | pass | Receipt:188–199 excludes notices + review. Spec.ReviewStateExact proves recognition given a digest, not digest computation. |
| S kernel:113 Evaluation envelope | reviewer-21-F4, reviewer-21-F15 | V-env/detail/action in Evaluate; compare.sh; both examples: every action from recorded view with each item matched batch output. |
| S kernel:130 Performance | reviewer-21-F7, reviewer-21-F8, reviewer-21-F15, reviewer-21-F16 | Scale scripts, Index, Fast/Delta/Forest, cache handlers and named theorem signatures checked. MAIN owns measured grades. |
| S kernel:149 Page engine | reviewer-21-F5, reviewer-21-F6, reviewer-21-F7 | Snapshot load/answer, C bridge, build flags and both engine suite drivers. |
| S kernel:161 GUI responsiveness | pass | U-lookups through U-access vs web/app, lazy, find, circuit + panels and scale-gui driver; Chromium identity, unmounted find + Stop passed. No fresh timing grade. |
| S kernel:172 Outcome guarantees | reviewer-21-F9 | Reviewed G1, G1b, G5, G7–G13 against the quantified statements. G10 counts an input list; G11 compares the supplied digest. |
| S kernel:185 Acceptance | reviewer-21-F4, reviewer-21-F7 | Fixtures, Fields native, Engine acceptance, CliStore, cli smoke, GUI and offline export. The two historical parity coverage claims need the limits above. |
| S kernel:205 Regression witnesses | pass | R1/R2/R3 vs Tests/Engine, Fields, Receipt, Json surrogate tests, CliStore:278–295 for R1-P5. |
| S kernel:222 Trusted base | pass | README:311–356, trust driver, wasm tool and bridge agree on the tested boundary. No assessment of security or upstream implementation proofs. |
| S units:1 IMPLEMENT — whole product | pass | IMPLEMENT archive U1–U13, component declarations and suite wiring. The 21 count is historical, not the current audit. |
| S units:20 IMPLEMENT — GUI | pass | implement-gui and its review, G12/13 + restatement trials, shipped example labels and Fields tests. |
| S units:31 MAINTAIN — deferred rows | pass | maintain-deferred through sweep 5, reachable revisions, branch-and-bound proofs, verifier replay and e2e-load/CI cache records. |
| S units:46 IMPLEMENT — export: live what-ifs | pass | implement-export, wasm spike + review, build closure, link tests and Snapshot native pairs; seeded stacks attributed to the JS generator. |
| S units:59 MAINTAIN — dependency upgrade | pass | maintain-upgrade inventory vs the then-eligible pins and named gate/smoke commands; historical report only. |
| S units:65 MAINTAIN — security review | pass | maintain-security ledger and cited revisions vs named smoke, decoder and CLI test surfaces. No independent security analysis. |
| S units:76 IMPLEMENT — engine speed-up | pass | implement-engine and review, Index/Lookups/Agree/Json statements, Scale test entry points and comparison modes. |
| S units:87 IMPLEMENT — what-ifs by reference | pass | implement-whatifs + review, staged v1 transition, measured rows, U6 explicitly disclaims an assertion about a duplicate launch evaluation. |
| S units:105 MAINTAIN — fvapi readiness | pass | maintain-fvapi-readiness + its review, Notices and Replay tests, schema cases + GUI changes; outside service not re-probed. |
| S units:117 MAINTAIN — naoto serve | pass | maintain-naoto-serve + review, Config shared modes and named CLI/server/e2e cases. No live service checks. |
| S units:123 MAINTAIN — deferred rows, sixth sweep | pass | maintain-deferred-6; v0.1.0 tag → 958a956, failed 41315202647 and replacement 41316953453 recorded in reviewer-1-delta:25 and commit eaf8fc6. |
| S units:133 MAINTAIN — dependency upgrade, second sweep | pass | maintain-upgrade-2 vs historic pin set, scale-gui early exit fixture and probe names. |
| S units:140 MAINTAIN — template refresh | pass | Step ledger, CI stub and fast-gate stage claims vs ops + archived run reports. No new CI run. |
| S units:148 MAINTAIN — code review | pass | All 89 ids + severities matched review-maintain-code-review.md. Recomputed 207 B8 ratio rows from b8-runs.tsv: four rows each exceed 2.5 once, in four different runs. User acceptance ≠ one green run. |
| S units:245 MAINTAIN — Tau Ceti ideas | pass | Faithfulness checks + example, approval boundary, reading → summary, Tests/Assets + skill embed. Historical Lean/Mathlib trials not rerun. |
| S units:251 MAINTAIN — deferred rows, seventh sweep | pass | maintain-deferred-7, worker records, Fuzz targets, link tests, 36349ab and 1fa9643, reuses current 27 claims. Historical timing deferral subsequently closed in that archive:30–31. |
| S units:268 Property-test audit | reviewer-21-F10 | Matched all 27 rows to cited test bodies including generators, corpus + fixtures. |
| S units:302 Mutation credit | pass | 79e0637 campaign and survivor rulings vs table, 72da483 → 36349ab five sources unchanged. Sweep 8 fuel correction separately recorded. |
| S units:318 MAINTAIN — deferred rows, sweep 8 | reviewer-21-F13 | Probe names, reuse and JSON cases vs Sweep 8 record, incl. R6 re-review. |
| S units:335 MAINTAIN — deferred rows, sweep 9 | pass | maintain-deferred-9 vs 4.37.0/1.53.0, new spawn outcome, zip/vendor and scale supplemental cases. Previous timing data not regenerated. |
| S units:348 MAINTAIN — dependency upgrade, third sweep | pass | maintain-upgrade-3 vs final manifests, b07a9b2, 2877bbf, bcd93fc and 7cbae32. Historical release/audit outcomes not re-run. |
| S spec Artifacts | pass | Lake libraries, binaries, test driver, schema and skill byte matches, three retained tags, workflow and script paths. Examples strict + offline export green. |
| S spec Decisions | reviewer-21-F16 | Compared every product entry against frozen implementation, outputs and tests by layer, including inherited verification, GUI and CLI wording. Historical/external limits below. |
| S deferred | pass | Five entries + acceptance clauses. Held pins, age arithmetic, prior sweeps, live-client absence and prior timing closure matched local records. External facts not reverified. |
| S Fvtrace/Spec/Engine.lean | reviewer-21-F13 | Checked text of each definition against its quantifiers + called functions, including G4 membership, symmetric G8 and inherited G12. |
| S Fvtrace/Spec/Fast.lean | reviewer-21-F17 | Record equalities, binding lookup and reversed equal-key order verified. The sorted data are not the inputs of all digests. |
| S Fvtrace/Spec/Version.lean | reviewer-21-F2 | VersionWellFormed is a length bound on the fixed version. Module documentation also promises an audit listing. |
| S Fvtrace/Spec/WellFormed.lean | pass | Every WF component (15) + helper, reuse, acceptance and violation statements read; source-order claims use the full WF domain. |
| V | reviewer-21-F4, reviewer-21-F7, reviewer-21-F10, reviewer-21-F11 | Tests.lean wires native/pure areas. CLI payload spot-check across both examples green; sampled/missing suite evidence and one metadata false green below. |
| L-testing3 | reviewer-21-F10, reviewer-21-F11 | Evidence is present but several mappings fail review; the deterministic section-presence check is absent (isolated plant). |
| F: every entry's factual claims vs the code | reviewer-21-F16 | Real CLI, synthetic + self-trace, action/detail checks and five Chromium cases. The code follows the newest explicit GUI rulings, not both conflicting clauses. |

## Findings

### reviewer-21-F1 · minor · The live contract understates the Lean upgrade

`.agent/contracts/kernel.md:3` · `Proved in Lean 4.35 against` conflicts with Decisions Stack, `lean-toolchain:1` (`leanprover/lean4:v4.37.0`) + the actual upgrade, `.agent/contracts/units.md:344`. This is the current contract, not a past measurement. The old review ran before the 4.36 and 4.37 upgrades. Cite `lean-toolchain` rather than copying its value.

### reviewer-21-F2 · minor · The audit checks axioms but does not list them

`Fvtrace/Spec/Version.lean:8–9` · `proofs, their axioms and any escape hatch in their closure.` The prior S-spec pass matched VersionWellFormed but did not document a check of this output claim. `TrustMain.lean:141–144` drops each standard axiom from the findings; `:262–267` prints claim + proof names and the findings only. No list of axioms used by a clean proof. Say it lists claims and proofs and reports non-standard axioms + disallowed escape hatches.

### reviewer-21-F3 · minor · The display-reason list omits two documented-by-test cases

`.agent/contracts/kernel.md:53` · `` Reasons (display): `changed`, `missing`, `statement-changed`. `` `Fvtrace/Receipt.lean:74–76,123–124` also returns `outside {rel}` and `not a file {rel}`; `Tests/Receipt.lean:79–80,86–87` asserts both on a pinned receipt (directory, link outside). Include both in the contract. On ill-formed inputs `:120` also has `no receipt`; distinguish those from well-formed evaluations.

### reviewer-21-F4 · minor · The parity contract counts commands the comparison tool never pairs

`.agent/contracts/kernel.md:127` · `` text, `check`, `verify` + refusal messages byte-equal `` and `` `--action` + `--details` together; ``. `tools/compare.sh:98–128,144–158,168–185` tests expansions and details separately and does not call `verify`. Recheck: `rg -n -- '--action|--details|verify' tools/compare.sh` → only 111,122,151,156; positive control expected 2 action invocations, `rg -c -- '--action' tools/compare.sh` → 2, rc 0; `rg -c -- 'verify|--action.*--details|--details.*--action' tools/compare.sh` → no output, rc 1. The previous what-ifs review R2-F1 dealt with v1 transforms, not this coverage. Add verify-listing and combined-request oracles or narrow the tool claim and point to the separate tests.

### reviewer-21-F5 · minor · The page allocator description conflates two layers

`.agent/contracts/kernel.md:156` · `single-thread, no GMP, no mimalloc` reads as no mimalloc in the page build. `FvtraceWasm/Build.lean:234,316,416–419` disables Lean’s own allocator path, but requires Emscripten `-sMALLOC=mimalloc`; `FvtraceWasm/Binary.lean:164–170` rejects a module without its marker. Earlier what-ifs R1.5 and F74 explicitly keep this link choice. Qualify `no LEAN_MIMALLOC` and state the link allocator (`.claude/rules/wasm.md` Allocator).

### reviewer-21-F6 · minor · The snapshot constructor and page-state owner are stale

`.agent/contracts/kernel.md:151,153` · `Snapshot.ofLoaded` and `` a Lean `IO.Ref`, for the instance's lifetime ``. Rather than that function and mutable Lean reference, `Fvtrace/Export.lean:131,188` calls `snapshot`; `Fvtrace/Snapshot.lean:72–82,87–114,125–130` loads a pure `Engine` value and returns an updated value paired with each answer; `c/page_engine.c:15,50–51,67–74` retains that value in a static C pointer per instance. Positive control, expected 1: `rg -c 'def snapshot' Fvtrace/Export.lean` → 1, rc 0. `rg -n '(Snapshot\.ofLoaded|def ofLoaded)' Fvtrace* Tests` → no output, rc 1. Cite `Export.snapshot` and describe ownership at the bridge.

### reviewer-21-F7 · minor · E-wasm calls sampled coverage exhaustive

`.agent/contracts/kernel.md:155` · `every one-click action expanded (+ its envelope = the one for its what-if), the details of every item of each kind` on examples, fixtures and the call-depth trace. `tests/engine/cases.mjs:152–167,433–434,461–465` samples only the first three of each on the large 4 MB and 12,000-claim cases. The stand-alone action-to-what-if equality check at `tests/engine/engine.test.mjs:135–148` takes four actions at most and compares two **native** requests. Node and Chromium run `requestsFor` for WebAssembly parity, not a separate exhaustive expansion-equality check. The earlier export CLAIM-1 corrected the browser origin, not these limits. State the sample sizes, domains and which engine each assertion drives. Related attribution in `kernel.md:147`: `Tests/Scale = red witnesses where v1 fails (outcomes, prereqs, the new whatif, the page engine's call depth` puts the call-depth case in the native suite. `Tests.lean:68–69` runs the native `Tests/Scale.lean` checker/evaluation cases; the 12,000-claim WebAssembly case is in `tests/engine/cases.mjs:434`. What-ifs R4-F1 dealt with the native bounds, not that assignment.

### reviewer-21-F8 · minor · P-plan-local misses fast paths and overstates the scope of the shortcut

`.agent/contracts/kernel.md:144` · `` Every other claim keeps `planOf` `` and `` The summary path builds no full plan, coverage cross-product or closure. `` `Fvtrace/Answers/Forest.lean:267–292` returns summaries without search for inconsistent, zero-relevant and over-limit cases too. `Fvtrace/Answers/Fast.lean:61–65` falls back to `(planOf cx closure s core c).summary`; `Fvtrace/Answers/Delta.lean:589–631` then builds coverage, closure and full PlanResult. Two relevant experiments, e.g. C2 on the synthetic trace, take this fallback. Scope the no-build claim to precomputed summaries and name their cases.

### reviewer-21-F9 · minor · A proof summary drops a membership hypothesis

`.agent/contracts/kernel.md:174` · `WF → subject existing (G1b)` after a G1 clause about arbitrary `c`. `Fvtrace/Spec/Engine.lean:25–28` requires both `WellFormed t` and `c ∈ t.claims`. `Fvtrace/Proofs/Engine.lean:504–514` uses membership for nonempty needs and subject agreement. Counterexample to the text alone: add no claims to a WF trace with only one existing subject, evaluate an external `c` with a different subject, no needs, no entailment and no exclusions. `Engine.lean:101–108,123–131` gives `.can` (empty `all`, no conflicts), but no such subject exists. Previous S-spec passed G1b; this is the missing-domain issue of F66 with a distinct witness. State membership for G1b only; keep G1 general.

### reviewer-21-F10 · minor · The property-test audit attributes predicates to tests which never exercise them

`.agent/contracts/units.md:268–300` · L-testing3 + late.md Tests. The earlier S-spec F66 corrected unrelated evidence cells; the audit landed later (72da483). These are text/evidence findings, not failures of the engine. Cross-check each with the named bodies:

- :277 ``Tests/Differential `malformed-collections` family`` under Decode.trace D-shape: `Tests/Differential.lean:595–606` constructs typed traces, checks WF violations and compares answers, past the decoder. The decode call at :663 is in the separate round-trip test. The corpus really does cover examples; fuzz decode starts its round trip on decoded inputs.
- :293 `arbitraryOverrides` on both bodies for parser refusal/normalization + CLI grouping: :356,586–593 feed typed overrides to Answers, not request strings to the parser or CLI. Positive control, expected 5: `rg -c arbitraryOverrides Tests/Differential.lean` → 5, rc 0. `rg -c 'parse|Cli[.]' Tests/Differential.lean` → no output, rc 1. Parser examples: `Tests/Engine.lean:124–135,343–366`. The page differential drives the same parser on both sides, not a first-refusal oracle.
- :287 `each covered field's rewording stales`: `Tests/Receipt.lean:92–104` changes fact/need, claim and exclusion endpoint texts. `Tests/Fields.lean:63–71,131–145` checks restatement + display fields. Neither tests an instantiation source change, among other fields listed by kernel.md:52. Positive control, expected 6: `rg -c restatedBy Tests/Fields.lean` → 6, rc 0. `rg -ci instantiat Tests/{Receipt,Fields}.lean` → no output, rc 1.
- :292 `V-complete: one answer across CLI, server + page`: only the CLI has the batch document. `Fvtrace/Request.lean:15–18,27–36` excludes a complete request. `Tests/Details.lean:47–52` checks envelope and item **count**, not order or equality of every batch payload to details. `Tests/CliStore.lean:400–404,420–422` checks rc, schema and argument conflict. No such generated comparison in the cited `tests/engine` or `Tests/Differential`.
- :294 `same bytes, changed, unreadable, failing`, `each answer byte-compared`: `Tests/Server.lean:161–217` compares successful requests and trace edit against eval, no unreadable/broken-file comparison. Native :264–272 tests a 500 and an invalid trace by status and problem kind, not byte equality. :289 `Tests/Replay 227 lines, Tests/Notices 644 lines` was correct at 72da483, not in the live table at 3a01d43: `wc -l Tests/{Replay,Notices}.lean` → 233, 642.

Correct the classifications and add contract-derived generator checks for the missing domain relations, especially parser and batch payloads. Name remaining example-only coverage explicitly; omit volatile line counts.

### reviewer-21-F11 · minor · The gate accepts deletion of both required evidence sections

`tools/meta-lint.mjs:69–105` + `tools/gate.sh:459–463` · L-testing3 (`.claude/rules/testing.md:23`), late.md Engineering deterministic checks. Judgment decides whether a claim matches its test. A tool can decide whether the named sections even exist. The spec stage checks neither, although it checks tracked Artifacts paths and deferred acceptance. Positive control expected 1: `rg -cF 'sh .agent/spec-lint .agent/spec.md' tools/gate.sh` → 1, rc 0. `rg -n --hidden 'units[.]md|Property-test audit' tools .github .agent/spec-lint Tests Test*.lean Fvtrace* tests` → no matches, rc 1. Prior F69 wired similar metadata checks before this audit. Extend the existing section parser + its probe; do not automate semantic adequacy.

Red at 3a01d43, same two commands as the spec stage, working on copies only. Expected: a nonzero check with both sections removed.

```bash
bash <work-tree>/.scratch/review/vf.sh reviewer-21 'set -euo pipefail
work=$(mktemp -d); trap '\''rm -rf "$work"'\'' EXIT; export FVTRACE_HOME=$work/home
export GIT_DIR=$(git rev-parse --absolute-git-dir) GIT_WORK_TREE="$work"
mkdir -p "$work/.agent/contracts" "$work/.claude"
cp .agent/{spec.md,spec-lint,deferred.md} "$work/.agent/"
cp .agent/contracts/units.md "$work/.agent/contracts/"
cp -r .claude/rules "$work/.claude/"
meta=$PWD/tools/meta-lint.mjs
cd "$work"
check() { sh .agent/spec-lint .agent/spec.md && node "$meta"; }
file=.agent/contracts/units.md
check; echo clean=0
grep -cE '\''^## (Property-test audit|Mutation credit)'\'' "$file"
sed -i '\''268,317d'\'' "$file"
if grep -qE '\''^## (Property-test audit|Mutation credit)'\'' "$file"; then exit 2;fi
if check; then echo '\''FAIL: spec accepted units.md with neither testing.md section (rc=0)'\''; exit 1; fi'
```

Actual (driver rc 1):

```text
meta-lint: no prototype-* tags in this clone; tag check skipped
clean=0
2
meta-lint: no prototype-* tags in this clone; tag check skipped
FAIL: spec accepted units.md with neither testing.md section (rc=0)
```

### reviewer-21-F12 · minor · D-json names a token diagnostic the cited test does not pin

`.agent/contracts/kernel.md:7` · `` `invalid UTF-8 in string`; pinned in Tests/Json `` vs `Fvtrace/Json.lean:285–288`: whole-input validation preempts token parsing with `input is not UTF-8` at offset 0. The checks at :122,164 are internal guards, not what `Tests/Json.lean:83–86` exercises. Positive control expected 1: `rg -c 'input is not UTF-8' Tests/Json.lean` → 1, rc 0; `rg -c 'invalid UTF-8 in string' Tests/Json.lean` → no output, rc 1. Sweep 8 R6 separated token starts from structural errors; keep that rule but list the UTF-8 precheck separately.

### reviewer-21-F13 · minor · Obsolete guarantee and rule identifiers

`Fvtrace/Spec/Engine.lean:5` · `What the engine guarantees (contract G1–G11)` omits the two proved properties at :55,62, G12 and G13, printed as ConditionalNeedsVerified and AssumedNeedsArePremises in this audit. The G12 text at :55–57 still lists direct kinds only, while the proposition uses `mustVerify` (Engine:114; Model:312–321) including instantiation chains since sweep 7; compare `examples/fvtrace/trace.json:383`. `.agent/contracts/units.md:328` · `` `kernel.md` D-wf kind `` points to no such id: the law is `WF-kind` (`kernel.md:44`). Correct the index and references and mention inherited verification.

### reviewer-21-F14 · minor · The replay contract promises a write even for an unchanged pin

`.agent/contracts/kernel.md:62–63` · `then writes the trace once` + `` `pin --replay` writes the trace once ``. `Fvtrace/Cli.lean:473–477` calls `writeOver` only `if pinned != t`. The trace need not be rewritten after a clean repeat, even though a log event is appended. The acceptance in :67 also expects the same failure on the same day to write nothing. Say at most once, when the decoded trace changes.

### reviewer-21-F15 · minor · The performance exposition describes stale implementation paths

`.agent/contracts/kernel.md:141` · `` `Session.load` + `Snapshot.evaluate` read receipt bindings through `` is correct for the helper but does not identify the shipped page entry. `Fvtrace/Snapshot.lean:116–130` identifies evaluate as the test/export helper wrapping a fresh load; `:79–89` builds the binding index in Engine.load and reads it in Engine.answer, via the exports. Likewise `kernel.md:121` · `` `Evaluate.actionsWith` keeps computing these lists, for one action on request `` points at the all-actions oracle (`Fvtrace/Evaluate.lean:147–178`), not the per-request implementation `expandWith` (`:180–211`, `Fvtrace/Snapshot.lean:101–103`). Distinguish the helper and oracle from the shipped calls; P-shell is tested, not part of the record-equality proofs.

### reviewer-21-F16 · minor · Superseded GUI constraints remain in the live contract

`.agent/spec.md:53` · `no verdict symbol in the head (it stays at the diagram end)` contradicts `its verdict with its symbol` in that very same decision. `git log -S'no verdict symbol in the head' -- .agent/spec.md` traces the negative to 9ad9ec7. In 6f35b74 the user chose the later badge with a symbol, aligned in 925adac. The chip sits in the head (`web/circuit.js:111–113,157–162`); `tests/e2e/gui.spec.js:418–434` requires the symbol. Likewise `.agent/contracts/kernel.md:133` · `fvTrace has no percent-done indicator or interrupt` predates the user’s Stop ruling f525058 (`.agent/spec.md:31`, `kernel.md:167`, `web/app.js:404–407`; the Stop test at `tests/e2e/export.spec.js:339` passed). Under CLAUDE.md Session flow, prune the superseded clauses. Keep the ruled code: no *separate* symbol outside the chip in the head, and no general interrupt except Stop in the exported page.

### reviewer-21-F17 · minor · The canonical-sort comment applies JSON to unrelated digests

`Fvtrace/Spec/Fast.lean:28` · `the input of every digest`. `SortMembersAgree` only compares two member sorts. Statement and review digests use canonical JSON (`Fvtrace/Receipt.lean:63,189`), but artifact digests read file bytes (`:89`), replay output digests read stdout chunks (`Fvtrace/Replay.lean:68–75`), the entry key reads a path (`Fvtrace/Store.lean:84`), and `Fvtrace/Server.lean:171` hashes the trace bytes. The prior S-spec pass recorded a sort-order comparison, not this separate parenthetical. Scope it to the statement and review digests.

## Register

- `.agent/contracts/kernel.md:64` security → MAIN

## Obstacles

- Setup: five shell queries with accidental control characters were rejected before execution. A JS typo also failed to parse. Repeated the intended checks with raw/clean strings. An assumed `maintain-deferred-7/reviewer-2.md` path did not exist; located `reviewer-2-survivors.md` and read it.
- First vf.sh call primed the workspace. It exceeded the local 120 s wait, then completed successfully (offload service time 8 min 49 s). The temporary verdict buffer had binary delimiters once; rewritten as text and rechecked. Git object inventory warned about worktree metadata (`garbage found: …/worktrees/tree20/refs`); commit lookups and status worked. No repository cleanup attempted.
- Path base for every `file:line` = `<reviewer-21-tree>`.
- Scope: read the 224-line kernel contract, 355-line unit record, frozen spec (same Artifacts/Decisions as the briefing), 5 deferred entries and all four Spec files. Checked all 31 distinctive text anchors above with `rg -Fn -o` on the frozen files. Used source, archival records and focused executions; no claim that the latter cover the full input domain. A few multi-file terminal previews clipped; re-opened missing target intervals from full Read buffers. Search output beyond target files was filtered by identifier or section, sometimes capped; negative findings above use uncapped searches.
- Build host via `vf.sh reviewer-21` with temporary FVTRACE_HOME: `lean --version` → 4.37.0, `lake env .lake/build/bin/fvtrace-trust` rc 0 → `trust: 27 claims, 0 findings`; both directions matched against all 27 nullary `Prop` definitions. Both examples `check --strict` rc 0. This is the built audit, not an independent rebuild or a fresh independent-kernel replay.
- Real CLI probes rc 0: `-h` for 15 commands, schema + skill output `cmp` against shipped files, skills install to temp, init/path, both examples’ eval + JSON projections, plan C2 and every recorded-view action or no action × each batch item against separate `--details` (synthetic 182 payloads, self 238). Synthetic C2 plan E1+E4 → conditional; O2=assumed rejected rc 2 with message + help pointer. Export HTML and bundle; synthetic copy with `/bin/echo ok` replay, pin, review, verify, log (two passes). No change to the original examples. No proof of other CLI options or arbitrary traces from this sample.
- Chromium on the build host: Playwright `tests/e2e/export.spec.js:74,339`, `gui.spec.js:150`, `responsive.spec.js:81,207` → 5 passed (33.1 s). No visual screenshot review, other engines, full e2e, release, timing, mutation, fuzz campaigns, CI, full gate or full probe suite here; MAIN owns the baseline. Generator caps alone (`node tools/scale.mjs SHAPE cap`) rc 0: wide 46081, deep 134196, experiments 29919, exclusions 25597, outcomes 43949, prereqs 26825, reuses 43385, whatif 4936, hub 18668. F11 is the isolated intentional red; its remote clone skipped the tag check. Confirmed the three tags locally.
- Interpretation: unit tables record historical evidence at the named revisions, not present-day counts or new promises. 118 project commit references resolved; three external references did not resolve here (HACL* f557259, Lean eb6cafb, offload d7b809c). 19 distinct 11-digit run references in units.md have corroborating local archive or commit text. Local records were checked, not the remote jobs, past measurements, screenshots, scratch scripts, signed downloads, live deployments or consultations themselves. B8 review checked the archived ratios, not a repeat of its workload. Ledger passes mean no mismatch found within this evidence.
- The private study, historical redaction completeness and unchanged scientific results, cross-project service roadmap/holds and first-use claims are not independently verifiable from this tree. Used spec, example files, supplied machine notes, archive maintenance/upgrade records and current pins. Did not query the private study, outside projects, services, release registries/advisories, Nielsen/Dell pages, or host clamp telemetry. Lean and betterleaks dates plus seven days round up to the printed minute. Node eligibility times rely on the local record. No security adjudication: sole pointer passed to MAIN.
- Decision boundaries: the newest badge + Stop rulings govern F16. Interpreted U-busy as pending requests, not unrequested background worker preload, and the explicit `output not pinned` exception in kernel.md:63 as the precise replay-notice rule. Treated F11 as a missing structural guard like prior F69, not evidence of a broken Lean build or wrong result. No user decision required to adjudicate these rows.

reviewer-21-DONE-1
