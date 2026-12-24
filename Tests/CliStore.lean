import Fvtrace
import Tests.Harness

namespace Tests.CliStore
open Tests Fvtrace

def line (s : String) : String := s.trimAscii.toString

def releaseWaiver : Waiver :=
  { rule := "L-release", claim := "C2",
    reason := "Released through the journal, recorded elsewhere." }

/-- Filesystem boundaries at the project → data-entry mapping. -/
def filesystemTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let env : Store.Env := { home := dir / "home", cwd := dir }
    -- Windows refuses a path past MAX_PATH (260) before fvtrace sees it, so such a project
    -- cannot exist there.
    let names := if System.Platform.isWindows then [] else ["".pushn 'a' 245, "".pushn '界' 81]
    for name in names do
      let project := dir / name
      IO.FS.createDirAll project
      let key ← Store.entryName project
      check "store: a legal project basename leaves room for its data-entry digest"
        (key.utf8ByteSize ≤ 255) s!"{key.utf8ByteSize} bytes"
      let stem := if name.startsWith "a" then "".pushn 'a' 242 else "".pushn '-' 81
      check "store: the bounded prefix keeps the existing basename sanitization"
        (key.startsWith (stem ++ "-")) key
      let (rc, _, err) ← capture (Cli.runIn env ["init", "--project", project.toString])
      checkEq "store: a long legal project basename can be initialized" (rc, err) (0, "")
    if !System.Platform.isWindows then
      match ← Store.resolve env none none with
      | .error e => check "store: the looping trace target resolves" false e
      | .ok target =>
        target.ensureEntry
        let linked ← symlink target.trace target.trace
        check "store: a looping trace link can be made" linked
        let (rc, _, _) ← capture (Cli.runIn env ["init"])
        check "store: init refuses an unreadable trace instead of replacing it"
          (rc == 2 && (← Store.isLink target.trace))
        unlink target.trace

/-- Engine labels + question lookup through each CLI output form. -/
def labelTests : TestM Unit := do
  let fixture ← fixture
  IO.FS.withTempDir fun dir => do
    let file := dir / "trace.json"
    Cli.writeTrace file fixture
    let env : Store.Env := { home := dir / "home", cwd := dir }
    let run := fun (args : List String) =>
      capture (Cli.runIn env (args ++ ["--trace", file.toString]))
    let label := "C3 Pending verification [what-if, draft, if Collect a new cohort runs]: " ++
      "The new cohort shows the rise."
    let (rc, planned, _) ← run ["plan", "C3", "--whatif", "M1=checked"]
    let (_, claimed, _) ← run ["claims", "--whatif", "M1=checked"]
    check "cli: plan and claims keep the prospective creator and every engine qualifier"
      (rc == 0 && planned.startsWith (label ++ "\n") && count claimed label == 1)
      (planned ++ claimed)
    let (rc, out, err) ← run ["claims", "--question", "NOPE"]
    check "cli: an unknown question is named as a usage error"
      (rc == 2 && out.isEmpty && err.startsWith "fvtrace: no question \"NOPE\"\n") err
    let (rc, out, err) ← run ["plan"]
    check "cli: plan without its claim says what is missing"
      (rc == 2 && out.isEmpty && err.startsWith "fvtrace: CLAIM is missing\n") err
    let before ← IO.FS.readFile file
    let (rc, _, err) ← run ["review", "--reviewer", "--note", "x"]
    check "cli: an option name is no reviewer; nothing is signed"
      (rc == 2 && err.startsWith "fvtrace: --reviewer needs a value\n" &&
        (← IO.FS.readFile file) == before) err
    -- A second question with a claim of its own: each filter shows its question alone.
    Cli.writeTrace file { fixture with
      questions := fixture.questions ++ [{ id := "Q2", title := "Second", text := "And then?" }],
      claims := fixture.claims.map fun c =>
        if c.id == "C1" then { c with question := "Q2" } else c }
    for (asked, mine, others) in [("Q1", "C2", ["Q2 ", " C1 "]), ("Q2", "C1", ["Q1 ", " C2 "])] do
      let (rc, out, err) ← run ["claims", "--question", asked]
      check s!"cli: --question {asked} shows that question alone"
        (rc == 0 && err.isEmpty && out.startsWith s!"{asked} " &&
          count out s!" {mine} " == 1 && others.all (count out · == 0)) out

