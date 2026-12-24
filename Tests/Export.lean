import Fvtrace
import Tests.Harness

namespace Tests.Export
open Tests Fvtrace Fvtrace.Export

/-- The page assembly pieces (no I/O). -/
def pureTests : TestM Unit := do
  checkEq "export: base64 (RFC 4648 vectors)"
    (["", "f", "fo", "foo", "foob", "fooba", "foobar"].map (base64 ·.toUTF8))
    ["", "Zg==", "Zm8=", "Zm9v", "Zm9vYg==", "Zm9vYmE=", "Zm9vYmFy"]
  checkEq "export: hex to bytes" (hexBytes "00ff10").toList [0, 255, 16]
  -- A license text holding markup stays text: no tag of its own, and its section ends where its
  -- form feed says.
  let lic := licensesHtml "\x0cA <b> (MIT)\n<x> & y\n\x0cB\nz\n"
  checkEq "export: licenses = one heading + text per section, escaped"
    (count lic "<h3>", count lic "<pre>", count lic "<b>", count lic "<x>")
    (2, 2, 0, 0)
  check "export: a license's markup shows as text" ((lic.splitOn
    "<h3>A &lt;b&gt; (MIT)</h3>\n<pre>&lt;x&gt; &amp; y</pre>").length == 2) lic
  check "export: the licenses section starts closed"
    (lic.startsWith "<details class=\"licenses\">\n<summary>Licenses</summary>") lic
  checkEq "export: base64 of a top-6-bit triple + of SHA-256(\"\") (a CSP hash)"
    [base64 (hexBytes "fc0000"),
      base64 (hexBytes "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855")]
    ["/AAA", "47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU="]
  let tricky := Json.Value.obj [("a", .str "</script><!-- & \u2028\u2029 >")]
  let safe := htmlSafe tricky.canonical
  check "export: no tag, comment or line separator survives in the data block"
    (count safe "<" == 0 && count safe ">" == 0 && count safe "&" == 0 &&
      count safe "\u2028" == 0 && count safe "\u2029" == 0) safe
  check "export: the escaped data block means the same JSON"
    ((Json.parse safe.toUTF8).toOption == some tricky)
  checkEq "export: an import line" (parseImport "import { a, b } from \"./m.js\";")
    (some (["a", "b"], "m"))
  checkEq "export: a multi-line import is refused" (parseImport "import {") none
  checkEq "export: export names"
    (["export function h(tag) {", "export const verdicts = {", "export class E extends Error {}",
      "export default x;"].map exportName) [some "h", some "verdicts", some "E", none]
  checkEq "export: a name keeps letters, digits, _ and $"
    (exportName "export function a_1$b(x) {") (some "a_1$b")
  match bundle modules with
  | .error m => check "export: the GUI modules bundle" false m
  | .ok script =>
    let lines := script.splitOn "\n"
    check "export: the bundle keeps no import or export statement"
      (lines.all fun l => !(l.trimAscii.toString.startsWith "import ") &&
        !(l.trimAscii.toString.startsWith "export ")) script
    let pos := fun (m : String) => (script.splitOn s!"const __{m} = ").head!.length
    check "export: modules come after the modules they import"
      (pos "words" < pos "circuit" && pos "dom" < pos "circuit" && pos "circuit" < pos "panels" &&
        pos "panels" < pos "app" && pos "envelope" < pos "app")
  let wrapped := "export: an import over several lines resolves (Prettier wraps long ones)"
  match bundle [("a", "export const x = 1;\nexport const y = 2;"),
      ("b", "import {\n  x,\n  y,\n} from \"./a.js\";\nexport const z = x + y;")] with
  | .error m => check wrapped false m
  | .ok script =>
    check wrapped (count script "  const { x, y } = __a;\n" == 1 && count script "import" == 0)
      script
  checkEq "export: an import that never names its source is refused"
    ((bundle [("b", "import {\n  x,\nexport const z = x;")]).toOption) none
  checkEq "export: an unsupported export is refused"
    ((bundle [("m", "export default 1;")]).toOption) none
  checkEq "export: a cycle is refused"
    ((bundle [("a", "import { y } from \"./b.js\";"),
      ("b", "import { x } from \"./a.js\";")]).toOption)
    none
  checkEq "export: base64 text = the base64 alphabet + padding alone"
    (["QUJD+/09", "", "QUJD<", "QU JD", "QUJD\n", "QUJD-_"].map base64Text)
    [true, true, false, false, false, false]
  checkEq "export: a missing module is refused"
    ((bundle [("a", "import { y } from \"./zz.js\";")]).toOption) none
  checkEq "export: a module holding </script is refused"
    ((bundle [("m", "const s = \"</script>\";")]).toOption) none

