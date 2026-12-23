# reviewer-20 — M12 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| K | pass | All module files, commandUsage + sharedText; no dead help groups or unused fixtures. Skill example = synthetic with two statuses reset to open and digest fields removed (unverified draft); fixture traces feed CLI, field and snapshot tests. Two proof stubs are expressly illustrative. |
| S | reviewer-20-F1, reviewer-20-F2, reviewer-20-F3, reviewer-20-F4, reviewer-20-F5, reviewer-20-F6, reviewer-20-F7, reviewer-20-F10, reviewer-20-F11, reviewer-20-F12, reviewer-20-F13, reviewer-20-F14 | README + all --help blocks vs CLI, release, server, web, engine, proof and gate sources; SECURITY factual text; checked every Skill file, both fixtures, both traces and their support. See scope below. |
| L-examples1 | reviewer-20-F8 | Both strict checks rc 0. All 59 self-trace file references match 22 distinct files; only 19 verified facts checked by --strict. Tested I2/T1/T2 evade that gate. |
| L-examples2 | reviewer-20-F8 | Proof edit detected; tested evidence edit missed although `pin` changes T2. Also see paths on the rule. |
| L-examples3 | pass | README:330–334 7/2, `Tests/Engine.lean:470–479` pins the nine ids; `tools/gate.sh:187–221` compares the counts and total, `examples-readme-count` + `examples-readme-verdict` both fired rc 1. |
| L-examples4 | reviewer-20-F9 | P1–P12 each declared the right statement and replayed successfully. Removing all replays still passes the stage functions. |
| L-examples5 | pass | `bash tools/gate-probe.sh examples` rc 0: `examples-stale-receipt` fired (rc=1) for P6 after a line in `Fvtrace/Proofs/Plan.lean`; both README probes also fired. |
| F: Examples | reviewer-20-F3 | All nine self claims mapped to P1–P12, I2, T1/T2 and E1–E9; 7 Fully supported, C2/C7 Pending. Synthetic C1 Conditional, C2/C3 Pending, E1 + E4 → Conditional C2, M1 → C3 alone. Counting method needs the design premise. |
| F: Agent instructions | reviewer-20-F3, reviewer-20-F7, reviewer-20-F10, reviewer-20-F11, reviewer-20-F13 | Installed to scratch; compared all five embedded files + `skills show`; starter, draft, pin, review, replay, export and details tried. Verified the Lean examples and found a same-output change. |
| F: `Intent` | reviewer-20-F3, reviewer-20-F7, reviewer-20-F10, reviewer-20-F11, reviewer-20-F14 | CLI shows claims, overlooked C7, open needs, blockers, alternatives and what-ifs. Agent hand-off and local GUI exist. The inference and verification scope errors risk overstating support. |

## Findings

### Reproduction setup

Each command below runs in its own shell from the frozen tree on the build host via the brief’s `vf.sh reviewer-20` wrapper. Use this prologue for each; capture each named rc before the next command. No full gate run is implied.

```bash
tmp=$(mktemp -d) || exit 1
trap 'rm -rf -- "$tmp"' EXIT
export PATH="$PWD/.lake/build/bin:$PATH" FVTRACE_HOME="$tmp/data"
```

### reviewer-20-F1

minor · `README.md:380` — `It grades seven trace shapes.` contradicts P-bound (`.agent/contracts/kernel.md:132`) and `tools/scale.sh:55,230`: `wide deep experiments exclusions outcomes prereqs whatif reuses` = eight. Earlier seven-shape review (review-implement-whatifs G1) predates `1fa9643`, which added `reuses`. Lines 381–383 also read as single-run cutoffs, but `tools/scale.sh:36,84–95,310,326–334` grades the fastest of three successful samples, retaining failures. Fix: state eight shapes and the timing selection rule.

### reviewer-20-F2

minor · `README.md:341–343` — `prints every definition that the theorem's statement uses.` `tools/statement.sh:7–8` passes the Spec name to `fvtrace-trust --statement`; `TrustMain.lean:103–109,230–240` excludes modules under the toolchain sysroot from the walk and the printout. For example, `Fvtrace/Spec/Fast.lean:31` uses `List.foldr`, a core definition. `kernel.md:67` explicitly says `core excluded`. Fix: qualify this as the non-core definitions and the Lean version, not a fingerprint of all definitions.