/-- What the `plan` + `experiments` texts advise (kernel.md § Plans, § Experiments): each fact's
experiments under every plan result, a ruling only for a fact that one can establish, and the order
of experiments apart from what their success is counted with. -/
def adviceTests : TestM Unit := do
  let fixture ← fixture
  IO.FS.withTempDir fun dir => do
    let file := dir / "trace.json"
    let env : Store.Env := { home := dir / "home", cwd := dir }
    let run := fun (t : Trace) (args : List String) => do
      Cli.writeTrace file t
      let (rc, out, err) ← capture (Cli.runIn env (args ++ ["--trace", file.toString]))
      check s!"cli: {" ".intercalate args} runs on the trace made for it"
        (rc == 0 && err.isEmpty) err
      return out
    let has := fun (name out : String) (lines : List String) =>
      checkEq s!"cli: {name}" (lines.filter fun l => count out (l ++ "\n") != 1) []
    -- No project folder holds the pinned files, so O1 + EN1 are stale: open needs like the others.
    let e1 := ["  Experiments for each fact:", "    O2: E1 sets checked"]
    has "a plan that raises nothing still lists each fact's experiments"
      (← run fixture ["plan", "C2"])
      (["  No set of suggested experiments raises this claim."] ++ e1 ++
        ["  No suggested experiment raises O1, EN2. They need a new experiment."])
    has "a conflicting what-if leaves each fact's experiments listed"
      (← run fixture ["plan", "C2", "--whatif", "O4=assumed,O5=assumed"])
      ("  The what-if conflicts on this subject, so no plan applies." :: e1)
    let copies := (List.range maxRelevant).map fun i =>
      { fixture.experiments.head! with id := s!"EX{i}" }
    let many := { fixture with experiments := fixture.experiments ++ copies }
    has "past the plan limit each fact's experiments stay listed" (← run many ["plan", "C2"])
      (s!"  More than {maxRelevant} suggested experiments apply: no best plan is claimed." :: e1 ++
        ["    O2: EX19 sets checked"])
    -- O4 (a background condition on a ruling route) and I9 (a reuse of a result) join C1's needs.
    let result : Fact := { (fixture.fact? "O2").get! with id := "R9", subject := "T" }
    let reuse : Fact := { result with
      id := "I9", subject := "S", kind := .instantiation, route := .lean
      instantiates := some "R9" }
    let ruled := { fixture with
      subjects := fixture.subjects ++ [{ id := "T", title := "Other data", kind := .existing }],
      facts := fixture.facts ++ [result, reuse],
      experiments := fixture.experiments.filter (·.id != "E2"),
      claims := fixture.claims.map fun c =>
        if c.id == "C1" then { c with needs := c.needs ++ ["O4", "I9"] } else c }
    has "a ruling is offered only for a fact that one can establish" (← run ruled ["plan", "C1"])
      ["  No suggested experiment raises O1, I9, EN1. They need a new experiment.",
        "  No suggested experiment raises O4. It needs a new experiment or a ruling."]
    -- E0 prepares the new data that E3 creates; E5 works on it: one closure, one order.
    let e3 := fixture.experiments.getLast!
    let stages := [{ e3 with id := "E0", title := "Prepare", success := [("EN3", .proved)] },
      { e3 with requires := ["E0"] }, { e3 with id := "E5", title := "Follow up" }]
    let staged := { fixture with experiments := fixture.experiments.dropLast ++ stages }
    let out ← run staged ["experiments"]
    has "experiments run after their prerequisites and the creator of their data alone" out
      ["      Runs after: E0.", "      Runs after: E0, E3."]
    check "cli: an experiment that prepares new data never runs after its creator"
      (count out "Runs after" == 3 &&
        count out "\n  E0 Prepare (wet, months; on new data)\n      If it succeeds" == 1 &&
        count out " This also counts the success of E3.\n" == 1) out

/-- kernel.md V-cli: each `--json` projection = exactly its spelled members, each the envelope's
(the expected side never goes through `Cli.project` or `Cli.projectionKeys`). -/
def projectionTests (run : List String → IO (UInt32 × String × String)) : TestM Unit := do
  let (rc, evalOut, _) ← run ["eval"]
  checkEq "cli: eval rc" rc 0
  let some envelope := (Json.parse evalOut.toUTF8).toOption
    | check "cli: eval prints JSON" false evalOut
  -- kernel.md V-cli spells each projection's members; the expected side picks them from the
  -- envelope itself (never through `Cli.project` or `Cli.projectionKeys`).
  let header := ["schema", "mode", "overrides", "trace"]
  let pick := fun (keys : List String) =>
    Json.Value.obj ((fields envelope).filter fun (k, _) => keys.contains k)
  let projections := [("claims", header ++ ["subjects", "counts", "claims"]),
    ("gaps", header ++ ["work", "blockers"]), ("experiments", header ++ ["experiments"])]
  for (cmd, keys) in projections do
    let (rc, out, _) ← run [cmd, "--json"]
    checkEq s!"cli: {cmd} --json rc" rc 0
    let got := (Json.parse out.toUTF8).toOption
    check s!"cli: {cmd} --json = exactly V-cli's members, each the envelope's"
      (got == some (pick keys) && ((got.map fields).getD []).length == keys.length) out
  let (rc, out, _) ← run ["plan", "C2", "--json"]
  checkEq "cli: plan --json rc" rc 0
  let parsed := (Json.parse out.toUTF8).toOption
  check "cli: plan --json = the envelope's projection + the claim + its full plan"
    ((parsed.map fun v => (fields v).filter (·.1 != "plan")) ==
        some (fields (pick header) ++
          [("claim", (claimOf envelope "C2").getD .null)]) &&
      (parsed.bind (field · "plan")).any fun p =>
        (field p "result").isSome && (field p "alternatives").isSome) out

/-- `serve`'s argument + bind checks; `home` + `proj` = the CLI test's data folder + project. -/
def serveTests (run : List String → IO (UInt32 × String × String))
    (home proj : System.FilePath) : TestM Unit := do
  -- serve: a port out of range is a usage error; a bind failure (an address of no local
  -- interface, TEST-NET-1) exits 2 naming the address + default port.
  let (rc, _, err) ← run ["serve", "--port", "65536"]
  check "cli: serve --port 65536 is refused" (rc == 2 && count err "--port is 0 to 65535" == 1)
    err
  let (rc, _, err) ← run ["serve", "--host", "192.0.2.1"]
  check "cli: serve names the address it cannot bind (default port 8718)"
    (rc == 2 && count err "cannot serve on 192.0.2.1:8718" == 1) err
  -- No interface holds it, so every port fails alike: the hint names --host, never --port.
  let (rc, _, err) ← run ["serve", "--host", "192.0.2.1", "--port", "0"]
  check "cli: serve on an address no interface holds hints --host, not --port"
    (rc == 2 && count err "Give another address with --host," == 1 && count err "--port" == 0)
    err
  -- Another program on [::1] would own the `fvtrace.localhost` origin (Chromium tries ::1
  -- first): serve refuses a fixed port it cannot hold on both loopback addresses.
  let cfg ← IO.mkRef ({ target := { trace := home / "x.json", project := proj, entry := home },
                        explicit := true, token := "x", hosts := [] } : Server.Config)
  let held ← try
      some <$> Server.start cfg (.v6 { addr := .ofParts 0 0 0 0 0 0 0 1, port := 0 })
        (← IO.mkRef {}) (← Std.Mutex.new {})
    catch _ => pure none
  match held with
  | some (other, port) =>
    let (rc, _, err) ← run ["serve", "--port", toString port, "--no-browser"]
    check "cli: serve refuses a port another program holds on [::1]"
      (rc == 2 && count err s!"another program serves [::1]:{port}" == 1) err
    Server.stop other
  | none => IO.println "  (no IPv6 loopback here: the [::1] refusal is not checked)"
  -- A fixed port another listener holds: another port helps, so the --port hint stays.
  let (other, port) ← Server.start cfg (.v4 { addr := .ofParts 127 0 0 1, port := 0 })
    (← IO.mkRef {}) (← Std.Mutex.new {})
  let (rc, _, err) ← run ["serve", "--host", "127.0.0.1", "--port", toString port]
  check "cli: serve on a busy fixed port keeps its --port hint"
    (rc == 2 && count err "Give another --port (0 = any)." == 1 && count err "--host" == 0) err
  Server.stop other

