# Review ledger (MAINTAIN — code review, whole product, second)

Definitive code review of the implementation at `3a01d43` (code, tests, gates, config, docs). Check set fixed + committed before the first read of the target. Reviewers = `reviewer` teammates, one per module over every lens (`kernel` modules: two, independent); security stays out of their briefs (a security defect met on any lens = MAIN alone). MAIN runs the baseline, adjudicates every cell, fixes every finding. Deliverables → `.agent/archive/review-code-2/<name>.md` at harvest.

- Contract a finding binds to: `.agent/contracts/kernel.md`, `.agent/spec.md` `Intent` + `Decisions`, `.claude/rules/*`, `CLAUDE.md` + `.agent/law/{late,design}.md`, the claims the implementation makes (README, `--help`, SECURITY, skill, comments, `Artifacts`, `units.md` evidence). Anything outside = register entry → `.agent/deferred.md` row + acceptance check, or retired with its reason.
- Finding = severity (`blocker` · `major` · `minor`) + `file:line` at `3a01d43` + proof: behavior → red test (command + failing output); text → anchor bytes `rg -Fn` matches. MAIN reruns the proof before ruling (rematch against `git show 3a01d43:<file>`): match → rule; miss → retire.
- Verdict = `pass` (adjudicated, no finding) · finding ids · `n/a <reason>`; `unknown` = not yet adjudicated (validator: `rg -c 'unknown' .agent/review.md` counts this line + the lens intro alone at close).
- Finding status: `open` · `fixed <sha>` (acceptance green) · `deferred` (`.agent/deferred.md` row, blocked on the user) · `ruled <reason>` (retired or equivalent) · `routed` (`route.md`).
- Accepted rulings of earlier ledgers (`.agent/archive/review-*.md`) hold until new evidence reverses them.
- Fix law: root cause, then a sweep for the defect class (scripted search, else a teammate) + every instance fixed; one scoped commit per class, gate green at each; law ↔ code mismatch → fix the stale side; a fix reversing `Intent` or `Decisions` → the closing question; a grading-check change = its own unit.

## Lenses

| id | lens | asks |
|---|---|---|
| C | Correctness (`late.md` Review) | each function read with its callers + callees; each invariant holds on the whole input domain; the language's classic pitfalls ruled out (off-by-one, overflow, encoding, ordering, error paths, cleanup); the code the binary runs = the constant the theorem names; config defaults intended; setup + teardown symmetric; behavior = the contract clause it implements |
| K | Cleanup + Altitude (`late.md` Review) | helpers reused; derivable state computed, never duplicated; near-duplicate blocks merged; dead code (unused definitions, lemmas, exports, CSS, config keys, helpers) out; independent steps parallel; startup + hot paths lean; closures capture only what they use; a special case on shared infrastructure = a mechanism fix due |
| S | Claim soundness | every comment, docstring, message + contract sentence about the module says what its code, proofs + tests establish, no more; proved vs tested stated right; numbers match |
| V | Verification integrity (`late.md` Engineering) | tests assert contract-derived values; nothing skipped, xfailed, deleted, demoted or loosened without its `deferred.md` row or ruling; each purpose-built check can fail + fires on its planted input; every test wired into a runner the gate runs; contract predicates over the input domain hold a property test; tested code carries mutation credit |
| L | Rule conformance (rows below: lens × bullet, one owner each) | the bullet holds in the files it binds; a tool-decidable clause → its gate check named + run on a planted bad input (none or silent = finding, fixed by wiring the check); stale or redundant rule text = finding |
| F | Spec fit | behavior vs each `Intent` sentence + the module's `Decisions` entries, driven on the real program |

## Modules × lenses

| module | tier | files | rules (L) | `Decisions` (F) |
|---|---|---|---|---|
| M1 codec | kernel | `Fvtrace/{Json,Decode,Encode,Digest}.lean`, `Fvtrace/Proofs/Json.lean`, `c/fvtrace_digest.c`, `schema/`, `FvtraceFuzz.lean`, `FuzzMain.lean`, `tools/fuzz.sh`, `tools/fuzz/`, `tests/fuzz/`, `Tests/{Json,Decode,Fields,Schema,Digest,Gen}.lean`, `tests/schema/` | `testing.md` | Trace format; Trace model |
| M2 engine | kernel | `Fvtrace.lean`, `Fvtrace/{Spec,Proofs}.lean`, `Fvtrace/{Model,Check,Lint,Engine,Present}.lean`, `Fvtrace/Spec/{Engine,WellFormed}.lean`, `Fvtrace/Proofs/{Check,Engine,Plan,Closure}.lean`, `Tests/{Check,Engine,Details}.lean` | `lean.md` (sources) | FV stance; Only background conditions; Claim state; Conditional; Entailment; Subjects; Exclusions; Results + lints; Where FV pays; Experiments; Outcome honesty; Plans |
| M3 fast | kernel | `Fvtrace/{Answers,Lookups,Index,PTree}.lean`, `Fvtrace/Answers/`, `Fvtrace/Spec/Fast.lean`, `Fvtrace/Proofs/{Answers,Walk,Forest,Agree,PTree,Index,Lookups,Positions,Singleton}.lean`, `Tests/{Differential,Scale}.lean` | `fast.md` (paths, traps) | Engine speed; Capability first; Prerequisite chains; Memory |
| M4 service | kernel (shell) | `Fvtrace/{Receipt,Replay,Evaluate,Request,Session,Snapshot,Render,Server}.lean`, `Fvtrace/Receipt/Basic.lean`, `Tests/{Receipt,Replay,Notices,Evaluate,Snapshot,Server}.lean`, `tests/e2e/{access,proxy}.spec.js`, `tests/e2e/fvtrace-server.js` | `server.md` | Evidence binding + replay; Review; GUI access; Envelope lists; Batch path |
| M5 cli | kernel (shell) | `Fvtrace/{Cli,Args,Store,Assets,Version}.lean`, `Main.lean`, `FvtraceSkill.lean`, `FvtraceWeb.lean`, `Fvtrace/{Spec,Proofs}/Version.lean`, `Tests/{Cli,CliStore,Args,Assets}.lean`, `tests/cli/smoke.sh` | `lean.md` (tests, embeds) | Product; Headline + exact statement; Agent instructions; What-if refusals; CLI help |
| M6 export | kernel (build + shell) | `Fvtrace/Export.lean`, `FvtraceEngine.lean`, `FvtraceWasm.lean`, `FvtraceWasm/`, `WasmMain.lean`, `c/page_engine.c`, `web/{engine,worker}.js`, `tools/{wasm.lock,pin-wasm.sh,wasm-repro.sh}`, `tools/wasm/`, `lakefile.lean`, `Tests/{Export,Wasm}.lean`, `tests/engine/`, `tests/e2e/{export,engine}.spec.js` | `wasm.md` | Sharing; Exported page engine in a Worker; Stop; Exported page without WebAssembly |
| M7 gate | kernel (gate) | `tools/{gate,fast-gate,ci-gate,gate-probe,gate-ledger,trust,statement,lean-style,lean-env,bootstrap,install-lean,fetch-tools,pin-tool,sha256,vendor-hacl,e2e-load}.sh`, `tools/{mutate,meta-lint}.mjs`, `tools/probes/mutate.test.mjs`, `tests/tools/{ci-gate-stub,install-bound,load-floor}.sh`, `tests/tools/{ci-run.json,load-cleanup.py}`, `tests/skill/`, `TrustMain.lean`, `TestMain.lean`, `TestPure.lean`, `Tests.lean`, `Tests/Harness.lean`, `.agent/spec-lint`, tool configs (`.oxlintrc.json`, `*tsconfig.json`, `stylelint.config.mjs`, `.htmlvalidate.json`, `.prettierrc.json`, `.gitattributes`, `.gitignore`, `lake-manifest.json`) | `ops.md`; `lean.md` (trust, style, mutation); `testing.md` | Stack |
| M8 release | kernel (gate + CI) | `tools/release.sh`, `tools/release/`, `tools/{renovate,refresh-lock}.sh`, `tools/tools.lock`, `tools/probes/release-guard.test.mjs`, `.github/`, `renovate.json`, `package.json`, `pnpm-lock.yaml`, `.node-version`, `lean-toolchain`, `tests/renovate/` | `ci.md`; `deps.md`; `release.md`; `renovate.md` | — |
| M9 scale | gate tool | `tools/{scale,compare}.sh`, `tools/{scale,scale-gui,scale-page,scale-host,serve-link}.mjs`, `tools/probes/{scale-gui,scale-order,scale-shapes,scale-spawn,compare}.test.mjs`, `tests/tools/scale-{runs,session}.sh` | `fast.md` (evidence, graders) | Response time; GUI responsiveness (timings); Memory |
| M10 gui-a | data | `web/{app,envelope,lookups,find,words,dom}.js`, `tests/e2e/{gui,responsive,smoke}.spec.js`, `tests/e2e/selectors.js`, `playwright.config.mjs` | `web.md` | GUI responsiveness; GUI = claim diagrams (evidence bar, review line, record problems, lists, find, what-if refusals) |
| M11 gui-b | data | `web/{panels,circuit,lazy,tour}.js`, `web/{index.html,style.css}`, `tests/palette/` | `web.md`; `design.md` floor | GUI = claim diagrams (labels, chips, key table, claim layout, details, tour, exclusions note, plain reasons) |
| M12 docs | docs | `README.md`, `SECURITY.md`, every `--help`, `skill/fvtrace/`, `examples/`, `tests/fixtures/` | `examples.md` | Examples; Agent instructions; `Intent` |
| M13 contracts | docs | `.agent/contracts/{kernel,units}.md`, `.agent/spec.md` `Artifacts` + `Decisions`, `.agent/deferred.md`, `Fvtrace/Spec/*` docstrings | the statements vs the Lean propositions, `fvtrace-trust` coverage, tests + tools they name | every entry's factual claims vs the code |

