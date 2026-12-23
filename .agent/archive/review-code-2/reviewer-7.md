# reviewer-7 — M4 at 3a01d43

| row | verdict | basis (read, run) |
|---|---|---|
| C | reviewer-7-F3, reviewer-7-F4, reviewer-7-F5, reviewer-7-F6, reviewer-7-F7 | All 18 files and the post-a476cf0 delta. Replay, log, metadata, run output, view and printed-address probes in A. |
| K | reviewer-7-F1, reviewer-7-F14 | Receipt/Replay, evaluation, snapshot/session, Server + Lean/JS tests read. Duplicated server assertions and decoder. |
| S | reviewer-7-F2, reviewer-7-F8, reviewer-7-F11, reviewer-7-F12, reviewer-7-F13, reviewer-7-F14 | Compared module docs, contract pointers, message paths and format claims with code and tests. |
| V | reviewer-7-F9, reviewer-7-F10, reviewer-7-F11, reviewer-7-F12, reviewer-7-F15, reviewer-7-F16 | Runner wiring and diff reviewed. 890/890 original selected native checks, 3/3 proxy specs. B/C/D: 467 and 396 selected native checks, 2 and 1 browser tests still pass despite the respective plants. |
| L-lean11 | pass | Read all M4 String, layout and lifted-action sites; Replay.run:98 readiness queries safe to evaluate eagerly. lean-build parser/typechecker; Lean 4.37 --stdin rejected String.mk with warningAsError and trimAscii, drop, take as String (Slice). |
| L-server1 | reviewer-7-F2, reviewer-7-F6, reviewer-7-F11 | Server.decide/answer + Session.viewOf; native Server, assets, live 200/400/404/405/409 transitions + exact CLI and independently computed view. See A and B. |
| L-server2 | pass | Session.closeCache + answerBody, native cache-directory and injected 500 io cases, live blocked-cache-directory parity. Explicit-path collision is outside best-effort write failures. |
| L-server3 | pass | Server.decide method → Host → route → credential → JSON → body. Lean test fixtures for refusals, mixed priority and JSON variants; real 405 and 404. Only specified order/status/wording. |
| L-server4 | reviewer-7-F7 | Cli.serveLoopback/serveCmd, Tests/Cli+CliStore retry, busy-port, hint cases; A exercised both IPv6 spellings. |
| L-server5 | reviewer-7-F7 | Cli.openBrowser/serveCmd + bindTests, CLI smoke opener checks read, tested no-browser printed sites; long-form address defect in A. |
| L-server6 | pass | web/app.js:114–154,424–511,1402–1405 and access/proxy specs. Real proxy.spec.js 3/3 including ordered fallback, login path, no command for shared errors. |
| L-server7 | reviewer-7-F15 | toResponse + exact values on live GET 200/404, POST 405/200/400. No positive gate assertion found for handler headers. |
| L-server8 | pass | Cli.lean:1155–1175 creates empty hosts, starts listener(s), then modifies same IO.Ref. Server.handler dereferences for each request. lean-build type, no dynamic pre-bind request. |
| L-server9 | reviewer-7-F16 | tools/gate.sh:74,88 and e2e helper + serve-link.mjs; real worker-timeout cleanup passed. D exposes missing leftover check. |
| F: Evidence binding + replay | reviewer-7-F3, reviewer-7-F4, reviewer-7-F5, reviewer-7-F8 | Synthetic pin + verify, direct manifest recomputation, missing and changed evidence, signal exit 143, notices and log boundaries; see A. |
| F: Review | pass | Recomputed digest independently after signing; same view after notice cleared, reviewed under a notice, stale on why-only change while receipt remained proved. |
| F: GUI access | reviewer-7-F7 | Printed URL and record-problem coverage incl. --host and --token-file. IPv6 GET control in A. |
| F: Envelope lists | pass | Synthetic C1 sentence in details and C3 creator id/qualifier, CLI title; feature fixture C1 + O4/O5 → cannot, count 1; details [X1], sentence matches text. Lists absent from card JSON. |
| F: Batch path | pass | On synthetic: recorded, what-if, plan, what-if + success; 4 × 14 ordered item payloads and 4 envelopes equal corresponding eval/details; conflicting options rc 2. V test issue separate. |

## Findings

### reviewer-7-F1 · minor · Server tests repeat a decoder and the same assertion

Tests/Server.lean:32–37 and :43–48 decode the same one-field problem object; only the lookup key differs. :108–110 and :111–113 run *identical* POST, host, method, credential and 421 checks under different titles. The second covers no additional case. K / late.md Review (merge near-duplicates); prior F49 removed one duplicate problem decoder, but the shared-message change eb07121 added a second one again. Share a keyed helper and make the second assertion cover a GUI GET (or remove it).

### reviewer-7-F2 · minor · Comments still describe superseded service contracts

S / CLAUDE.md Engineering. Exact rg -Fn anchors at 3a01d43:

