# reviewer-10 — M5 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-10-F3, reviewer-10-F5, reviewer-10-F6, reviewer-10-F9, reviewer-10-F13 | All commands over three projects, real replays, exports, persisted state, plans and projection parity, logs and error handling. |
| K | reviewer-10-F2, reviewer-10-F9, reviewer-10-F14 | Inspected all shared paths and usages; measured instruction counts for question grouping and verification rows. |
| S | reviewer-10-F1, reviewer-10-F4, reviewer-10-F8, reviewer-10-F15 | Read all M5 comments, tests, README, command texts and contracts. Compared actual names, status codes, verdicts, resolved paths and error messages. |
| V | reviewer-10-F7, reviewer-10-F10, reviewer-10-F11 | Confirmed all M5 suites wired, tested the registration and selector negative controls; assertions, mutation evidence and changed tests read. |
| L-lean7 | reviewer-10-F10, reviewer-10-F11 | Matched areas to drivers and gate stages, tested standalone and selected suites and an omitted area. |
| L-lean10 | reviewer-10-F12 | Compared bytes of all embeds and inventories. New unlisted web and skill files each failed at 45/46. Removing skillFiles from needs passed 36/36. |
| L-lean12 | reviewer-10-F8 | Read all guards, native loop and receipt cases; compared metadata failure with denied content read. |
| F: Product | reviewer-10-F3, reviewer-10-F13 | Project separation, external drafts, final symlink, PWD, mapping after moving to empty and unavailable roots, exports, replays and file side effects. |
| F: Headline + exact statement | pass | Compared synthetic claims, plan, JSON and item text; reviewed, edited only a headline and checked stale review with current receipts. Checked the sign-off with fields-native. |
| F: Agent instructions | pass | Read all five files, compared skills show and install --dir to source; verified replacement and refusal, called Cli.skillDirs on both agent values, default and invalid input. No live host install. |
| F: What-if refusals | pass | Ran all five evaluators on malformed, absent, bad-status, invalid-route, forbidden-assumption and repeat inputs, also combined with invalid actions. Compared token-first diagnostics, pointer, stdout and rc 2. |
| F: CLI help | reviewer-10-F4, reviewer-10-F5, reviewer-10-F15 | All command -h and --help, global usage, bad words, flags and arity. Compared pointers, output streams, refusal ordering and exit status. |

## Findings

### Reproduction key

Every behavior command below starts a separate Bash run at the frozen tree’s root with this prelude (`vf.sh reviewer-10`; `TMP` in output abbreviates the temporary directory):

```bash
set -eu; tmp=$(mktemp -d); trap 'rm -rf -- "$tmp"' EXIT; export FVTRACE_HOME="$tmp/home"; bin="$PWD/.lake/build/bin/fvtrace";
```


### reviewer-10-F1 · minor · S — link-key documentation predates the new behavior

`Fvtrace/Store.lean:75` (anchor `12 hex digits of SHA-256 of its real path`), `:88` (anchor `write it back`). Decisions Product + Replay. `resolve` at `:174–178` supplies `key` (a final link’s path, not the project’s real path); `Fvtrace/Cli.lean:587` also writes a changed notice from `verify --run`. The folder inventory at `Store.lean:9` omits `replays.log` (`:101`). Describe the entry key and all the trace writers and files.

### reviewer-10-F2 · minor · K — two copies of the replay-log failure policy

`Fvtrace/Cli.lean:468–472` and `:577–581`, anchor `unless logFailed do`. Both check the previous fault, serialize the same result, append it, turn off further appends and emit the same two-line diagnostic. Only the run name (`pin`/`verify`) differs. `late.md` Review Cleanup requires merging near-duplicates. One helper should take the run name and the previous flag and return the updated flag. Prior F48 covered the decoded-target read and output serializers; this is the separate append policy of kernel § Replay Log.

### reviewer-10-F3 · blocker · C, F Product — a trace write silently deletes another project file