### reviewer-20-F3

major · `examples/synthetic/trace.json:72,111,178,226` and `skill/fvtrace/assets/example.trace.json:70,107,174,222` — `at random, before anything was known` (R1) does not imply `counting every possible split gives the chance` (E1/EN2). This is an assumption missing from the illustrative inference, not an objection to the openly labelled placeholder proofs. Decisions Examples + GUI (Example wording) + Intent: only say what can be verified. Counterexample to the stated method: split eight samples into two groups of four before measuring. Treat the first four or last four with probability 1/4 each; choose each of the other 68 sets with probability 1/136. Probabilities sum to 1; each sample has chance 1/2 by complement symmetry. Under no treatment effect or interference, take levels 1,1,1,1,0,0,0,0. A recorded draw treating the first four reproduces the groups. The maximum positive difference 1 occurs in 1 of 70 possible splits (<1/20), but with probability 1/4 (>1/20); even a two-sided count gives 2/70 vs 1/2. No biological model is needed to see the error. Preserve the ruled C2 and specify fixed group sizes and equal chance for every split of those sizes in R1 and the counting rule (or weight by the assignment law).

### reviewer-20-F4

minor · `README.md:241–244` — `~/.local/share/fvtrace` on Linux is only the fallback, not the location whenever FVTRACE_HOME is unset. `Fvtrace/Store.lean:53–55,66–70` selects an absolute `XDG_DATA_HOME` before that path and appends `fvtrace`. `tests/cli/smoke.sh:53–56` pins both branches. Fix: state that precedence for people finding or moving their traces.

### reviewer-20-F5

minor · `Fvtrace/Cli.lean:117,954` — `skills install [--agent claude|agents] [--dir DIR]` advertises two separately optional flags but `skillsCmd:939–943` requires a choice. `fvtrace skills install --agent claude --dir "$tmp/both"` on the frozen binary → rc 2 `fvtrace: give --agent or --dir, not both`, likewise `agents`; the error points back to that synopsis. Also `fvtrace claims --question Q1 --json` on the synthetic project is refused at line 717 yet the shared paragraph (:144–145) says `claims` accepts `--json` beside `claims [--question Q]` (:69). Fix both synopses to show the alternatives; keep the intended refusals (`Tests/CliStore.lean:63–66`).

### reviewer-20-F6

minor · `README.md:206–208` — ``If `pin --replay` never recorded the output of a command,`` … `It writes no notice.` `Fvtrace/Cli.lean:61–62`: `record fails the replay. It leaves no notice.` Only exit **0** without a digest keeps the previous notice. Other failures set one (`Fvtrace/Replay.lean:129–153`, kernel.md Replay Notice). Previous review F57 fixed the missing-digest case; new witness: `jq '.facts[0].evidence.replay.command=["false"]' examples/synthetic/trace.json >"$tmp/t"; fvtrace verify --run --trace "$tmp/t" --project examples/synthetic/project; jq -c '.facts[0].evidence.replay' "$tmp/t"` → verify rc 1 `O1: failed (exit 1)` and `{"command":["false"],"failed":{"date":"2026-12-23","reason":"exit 1"}}`. `true` instead → rc 1 `(output not pinned)`, no notice, `check --strict` rc 0. So `a failed replay also fails` (README:132, Cli:46–47) should say a recorded failure notice; make the missing-output exception depend on exit 0.

### reviewer-20-F7

major · `README.md:315` — `holds only when every fact is verified with current evidence.` The claimed Lean guarantee needs the **recorded** view (G1, `Fvtrace/Spec/Engine.lean:15–21`, empty overrides); even then it proves the receipt flag, not file I/O. See also the unrestricted verdict table at README:19 and `skill/fvtrace/references/stance.md:28` (`is verified with a current receipt.`). `fvtrace claims --trace examples/synthetic/trace.json --project examples/synthetic/project --whatif M1=checked` → `C3 Fully supported [what-if, draft, if Collect a new cohort runs]`; M1 is open with no evidence (trace:117–124). This verdict is correct per S-override; it is not proof of a receipt. Fix the guarantee and both tables: recorded verdicts rely on current receipt checks; a what-if can suppose verification without them.

### reviewer-20-F8