- Fvtrace/Server.lean:15 “run's random token” vs Cli.lean:1140–1152 (also a file); :63 “Headers every response carries.” vs server.md Routes and tests/e2e/access.spec.js:122–160 (framing 413 is not a handler response). F19 already narrowed the rule, not this comment.
- Fvtrace/Evaluate.lean:71 “notice-free envelope keeps its v1 bytes.” The unchanged trace has a v2 envelope (:257; V-env moves lists, changes schema); only the *pre-notices* bytes of that same envelope version are preserved.
- Fvtrace/Snapshot.lean:7 “E-snap, E-eval” vs kernel.md:151–153 E-snap, E-request, E-state.
- .claude/rules/server.md:13 “the envelope, the details or a problem, byte-equal” is too broad. kernel.md:126 distinguishes success bytes from refusal kind/message. On O2=assumed, the real API returns 400 + JSON; CLI eval rc 2, empty stdout, same message inside stderr (Cli.lean:294,1238–1250).

Qualify the comments and cite the current ids.

### reviewer-7-F3 · blocker · An explicit trace can be replaced by the cache or corrupted by the replay log

Fvtrace/Session.lean:37–44, Fvtrace/Receipt.lean:112–114 and Fvtrace/Cli.lean:252–263 use the same fixed output paths regardless of the explicitly selected draft. Fvtrace/Store.lean:169–179 accepts the same regular file as the trace and a managed output. CLI --trace (“Read the trace in FILE”; Cli.lean:136), Decisions Product, Replay Notice (verify writes iff a notice changes). Proof A: an ordinary draft survives, but on the very same bytes at the project's cache.json, eval returns 0 and replaces the entire trace with cache entries. At replays.log a passing verify appends JSON to the input: it no longer parses. No links or races. Refuse a trace colliding with a managed output before writing, or bypass that cache and refuse the conflicting log before running.

### reviewer-7-F4 · major · An unterminated log tail swallows the next replay

Fvtrace/Cli.lean:255–263 appends a record plus LF under the file lock without first ending a pre-existing partial line. Replay Log (kernel.md:64) requires one line per attempt, intact prior events and skipping only the damaged line. Proof A: after a truncated last event, the next successful verify returns 0 but --log --json loses it. A complete last entry lacking only LF loses both it and the new one. The prior parallel-writer + blank-line fixes (review-maintain-fvapi-readiness.md L2.1–L2.2) do not cover an interrupted append. Under the same lock add LF if the non-empty log does not end in LF, or report an append failure instead of silent success.

### reviewer-7-F5 · minor · The announced replay is not visible until after it runs

Fvtrace/Cli.lean:360–361 calls note, then starts the verifier without flushing the chosen stream. kernel.md:60 Run: “each command printed (terminal-safe) before it runs”. Proof A: with stdout to an ordinary log the verifier reads that log at start, exits 7 because “running” is not there, yet both commands eventually emit that same text. Flush the announcement stream before Replay.run (including the --json stderr branch).

### reviewer-7-F6 · minor · A withdrawn action loses the stale-view response

Fvtrace/Server.lean:194–198 returns a tagged 400 action before :206–208 tests whether the caller named another view. server.md Routes and kernel.md:128 V-serve: a request naming another view gets 409 view. Proof A: start with an offered suppose:O2, change O2 to violated and reuse the earlier view. Details see the change, the now-refused action returns 400 under a new view. F20 covered the tag, not mismatch precedence. On refusal compare the supplied view with v0 before returning badAction; keep a matching view's 400. The GUI currently sends this header only with details (web/app.js:534,679,726); this is an API mismatch.

### reviewer-7-F7 · major · A valid long-form IPv6 address produces a link that does not open

Fvtrace/Cli.lean:1029,1169 and Fvtrace/Server.lean:120–121. Decisions GUI access + server.md Bind/Link: --host takes a concrete address and prints a usable link. Proof A: the same local address written ::1 and 0:0:0:0:0:0:0:1 binds in both cases. Standard fetch of the printed GUI URL's origin gives 200 then 421. Browser URL processing serializes both as [::1]; the server expects the original spelling. Use browser-canonical address formatting for the printed URI and configured address. No IPv6 reachability beyond local loopback tested.

### reviewer-7-F8 · minor · The stated unreadable-artifact rule is not the behavior

Fvtrace/Receipt.lean:70,83,89,126. Exact .claude/rules/lean.md:26 “an unreadable artifact = `missing` → stale”; .agent/contracts/units.md:288 “symlink escape, unreadable”. Proof A: an ordinary mode-000 evidence file with searchable parents has readable metadata; opening its contents fails, eval exits 2, no verdict. check and pin also exit 2 (“permission denied (error code: 13)”). Tests/Receipt.lean:71–91 and Tests/CliStore.lean cover missing, changed, folders and links, not this permissions case. server.md I/O already expects unexpected evidence I/O errors; narrow the overbroad rule and audit to metadata failures vs read errors, or make the behavior match it. Prior CORR-F8 concerned folders, not an unreadable file.

### reviewer-7-F9 · minor · The notice round-trip property can pass without encoding a notice

