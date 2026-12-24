import Fvtrace
import Tests.Harness

namespace Tests.Server
open Tests Fvtrace Fvtrace.Server

def token : String := "0123456789abcdef0123456789abcdef"

def cfgAt (dir : System.FilePath) : Config :=
  { target := { trace := dir / "trace.json", project := dir, entry := dir / "entry" },
    explicit := false, token, hosts := Cli.loopbackHosts 8718 }

def req (path : String) (authorization : Option String := none)
    (host : Option String := some "fvtrace.localhost:8718") (method : Std.Http.Method := .get) :
    Req :=
  { method, path, host, authorization }

def bearerOk : Option String := some s!"Bearer {token}"

/-- A reply's body as text (bodies are UTF-8 bytes). -/
def bodyText (r : Reply) : String := (String.fromUTF8? r.body).getD ""

/-- (status code, a header's value, body) of a decided reply; `answer v` as status 1 (a sentinel:
no HTTP status). -/
def outcome (a : Action) (header : String := "") : Nat × Option String × String :=
  match a with
  | .reply r => (r.status.toCode.toNat, r.headers.lookup header, bodyText r)
  | .answer v => (1, v, "")

def body (r : Reply) : Option Json.Value := (Json.parse r.body).toOption

/-- The text at `key` of a reply that is a problem and nothing else. -/
def problemField (key : String) (r : Reply) : Option String :=
  match body r with
  | some (.obj [("problem", .obj ps)]) => match ps.lookup key with
    | some (.str s) => some s
    | _ => none
  | _ => none

def problemKind : Reply → Option String := problemField "kind"

def problemMessage : Reply → Option String := problemField "message"

def decidedKind : Action → Option String
  | .reply r => problemKind r
  | _ => none

/-- Record problems in the GUI's words (user rulings): on this computer the command to run; on a
page others read (`--token-file`, `--host`) the person who acts, no command. -/
def problemTextTests : TestM Unit := do
  let cases : List (Session.Problem × String × String × String) := [
    (.noTrace "/p", "no-trace", "This project has no claims and facts on record yet. ",
      "To start, run fvtrace init in the project folder."),
    (.unreadable "/p/t.json" "is a folder", "unreadable",
      "The claims and facts on record cannot be read. ",
      "To see why, run fvtrace check in the project folder."),
    (.undecodable "/p/t.json" #[], "invalid", "The claims and facts on record have errors. ",
      "To see them, run fvtrace check in the project folder."),
    (.illFormed "/p/t.json" [], "invalid", "The claims and facts on record have errors. ",
      "To see them, run fvtrace check in the project folder.")]
  for (p, kind, problem, command) in cases do
    let here := problemReply false p
    let shared := problemReply true p
    let act := match kind with
      | "no-trace" => "record them" | "unreadable" => "see why" | _ => "see them"
    checkEq s!"server: {kind} on this computer names the command"
      (here.status.toCode, problemKind here, problemMessage here)
      (409, some kind, some (problem ++ command))
    checkEq s!"server: {kind} on a page others read names who acts, no command"
      (shared.status.toCode, problemKind shared, problemMessage shared)
      (409, some kind,
        some (problem ++ s!"The person who runs fvTrace for this project can {act}."))

