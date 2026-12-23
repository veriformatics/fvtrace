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
| M1 codec (reviewer-1, reviewer-2) | unknown | unknown | unknown | unknown | unknown |
| M2 engine (reviewer-3, reviewer-4) | unknown | unknown | unknown | unknown | unknown |
| M3 fast (reviewer-5, reviewer-6) | unknown | unknown | unknown | unknown | unknown |
| M4 service (reviewer-7, reviewer-8) | unknown | unknown | unknown | unknown | unknown |
| M5 cli (reviewer-9, reviewer-10) | unknown | unknown | unknown | unknown | unknown |
| M6 export (reviewer-11, reviewer-12) | unknown | unknown | unknown | unknown | unknown |
| M7 gate (reviewer-13, reviewer-14) | unknown | unknown | unknown | unknown | unknown |
| M8 release (reviewer-15, reviewer-16) | unknown | unknown | unknown | unknown | n/a no entry |
| M9 scale (reviewer-17) | unknown | unknown | unknown | unknown | unknown |
| M10 gui-a (reviewer-18) | unknown | unknown | unknown | unknown | unknown |
| M11 gui-b (reviewer-19) | unknown | unknown | unknown | unknown | unknown |
| M12 docs (reviewer-20) | n/a prose | unknown | unknown | n/a gate `examples` = M7 | unknown |
| M13 contracts (reviewer-21) | n/a prose | unknown | unknown | unknown | unknown |

## L — `.claude/rules/` conformance (lens × clause; owner = the module's reviewers, T = reviewer-22; access + header bullets: order, codes + wording as specified, the security reading stays out)

