import Fvtrace.Decode

namespace Tests

structure Outcome where
  name : String
  ok : Bool
  detail : String

structure Run where
  outcomes : Array Outcome := #[]
  /-- Wall-clock (ms) per suite area, in run order. -/
  times : Array (String × Nat) := #[]

/-- The record lives in a reference, so an exception keeps what an area recorded before it. -/
abbrev TestM := ReaderT (IO.Ref Run) IO

def check (name : String) (ok : Bool) (detail : String := "") : TestM Unit := do
  (← read).modify fun r => { r with outcomes := r.outcomes.push { name, ok, detail } }

def checkEq {α : Type} [BEq α] [Repr α] (name : String) (got want : α) : TestM Unit :=
  check name (got == want) s!"got {repr got}, want {repr want}"

/-- How many times `sub` occurs in `s`. -/
def count (s sub : String) : Nat := (s.splitOn sub).length - 1

/-- The synthetic study (`tests/fixtures/synthetic.trace.json`), decoded. -/
def fixture : IO Fvtrace.Trace := do
  match Fvtrace.decodeTrace (← IO.FS.readBinFile "tests/fixtures/synthetic.trace.json") with
  | .ok t => pure t
  | .error ds => throw (IO.userError s!"fixture does not decode: {repr ds}")

def mapFact (t : Fvtrace.Trace) (id : String) (f : Fvtrace.Fact → Fvtrace.Fact) : Fvtrace.Trace :=
  { t with facts := t.facts.map fun x => if x.id == id then f x else x }

def fields : Fvtrace.Json.Value → List (String × Fvtrace.Json.Value)
  | .obj kvs => kvs
  | _ => []

def field (v : Fvtrace.Json.Value) (k : String) : Option Fvtrace.Json.Value := (fields v).lookup k

/-- The record with this `id` in array `key` of an envelope. -/
def recordOf (env : Fvtrace.Json.Value) (key id : String) : Option Fvtrace.Json.Value := do
  let .arr xs ← field env key | none
  xs.find? fun x => field x "id" == some (.str id)

def claimOf (env : Fvtrace.Json.Value) (id : String) : Option Fvtrace.Json.Value :=
  recordOf env "claims" id

/-- Runs `act` with stdout + stderr captured; returns (result, stdout, stderr). -/
def capture {α : Type} (act : IO α) : IO (α × String × String) := do
  let out ← IO.mkRef ({} : IO.FS.Stream.Buffer)
  let err ← IO.mkRef ({} : IO.FS.Stream.Buffer)
  let r ← IO.withStdout (IO.FS.Stream.ofBuffer out) <| IO.withStderr (IO.FS.Stream.ofBuffer err) act
  let o := String.fromUTF8! (← out.get).data
  let e := String.fromUTF8! (← err.get).data
  return (r, o, e)

/-- Creates `link` → `target` (an existing file or folder): `ln -s`; on Windows (CI runs as an
administrator, who may create links) PowerShell's `New-Item`. A failure prints the command's
stderr. -/
def symlink (target link : System.FilePath) : IO Bool := do
  let quote := fun (p : System.FilePath) => "'" ++ p.toString.replace "'" "''" ++ "'"
  let out ← if System.Platform.isWindows then
      IO.Process.output { cmd := "powershell", args := #["-NoProfile", "-NonInteractive",
        "-Command",
        s!"New-Item -ItemType SymbolicLink -Path {quote link} -Target {quote target} | Out-Null"] }
    else IO.Process.output { cmd := "ln", args := #["-s", target.toString, link.toString] }
  unless out.exitCode == 0 do
    IO.eprintln s!"symlink {link} → {target} (rc {out.exitCode}): {out.stderr.trimAscii.toString}"
  return out.exitCode == 0

/-- Removes a link itself, never what it points at: a link to a folder goes with rmdir on Windows,
with unlink elsewhere. A test removes each link it made, since Lean's `removeDirAll` (the temp
folder's cleanup) enters a link to a folder on Windows. -/
def unlink (link : System.FilePath) : IO Unit :=
  try IO.FS.removeFile link catch _ => IO.FS.removeDir link

/-- `FVTRACE_TEST_AREAS=a,b` = the areas to run alone (a mutation run's focused suite); unset = all.
The gate scripts unset it. -/
def focus : IO (Option (List String)) :=
  return (← IO.getEnv "FVTRACE_TEST_AREAS").map (·.splitOn ",")

/-- Runs one suite area + records its wall-clock (the gate prints a suite's slowest parts). An
exception fails the area as one more check and the next areas still run, so one run (a CI job on
another platform) reports every failure; an area that checks nothing fails too. Areas do not nest:
a focus on either name would leave out the other. -/
def area (name : String) (suite : TestM Unit) : TestM Unit := do
  if let some only ← focus then
    unless only.contains name do return
  let ref ← read
  let before := (← ref.get).outcomes.size
  let t0 ← IO.monoMsNow
  try suite catch e => check s!"{name}: the area runs to its end" false (toString e)
  let ms := (← IO.monoMsNow) - t0
  if (← ref.get).outcomes.size == before then check s!"{name}: the area checks something" false
  ref.modify fun r => { r with times := r.times.push (name, ms) }

/-- Runs `suite` from an empty record. A focus must name areas of this suite, else a misspelled one
would pass over nothing. -/
def exec (suite : TestM Unit) : IO Run := do
  let ref ← IO.mkRef {}
  suite ref
  for name in (← focus).getD [] do
    unless (← ref.get).times.any (·.1 == name) do
      check s!"FVTRACE_TEST_AREAS: this suite has no area {name}" false |>.run ref
  ref.get

/-- Prints each failure + a summary with the three slowest areas; rc 0 iff every check passed. -/
def report (r : Run) : IO UInt32 := do
  let failed := r.outcomes.filter (!·.ok)
  for f in failed do
    IO.eprintln s!"FAIL {f.name}: {f.detail}"
  let slow := ((r.times.qsort fun a b => a.2 > b.2).toList.take 3).map fun (n, ms) =>
    s!"{n} {ms} ms"
  IO.println s!"{r.outcomes.size - failed.size}/{r.outcomes.size} checks passed \
    (slowest: {", ".intercalate slow})"
  return if failed.isEmpty then 0 else 1

end Tests