/-- Access, host + routing decisions (no I/O). -/
def pureTests : TestM Unit := do
  problemTextTests
  let c := cfgAt "/nowhere"
  checkEq "server: the body cap = 16 MiB + 1 KiB (kernel.md V-serve)" bodyCap
    (16 * 1024 * 1024 + 1024)
  checkEq "server: only GET" (outcome (decide c (req "/" (method := .post))) "Allow")
    (405, some "GET", "Only GET is served.\n")
  -- The answer route (kernel.md V-serve): POST alone, the token before the body is read.
  checkEq "server: the answer route takes POST alone"
    (outcome (decide c (req "/api/answer" (authorization := bearerOk))) "Allow")
    (405, some "POST", "Only POST is served.\n")
  checkEq "server: a POST with the token reaches the answer, with its view"
    (outcome (decide c { req "/api/answer" (authorization := bearerOk) (method := .post) with
      view := some "v1", contentType := some "application/json" })) (1, some "v1", "")
  -- Only JSON (kernel.md V-serve): behind a login proxy that adds the token, another site's form
  -- or `text/plain` post would otherwise reach the engine; a JSON body needs a preflight.
  let typed := fun (ct : Option String) (token : Option String) =>
    let a := decide c { req "/api/answer" (authorization := token) (method := .post) with
      contentType := ct }
    ((outcome a).1, decidedKind a)
  for ct in [none, some "text/plain", some "application/x-www-form-urlencoded",
      some "multipart/form-data; boundary=x", some "application/jsonx", some "text/json"] do
    checkEq s!"server: a POST with the token but Content-Type {ct} is refused"
      (typed ct bearerOk) (415, some "invalid")
  for ct in ["application/json; charset=utf-8", "Application/JSON", " application/json "] do
    checkEq s!"server: Content-Type {ct} reaches the answer" (typed (some ct) bearerOk).1 1
  checkEq "server: the token decides before the type (no credential learns the rule)"
    (typed (some "text/plain") none) (403, some "access")
  checkEq "server: a POST without the token is refused before its body is read"
    (let a := decide c (req "/api/answer" (method := .post)); ((outcome a).1, decidedKind a))
    (403, some "access")
  checkEq "server: a POST to a foreign Host is refused"
    (outcome (decide c (req "/api/answer" (authorization := bearerOk) (method := .post)
      (host := some "evil.example:8718")))).1 421
  checkEq "server: a foreign Host is refused on a GUI file too (DNS rebinding)"
    (outcome (decide c (req "/" (host := some "evil.example:8718")))).1 421
  checkEq "server: a missing Host is refused" (outcome (decide c (req "/" (host := none)))).1 421
  checkEq "server: the loopback names" (Cli.loopbackHosts 8718)
    ["fvtrace.localhost:8718", "localhost:8718", "127.0.0.1:8718", "[::1]:8718"]
  for h in Cli.loopbackHosts 8718 do
    checkEq s!"server: {h} is an allowed name" (outcome (decide c (req "/" (host := some h)))).1 200
  checkEq "server: another port's name is refused"
    (outcome (decide c (req "/" (host := some "fvtrace.localhost:9999")))).1 421
  -- A URL drops `http`'s default port (WHATWG URL Standard), so a browser's `Host` on port 80 names
  -- none (`new URL("http://fvtrace.localhost:80/").host` in Node).
  let on80 := { c with hosts := Cli.loopbackHosts 80 }
  for name in ["fvtrace.localhost", "localhost", "127.0.0.1", "[::1]"] do
    for h in [name, s!"{name}:80"] do
      checkEq s!"server: on port 80, {h} is an allowed name"
        (outcome (decide on80 (req "/" (host := some h)))).1 200
    checkEq s!"server: on another port, {name} without its number is refused"
      (outcome (decide c (req "/" (host := some name)))).1 421
  checkEq "server: on port 80, a foreign Host is refused"
    (outcome (decide on80 (req "/" (host := some "evil.example")))).1 421
  checkEq "server: a --host address on port 80" (Cli.served (some "192.168.1.5") 80)
    (["192.168.1.5:80", "192.168.1.5"], "http://192.168.1.5:80/")
  checkEq "server: a --host address on another port" (Cli.served (some "192.168.1.5") 8718)
    (["192.168.1.5:8718"], "http://192.168.1.5:8718/")
  checkEq "server: without --host, the loopback names + the page's own name" (Cli.served none 8718)
    (Cli.loopbackHosts 8718, "http://fvtrace.localhost:8718/")
  checkEq "server: the page loads without a credential (open-source code, no data)"
    (outcome (decide c (req "/"))).2.2 ((FvtraceWeb.files.lookup "/").map (·.2)).get!
  match decide c (req "/app.js") with
  | .reply r =>
    checkEq "server: a GUI module" (r.status.toCode, r.contentType)
      (200, "text/javascript; charset=utf-8")
  | _ => check "server: a GUI module" false
  checkEq "server: an unknown path" (outcome (decide c (req "/etc/passwd"))).1 404
  let refused := fun (name : String) (a : Action) =>
    checkEq name ((outcome a).1, decidedKind a) (403, some "access")
  refused "server: no credential, no claims" (decide c (req "/api/answer" (method := .post)))
  refused "server: a wrong token is refused"
    (decide c (req "/api/answer" (authorization := some "Bearer x") (method := .post)))
  let near := String.ofList (token.toList.take 31) ++ "0"
  refused "server: a token differing in one character is refused"
    (decide c (req "/api/answer" (authorization := some s!"Bearer {near}") (method := .post)))
  refused "server: a token prefix is refused"
    (decide c (req "/api/answer" (authorization := some s!"Bearer {token.take 8}")
      (method := .post)))
  refused "server: the token without its scheme is refused"
    (decide c (req "/api/answer" (authorization := some token) (method := .post)))
  checkEq "server: the GET evaluation route is gone (v2: POST /api/answer)"
    (outcome (decide c (req "/api/evaluation" bearerOk))).1 404
  checkEq "server: bearer parsing" (bearer "Bearer abc", bearer "Basic abc", bearer "bearer abc")
    (some "abc", none, none)
  check "server: equal secrets match" (sameSecret token token)
  check "server: unequal secrets differ" (!sameSecret token near && !sameSecret token "")