`Fvtrace/Cli.lean:188–189,196`. Decisions Product and `README.md:239–241` allow writing the named `--trace` inside the project, not deleting a different project file. The fixed temporary name is unconditionally removed before creation. A regular pre-existing sibling disappears on an ordinary successful review. Also applies to pin and verify writes, and the helper’s other callers including HTML export. Prior review-implement SEC-6 and review-maintain-code-review F15 covered link handling and cleanup after failure, not preservation of an existing regular file. Create a fresh exclusive sibling and remove only a temporary this call created.

```bash
p="$tmp/p"; mkdir "$p"; t="$p/trace.json"
cp examples/synthetic/trace.json "$t"; printf keep >"$t.fvtrace-tmp"
wc -c <"$t.fvtrace-tmp"
"$bin" review --trace "$t" --project "$p" --reviewer Example >/dev/null
printf 'review rc=%s\n' "$?"
[ -f "$t.fvtrace-tmp" ] && [ "$(cat "$t.fvtrace-tmp")" = keep ] || { echo 'FAIL: project sibling removed or changed'; exit 1; }
```

Observed (test rc 1):

```text
4
review rc=0
FAIL: project sibling removed or changed
```

### reviewer-10-F4 · minor · S, F CLI help — synopsis advertises a forbidden combination

`Fvtrace/Cli.lean:117,954` anchor `install [--agent claude|agents] [--dir DIR]`, contradicted by `:941–942` (`give --agent or --dir, not both`). Decisions CLI help and previous F78 require the usage the command accepts. The command below follows the two independent optional groups; the rejection points back to the same synopsis. Keep the rejection and show alternatives instead; also state in `claims --help` that `--question` and `--json` cannot be combined (`:717`, ruling in 1ed3b96).

```bash
"$bin" skills --help >"$tmp/usage"; head -1 "$tmp/usage"
rc=0; "$bin" skills install --agent claude --dir "$tmp/sk" || rc=$?; echo "rc=$rc"
test "$rc" = 0 || ! grep -Fq '[--agent claude|agents] [--dir DIR]' "$tmp/usage"
```

Observed (test rc 1):

```text
usage: fvtrace skills install [--agent claude|agents] [--dir DIR]
fvtrace: give --agent or --dir, not both
To see the options, run fvtrace skills --help.
rc=2
```

### reviewer-10-F5 · minor · C, F CLI help — mutually exclusive eval options checked after loading the trace

`Fvtrace/Cli.lean:887–889` under `withLoaded` (`:673`). Kernel V-complete makes `--details` + `--complete` a usage error. Decisions CLI help requires rc 2 and the help pointer. It instead returns the trace error on an invalid trace, or the read error and no pointer on an absent one. Check invocation-only conflicts before loading. `claims --question Q1 --json` has the same ordering (`:713–717`); preserve the explicit missing-question behavior on valid traces.

```bash
printf '{}\n' > "$tmp/bad"
rc=0; "$bin" eval --details claim:C1 --complete --trace "$tmp/bad" 2>"$tmp/err" || rc=$?
echo "rc=$rc"; sed "s|$tmp|TMP|g" "$tmp/err"; test "$rc" = 2 && grep -F 'fvtrace eval --help.' "$tmp/err"
```

Observed (test rc 1):

```text
rc=1
fvtrace: TMP/bad does not decode; run fvtrace check
```

### reviewer-10-F6 · minor · C — replay log path is not its real path

`Fvtrace/Cli.lean:522`, `Tests/Notices.lean:423–424`. Kernel § Replay Log specifies the `log` field as the real path. A log that is itself a link is read correctly, but the report resolves its parent only. The native test repeats that construction. Resolve the entire file when present; retain a resolved-parent fallback for absence. Prior F5 concerned unreadable ancestors, not the returned path.

```bash
"$bin" init >/dev/null; l=$(dirname "$("$bin" path)")/replays.log
echo '{"at":"now","id":"O1","run":"verify","trace":"t","passed":true,"reasons":[]}' >"$tmp/history"; ln -s "$tmp/history" "$l"
"$bin" verify --log --json >"$tmp/res"; jq '.runs|length' "$tmp/res"
real=$(realpath "$l"); seen=$(jq -r .log "$tmp/res"); echo "log=$(basename "$seen") real=$(basename "$real")"; test "$seen" = "$real"
```