| id | bullet | owner | verdict |
|---|---|---|---|
| L-ci1 | Triggers = `main` + `ci/**` pushes, PRs, weekly; `fuzz.yml` = daily + manual + … | M8 | unknown |
| L-deps1 | Release age (user ruling): a release enters at least 7 days after its publication — … | M8 | unknown |
| L-deps2 | Lockfile refresh under the same floor = `bash tools/refresh-lock.sh [PKG@VERSION...]` … | M8 | unknown |
| L-deps3 | Bump recipes: scanners + elan `bash tools/pin-tool.sh <name> <version>` (every platform … | M8 | unknown |
| L-deps4 | Lock consistency: every line of one name in `tools/tools.lock` + `tools/wasm.lock` … | M8 | unknown |
| L-deps5 | A GitHub-hosted runner label newer than actionlint's table → `.github/actionlint.yaml` … | M8 | unknown |
| L-examples1 | `examples/fvtrace/trace.json` = fvTrace's own claims, each fact pinned to the Spec + … | M12 | unknown |
| L-examples2 | Editing a file the self-trace names stales its receipt (the stage fails, by design: the … | M12 | unknown |
| L-examples3 | The README's self-trace section states its verdicts; `Tests/Engine.lean` … | M12 | unknown |
| L-examples4 | Each proof fact (P*) replays its statement fingerprint (`bash tools/statement.sh <Spec` … | M12 | unknown |
| L-examples5 | Probe `examples-stale-receipt` (a line planted in `Fvtrace/Proofs/Plan.lean`) … | M12 | unknown |
| L-fast1 | The binary answers through indexes + memos (`Answers.fast`, `Lookups.fast`, … | M3 | unknown |
| L-fast2 | Cost traps (each measured): a `def` that returns a closure after `let`s compiles to … | M3 | unknown |
| L-fast3 | Proof statements that a rewrite must match name pair members by projection (`fun x => …` … | M3 | unknown |
| L-fast4 | Evidence for a change here, in its commit body: `bash tools/compare.sh <binary before>` … | M9 | unknown |
| L-fast5 | Graders fail closed, since a grader that reads a failure as a pass hides a regression … | M9 | unknown |
| L-lean1 | Layout: `Fvtrace/Spec*` = the human-read layer: claims as `Prop`-valued `def`s (type … | M7 | unknown |
| L-lean2 | Style = `tools/lean-style.sh` (gate `lean-style`): tabs, trailing whitespace, lines … | M7 | unknown |
| L-lean3 | Trust regressions: `bash tools/gate-probe.sh trust` includes `trust-ctor` … | M7 | unknown |
| L-lean4 | `native_decide` adds a non-standard axiom → banned in proofs; `decide` / `simp` / `rfl` … | M2 | unknown |
| L-lean5 | Kernel code is total: structural or `termination_by` recursion. `partial` stays out of … | M2 | unknown |
| L-lean6 | `import Lean` (any `Lean.*`, incl. `Lean.Data.Json`) links all of `Lean` (118 MB); … | M7 | unknown |
| L-lean7 | Tests: `Tests/<Area>.lean` exposes `tests : TestM Unit`, wired into `Tests.pure` or … | M5 | unknown |
| L-lean8 | Lake target names with `-` are written `«fvtrace-tests»` wherever Lake parses a name … | M6 | unknown |
| L-lean9 | The C objects (`extern_lib fvtracec`) trace every header under `c/` beside their … | M1 | unknown |
| L-lean10 | `include_str` reads are invisible to Lake: every embedded file sits under an … | M5 | unknown |
| L-lean11 | Lean 4.37 `String` API: `trimAscii` (returns a `Slice`), `String.ofList` (not … | M4 | unknown |
| L-lean12 | Presence guards (does the trace, entry or destination exist) → `Store.pathPresent`: … | M5 | unknown |
| L-lean13 | Mutation credit (Lean ships no mutation tool) = `node tools/mutate.mjs <file.lean>` … | M7 | unknown |
| L-lean14 | Symbols (`CLAUDE.md` Authoring, MAIN ruling): a comment in shipped sources (`Fvtrace/`, … | T | unknown |
| L-ops1 | Env: Lean per `lean-toolchain` (elan, or a system Lean of that exact version on `PATH`; … | M7 | unknown |
| L-ops2 | Gate = `bash tools/gate.sh`: the ONE invocation; CI (`.github/workflows/gate.yml`) runs … | M7 | unknown |
| L-ops3 | Step ledger (`.agent/law/late.md` Gate) = `.gate/ledger.tsv` (gitignored; `GATE_LEDGER` … | M7 | unknown |
| L-ops4 | CI gate (`.agent/law/late.md` `CI gate`) = where the full gate runs while `main` CI is … | M7 | unknown |
| L-ops5 | Fresh host (gitignored paths start empty: a new clone, a remote runner): bootstrap in … | M7 | unknown |
| L-ops6 | Fast gate (iteration, never the claim) = `bash tools/fast-gate.sh [--e2e]`: `tools` … | M7 | unknown |
| L-ops7 | Probes = `bash tools/gate-probe.sh [probe…]` (default all; its `expect <name> <cause>` … | M7 | unknown |
| L-ops8 | Engine + GUI timing + parity (outside the gate: timing needs an idle host, parity an … | M9 | unknown |
| L-ops9 | CI workflows (triggers, jobs, pins, permissions, update automation, Lean install, … | M8 | unknown |
| L-ops10 | Commit body records the red witness for each new test: the mutated or unfixed revision … | M7 | unknown |
| L-release1 | `build.yml` (reusable) = every platform a release serves (linux x86_64 + arm64, macOS … | M8 | unknown |
| L-release2 | `release.yml`: tag `v<version>` → `build` → `publish` (the one job with write … | M8 | unknown |
| L-release3 | `tools/release.sh check DIR TARGET VERSION` = what a user's download must pass: digest, … | M8 | unknown |
| L-release4 | Notices: the binary statically links the Lean runtime + what the Lean toolchain links … | M8 | unknown |
| L-release5 | Reusable calls use GitHub's self-repository form `uses: $/.github/workflows/build.yml` … | M8 | unknown |
| L-release6 | Probe `release` (`bash tools/gate-probe.sh release`): a negative control (`package` on … | M8 | unknown |
| L-renovate1 | Gate `js-test` (`tests/renovate/`) holds what a static read decides: each custom … | M8 | unknown |
| L-renovate2 | Option validity = `bash tools/renovate.sh check`, recorded rc 0 in the commit body of … | M8 | unknown |
| L-renovate3 | What Renovate would propose (a packageRules change's effect) = `bash tools/renovate.sh` … | M8 | unknown |
| L-server1 | Routes = the embedded GUI files (`FvtraceWeb.files`, byte-equal to `web/`, every … | M4 | unknown |
| L-server2 | I/O: the digest cache is saved best effort (`Session.closeCache`: an entry that cannot … | M4 | unknown |
| L-server3 | Access, decided by the pure `Server.decide` before any I/O, in this order: the method … | M4 | unknown |
| L-server4 | Bind (`Cli.serveCmd`): loopback = one port on both `127.0.0.1` and `[::1]`, since … | M4 | unknown |
| L-server5 | Link = `http://fvtrace.localhost:<port>/#token=<token>` (`--host`: the address): the … | M4 | unknown |
| L-server6 | GUI (`web/app.js`, served mode): takes `token` from the address once, removes it before … | M4 | unknown |
| L-server7 | Every response the handler makes carries `fixedHeaders` (the framing 413 above is the … | M4 | unknown |
| L-server8 | The port (so the hosts) is known only after binding (`--port 0`), so `Server.Config` … | M4 | unknown |
| L-server9 | e2e (`tests/e2e/fvtrace-server.js`) runs the built binary: temp `FVTRACE_HOME` + … | M4 | unknown |
| L-testing1 | A predicate that a `Fvtrace/Proofs*` theorem proves needs no property test: the theorem … | M1 | unknown |
| L-testing2 | Fuzz targets = `FvtraceFuzz.lean` (dev-only lib; never in `fvtrace`): `json` … | M1 | unknown |
| L-testing3 | Property-test audit (each `kernel.md` predicate on tested code → its form) + mutation … | M13 | unknown |
| L-wasm1 | Pipeline: `lake build` → target `engine` (`lakefile.lean`) runs `fvtrace-wasm` … | M6 | unknown |
| L-wasm2 | Closure = `Init` + engine modules: `Fvtrace.Snapshot` + everything it imports stay off … | M6 | unknown |
| L-wasm3 | Pins = `tools/wasm.lock`, each fetched under a stall bound (curl `--connect-timeout 30` … | M6 | unknown |
| L-wasm4 | Runtime patches = `tools/wasm/lean-runtime.patch` alone (`git diff` against the pinned … | M6 | unknown |
| L-wasm5 | Allocator = Emscripten's mimalloc (`-sMALLOC=mimalloc`, link flag): the runtime's own … | M6 | unknown |
| L-wasm6 | Link contract (`FvtraceWasm/Binary.lean`): imports ⊆ the loader's WASI functions, … | M6 | unknown |
| L-wasm7 | Determinism: link order = runtime (CMake order) + sorted Init C + sorted app C + … | M6 | unknown |
| L-wasm8 | CI cache (`ci.md`): the entries of `.lake/build/wasm` minus `download/` (listed through … | M6 | unknown |
| L-wasm9 | Probes `wasm-manifest` (a planted libuv digest), `wasm-import` (a declared `env.probe` … | M6 | unknown |
| L-web1 | Display only: every verdict, ranking, plan + sentence on screen comes from the engine's … | M10 | unknown |
| L-web2 | The address hash holds the view. A linked `whatif` spec goes to the engine unparsed … | M10 | unknown |
| L-web3 | A record problem (the server cannot read the claims and facts: `no-trace` / … | M10 | unknown |
| L-web4 | Responsiveness (kernel.md U-*): the GUI reads one `web/lookups.js` index per adopted … | M10 | unknown |
| L-web5 | DOM built with `createElement` / `textContent` / `append`; HTML-string sinks … | M11 | unknown |
| L-web6 | No build step: ES modules typed by JSDoc, checked by `tsc -p web` (strict, … | M10 | unknown |
| L-web7 | Browser checks run in Playwright's bundled Chromium (it honors reduced-motion … | M10 | unknown |
| L-web8 | e2e limits are sized for a host loaded to about 2.6× its CPUs (measured there: … | M10 | unknown |
| L-web9 | Palette = the custom properties atop `web/style.css` (paper, panel, ink, conductor, … | M11 | unknown |
| L-web10 | Selectors are classes (stylelint: no IDs, specificity ≤ 0,2,1): IDs exist for JS … | M11 | unknown |
| L-web11 | Readable text stays selectable: no sentence, title or fact text inside a `<button>` (a … | M11 | unknown |
| L-web12 | `web/app.js` starts last (`readHash`, `wire`, `load` at the module's end): an exported … | M10 | unknown |
| L-web13 | `web/words.js` `verdicts` = the engine's `State.verdict`, one word per state … | M10 | unknown |
| L-web14 | Fonts vary by browser (the stack ends in `system-ui`, which resolves per system, e.g. … | M11 | unknown |
| L-web15 | UI floor checks (`.agent/law/design.md` quality floor; e2e `gui.spec.js`): every … | M11 | unknown |
| L-web16 | Tour (`web/tour.js`): a card never covers its step's spotlight — e2e walks every step … | M11 | unknown |

## B — baseline (MAIN): a red step or failed run = a finding

| id | asks | verdict |
|---|---|---|
| B1 | full gate at `3a01d43`: `main` CI `gate` (every shard + portability) + `codeql` green, no open code-scanning alert, no unclassified red; full gate on vflab | unknown |
| B2 | `bash tools/gate-probe.sh`: every probe fires its named cause | unknown |
| B3 | `lake build fvtrace && .lake/build/bin/fvtrace --help`, `lake test`, the three smoke probes | unknown |
| B4 | every `fvtrace` command by its documented invocation on both examples + a fresh project; exit codes + output vs README | unknown |
| B5 | `fvtrace serve` (+ `--token-file`, `--no-browser`): GUI, a what-if, details, tour, Diagrams \| Text; screenshots inspected, desktop + phone | unknown |
| B6 | exported page (`file://`): recorded view, a stacked what-if, details; a bundle served by a colleague's `serve` | unknown |
| B7 | dev tools driven: `fast-gate.sh`, `ci-gate.sh`, `compare.sh`, `release.sh package\|check`, `mutate.mjs --list`, `vendor-hacl.sh --verify`, `pin-wasm.sh` + `pin-tool.sh` re-pin = no diff, `renovate.sh`, `wasm-repro.sh`, `gate-ledger.sh summary`, `.agent/spec-lint` | unknown |
| B8 | `bash tools/scale.sh --assert` on the reference host (P-bound + U-time) | unknown |
| B9 | release workflow without a publish (`ci/release-*` dry run) + the re-check of `v0.1.0` | unknown |
| B10 | fuzz campaign (`fuzz.yml`'s latest runs + one at the closing commit's engine) | unknown |
| B11 | mutation credit: each tested file's last recorded campaign vs its changes since; a campaign over every uncredited change, each survivor ruled by a non-author | unknown |
| B12 | dead Lean code: constants of the project no binary's `main`, no Spec claim's proof + no test reaches (computed from the built environment) | unknown |

## T — `CLAUDE.md` + `.agent/law/` conformance (lens × clause that binds a tracked file; reviewer-22): tool-decidable → its gate check named + fired on a planted bad input; judgment → adjudicated over the files it binds

| id | clause | verdict |
|---|---|---|
| T1 | Execution: tools + env installed project-local; what the host must hold = `ops.md` Env | unknown |
| T2 | Execution: `.gitignore` current; a full gate + every `Artifacts` command leaves no untracked, unignored file | unknown |
| T3 | Execution: gate command + fast gate recorded in `.claude/rules/` | unknown |
| T4 | Authoring: agent-read text (comments, rules, contracts, `spec.md`, `deferred.md`, scripts' messages) dense + symbol-forward, one-token symbols (`→ = +`, never `⇒ ≥ ≈`); unhelpful, implicit, obsolete, redundant content out | unknown |
| T5 | Authoring: rules, facts + warnings plain, without provenance (dates, discovery events, origin stories) | unknown |
| T6 | Authoring: future-facing text states the desired action positively | unknown |
| T7 | Authoring: one scope per durable rule (nothing stated twice across `CLAUDE.md`, law, rules, `spec.md`, contracts); machine-bound facts in `CLAUDE.local.md` alone | unknown |
| T8 | Authoring: `.claude/rules/`: repo-wide law bare + small, area-bound law under `paths:`; each rule = live law + why; a multi-step recipe = a committed script the rule names; frontmatter quoted + parses; every glob matches a tracked file | unknown |
| T9 | Authoring: human-facing surfaces (README, SECURITY, `--help`, CLI messages, GUI copy, skill text a user reads) in ASD-STE100 register: short sentences, one idea, active voice, definite modality, full forms, fixed terminology; no filler | unknown |
| T10 | Engineering: comments = the why; code states the what | unknown |
| T11 | Session flow: `.agent/spec.md` shape (five sections, live lines alone, `Tasks` pointer last, `Phase` state); `spec-lint` fires | unknown |
| T12 | Session flow: `.agent/deferred.md` = one entry + acceptance check each, none stale; finished work in `.agent/archive/` | unknown |
| T13 | Session flow: template copies (`CLAUDE.md`, `.agent/law/`, `.claude/agents/`, `.agent/spec-lint`) byte-equal to the template; a departed clause = a keyed `.claude/rules/` ruling | unknown |
| T14 | `late.md` Gate: each step's wall-clock + verdict printed (a suite: its slowest tests) + appended to the ledger; full gate cost: a dominating step, campaign-tier work inside the per-commit gate | unknown |
| T15 | `late.md` Gate `CI gate` + usefulness: CI runs the full gate as a fan-out; each red classified; queued gate bugs fixed; long searches in scheduled CI | unknown |
| T16 | `late.md` Engineering: a deterministic check owns every rule a tool can decide; each purpose-built check ships its failing input + its firing recorded in a `paths:` rule | unknown |
| T17 | `late.md` Engineering: untrusted-input readers + memory-unsafe code each hold a coverage-guided fuzz target; the gate replays seeds + crashes; generator seeds fixed | unknown |
| T18 | `late.md` Engineering: tier declared per unit (`units.md`), evidence fits the tier; a gate behind a durable claim reruns from committed state; generated artifacts = one idempotent committed script each | unknown |
| T19 | `design.md` UI quality floor (responsive to mobile, visible keyboard focus, reduced motion, contrast, palette check, flat CSS specificity), each with a firing check | unknown |

## Security pointers (MAIN alone; a defect met on another lens)

| pointer | from | ruling |
|---|---|---|

## Findings

| id | cells | sev | `file:line` at `3a01d43` | finding | acceptance | status |
|---|---|---|---|---|---|---|
| H1 | M1 C S · M7 V | major | `c/fvtrace_digest.c:27,37,57` | the shim takes a world argument that Lean 4.37's generated C passes no value for (1/3/2 parameters vs 0/2/1): undefined behavior, no check compares C with Lean's C (r2-F1) | gate `c-abi` + probe `c_abi`; red: 3 conflicting types | fixed 5745e00 |
| H2 | M3 C F | major | `Fvtrace/Present.lean:21` | a conditional claim's sentence recurses once per premise: the page engine ends (`RangeError`) on 24,000 premises, native answers (r5-F1, r4-F2, r6-F4) | engine case "a claim on 24,000 premises" | open |
| H3 | M6 V L-wasm4 | major | `web/engine.js:81` | engine output without a line end is never reported, so the differential passes over it (r12-F12) | loader test + probe `engine-panic` (with + without a line end) | open |
| H4 | M6 C F | major | `web/app.js:663` | an older export's `#action=` link reads any empty what-if as "holds no such what-if": over Stop, an engine that cannot run, an action that raises nothing (r12-F5) | e2e export.spec "an older action link says why…" | open |
| H5 | M6 C V | minor | `tests/engine/cases.mjs:12` | the differential dies in a checkout whose path holds a space (r12-F7) | `fileURLToPath` | open |
| H6 | M6 K V S | minor | `tests/engine/engine.test.mjs:44` | the two differential tests duplicate their harness; actions compared with their what-if on the first four alone, contract says every one (r12-F3, r12-F4) | one test, every sampled action compared; contract names the large traces' sample | open |
| H7 | M6 S | minor | `.agent/contracts/kernel.md:151` | E-snap builder, E-state owner, E-build allocator + gzip, `tools/wasm-repro.sh:6` pins, `Fvtrace/Snapshot.lean:7` id say what the code does not (r12-F1, r12-F2, r21-F5, r21-F6, r21-F7) | texts | open |
| H8 | M6 C L-wasm7 | major | `FvtraceWasm/Build.lean:409` | the object cache key omits the generated `config.h`, `version.h`, `githash.h`: a changed header reuses every object (r12-F6) | header bytes in the key; planted `#error` | open |
| H9 | M6 M7 V L-ops6 | major | `tools/gate.sh:253` | `engine_key` omits the embedded block, the synthetic project + failed reads: the fast gate skips a red engine stage (r12-F10, r13-F13, r14-F13: `*.test.js`, seed; r14-F19: its probe passes a failing key) | probe `fast_engine` per input | open |
| H10 | M6 L-wasm8 | minor | `tools/gate.sh:411` | `provision` reads the callers' cache switch, not the composite's guard (r12-F8) | probe `provision` | open |
| H11 | M6 L-wasm6 | minor | `Tests/Wasm.lean:30` | the import oracle derives from the checker's own list (r12-F9) | an exact set compared with `web/engine.js` | open |
| H12 | M6 L-lean8 | minor | `.claude/rules/lean.md:22` | `lake build` takes a bare target name, the rule says it needs `«…»` (r12-F11) | rule text | open |
| H13 | M1 V · M7 V L-ops2 | major | `Tests/Harness.lean:84` | an inherited `FVTRACE_TEST_AREAS` narrows or empties both Lean suites, rc 0 (r2-F2, r13-F1, r14-F3) | gate stages ignore the filter; an empty selection fails; probe | open |
| H14 | M1 V L-testing2 | minor | `FvtraceFuzz.lean:78` | the decode replay checks a stable re-encoding, not `decode (encode t) = t` (r2-F3) | planted lossy encoder → nonzero | open |
| H15 | M1 S | minor | `Fvtrace/Decode.lean:83` | text + id messages (`Decode`, `Cli:606`, the skill) disagree with what is accepted: spaces alone, line feed, ASCII (r2-F4) | messages + tests | open |
| H16 | M1 C | minor | `Fvtrace/Decode.lean:304` | a `between` of another length hides its items' errors (r2-F5) | Tests/Decode case | open |
| H17 | M1 S | minor | `.agent/contracts/kernel.md:7` | D-json lists an unreachable token error for invalid UTF-8 (r2-F6, r21-F12) | text | open |
| H18 | M1 V L-testing1 | minor | `Tests/Decode.lean:149` | the field properties compare Lean with Lean, never with the schema's patterns (r2-F7) | generated values through the published patterns | open |
| H19 | M1 C | minor | `tools/fuzz.sh:52` | the campaign build's object cache ignores headers + compiler (r2-F8) | rebuild on a changed header | open |
| H20 | M1 K | minor | `schema/trace.schema.json:251` | `success` + `failure` repeat one map shape (r2-F9) | one `$defs/outcome` | open |
| H21 | M1 M6 S | minor | `FvtraceFuzz.lean:115` | who splits at the NUL + where the bridge runs (`c/page_engine.c:1`) misstated (r2-F10) | texts | open |
| H22 | M1 M7 V | minor | `.github/workflows/fuzz.yml:29` | no check holds the campaign targets to the replay's (r2-F11, r22-F11) | `fanout` + probe | open |
| H23 | M2 M3 K | minor | `Fvtrace/Proofs/Plan.lean:566` | proof blocks repeated: need subjects, fact ids, derive/delta, zero shift, raised (r3-F1, r4-F1, r5-F5, r6-F7) | one lemma each; trust green | open |
| H24 | M2 C S F | minor | `Fvtrace/Check.lean:197` | WF-route repairs that the checker refuses: a sole success entry left out; a verified status on a route that allows none (r3-F2, r4-F4) | Tests/Check | open |
| H25 | M2 C | minor | `Fvtrace/Check.lean:199` | a repeated id explains the second record by its own source though the first decides (r3-F3, r4-F5) | Tests/Check | open |
| H26 | M2 M5 M10 S F | major | `Fvtrace/Cli.lean:864` | the plan tells the user to get "a ruling" for facts that must be verified (CLI + `web/panels.js:321`) (r3-F4, r4-F10, MAIN) | route-aware hint, CLI + e2e tests | open |
| H27 | M2 M5 M10 C F | major | `Fvtrace/Cli.lean:821` | "Runs after" lists the closure: a creator with a prerequisite reads as a cycle (CLI + `web/panels.js:476`) (also README.md:161) (r3-F5, r4-F3) | order constraints alone; CLI + e2e tests | open |
| H28 | M2 V | minor | `Tests/Engine.lean:92` | three regression rows never reach their case (r3-F6, r4-F8) | fixtures that do | open |
| H29 | M2 S V | minor | `.agent/contracts/units.md:293` | the audit credits the what-if parser with a property that skips the parser (r3-F7, r4-F7, r6-F1, r21-F10: + Decode, receipt fields, V-complete, server rows of the audit, r7-F8, r7-F12, r8-F2: receipt source rewording, unreadable artifact) | a generated parser property | open |
| H30 | M2 L-lean4 | minor | `TrustMain.lean:132` | `native_decide` in a proof outside every claim passes (r3-F8, r4-F9) | audit over every proof; probe | open |
| H31 | M3 S K | minor | `Fvtrace/Answers/Delta.lean:181` | repeated scans: active conflicts counted per node, subjects array per question (`Cli.lean:696`), two index sets + need/relevance passes per scenario (r5-F2, r5-F3, r5-F4, r6-F5, r6-F6) | instruction counts; contract text | open |
| H32 | M3 V S L-fast1 | minor | `Tests/Scale.lean:123` | three scale assertions weaker than their labels; P-evidence credits Tests/Scale with the page engine's depth; `fast.md` misses `Model.lean` + `Proofs/Singleton.lean` (r5-F6, r5-F7, r5-F8, r6-F2, r6-F3, r6-F8: `fast.md:44` states a rewrite miss that does not happen) | stronger asserts, texts, globs | open |
| H33 | M7 C V L-ops2 | major | `tools/gate.sh:539` | a shard name with a line feed runs no stage, rc 0 (r13-F2, r14-F4) | probe | open |
| H34 | M7 C L-ops3 | minor | `tools/gate-ledger.sh:24` | an unreadable ledger reads clean; a same-second red is classified oldest first (r13-F3, r13-F4, r14-F7) | probe `ledger` | open |
| H35 | M7 C V L-ops4 | major | `tools/ci-gate.sh:53` | green without the workflow the branch name starts, or with a required job skipped (r13-F5, r13-F6, r14-F6, r22-F10: the rerun is asked for before the red is recorded + classified) | probe `ci_gate` | open |
| H36 | M7 V | major | `tools/gate.sh:228` | `node_tests` passes a suite whose tests are all skipped (r13-F7, r14-F16; an inherited `NODE_OPTIONS` filter) | probe | open |
| H37 | M7 S V | minor | `tests/skill/frontmatter.test.mjs:31` | a control character in the frontmatter passes (r13-F8, r14-F11; mapping keys read as non-strings) | example | open |
| H38 | M7 V L-lean13 | major | `tools/mutate.mjs:107` | the mutation tool misses `n+1`, hex literals, and mutates string text inside `s!` (r13-F9, r14-F17) | probe `mutate`; credit reassessed | open |
| H39 | M7 V L-lean1 L-lean2 | major | `tools/lean-style.sh:30` | layout + claim audit miss legal spellings: spaces after `import`, attributes before `theorem`, private or `_` claims; the standalone audit reads stale builds (r13-F10, r13-F11, r13-F24, r14-F9, r14-F18; `Spec/` files no import reaches: r14-F21) | trust audit reads the environment; probes | open |
| H40 | M7 V | major | `tools/gate.sh:359` | `fanout` never reads the `SHARD` binding (r13-F12, r22, r14-F5, r22-F11) | probe `fanout` | open |
| H41 | M7 V | minor | `tools/meta-lint.mjs:73` | a missing root file in Artifacts passes (r13-F14, r14-F10; a deferred item at byte 0: r14-F20, r22-F7: a BOM or CRLF skips the frontmatter check, an empty `Acceptance:` passes) | probe `meta_lint` | open |
| H42 | M7 V L-ops7 | major | `tools/gate-probe.sh:370` | `fetch_retry` accepts a downloader that downloads nothing; a target that cannot be removed reads restored (r13-F15, r13-F19) | probes | open |
| H43 | M7 S | minor | `tools/trust.sh:7` | stale comments: a fresh checkout replays; two accepted linker warnings (r13-F16, r12 register, r14-F1, r21-F2: `Spec/Version.lean:9`, r21-F13: G12 + G13 unnamed in `Spec/Engine.lean:5`, `units.md:328`, r21-F17: `Spec/Fast.lean:28`, r7-F2, r8-F3: `Server.lean:15,63`, `Evaluate.lean:71`) | texts | open |
| H44 | M7 V F | major | `tools/trust.sh:50` | a self-trace without replays passes (r13-F17) | every proof fact replays; probe | open |
| H45 | M7 C V | major | `tools/gate.sh:470` | `filler` + `leftovers` read a failed git as clean (r13-F18, r14-F14: `filler` reads the index alone) | probe | open |
| H46 | M7 K | minor | `TrustMain.lean:136` | one closure walk written three times (r13-F20, r14-F23) | one function | open |
| H47 | M7 L-ops10 | minor | `tools/gate-probe.sh:520` | probe `trust-ctoridx-pair` has no recorded witness (r13-F21) | units.md witness | open |
| H48 | M7 C | major | `tools/pin-tool.sh:24` | a release with a platform twice + one missing pins (r13-F22) | exact platform set | open |
| H49 | M7 V | major | `tools/gate.sh:273` | `js-lint` skips `tests/skill/` (6 errors) (r13-F23, r14 register) | folders = js-test's | open |
| H50 | M9 V · B2 | minor | `tools/gate-probe.sh (probe `scale-pass`)` | the negative control grades real wall times at n = 2, 4: at load 31–37 on vflab "4 bound(s) exceeded" with no plant (B2: 183 of 184 probes passed) | the control passes under load; every breach still fires | open |
| H51 | M2 C S | minor | `Fvtrace/Check.lean:265` | a path with a `.` segment is said to leave the project folder (r4-F6) | message names the rule; Tests/Check | open |
| H52 | M7 C V | major | `tools/trust.sh:20` | `replay_policy` accepts any nonzero `lake check` rc (a signal too) once an optional kernel declines (r14-F8) | probe `replay_policy` with rc 137 | open |
| H53 | M7 C L-ops1 | major | `tools/install-lean.sh:19` | a bounded install attempt ends its shell, not the download it started, so two attempts write one file (r14-F12) | probe `install` with a child writer | open |
| H54 | M7 K | minor | `tests/skill/frontmatter.test.mjs:31` | two exports without an importer (+ `kindTag`, `web/panels.js`: B12) (r14-F2) | not exported | open |
| H55 | M7 L-ops10 | minor | `tools/gate-probe.sh:123` | the Lake cache probes (bf87c94) carry no recorded witness (r14-F15) | units.md witness | open |
| H56 | M7 C | minor | `tools/gate.sh:483` | a script with a non-ASCII name fails `shell` (quoted git output; same idiom in `lean-style`, `prettier_files`) (r14-F22) | NUL-separated lists | open |
| H57 | M7 V L-ops1 | minor | `tools/gate.sh:228` | no local check holds Node to `.node-version` (r14-F24) | the Node stages refuse another version; probe | open |
| H58 | M7 C | minor | `tools/fetch-tools.sh:50` | a name no pin has passes beside one that has (r14-F25) | rc 1 naming it | open |
| H59 | T4 T5 T11 | minor | `.agent/spec.md:25` | live text carries superseded prose + origin stories: spec Decisions, Tests/Notices:556, Tests/CliStore:461, tools/install-lean.sh:5, tools/gate-probe.sh:367 (r22-F1) | texts | open |
| H60 | T7 | minor | `.agent/deferred.md:9` | the clamp row repeats this machine's runbook (r22-F2) | trigger + acceptance + pointer to `CLAUDE.local.md` | open |
| H61 | T9 M12 | minor | `README.md:142` | "opens in any browser … and computes what-ifs there": a browser without WebAssembly shows the recorded view alone (+ `Fvtrace/Cli.lean:98`) (r22-F4) | texts | open |
| H62 | T1 L-ops1 | minor | `tools/bootstrap.sh:23` | Playwright's Chromium installs into the user's cache, a template clause says project-local (r22-F5) | keyed ruling in ops.md | open |
| H63 | T3 T4 T18 L-lean14 | minor | `tools/meta-lint.mjs:20` | decidable law without a check: a rule naming a missing tool, multi-token signs in agent prose, an empty tier cell (r22-F6) | probe `meta_lint` | open |
| H64 | T8 | minor | `.claude/rules/ops.md:4` | probe records of `meta-lint`, `gate-ledger`, `mutate`, `fast-gate` sit in no `paths:` rule (r22-F8) | — | ruled: `ops.md` is bare, so it reaches every context that touches these files |
| H65 | T14 | minor | `playwright.config.mjs:16` | the e2e suite never names its slowest tests (r22-F9) | reporter + example | open |
| H66 | T17 | minor | `tools/fuzz.sh:37` | no fuzz target reaches `Replay` (command output), `Server` or the build's wasm reader (r22-F12) | target or scope ruling in testing.md | open |
| H67 | T17 | minor | `FvtraceFuzz.lean:125` | the replay of `tests/fuzz/page` never enters the C bridge the campaign drives (r22-F13) | the engine stage replays the page corpus | open |
| H68 | T19 M10 V | minor | `tests/e2e/gui.spec.js:104` | the focus check accepts a transparent ring (r22-F14); the ring on a claim's id badge cuts through the badge (MAIN, B5) | test + e2e case; screenshot | open |
| H69 | M3 M5 K L-fast2 | minor | `Fvtrace/Cli.lean:766` | `gaps` rebuilds a claim's gaps + state for each fact that needs it: n lines cost n scans of n needs (r6-F10) | each claim's gaps read once: query counter 1 | open |
| H70 | M13 S | minor | `.agent/contracts/kernel.md:3` | contract text behind the code: Lean 4.35 (MAIN, r21-F1), display reasons `outside` + `not a file` (:53, r21-F3), compare.sh's pairs (:127, r21-F4), P-plan-local's cases (:144, r21-F8, r6-F9), G1b's membership (:174, r21-F9), `pin --replay` writes only a changed trace (:62, r21-F14), P-shell's page entry + the action oracle (:141, :121, r21-F15), "no interrupt" (:133, r21-F16) | texts | open |
| H71 | M13 S | minor | `.agent/spec.md:53` | a ruled label row that carries the verdict symbol also says "no verdict symbol in the head" (r21-F16) | text: no separate symbol outside the chip | open |
| H72 | M13 L-testing3 | minor | `tools/meta-lint.mjs:69` | `units.md` can lose the property-test audit + mutation credit sections unseen (r21-F11) | probe `meta_lint` | open |
| H73 | M4 K | minor | `Tests/Server.lean:32` | a problem decoder twice, one 421 check twice, one cache-miss arm twice (`Server.lean:176`), experiment lists built twice for a batch (`Evaluate.lean:301`) (r7-F1, r7-F14, r8-F1) | one each | open |
| H74 | M4 M5 C | major | `Fvtrace/Session.lean:37` | a trace named at the project's own `cache.json` or `replays.log` is overwritten or appended to (r7-F3) | refused before any write; Tests/CliStore | open |
| H75 | M4 C F | major | `Fvtrace/Cli.lean:255` | an append after a log line without a line end joins two events, both unreadable (r7-F4, r8-F4) | Tests/Notices case | open |
| H76 | M4 S | minor | `Fvtrace/Cli.lean:360` | "running …" reaches a file only after the replay ran (r7-F5) | flush; Tests | open |
| H77 | M4 C | minor | `Fvtrace/Server.lean:194` | a refused action answers 400 to a request that names another view, V-serve says 409 (r7-F6, r8-F5) | Tests/Server | open |
| H78 | M4 C F | major | `Fvtrace/Cli.lean:1169` | `--host 0:0:0:0:0:0:0:1` prints a link whose `Host` the server refuses (r7-F7) | the address as browsers write it; Tests | open |
| H79 | M4 S | minor | `.claude/rules/lean.md:26` | an artifact whose metadata reads but whose bytes do not = an I/O error (rc 2), the rule says stale (r7-F8, r8-F6) | rule + contract text; a test | open |
| H80 | M4 V | minor | `Tests/Notices.lean:120` | the notice round trip, the batch payload, a notice-only or evidence-only edit + a reuse's source reach no oracle (r7-F9, F10, F11, F12, r8-F12) | each planted mutant killed | open |
| H81 | M4 S | minor | `.agent/contracts/kernel.md:64` | "argv + stderr tails live here alone" vs the trace's `replay.command`; `units.md:53,289` (r7-F13) | texts | open |
| H82 | M4 V L-server7 | minor | `Fvtrace/Server.lean:64` | no check holds the handler's response headers (r7-F15, r8-F11) | e2e access.spec | open |
| H83 | M4 V L-server9 | minor | `tests/e2e/fvtrace-server.js:31` | no check holds the e2e server's cleanup (r7-F16) | a lifecycle check that fires | open |
| H84 | M4 C | minor | `Fvtrace/Cli.lean:522` | `verify --log --json` names a linked log by its alias (r8-F7) | real path; Tests | open |
| H85 | M4 M10 C F | major | `web/app.js:671` | a card kept across a what-if never asks again for the exclusions it names (r8-F8) | e2e | open |
| H86 | M4 M10 C F | major | `web/app.js:679` | a 409 view on a card's request, or a what-if refused after an edit, leaves the old view on screen (r8-F9) | e2e | open |
| H87 | M4 L-lean11 | minor | `.claude/rules/lean.md:25` | `given` is no keyword in Lean 4.37 (r8-F10) | text | open |
| H88 | M4 C F | major | `Fvtrace/Receipt.lean:74` | a project at `/` reads every artifact as outside: a wrong verdict (r8-F13) | Tests/Receipt | open |