blocker · `.claude/rules/examples.md:16` — `Editing a file the self-trace names stales its receipt` and the rule promises a failing stage. `tools/gate.sh:211–221` delegates to `check --strict`, which correctly ignores unverified records (`Fvtrace/Receipt.lean:132–142`). The examples gate is thus falsely green on edits to any artifact held only by tested I2, T1 or T2. Prior review L-ex2 passed; new negative control edits a **tested** fact’s pinned test, not P6.

```bash
source tools/gate.sh
mkdir "$tmp/copy"; cp -R README.md examples "$tmp/copy/"
jq -r '.facts[].evidence.artifacts[]?.path' examples/fvtrace/trace.json | sort -u | while read -r p; do cp --parents "$p" "$tmp/copy/"; done
ln -s "$PWD/.lake" "$tmp/copy/.lake"
cd "$tmp/copy"
examples || exit 1
printf "\n-- planted\n" >> Tests/Receipt.lean
rc=0; examples || rc=$?; echo "tested-edit examples rc=$rc"
fvtrace pin --trace examples/fvtrace/trace.json --project .
diff -u "$root/examples/fvtrace/trace.json" examples/fvtrace/trace.json || :
[ "$rc" = 1 ] || { echo "FAIL: stale tested pin went green"; exit 1; }
```

Observed baseline 0, `tested-edit examples rc=0`, `FAIL: stale tested pin went green` (expected 1), diff at `examples/fvtrace/trace.json:493`: T2 sha256 `d6ea5acd…` → `5ee26e8a…`. Positive control appending the same line to `Fvtrace/Proofs/Plan.lean` instead: rc 1 `receipt P6: stale (changed Fvtrace/Proofs/Plan.lean)`; P7 and E5 stale too. Fix: re-pin a disposable copy and compare against the committed example, with this extra negative control; keep general receipt semantics. The rule’s paths also omit all three T2 files (`Fvtrace/Receipt.lean`, `Fvtrace/Receipt/Basic.lean`, `Tests/Receipt.lean`).

### reviewer-20-F9

blocker · `.claude/rules/examples.md:18` — `Each proof fact (P*) replays its statement fingerprint` (also kernel.md:67, README:341). `tools/trust.sh:50–59` calls `verify --run`, which rightly succeeds when `Replay.targets` is empty (`Fvtrace/Replay.lean:15`, `Fvtrace/Cli.lean:553–555,598`). Nothing checks the **presence** of the required commands. Prior L-ex4 passed; new plant = delete only the replay records. The trust key changes, but a rerun also passes the statement stage.

```bash
source tools/trust.sh
source tools/gate.sh
mkdir "$tmp/copy"; cp -R README.md examples "$tmp/copy/"
jq -r '.facts[].evidence.artifacts[]?.path' examples/fvtrace/trace.json | sort -u | while read -r p; do cp --parents "$p" "$tmp/copy/"; done
ln -s "$PWD/.lake" "$tmp/copy/.lake"
cd "$tmp/copy"
jq 'del(.facts[].evidence.replay)' "$root/examples/fvtrace/trace.json" >examples/fvtrace/trace.json
a=0; b=0; examples || a=$?; statements || b=$?
echo "missing-replays examples rc=$a, statements rc=$b"
(( a || b )) || { echo "FAIL: no P* replays and both stages green"; exit 1; }
```

Observed `No fact or exclusion declares a replay command.`, `missing-replays examples rc=0, statements rc=0`, `FAIL: no P* replays and both stages green`; expected a failing step. Unmodified control `fvtrace verify --run` on a copy: `12 of 12 replay(s) passed.` Test covers both relevant stage functions, not a modified full gate. Fix: check every P* for the exact `bash tools/statement.sh` + its own statement and a pinned output, and probe a deletion or substitution.

### reviewer-20-F10

minor · `skill/fvtrace/references/stance.md:33` — `keeps the claim at Pending verification.` G5 and `Fvtrace/Spec/Engine.lean:49–53` give a ceiling, not a fixed outcome; S-state still puts a violated need first. `jq '(.facts[] | select(.id=="EN2").route)="human-ruling" | del(.experiments[0].success.EN2)' examples/synthetic/trace.json >"$tmp/t"; fvtrace claims --trace "$tmp/t" --project examples/synthetic/project --whatif O2=violated` → `C2 Claim not possible [what-if, draft]` on a valid trace. Fix: “at best” as in README:29–30.