Tests/Notices.lean:120–133 (especially “notices codec property: generated exit code”) pins a trace that :111–113 pinned already. Since Cli.lean:477 skips a no-change write, the test reads its own input. V / Verification integrity, G-codec, units.md:282. Proof B changes the encoder's first generated reason (1 + 1664525 + 1013904223 = 1015568749) to timeout; the selected tests remain green, a forced rewrite emits the wrong reason. Exercise actual decode → encode → decode, or remove a statementDigest before pin and assert it was written along with the original notice.

### reviewer-7-F10 · minor · The batch oracle counts the items but does not compare their contents

Tests/Details.lean:46–52 checks the envelope and length, Tests/CliStore.lean:401–404 the schema. units.md:292 claims a property for V-complete, but the page and server never implement this CLI-only path. Proof B: renaming raisedBy only inside Evaluate.completeWith leaves the selected checks green; the output has wrongKey instead. Compare ordered items and their complete payloads with the corresponding V-details payloads over the seeded scenarios (independent of completeWith).

### reviewer-7-F11 · minor · The view regression test changes the command as well as its notice

Tests/Server.lean:175–217 changes trace text, not a binding with fixed trace bytes or a notice with fixed review digest. :237–255 compares distinct caches with fresh locks. units.md:98 “trace + evidence changes” and :294 “each answer byte-compared” overstate this suite. The GUI does test an evidence edit (tests/e2e/gui.spec.js:234–248). But its notice case :667–685 calls withNotices (:627–630), which also introduces command ["true"] into an O1 previously without replay (jq '.facts[0].evidence|has("replay")' examples/synthetic/trace.json → false). That changes the ordinary digest even if notices are omitted. V-serve + P-cache: the view must include notices and binding reasons. Proof B drops notices from Session.viewOf; selected native checks and both GUI transitions stay green while the served reply after a notice-only edit stays at timeout and the CLI reads exit 7. Add same-server transitions for notice-only and evidence-only edits, compare fresh CLI bytes, view change and 409 on a stale header. No such current-product divergence observed on the unmodified binary.

### reviewer-7-F12 · minor · Rewording the source of a reuse has no receipt oracle

Tests/Receipt.lean:92–104 and Tests/Fields.lean:61–71,131–145 do not test binding a reuse to its source. units.md:287 “each covered field's rewording stales” explicitly includes that source; kernel.md:52 binds its id, subject, kind and text. C replaces just the source text with an empty constant in the manifest: 396/396 selected checks still pass but an actual changed source now leaves I proved instead of stale. The old CORR-F10 test at Tests/Engine.lean:309–315 checks that an envelope keeps instantiates, not receipt freshness. Pin a verified instantiation on another existing subject and vary the source fields; compare digests against a separate canonical manifest.

### reviewer-7-F13 · minor · Contract names and coverage claims do not match the service

S; exact rg -Fn anchors:

- .agent/contracts/kernel.md:64 “argv + stderr tails live here alone” contradicts the required replay.command in the trace and § V-env. Fvtrace/Encode.lean:44–46 and Fvtrace/Evaluate.lean:58 emit it; Fvtrace/Export.lean:131–137 includes the trace and envelope. The replay log and captured stderr, not the declared command, stay separate.
- .agent/contracts/kernel.md:121 “for one action on request + as the test oracle” attributes both to Evaluate.actionsWith. Fvtrace/Evaluate.lean:147–160 builds *all* lists; :183–211 expandWith computes one.
- .agent/contracts/kernel.md:151 “Snapshot.ofLoaded” = Fvtrace/Export.lean:131 Export.snapshot. .agent/contracts/units.md:53 “every action + every pair of actions” vs Tests/Snapshot.lean:59–68 (all single pre-expanded overrides and unordered distinct pairs of suppose actions alone).
- .agent/contracts/units.md:289 “Tests/Replay 227 lines, Tests/Notices 644 lines” vs wc -l Tests/{Replay,Notices}.lean → 233, 642.

Narrow these claims and remove moving line counts.

### reviewer-7-F14 · minor · Batch serialization derives the same experiment lists twice

Fvtrace/Evaluate.lean:301–303 builds each closure and its raises for the reverse index; :306 calls experimentLists, which repeats both at :125–129. The first block's “Each experiment's raised facts once” holds only inside that index. Fvtrace/Answers/Fast.lean:39,106–109 does not cache these lists; the forest is shared, not each answer. K / late.md Review: reuse derived values. In one traversal, compute the experiment payload and update the index from the same raises; keep order and the V-complete output exemption. No timing claim.

### reviewer-7-F15 · minor · No gate assertion for the normal response header wording

L-server7 / late.md Engineering deterministic checks. Fvtrace/Server.lean:64–68,241–244 emits the specified headers, also seen live on successful and error replies. The 413 check tests the absence of one header only (tests/e2e/access.spec.js:146–160); this is not a check of any handler response. Prior F19 established the framing exception. Source proof: positive control expects one Cache-Control line, matched at :68 (rc 0); the second search finds no assertion (rc 1); the last matches only :146 (rc 0).