/-- The page + bundle on the synthetic study (SHA-256 over FFI: native suite). -/
def nativeTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let proj := dir / "proj"
    IO.FS.createDirAll (proj / "proofs")
    IO.FS.writeFile (proj / "proofs" / "Contrast.lean")
      "theorem contrast_correct : True := trivial\n"
    let env : Store.Env := { home := dir / "home", cwd := proj }
    let run := fun (args : List String) => capture (Cli.runIn env args)
    let (_, _, _) ← run ["init"]
    let (_, pathOut, _) ← run ["path"]
    IO.FS.writeBinFile pathOut.trimAscii.toString
      (← IO.FS.readBinFile "tests/fixtures/synthetic.trace.json")
    let (_, _, _) ← run ["pin"]
    -- export reads each evidence file again: a planted digest for the same size + mtime is ignored.
    let real ← IO.FS.realPath (proj / "proofs" / "Contrast.lean")
    let m ← real.metadata
    let planted : Receipt.Cache :=
      ({} : Receipt.Cache).insert real.toString (m.byteSize, m.modified.sec, m.modified.nsec, "x")
    Receipt.Cache.save planted
      ((System.FilePath.mk pathOut.trimAscii.toString).parent.get! / "cache.json")
    let pagePath := dir / "claims.html"
    let (rc, out, _) ← run ["export", "--html", pagePath.toString]
    checkEq "export: --html rc" rc 0
    check "export: --html names the page" (count out "claims.html" == 1) out
    let html ← IO.FS.readFile pagePath
    let script := ((html.splitOn "<script type=\"module\">")[1]!.splitOn "</script>")[0]!
    check "export: the CSP admits exactly the inline script + WebAssembly compilation"
      (count html s!"script-src {← cspHash script} 'wasm-unsafe-eval';" == 1 &&
        count html "unsafe-eval" == 1)
    let block := ((html.splitOn "id=\"fvtrace-engine\">")[1]!.splitOn "</script>")[0]!
    check "export: the page carries the engine block once, as built"
      (count html "id=\"fvtrace-engine\"" == 1 && block == Export.engine && !block.isEmpty &&
        Export.base64Text block)
    check "export: the page requires Trusted Types, one policy for its engine's Worker"
      (count html "require-trusted-types-for 'script'; trusted-types fvtrace-engine" == 1 &&
        count html "worker-src blob:;" == 1)
    let worker := ((html.splitOn "id=\"fvtrace-worker\">")[1]!.splitOn "</script>")[0]!
    check "export: the page carries its engine worker once, apart from the page's script"
      (count html "id=\"fvtrace-worker\"" == 1 &&
        some worker == (Export.bundle Export.workerModules).toOption &&
        count script "const __worker" == 0)
    -- E-page: the worker block = the engine worker's source (its entry + the loader it imports).
    checkEq "export: the engine worker = its entry + the loader, nothing of the page"
      ((("\n" ++ worker).splitOn "\nconst __").drop 1 |>.map fun d => (d.splitOn " = ")[0]!)
      ["engine", "worker"]
    check "export: the page links no file" (count html "src=\"" == 0 && count html "href=\"" == 0)
    let island := ((html.splitOn "id=\"fvtrace-data\">")[1]!.splitOn "</script>")[0]!
    check "export: the page's receipts come from a fresh read (no cache)"
      (count island "\"current\":false" == 0 && count island "\"current\":true" ≥ 1)
    let snap := ((html.splitOn "id=\"fvtrace-snapshot\">")[1]!.splitOn "</script>")[0]!
    check "export: the page carries its snapshot block once"
      (count html "id=\"fvtrace-snapshot\"" == 1)
    match Json.parse island.toUTF8 with
    | .error e => check "export: the data block is JSON" false e.message
    | .ok (.obj kvs) =>
      let tg ← IO.ofExcept (← Store.resolve env none none)
      match ← Session.load tg false none false (← IO.mkRef {}) with
      | .error _ => check "export: the data block holds the recorded envelope" false
      | .ok l =>
        checkEq "export: the data block = schema 4 + the recorded envelope"
          (kvs.map (·.1)) ["recorded", "schema"]
        checkEq "export: the data block's schema" (kvs.lookup "schema")
          (some (.str "fvtrace.export/4"))
        check "export: the data block holds the recorded envelope (canonical: sorted keys)"
          ((kvs.lookup "recorded").map (·.canonical) == some (Session.envelope l).canonical)
        -- The block's text, as the page hands it to its engine (`htmlSafe` escapes included).
        check "export: the snapshot is what the load read (E-snap)"
          ((Snapshot.decode snap).toOption == some (Export.snapshot l))
        check "export: the engine's recorded answer = the recorded envelope (first paint)"
          (Snapshot.evaluate snap "" == (Session.envelope l).pretty)
    | .ok _ => check "export: the data block is an object" false
    let tg ← IO.ofExcept (← Store.resolve env none none)
    match ← Session.load tg false none true (← IO.mkRef {}) with
    | .error _ => check "export: the study loads for a planted engine" false
    | .ok l =>
      for (name, text) in [("an empty engine", ""), ("an engine that is not base64", "H4sI</")] do
        match ← (pageWith text l).toBaseIO with
        | .ok _ => check s!"export: a page around {name} is refused" false
        | .error e =>
          check s!"export: a page around {name} is refused" (count (toString e) "base64" == 1)
            (toString e)
    let (rc, _, err) ← run ["export", "--html", (proj / "claims.html").toString]
    checkEq "export: a page inside the project is refused" rc 2
    check "export: the refusal names the project" (count err "project folder" == 1) err
    let b := dir / "bundle"
    let (rc, _, _) ← run ["export", "--bundle", b.toString]
    checkEq "export: --bundle rc" rc 0
    check "export: the bundle copies the evidence byte for byte"
      ((← IO.FS.readBinFile (b / "project" / "proofs" / "Contrast.lean")) ==
        (← IO.FS.readBinFile (proj / "proofs" / "Contrast.lean")))
    let (rc, out, _) ← run ["check", "--trace", (b / "trace.json").toString, "--project",
      (b / "project").toString, "--strict"]
    checkEq "export: the bundle's receipts check against its copies" rc 0
    check "export: the bundle receipt reads current" (count out "receipt O1: current" == 1) out
    let (rc, _, _) ← run ["export", "--bundle", b.toString]
    checkEq "export: a non-empty bundle folder is refused" rc 2
    let absent := (dir / "absent.json").toString
    let pinnedT ← match decodeTrace (← IO.FS.readBinFile pathOut.trimAscii.toString) with
      | .ok t => pure t
      | .error _ => throw (IO.userError "the pinned trace does not decode")
    Cli.writeTrace absent { pinnedT with facts := pinnedT.facts.map fun f =>
      if f.id == "O1" then { f with evidence := f.evidence.map fun ev =>
        { ev with artifacts := ev.artifacts.map fun a => { a with path := "proofs/Absent.lean" } } }
      else f }
    let (rc, _, err) ← run ["export", "--bundle", (dir / "bundle2").toString, "--trace", absent]
    check "export: a bundle missing an evidence file exits 1 and names it"
      (rc == 1 && count err "cannot copy missing proofs/Absent.lean" == 1) err
    IO.FS.createDirAll (proj / "inside")
    let linked ← symlink (proj / "inside") (dir / "alias")
    let (rc, _, _) ← run ["export", "--bundle", (dir / "alias").toString]
    check "export: a link into the project is refused as a bundle folder" (linked && rc == 2)
    unlink (dir / "alias")
    IO.FS.removeDirAll (proj / "inside")
    let (rc, _, err) ← capture (Cli.runIn { home := proj / "proofs" / "Contrast.lean", cwd := proj }
      ["init"])
    checkEq "cli: an I/O failure no command anticipates exits 2" rc 2
    check "cli: the I/O failure is named" (err.startsWith "fvtrace: ") err
    let (rc, _, _) ← run ["export"]
    checkEq "export: no --html or --bundle rc" rc 2
    checkEq "export: nothing written into the project"
      ((← (proj / "proofs").readDir).map (·.fileName)).toList ["Contrast.lean"]

