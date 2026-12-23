# reviewer-9 — M5 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-9-F3, reviewer-9-F4, reviewer-9-F6, reviewer-9-F8, reviewer-9-F11 | CLI/Args/Store + session, render, replay and export seams; vflab red probes below. |
| K | reviewer-9-F8 | Fresh and changed paths: grouping, work rows, launch, temp files, list construction, duplicate seams. Retired instructions diverge from text length. |
| S | reviewer-9-F1, reviewer-9-F2, reviewer-9-F5, reviewer-9-F7, reviewer-9-F8, reviewer-9-F9 | README/usage, comments, version proof, help vs parser, test claims vs assertions, P-shell. |
| V | reviewer-9-F2, reviewer-9-F9, reviewer-9-F10, reviewer-9-F12 | Test registry + recent red/mutation records (f03c3c7, eb07121, 13eb794, 73706f5); vacuous filter, selector, registration and property claims. |
| L-lean7 | reviewer-9-F7, reviewer-9-F10, reviewer-9-F12 | Inspected Harness and native/pure registry. Ran gate functions with a stale selector, an unwired area and valid nested selectors. |
| L-lean10 | pass | Inspected all 22 include_str sites + Lake needs (schema, web, skill, engine and licenses). Tests/Assets under lean-test: unlisted web and skill files each failed 35/36, cleaned run passed 36/36. |
| L-lean12 | reviewer-9-F5 | Inspected every pathPresent/pathExists use. Looping trace + HTML destination both rc 2. Receipt metadata vs read permission disagree with the rule. |
| F: Product | reviewer-9-F3 | Init, re-init, path, linked PWD and target, project.json, moved link and explicit drafts; an unrelated file inside the project disappears. |
| F: Headline + exact statement | pass | Synthetic claim and plan text use exact sentences; checked engine details, JSON projections, headline edits against strict current receipts + stale review, sign-off wording. |
| F: Agent instructions | pass | Read installed skill + references; show and five installed files matched. Reinstall, refusal and skillDirs default, both named agents + invalid agent checked; no actual home install. |
| F: What-if refusals | pass | S-override/V-cli error prefix and pointers on all five commands; malformed token, bad status, missing fact, route, duplicate, must-verify, action and item order. |
| F: CLI help | reviewer-9-F1 | Compared commands, commandUsage, helpOf, parser and usage errors; two missing exclusions. |

## Findings

### reviewer-9-F1 — minor · help permits options the CLI rejects

`Fvtrace/Cli.lean:117` (also :954), Decisions CLI help. Exact anchor `skills install [--agent claude|agents] [--dir DIR]` presents two independent options; :942 says `give --agent or --dir, not both`. The same mismatch affects `claims [--question Q]` (:69) + `gaps, experiments and plan accept --json for machine output.` (:145, continuing “check, claims,”) vs :717 `give --question or --json, not both`. The intended refusals are consistent with :88's convention for alternatives and Tests/CliStore.lean:63–66. Prior review F18 fixed a silently ignored filter, not the synopsis. Fix: mark the alternatives in the command-specific help, full help and fallback usage error. Actual refusals, rc 2: `"$b" skills install --dir "$d/sk" --agent agents` → `fvtrace: give --agent or --dir, not both`; `"$b" claims --project examples/synthetic/project --trace examples/synthetic/trace.json --question Q1 --json` → `fvtrace: give --question or --json, not both`.

### reviewer-9-F2 — minor · the positive filter test exercises an error

`Tests/CliStore.lean:221–222`, late.md Verification integrity, exact anchor `cli: --question shows that question alone`. It invokes `["claims", "--question", "Z9"]` and asserts only that stdout omits Q1. The fixture from Tests/Harness.lean holds just Q1 (`jq '[.questions[].id]' tests/fixtures/synthetic.trace.json` → ["Q1"]). Since prior review F18 changed an absent id to rc 2 (:716), that assertion now passes on empty stdout before the filter runs. Verified by `"$b" claims --question Z9 --trace tests/fixtures/synthetic.trace.json --project .` → rc 2, `fvtrace: no question "Z9"`. `rg -nF -- '--question' Tests tests tools` finds no successful filtered call. Fix: add a second real question and assert rc 0, empty stderr, its heading and claims present, the other question and claims absent.