```sh
rg -Fin 'Cache-Control' Fvtrace/Server.lean; echo control=$?
rg -in --hidden 'cache-control|no-store|nosniff|x-frame-options|referrer-policy|no-referrer|cross-origin-(opener|resource)-policy|fixedHeaders' Tests tests tools .github *.lean; echo tests=$?
rg -in --hidden 'content-security-policy' Tests tests tools .github *.lean;echo csp=$?
```

Add an exact response-wording check in the existing HTTP tests, distinct from the framing case. Only wording assessed; no change to access or header rules planted.

### reviewer-7-F16 · minor · Worker cleanup works but a leftover does not fail the test

tests/e2e/fvtrace-server.js:31–34,99–102, .claude/rules/server.md:21 “every server + temporary folder it makes ends with the worker's normal exit at the latest”. L-server9 / late.md Engineering. Prior L-srv9 passed; the original manual timeout probe (maintain-deferred-6.md:13) still works. New evidence D: a disposable helper skips one folder removal, retains server shutdown and unregisters the folder. The same Playwright case still passes with a folder left; no gate step checks these temp folders. Commit a lifecycle probe for ordinary close and interrupted workers, assert both the folder and listener are gone. This is a check gap, not a leak seen in unmodified code.

## Register

- Fvtrace/Replay.lean:87–89,105–113: the stdout drain task’s IO result is discarded. An exceptional read could leave only a prefix for the digest. No controlled pipe read failure reproduced; distinguish this from a verifier exit in a test seam.
- Fvtrace/Evaluate.lean:93–98: qualifiersWith renders a creator title, then labelJson compares against a recreated title string just to replace it with a token. A long title shared by many prospective claims is extra work; no measured bound violation.

## Obstacles

- Lean documentSymbol returned no symbols on Fvtrace/Replay.lean; JavaScript symbols worked. Used full Read + rg and git history. Recovered clipped display sections from the retained full reads. Local regex queries failed on escaping (unclosed group, hidden control); corrected both before use.
- vflab: initial sync moved to background, then rc 0. Remote rg unavailable; used grep. leanc -v briefly created a.out there; the following sync removed it (test ! -f a.out passed). First overlay omitted objects due to escaping; second lacked package metadata (ld.lld undefined initialize_fvtrace_Fvtrace_Evaluate; repeated linker diagnostics clipped). Corrected both, B compiled and linked. All overlays temporary; no target edits.
- Check limits: read all 18 M4 files plus pertinent caller/callee paths. Archive searches scoped to review-* and maintain-* ledgers and relevant matched passages; some exploratory previews capped. MAIN owns full gates, CI, fuzz and mutation campaigns, timing, release and the security reading. No manual test on macOS or Windows, no GUI opener launch (brief: --no-browser), no real pre-bind race or arbitrary interleavings. Ran proxy and specific transition specs rather than all e2e or all access cases; no alteration to access or header rules. F15 is a source-coverage observation with an explicit search scope. Did not force an exceptional stdout drain failure, measure the creator-title cost or prove the launch evaluation is reused rather than recomputed.
- No unresolved design decision requested of MAIN beyond adjudicating the findings. I interpret a named stale view as overriding an action refusal once its source view exists (F6); the current GUI only sends the header with details. For F8 I favor narrowing the text, given the existing I/O error contract.

## C/K/S/V by file group

The seeded M4 rows above give totals across these groups. F-numbers here refer to reviewer-7 findings. A pass concerns this review’s scope, not all possible inputs.

| Group at 3a01d43 | C | K | S | V | Basis |
|---|---|---|---|---|---|
| Receipt + Receipt/Basic + digest cache; Tests/Receipt | F3 | pass | F8, F12 | F12 | Fact, entailment, restated result, instantiation and exclusion manifests; file and binding indexes; independently checked a simple manifest and review digest; A, C. |
| Replay + Render; Tests/Replay, Tests/Notices; CLI persistence | F3–F5 | pass | F13 | F9 | argv, deadline, two drain tasks, tail decoding, text escape paths, notice transitions, position, repeated pin, writes, append + readback. Native replay, notices and log suites; A, B. |
| Evaluate + Request; Tests/Evaluate | pass | F14 | F2, F13, F14 | F10 | Parse, order, action ceiling and expansion, lists, projections and complete; synthetic and exclusion fixture, B. |
| Session + Snapshot; Tests/Snapshot | F3 | pass | F2, F13 | F11 | Trace bounds, binding and review, view key, stateful request order, export serializer, snapshot parity suite. |
| Server; Tests/Server; CLI bind and launch | F6, F7 | F1 | F2, F11 | F11, F15 | Method/status/wording, code order, lock, cache, invalidation, startup, real address and view checks, A/B. |
| access.spec.js + proxy.spec.js + fvtrace-server.js | pass | pass | pass | F15, F16 | Read full tests and serve-link helper, traced Playwright discovery; ran proxy, direct exit and timeout/leftover controls. |