/-- A path that the trace names never replaces the folder it is joined under. Lean's `/` returns
an absolute right side alone (a leading `/`; on Windows a drive prefix, which a well-formed
artifact path may carry), and a bundle would then be written over the evidence that it copies. -/
def rootedTests : TestM Unit := do
  let t0 ← fixture
  IO.FS.withTempDir fun dir => do
    IO.FS.createDirAll (dir / "proj")
    let proj ← IO.FS.realPath (dir / "proj")
    let evidence := "evidence\n"
    let whole := (proj / "whole.txt").toString.replace "\\" "/"
    -- `C:name` counts from the current folder of drive C.
    let drive := ((proj.toString.splitOn ":").headD "").toList.getLast?.getD 'C'
    -- (the file, the path that names it, whether that path counts from the current folder)
    let cases := [("whole.txt", whole, false)] ++
      (if System.Platform.isWindows then [("drive.txt", s!"{drive}:drive.txt", true)] else [])
    for (name, path, fromCurrent) in cases do
      IO.FS.writeFile (proj / name) evidence
      let t := mapFact t0 "O1" fun f =>
        { f with evidence := some { summary := "Receipt.", artifacts := [{ path }],
                                    verifier := some "Lean 4.37.0", statement := some "theorem" } }
      let before ← IO.currentDir
      if fromCurrent then IO.Process.setCurrentDir proj
      let (found, made) ← try
          let found ← Receipt.resolve proj path
          pure (found, ← (writeBundle t proj (dir / s!"bundle-{name}")).toBaseIO)
        finally IO.Process.setCurrentDir before
      checkEq s!"receipt: {path} names no file under the project folder"
        (match found with | .ok p => s!"resolved to {p}" | .error why => why) s!"missing {path}"
      let kept ← IO.FS.readFile (proj / name)
      let said := match made with
        | .ok ps => s!"problems {ps}"
        | .error e => toString e
      check s!"export: a bundle leaves the evidence file that {path} names as it is"
        (kept == evidence &&
          (match made with | .ok ps => ps.contains s!"missing {path}" | .error _ => false))
        s!"the file holds {repr kept}; the bundle: {said}"

/-- A bundle's trace must stay readable (kernel.md D-json): a trace whose written form passes the
size limit (C1 characters print escaped, 2 bytes → 6) is refused before anything is copied. -/
def bundleSizeTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let t0 ← fixture
    let n := maxTraceBytes / 6 + 1
    let big := { t0 with
      analysis := { t0.analysis with summary := String.ofList (List.replicate n '\u009b') } }
    let out := dir / "bundle"
    let r ← (writeBundle big dir out).toBaseIO
    check "export: a bundle whose trace would pass the size limit is refused, nothing written"
      ((r matches .error _) && !(← out.pathExists))
      (match r with | .ok _ => "bundle written" | .error e => toString e)
    let r ← (writeBundle t0 dir out).toBaseIO
    check "export: a bundle within the limit is written" ((r matches .ok _) &&
      (← (out / "trace.json").pathExists))

end Tests.Export