Observed (test rc 1):

```text
1
log=replays.log real=history
```

### reviewer-10-F7 · minor · V — the positive question-filter check passes on a usage error

`Tests/CliStore.lean:221–222`, anchor `cli: --question shows that question alone`. The only question in `tests/fixtures/synthetic.trace.json` is Q1. Since the F18 change in 1ed3b96, asking for Z9 always returns rc 2 before the filter at `Fvtrace/Cli.lean:722`. Empty stdout qualifies. `late.md` Verification integrity: the test never reaches the behavior it credits. Use a two-question fixture, assert rc 0, the selected question and its claim, and absence of the others. Keep the independent invalid-id assertions at `:59–66`.

```bash
p="$tmp/p"; mkdir -p "$p/proofs"; printf 'theorem contrast_correct : True := trivial\n' > "$p/proofs/Contrast.lean"
t="$tmp/draft"; cp tests/fixtures/synthetic.trace.json "$t"
args=(--project "$p" --trace "$t"); "$bin" pin "${args[@]}" >/dev/null; "$bin" review --reviewer R "${args[@]}" >/dev/null
jq -c '[.questions[].id]' "$t"; rc=0; "$bin" claims --question Z9 "${args[@]}" >"$tmp/res" || rc=$?
echo "rc=$rc bytes=$(wc -c <"$tmp/res")"; if ! grep -q 'Q1 ' "$tmp/res"; then echo 'original assertion passes'; fi; jq -e 'any(.questions[]; .id=="Z9")' "$t"
```

Observed (test rc 1):

```text
["Q1"]
fvtrace: no question "Z9"
To see the options, run fvtrace claims --help.
rc=2 bytes=0
original assertion passes
false
```

### reviewer-10-F8 · minor · L-lean12, S — artifact exception stated too widely

`.claude/rules/lean.md:26`, anchor `an unreadable artifact =`. `Fvtrace/Receipt.lean:70,83–90,126` tests metadata but a metadata-readable file can still be unreadable. Under a non-root account the rule predicts a normal check with a stale receipt. Instead opening it fails the command (kernel Decode: rc 2 for I/O). Removing search permission from its parent did yield stale in a separate control. Commit 3bfb6f5 describes only unresolvable evidence. Narrow the rule to metadata/lookup failure vs read failure; pin both cases.

```bash
cp -R examples/synthetic/project "$tmp/p"; args=(check --project "$tmp/p" --trace examples/synthetic/trace.json)
"$bin" "${args[@]}" --strict | grep 'receipt O1:'
chmod 000 "$tmp/p/proofs/Contrast.lean"; rc=0; "$bin" "${args[@]}" >"$tmp/res" || rc=$?
echo "rc=$rc"; test "$rc" = 0 && grep -F 'receipt O1: stale (missing proofs/Contrast.lean)' "$tmp/res"
```

Observed (test rc 1):

```text
  receipt O1: current
fvtrace: permission denied (error code: 13)   file: TMP/p/proofs/Contrast.lean
rc=2
```

### reviewer-10-F9 · minor · C, K — claims rebuilds the whole subject array for each question

`Fvtrace/Cli.lean:696,726–734`. Kernel P-shell: CLI question and subject grouping linear in its output. Even on a valid trace with no claims, `prospectiveGroups` materializes `t.subjects.toArray` for every question. The generated `Cli.c` calls `lean_array_mk` inside `…Cli_prospectiveGroups` (definition line 17616, call at 18567). Hoist once beside `claimsArr` and pass the array. The `questions` supplemental timing shape is ungraded (P-bound); this is the separate P-shell invariant. Prior review-implement-engine VI-3 covered ordering, not this per-question allocation. The red test compares instruction counts, not wall time. At each n the output byte counts are identical. Doubling 2,000 to 4,000 makes extra work versus a single subject grow 3.61×; the 3× diagnostic is a loose separator for linear vs quadratic here, not a proposed product cap.