**Original tests, not the plants.** On the brief’s build host with temporary FVTRACE_HOME: `FVTRACE_TEST_AREAS=cli,cli-store,assets,receipt,fields,fields-native,details,evaluate,server,server-native,replay-pure,replay,notices,notices-codec,notices-matrix,notices-review,notices-surfaces,notices-domain,notices-log,notices-fresh,notices-duplicate,notices-refusal,notices-boundary,snapshot,snapshot-native .lake/build/bin/fvtrace-tests` → 890/890, rc 0; `pnpm exec playwright test tests/e2e/proxy.spec.js --workers=1 --reporter=dot` (temporary output dir) → 3 passed, rc 0. Mutation history: prior review ledger :104, units.md:302–316 and changed-file commits 36349ab, eb07121, 92a8cd9, 75b3b00. No weakened assertion identified in the M4 delta. Full fresh credit is MAIN’s B11, not claimed here. The temporary negative controls below are **not** full-gate runs.

## Reproducers

### Proof A — real CLI and server

From the review base, on the frozen tree and its primed binaries:

```bash
bash .scratch/review/vf.sh reviewer-7 "$(cat <<'CMD'
python3 -I - <<'PY'
from pathlib import Path
import json, tempfile, subprocess as sp, os, shutil, hashlib
D=tempfile.TemporaryDirectory()
d=Path(D.name); os.environ['FVTRACE_HOME']=str(d/'home')
project=Path(shutil.copytree('examples/synthetic/project', d/'p'))
def run(*args):
    return sp.run(['.lake/build/bin/fvtrace',*args,'--project',project],capture_output=True,timeout=25)
t=Path(run('path').stdout.decode().strip()); t.parent.mkdir(parents=True)
a=json.loads(Path('examples/synthetic/trace.json').read_bytes())
e=a['facts'][0]['evidence']; lg=t.parent/'replays.log'
def save(): t.write_text(json.dumps(a))
import sys, http.client, urllib.parse, socket
f='.lake/build/bin/fvtrace'
empty=hashlib.sha256(b'').hexdigest()
e['replay']={'command':['true'],'output':empty}
save()
def check(tag,actual,expected):
    print('PASS' if actual==expected else 'FAIL',tag,actual,'want',expected)
    return int(actual!=expected)
fail=0
# Staggered CLI sessions after a replay log ends without its LF.
assert run('verify','--run').returncode==0
one=lg.read_bytes(); assert one.endswith(b'\n')
for tail in [b'', b'{"at":', one.rstrip(b'\n')]:
    lg.write_bytes(one+tail)
    rc=run('verify','--run').returncode
    r=run('verify','--log','--json')
    fail+=check('append after '+('clean' if not tail else 'partial' if tail.endswith(b':') else 'complete without LF'),(rc,r.returncode,len(json.loads(r.stdout)['runs'])),(0,int(tail.endswith(b':')),2+int(tail.endswith(b'}'))))
# Explicit draft in the project's data entry; no symlinks.
for file in ['draft.json','cache.json','replays.log']:
    p=t.with_name(file);p.write_bytes(t.read_bytes());before=p.read_bytes()
    args=['verify','--run'] if file=='replays.log' else ['eval']
    r=run(*args,'--trace',p)
    fail+=check('explicit '+file+' rc='+str(r.returncode),p.read_bytes()==before,True)
lg.unlink()
# An external reader can see which command is running before the verifier starts.
for c,flag in [('verify','--run'),('pin','--replay')]:
    report=d/'report'
    e['replay']['command']=['python3','-I','-c',"import pathlib,sys;sys.exit(0 if b'running' in pathlib.Path('../report').read_bytes() else 7)"]
    save()
    with report.open('wb') as out:
        r=sp.run([f,c,flag,'--project',project],stdout=out,stderr=sp.PIPE)
    fail+=check(c+' printed first',(r.returncode,b'running' in report.read_bytes()),(0,True))
# A current action is withdrawn before the page's next request.
with sp.Popen([f,'serve','--port','0','--no-browser','--project',project],stdout=sp.PIPE,text=True) as proc:
    try:
        u=urllib.parse.urlsplit(next(x for x in proc.stdout if x.startswith('Open ')).split()[1]);token=urllib.parse.parse_qs(u.fragment)['token'][0]
        def ask(extra,view=None):
            conn=http.client.HTTPConnection('127.0.0.1',u.port,timeout=15)
            h={'Authorization':'Bearer '+token,'Content-Type':'application/json'}
            if view:h['X-Fvtrace-View']=view
            conn.request('POST','/api/answer',json.dumps({'whatif':'',**extra}),h)
            r=conn.getresponse();v=r.getheader('X-Fvtrace-View');data=json.loads(r.read());conn.close();return r.status,v,data
        code,v,env=ask({});assert code==200 and v and 'suppose:O2' in [x['id'] for x in env['actions']]
        next(x for x in a['facts'] if x['id']=='O2')['status']='violated';save()
        for key,ref in [('details','claim:C2'),('action','suppose:O2')]:
            code,new,resp=ask({key:ref},v)
            fail+=check('stale '+key,(code,new!=v,resp['problem']['kind']),(409,True,'view'))
    finally:proc.terminate();proc.wait(timeout=10)
# WHATWG URL canonicalization on the link as printed; no credentials needed to GET a GUI file.
for host in ['::1','0:0:0:0:0:0:0:1']:
    with sp.Popen([f,'serve','--port','0','--no-browser','--host',host,'--project',project],stdout=sp.PIPE,text=True) as proc:
        try:
            origin=next(x for x in proc.stdout if x.startswith('Open ')).split()[1].split('#')[0]
            code=sp.check_output(['node','-e','fetch(process.argv[1]).then(r=>console.log(r.status))',origin],timeout=15)
            fail+=check('GET '+host,int(code),200)
        finally:proc.terminate();proc.wait(timeout=10)
# Mode with searchable folders and a regular file that cannot be opened for reading (non-root).
p=project/e['artifacts'][0]['path'];p.chmod(0)
try:
    r=run('eval');fail+=check('unreadable evidence',(r.returncode,json.loads(r.stdout)['facts'][0]['effective'] if r.stdout else None),(0,'stale'))
finally:p.chmod(0o600)
sys.exit(bool(fail))
PY
CMD
)"
```