### reviewer-9-F3 — blocker · an output deletes an unrelated sibling

`Fvtrace/Cli.lean:188–196`, Decisions Product, README Where fvTrace keeps its files: only the named project trace is a write target. `replaceFile` removes the deterministic temporary name before opening it, even when that name belongs to an unrelated ordinary file. It is also used by HTML export. The name can exceed the component limit even when the requested file exists. Earlier F15 fixed cleanup after a failed rename and F12 bounded the data-entry name, neither covers this collateral loss. On 3a01d43, after the review exits 0, `cmp` should return 0 but gives `cmp: /tmp/tmp.3PlBBQTGgO/p/t.fvtrace-tmp: No such file or directory` (rc 2).

```sh
mkdir "$d/p"
cp examples/synthetic/trace.json "$d/p/t"
printf 'keep\n' >"$d/p/t.fvtrace-tmp"
"$b" review --project "$d/p" --trace "$d/p/t" --reviewer QA >/dev/null
printf 'keep\n' | cmp - "$d/p/t.fvtrace-tmp"
```

Another instance: 250-byte trace basename → `fvtrace: invalid argument (error code: 36, name too long)`, rc 2 on the suffixed name instead of 0.

```sh
n=$(printf '%0250d' 0)
cp examples/synthetic/trace.json "$d/$n"
"$b" review --project . --trace "$d/$n" --reviewer QA
```

Fix: create a short, unique sibling exclusively; retry on collision, and clean up only the file this invocation created.

### reviewer-9-F4 — minor · invalid option combination depends on trace contents

`Fvtrace/Cli.lean:887–889` (also :667–675, :646–648), kernel.md V-complete + Decisions CLI help. `--details` and `--complete` together are a usage error, so expect rc 2, the exclusivity diagnostic and help pointer on stderr, independent of any trace. The check is inside the callback, after load. Red on 3a01d43:

```sh
"$b" eval --trace tests/schema/cases/invalid-status.json --details a --complete
```

Actual: `fvtrace: …/tests/schema/cases/invalid-status.json does not decode; run fvtrace check`, rc 1. Without a trace it instead suggests `init` with no help pointer. Fix: validate this static conflict as soon as the flags parse, before I/O.

### reviewer-9-F5 — minor · presence rule overstates unreadable artifact behavior

`.claude/rules/lean.md:26` exact anchor ``an unreadable artifact = `missing` → stale``, also `.agent/contracts/units.md:288` `changed, missing, symlink escape, unreadable`. `Fvtrace/Receipt.lean:70` applies pathExists only to metadata; when stat works but opening the bytes fails, `Fvtrace/Receipt.lean:89` throws. Tests/Receipt and Tests/CliStore have no unreadable-artifact case. As a non-root user, under the rule one expects check rc 0 and a stale receipt for Contrast.lean:

```sh
mkdir "$d/pp"; cp -r examples/synthetic/project/. "$d/pp/"; chmod 000 "$d/pp/proofs/Contrast.lean"; "$b" check --trace examples/synthetic/trace.json --project "$d/pp"
```

Actual: `fvtrace: permission denied (error code: 13)   file: …/pp/proofs/Contrast.lean`, rc 2. README + kernel.md § Decode instead support rc 2 for I/O, and server.md explicitly contemplates evidence permissions. Fix: narrow the rule to metadata failures; add a permission test and state its coverage accurately.

### reviewer-9-F6 — minor · a successful exit can lose the entire output

`Fvtrace/Cli.lean:1252–1272`, kernel.md § Decode (2 = usage or I/O); review-implement CORR-F7. The I/O handler returns before stdout is flushed. With a failing writer, short answers vanish on exit with no error. The same device rejects the larger schema during the write (control). Expected rc 2 for both.