| module | C | K | S | V | F |
|---|---|---|---|---|---|
| M1 codec (reviewer-1 = reviewer-23 (agy) in its seat, reviewer-2) | H1 H16 H17 H19 H67 H150 H152 | H20 H22 H149 H153 | H1 H14 H15 H16 H17 H18 H21 H152 | H13 H14 H18 H19 H22 H67 H151 H154 | pass |
| M2 engine (reviewer-3, reviewer-4) | H2 H24 H25 H26 H27 H51 | H23 H149 | H24 H25 H26 H27 H28 H29 H51 | H24 H26 H28 H29 | H2 H24 H25 H26 H27 |
| M3 fast (reviewer-5, reviewer-6) | H2 | H23 H31 H69 H149 | H29 H31 H32 H69 H70 | H29 H32 | H2 H31 H69 |
| M4 service (reviewer-7, reviewer-8) | H74 H75 H76 H77 H78 H84 H85 H86 H88 | H73 H149 | H29 H43 H73 H76 H79 H80 H81 H87 | H29 H80 H82 H83 | H29 H74 H75 H76 H78 H79 H84 H85 H86 H88 |
| M5 cli (reviewer-9, reviewer-10) | H27 H31 H69 H74 H84 H91 H92 H93 H95 H97 H147 H156 H157 | H31 H69 H73 H98 | H26 H29 H31 H43 H69 H79 H89 H90 H94 H99 H148 H155 H158 H159 | H13 H29 H90 H94 | H26 H27 H89 H91 H92 H93 H95 H97 H99 |
| M6 export (reviewer-11, reviewer-12) | H3 H4 H5 H8 H91 H93 H102 H104 | H6 H100 H149 | H6 H7 H21 | H3 H5 H6 H9 H10 H11 H101 H103 | H4 H91 H93 H104 |
| M7 gate (reviewer-13, reviewer-14) | H9 H13 H33 H34 H35 H36 H37 H38 H39 H40 H41 H42 H44 H45 H48 H49 H52 H53 H56 H57 H58 | H46 H54 | H9 H13 H34 H35 H37 H38 H39 H40 H41 H42 H43 H44 H45 H48 H49 H52 | H1 H9 H13 H22 H33 H35 H36 H37 H38 H39 H40 H41 H42 H44 H45 H47 H49 H52 H55 H57 | H39 H44 H52 |
| M8 release (reviewer-15, reviewer-16) | H53 H105 H107 H108 H109 H111 H113 | H106 | H43 H105 H107 H110 H112 H161 | H40 H53 H108 H109 H110 | n/a no entry |
| M9 scale (reviewer-17) | H115 H116 H117 H119 H120 | H43 H114 | H114 H115 H116 H118 H120 H158 H160 | H50 H115 H116 H120 | H115 H120 |
| M10 gui-a (reviewer-18) | H4 H27 H85 H86 H104 H120 H121 H122 H123 H124 H125 H126 H127 H139 | H43 H128 | H4 H26 H122 H124 H127 H129 H139 | H68 H120 H129 | H4 H26 H27 H85 H86 H95 H104 H120 H121 H122 H123 H124 H125 H126 H127 H128 |
| M11 gui-b (reviewer-19) | H85 H95 H126 H136 H137 H138 H139 H141 H142 | H54 | H137 H139 H141 H143 | H142 H144 | H85 H95 H126 H136 H137 H138 H139 H140 H141 H143 H145 |
| M12 docs (reviewer-20) | n/a prose | pass | H89 H99 H107 H114 H130 H131 H132 H134 H135 H146 | n/a gate `examples` = M7 | H89 H130 H131 H132 H134 H135 |
| M13 contracts (reviewer-21) | n/a prose | H7 H43 H70 H71 | H70 H71 | H7 H29 H70 H72 | H70 H71 |

## L — `.claude/rules/` conformance (lens × clause; owner = the module's reviewers, T = reviewer-22; access + header bullets: order, codes + wording as specified, the security reading stays out)