Relevant output (rc 1):

```text
PASS append after clean (0, 0, 2) want (0, 0, 2)
FAIL append after partial (0, 1, 1) want (0, 1, 2)
FAIL append after complete without LF (0, 1, 1) want (0, 0, 3)
PASS explicit draft.json rc=0 True want True
FAIL explicit cache.json rc=0 False want True
FAIL explicit replays.log rc=0 False want True
FAIL verify printed first (1, True) want (0, True)
FAIL pin printed first (1, True) want (0, True)
PASS stale details (409, True, 'view') want (409, True, 'view')
FAIL stale action (400, True, 'action') want (409, True, 'view')
PASS GET ::1 200 want 200
FAIL GET 0:0:0:0:0:0:0:1 421 want 200
FAIL unreadable evidence (2, None) want (0, 'stale')
```

### Proof B — focused negative controls

From the review base, on the frozen tree and its primed binaries:

```bash
bash .scratch/review/vf.sh reviewer-7 "$(cat <<'CMD'
set -eu
D=$(mktemp -d);export D FVTRACE_HOME="$D/h";trap 'rm -rf "$D"' EXIT
mkdir -p "$D/Fvtrace"
sed '42s/str x.reason/str (if x.reason == "exit 1015568749" then "timeout" else x.reason)/' Fvtrace/Encode.lean > "$D/Fvtrace/Encode.lean"
sed '308s/"raisedBy"/"wrongKey"/' Fvtrace/Evaluate.lean > "$D/Fvtrace/Evaluate.lean"
sed '165s/Evaluate.noticesJson l.scenario.trace/[]/' Fvtrace/Session.lean > "$D/Fvtrace/Session.lean"
for m in Encode Evaluate Session; do
  x="$D/Fvtrace/$m"
  ! cmp -s "$x.lean" "Fvtrace/$m.lean" || exit 9
  sed -E 's#"[^"]*/[.]lake/build/#".lake/build/#g' ".lake/build/ir/Fvtrace/$m.setup.json" > "$x.json"
  lake env lean --root="$D" --setup="$x.json" -c "$x.c" "$x.lean"
  grep -q "initialize_fvtrace_Fvtrace_$m" "$x.c" || { echo "wrong package $m"; exit 4; }
  lake env leanc -O2 -DLEAN_EXPORTING -c "$x.c" -o "$x.o"
done
for exe in fvtrace-tests fvtrace; do
  sed -E -e "s|^\".*/[.]lake/build/|\"$PWD/.lake/build/|" -e "s#^\".*/ir/Fvtrace/(Encode|Evaluate|Session)[.]c[.]o[.]export\"#\"$D/Fvtrace/\\1.o\"#" ".lake/build/bin/$exe.rsp" > "$D/$exe.rsp"
  n=$(grep -cF "$D/Fvtrace/" "$D/$exe.rsp");echo "$exe overlays=$n";test "$n" = 3
  "$(lean --print-prefix)/bin/clang" -o "$D/$exe" @"$D/$exe.rsp"
done
export FVTRACE_TEST_AREAS=details,evaluate,cli-store,notices,notices-codec,server,server-native; if "$D/fvtrace-tests"; then echo areas=0; else echo areas=$?; exit 2; fi
mkdir -p "$D/tests/e2e" "$D/.lake/build/bin" "$D/tools"
cp package.json playwright.config.mjs "$D"
cp tests/e2e/{gui.spec.js,selectors.js,fvtrace-server.js} "$D/tests/e2e"
cp tools/serve-link.mjs "$D/tools"
ln -s "$PWD/node_modules" "$D/node_modules"
ln -s "$PWD/examples" "$D/examples"
ln -s "$D/fvtrace" "$D/.lake/build/bin/fvtrace"
export TMPDIR="$D"
pnpm exec playwright test --config "$D/playwright.config.mjs" -g 'a notice written while|details follow the evidence' --workers 1 --reporter=dot --output="$D/pw" > "$D/result" 2>&1 || { grep -E 'failed|passed|timed out|Error:|Error in' "$D/result" | head -10;exit 2; }
tail -3 "$D/result"
python3 -I - <<'PY'
from pathlib import Path
import json,os,subprocess as s,http.client,urllib.parse
p=Path(os.environ['D']); t=p/'t'; app=str(p/'fvtrace'); project='examples/synthetic/project'
a=json.loads(Path('examples/synthetic/trace.json').read_bytes());e=a['facts'][0]['evidence']
e['replay']={'command':['true'],'failed':{'date':'2026-01-01','reason':'exit 1015568749'}}
def save(): t.write_text(json.dumps(a))
def run(*args): return s.check_output([app,*args,'--trace',t,'--project',project])
save();pre=t.stat().st_ino;run('pin');print('pin seeded test wrote',pre!=t.stat().st_ino)
b=json.loads(run('eval','--complete'));print('fact list item fields',list(b['items'][-1]))
del e['statementDigest'];save();run('pin');print('forced receipt rewrite reason',json.loads(t.read_bytes())['facts'][0]['evidence']['replay']['failed']['reason'])
with s.Popen([app,'serve','--port','0','--no-browser','--trace',t,'--project',project],stdout=s.PIPE,text=True) as proc:
    try:
        u=urllib.parse.urlsplit(next(x for x in proc.stdout if x.startswith('Open ')).split()[1]);token=urllib.parse.parse_qs(u.fragment)['token'][0]
        def query():
            con=http.client.HTTPConnection('127.0.0.1',u.port,timeout=15); con.request('POST','/api/answer','{"whatif":""}',{'Authorization':'Bearer '+token,'Content-type':'application/json'});res=con.getresponse(); data=json.loads(res.read());con.close();assert res.status==200;return res.getheader('X-Fvtrace-View'),data['notices'][0]['reason']
        v,r=query();a=json.loads(t.read_bytes());a['facts'][0]['evidence']['replay']['failed']['reason']='exit 7';save();v2,r2=query();print('notice edit changed view', v!=v2,'server',r2,'eval',json.loads(run('eval'))['notices'][0]['reason'])
    finally:proc.terminate();proc.wait(timeout=10)
assert v!=v2 and 'raisedBy' in b['items'][-1] and r=='exit 1015568749', 'targeted tests passed with three broken outputs'
PY
CMD
)"
```