/-- Windows looks for a bare program name in the current folder before its system folders, so
`serve` names its opener by its path under `SystemRoot`. Two system programs stand in for
`explorer.exe`, each leaving its own file in the current folder when it gets the page's path:
`makecab` (a packed copy, `open-8718.ht_`) in the system folder's place, `xcopy` (a plain copy,
`open-8718.html`) planted in the current folder. -/
def openerTests : TestM Unit := do
  unless System.Platform.isWindows do return
  let some root ← IO.getEnv "SystemRoot"
    | check "serve (Windows): this computer names its system folder" false
  IO.FS.withTempDir fun dir => do
    let system := dir / "system"
    let work := dir / "work"
    IO.FS.createDirAll system
    IO.FS.createDirAll work
    let stand := fun (program : String) (folder : System.FilePath) => do
      IO.FS.writeBinFile (folder / "explorer.exe")
        (← IO.FS.readBinFile (System.FilePath.mk root / "System32" / program))
    stand "makecab.exe" system
    stand "xcopy.exe" work
    let opener := Cli.browserOpener (fun n => [("SystemRoot", system.toString)].lookup n) true false
    let before ← IO.currentDir
    IO.Process.setCurrentDir work
    let opened ← try
        match opener with
        | some o =>
          Cli.openBrowser { home := dir / "home", cwd := work } o 8718
            "http://fvtrace.localhost:8718/#token=00ff"
        | none => pure false
      finally IO.Process.setCurrentDir before
    let mut left : List String := []
    for _ in [0:50] do
      left := ((← work.readDir).map (·.fileName)).toList
      if left.contains "open-8718.ht_" || left.contains "open-8718.html" then break
      IO.sleep 100
    check "serve (Windows): the system folder's explorer.exe opens, not the current folder's"
      (opened && left.contains "open-8718.ht_" && !left.contains "open-8718.html")
      s!"opener {opener}, opened {opened}, the current folder holds {left}"