### reviewer-20-F11

major · `skill/fvtrace/references/faithfulness.md:162–175` — ``change to one of them makes `fvtrace verify --run` fail.`` The example prints all analysis definitions but `#check` and `#print` are presentation, not injective statement encodings. Lean can omit the types of overloaded operations. This matters for the very conventions the Skill tells the reader to check. New counterexample beyond the units.md:249 check of a changed definition value:

```bash
recipe=$(sed -n '167p' skill/fvtrace/references/faithfulness.md)
mkdir -p "$tmp/test/MyAnalysis"
cp lean-toolchain "$tmp/test/"
jq --argjson cmd "$recipe" '.facts[0].evidence.replay.command=$cmd' skill/fvtrace/assets/example.trace.json >"$tmp/demo.json"
cp -R examples/synthetic/project/proofs "$tmp/test/"
(
 cd "$tmp/test"
 printf '%s\n' 'name = "test"' '[[lean_lib]]' 'name = "MyAnalysis"' >lakefile.toml
 for ty in Nat Int; do
  printf '%s\n' 'namespace MyAnalysis' 'def meanLevel : Nat := (1+2+3)/3' "theorem mean_rise : meanLevel = 2 ∧ (3 : $ty) / 2 = 1 := by decide" 'end MyAnalysis' >MyAnalysis/Result.lean
  if [ "$ty" = Nat ]; then
    fvtrace pin --replay --trace ../demo.json
    jq -r '.facts[0].evidence.replay.output' ../demo.json
  else
    if fvtrace verify --run --trace ../demo.json; then echo 'FAIL: changed theorem still passed'; exit 1; fi
  fi
 done
)
```

Actual pin rc 0, verify rc 0 `O1: passed` / `1 of 1 replay(s) passed.`; assertion `FAIL: changed theorem still passed` rc 1. Running both recipes directly under Lean 4.37.0 confirms both builds exit 0, both say `MyAnalysis.mean_rise : MyAnalysis.meanLevel = 2 ∧ 3 / 2 = 1`, both stdout hashes = `632ff0b0fb35b8f35f06f6b72de83b942bf8364c14e797e3870022b049051820`, `cmp` reports identical. The conjunct changed from Nat to Int. `Fvtrace/Replay.lean:115–125` detects no difference in two successful commands with those bytes. Fix the claim: replay detects **changed output**; suggest inspecting fully explicit terms where notation hides the intended domain.

### reviewer-20-F12

minor · `README.md:107–110` — `Each claim shows a plain headline.` and the instruction to open **Show the exact statement** and expect a reason assume optional `headline` and `why` are present. In `examples/fvtrace/trace.json` 0 of 9 claims have a headline and 0 of 24 facts have `why`; `web/circuit.js:122,129,253` falls back to `text`, returns no such control if the headline is missing or identical, and omits missing reasons. Fix: describe the fallback and when the control and reason appear.

### reviewer-20-F13

minor · `skill/fvtrace/SKILL.md:32` — ``Give it that `result` fact as its one need.`` is immediately followed by ``Keep it `open` until a proof covers the claim's exact wording. Then record `proved`.`` That step gives the wrong instruction for a restated result on the runtime-checker route; even if “it” was meant to refer back to an entailment, this claim has none. In the supplied example, C3 restates M1 and E3 sets M1 **checked**, not proved (`examples/synthetic/trace.json:117–122,157–168,197–199`). Isolate the status in an existing subject: `jq '.facts[0].status="proved"' tests/fixtures/restates.trace.json >"$tmp/t"; fvtrace check --trace "$tmp/t" --project examples/synthetic/project` → rc 1 `error WF-route /facts/0/status: proved exceeds route runtime-checker`; before the edit, valid, rc 0 (fixture receipt deliberately stale). Fix: put the reasoning instructions before the exception; a restated result takes the evidence-supported status in step 5. Qualify `one per claim, only as its` in `references/trace-format.md:23` as line 28 does.

### reviewer-20-F14

major · `README.md:194–196` — `a build that prints the statement that a proof covers:` followed by `"replay": {"command": ["lake",` … `"build"]}` suggests pinning **all** of Lake’s normal output. This is not stable between builds of unchanged source. Kernel.md Replay hashes stdout; the program is correctly comparing the wrong bytes for this example. New witness, two fresh projects, same result:

```bash
cp -r examples/synthetic/project "$tmp/lake"
cp lean-toolchain "$tmp/lake/"
printf '%s\n' 'name = "example"' 'defaultTargets = ["proofs"]' '[[lean_lib]]' 'name = "proofs"' > "$tmp/lake/lakefile.toml"
printf '%s\n' 'import proofs.Contrast' 'import proofs.Randomization' '#check @contrast_correct' > "$tmp/lake/proofs.lean"
jq '.facts[0].evidence.replay.command=["lake","build"]' examples/synthetic/trace.json > "$tmp/laket"
(
 cd "$tmp/lake"
 fvtrace pin --replay --trace ../laket || exit 2
 if ! fvtrace verify --run --trace ../laket; then echo 'FAIL: no project source changed'; exit 1; fi
)
```

`O1: output pinned` rc 0; immediate verify rc 1 `O1: failed (output changed)` / `0 of 1 replay(s) passed.` / `FAIL: no project source changed`. Replacing the two fvtrace calls with `lake build >../cold; lake build >../warm; diff -u ../cold ../warm` gives `-ℹ [7/9] Built proofs (260ms)` vs `+ℹ [7/9] Replayed proofs` with the same `info: proofs.lean:3:0: contrast_correct : True` line. Fix the example: use a script that sends build diagnostics to stderr and emits only stable statement data, as `tools/statement.sh:7–8` does.

## Register

- `tests/fixtures/synthetic.trace.json:6` says “exercising every trace feature”; it is an internal subset fixture (e.g. no restates, review or replay), not the public example. Keep its purpose distinct from the separate restates fixture.
- `skill/fvtrace/SKILL.md:27` — explicitly separate pinning from status assignment: all three bundled draft claims still read Pending verification after pin. The two Lean stubs prove only True and cannot pass the later faithfulness checks; placeholders are disclosed in the example.
- `skill/fvtrace/SKILL.md:38` — the instruction to add --whatif follows `serve`. The supported commands are `claims`, `gaps`, `experiments`, `plan`, `eval` (Cli:140,626–636), not `serve` (Cli:1009). Name the receiver.
- `examples/fvtrace/trace.json:1016`, `README.md:267`, `SECURITY.md:26–28` — security → MAIN.

## Scope and checks