Relevant output (rc 1):

```text
fvtrace-tests overlays=3
fvtrace overlays=3
467/467 checks passed (slowest: cli-store 1835 ms, details 82 ms, notices 52 ms)
areas=0
Running 2 tests using 1 worker
··
  2 passed (5.8s)
pin seeded test wrote False
fact list item fields ['item', 'wrongKey']
forced receipt rewrite reason timeout
notice edit changed view False server timeout eval exit 7
Traceback (most recent call last):
  File "<stdin>", line 18, in <module>
AssertionError: targeted tests passed with three broken outputs
```

### Proof C — reuse manifest control

From the review base, on the frozen tree and its primed binaries:

```bash
bash .scratch/review/vf.sh reviewer-7 "$(cat <<'CMD'
set -eu
D=$(mktemp -d);export D FVTRACE_HOME="$D/h";trap 'rm -rf "$D"' EXIT
mkdir -p "$D/Fvtrace"
sed '52s/factBrief s/factBrief { s with text := "" }/' Fvtrace/Receipt.lean > "$D/Fvtrace/Receipt.lean"
for m in Receipt; do
  x="$D/Fvtrace/$m"
  ! cmp -s "$x.lean" "Fvtrace/$m.lean" || exit 9
  sed -E 's#"[^"]*/[.]lake/build/#".lake/build/#g' ".lake/build/ir/Fvtrace/$m.setup.json" > "$x.json"
  lake env lean --root="$D" --setup="$x.json" -c "$x.c" "$x.lean"
  grep -q "initialize_fvtrace_Fvtrace_$m" "$x.c" || { echo "wrong package $m"; exit 4; }
  lake env leanc -O2 -DLEAN_EXPORTING -c "$x.c" -o "$x.o"
done
for exe in fvtrace-tests fvtrace; do
  sed -E -e "s|^\".*/[.]lake/build/|\"$PWD/.lake/build/|" -e "s#^\".*/ir/Fvtrace/(Receipt)[.]c[.]o[.]export\"#\"$D/Fvtrace/\\1.o\"#" ".lake/build/bin/$exe.rsp" > "$D/$exe.rsp"
  n=$(grep -cF "$D/Fvtrace/" "$D/$exe.rsp");echo "$exe overlays=$n";test "$n" = 1
  "$(lean --print-prefix)/bin/clang" -o "$D/$exe" @"$D/$exe.rsp"
done
FVTRACE_TEST_AREAS=receipt,fields,fields-native,engine,check,evaluate,server-native,cli-store "$D/fvtrace-tests"
python3 -I - <<'PY'
from pathlib import Path
import json, tempfile, subprocess as sp, os, shutil, hashlib
D=tempfile.TemporaryDirectory()
d=Path(D.name); os.environ['FVTRACE_HOME']=str(d/'home')
project=Path(shutil.copytree('examples/synthetic/project', d/'p'))
def run(*args):
    return sp.run(['.lake/build/bin/fvtrace',*args,'--project',project],capture_output=True,timeout=25)
t=Path(run('path').stdout.decode().strip()); t.parent.mkdir(parents=True)
a=json.loads(Path('examples/synthetic/trace.json').read_bytes())
e=a['facts'][0]['evidence']; lg=t.parent/'replays.log'
def save(): t.write_text(json.dumps(a))
a['subjects'].append(dict(id='T',kind='existing',title='Other'))
a['facts'].append(dict(a['facts'][0],id='I',kind='instantiation',instantiates='O1',subject='T'))
for exe in ['.lake/build/bin/fvtrace',os.environ['D']+'/fvtrace']:
    save()
    def call(*args):return sp.check_output([exe,*args,'--project',project])
    call('pin');z=json.loads(t.read_bytes());z['facts'][0]['text']+=' revision';t.write_text(json.dumps(z))
    fact=json.loads(call('eval'))['facts'][-1];print(Path(exe).parent.name,fact['effective'],fact['receipt']['reasons']);assert fact['effective']=='stale'
PY
CMD
)"
```