```sh
set +e
"$b" --version >/dev/full; echo small_rc=$?
"$b" schema >/dev/full; echo large_rc=$?
```

Actual: `small_rc=0` then `fvtrace: resource exhausted (error code: 28, no space left on device)` and `large_rc=2`. Fix: flush stdout under the process entry's I/O error boundary before returning success. Same red, on a project command: `"$b" check --json --trace examples/synthetic/trace.json --project examples/synthetic/project >/dev/full` → rc 0.

### reviewer-9-F7 — minor · test rules do not describe the suites they govern

`.claude/rules/lean.md:21`, exact anchors ``exposes `tests : TestM Unit` `` and ``CLI tests call `Cli.runIn``. Split suites use `def pureTests : TestM Unit` and `def nativeTests : TestM Unit` (Tests/Export.lean:8,77; Tests/Snapshot.lean:70,123; Tests/Server.lean:77,220; Tests/Wasm.lean:44,352). Tests/Scale.lean:110,161 uses checkTests and evalTests. These five files have no `def tests : TestM Unit` (rg -nF with Tests/Assets.lean as the one expected positive → only Assets:8, rc 0). Also `rg -nF 'Cli.run ' Tests/{Cli,Assets}.lean` gives 21 direct calls, e.g. `Fvtrace.Cli.run ["skills", "show"]` (Tests/Cli.lean:133). Pure calls avoid resolving projects, but still depend on environment detection. Fix: use isolated runIn tests and document the supported area entry names, including split areas.

### reviewer-9-F8 — minor · CLI grouping repeats a full input scan per row

`Fvtrace/Cli.lean:696,726,734` and :770–772, kernel.md P-shell (:141) “linear in their output”. Shared class: unchanging grouping data recomputed for each CLI row. Two independent witnesses:

- claims: `t.subjects.toArray` per question, including one with no claims. With n subjects, n empty questions, n headings and no claims the conversion alone visits n² subjects. Hoist the array before the question loop.
- gaps: each closable assumed need of one pending claim, with just its reasoning open, prints a constant-size Needed by entry. For each one, `A.gaps c` + `A.final c` rescan all needs (Fvtrace/Answers/Fast.lean:85, Fvtrace/Answers/Delta.lean:205–212,532–533). Cache both per claim. This is not the ruled exemption for emitting (open needs)² ids: only one need is open.

3a01d43, perf instructions:u, rc 0 per fvtrace invocation. Claims n = 2500/5000/10000: output 26539/54039/109039 bytes, instructions 622174301/2144324521/7892464549. Gaps n = 350/700/1400: 15863/31613/63513 bytes, instructions 796430511/3278407709/13740275892. The structural n² counts break P-shell; the diagnostic below flags growth over 3× with under 2.1× the bytes, not a new P-time bound. Prior engine R1.2 tested parity, not growth.

```sh
python3 -I -u - "$d" <<'PY'
import subprocess as s,pathlib,json,sys,os
p=pathlib.Path(sys.argv[1])/'big.json';b='.lake/build/bin/fvtrace'
red=0
for kind in ['claims','gaps']:
    previous=None
    for n in ([2500,5000,10000] if kind=='claims' else [350,700,1400]):
        t={'fvtrace':1,'analysis':{'id':'A','title':'a','summary':'a'},'claims':[],'subjects':[{'id':'S','title':'A','kind':'existing'}],'questions':[{'id':'Q','title':'a','text':'q'}],'facts':[]}
        if kind=='claims':
            t['questions']=[{'id':'Q'+str(i),'title':'a','text':'q'} for i in range(n)]
            t['subjects']=[{'id':'S'+str(i),'title':'A','kind':'existing'} for i in range(n)]
        else:
            t['facts']=[dict(id='F'+str(i),subject='S',kind='provenance',text='f',route='lean',status='assumed') for i in range(n)]
            t['claims']=[dict(id='C',question='Q',subject='S',level='descriptive',text='C',needs=[x['id'] for x in t['facts']],entailment='E')]
            t['facts'].append(dict(id='E',subject='S',kind='entailment',text='e',route='lean',status='open'))
        p.write_text(json.dumps(t)); out=s.run(['perf','stat','-x,','-e','instructions:u',b,kind,'--trace',str(p)],capture_output=True);print(kind,n,out.returncode,len(out.stdout),out.stderr[:160])
        assert out.returncode==0
        nbytes,ins=len(out.stdout),int(out.stderr.split(b',')[0])
        if previous:
            if nbytes < 2.1*previous[0] and ins > 3*previous[1]:
                red+=1;print('FAIL',kind,n,'output x%.2f, instructions x%.2f'%(nbytes/previous[0],ins/previous[1]))
        previous=nbytes,ins