| id | bullet | owner | verdict |
|---|---|---|---|
| L-ci1 | Triggers = `main` + `ci/**` pushes, PRs, weekly; `fuzz.yml` = daily + manual + … | M8 | H40 H53 H112 |
| L-deps1 | Release age (user ruling): a release enters at least 7 days after its publication — … | M8 | H110 |
| L-deps2 | Lockfile refresh under the same floor = `bash tools/refresh-lock.sh [PKG@VERSION...]` … | M8 | pass |
| L-deps3 | Bump recipes: scanners + elan `bash tools/pin-tool.sh <name> <version>` (every platform … | M8 | pass |
| L-deps4 | Lock consistency: every line of one name in `tools/tools.lock` + `tools/wasm.lock` … | M8 | H109 |
| L-deps5 | A GitHub-hosted runner label newer than actionlint's table → `.github/actionlint.yaml` … | M8 | pass |
| L-examples1 | `examples/fvtrace/trace.json` = fvTrace's own claims, each fact pinned to the Spec + … | M12 | H133 |
| L-examples2 | Editing a file the self-trace names stales its receipt (the stage fails, by design: the … | M12 | H133 |
| L-examples3 | The README's self-trace section states its verdicts; `Tests/Engine.lean` … | M12 | pass |
| L-examples4 | Each proof fact (P*) replays its statement fingerprint (`bash tools/statement.sh <Spec` … | M12 | H44 |
| L-examples5 | Probe `examples-stale-receipt` (a line planted in `Fvtrace/Proofs/Plan.lean`) … | M12 | pass |
| L-fast1 | The binary answers through indexes + memos (`Answers.fast`, `Lookups.fast`, … | M3 | H32 |
| L-fast2 | Cost traps (each measured): a `def` that returns a closure after `let`s compiles to … | M3 | H31 H69 |
| L-fast3 | Proof statements that a rewrite must match name pair members by projection (`fun x => …` … | M3 | H32 |
| L-fast4 | Evidence for a change here, in its commit body: `bash tools/compare.sh <binary before>` … | M9 | H115 H116 H118 H120 |
| L-fast5 | Graders fail closed, since a grader that reads a failure as a pass hides a regression … | M9 | H115 H116 H120 |
| L-lean1 | Layout: `Fvtrace/Spec*` = the human-read layer: claims as `Prop`-valued `def`s (type … | M7 | H39 |
| L-lean2 | Style = `tools/lean-style.sh` (gate `lean-style`): tabs, trailing whitespace, lines … | M7 | H39 |
| L-lean3 | Trust regressions: `bash tools/gate-probe.sh trust` includes `trust-ctor` … | M7 | pass |
| L-lean4 | `native_decide` adds a non-standard axiom → banned in proofs; `decide` / `simp` / `rfl` … | M2 | H30 |
| L-lean5 | Kernel code is total: structural or `termination_by` recursion. `partial` stays out of … | M2 | pass |
| L-lean6 | `import Lean` (any `Lean.*`, incl. `Lean.Data.Json`) links all of `Lean` (118 MB); … | M7 | H39 |
| L-lean7 | Tests: `Tests/<Area>.lean` exposes `tests : TestM Unit`, wired into `Tests.pure` or … | M5 | H13 H94 |
| L-lean8 | Lake target names with `-` are written `«fvtrace-tests»` wherever Lake parses a name … | M6 | H12 |
| L-lean9 | The C objects (`extern_lib fvtracec`) trace every header under `c/` beside their … | M1 | pass |
| L-lean10 | `include_str` reads are invisible to Lake: every embedded file sits under an … | M5 | H96 |
| L-lean11 | Lean 4.37 `String` API: `trimAscii` (returns a `Slice`), `String.ofList` (not … | M4 | H87 |
| L-lean12 | Presence guards (does the trace, entry or destination exist) → `Store.pathPresent`: … | M5 | H79 |
| L-lean13 | Mutation credit (Lean ships no mutation tool) = `node tools/mutate.mjs <file.lean>` … | M7 | H38 |
| L-lean14 | Symbols (`CLAUDE.md` Authoring, MAIN ruling): a comment in shipped sources (`Fvtrace/`, … | T | H63 |
| L-ops1 | Env: Lean per `lean-toolchain` (elan, or a system Lean of that exact version on `PATH`; … | M7 | H53 H57 H58 H62 |
| L-ops2 | Gate = `bash tools/gate.sh`: the ONE invocation; CI (`.github/workflows/gate.yml`) runs … | M7 | H13 H33 H36 H37 H39 H40 H41 H44 H45 H49 H52 H56 |
| L-ops3 | Step ledger (`.agent/law/late.md` Gate) = `.gate/ledger.tsv` (gitignored; `GATE_LEDGER` … | M7 | H34 H35 |
| L-ops4 | CI gate (`.agent/law/late.md` `CI gate`) = where the full gate runs while `main` CI is … | M7 | H35 H40 |
| L-ops5 | Fresh host (gitignored paths start empty: a new clone, a remote runner): bootstrap in … | M7 | pass |
| L-ops6 | Fast gate (iteration, never the claim) = `bash tools/fast-gate.sh [--e2e]`: `tools` … | M7 | H9 H13 |
| L-ops7 | Probes = `bash tools/gate-probe.sh [probe…]` (default all; its `expect <name> <cause>` … | M7 | H9 H42 |
| L-ops8 | Engine + GUI timing + parity (outside the gate: timing needs an idle host, parity an … | M9 | H115 H116 H120 |
| L-ops9 | CI workflows (triggers, jobs, pins, permissions, update automation, Lean install, … | M8 | pass |
| L-ops10 | Commit body records the red witness for each new test: the mutated or unfixed revision … | M7 | H47 H55 |
| L-release1 | `build.yml` (reusable) = every platform a release serves (linux x86_64 + arm64, macOS … | M8 | H40 H108 H113 |
| L-release2 | `release.yml`: tag `v<version>` → `build` → `publish` (the one job with write … | M8 | H40 |
| L-release3 | `tools/release.sh check DIR TARGET VERSION` = what a user's download must pass: digest, … | M8 | H108 H113 |
| L-release4 | Notices: the binary statically links the Lean runtime + what the Lean toolchain links … | M8 | H107 |
| L-release5 | Reusable calls use GitHub's self-repository form `uses: $/.github/workflows/build.yml` … | M8 | H40 |
| L-release6 | Probe `release` (`bash tools/gate-probe.sh release`): a negative control (`package` on … | M8 | pass |
| L-renovate1 | Gate `js-test` (`tests/renovate/`) holds what a static read decides: each custom … | M8 | H110 |
| L-renovate2 | Option validity = `bash tools/renovate.sh check`, recorded rc 0 in the commit body of … | M8 | pass |
| L-renovate3 | What Renovate would propose (a packageRules change's effect) = `bash tools/renovate.sh` … | M8 | H111 |
| L-server1 | Routes = the embedded GUI files (`FvtraceWeb.files`, byte-equal to `web/`, every … | M4 | H43 H77 H80 H86 |
| L-server2 | I/O: the digest cache is saved best effort (`Session.closeCache`: an entry that cannot … | M4 | pass |
| L-server3 | Access, decided by the pure `Server.decide` before any I/O, in this order: the method … | M4 | pass |
| L-server4 | Bind (`Cli.serveCmd`): loopback = one port on both `127.0.0.1` and `[::1]`, since … | M4 | H78 |
| L-server5 | Link = `http://fvtrace.localhost:<port>/#token=<token>` (`--host`: the address): the … | M4 | H78 |
| L-server6 | GUI (`web/app.js`, served mode): takes `token` from the address once, removes it before … | M4 | pass |
| L-server7 | Every response the handler makes carries `fixedHeaders` (the framing 413 above is the … | M4 | H43 H82 |
| L-server8 | The port (so the hosts) is known only after binding (`--port 0`), so `Server.Config` … | M4 | pass |
| L-server9 | e2e (`tests/e2e/fvtrace-server.js`) runs the built binary: temp `FVTRACE_HOME` + … | M4 | H83 |
| L-testing1 | A predicate that a `Fvtrace/Proofs*` theorem proves needs no property test: the theorem … | M1 | H18 H101 |
| L-testing2 | Fuzz targets = `FvtraceFuzz.lean` (dev-only lib; never in `fvtrace`): `json` … | M1 | H14 H19 H22 H151 |
| L-testing3 | Property-test audit (each `kernel.md` predicate on tested code → its form) + mutation … | M13 | H29 H72 |
| L-wasm1 | Pipeline: `lake build` → target `engine` (`lakefile.lean`) runs `fvtrace-wasm` … | M6 | H8 H93 |
| L-wasm2 | Closure = `Init` + engine modules: `Fvtrace.Snapshot` + everything it imports stay off … | M6 | pass |
| L-wasm3 | Pins = `tools/wasm.lock`, each fetched under a stall bound (curl `--connect-timeout 30` … | M6 | H103 |
| L-wasm4 | Runtime patches = `tools/wasm/lean-runtime.patch` alone (`git diff` against the pinned … | M6 | H3 |
| L-wasm5 | Allocator = Emscripten's mimalloc (`-sMALLOC=mimalloc`, link flag): the runtime's own … | M6 | pass |
| L-wasm6 | Link contract (`FvtraceWasm/Binary.lean`): imports ⊆ the loader's WASI functions, … | M6 | H11 |
| L-wasm7 | Determinism: link order = runtime (CMake order) + sorted Init C + sorted app C + … | M6 | H7 H8 H9 |
| L-wasm8 | CI cache (`ci.md`): the entries of `.lake/build/wasm` minus `download/` (listed through … | M6 | H10 |
| L-wasm9 | Probes `wasm-manifest` (a planted libuv digest), `wasm-import` (a declared `env.probe` … | M6 | pass |
| L-web1 | Display only: every verdict, ranking, plan + sentence on screen comes from the engine's … | M10 | pass |
| L-web2 | The address hash holds the view. A linked `whatif` spec goes to the engine unparsed … | M10 | H4 H85 H86 H121 H122 |
| L-web3 | A record problem (the server cannot read the claims and facts: `no-trace` / … | M10 | H86 H122 |
| L-web4 | Responsiveness (kernel.md U-*): the GUI reads one `web/lookups.js` index per adopted … | M10 | H85 H123 H124 H125 H126 H127 H128 |
| L-web5 | DOM built with `createElement` / `textContent` / `append`; HTML-string sinks … | M11 | pass |
| L-web6 | No build step: ES modules typed by JSDoc, checked by `tsc -p web` (strict, … | M10 | pass |
| L-web7 | Browser checks run in Playwright's bundled Chromium (it honors reduced-motion … | M10 | pass |
| L-web8 | e2e limits are sized for a host loaded to about 2.6× its CPUs (measured there: … | M10 | pass |
| L-web9 | Palette = the custom properties atop `web/style.css` (paper, panel, ink, conductor, … | M11 | H142 |
| L-web10 | Selectors are classes (stylelint: no IDs, specificity ≤ 0,2,1): IDs exist for JS … | M11 | H137 |
| L-web11 | Readable text stays selectable: no sentence, title or fact text inside a `<button>` (a … | M11 | H140 |
| L-web12 | `web/app.js` starts last (`readHash`, `wire`, `load` at the module's end): an exported … | M10 | pass |
| L-web13 | `web/words.js` `verdicts` = the engine's `State.verdict`, one word per state … | M10 | pass |
| L-web14 | Fonts vary by browser (the stack ends in `system-ui`, which resolves per system, e.g. … | M11 | H143 |
| L-web15 | UI floor checks (`.agent/law/design.md` quality floor; e2e `gui.spec.js`): every … | M11 | pass |
| L-web16 | Tour (`web/tour.js`): a card never covers its step's spotlight — e2e walks every step … | M11 | H136 |

## B — baseline (MAIN): a red step or failed run = a finding

| id | asks | verdict |
|---|---|---|
| B1 | full gate at `3a01d43`: `main` CI `gate` (every shard + portability) + `codeql` green, no open code-scanning alert, no unclassified red; full gate on vflab | pass (CI gate 51288874233 + codeql 51288874064; vflab full gate rc 0, 241.5 s) |
| B2 | `bash tools/gate-probe.sh`: every probe fires its named cause | H50 (183 of 184 fired; `scale-pass` red under host load) |
| B3 | `lake build fvtrace && .lake/build/bin/fvtrace --help`, `lake test`, the three smoke probes | pass |
| B4 | every `fvtrace` command by its documented invocation on both examples + a fresh project; exit codes + output vs README | H26 H148 |
| B5 | `fvtrace serve` (+ `--token-file`, `--no-browser`): GUI, a what-if, details, tour, Diagrams \| Text; screenshots inspected, desktop + phone | H68 |
| B6 | exported page (`file://`): recorded view, a stacked what-if, details; a bundle served by a colleague's `serve` | pass |
| B7 | dev tools driven: `fast-gate.sh`, `ci-gate.sh`, `compare.sh`, `release.sh package\|check`, `mutate.mjs --list`, `vendor-hacl.sh --verify`, `pin-wasm.sh` + `pin-tool.sh` re-pin = no diff, `renovate.sh`, `wasm-repro.sh`, `gate-ledger.sh summary`, `.agent/spec-lint` | pass |
| B8 | `bash tools/scale.sh --assert` on the reference host (P-bound + U-time) | pass: 225cf08 on the reference host, 3 runs per row, rc 0, "every graded run within its bounds"; 768 rows, 379 growth ratios, the highest 2.39 per doubling (bound 2.5); shipped code changed since (225cf08..325683e) = messages, the replay log's append, the focus hand-over, the engine's build tool; no engine, lookup or list path, so no second run |
| B9 | release workflow without a publish (`ci/release-*` dry run) + the re-check of `v0.1.0` | pass (dry run: gate 51302907540 + release 51302907293, all four platforms at 51327766800; v0.1.0 re-check 51307419536; again at 325683e: gate 51447848456 + release 51447848511, green) |
| B10 | fuzz campaign (`fuzz.yml`'s latest runs + one at the closing commit's engine) | pass: run 51447848070 at 325683e, 601 s per target, no crash: decode 1,974,493 runs · json 3,243,568 · digest 15,304,845 · page 1,913,199 · request 29,309,851; before it 51351967921 green at 45e6cee |
| B11 | mutation credit: each tested file's last recorded campaign vs its changes since; a campaign over every uncredited change, each survivor ruled by a non-author | H193; 273 mutants (264 + 9), each survivor ruled by reviewer-24 or equal to a ruled site: `units.md` § Mutation credit (closing campaign) |
| B12 | dead Lean code: constants of the project no binary's `main`, no Spec claim's proof + no test reaches (computed from the built environment) | H149 |

## T — `CLAUDE.md` + `.agent/law/` conformance (lens × clause that binds a tracked file; reviewer-22): tool-decidable → its gate check named + fired on a planted bad input; judgment → adjudicated over the files it binds

| id | clause | verdict |
|---|---|---|
| T1 | Execution: tools + env installed project-local; what the host must hold = `ops.md` Env | H62 |
| T2 | Execution: `.gitignore` current; a full gate + every `Artifacts` command leaves no untracked, unignored file | pass |
| T3 | Execution: gate command + fast gate recorded in `.claude/rules/` | H63 |
| T4 | Authoring: agent-read text (comments, rules, contracts, `spec.md`, `deferred.md`, scripts' messages) dense + symbol-forward, one-token symbols (`→ = +`, never `⇒ ≥ ≈`); unhelpful, implicit, obsolete, redundant content out | H21 H59 H63 |
| T5 | Authoring: rules, facts + warnings plain, without provenance (dates, discovery events, origin stories) | H59 |
| T6 | Authoring: future-facing text states the desired action positively | pass |
| T7 | Authoring: one scope per durable rule (nothing stated twice across `CLAUDE.md`, law, rules, `spec.md`, contracts); machine-bound facts in `CLAUDE.local.md` alone | H60 |
| T8 | Authoring: `.claude/rules/`: repo-wide law bare + small, area-bound law under `paths:`; each rule = live law + why; a multi-step recipe = a committed script the rule names; frontmatter quoted + parses; every glob matches a tracked file | H41 H64 |
| T9 | Authoring: human-facing surfaces (README, SECURITY, `--help`, CLI messages, GUI copy, skill text a user reads) in ASD-STE100 register: short sentences, one idea, active voice, definite modality, full forms, fixed terminology; no filler | H61 |
| T10 | Engineering: comments = the why; code states the what | H21 |
| T11 | Session flow: `.agent/spec.md` shape (five sections, live lines alone, `Tasks` pointer last, `Phase` state); `spec-lint` fires | H41 H59 |
| T12 | Session flow: `.agent/deferred.md` = one entry + acceptance check each, none stale; finished work in `.agent/archive/` | H41 |
| T13 | Session flow: template copies (`CLAUDE.md`, `.agent/law/`, `.claude/agents/`, `.agent/spec-lint`) byte-equal to the template; a departed clause = a keyed `.claude/rules/` ruling | pass |
| T14 | `late.md` Gate: each step's wall-clock + verdict printed (a suite: its slowest tests) + appended to the ledger; full gate cost: a dominating step, campaign-tier work inside the per-commit gate | H65 |
| T15 | `late.md` Gate `CI gate` + usefulness: CI runs the full gate as a fan-out; each red classified; queued gate bugs fixed; long searches in scheduled CI | H22 H35 H40 |
| T16 | `late.md` Engineering: a deterministic check owns every rule a tool can decide; each purpose-built check ships its failing input + its firing recorded in a `paths:` rule | H22 H35 H40 H41 H62 H63 H64 H65 H66 H67 H68 |
| T17 | `late.md` Engineering: untrusted-input readers + memory-unsafe code each hold a coverage-guided fuzz target; the gate replays seeds + crashes; generator seeds fixed | H22 H40 H66 H67 |
| T18 | `late.md` Engineering: tier declared per unit (`units.md`), evidence fits the tier; a gate behind a durable claim reruns from committed state; generated artifacts = one idempotent committed script each | H63 |
| T19 | `design.md` UI quality floor (responsive to mobile, visible keyboard focus, reduced motion, contrast, palette check, flat CSS specificity), each with a firing check | H68 |

## Security pointers (MAIN alone; a defect met on another lens)

| pointer | from | ruling |
|---|---|---|
| `tools/gate.sh:311` audit | r13 r14 | pass: an advisory report without `advisories` = red (probe `audit`); no Lake package; Emscripten, HACL* + the Lean toolchain have no advisory feed here → their pins move by Renovate + `deps.md` |
| `tools/gate.sh:334` secrets, workflows | r13 r14 | pass: history (merges too) + working files, a list git cannot read = red (`pipefail`), no network validation of a hit |
| `TrustMain.lean:170` capability audit | r13 r14 | H155 |
| `Fvtrace/Cli.lean:184` temporary file | r9 r10 | H91 H156 H157 |
| `Fvtrace/Cli.lean:219` re-read, then write | r8 | accepted: a trace edited within the milliseconds between the comparison + the rename is replaced; no lock binds the user's editor (kernel.md § Replay, Notice: "changed since the command read it") |
| `.agent/contracts/kernel.md:64` replay log | r2 r8 r21 | H158 (its reach) + H159 (its text) |
| `.agent/deferred.md:6` held releases | r16 | H161 |
| `examples/fvtrace/trace.json:1016` C7 | r20 | H160 |
| `README.md:267` other users | r20 | H158 |
| `SECURITY.md:26` request bodies | r20 | pass: `Server.decide` answers before the body is read; a declared length past the cap meets the framing layer (`server.md` Routes), a chunked one the same limit while read |

## Closing diff (3a01d43..64e9e86, one round; findings' lines at 64e9e86)

Two `reviewer`s, the diff split by file: reviewer-25 = shipped code, its tests, texts (99 finding rows held against their acceptance: 88 hold, 11 reopened); reviewer-26 = gate, tools, CI, contracts (54: 47 hold, 7 reopened). Security left out of their briefs (H91, H155–H161 + the files they touch = MAIN). reviewer-24 = the mutation survivors' rulings (B11). Each finding's fix = checked by MAIN against its acceptance; no further round.

| lens | shipped code (reviewer-25) | gate + tools (reviewer-26) |
|---|---|---|
| C | H182 H183 H185 | H162 H163 H164 H165 H166 H167 H168 H169 H170 H171 H172 H173 H174 H176 |
| K | H184 | H166 H176 |
| S | H181 H182 H187 H190 H191 H192 | H162 H163 H165 H166 H167 H168 H169 H170 H171 H172 H173 H174 H175 H176 |
| V | H177 H178 H179 H180 H186 H188 H189 H193 | H162 H163 H164 H165 H166 H167 H168 H169 H170 H171 H172 H173 H174 H176 |
| F | H183 H185 | H163 H165 H166 H167 H168 H171 H173 H176 |

Register: an experiment that a link both selects and filters out keeps its details without a marked row = the view the user made before the reload (retired: both parts stay as the link says); a hard link to a data-folder file passes the own-file check by path = the user's own act on their own folder (retired).

## Findings

| id | cells | sev | `file:line` at `3a01d43` | finding | acceptance | status |
|---|---|---|---|---|---|---|
| H1 | M1 C S · M7 V | major | `c/fvtrace_digest.c:27,37,57` | the shim takes a world argument that Lean 4.37's generated C passes no value for (1/3/2 parameters vs 0/2/1): undefined behavior, no check compares C with Lean's C (r2-F1, r1-F1) | gate `c-abi` + probe `c_abi`; red: 3 conflicting types | fixed 5745e00 |
| H2 | M3 C F | major | `Fvtrace/Present.lean:21` | a conditional claim's sentence recurses once per premise: the page engine ends (`RangeError`) on 24,000 premises, native answers (r5-F1, r4-F2, r6-F4) | engine case "a claim on 24,000 premises" | fixed d9e9603 |
| H3 | M6 V L-wasm4 | major | `web/engine.js:81` | engine output without a line end is never reported, so the differential passes over it (r12-F12, r11-F11) | loader test + probe `engine-panic` (with + without a line end) | fixed d9e9603 |
| H4 | M6 C F | major | `web/app.js:663` | an older export's `#action=` link reads any empty what-if as "holds no such what-if": over Stop, an engine that cannot run, an action that raises nothing (r12-F5, r11-F6, r18-F6) | e2e export.spec "an older action link says why…" | fixed d9e9603 |
| H5 | M6 C V | minor | `tests/engine/cases.mjs:12` | the differential dies in a checkout whose path holds a space (r12-F7, r11-F13) | `fileURLToPath` | fixed d9e9603 |
| H6 | M6 K V S | minor | `tests/engine/engine.test.mjs:44` | the two differential tests duplicate their harness; actions compared with their what-if on the first four alone, contract says every one (r12-F3, r12-F4, r11-F10) | one test, every sampled action compared; contract names the large traces' sample | fixed d9e9603 |
| H7 | M6 S | minor | `.agent/contracts/kernel.md:151` | E-snap builder, E-state owner, E-build allocator + gzip, `tools/wasm-repro.sh:6` pins, `Fvtrace/Snapshot.lean:7` id say what the code does not (r12-F1, r12-F2, r21-F5, r21-F6, r21-F7, r11-F1, r11-F2, r11-F3) | texts | fixed d9e9603 |
| H8 | M6 C L-wasm7 | major | `FvtraceWasm/Build.lean:409` | the object cache key omits the generated `config.h`, `version.h`, `githash.h`: a changed header reuses every object (r12-F6, r11-F12) | header bytes in the key; planted `#error` | fixed b011ed0 |
| H9 | M6 M7 V L-ops6 | major | `tools/gate.sh:253` | `engine_key` omits the embedded block, the synthetic project + failed reads: the fast gate skips a red engine stage (r12-F10, r13-F13, r14-F13: `*.test.js`, seed; r14-F19: its probe passes a failing key) | probe `fast_engine` per input | fixed 076ef27 |
| H10 | M6 L-wasm8 | minor | `tools/gate.sh:411` | `provision` reads the callers' cache switch, not the composite's guard (r12-F8, r11-F7) | probe `provision` | fixed d54434a |
| H11 | M6 L-wasm6 | minor | `Tests/Wasm.lean:30` | the import oracle derives from the checker's own list (r12-F9, r11-F8) | an exact set compared with `web/engine.js` | fixed b011ed0 |
| H12 | M6 L-lean8 | minor | `.claude/rules/lean.md:22` | `lake build` takes a bare target name, the rule says it needs `«…»` (r12-F11) | rule text | fixed 650faea |
| H13 | M1 V · M7 V L-ops2 | major | `Tests/Harness.lean:84` | an inherited `FVTRACE_TEST_AREAS` narrows or empties both Lean suites, rc 0 (r2-F2, r13-F1, r14-F3, r9-F10, r10-F11: blocker there) | gate stages ignore the filter; an empty selection fails; probe | fixed 076ef27 |
| H14 | M1 V L-testing2 | minor | `FvtraceFuzz.lean:78` | the decode replay checks a stable re-encoding, not `decode (encode t) = t` (r2-F3, r1-F4) | planted lossy encoder → nonzero | fixed 650faea |
| H15 | M1 S | minor | `Fvtrace/Decode.lean:83` | text + id messages (`Decode`, `Cli:606`, the skill) disagree with what is accepted: spaces alone, line feed, ASCII (r2-F4) | messages + tests | fixed 76e76be |
| H16 | M1 C | minor | `Fvtrace/Decode.lean:304` | a `between` of another length hides its items' errors (r2-F5) | Tests/Decode case | fixed 76e76be |
| H17 | M1 S | minor | `.agent/contracts/kernel.md:7` | D-json lists an unreachable token error for invalid UTF-8 (r2-F6, r21-F12, r1-F3) | text | fixed 650faea |
| H18 | M1 V L-testing1 | minor | `Tests/Decode.lean:149` | the field properties compare Lean with Lean, never with the schema's patterns (r2-F7) | generated values through the published patterns | fixed 650faea |
| H19 | M1 C | minor | `tools/fuzz.sh:52` | the campaign build's object cache ignores headers + compiler (r2-F8) | rebuild on a changed header | fixed b011ed0 |
| H20 | M1 K | minor | `schema/trace.schema.json:251` | `success` + `failure` repeat one map shape (r2-F9) | one `$defs/outcome` | fixed b7ddf24 |
| H21 | M1 M6 S | minor | `FvtraceFuzz.lean:115` | who splits at the NUL + where the bridge runs (`c/page_engine.c:1`) misstated (r2-F10) | texts | fixed 650faea |
| H22 | M1 M7 V | minor | `.github/workflows/fuzz.yml:29` | no check holds the campaign targets to the replay's (r2-F11, r22-F11) | `fanout` + probe | fixed d54434a |
| H23 | M2 M3 K | minor | `Fvtrace/Proofs/Plan.lean:566` | proof blocks repeated: need subjects, fact ids, derive/delta, zero shift, raised (r3-F1, r4-F1, r5-F5, r6-F7) | one lemma each; trust green | fixed 52716ee |
| H24 | M2 C S F | minor | `Fvtrace/Check.lean:197` | WF-route repairs that the checker refuses: a sole success entry left out; a verified status on a route that allows none (r3-F2, r4-F4) | Tests/Check | fixed 76e76be |
| H25 | M2 C | minor | `Fvtrace/Check.lean:199` | a repeated id explains the second record by its own source though the first decides (r3-F3, r4-F5) | Tests/Check | fixed 76e76be |
| H26 | M2 M5 M10 S F | major | `Fvtrace/Cli.lean:864` | the plan tells the user to get "a ruling" for facts that must be verified (CLI + `web/panels.js:321`) (r3-F4, r4-F10, MAIN) | route-aware hint, CLI + e2e tests | fixed 76e76be |
| H27 | M2 M5 M10 C F | major | `Fvtrace/Cli.lean:821` | "Runs after" lists the closure: a creator with a prerequisite reads as a cycle (CLI + `web/panels.js:476`) (also README.md:161) (r3-F5, r4-F3) | order constraints alone; CLI + e2e tests | fixed 76e76be |
| H28 | M2 V | minor | `Tests/Engine.lean:92` | three regression rows never reach their case (r3-F6, r4-F8) | fixtures that do | fixed 650faea |
| H29 | M2 S V | minor | `.agent/contracts/units.md:293` | the audit credits the what-if parser with a property that skips the parser (r3-F7, r4-F7, r6-F1, r21-F10: + Decode, receipt fields, V-complete, server rows of the audit, r7-F8, r7-F12, r8-F2: receipt source rewording, unreadable artifact, r9-F9) | a generated parser property | fixed 650faea |
| H30 | M2 L-lean4 | minor | `TrustMain.lean:132` | `native_decide` in a proof outside every claim passes (r3-F8, r4-F9) | audit over every proof; probe | fixed 91660c1 |
| H31 | M3 S K | minor | `Fvtrace/Answers/Delta.lean:181` | repeated scans: active conflicts counted per node, subjects array per question (`Cli.lean:696`), two index sets + need/relevance passes per scenario (r5-F2, r5-F3, r5-F4, r6-F5, r6-F6, r9-F8, r10-F9) | instruction counts; contract text | fixed e2a664f |
| H32 | M3 V S L-fast1 | minor | `Tests/Scale.lean:123` | three scale assertions weaker than their labels; P-evidence credits Tests/Scale with the page engine's depth; `fast.md` misses `Model.lean` + `Proofs/Singleton.lean` (r5-F6, r5-F7, r5-F8, r6-F2, r6-F3, r6-F8: `fast.md:44` states a rewrite miss that does not happen) | stronger asserts, texts, globs | fixed 650faea |
| H33 | M7 C V L-ops2 | major | `tools/gate.sh:539` | a shard name with a line feed runs no stage, rc 0 (r13-F2, r14-F4) | probe | fixed 076ef27 |
| H34 | M7 C L-ops3 | minor | `tools/gate-ledger.sh:24` | an unreadable ledger reads clean; a same-second red is classified oldest first (r13-F3, r13-F4, r14-F7) | probe `ledger` | fixed d54434a |
| H35 | M7 C V L-ops4 | major | `tools/ci-gate.sh:53` | green without the workflow the branch name starts, or with a required job skipped (r13-F5, r13-F6, r14-F6, r22-F10: the rerun is asked for before the red is recorded + classified) | probe `ci_gate` | fixed d54434a |
| H36 | M7 V | major | `tools/gate.sh:228` | `node_tests` passes a suite whose tests are all skipped (r13-F7, r14-F16; an inherited `NODE_OPTIONS` filter) | probe | fixed 076ef27 |
| H37 | M7 S V | minor | `tests/skill/frontmatter.test.mjs:31` | a control character in the frontmatter passes (r13-F8, r14-F11; mapping keys read as non-strings) | example | fixed 076ef27 |
| H38 | M7 V L-lean13 | major | `tools/mutate.mjs:107` | the mutation tool misses `n+1`, hex literals, and mutates string text inside `s!` (r13-F9, r14-F17) | probe `mutate`; credit reassessed | fixed 333f029 |
| H39 | M7 V L-lean1 L-lean2 | major | `tools/lean-style.sh:30` | layout + claim audit miss legal spellings: spaces after `import`, attributes before `theorem`, private or `_` claims; the standalone audit reads stale builds (r13-F10, r13-F11, r13-F24, r14-F9, r14-F18; `Spec/` files no import reaches: r14-F21) | trust audit reads the environment; probes | fixed 91660c1 |
| H40 | M7 V | major | `tools/gate.sh:359` | `fanout` never reads the `SHARD` binding (r13-F12, r22, r14-F5, r22-F11, r15-F13: ten workflow relations unread: ci/** trigger, shard binding, restore key, wasm exclusion, portability, install timeout, ARM runner, `lake test`, fuzz targets, archive suffix; the release guard test runs in the probes alone, r16-F12: + the reusable workflow's path, the dry-run trigger, release mode, the main gate's success) | probe `fanout` | fixed d54434a |
| H41 | M7 V | minor | `tools/meta-lint.mjs:73` | a missing root file in Artifacts passes (r13-F14, r14-F10; a deferred item at byte 0: r14-F20, r22-F7: a BOM or CRLF skips the frontmatter check, an empty `Acceptance:` passes) | probe `meta_lint` | fixed 076ef27 |
| H42 | M7 V L-ops7 | major | `tools/gate-probe.sh:370` | `fetch_retry` accepts a downloader that downloads nothing; a target that cannot be removed reads restored (r13-F15, r13-F19) | probes | fixed 076ef27 |
| H43 | M7 S | minor | `tools/trust.sh:7` | stale comments: a fresh checkout replays; two accepted linker warnings (r13-F16, r12 register, r14-F1, r21-F2: `Spec/Version.lean:9`, r21-F13: G12 + G13 unnamed in `Spec/Engine.lean:5`, `units.md:328`, r21-F17: `Spec/Fast.lean:28`, r7-F2, r8-F3: `Server.lean:15,63`, `Evaluate.lean:71`, r10-F1: `Store.lean:75,88,9`, r11 register: `Build.lean:69`, r15-F2: `release.yml:136`, r16-F1, r17-F2 text, r18-F13: `DetailsView.spec` unread, `web/app.js:51`) | texts | fixed b7ddf24 |
| H44 | M7 V F | major | `tools/trust.sh:50` | a self-trace without replays passes (r13-F17, r20-F9: blocker there) | every proof fact replays; probe | fixed 91660c1 |
| H45 | M7 C V | major | `tools/gate.sh:470` | `filler` + `leftovers` read a failed git as clean (r13-F18, r14-F14: `filler` reads the index alone) | probe | fixed 076ef27 |
| H46 | M7 K | minor | `TrustMain.lean:136` | one closure walk written three times (r13-F20, r14-F23) | one function | fixed 91660c1 |
| H47 | M7 L-ops10 | minor | `tools/gate-probe.sh:520` | probe `trust-ctoridx-pair` has no recorded witness (r13-F21) | units.md witness | fixed 650faea |
| H48 | M7 C | major | `tools/pin-tool.sh:24` | a release with a platform twice + one missing pins (r13-F22) | exact platform set | fixed 1e23147 |
| H49 | M7 V | major | `tools/gate.sh:273` | `js-lint` skips `tests/skill/` (6 errors) (r13-F23, r14 register) | folders = js-test's | fixed 076ef27 |
| H50 | M9 V · B2 | minor | `tools/gate-probe.sh (probe `scale-pass`)` | the negative control grades real wall times at n = 2, 4: at load 31–37 on vflab "4 bound(s) exceeded" with no plant (B2: 183 of 184 probes passed) | the control passes under load; every breach still fires | fixed 5a8f263 |
| H51 | M2 C S | minor | `Fvtrace/Check.lean:265` | a path with a `.` segment is said to leave the project folder (r4-F6) | message names the rule; Tests/Check | fixed 76e76be |
| H52 | M7 C V | major | `tools/trust.sh:20` | `replay_policy` accepts any nonzero `lake check` rc (a signal too) once an optional kernel declines (r14-F8) | probe `replay_policy` with rc 137 | fixed 91660c1 |
| H53 | M7 C L-ops1 | major | `tools/install-lean.sh:19` | a bounded install attempt ends its shell, not the download it started, so two attempts write one file (r14-F12, r15-F8, r16-F10) | probe `install` with a child writer | fixed 1e23147 |
| H54 | M7 K | minor | `tests/skill/frontmatter.test.mjs:31` | two exports without an importer (+ `kindTag`, `web/panels.js`: B12) (r14-F2, r19-F1: + the class `refs`, `panels.js:54`) | not exported | fixed 12afa5b |
| H55 | M7 L-ops10 | minor | `tools/gate-probe.sh:123` | the Lake cache probes (bf87c94) carry no recorded witness (r14-F15) | units.md witness | fixed 650faea |
| H56 | M7 C | minor | `tools/gate.sh:483` | a script with a non-ASCII name fails `shell` (quoted git output; same idiom in `lean-style`, `prettier_files`) (r14-F22) | NUL-separated lists | fixed 076ef27 |
| H57 | M7 V L-ops1 | minor | `tools/gate.sh:228` | no local check holds Node to `.node-version` (r14-F24) | the Node stages refuse another version; probe | fixed 076ef27 |
| H58 | M7 C | minor | `tools/fetch-tools.sh:50` | a name no pin has passes beside one that has (r14-F25) | rc 1 naming it | fixed 1e23147 |
| H59 | T4 T5 T11 | minor | `.agent/spec.md:25` | live text carries superseded prose + origin stories: spec Decisions, Tests/Notices:556, Tests/CliStore:461, tools/install-lean.sh:5, tools/gate-probe.sh:367 (r22-F1) | texts | fixed b7ddf24 |
| H60 | T7 | minor | `.agent/deferred.md:9` | the clamp row repeats this machine's runbook (r22-F2) | trigger + acceptance + pointer to `CLAUDE.local.md` | fixed b7ddf24 |
| H61 | T9 M12 | minor | `README.md:142` | "opens in any browser … and computes what-ifs there": a browser without WebAssembly shows the recorded view alone (+ `Fvtrace/Cli.lean:98`) (r22-F4) | texts | fixed b7ddf24 |
| H62 | T1 L-ops1 | minor | `tools/bootstrap.sh:23` | Playwright's Chromium installs into the user's cache, a template clause says project-local (r22-F5) | keyed ruling in ops.md | fixed 650faea |
| H63 | T3 T4 T18 L-lean14 | minor | `tools/meta-lint.mjs:20` | decidable law without a check: a rule naming a missing tool, multi-token signs in agent prose, an empty tier cell (r22-F6) | probe `meta_lint` | fixed 076ef27 |
| H64 | T8 | minor | `.claude/rules/ops.md:4` | probe records of `meta-lint`, `gate-ledger`, `mutate`, `fast-gate` sit in no `paths:` rule (r22-F8) | — | ruled: `ops.md` is bare, so it reaches every context that touches these files |
| H65 | T14 | minor | `playwright.config.mjs:16` | the e2e suite never names its slowest tests (r22-F9) | reporter + example | fixed 076ef27 |
| H66 | T17 | minor | `tools/fuzz.sh:37` | no fuzz target reaches `Replay` (command output), `Server` or the build's wasm reader (r22-F12) | target or scope ruling in testing.md | fixed 650faea |
| H67 | T17 | minor | `FvtraceFuzz.lean:125` | the replay of `tests/fuzz/page` never enters the C bridge the campaign drives (r22-F13, r1-F5: bytes after the NUL that are not UTF-8 skip the load too) | the engine stage replays the page corpus | fixed 650faea |
| H68 | T19 M10 V | minor | `tests/e2e/gui.spec.js:104` | the focus check accepts a transparent ring (r22-F14); the ring on a claim's id badge cuts through the badge (MAIN, B5) | test + e2e case; screenshot | fixed 12afa5b |
| H69 | M3 M5 K L-fast2 | minor | `Fvtrace/Cli.lean:766` | `gaps` rebuilds a claim's gaps + state for each fact that needs it: n lines cost n scans of n needs (r6-F10, r9-F8) | each claim's gaps read once: query counter 1 | fixed e2a664f |
| H70 | M13 S | minor | `.agent/contracts/kernel.md:3` | contract text behind the code: Lean 4.35 (MAIN, r21-F1), display reasons `outside` + `not a file` (:53, r21-F3), compare.sh's pairs (:127, r21-F4), P-plan-local's cases (:144, r21-F8, r6-F9), G1b's membership (:174, r21-F9), `pin --replay` writes only a changed trace (:62, r21-F14), P-shell's page entry + the action oracle (:141, :121, r21-F15), "no interrupt" (:133, r21-F16) | texts | fixed 650faea |
| H71 | M13 S | minor | `.agent/spec.md:53` | a ruled label row that carries the verdict symbol also says "no verdict symbol in the head" (r21-F16) | text: no separate symbol outside the chip | fixed b7ddf24 |
| H72 | M13 L-testing3 | minor | `tools/meta-lint.mjs:69` | `units.md` can lose the property-test audit + mutation credit sections unseen (r21-F11) | probe `meta_lint` | fixed 076ef27 |
| H73 | M4 K | minor | `Tests/Server.lean:32` | a problem decoder twice, one 421 check twice, one cache-miss arm twice (`Server.lean:176`), experiment lists built twice for a batch (`Evaluate.lean:301`) (r7-F1, r7-F14, r8-F1, r10-F2: the replay-log failure policy twice, `Cli.lean:468,577`) | one each | fixed 5ec6b45 |
| H74 | M4 M5 C | major | `Fvtrace/Session.lean:37` | a trace named at the project's own `cache.json` or `replays.log` is overwritten or appended to (r7-F3) | refused before any write; Tests/CliStore | fixed e973c80 |
| H75 | M4 C F | major | `Fvtrace/Cli.lean:255` | an append after a log line without a line end joins two events, both unreadable (r7-F4, r8-F4) | Tests/Notices case | fixed e973c80 |
| H76 | M4 S | minor | `Fvtrace/Cli.lean:360` | "running …" reaches a file only after the replay ran (r7-F5) | flush; Tests | fixed e973c80 |
| H77 | M4 C | minor | `Fvtrace/Server.lean:194` | a refused action answers 400 to a request that names another view, V-serve says 409 (r7-F6, r8-F5) | Tests/Server | fixed 5ec6b45 |
| H78 | M4 C F | major | `Fvtrace/Cli.lean:1169` | `--host 0:0:0:0:0:0:0:1` prints a link whose `Host` the server refuses (r7-F7) | the address as browsers write it; Tests | fixed e973c80 |
| H79 | M4 S | minor | `.claude/rules/lean.md:26` | an artifact whose metadata reads but whose bytes do not = an I/O error (rc 2), the rule says stale (r7-F8, r8-F6, r9-F5, r10-F8) | rule + contract text; a test | fixed 650faea |
| H80 | M4 V | minor | `Tests/Notices.lean:120` | the notice round trip, the batch payload, a notice-only or evidence-only edit + a reuse's source reach no oracle (r7-F9, F10, F11, F12, r8-F12) | each planted mutant killed | fixed 650faea |
| H81 | M4 S | minor | `.agent/contracts/kernel.md:64` | "argv + stderr tails live here alone" vs the trace's `replay.command`; `units.md:53,289` (r7-F13) | texts | fixed 650faea |
| H82 | M4 V L-server7 | minor | `Fvtrace/Server.lean:64` | no check holds the handler's response headers (r7-F15, r8-F11) | e2e access.spec | fixed 5ec6b45 |
| H83 | M4 V L-server9 | minor | `tests/e2e/fvtrace-server.js:31` | no check holds the e2e server's cleanup (r7-F16) | a lifecycle check that fires | fixed 5ec6b45 |
| H84 | M4 C | minor | `Fvtrace/Cli.lean:522` | `verify --log --json` names a linked log by its alias (r8-F7, r10-F6) | real path; Tests | fixed e973c80 |
| H85 | M4 M10 C F | major | `web/app.js:671` | a card kept across a what-if never asks again for the exclusions it names (r8-F8, r18-F3, r19-F12) | e2e | fixed 12afa5b |
| H86 | M4 M10 C F | major | `web/app.js:679` | a 409 view on a card's request, or a what-if refused after an edit, leaves the old view on screen (r8-F9, r18-F2: a pair request drops a record problem; r18-F1: a what-if the record now refuses stays with its verdict) | e2e | fixed 12afa5b |
| H87 | M4 L-lean11 | minor | `.claude/rules/lean.md:25` | `given` is no keyword in Lean 4.37 (r8-F10) | text | fixed 650faea |
| H88 | M4 C F | major | `Fvtrace/Receipt.lean:74` | a project at `/` reads every artifact as outside: a wrong verdict (r8-F13) | Tests/Receipt | fixed e973c80 |
| H89 | M5 M12 S F | minor | `Fvtrace/Cli.lean:117` | usage lines show options the command refuses together as independent: `skills install --agent` + `--dir`, `claims --question` + `--json` (r9-F1, r10-F4, r20-F5) | the usage texts name the choice; test: each refused pair reads `\|` in its usage | fixed e973c80 |
| H90 | M5 V | minor | `Tests/CliStore.lean:221` | the test "--question shows that question alone" runs on a usage error: empty output passes it (r9-F2, r10-F7) | a two-question trace: rc 0, the asked question + its claim, the other absent | fixed e973c80 |
| H91 | M5 M6 C F | major | `Fvtrace/Cli.lean:188` | a trace or page write deletes a file of the user's named `<name>.fvtrace-tmp` beside it; a 250-byte name cannot be written (r9-F3, r10-F3) | test: the sibling keeps its bytes; a 250-byte trace name is written | fixed 04ccf94 |
| H92 | M5 C F | minor | `Fvtrace/Cli.lean:887` | `eval --details … --complete` + `claims --question … --json` are refused only after the trace loads: a bad trace hides the usage error (r9-F4, r10-F5) | test: rc 2 + the usage pointer over an invalid trace | fixed e973c80 |
| H93 | M5 M6 C F | major | `Fvtrace/Cli.lean:1252` | output still in a buffer is lost unseen: a full disk ends a short answer with rc 0 and leaves a cut bundle, trace copy or `licenses.txt` reported as written (r9-F6, r11-F5) | tests: `/dev/full` → rc 2; a size-limited `export --bundle` → rc 2 | fixed e973c80 |
| H94 | M5 L-lean7 | minor | `.claude/rules/lean.md:21` | no check catches a test area that no suite registers; the rule's entry names + `runIn` claim differ from five files (r9-F7, r9-F12, r10-F10) | gate check over `Tests/*.lean` ↔ `Tests.lean` + probe | fixed 076ef27 |
| H95 | M5 M10 F | minor | `Fvtrace/Cli.lean:873` | a plan that raises nothing hides the experiments that would close single facts, in the CLI + `web/panels.js:359` (r9-F11, r19-F4: `tooLarge` + `inconsistent` plans too) | test: E1 in the text of a `noImprovement` plan | fixed 76e76be |
| H96 | M5 M6 L-lean10 | minor | `lakefile.lean:36` | a dropped `needs` edge (an embedded file Lake no longer watches) passes every check (r10-F12) | check + probe: `needs := #[skillFiles]` dropped → red | fixed 91660c1 |
| H97 | M5 C F | major | `Fvtrace/Store.lean:155` | a data-folder trace whose project folder is gone reads its evidence from the current folder: C1 "Fully supported" again (r10-F13, r9 register) | test: rc 2 naming the missing folder; `--project` overrides | fixed e973c80 |
| H98 | M5 K | minor | `Fvtrace/Cli.lean:591` | `verify --json` looks each notice up in a list: n rows cost n² (r10-F14) | instruction counts linear in n | fixed e973c80 |
| H99 | M5 M12 S | minor | `Fvtrace/Cli.lean:148` | the exit legend + README say "a usage or read error"; a failed write exits 2 too (r10-F15) | text | fixed e973c80 |
| H100 | M6 K | minor | `Tests/Wasm.lean:74` | one missing-export case runs twice (r11-F4) | one case per export | fixed b011ed0 |
| H101 | M6 V L-testing1 | minor | `tests/engine/engine.test.mjs:91` | a failing differential case never prints its seed (r11-F9) | the seed stands in the test title | fixed 076ef27 |
| H102 | M6 C | minor | `Tests/Wasm.lean:295` | the build tests break in a temporary folder whose name holds a space or an apostrophe (r11-F13) | areas wasm + wasm-native green under both names | fixed b011ed0 |
| H103 | M6 V L-wasm3 | minor | `FvtraceWasm/Build.lean:167` | no check holds the stall bounds of the build's downloads (r11-F14) | test: the fetch commands' arguments; red with the bounds dropped | fixed b011ed0 |
| H104 | M6 M10 C F | major | `web/envelope.js:486` | a details answer for an unknown item passes the shape check: the panel stays busy, the engine is asked again (r11-F15) | e2e: engine notice, no further call | fixed 12afa5b |
| H105 | M8 S | minor | `package.json:9` | `engines.node` ">=24" admits versions that two locked dev tools refuse (r15-F1, r16-F16) | range = the locked tools' common range; check in js-test | fixed 1e23147 |
| H106 | M8 K | minor | `tools/release.sh:37` | the host → platform map stands twice, the version line is cut out by five copies of one `sed` (r15-F3, r15 register, r16-F2) | one helper each | fixed 1e23147 |
| H107 | M8 M12 C S L-release4 | major | `tools/release.sh:64` | the archive lacks two texts it points to: the MIT notice of the SHA-256 source, the GPL v3 the LGPL text asks to come along (r15-F4, r16-F4) | `release.sh check` demands both; red on today's archive | fixed 1e23147 |
| H108 | M8 C V L-release1 L-release3 | major | `tools/release.sh:152` | the archive check passes a binary of another CPU, a failed library listing and a folder where a license file belongs (r15-F5, r15-F6, r15-F7, r16-F5, r16-F6, r16-F7) | probe `release`: three plants; planted CI run 51324265369 (1e23147 names H110 for it): windows-x86_64 red "fvtrace needs ucrtbase.dll, which does not ship with Windows", macos-arm64 red "fvtrace needs /usr/lib/libc++.dylib, which is not part of macOS" | fixed 1e23147 |
| H109 | M8 C V L-deps4 | minor | `tools/fetch-tools.sh:29` | the lock check takes a version that is a prefix of the URL's and skips a malformed line (r15-F9, r16-F11: a pre-release tag too) | probe `locks`: both plants | fixed 1e23147 |
| H110 | M8 V L-renovate1 L-deps1 | minor | `tests/renovate/renovate.test.mjs:37` | the Renovate test passes a cut-off version, two patterns RE2 refuses, a one-day release age in a package rule (r15-F10, r15-F11, r15-F12, r16-F13, r16-F14, r16-F15: `\x` passes, `\v` is refused; `renovate.md:10`) | four plants red | fixed 1e23147 |
| H111 | M8 C L-renovate3 | minor | `tools/renovate.sh:60` | `lookup` without a result record exits 0 (r15-F14, r16 register) | probe: another message → rc 1 | fixed 1e23147 |
| H112 | M8 S L-ci1 | minor | `.claude/rules/ci.md:11` | "any target but fvtrace-fuzz" reaches the page engine: `fvtrace-trust` + `fvtrace-wasm` do not (r15-F15, r16-F3; whose triggers the line opens with stays unsaid) | text | fixed d54434a |
| H113 | M8 C L-release3 | minor | `tools/release.sh:140` | a relative TMPDIR breaks the archive check; a folder name with a backslash writes a wrong digest (`tools/sha256.sh:5`) (r16-F8, r16-F9) | probe `release_tmpdir`: relative + backslash cases | fixed 1e23147 |
| H114 | M9 S | minor | `README.md:380` | "seven trace shapes": eight are graded, each on the fastest of three runs; F5's four shapes stand three times in `tools/scale.sh:55,56,353` (r17-F1, r17-F2, r20-F1) | text + one F5 list | fixed 5a8f263 |
| H115 | M9 C V L-fast5 | major | `tools/scale.sh:58` | the timing + parity tools pass when their inputs fail: shape list or items file unread, a failed `wc` or RSS read, a lost bound column, a server that dies after its last answer, an empty or broken page answer (r17-F3, r17-F4, r17-F5, r17-F15, r17-F16) | probe `scale` + `compare`: one plant each | fixed 5a8f263 |
| H116 | M9 C V | major | `tools/compare.sh:33` | the parity tool drops standard error after any "usage:" line, never runs `verify` or `--action` with `--details`, escapes its v1 oracle twice (r17-F6, r17-F7, r17-F8) | probe `compare`: three plants | fixed 5a8f263 |
| H117 | M9 C | minor | `tools/scale.mjs:500` | a second shape written into one folder keeps the first one's side files (r17-F9) | probe: stale side files gone | fixed 5a8f263 |
| H118 | M9 S | minor | `tools/scale.mjs:19` | at an odd n one supposed E_i makes no conflict; the host log's "3 busiest processes" misses the ones born inside a window (`scale-host.mjs:9`, `fast.md:45`) (r17-F10, r17-F18) | texts | fixed 5a8f263 |
| H119 | M9 C | minor | `tools/serve-link.mjs:23` | a link cut between two reads resolves early (r17-F11) | test: two chunks → the whole link | fixed 5a8f263 |
| H120 | M9 M10 C V F | major | `tools/scale-gui.mjs:78` | the GUI timing counts a failed what-if as an answer, stops the first view before it is painted, rounds before it grades, times no action + no selection during an evaluation (r17-F12, r17-F13, r17-F14, r17-F17) | probe `scale` plants; a graded reference run | fixed 5a8f263 |
| H121 | M10 C F | major | `web/app.js:734` | a view refresh that an older details request asks for throws away the answer of a newer action (r18-F4) | e2e "newer action" | fixed 12afa5b |
| H122 | M10 C S | minor | `web/app.js:606` | a refused what-if whose fallback cannot load still says "This page shows the facts as recorded instead." (r18-F5) | e2e | fixed 12afa5b |
| H123 | M10 C F | minor | `web/find.js:37` | an exact id can miss the find list when others match without case (r18-F7) | e2e or unit: exact id first | fixed 12afa5b |
| H124 | M10 C F | major | `web/app.js:855` | an open find list keeps the last question + the last wording after a refresh or a question change (r18-F8) | e2e | fixed 12afa5b |
| H125 | M10 C F | minor | `web/app.js:841` | an experiment chosen by Find or a link may not appear in its list: a filter or the lazy window hides it (r18-F9) | e2e | fixed 12afa5b |
| H126 | M10 C F | minor | `web/app.js:755` | details that arrive drop the keyboard focus from the panel (r18-F10, r19-F6) | e2e | fixed 12afa5b |
| H127 | M10 C F | major | `web/dom.js:75` | 140,000 questions (5.5 MB, valid) show no board: one call takes them all as arguments, and the page blames the server (r18-F11) | e2e: a long question list renders | fixed 12afa5b |
| H128 | M10 K L-web4 | minor | `web/app.js:672` | each mounted card writes out the whole what-if before it knows whether it needs it (r18-F12) | counted: 0 for cards without pairs | fixed 12afa5b |
| H129 | M10 V | minor | `tests/e2e/gui.spec.js:346` | the test "every tour card docks at the bottom" on a phone looks at the first card alone (r18-F14) | the walk checks each step; red with the end card moved | fixed 12afa5b |
| H130 | M12 S F | minor | `README.md:341` | README texts beside the code: "every definition" of a statement (Lean's own stay out), the data folder without XDG_DATA_HOME, which failed replay leaves a notice, headline + reasons as if always there (r20-F2, r20-F4, r20-F6, r20-F12) | texts | fixed b7ddf24 |
| H131 | M12 S F | major | `examples/synthetic/trace.json:72` | the example's "at random" does not give its count of every possible split: a random split need not make each split equally likely (r20-F3) | R1 + the counting fact name equal chances of every split of those sizes; example + skill asset | fixed b7ddf24 |
| H132 | M12 S F | major | `README.md:315` | the guarantee "holds only when every fact is verified with current evidence" holds for the recorded view alone: a what-if supposes facts without evidence (+ `README.md:19`, `stance.md:28`) (r20-F7) | texts | fixed b7ddf24 |
| H133 | M12 V L-examples1 L-examples2 | major | `.claude/rules/examples.md:16` | an edit of a file that a tested self-trace fact pins passes the examples stage; the rule's paths miss three of them (r20-F8: blocker there) | gate `examples`: a re-pinned copy equals the committed trace; probe | fixed 91660c1 |
| H134 | M12 S | minor | `skill/fvtrace/references/stance.md:33` | "keeps the claim at Pending verification" is a ceiling; SKILL.md:32 tells a restated result to record `proved` whatever its route; :38 names no command for `--whatif` (r20-F10, r20-F13, r20 register) | texts | fixed b7ddf24 |
| H135 | M12 S F | major | `skill/fvtrace/references/faithfulness.md:175` | "a change to one of them makes verify --run fail": a printed statement can hide a changed type (r20-F11); README.md:194 pins `lake build`'s own progress text, which changes between runs (r20-F14) | texts + recipes tried on both cases | fixed b7ddf24 |
| H136 | M11 C L-web16 | minor | `web/tour.js:121` | on a phone the tour card covers a filled details panel + a long what-if line; a step whose symbol is not mounted yet is left out (r19-F2, r19-F10) | e2e: tour over a selected claim, a long what-if, a late contact | fixed 12afa5b |
| H137 | M11 C S L-web10 | minor | `web/style.css:1399` | a finished nested list still shows "Showing 60 of 61 facts" in broken words (r19-F3) | e2e: hidden list ends measure 0 | fixed 12afa5b |
| H138 | M11 C | minor | `web/panels.js:185` | the facts behind a derived violation all mount at once, outside the long-list rule (r19-F5) | e2e: 80 witnesses → the first 40 + an end line | fixed 12afa5b |
| H139 | M11 M10 C S | minor | `web/style.css:1590` | over a record that cannot be read, the old summary, review line + replay links stay (r19-F7) | e2e | fixed 12afa5b |
| H140 | M11 L-web11 F | minor | `web/app.js:1081` | a question's title stands inside its button, so it cannot be selected for copying (r19-F8) | question for the user: exempt the tabs or change them | fixed 12afa5b |
| H141 | M11 C | minor | `web/style.css:743` | at a tablet width a claim diagram wraps and its end stands apart from the wire (r19-F9) | e2e: one line or the vertical form at 900 px | fixed 12afa5b |
| H142 | M11 V L-web9 | major | `tests/palette/palette.test.mjs:14` | a transparent ink passes every contrast check: the reader cuts the value at six digits (r19-F11) | probe `palette`: alpha 0 → red | fixed 076ef27 |
| H143 | M11 S | minor | `web/tour.js:147` | the tour says every experiment card names its claims + offers both outcomes; `web.md:25` names the wrong end of the font stack (r19-F13, r19-F14) | texts | fixed 12afa5b |
| H144 | M11 V | minor | `tests/e2e/gui.spec.js:495` | the reduced-motion test never sees the working spinner (r19-F15) | test reads the pseudo-element; red on the plant | fixed 12afa5b |
| H145 | M11 F | minor | `web/style.css:567` | the "Claim not possible" chip has no wash, the ruling gives every verdict one (r19-F16) | chip background + palette row | fixed 12afa5b |
| H146 | M12 S | minor | `tests/fixtures/synthetic.trace.json:6` | the fixture says it exercises "every trace feature", it leaves some out (r20 register) | text | fixed b7ddf24 |
| H147 | M5 C | minor | `Fvtrace/Cli.lean:617` | `review` replaces the trace without the check `pin` + `verify` make that nobody changed it meanwhile (r9 register) | the same guard; test | fixed e973c80 |
| H148 | M5 S | minor | `Fvtrace/Args.lean:44` | a usage error reads "expected 1 arguments, got 0" (MAIN, B4); `--reviewer --note` signs as "--note" (r9 register) | texts; an option name in place of a value is refused | fixed e973c80 |
| H149 | all K · B12 | minor | `Fvtrace/Json.lean` | derived instances nobody uses (BEq, DecidableEq, Hashable, Inhabited on a dozen types), exports without an importer (MAIN, B12) | the instance scan of B12 empty | fixed 225cf08 |
| H150 | M1 C | minor | `c/fvtrace_digest.c:20` | the external class is registered without synchronization: two first uses at once race (C11 undefined; `fvtrace` itself hashes on the main thread first) (r1-F2) | ThreadSanitizer witness clean | fixed e973c80 |
| H151 | M1 V L-testing2 | minor | `tools/lean-style.sh:27` | a shipped module may import `FvtraceFuzz` (dev-only; testing.md) unseen (r1-F6) | probe `layout` plants the import | fixed b011ed0 |
| H152 | M1 S | minor | `skill/fvtrace/references/trace-format.md:3` | text rule stated as "non-empty", `artifacts` shown as required, the decoder's message says the same; `Encode.lean:8` omits two dropped defaults (r1-F7 + register) | texts = kernel.md D-text + the encoder | fixed e973c80 |
| H153 | M1 K | minor | `Fvtrace/Decode.lean:40-51` | `validText`, `validId`, `validDate` build a character list of the whole text before the cheap test: 417-439 MiB on a 15 MiB string where `validSha` takes 72 (r1-F8) | RSS of the three = `validSha`'s | fixed e973c80 |
| H154 | M1 V | minor | `tests/schema/schema.test.mjs:25` | a `decoder-only-*` case is skipped, not shown schema-valid; no test uses a digest state again after `finish`, which its docstring promises (r1 register) | both asserted | fixed 650faea |
| H155 | M5 S | major | `TrustMain.lean:181` | the capability audit matches constants by name: `Std.Internal.IO.Async.*` is `Std.Async.*` in Lean 4.37, `createTempFile` + `walkDir` + a project `extern` are on no list → a raw socket, a temporary file, a C function in a shipped module: 0 findings (MAIN, security) | every IO primitive a module reaches is classified, an unclassified one fails; probes socket, tempfile, extern, unclassified | fixed 8470e04 |
| H156 | M5 C | major | `Fvtrace/Cli.lean:188` | a trace the user made private (mode 600) is readable by everyone (644) after `pin`, `review` or `verify --run`, its temporary file too (MAIN, security) | a replaced file keeps its owner, group + mode, its temporary file never readable by more; Tests + smoke | fixed 04ccf94 |
| H157 | M5 C | minor | `Fvtrace/Cli.lean:194` | a write to a trace named through a link replaces the link: the target, which the replay log names as the trace, stays as it was (r9 register; MAIN) | the target is written, the link stays; Tests | fixed 04ccf94 |
| H158 | M5 S · M9 S | minor | `README.md:267` | README says other users of the computer cannot read the claims; the data folder is made 755 with a 644 trace + replay log (argv + error output) (MAIN, security) | the platform data folder is made with mode 700 (XDG Base Directory), an existing one kept; README scopes the sentence to the server; smoke | fixed 04ccf94 |
| H159 | M5 S | minor | `.agent/contracts/kernel.md:64` | "argv + stderr tails live here alone (never in the trace, the envelope, a bundle or a page)": argv = the trace's own `replay.command`, in all four (MAIN, security) | text | fixed 04ccf94 |
| H160 | M9 S | minor | `examples/fvtrace/trace.json:1016` | C7 says a page from another server on this computer can never read the claims; behind a login proxy a page at the same address can (README Sharing) (MAIN, security) | C7 names pages at another address; self-trace valid | fixed 04ccf94 |
| H161 | M8 S | minor | `.agent/deferred.md:6` | pnpm 12.30.0 held by the release age although its notes carry a "Security" section: the user's ruling lets a security release in at once (`deps.md`) (MAIN, security) | pin = 12.30.0; full gate green | fixed 45e6cee |
| H162 | B-C B-V B-S | minor | `tools/gate.sh:285` | the Node stages accept another Node than `.node-version`'s: the `tools` stage alone refused it, and the lean + e2e shards never run that stage (H57 reopened) (r26-F1) | each stage that runs Node refuses it; probe `node_version` | fixed 325683e |
| H163 | B-C B-S B-V B-F | major | `tools/meta-lint.mjs:173` | a Lean suite whose only call sits in a comment counts as registered (r26-F2) | `-- fetchTests` in `Tests/Wasm.lean` → gate `spec` red; probe meta-lint-suite-comment | fixed 325683e |
| H164 | B-C B-V | minor | `tools/gate.sh:294` | `FORCE_COLOR` in the caller's environment turns passing Node suites red: the skip count reads uncolored text (r26-F3) | `FORCE_COLOR=1` changes no verdict; probe node-colored | fixed 325683e |
| H165 | B-C B-S B-V B-F | major | `tools/ci-gate.sh:152` | a CI run is asked for again although its red reached no ledger row or class (H35 reopened); a refused rerun read as "no runner in 4 attempts" (r26-F4, MAIN) | no rerun without the class; each cause named; probes ci-unrecorded, ci-runner-never | fixed 325683e |
| H166 | B-C B-K B-S B-V B-F | major | `tools/workflow-lint.mjs:98` | `fanout` accepts `matrix.exclude` on a shard, `if: false` on the installed archive's check + the command inside other text (H40 reopened) (r26-F5) | each planted form fails `fanout` by name; every condition of the workflows on one list | fixed 325683e |
| H167 | B-S B-V B-F | major | `tools/gate.sh:322` | a git listing that fails midway gives the engine stage a reusable key, `shell` + `lean-style` a partial selection; the locked packages sit outside the key (r26-F6 + register, MAIN's sweep) | a list cut short fails (`listed`); package.json + pnpm-lock.yaml in the key; probes fast-engine-key-cut, empty-shell, empty-lean-list | fixed 325683e |
| H168 | B-S B-V B-F | major | `tools/install-lean.sh:27` | a poll that resumes past the bound sends neither TERM nor KILL, so the attempt runs on (r26-F7) | a 2.2 s poll gap on a 2 s budget → rc 124; probe install | fixed 325683e |
| H169 | B-S B-V | minor | `tools/pin-tool.sh:33` | a second asset of a platform without a digest passes the count and lands in the lock as a malformed line (H48 reopened) (r26-F8) | refused by name, lock kept; probe pin-tool-no-digest | fixed 325683e |
| H170 | B-S B-V | minor | `tools/renovate.sh:63` | a lookup without its record ends 5 (jq's), not 1 (H111 reopened) (r26-F9) | rc 1; probe renovate-lookup-empty reads it | fixed 325683e |
| H171 | B-S B-V B-F | major | `tests/renovate/renovate.test.mjs:216` | the release-age check reads text values alone, so `null` (no age) passes (r26-F10) | any value but an age of 7 days or more fails; probe renovate-age-unset | fixed 325683e |
| H172 | B-S B-V | minor | `tools/release.sh:25` | the words that mark mimalloc's license also sit in the HACL* notice, Apache's + musl's in others: one text passes for another (r26-F11, MAIN's sweep) | each text's words sit in it alone, checked; probe release-license-twice | fixed 325683e |
| H173 | B-S B-V B-F | major | `tools/scale.sh:125` | a server row counts a memory, size or time reading whose instrument failed after printing (H115 reopened) (r26-F12) | the row fails; probes scale-bad-bytes, scale-bad-rss, scale-bad-wall | fixed 325683e |
| H174 | B-S B-V | minor | `tools/compare.sh:96` | the listing of replays is compared without its `--json` form (r26-F13) | `verify --json` compared; a JSON-only difference named | fixed 325683e |
| H175 | B-S | minor | `.claude/rules/fast.md:47` | the rule claims the 3 busiest processes; one born between two samples goes unseen (H118 reopened) (r26-F14) | the rule names the population that the script samples | fixed 325683e |
| H176 | B-C B-K B-S B-V B-F | major | `tools/gate.sh:221` | `c-abi` compiles the fuzz driver against one of its four Lean targets (r26-F15) | every target of `tools/fuzz.sh`; probe c-abi-fuzz | fixed 325683e |
| H177 | A-V | minor | `tests/engine/engine.test.mjs:87` | a listed action that both engines refuse leaves the comparison unseen (H6 reopened) (r25-F1) | every action that the recorded envelope lists must expand; planted refusal of `success:E1` → red | fixed 5a714a6 |
| H178 | A-V | minor | `tests/engine/loader.test.mjs:76` | the loader oracle reads the build tool's source, which the engine stage's skip key leaves out (H9 reopened) (r25-F2) | the oracle reads the compiled list through `fvtrace-tests`, whose bytes sit in the key | fixed 5a714a6 |
| H179 | A-V | minor | `tests/engine/loader.test.mjs:80` | the link check's imports are compared as loose words, so a wrong (module, name) pair passes (H11 reopened) (r25-F3) | pairs compared; a reversed pair → red | fixed 5a714a6 |
| H180 | A-V | minor | `tools/workflow-lint.mjs:287` | no check holds the campaign's fuzz targets to the replay's (H22 reopened) (r25-F4) | gate `fuzz` compares both lists; probe fuzz-campaign-targets | fixed 325683e |
| H181 | A-S | minor | `Fvtrace/Cli.lean:619` | `review` and the trace errors say that no control character is allowed; D-text excludes those below U+0020 alone, and needs a character other than spaces (H15 + H152 reopened) (r25-F5) | one text (`Decode.textRule`) = D-text, in both messages + the skill | fixed 5a714a6 |
| H182 | A-C A-S | minor | `Fvtrace/Check.lean:216` | the repair "remove this experiment" leaves a dangling creator or prerequisite (H24 reopened) (r25-F6) | the message names only repairs that add no error; tests carry each out | fixed 5a714a6 |
| H183 | A-C A-F | minor | `Fvtrace/Cli.lean:260` | two commands that append after a cut log line both mend it: a blank line, `verify --log` rc 1 (H75 reopened) (r25-F7) | one lock over the look + the line; two appends after a cut line leave no blank one | fixed 5a714a6 |
| H184 | A-K | minor | `FvtraceWasm/Build.lean:105` | the flushed text writer stands twice (r25-F8) | one definition, `Fvtrace.writeText` | fixed 5a714a6 |
| H185 | A-C A-F | minor | `web/app.js:1031` | a control that a redraw takes out and puts back loses the keyboard focus (r25-F9) | a new group of claims leaves the focus on the claim; e2e "moves its card" | fixed 5a714a6 |
| H186 | A-V | minor | `tests/engine/corpus.test.mjs:88` | the corpus check misses engine output without a line end (r25-F10) | each write counted; probe engine-panic-corpus | fixed 5a714a6 |
| H187 | A-S | minor | `c/page_engine.c:4` | the bridge's comment says that a command line carries a NUL (H21 reopened) (r25-F11) | the comment states the reason that holds | fixed 5a714a6 |
| H188 | A-V | minor | `Tests/Scale.lean:198` | the order check no longer reads each experiment's effort (r25-F12) | effort compared beside each id; a constant effort → red | fixed 5a714a6 |
| H189 | A-V | minor | `tests/e2e/gui.spec.js:44` | a tour card below the screen counts as docked (H129 reopened) (r25-F13) | the card ends 0–16 px above the lower edge; a card 100 px below → red | fixed 5a714a6 |
| H190 | A-S | minor | `web/tour.js:150` | the tour says that a card counts every claim that a failure changes; it counts those that become not possible (H143 reopened) (r25-F14) | the sentence = kernel.md's lights + clears + lowers \| breaks | fixed 5a714a6 |
| H191 | A-S | minor | `tests/e2e/responsive.spec.js:993` | a test title claims 140,000 questions; the page gets 200, `dom.js` 140,000 children (r25-F15) | the title names both checks | fixed 5a714a6 |
| H192 | A-S | minor | `.claude/rules/server.md:19` | the rule claims the exact header set on every status; 400 was never asked, 413 + 500 cannot be here (r25 pointer) | 400 joins the matrix; the rule lists the statuses held | fixed 5a714a6 |
| H193 | A-V | minor | `Tests/Cli.lean:244` | eight temporary names, five shown build failures + the compiled \| reused counts stand unproved by a test (mutants S21, S26, S29; ruled specified by reviewer-24) | a test per mutant, each red on it | fixed 5a714a6 |