```bash
python3 -I - "$tmp" <<'PY'
import os,sys,json,subprocess,pathlib,re
from pathlib import Path
counts={};
for n in (1000,2000,4000):
 for m in (1,n):
  path=Path(sys.argv[1])/'q.json'; path.write_text(json.dumps({'fvtrace':1, 'analysis':dict(id='A',title='a',summary='b'),'subjects':[dict(id=f'S{i}',title='s',kind='existing') for i in range(m)],'questions':[dict(id=f'Q{i}',title='q',text='t') for i in range(n)],'facts':[],'claims':[]}))
  c=subprocess.run(['perf','stat','-x,','-e','instructions:u','.lake/build/bin/fvtrace','claims','--trace',str(path)],capture_output=True)
  assert c.returncode==0,c.stderr; counts[n,m]=int(c.stderr.split(b',')[0]); print(n,m,len(c.stdout),counts[n,m])
# Generous diagnostic for the linear grouping claim, not a new product threshold.
assert counts[4000,4000]-counts[4000,1] < 3*(counts[2000,2000]-counts[2000,1]), 'superlinear subject overhead'
PY
```

Observed (test rc 1):

```text
1000 1 10039 35148737
1000 1000 10039 141765156
2000 1 21039 67288504
2000 2000 21039 425290924
4000 1 43039 131958052
4000 4000 43039 1426085780
Traceback (most recent call last):
  File "<stdin>", line 10, in <module>
AssertionError: superlinear subject overhead
```

### reviewer-10-F10 · minor · L-lean7, V — unregistered test areas pass unnoticed

`.claude/rules/lean.md:21`, `Tests.lean:1–76`, `tools/lean-style.sh:34`: a `Tests/<Area>.lean` suite must be wired into a timed area. `late.md` Engineering requires a deterministic check. The current M5 suites are wired. No check catches a missing registration: the planted failing suite below compiles, its name is explicitly included, but the same 46 existing checks run and pass. Check suite registration in the gate and give the check this negative control. Bring the rule and tests into agreement too: `CLI tests call` claims `Cli.runIn`, but `Tests/Cli.lean:8–53,133–195` and `Tests/Assets.lean:11` call `Fvtrace.Cli.run` directly. Project-resolving tests do use runIn. `Tests/{Export,Scale,Server,Snapshot,Wasm}.lean` expose differently named `TestM Unit` entry points, not the literal `tests : TestM Unit` named by this rule.

```bash
test ! -e Tests/Reviewer10.lean; test ! -L Tests/Reviewer10.lean
printf '%s\n' 'import Tests.Harness' 'namespace Tests.Reviewer10' 'def tests : TestM Unit := check "unwired test" false' 'end Tests.Reviewer10' > Tests/Reviewer10.lean
bash tools/lean-style.sh; echo style=$?
lake env lean Tests/Reviewer10.lean; echo lean=$?
rc=0; FVTRACE_TEST_AREAS=reviewer10,args,assets lake test >"$tmp/test" 2>&1 || rc=$?
tail -1 "$tmp/test"; echo "test rc=$rc"; rm Tests/Reviewer10.lean; test "$rc" != 0
```

Observed (test rc 1):

```text
style=0
lean=0
46/46 checks passed (slowest: assets 9 ms, args 0 ms)
test rc=0
```

### reviewer-10-F11 · blocker · V, L-lean7 — gate stages green with zero checks

`Tests/Harness.lean:83–85,102–106`; `tools/gate.sh:176–179`. `late.md` Verification integrity and lean.md Tests: green must mean the suites passed. The mutation-area selector added by 6fa20d9 is inherited unchanged by both gate stages. A misspelled area yields 0 checks and success; even a valid setting such as `args` silently omits all remaining areas. The command sources and runs the two actual stage functions, not a full gate or a claim about CI’s present environment. Disallow or clear the selector for every gate run, and reject empty or invalid selections in the focused runner.