sys.exit(bool(red))
PY
```

Red test rerun, rc 1: `FAIL claims 5000 output x2.04, instructions x3.45`, `FAIL claims 10000 output x2.02, instructions x3.68`, `FAIL gaps 700 output x1.99, instructions x4.12`, `FAIL gaps 1400 output x2.01, instructions x4.19`.

### reviewer-9-F9 — minor · property audit credits tests that skip the parser and CLI

`.agent/contracts/units.md:293`, late.md Tests, testing.md property-test audit. Anchor `first refusal + normalized output, CLI grouping` with `property + examples`. The row cites `arbitraryOverrides` on both bodies. It makes typed overrides, not strings, and feeds them to Answers and scenarios (Tests/Differential.lean:356–361,516–518,530,586–593,605). It cannot check which text token the parser rejects first, text normalization, or CLI grouping. The same bodies implement both ends of the page/native parity test; that is a different property. Earlier engine review VI-3 added the single fixed example Tests/Cli.lean:314, not a generated grouping test. The sweep 7 audit closed; this call-path evidence contradicts its coverage attribution. Control: expect 5 occurrences of arbitraryOverrides, observed 5. `rg -n 'Overrides[.]parse|parseWith|prospectiveGroups|neededBy|claimsOf|Cli[.]' Tests/Differential.lean` → none, rc 1. Fix: check generated strings and CLI groups against independent input-order and grouping oracles and credit those tests.

### reviewer-9-F10 — blocker · both Lean gate stages can pass after running zero tests

`Tests/Harness.lean:82–85,97–106`, `tools/gate.sh:176,179`, lean.md Tests + late.md Verification integrity. A selector exported for a focused mutation run is inherited by both gate stages. Unselected areas return early, and the summary checks only whether the (possibly empty) outcome array contains failures. A stale area name should be rejected, or the gate should clear this test-only filter and run the registered suites. Instead both gate functions return success while neither suite runs. The rest of the gate was not invoked. The check set requires a firing regression for this rule; previous review L-lean5 passed layout, not this environment case.

```sh
set -eu
export GATE_LEDGER=''
source tools/gate.sh
export FVTRACE_TEST_AREAS=cli-misspelled
lean_test; echo lean_test_rc=$?
lean_pure; echo lean_pure_rc=$?
unset FVTRACE_TEST_AREAS
```

Observed: `0/0 checks passed (slowest: )`, `lean_test_rc=0`, then `0/0 checks passed (slowest: )`, `lean_pure_rc=0`. Fix: isolate focused selection from the gate and fail empty/mistyped selections in the test driver.

Also reproducible with real area names: Tests.lean:73 wraps Tests/Notices.lean:631–640. The filter applies separately at each level.

```sh
for a in notices notices-log notices,notices-log; do
  FVTRACE_TEST_AREAS="$a" .lake/build/bin/fvtrace-tests; echo "$a rc=$?"