/-- The data folder, receipts + evaluation commands through the CLI, in temporary folders. -/
def tests : TestM Unit := do
  let fixture ← fixture
  IO.FS.withTempDir fun dir => do
    let home := dir / "home"
    let proj := dir / "proj"
    IO.FS.createDirAll (proj / "proofs")
    IO.FS.writeFile (proj / "proofs" / "Contrast.lean")
      "theorem contrast_correct : True := trivial\n"
    let projReal ← IO.FS.realPath proj
    let env : Store.Env := { home, cwd := proj }
    let run := fun (args : List String) => capture (Cli.runIn env args)
    let (rc, _, err) ← run ["check"]
    checkEq "store: check before init rc" rc 2
    check "store: check before init names the fix" (count err "run fvtrace init" == 1) err
    let (rc, initOut, _) ← run ["init"]
    checkEq "store: init rc" rc 0
    let (rc, pathOut, _) ← run ["path"]
    checkEq "store: path rc" rc 0
    let trace := line pathOut
    check "store: the trace sits in the data folder" (trace.startsWith home.toString) trace
    check "store: init names the trace" (count initOut trace == 1) initOut
    let (rc, out, _) ← run ["check"]
    checkEq "store: the starter trace is valid" rc 0
    check "store: check names the project" (count out s!"project: {projReal}" == 1) out
    let (rc, _, err) ← run ["init"]
    checkEq "store: init never overwrites rc" rc 2
    check "store: init names the existing trace" (count err "already exists" == 1) err
    Cli.writeTrace trace fixture
    let (rc, _, _) ← run ["pin"]
    checkEq "cli: pin rc" rc 0
    let (rc, out, _) ← run ["check", "--strict"]
    checkEq "cli: check --strict after pin rc" rc 0
    check "cli: pinned receipt reads current" (count out "receipt O1: current" == 1) out
    check "store: the digest cache persists beside the trace"
      (← ((System.FilePath.mk trace).parent.getD "." / "cache.json").pathExists)
    -- --strict: a warning fails the check until a waiver records why it does not apply (on C2:
    -- C1's level is bound into EN1's pinned statement, so changing it stales EN1's receipt).
    let pinned ← match decodeTrace (← IO.FS.readBinFile trace) with
      | .ok t => pure t
      | .error _ => throw (IO.userError "the pinned trace does not decode")
    let release := { pinned with claims := pinned.claims.map fun c =>
      if c.id == "C2" then { c with level := .release } else c }
    let variant := (dir / "release.json").toString
    Cli.writeTrace variant release
    let (rc, _, _) ← run ["check", "--strict", "--trace", variant]
    checkEq "cli: --strict fails on an unwaived warning" rc 1
    Cli.writeTrace variant { release with waivers := [releaseWaiver] }
    let (rc, out, _) ← run ["check", "--strict", "--trace", variant]
    checkEq "cli: --strict passes a waived warning" rc 0
    check "cli: the waived warning stays listed" (count out "(waived: Released" == 1) out
    let (rc, _, _) ← run ["review", "--reviewer", "R. Viewer"]
    checkEq "cli: review rc" rc 0
    let (_, out, _) ← run ["check"]
    check "cli: review recorded" (count out "review: reviewed by R. Viewer" == 1) out
    -- Evaluation commands: text + JSON projections of one envelope.
    -- Evidence is read again unless --cached: a planted cache entry (same size + mtime, another
    -- digest) is used by --cached alone.
    let real ← IO.FS.realPath (proj / "proofs" / "Contrast.lean")
    let m ← real.metadata
    let planted : Receipt.Cache :=
      ({} : Receipt.Cache).insert real.toString (m.byteSize, m.modified.sec, m.modified.nsec, "x")
    let plant := planted.save ((System.FilePath.mk trace).parent.get! / "cache.json")
    plant
    let (_, out, _) ← run ["claims", "--cached"]
    check "cli: claims --cached reuses a digest recorded for the same size + mtime"
      (count out "C1 Pending verification" == 1) out
    let (_, out, _) ← run ["check"]
    check "cli: check reads each evidence file again (no cache)"
      (count out "receipt O1: current" == 1) out
    plant
    let (rc, out, _) ← run ["claims"]
    checkEq "cli: claims rc" rc 0
    check "cli: claims reads each evidence file again by default"
      (count out "C1 Conditional" == 1) out
    check "cli: claims prints the engine's sentence" (count out
      "C1 Conditional: Assuming “The model assumptions hold.”: The contrast is the treatment \
        effect." == 1)
      out
    check "cli: claims names the project" (count out s!"(project: {projReal})" == 1) out
    check "cli: a claim that is not conditional lists its premises"
      (count out "      gaps: O2, EN2; assumes: O3\n" == 1) out
    check "cli: a conditional claim's premises sit in its sentence alone (C2's line alone)"
      (count out "assumes: O3" == 1) out
    let latentPath := (dir / "latent.json").toString
    Cli.writeTrace latentPath { pinned with claims := pinned.claims.map fun c =>
      if c.id == "C1" then { c with latent := true } else c }
    let (_, out, _) ← run ["claims", "--trace", latentPath]
    check "cli: a latent claim lists under Overlooked directions"
      (count out "  Overlooked directions\n    C1 " == 1) out
    let (rc, out, _) ← run ["claims", "--whatif", "O2=checked,EN2=proved"]
    checkEq "cli: claims --whatif rc" rc 0
    check "cli: a what-if raises C2 + says so" (count out
      "C2 Conditional [what-if]: Assuming “The model assumptions hold.”: \
        Treatment raises the marker." == 1) out
    let (rc, _, err) ← run ["claims", "--whatif", "O3=proved"]
    checkEq "cli: a what-if above the route rc" rc 2
    check "cli: the route limit is named" (count err "O3 cannot reach proved" == 1) err
    for (spec, message) in [("O9=checked", "\"O9\" is not a fact on record"),
        ("O2=bogus", "\"bogus\" is not a status"), ("O2", "\"O2\" is not of the form FACT=STATUS"),
        ("O2=assumed", "O2 cannot be assumed: facts of its kind must be verified")] do
      let (rc, _, err) ← run ["claims", "--whatif", spec]
      check s!"cli: the refused what-if {spec} exits 2, its token first"
        (rc == 2 && count err s!"fvtrace: {message}\n" == 1) err
    projectionTests run
    let (rc, out, _) ← run ["plan", "C2"]
    checkEq "cli: plan rc" rc 0
    check "cli: plan names the claim"
      (count out "C2 Pending verification: Treatment raises the marker." == 1) out
    check "cli: plan names what no experiment raises"
      (count out "No suggested experiment raises EN2. It needs a new experiment.\n" == 1)
      out
    check "cli: plan sets apart a fact at its route's ceiling"
      (count out "Stays as it is: O3 (no route allows a stronger status)." == 1) out
    let (rc, out, _) ← run ["plan", "C1", "--whatif", "O1=violated"]
    checkEq "cli: plan under a violated need rc" rc 0
    check "cli: plan names a violated need apart from the route note"
      (count out "Violated: O1 (reword the claim or collect new data)." == 1 &&
        count out "Stays as it is: O3 (no route allows a stronger status)." == 1) out
    let (rc, _, _) ← run ["plan", "C9"]
    checkEq "cli: plan on an unknown claim rc" rc 2
    serveTests run home proj
    let (rc, out, _) ← run ["gaps"]
    checkEq "cli: gaps rc" rc 0
    check "cli: gaps lists closable facts, each with what its claims need together with it"
      (count out "  EN2 O1, O2 and O3 entail C2.\n      Needed by C2, together with O2.\n" == 1)
      out
    let (rc, out, _) ← run ["experiments"]
    checkEq "cli: experiments rc" rc 0
    check "cli: experiments shows what E1's failure does" (count out
      ("  E1 Check the result table (dry, days)\n" ++
        "      If it succeeds and the result is observed: no claim changes.\n" ++
        "      If it fails: C2 changes from Pending verification to Claim not possible.\n")
          == 1) out
    -- A changed artifact stales its receipt.
    IO.FS.writeFile (proj / "proofs" / "Contrast.lean")
      "theorem contrast_correct : False := sorry\n"
    let (rc, _, _) ← run ["check", "--strict"]
    checkEq "cli: --strict fails on a stale receipt" rc 1
    -- R1-P5: supposing a stale fact verified is a what-if; the review digest stays the recorded
    -- trace's.
    let (_, recorded, _) ← run ["claims", "--json"]
    let (rc, supposed, _) ← run ["claims", "--json", "--whatif", "O1=proved,EN1=proved"]
    checkEq "cli: a what-if on a stale fact rc" rc 0
    match (Json.parse recorded.toUTF8).toOption, (Json.parse supposed.toUTF8).toOption with
    | some r, some w =>
      let c1 := claimOf w "C1"
      checkEq "cli: the stale fact reads verified only under the what-if (R1-P5)"
        ((claimOf r "C1").bind (field · "final"), c1.bind (field · "final"))
        (some (.str "open"), some (.str "conditional"))
      checkEq "cli: the claim is marked hypothetical (R1-P5)" (c1.bind (field · "hypothetical"))
        (some (.bool true))
      check "cli: its label says what-if (R1-P5)"
        (((c1.bind (field · "label")).bind (field · "qualifiers")).any fun q =>
          q == .arr [.str "what-if"] || match q with
            | .arr qs => qs.contains (.str "what-if") | _ => false)
      checkEq "cli: the review digest stays the recorded trace's (R1-P5)"
        ((field w "trace").bind (field · "digest")) ((field r "trace").bind (field · "digest"))
    | _, _ => check "cli: claims --json is JSON" false s!"{recorded}{supposed}"
    -- --trace: a data-folder trace keeps its project from any folder; any other file reads
    -- the project of the current folder.
    let away : Store.Env := { home, cwd := dir }
    let (_, out, _) ← capture (Cli.runIn away ["check", "--trace", trace])
    check "store: a data-folder trace keeps its project" (count out s!"project: {projReal}" == 1)
      out
    let draft := (dir / "draft.json").toString
    Cli.writeTrace draft fixture
    let (_, out, _) ← run ["check", "--trace", draft]
    check "store: a draft reads the current folder's project"
      (count out s!"project: {projReal}" == 1) out
    -- Entries: same-named folders differ; a folder named through a link keys on the link (user
    -- ruling: the trace stays when the link moves, `linkTests`), not on its target's entry.
    IO.FS.createDirAll (dir / "a" / "analysis")
    IO.FS.createDirAll (dir / "b" / "analysis")
    let (_, pa, _) ← capture (Cli.runIn away ["path", "--project", "a/analysis"])
    let (_, pb, _) ← capture (Cli.runIn away ["path", "--project", "b/analysis"])
    check "store: same-named folders get distinct entries" (line pa != line pb) s!"{pa} {pb}"
    let linked ← symlink proj (dir / "link")
    check "store: a symlink to the project can be made" linked
    let (_, pl, _) ← capture (Cli.runIn away ["path", "--project", "link"])
    check "store: a folder named through a link keys on the link"
      (line pl != trace && (line pl).startsWith s!"{home / "link"}-") pl
    unlink (dir / "link")
    -- An entry keeps the folder name's letters, digits, `-`, `_` + `.`; any other character → `-`.
    IO.FS.createDirAll (dir / "my_proj.v-2 x")
    let (_, pn, _) ← capture (Cli.runIn away ["path", "--project", "my_proj.v-2 x"])
    let entry := ((System.FilePath.mk (line pn)).parent.bind (·.fileName)).getD ""
    check "store: the entry name keeps the folder's name, other characters as -"
      (entry.startsWith "my_proj.v-2-x-" && entry.length == "my_proj.v-2-x-".length + 12) entry
    let (rc, _, err) ← capture (Cli.runIn away ["path", "--project", "absent"])
    checkEq "store: a missing --project folder rc" rc 2
    check "store: the missing folder is named" (count err "no folder absent" == 1) err
    -- Exit codes on traces that do not decode or are not well-formed.
    let bad := (dir / "bad.json").toString
    IO.FS.writeFile bad "{}"
    let (rc, _, _) ← run ["pin", "--trace", bad]
    checkEq "cli: pin on a trace that does not decode rc" rc 1
    let (rc, _, _) ← run ["review", "--trace", bad, "--reviewer", "R. Viewer"]
    checkEq "cli: review on a trace that does not decode rc" rc 1
    let (rc, _, _) ← run ["claims", "--trace", bad]
    checkEq "cli: claims on a trace that does not decode rc" rc 1
    let broken := (dir / "broken.json").toString
    Cli.writeTrace broken
      { fixture with claims := fixture.claims.map fun c => { c with needs := c.needs ++ ["Z9"] } }
    let (rc, _, _) ← run ["review", "--trace", broken, "--reviewer", "R. Viewer"]
    checkEq "cli: review on an ill-formed trace rc" rc 1
    let (rc, _, _) ← run ["claims", "--trace", broken]
    checkEq "cli: claims on an ill-formed trace rc" rc 1
    let absent := (dir / "absent.json").toString
    Cli.writeTrace absent { fixture with facts := fixture.facts.map fun f =>
      if f.id == "O1" then { f with evidence := f.evidence.map fun ev =>
        { ev with artifacts := ev.artifacts.map fun a => { a with path := "proofs/Absent.lean" } } }
      else f }
    let (rc, _, err) ← run ["pin", "--trace", absent]
    checkEq "cli: pin with a missing artifact rc" rc 1
    check "cli: pin names the missing artifact" (count err "proofs/Absent.lean" == 1) err
    let (rc, _, _) ← run ["review", "--trace", draft, "--reviewer", "a\x1bb"]
    checkEq "cli: review rejects control characters in the name" rc 2
    let (rc, _, _) ← run ["review", "--trace", draft]
    checkEq "cli: review without --reviewer rc" rc 2
    -- check on files named directly (receipts against the current folder's project).
    let repo : Store.Env := { home, cwd := ← IO.currentDir }
    let (rc, out, _) ← capture (Cli.runIn repo
      ["check", "--trace", "tests/fixtures/synthetic.trace.json"])
    checkEq "cli: check valid rc" rc 0
    checkEq "cli: check valid output" out
      (s!"{repo.cwd / "tests/fixtures/synthetic.trace.json"}: valid\n" ++
        s!"  project: {← IO.FS.realPath repo.cwd}\n" ++
        "  receipt O1: stale (missing proofs/Contrast.lean, statement-changed)\n" ++
        "  receipt EN1: stale (missing proofs/Contrast.lean, statement-changed)\n" ++
        "  review: draft\n")
    let (rc, out, _) ← capture (Cli.runIn repo
      ["check", "--json", "--trace", "tests/schema/cases/invalid-status.json"])
    checkEq "cli: check invalid rc" rc 1
    check "cli: check --json is JSON" ((Json.parse out.toUTF8).toOption.isSome)
    let (rc, _, err) ← capture (Cli.runIn repo ["check", "--trace", "tests/fixtures/absent.json"])
    checkEq "cli: check unreadable rc" rc 2
    check "cli: unreadable file named"
      (err.startsWith s!"fvtrace: cannot read {repo.cwd / "tests/fixtures/absent.json"}") err
    let entries ← (proj / "proofs").readDir
    checkEq "store: nothing written into the project"
      (entries.map (·.fileName)).toList ["Contrast.lean"]
    checkEq "store: the project folder holds only what it had"
      ((← proj.readDir).map (·.fileName)).toList ["proofs"]

/-- Reference paths (kernel.md V-cli): `--action`, `--details` + `--complete` through the CLI. -/
def referenceTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let repo : Store.Env := { home := dir / "home", cwd := ← IO.currentDir }
    let ex := ["--trace", "examples/synthetic/trace.json",
      "--project", "examples/synthetic/project"]
    let schemaOf := fun (out : String) => (Json.parse out.toUTF8).toOption.bind (field · "schema")
    let (rc, out, _) ← capture (Cli.runIn repo (["eval", "--action", "suppose:O2"] ++ ex))
    checkEq "cli: eval --action rc" rc 0
    check "cli: eval --action evaluates the action's what-if"
      ((Json.parse out.toUTF8).toOption.bind (field · "overrides") ==
        some (.arr [.obj [("fact", .str "O2"), ("status", .str "checked")]]))
    let (rc, out, _) ← capture (Cli.runIn repo (["eval", "--details", "claim:C2"] ++ ex))
    checkEq "cli: eval --details rc" rc 0
    checkEq "cli: eval --details prints the details document" (schemaOf out)
      (some (.str "fvtrace.details/1"))
    let (rc, out, _) ←
      capture (Cli.runIn repo (["eval", "--complete", "--action", "plan:C2"] ++ ex))
    checkEq "cli: eval --complete rc" rc 0
    checkEq "cli: eval --complete prints the batch document" (schemaOf out)
      (some (.str "fvtrace.complete/1"))
    let (rc, _, err) ← capture (Cli.runIn repo (["eval", "--details", "E9"] ++ ex))
    checkEq "cli: a malformed item rc" rc 2
    check "cli: a malformed item named first"
      (err == "fvtrace: \"E9\" is not of the form KIND:ID\n" ++
        "To see the options, run fvtrace eval --help.\n") err
    let (rc, _, err) ← capture (Cli.runIn repo (["claims", "--action", "plan:C9"] ++ ex))
    checkEq "cli: an action not suggested rc" rc 2
    check "cli: an action not suggested named first"
      (err.startsWith "fvtrace: \"plan:C9\" is not a suggested what-if") err
    let (rc, _, err) ←
      capture (Cli.runIn repo (["eval", "--whatif", "O9=proved", "--action", "x"] ++ ex))
    checkEq "cli: the what-if is refused before the action" (rc, err.startsWith
      "fvtrace: \"O9\" is not a fact on record") (2, true)
    let (rc, _, _) ← capture (Cli.runIn repo (["claims", "--details", "claim:C2"] ++ ex))
    checkEq "cli: --details belongs to eval alone" rc 2
    let (rc, _, _) ←
      capture (Cli.runIn repo (["eval", "--details", "claim:C2", "--complete"] ++ ex))
    checkEq "cli: --details with --complete rc" rc 2

/-- A project named through a link (`--project LINK`, or the shell's `PWD`) keys its entry on the
link (user ruling): the trace stays when the link moves; the folder reached by its real path, `.`
and a trailing separator keep their own keys. -/
def linkTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let home := dir / "home"
    for r in ["r1", "r2"] do IO.FS.createDirAll (dir / r)
    let cur := dir / "cur"
    unless ← symlink (dir / "r1") cur do
      IO.println "  (no folder links here: the link key is not checked)"
      return
    let env : Store.Env := { home, cwd := dir }
    let run := fun (e : Store.Env) (args : List String) => capture (Cli.runIn e args)
    let (rc, _, _) ← run env ["init", "--project", cur.toString]
    checkEq "store: init through a link rc" rc 0
    let (_, before, _) ← run env ["path", "--project", cur.toString]
    unlink cur
    let moved ← symlink (dir / "r2") cur
    let (_, after, _) ← run env ["path", "--project", cur.toString]
    check "store: a moved link keeps its trace (path)" (moved && after == before)
      s!"{before} | {after}"
    let (rc, _, err) ← run env ["check", "--project", cur.toString]
    checkEq "store: a moved link keeps its trace (check rc)" rc 0
    check "store: check through the moved link reads the trace" err.isEmpty err
    let (_, slash, _) ← run env ["path", "--project", cur.toString ++ "/"]
    checkEq "store: a trailing separator names the same link" slash before
    let r2 ← IO.FS.realPath (dir / "r2")
    let (_, real, _) ← run env ["path", "--project", r2.toString]
    check "store: the folder reached by its real path keeps its own entry" (real != before) real
    let (_, dot, _) ← run { env with cwd := r2 } ["path", "--project", "."]
    checkEq "store: --project . = the real path (no link)" dot real
    let (_, logical, _) ← run { env with cwd := r2, logical := some cur } ["path"]
    checkEq "store: a shell in the link folder (PWD) keys on the link" logical before
    let (_, plain, _) ← run { env with cwd := r2, logical := some r2 } ["path"]
    checkEq "store: a PWD that is no link keys on the real path" plain real
    unlink cur
    -- A folder right under the root: Lean's `/` doubles the root's separator (`//usr`), which must
    -- not read as a link.
    let top : System.FilePath := "/usr"
    if ← top.isDir then
      let (_, a, _) ← run env ["path", "--project", "/usr"]
      let (_, b, _) ← run env ["path", "--project", "/usr/."]
      checkEq "store: a folder under the root keys on its real path" a b
      check "store: a folder under the root is no link" !(← Store.isLink top)

/-- A trace named at a file of fvTrace's own (its digest cache, its log, its project record), or
through a link to one, is refused before a command writes that file. -/
def ownFileTests : TestM Unit := do
  let fixture ← fixture
  IO.FS.withTempDir fun dir => do
    let proj := dir / "proj"
    IO.FS.createDirAll proj
    let env : Store.Env := { home := dir / "home", cwd := proj }
    let run := fun (args : List String) => capture (Cli.runIn env args)
    let _ ← run ["init"]
    let (_, pathOut, _) ← run ["path"]
    let entry := (System.FilePath.mk (line pathOut)).parent.get!
    let body := (Encode.trace fixture).pretty
    for name in ["cache.json", "replays.log", "project.json"] do
      let own := entry / name
      let kept ← if ← own.pathExists then some <$> IO.FS.readFile own else pure none
      IO.FS.writeFile own body
      let alias := dir / s!"alias-{name}"
      let linked ← symlink own alias
      check "store: a link to fvTrace's own file can be made" linked
      for named in [own, alias] do
        for args in [["eval"], ["check"], ["pin", "--replay"], ["verify", "--run"]] do
          let (rc, _, err) ← run (args ++ ["--trace", named.toString, "--project", proj.toString])
          check s!"store: {args} refuses {named.fileName.getD ""} as a trace, its bytes kept"
            (rc == 2 && (← IO.FS.readFile own) == body &&
              count err "is a file that fvtrace keeps for this project, not a trace" == 1) err
      unlink alias
      if let some text := kept then IO.FS.writeFile own text else IO.FS.removeFile own

/-- fvTrace's own files (digest cache, project record, replay log, `serve`'s page) never go
through a link that stands where the file or its folder should be: in a data folder that another
user can write, the link would send the write, or `serve`'s clean-up, into the user's own files. -/
def ownLinkTests : TestM Unit := do
  let fixture ← fixture
  IO.FS.withTempDir fun dir => do
    let proj := dir / "proj"
    IO.FS.createDirAll (proj / "proofs")
    IO.FS.writeFile (proj / "proofs" / "Contrast.lean")
      "theorem contrast_correct : True := trivial\n"
    let env : Store.Env := { home := dir / "home", cwd := proj }
    let run := fun (e : Store.Env) (args : List String) => capture (Cli.runIn e args)
    let targetOf := fun (e : Store.Env) => do
      match ← Store.resolve e none none with
      | .ok t => pure t
      | .error m => throw (IO.userError m)
    let _ ← run env ["init"]
    let tg ← targetOf env
    Cli.writeTrace tg.trace fixture
    let _ ← run env ["pin"]
    -- A file of the user's, named by a link planted under one of fvTrace's own names.
    let mine := dir / "mine.txt"
    let notes := "my notes\n"
    let plant := fun (name : String) => do
      IO.FS.writeFile mine notes
      if ← (tg.entry / name).pathExists then IO.FS.removeFile (tg.entry / name)
      symlink mine (tg.entry / name)
    let linked ← plant "cache.json"
    let (rc, _, _) ← run env ["check"]
    let cache ← IO.FS.readFile tg.cacheFile
    check "store: check writes its digest cache in place of a planted link, not through it"
      (linked && (← IO.FS.readFile mine) == notes && !(← Store.isLink tg.cacheFile) &&
        count cache "Contrast.lean" == 1)
      s!"check rc {rc}; the user's file holds {repr (← IO.FS.readFile mine)}"
    let line := Json.Value.obj [("at", .str "2026-01-01T00:00:00")]
    let linked ← plant "replays.log"
    let why ← Cli.appendLog tg line
    check "store: the replay log is not written through a planted link"
      (linked && why.isSome && (← IO.FS.readFile mine) == notes)
      s!"{why}; the user's file holds {repr (← IO.FS.readFile mine)}"
    unlink tg.logFile
    checkEq "store: the replay log is written again once the link is gone"
      (← Cli.appendLog tg line, ← IO.FS.readFile tg.logFile) (none, line.canonical ++ "\n")
    -- A link that names no file: a write through it would make that file.
    let absent := dir / "absent.json"
    let dead : System.FilePath → IO Bool := fun link => do
      IO.FS.writeFile absent ""
      if ← Store.pathPresent link then IO.FS.removeFile link
      let linked ← symlink absent link
      IO.FS.removeFile absent
      return linked
    -- The platform's own answer, the reason for `Store.createNew`: POSIX refuses a new file under
    -- such a link's name, Windows makes the file that the link names.
    let probe := dir / "probe.json"
    let linked ← dead probe
    let made ← (do
      try
        discard <| IO.FS.Handle.mk probe .writeNew
        pure true
      catch _ => pure false : IO Bool)
    let named ← absent.pathExists
    check "store: an exclusive create alone goes through a link that names no file on Windows only"
      (linked && made == System.Platform.isWindows && named == System.Platform.isWindows)
      s!"made {made}; the file that the link names exists: {named}"
    unlink probe
    if named then IO.FS.removeFile absent
    -- Both ways to make an own file hold on every platform; `createNew` picks one per platform.
    for (way, create) in [("createNew", Store.createNew), ("createByMove", Store.createByMove)] do
      let taken := fun (path : System.FilePath) => do
        try
          create path "ours\n"
          pure false
        catch e => if e matches .alreadyExists .. then pure true else throw e
      let linked ← dead probe
      let refused ← taken probe
      check s!"store: {way} refuses the name of a link that names no file, that file not made"
        (linked && refused && !(← absent.pathExists) && (← Store.isLink probe)) s!"{refused}"
      unlink probe
      IO.FS.writeFile mine notes
      let linked ← symlink mine probe
      let refused := (← taken probe, ← taken mine)
      check s!"store: {way} refuses the name of a file + of a link to it, the file left as it is"
        (linked && refused == (true, true) && (← IO.FS.readFile mine) == notes) s!"{refused}"
      unlink probe
      let free := dir / "free.json"
      let refused ← taken free
      let names := ((← dir.readDir).map (·.fileName)).toList
      check s!"store: {way} makes a new file whole + leaves no temporary file"
        (!refused && (← IO.FS.readFile free) == "ours\n" &&
          !names.any (·.startsWith ".fvtrace-")) s!"{names}"
      IO.FS.removeFile free
      let nowhere := dir / "no-folder" / "free.json"
      let why ← (create nowhere "ours\n").toBaseIO
      check s!"store: {way} fails in a folder that is not there, not as a taken name"
        (match why with | .error (.alreadyExists ..) => false | .error _ => true | .ok _ => false)
    -- Windows' own words for a failed move (Lean 4.37 runtime, `lean_io_rename_if_new`).
    let moved := fun (code : Nat) => IO.userError s!"failed to rename 'a' to 'b': {code}"
    let reads := fun (windows : Bool) (e : IO.Error) =>
      match Store.takenName windows "b" e with
      | .alreadyExists (some "b") 183 _ => "taken"
      | e => toString e
    checkEq "store: Windows' error 183 alone means a taken name"
      [reads true (moved 183), reads true (moved 5), reads true (moved 1183),
        reads false (moved 183)]
      ["taken", toString (moved 5), toString (moved 1183), toString (moved 183)]
    let linked ← dead (Store.projectFile tg.entry)
    tg.ensureEntry
    check "store: the project record is not made through a planted link that names no file"
      (linked && !(← absent.pathExists))
    unlink (Store.projectFile tg.entry)
    let linked ← dead tg.logFile
    let why ← Cli.appendLog tg line
    check "store: the replay log is not made through a planted link that names no file"
      (linked && !(← absent.pathExists)) s!"{why}"
    unlink tg.logFile
    -- `serve`'s page folder: a planted link would take the page (the run's token inside) + the
    -- removal of earlier pages into the folder that it names. No program has the opener's name.
    let link := "http://fvtrace.localhost:8718/#token=00ff"
    let namesIn := fun (d : System.FilePath) => do return ((← d.readDir).map (·.fileName)).toList
    let theirs := dir / "theirs"
    IO.FS.createDirAll theirs
    IO.FS.writeFile (theirs / "a.txt") "a\n"
    IO.FS.writeFile (theirs / "cache.json") "their cache\n"
    let linked ← symlink theirs (env.home / "serve")
    let opened ← Cli.openBrowser env "fvtrace-absent-opener" 8718 link
    let left ← namesIn theirs
    check "serve: a planted link in place of the page folder is refused, its folder left as it is"
      (linked && !opened && left.length == 2 && left.contains "a.txt" && left.contains "cache.json")
      s!"opened {opened}; the folder holds {left}"
    unlink (env.home / "serve")
    let serve := env.home / "serve"
    IO.FS.createDirAll serve
    IO.FS.writeFile (serve / "open-1.html") "an earlier run, its token dead\n"
    IO.FS.writeFile (serve / "notes.txt") "not fvTrace's\n"
    let _ ← Cli.openBrowser env "fvtrace-absent-opener" 8718 link
    let left ← namesIn serve
    check "serve: its earlier pages go, a file that is not its own stays"
      (left.length == 2 && left.contains "notes.txt" && left.contains "open-8718.html")
      s!"the folder holds {left}"
    -- The project's entry itself as a planted link: no file of fvTrace's lands in its folder.
    let env2 : Store.Env := { home := dir / "home2", cwd := proj }
    let tg2 ← targetOf env2
    IO.FS.createDirAll env2.home
    let linked ← symlink theirs tg2.entry
    let (rc, _, err) ← run env2 ["init"]
    check "store: init refuses an entry that is a planted link"
      (linked && rc == 2 && count err "is a link" == 1) s!"rc {rc}: {err}"
    let _ ← run env2 ["check", "--trace", tg.trace.toString]
    let why ← Cli.appendLog tg2 line
    let left ← namesIn theirs
    check "store: no file of fvTrace's own is written through an entry that is a planted link"
      (why.isSome && (← IO.FS.readFile (theirs / "cache.json")) == "their cache\n" &&
        left.length == 2)
      s!"{why}; the folder holds {left}"
    unlink tg2.entry

/-- A data-folder trace whose record names no folder never falls back on the current one. -/
def recordTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let env : Store.Env := { home := dir / "home", cwd := dir }
    let run := fun (args : List String) => capture (Cli.runIn env args)
    let proj := dir / "proj"
    IO.FS.createDirAll proj
    let _ ← run ["init", "--project", proj.toString]
    let (_, pathOut, _) ← run ["path", "--project", proj.toString]
    let trace := line pathOut
    let real ← IO.FS.realPath proj
    let here := s!"  project: {← IO.FS.realPath dir}"
    -- A whole line: the path of a folder below it starts the same way.
    let reads := fun (out : String) => (out.splitOn "\n").contains here
    IO.FS.removeDir proj
    let (rc, out, err) ← run ["check", "--trace", trace]
    check "store: a trace whose project folder is gone is refused, naming the folder"
      (rc == 2 && out.isEmpty && count err s!"no folder {real}, the project folder of" == 1) err
    let (rc, out, _) ← run ["check", "--trace", trace, "--project", dir.toString]
    check "store: --project stands in for the folder that is gone"
      (rc == 0 && reads out) out
    let record := (System.FilePath.mk trace).parent.get! / "project.json"
    IO.FS.writeFile record "{}"
    let (rc, _, err) ← run ["check", "--trace", trace]
    check "store: a record that names no folder is refused"
      (rc == 2 && count err "does not name the project folder of" == 1) err
    IO.FS.removeFile record
    let (rc, out, _) ← run ["check", "--trace", trace]
    check "store: a trace without a record reads the current folder's project"
      (rc == 0 && reads out) out
    -- A `project.json` outside the data folder is some other program's, also while no data folder
    -- exists yet.
    let other := dir / "other"
    IO.FS.createDirAll other
    IO.FS.writeFile (other / "project.json")
      (Json.Value.obj [("path", .str other.toString)]).canonical
    IO.FS.writeFile (other / "trace.json") (← IO.FS.readFile trace)
    for home in ["home", "none yet"] do
      let env := { env with home := dir / home }
      let args := ["check", "--trace", (other / "trace.json").toString]
      let (rc, out, _) ← capture (Cli.runIn env args)
      check s!"store: a project.json beside a trace outside the data folder is no record ({home})"
        (rc == 0 && reads out) out

/-- A data folder entry that cannot take the digest cache (another user's, read-only) answers as
before. -/
def cacheTests : TestM Unit := do
  let fixture ← fixture
  IO.FS.withTempDir fun dir => do
    let proj := dir / "proj"
    IO.FS.createDirAll proj
    let env : Store.Env := { home := dir / "home", cwd := proj }
    let run := fun (args : List String) => capture (Cli.runIn env args)
    let _ ← run ["init"]
    let (_, pathOut, _) ← run ["path"]
    let trace := System.FilePath.mk (line pathOut)
    Cli.writeTrace trace fixture
    let (rc, before, _) ← run ["eval"]
    checkEq "cli: eval rc, the digest cache saved" rc 0
    let cacheFile := trace.parent.get! / "cache.json"
    if ← cacheFile.pathExists then IO.FS.removeFile cacheFile
    IO.FS.createDirAll cacheFile
    let (rc, out, err) ← run ["eval"]
    check "cli: an entry that cannot take the digest cache answers as before"
      (rc == 0 && out == before) err

end Tests.CliStore