- Frozen 3a01d433b5096c6fc30f80ca933dd1c5d7a72cb0. Read README, SECURITY (factual text only), CLI help source and projections, all five Skill files, both public traces, both synthetic Lean files and both internal fixtures. Checked the delta from a476cf0, the earlier archive rulings and the relevant kernel, law, proof, caller, workflow and test sources. K and S cover every group. M12 marks C and V n/a; L checks the rule’s own negative controls, not M7’s full gate.
- Self-trace: C1 = P1/P2 + E1 (WF equivalence and sound violations), C2 = P3 + tested T2/I2 + open E2 (recorded receipt condition), C3 = P4/E3 (ruling ceiling), C4 = P5/E4 (cannot reasons), C5 = P6/P7/E5 (plan soundness and optimality), C6 = P8/E6 (isolation), C7 = tested T1 + open E7, C8 = P9/E8 (must-verify incl. reuses), C9 = P10–P12/E9 (answer, lookup and sort equality). Matched Spec propositions and proof declarations, T1/T2 test cases and I2 vendoring recipe and call sites. Counted all 59 artifact references, hashed the 22 files; no differences. Strict checks: 19 + 2 current receipts, 9 + 1 waived warnings, both draft. Self-trace digest-only re-pin and verification each preserved the copy byte for byte; 12/12 fingerprints passed. Synthetic stubs compile and prove only True, as disclosed; their 4.35 verifier labels match the toolchains at 46fad87 and 8cbbc97, not the current build. Both test fixtures decode and have the expected dummy stale receipts. No synthetic result or actual data verification inferred.
- Build host: lake build fvtrace and fvtrace --version (0.1.0); --help vs -h (byte comparison for top level, 15 commands and both skills subcommands); schema, skills show and install --dir (byte comparisons); init/path in a fresh project, starter, Skill draft before and after pin, strict and non-strict checks, review with and without note, both review states, verify list/run/log with JSON and timeout, pin with and without replay, all four report commands, question filter, suggested and stacked what-ifs, --cached and --json, eval/details of all three kinds/complete, both exports from both examples. Synthetic complete 14 items; self 34. Both bundles read back, synthetic via serve, self via strict check. Four successful serve launches incl. each example and token-file on loopback: GET / returned the 6497-byte page and each stopped port then refused curl. No tokens recorded.
- Gate probe examples 3/3; isolated gate-ledger listing (expected red rc 1), classify planted and summary on a scratch row; scale generator listed 13 shapes (8 graded). compare.sh same frozen binary both sides: 1,324 runs, 0 differing outputs, 0 timeouts. trust.sh rc 0: 27 claims, 0 findings; its independent-kernel and statement reruns skipped on a matching cache key. The separate verify --run above really ran all 12. Engine block 501,692 bytes. Reviewed Node and Chromium differential drivers; cases.mjs:420–474 builds 40 seeded random stacks on each of 15 non-large cases, plus fixed requests.
- Skill: ran the literal replay recipe in disposable Lake projects. Lean 4.37.0 gave Nat (0, 0) for the two examples, Int (−4, 0), Float false/NaN/inf, and printed sorryAx and a native_decide axiom. For Mathlib, source read only at 0388df2cc3f6166b1b91d4bbbeb6c975f608e860: Algebra/GroupWithZero/Basic div_zero, Analysis/SpecialFunctions/Log/Basic log_zero and log_neg_eq_log, Analysis/Real/Sqrt sqrt_eq_zero_of_nonpos, Algebra/Order/Archimedean/Real/Basic sSup_def (empty set → else 0).
- Link checks: README #sharing and referenced files exist; release URL matches the local origin, release workflow and tag v0.1.0 (958a956). BrowserOS opened the two public tool links (GitHub CLI and elan), the GitHub CLI manual and generic reporting instructions (both button names match), all five agents’ personal-skills docs (paths match), the five upstream archive metadata records (264–308 MB Unix, 709 MB Windows), the Microsoft ICU docs (“Version 1903 … A new combined DLL, **icu.dll**, was added”, consistent with e6afca3), and WebKit’s JSC Options.cpp (LockdownMode → useWasm false). All own tabs closed.

## Obstacles and scope limits

- The brief requires a temporary FVTRACE_HOME, --dir and --port 0 --no-browser. I used those variants and copies instead of a live/default installation, a real sign-off, port 8718, browser auto-open or real SSH/proxy deployment. I did not drive the GUI, test offline browser execution or run a coding agent; browser behavior, proxy instructions and differential coverage were checked against sources and tests, not re-executed. No security assessment.
- No public request identifying this project: the live release link, attached archive contents, live attestation and repository-specific availability of private reporting were not confirmed. I checked the local workflow, tag and git remote, plus the generic upstream docs. Tested sha256sum -c and shasum -a 256 -c on a disposable archive, not the published one. Linux x86-64 warm build only. No minimum-OS runs, cross-platform installs, Windows Get-FileHash, macOS xattr, Gatekeeper or a fresh dependency download. I did not re-run historical Lean 4.35, upstream HACL* verification or an independent-kernel replay on a cache miss.
- Full and fast gates, full probe suite, scale --assert, release/CI, pin-wasm re-pins and mutation campaigns left to MAIN; checked their documented behavior against scripts. No old binary for v1 comparison. No self-trace pin --replay rewrite; direct verification used the committed outputs. No real SSH forward, signed proxy login or browser portability run. The gate counterexamples exercised individual reader functions only.
- First vf.sh priming exceeded the shell foreground window; it completed rc 0 after 7m25s. First batch stopped three sections: expected diff rc 1 under errexit; WF-route on a hand-edited outcome; server readiness regex lost its digit escape. Corrected the probes, reran all affected sections, all completed. Later nonzero negative controls are recorded at their findings. A search with an accidental backspace and a malformed sed filter were replaced; BrowserOS JSON needed parsing before use. Guessed historical Mathlib and Lean setup paths gave 404 or no matching lines; checked current source locations and Microsoft’s docs instead. Long output views were clipped; used stored full reads and targeted slices for the relevant lines. Public document matching was capped at six snippets per pattern, not a live compatibility test.

reviewer-20-DONE-1