```bash
source tools/gate.sh; export FVTRACE_TEST_AREAS=cli-nonsense
for t in lean_test lean_pure; do rc=0; "$t" >"$tmp/log" 2>&1 || rc=$?; echo "$t rc=$rc"; tail -1 "$tmp/log"; done
! grep -Fq '0/0 checks passed' "$tmp/log"
```

Observed (test rc 1):

```text
lean_test rc=0
0/0 checks passed (slowest: )
lean_pure rc=0
0/0 checks passed (slowest: )
```

### reviewer-10-F12 · minor · L-lean10 — missing Lake input edge has no firing check

`lakefile.lean:36–37`, `.claude/rules/lean.md:24`, `Tests/Assets.lean:21–29`. The four real `needs` are present. The gate’s asset comparisons catch an unlisted file or an already-stale copy, not the dropped dependency that permits staleness on a later edit. Prior review-maintain-code-review L-lean7 passed for the actual embeds; this new negative control uses an alternate config with the skill edge removed. It builds a fresh valid copy with no dependency, then passes all asset checks. Under `late.md` Engineering and the L lens, verify the input-to-library edges directly or by an incremental rebuild probe. Restore under the canonical config afterward as below.

```bash
set -e; cfg=Reviewer10Lake.lean; test ! -e "$cfg" && test ! -L "$cfg" || exit 3
sed '/needs := #\[skillFiles\]/d' lakefile.lean >"$cfg"
if grep -q 'needs := #\[skillFiles\]' "$cfg"; then rm -f -- "$cfg"; exit 2; fi
rc=0; FVTRACE_TEST_AREAS=assets lake -f "$cfg" test >"$tmp/probe-log" 2>&1 || rc=$?
echo "no-needs rc=$rc"; tail -12 "$tmp/probe-log" | cut -c1-240; rm -- "$cfg"
FVTRACE_TEST_AREAS=assets lake test >"$tmp/restore-log" 2>&1; echo "restored rc=$?"; tail -5 "$tmp/restore-log" | cut -c1-200; test "$rc" != 0
```

Observed (test rc 1):

```text
no-needs rc=0
✔ [220/277] Built FvtraceSkill (179ms)
36/36 checks passed (slowest: assets 9 ms)
restored rc=0
✔ [221/278] Built FvtraceSkill (196ms)
36/36 checks passed (slowest: assets 10 ms)
```

### reviewer-10-F13 · blocker · C, F Product — an unavailable recorded project can make a verdict stronger

`Fvtrace/Store.lean:155,158,171–177`. `Store.resolve:160` names the recorded project for a data-folder trace; `Tests/CliStore.lean:298` says `a data-folder trace keeps its project from any folder`. Kernel § Receipts requires artifacts under that project root. An intact `project.json` whose folder is unavailable becomes `none`, indistinguishable from a loose draft. The current folder then supplies unrelated evidence. In this test the trace belongs to the `current` entry; the caller stays at the repo root. Initial link → repo, then → empty, then → absent. C1 regains Fully supported with no accessible project. Explicit `--project` on that missing link instead fails. Sweep 7 f03c3c7 covers moves between existing roots, not this missing-root transition. Separate absent association from a broken association. When the recorded root is unavailable, return rc 2 and require a deliberate `--project` override rather than falling back to cwd.

```bash
ln -s "$PWD" "$tmp/current"; mkdir "$tmp/empty"
"$bin" init --project "$tmp/current" >/dev/null
t=$("$bin" path --project "$tmp/current"); cp examples/fvtrace/trace.json "$t"
view() { "$bin" eval --trace "$t" >"$tmp/out" || return $?; jq -r '.claims[] | select(.id=="C1") | .label.verdict' "$tmp/out"; }
view; ln -sfn "$tmp/empty" "$tmp/current"; view
ln -sfn "$tmp/gone" "$tmp/current"; rc=0; view || rc=$?; echo "rc=$rc"; test "$rc" = 2
```

Observed (test rc 1):

```text
Fully supported
Pending verification
Fully supported
rc=0
```