Relevant output (rc 1):

```text
fvtrace-tests overlays=1
fvtrace overlays=1
396/396 checks passed (slowest: cli-store 4805 ms, receipt 47 ms, server-native 44 ms)
bin stale ['statement-changed']
tmp.1te3qsRe2H proved []
Traceback (most recent call last):
  File "<stdin>", line 18, in <module>
AssertionError
```

### Proof D — harness cleanup control

From the review base, on the frozen tree and its primed binaries:

```bash
bash .scratch/review/vf.sh reviewer-7 "$(cat <<'CMD'
set -eu
D=$(mktemp -d); export D TMPDIR="$D" FVTRACE_HOME="$D/h";trap 'rm -rf "$D"' EXIT
mkdir -p "$D/tests/e2e" "$D/.lake/build/bin" "$D/tools"
cp package.json playwright.config.mjs "$D"
cp tests/e2e/{proxy.spec.js,fvtrace-server.js} "$D/tests/e2e"
cp tools/serve-link.mjs "$D/tools"
ln -s "$PWD/node_modules" "$D/node_modules"
ln -s "$PWD/examples" "$D/examples"
ln -s "$PWD/.lake/build/bin/fvtrace" "$D/.lake/build/bin/fvtrace"
# Test teardown after normal exit of a worker that never called close().
cat >"$D/tests/e2e/teardown.spec.js" <<'JS'
import {test} from '@playwright/test';
import {serveFvtrace} from './fvtrace-server.js';
import {writeFileSync} from 'node:fs';
test('explicit timeout control',async()=>{
  const w=await serveFvtrace();
  writeFileSync(process.env.D+'/pid', JSON.stringify([new URL(w.url).port,w.project]));
  test.setTimeout(2000);
  try { await new Promise(()=>{}); } finally { await w.close(); }
});
JS
pw(){ pnpm exec playwright test --config "$D/playwright.config.mjs" -g "$1" --workers 1 --reporter=dot --output="$D/pw" >"$D/result" 2>&1; }
if pw 'explicit timeout control'; then exit 2;fi
grep -Em1 'timeout.*exceeded' "$D/result"
python3 -I - <<'PY'
import json,os,pathlib,socket
d=pathlib.Path(os.environ['D']);port,project=json.loads((d/'pid').read_bytes());assert not pathlib.Path(project).parent.exists()
with socket.socket() as s: assert s.connect_ex(('127.0.0.1',int(port)))!=0
print('worker exit after timeout: no project, port closed')
PY
pw 'on the network'; tail -1 "$D/result"
test "$(find "$D" -name 'fvtrace-e2e-*' -type d | wc -l)" -eq 0
sed '101s/await rm(dir, { recursive: true, force: true });/void dir;/' tests/e2e/fvtrace-server.js >"$D/tests/e2e/fvtrace-server.js"
pw 'on the network';tail -1 "$D/result"
n=$(find "$D" -type d -name 'fvtrace-e2e-*' | wc -l);echo "folders left by plant: $n, want 0";test "$n" -eq 0
CMD
)"
```

Relevant output (rc 1):

```text
Test timeout of 2000ms exceeded.
worker exit after timeout: no project, port closed
  1 passed (2.0s)
  1 passed (2.0s)
folders left by plant: 1, want 0
```

reviewer-7-DONE-1