done
```

`notices` and `notices-log` alone each → `0/0 checks passed`, rc 0; `notices,notices-log` → `15/15 checks passed`, rc 0. Select nested areas consistently. The reviewed history uses both names together; I do not infer an improper past mutation credit.

### reviewer-9-F11 — minor · noImprovement drops useful experiments from the text plan

`Fvtrace/Cli.lean:873–879`, Decisions Plans (“alternatives per fact + remaining premises listed”), kernel.md R2-E2. The source prints alternatives only under planned. The gate checks that the engine retains alternatives (Tests/Engine.lean:212–217, old GAP-F4), not that the CLI shows them. For a strict-valid synthetic study with E4 removed, E1 still raises O2 and EN2; the plan cannot improve the whole claim because O3 remains open. Expect at least one E1 in the text, as the plan JSON reports. This applies the Plans listing rule to the text surface as well as the payload; V-cli also records prior byte parity, so the display fix needs an intentional parity update.

```sh
set -o pipefail
args=(plan C2 --project examples/synthetic/project --trace "$d/filtered.json")
jq '.experiments |= map(select(.id!="E4"))' examples/synthetic/trace.json >"$d/filtered.json"
"$b" check --strict --project examples/synthetic/project --trace "$d/filtered.json"
"$b" "${args[@]}" --json | jq -ce '.plan | select(.result=="noImprovement" and any(.alternatives[]; .experiment=="E1"))'
"$b" "${args[@]}" >"$d/plan"
cat "$d/plan"
grep -c 'E1' "$d/plan"
```

On 3a01d43: check rc 0; JSON lists `{"need":"O2","experiment":"E1","status":"checked"}` and E1 for EN2. Text gives `No set of suggested experiments raises this claim.`, `No suggested experiment raises O3. It needs a new experiment or a ruling.`, `Stays as it is: R1, R2 (no route allows a stronger status).`; grep prints `0`, rc 1. Fix: render per-need alternatives from common coverage, including noImprovement. Same omission in web/panels.js:359–361.

### reviewer-9-F12 — minor · no gate check enforces area registration

`.claude/rules/lean.md:21`, late.md Engineering “Deterministic checks own every rule a tool can decide”. Current M5 tests are wired. However, a new test area can be missed entirely. Tests.lean:29–77 registers suites manually. Neither tools/lean-style.sh nor tools/gate.sh checks completeness. Prior L-lean5 passed layout; this plant tests enforcement.

```sh
source tools/gate.sh
(
set -euC
f=Tests/M5Unwired.lean
[[ ! -e "$f" && ! -L "$f" && "$(realpath Tests)" == "$PWD/Tests" ]]
printf '%s\n' 'import Tests.Harness' 'namespace Tests.M5Unwired' 'def tests : TestM Unit := check "M5 unwired" false' 'end Tests.M5Unwired' >"$f"
trap 'rm -- "$f"' EXIT
lake env lean "$f"
lean_style; echo planted_style=$?
lean_test; echo planted_test=$?
)
```

Expected a missing-area diagnostic or the planted failure. Actual: `planted_style=0`, `1994/1994 checks passed`, `planted_test=0`. The full gate was not run. The temporary source was untracked and removed; leftovers checks for untracked files, not registration of committed suites. Fix: check suite entry declarations against the timed registry and plant a missing registration in a gate probe.

## Register

- Fvtrace/Args.lean:42–44: review --reviewer --note signed the starter as “--note”, rc 0. NAME permits that literal, so this ambiguity is not scored. Consider an explicit option-looking-value convention.
- Fvtrace/Cli.lean:617: review writes directly, unlike pin/verify using writeOver. Recheck before replacing to avoid losing a concurrent edit (race not tested).
- Fvtrace/Cli.lean:194: review --trace L replaces a trace symlink L; its old target has no review. Observed, but link-preservation semantics for a trace file are not specified.
- Fvtrace/Store.lean:154–173: --trace inside the data folder after the recorded link disappears silently switches to cwd (observed check --json project). Consider refusing an unavailable recorded project unless --project explicitly overrides it.
- Fvtrace/Cli.lean:456–472,569–581: duplicated replay timestamp, append and once-only failure handling; consider one helper. Different output streams, pin vs verify policy and JSON fields remain separate.

## Obstacles

- The first vflab invocation exceeded the shell’s 120 s foreground limit; task b38msjrwf continued. It completed rc 0 after 7 min 4 s (priming).
- The first matrix harness put the HTML destination inside the fresh project. fvtrace correctly refused it, then the harness failed reading the missing output (rc 1). Rerun separates the directories.
- Four local shell-search commands rejected an unintended JS backspace escape. Two rg queries had unclosed groups/classes. Replaced them with raw-string and simpler searches. Some long tool displays clipped; read the missing CLI and kernel lines from the cached full files.
- A reduced plan fixture initially dropped E3 too, leaving the prospective subject without its creator; the command refused this invalid trace. F11 removes E4 alone and checks it first.
- No default/home skill installation or opener launch: the brief requires --dir and --no-browser. The Linux selection functions ran separately (temporary HOME caused elan to fetch Lean 4.37 into that temporary directory, deleted on exit). No direct macOS/Windows GUI, unsupported IPv6 host or scheduler fault injection. No unset-FVTRACE_HOME process or direct smoke script run (it clears the variable and exercises openers); read smoke.sh in full. No full gate, CI, scale campaign or mutation campaign (MAIN).
- Error coverage is by branch families, not all input combinations, OS faults, allocation limits, concurrent writes or signal timing. No independent proof audit of the engine. Searches for archive subjects and exact anchors ran across the named ledgers; selected history/fixture queries used head/cut for display, not as absence proofs.
- F11 applies the user’s Plans listing decision to the text plan; V-cli also preserves previous text bytes. This is my interpretation, not a prior ruling about that specific output. F8 uses work counts, not the reference-host time gate. F7 and F12 separately address current rule wording and future registration enforcement.

## Runs + coverage decisions

Read all 15 M5 files, the a476cf0..3a01d43 delta, frozen laws, contract, README and test registry. Paths resolve under `<reviewer-9-tree>`. Remote commands run from that tree through `bash <work-tree>/.scratch/review/vf.sh reviewer-9 '<command>'`.

Each red shell block above or below starts with this preamble inside the reviewer runner; replace random directory names as created by mktemp.


```sh
set -eu; d=$(mktemp -d); trap 'rm -rf -- "$d"' EXIT; export FVTRACE_HOME="$d/data"; b="$PWD/.lake/build/bin/fvtrace";
```

FVTRACE_TEST_AREAS=cli,cli-store,cli-help,args,assets .lake/build/bin/fvtrace-tests → 269/269, rc 0. --version = fvtrace 0.1.0. Baseline: synthetic claims, self check --strict both rc 0.

Corrected Linux matrix: 1,478 assertions passed, rc 0; 675 completed CLI invocations (fresh 182, synthetic 241, self 252) + six serve launches (two per project: loopback + explicit 127.0.0.1 with a temporary token file and --cached, all --port 0 --no-browser, GET / vs embedded HTML, terminated and TCP refusal checked). Both examples copied to temporary entries. Exercised all 15 commands, --help/-h and usage pointers, documented flags subject to the limits above. Checked key text and JSON, rc 0/1/2, V-cli projections, all recorded detail items vs --complete, all example question filters, action and what-if cases, drafts/reviews/headline edits, both export forms and round-trip strict checks, nondecoding {}, ill-formed, and missing inputs, and self pin --replay + verify --run on a copy (12 passes each; 24 log entries). The red probes outside that matrix are separate.

Additional runs: native lean_test with planted unwired test 1994/1994, including staged replay, read/write cap, binding, server and pure/native areas. Replay probes passed: output not pinned, pass, changed, recovered, exit 1, timeout, cannot start; 11 events; broken log read/append and edit-during-pin refusal, unwaived warning, stale file, pin and bundle missing-artifact failures. Reused result refusal: I4 reuses O2 → rc 2 with the prescribed message and pointer. Linux HOME/XDG helper (absolute and relative XDG), two time zones, bad port/host, invalid token-file inputs, bad log line between two valid events, and guard loops checked. Temporary unregistered test + web and skill entries removed (explicit absence and clean git status).

reviewer-9-DONE-1
