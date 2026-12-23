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