/-- `facts[id].receipt.current` of an envelope reply. -/
def receiptCurrent (r : Reply) (id : String) : Option Bool := do
  let .obj kvs ← body r | none
  let .arr fs ← kvs.lookup "facts" | none
  let .obj fk ← fs.find? (fun v => match v with
    | .obj fk => fk.lookup "id" == some (.str id)
    | _ => false) | none
  let .obj rk ← fk.lookup "receipt" | none
  let .bool b ← rk.lookup "current" | none
  pure b

/-- `POST /api/answer` = the CLI's answer, byte for byte; refusals by kind; the view header. -/
def answerTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    -- The synthetic study's own project folder: its receipts read current.
    let project ← IO.FS.realPath "examples/synthetic/project"
    let c := { cfgAt dir with target := { (cfgAt dir).target with project } }
    let cache ← IO.mkRef ({} : Receipt.Cache)
    let kept ← Std.Mutex.new ({} : Kept)
    IO.FS.writeBinFile c.target.trace (← IO.FS.readBinFile "examples/synthetic/trace.json")
    let repo : Store.Env := { home := dir / "home", cwd := ← IO.currentDir }
    let cli := fun (args : List String) => do
      let (_, out, _) ← capture (Cli.runIn repo (["eval", "--trace", c.target.trace.toString,
        "--project", project.toString] ++ args))
      return out
    let viewOf := fun (r : Reply) => r.headers.lookup "X-Fvtrace-View"
    for (body, args) in [("{\"whatif\":\"\"}", []),
        ("{\"whatif\":\"O2=checked\",\"details\":\"claim:C2\"}",
          ["--whatif", "O2=checked", "--details", "claim:C2"]),
        ("{\"whatif\":\"\",\"action\":\"plan:C2\"}", ["--action", "plan:C2"])] do
      let r ← answer c cache kept none body
      checkEq s!"server: {body} = fvtrace eval's bytes" (r.status.toCode, bodyText r)
        (200, ← cli args)
      check s!"server: {body} names its view" (viewOf r).isSome
    for (body, kind) in [("{\"whatif\":\"O9=proved\"}", "what-if"),
        ("{\"whatif\":\"\",\"action\":\"plan:C9\"}", "action"),
        ("{\"whatif\":\"\",\"details\":\"E9\"}", "item"), ("{}", "invalid"), ("[", "invalid"),
        ("{\"whatif\":\"O9=proved\",\"action\":\"x\",\"details\":\"y\"}", "what-if")] do
      let r ← answer c cache kept none body
      checkEq s!"server: {body} refused" (r.status.toCode, problemKind r) (400, some kind)
    let first ← answer c cache kept none "{\"whatif\":\"\"}"
    let refusedAction ← answer c cache kept (viewOf first)
      "{\"whatif\":\"\",\"action\":\"missing\"}"
    check "server: an evaluated action refusal carries its unexpanded view"
      (refusedAction.status.toCode == 400 && problemKind refusedAction == some "action" &&
        (viewOf first).isSome && viewOf refusedAction == viewOf first) (bodyText refusedAction)
    let moved ← answer c cache kept (some "00ff") "{\"whatif\":\"\",\"action\":\"missing\"}"
    checkEq "server: an action refused at another view than the page's = 409 view, naming the view"
      (moved.status.toCode, problemKind moved, viewOf moved) (409, some "view", viewOf first)
    for item in ["E9", "claim:missing", "fact:missing", "experiment:missing"] do
      let refused ← answer c cache kept (viewOf first)
        (Json.Value.obj [("whatif", .str ""), ("details", .str item)]).canonical
      check s!"server: an evaluated item refusal carries its view ({item})"
        (refused.status.toCode == 400 && (viewOf first).isSome &&
          viewOf refused == viewOf first) (bodyText refused)
    let same ← answer c cache kept (viewOf first) "{\"whatif\":\"\",\"details\":\"fact:O2\"}"
    checkEq "server: details for the page's view" same.status.toCode 200
    let other ← answer c cache kept (some "00ff") "{\"whatif\":\"\",\"details\":\"fact:O2\"}"
    checkEq "server: details for another view = 409 view" (other.status.toCode, problemKind other)
      (409, some "view")
    checkEq "server: an answer past the body cap = 413"
      ((← answerBody c cache kept none none).status.toCode) 413
    -- P-cache: an edited trace is read again (never a kept answer for old bytes).
    let before ← answer c cache kept none "{\"whatif\":\"\"}"
    let t ← IO.FS.readFile c.target.trace
    IO.FS.writeFile c.target.trace (t.replace "\"summary\": \"" "\"summary\": \"Edited. ")
    let after ← answer c cache kept none "{\"whatif\":\"\"}"
    checkEq "server: an edited trace = fvtrace eval's answer for the new bytes"
      (after.status.toCode, bodyText after) (200, ← cli [])
    check "server: the edit changed the answer (the kept one was not reused)"
      (bodyText after != bodyText before)
    IO.FS.writeFile c.target.trace t

