import Fvtrace
import Tests.Harness

namespace Tests.Receipt
open Tests Fvtrace

def bindingOf (t : Trace) (root : System.FilePath) (id : String) : IO (Option Receipt.Binding) := do
  let cache ← IO.mkRef ({} : Receipt.Cache)
  return (← Receipt.bindings t root cache (rehash := true)).find? (·.id == id)

def reasonsOf (t : Trace) (root : System.FilePath) (id : String) : IO (List String) := do
  return ((← bindingOf t root id).map (·.reasons)).getD ["absent"]

def evidenceFor (path : String) : Evidence :=
  { summary := "Receipt.", artifacts := [{ path }], verifier := some "Lean 4.35.0",
    statement := some "theorem" }

def tests : TestM Unit := do
  let base ← fixture
  IO.FS.withTempDir fun root => do
    IO.FS.createDirAll (root / "proofs")
    IO.FS.writeFile (root / "proofs" / "Contrast.lean")
      "theorem contrast_correct : True := trivial\n"
    IO.FS.writeFile (root / "proofs" / "Entail.lean") "theorem entails : True := trivial\n"
    IO.FS.writeFile (root / "proofs" / "Exclude.lean") "theorem excludes : True := trivial\n"
    -- EN1 (entailment of C1) + X1 (exclusion O4/O5) become verified, with receipts to pin.
    let t := mapFact base "EN1" fun f =>
      { f with status := .proved, route := .lean,
               evidence := some (evidenceFor "proofs/Entail.lean") }
    let t := { t with exclusions := t.exclusions.map fun x =>
      { x with status := .proved, route := .lean,
               evidence := some (evidenceFor "proofs/Exclude.lean") } }
    let cache ← IO.mkRef ({} : Receipt.Cache)
    let (pinned, problems) ← Receipt.pin t root cache
    checkEq "receipt: pin reports no problem" problems []
    -- The file system's root is a project folder too: its files lie in it.
    let path := (((← IO.FS.realPath root) / "proofs" / "Contrast.lean").toString.drop 1).toString
    unless System.Platform.isWindows do
      let deep := mapFact pinned "O1" fun f => { f with evidence := some (evidenceFor path) }
      let (deep, problems) ← Receipt.pin deep "/" cache
      checkEq "receipt: a project at / keeps its artifacts"
        (problems.filter (·.startsWith "O1"), ← reasonsOf deep "/" "O1") ([], [])
    checkEq "receipt: a folder holds itself + what lies below it, no namesake beside it"
      ([("/", "/a"), ("/", "/"), ("/a", "/a"), ("/a", "/a/b"), ("/a", "/ab"), ("/a/b", "/a"),
        ("/a", "/")].map fun (outer, inner) => Store.within outer inner)
      [true, true, true, true, false, false, false]
    let contrastSha ← Digest.ofFile (root / "proofs" / "Contrast.lean")
    checkEq "receipt: pin records the artifact digest"
      (((pinned.fact? "O1").bind (·.evidence)).map (·.artifacts.map (·.sha256)))
      (some [some contrastSha])
    checkEq "receipt: a pinned trace is well-formed"
      ((Check.violations pinned).map (·.rule.code)) []
    for id in ["O1", "EN1", "X1"] do
      checkEq s!"receipt: {id} current after pin" (← reasonsOf pinned root id) []
    -- Digest cache: a hit needs the recorded size + mtime; rehash + pin read the bytes.
    let real ← IO.FS.realPath (root / "proofs" / "Entail.lean")
    let m ← real.metadata
    let entailSha ← Digest.ofFile real
    let seed (size : UInt64) (sec : Int) (nsec : UInt32) : Receipt.Cache :=
      ({} : Receipt.Cache).insert real.toString (size, sec, nsec, "seeded")
    let hit := seed m.byteSize m.modified.sec m.modified.nsec
    checkEq "cache: a size + mtime match reuses the recorded digest"
      (← Receipt.fileDigest (← IO.mkRef hit) false real) "seeded"
    checkEq "cache: rehash reads the bytes" (← Receipt.fileDigest (← IO.mkRef hit) true real)
      entailSha
    checkEq "cache: another size reads the bytes"
      (← Receipt.fileDigest (← IO.mkRef (seed (m.byteSize + 1) m.modified.sec m.modified.nsec))
        false real) entailSha
    checkEq "cache: another mtime reads the bytes"
      (← Receipt.fileDigest (← IO.mkRef (seed m.byteSize (m.modified.sec + 1) m.modified.nsec))
        false real) entailSha
    checkEq "cache: bindings reuse the cache unless asked to rehash"
      (((← Receipt.bindings pinned root (← IO.mkRef hit)).find? (·.id == "EN1")).map (·.reasons))
      (some ["changed proofs/Entail.lean"])
    let (repinned, _) ← Receipt.pin t root (← IO.mkRef hit)
    checkEq "cache: pin reads the bytes"
      (((repinned.fact? "EN1").bind (·.evidence)).map (·.artifacts.map (·.sha256)))
      (some [some entailSha])
    checkEq "receipt: a verified fact without a receipt is not current"
      ((← bindingOf (mapFact pinned "O1" fun f => { f with evidence := none }) root "O1").map
        fun b => (b.current, b.reasons)) (some (false, ["no receipt"]))
    IO.FS.writeFile (root / "proofs" / "Contrast.lean")
      "theorem contrast_correct : False := sorry\n"
    checkEq "receipt: an edited artifact is changed" (← reasonsOf pinned root "O1")
      ["changed proofs/Contrast.lean"]
    IO.FS.removeFile (root / "proofs" / "Contrast.lean")
    checkEq "receipt: a deleted artifact is missing" (← reasonsOf pinned root "O1")
      ["missing proofs/Contrast.lean"]
    IO.FS.createDirAll (root / "proofs" / "Contrast.lean")
    checkEq "receipt: a folder in place of an artifact is not a file" (← reasonsOf pinned root "O1")
      ["not a file proofs/Contrast.lean"]
    IO.FS.removeDirAll (root / "proofs" / "Contrast.lean")
    IO.FS.withTempDir fun outside => do
      IO.FS.writeFile (outside / "secret.txt") "not part of the project\n"
      let linked ← symlink (outside / "secret.txt") (root / "proofs" / "Contrast.lean")
      check "receipt: the escaping link exists" linked
      checkEq "receipt: a symlink out of the project is refused" (← reasonsOf pinned root "O1")
        ["outside proofs/Contrast.lean"]
      unlink (outside / "secret.txt")
      checkEq "receipt: a dangling link reads missing" (← reasonsOf pinned root "O1")
        ["missing proofs/Contrast.lean"]
      unlink (root / "proofs" / "Contrast.lean")
    let reworded := mapFact pinned "O1" fun f => { f with text := f.text ++ " Revised." }
    checkEq "receipt: rewording a fact stales its receipt"
      ((← reasonsOf reworded root "O1").filter (· == "statement-changed")) ["statement-changed"]
    checkEq "receipt: rewording a need stales the claim's entailment receipt"
      (← reasonsOf reworded root "EN1") ["statement-changed"]
    let claimEdit := { pinned with claims := pinned.claims.map fun c =>
      if c.id == "C1" then { c with text := "A different claim." } else c }
    checkEq "receipt: rewording the claim stales its entailment receipt"
      (← reasonsOf claimEdit root "EN1") ["statement-changed"]
    checkEq "receipt: rewording an exclusion endpoint stales the exclusion (R2-N1)"
      (← reasonsOf
        (mapFact pinned "O5" fun f => { f with text := "Every animal was sampled twice." })
        root "X1") ["statement-changed"]
    -- A file whose bytes cannot be read is an I/O error that names it, never a verdict; one in a
    -- folder that cannot be searched reads missing. Permissions bind neither root nor Windows.
    let entail := root / "proofs" / "Entail.lean"
    let all := { read := true, write := true, execution := true : IO.AccessRight }
    let owner := fun (r : IO.AccessRight) => ({ user := r } : IO.FileRight)
    IO.setAccessRights entail (owner {})
    if (← (IO.FS.readBinFile entail).toBaseIO) matches .error _ then
      let result ← (reasonsOf pinned root "EN1").toBaseIO
      check "receipt: an artifact that cannot be read is an error naming it"
        (match result with | .error e => count (toString e) "Entail.lean" == 1 | .ok _ => false)
        (match result with | .error e => toString e | .ok rs => s!"{rs}")
      IO.setAccessRights (root / "proofs") (owner {})
      let reasons ← reasonsOf pinned root "EN1"
      IO.setAccessRights (root / "proofs") (owner all)
      checkEq "receipt: an artifact in a folder that cannot be searched is missing" reasons
        ["missing proofs/Entail.lean"]
    IO.setAccessRights entail (owner all)
    -- A reuse binds its source's id, subject, kind + text (kernel.md § Receipts), not its evidence
    -- or its status: a source that is verified again keeps the reuse current.
    IO.FS.writeFile (root / "proofs" / "Reuse.lean") "theorem reuses : True := trivial\n"
    let reuse : Fact := { id := "I1", subject := "N", kind := .instantiation, status := .proved,
                          text := "O3 holds for the new cohort.", route := .lean,
                          instantiates := some "O3",
                          evidence := some (evidenceFor "proofs/Reuse.lean") }
    let (reusing, problems) ← Receipt.pin { base with facts := base.facts ++ [reuse] } root cache
    checkEq "receipt: a reuse is current after pin"
      (problems.filter (·.startsWith "I1"), ← reasonsOf reusing root "I1") ([], [])
    let edits : List (String × (Fact → Fact) × List String) := [
      ("text", fun f => { f with text := f.text ++ " Revised." }, ["statement-changed"]),
      ("kind", fun f => { f with kind := .provenance }, ["statement-changed"]),
      ("subject", fun f => { f with subject := "N" }, ["statement-changed"]),
      ("status", fun f => { f with status := .tested }, []),
      ("reason", fun f => { f with why := some "Another reason." }, [])]
    for (what, edit, want) in edits do
      checkEq s!"receipt: a reuse whose source gets another {what}"
        (← reasonsOf (mapFact reusing "O3" edit) root "I1") want
    checkEq "receipt: a reuse of another source is stale"
      (← reasonsOf (mapFact reusing "I1" fun f => { f with instantiates := some "O5" }) root "I1")
      ["statement-changed"]
  checkEq "review: a trace without a record is draft" (← Receipt.reviewState base) .draft
  let reviewed ← Receipt.review base "R. Viewer" (some "First pass.")
  checkEq "review: a fresh record is current" (← Receipt.reviewState reviewed) .reviewed
  checkEq "review: the record is excluded from its own digest"
    (← Receipt.reviewDigest reviewed) (← Receipt.reviewDigest base)
  let edited := mapFact reviewed "O3" fun f => { f with status := .open }
  checkEq "review: any later edit makes the record stale" (← Receipt.reviewState edited) .stale
  let c : Receipt.Cache := ({} : Receipt.Cache).insert "a" (5, 1700000000, 42, "d")
  checkEq "receipt: cache JSON round-trips"
    ((Receipt.Cache.ofJson (Receipt.Cache.toJson c)).toList) c.toList

end Tests.Receipt