### reviewer-10-F14 · minor · K — verification listing rescans all notices per replay

`Fvtrace/Cli.lean:591–597`: every JSON replay row uses `notices.lookup id` on a list. With one failure per record, the kth row reads k notice entries. This is a second avoidable cross-product, distinct from question grouping. `late.md` Cleanup requires lean hot paths. Use the updated `Replay.targets after` and pair the notices with the rows in domain order, or index once. Neither input below runs a verifier. At 2,000 and 4,000 rows, adding one notice per row increases instructions by 118,160,384 and 404,983,668, respectively (3.43× for twice as much data). The diagnostic flags that extra growth; there is no P-bound absolute time grade for verify.

```bash
python3 -I - "$tmp" <<'PY'
import json,sys,subprocess,pathlib
r={}
for n in (1000,2000,4000):
 for fail in [False,True]:
  rp={'command':['true']}
  if fail:rp['failed']={'date':'2025-01-01','reason':'exit 1'}
  t={'fvtrace':1,'analysis':dict(id='A',title='a',summary='b'),'subjects':[dict(id='S',title='s',kind='existing')],'questions':[],'facts':[dict(id=f'F{i}',subject='S',text='t',kind='statistical',route='lean',status='open',evidence=dict(summary='s',replay=rp)) for i in range(n)],'claims':[]}
  p=pathlib.Path(sys.argv[1])/'v.json';p.write_text(json.dumps(t))
  c=subprocess.run(['perf','stat','-x,','-e','instructions:u','.lake/build/bin/fvtrace','verify','--json','--trace',str(p)],capture_output=True)
  assert c.returncode==0; r[n,fail]=int(c.stderr.splitlines()[-1].split(b',')[0]); print(n,fail,len(c.stdout),r[n,fail]);
assert r[4000,True]-r[4000,False] < 3*(r[2000,True]-r[2000,False]), 'superlinear notice lookup'
PY
```

Observed (test rc 1):

```text
1000 False 139055 91357661
1000 True 223055 141420128
2000 False 279055 179948365
2000 True 447055 298108749
4000 False 559055 358369812
4000 True 895055 763353480
Traceback (most recent call last):
  File "<stdin>", line 11, in <module>
AssertionError: superlinear notice lookup
```

### reviewer-10-F15 · minor · S, F CLI help — shared exit legend excludes write failures

`Fvtrace/Cli.lean:148,1237` and `README.md:170`, anchor `usage or read`. Kernel Decode says `usage or I/O error`; review-maintain-code-review F13 relied on that distinction. A writable data folder is needed by `init`; a folder searchable and readable but not writable produces rc 2. The generic handler at `:1252–1256` is correct. Broaden the legend and README to include write and other I/O errors. Run as non-root.

```bash
mkdir -p "$FVTRACE_HOME"; chmod 0555 "$FVTRACE_HOME"; rc=0
"$bin" init 2>"$tmp/err" || rc=$?; chmod 0755 "$FVTRACE_HOME"
echo "rc=$rc"; sed "s|$tmp|TMP|g" "$tmp/err"; "$bin" init --help | tail -2
test "$rc" = 2 && "$bin" init --help | grep -Eiq '(I/O|write)'
```

Observed (test rc 1):

```text
rc=2
fvtrace: permission denied (error code: 13)   file: TMP/home/tree-9ed249b1-e33ee4cbf905
Exit status: 0 = success, 1 = an invalid or failing trace, 2 = a usage or read
error.
```

## Register

- `Fvtrace/Cli.lean:184–197` · security → MAIN
- `Fvtrace/Cli.lean:335` — `path` displays an escaped path, not always a usable file name. With `FVTRACE_HOME` containing a newline, `init` succeeds but `test -f "$(fvtrace path)"` fails. Keep terminal escaping (prior SEC-5); consider a machine-readable path for the skill.

## Obstacles