/-- The evaluation route against a real project folder (SHA-256 over FFI: native suite). -/
def nativeTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let c := cfgAt dir
    let cache ← IO.mkRef ({} : Receipt.Cache)
    let requestOf := fun (w : Option String) =>
      some (Json.Value.obj [("whatif", .str (w.getD ""))]).canonical.toUTF8
    let kept ← Std.Mutex.new ({} : Kept)
    let ask := fun (w : Option String) => answerBody c cache kept none (requestOf w)
    let r ← ask none
    checkEq "server: no trace yet" (r.status.toCode, problemKind r) (409, some "no-trace")
    IO.FS.writeBinFile c.target.trace (← IO.FS.readBinFile "tests/fixtures/synthetic.trace.json")
    let r ← ask none
    checkEq "server: the envelope" r.status.toCode 200
    match ← Session.load c.target false none false (← IO.mkRef {}) with
    | .ok l => check "server: the route serves the session's envelope" (body r == some
        (Session.envelope l))
    | .error _ => check "server: the route serves the session's envelope" false
    -- Evidence is read again by default; `cached` (serve --cached) reuses a digest recorded for
    -- the same size + mtime (planted: "x").
    IO.FS.createDirAll (dir / "proofs")
    let proof := "theorem contrast_correct : True := trivial\n"
    IO.FS.writeFile (dir / "proofs" / "Contrast.lean") proof
    let fixture ← match decodeTrace (← IO.FS.readBinFile "tests/fixtures/synthetic.trace.json") with
      | .ok t => pure t
      | .error _ => throw (IO.userError "the fixture does not decode")
    let (pinned, _) ← Receipt.pin fixture dir (← IO.mkRef {})
    Cli.writeTrace c.target.trace pinned
    let real ← IO.FS.realPath (dir / "proofs" / "Contrast.lean")
    let m ← real.metadata
    let planted : Receipt.Cache :=
      ({} : Receipt.Cache).insert real.toString (m.byteSize, m.modified.sec, m.modified.nsec, "x")
    let fresh ← answerBody c (← IO.mkRef planted) (← Std.Mutex.new {}) none (requestOf none)
    checkEq "server: evidence is read again by default" (receiptCurrent fresh "O1") (some true)
    let reused ← answerBody { c with cached := true } (← IO.mkRef planted) (← Std.Mutex.new {}) none
      (requestOf none)
    checkEq "server: cached reuses a recorded digest" (receiptCurrent reused "O1") (some false)
    -- P-cache + V-serve, on one running server: a change of the evidence alone, then of a replay
    -- notice alone (the review digest skips it), reaches the next answer + its view; a page that
    -- still shows the view before is told so.
    let viewOf := fun (r : Reply) => r.headers.lookup "X-Fvtrace-View"
    let replaying := fun (failed : Option ReplayFailure) => mapFact pinned "O1" fun f =>
      { f with evidence := f.evidence.map ({ · with
        replay := some { command := ["true"], failed } }) }
    let steps : List (String × IO Unit) := [
      ("pinned evidence", Cli.writeTrace c.target.trace (replaying none)),
      ("edited evidence", IO.FS.writeFile real (proof ++ "-- edited\n")),
      ("restored evidence", IO.FS.writeFile real proof),
      ("a new notice", Cli.writeTrace c.target.trace
        (replaying (some { date := "2026-12-01", reason := "timeout" }))),
      ("another notice", Cli.writeTrace c.target.trace
        (replaying (some { date := "2026-12-01", reason := "exit 7" })))]
    let mut before ← ask none
    for (what, act) in steps do
      act
      let shown := viewOf before
      let after ← ask none
      let fresh ← answerBody c (← IO.mkRef {}) (← Std.Mutex.new {}) none (requestOf none)
      check s!"server: {what} = a new server's answer, under another view"
        (after.status.toCode == 200 && after.body == fresh.body && after.body != before.body &&
          (viewOf after).isSome && viewOf after == viewOf fresh && viewOf after != shown)
        s!"{shown} → {viewOf after}"
      let details ← answerBody c cache kept shown
        (some "{\"whatif\":\"\",\"details\":\"fact:O1\"}".toUTF8)
      checkEq s!"server: details for the view before {what} = 409 view"
        (details.status.toCode, problemKind details) (409, some "view")
      before := after
    let r ← ask (some "O3=proved")
    checkEq "server: a what-if above the route" (r.status.toCode, problemKind r)
      (400, some "what-if")
    let r0 ← ask none
    IO.FS.createDirAll (c.target.entry / "cache.json")
    let r ← ask none
    check "server: an entry that cannot take the digest cache answers as before"
      (r.status.toCode == 200 && r0.status.toCode == 200 && r.body == r0.body) (bodyText r)
    let r ← answerBody c cache kept none (requestOf none) fun _ =>
      throw (IO.userError "planted")
    checkEq "server: an I/O failure answers a JSON problem, not an empty 500"
      (r.status.toCode, problemKind r) (500, some "io")
    -- A page others read (`--token-file`, `--host`) learns no path of the server's.
    let cause := "permission denied (error code: 13)\n  file: /srv/lab/data.csv"
    let failing := fun (shared : Bool) =>
      answerBody { c with shared } cache kept none (requestOf none) fun _ =>
        throw (IO.userError cause)
    checkEq "server: on this computer an I/O failure names its cause"
      (problemMessage (← failing false))
      (some "fvtrace could not read the project: permission denied (error code: 13)   \
        file: /srv/lab/data.csv")
    let others ← failing true
    checkEq "server: on a page others read an I/O failure names who acts, no path"
      (others.status.toCode, problemKind others, problemMessage others)
      (500, some "io", some "The files of this project cannot be read. The person who runs \
        fvTrace for this project can see why.")
    IO.FS.removeDirAll (c.target.entry)
    IO.FS.writeFile c.target.trace "{}"
    let r ← ask none
    checkEq "server: a trace that does not decode" (r.status.toCode, problemKind r)
      (409, some "invalid")

end Tests.Server