- First vf.sh attempt hit the ten-minute REPL ceiling during shared workspace priming; no result retained. Checked status and retried with background capture. Three local shell searches hit accidental backspace escapes and one rg pattern started with --; corrected with raw strings and a grouped pattern. The absent names checked before planting probes were intentional. One later redundant rg invocation put a glob after -- and failed; reran the unfiltered search.
- Brief boundaries: install only with `--dir`, servers only with `--port 0 --no-browser`, `FVTRACE_HOME` set to a temporary directory for every direct CLI run. No actual default/agent-only install, external agent session, browser opener or live proxy. Checked agent paths by calling `Cli.skillDirs` with a temporary HOME, Linux fallback paths via `Store.platformData` and reviewed the committed smoke script instead of independently running its unset-environment and opener portions. No Windows or macOS run.
- Coverage is branch-focused, not exhaustive fault injection. Tested invalid/missing/duplicate options, no record, read and write errors, malformed and ill-formed traces, stale and missing receipts, verifier failures, timeouts, replay logs, export and installer refusals. Did not force OS resource exhaustion, every filesystem race, a missing address family, browser-launch timing, or every possible combination of simultaneous errors. No extrapolation of the two instruction-count probes to the reference-host grades.
- MAIN owns the full gate, smoke/gate-probe suite, CI, release, scale and mutation campaigns. Read prior mutation records including 6fa20d9 and f03c3c7 and the recent diff, not a new complete B11 re-credit or B12 dead-code proof. The registration and Lake-edge plants exercise focused tests and relevant checks, not all CI jobs. No inference about current CI environment variables.

## Check design

At 3a01d433b5096c6fc30f80ca933dd1c5d7a72cb0. All M5 sources and tests read, including a476cf0..3a01d43. Read Session, Request, Evaluate, Receipt, Replay, Render, Server, Export, Lake wiring, test harness, drivers and rule/contract clauses. Output in this reviewer’s folder; commands above run in its isolated build-host tree via vf.sh reviewer-10. Linux, prebuilt binaries, isolated FVTRACE_HOME.

- 1,762 direct invocations in the matrix (fresh 250, synthetic 724, self 788), rc 0 for the matrix, no assertion failures. Extra edge and red runs are separate. Checked the documented words, options, diagnostics, stream/rc conventions, example verdicts, question filters, text, every listed action (12 synthetic, 6 self), projections, all per-item details against complete and the exported bundles against the originals. Output comparisons are field- and phrase-based unless otherwise noted. Compared the schema, SKILL.md, every installed file and every served GUI file to source bytes. Six live servers replied with the same recorded answer bytes as eval, stopped and refused further connections. Test-only data copies for all pin, verify and sign-off operations; no project content modified.
- Self trace on a separate copy: verify --run --timeout 180 and pin --replay --timeout 180 both rc 0; 12/12 passed and 12/12 outputs pinned; log 24 passes; strict check before and after valid with 19 receipts. Synthetic probe checked exit, spawn, timeout, unpinned, changed and passing replay cases (8 events). Verified refusal for assuming an instantiation of a must-verify fact. A final symlink, repeated separators, parent resolution, stale-link transition and PWD all checked against the key rule; explicit --project . intentionally uses the real folder.
- Focused tests: 360/360 native (cli, cli-help, cli-store, assets, args, replay, notices, fields, fields-native, export-native); 135/135 interpreted (cli, assets, args); focused lake test 269/269 (cli, cli-help, cli-store, assets, args). Restored assets 36/36. F9 and F14 use perf instructions on the same host with per-size controls. Earlier searches were bounded for context; relevant truncated contract intervals were reopened. Prior rulings checked in review-* and maintain-* archives. No waiver found for the reported counterexamples.
- Severity decisions: incorrect verdict, lost file and false-green stage are blockers. Other findings are bounded cases, check gaps, efficiency or copy. No project-changing decision made.
- Final replay: extracted the 13 Bash witnesses (F3–F15) from this input and ran each in its own temporary data folder at 3a01d43. All reproduced their named failures, each test rc 1. The runner itself exited 0 after reporting those outcomes. Source and binary schema and skills show output both passed cmp. The build-host checkout and local checkout remained clean at 3a01d43.

reviewer-10-DONE-1
