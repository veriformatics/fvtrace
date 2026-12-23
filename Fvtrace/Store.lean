import Fvtrace.Decode
import Fvtrace.Digest
import Fvtrace.Json

/-!
# Where fvTrace keeps its files

One folder per project in fvTrace's data folder (`FVTRACE_HOME`, else the platform data folder +
`fvtrace`): `trace.json`, `project.json` (the project folder it belongs to) and `cache.json`
(artifact digests); beside them `serve/` (mode 0700): the page that sends the browser to a
running `fvtrace serve`, the run's token inside (`Cli.openBrowser`). fvTrace writes into the
project folder only where the user points it there: `--trace` naming a file in it, `FVTRACE_HOME`
or `skills install --dir` inside it.
-/

namespace Fvtrace.Store
open Fvtrace.Json

/-- The data folder + the current folder: `Env.detect` reads both once per run, tests pass their
own (Lean cannot set an environment variable in-process). -/
structure Env where
  home : System.FilePath
  cwd : System.FilePath
  /-- The shell's name for `cwd` (`PWD`), kept only when absolute + naming `cwd`: a link it ends
  in keys the project (`keyOf`), since the process's own current folder is always the real path. -/
  logical : Option System.FilePath := none
  /-- `home` = the place fvTrace chose, the platform's data folder: made for this user alone
  (`ensureHome`). -/
  own : Bool := false

/-- `p` as given when absolute, else under `base` (`FilePath./` would append an absolute path). -/
def absolute (base : System.FilePath) (p : String) : System.FilePath :=
  if (System.FilePath.mk p).isAbsolute then p else base / p

def envVar (name : String) : IO (Option String) := do
  return (← IO.getEnv name).filter (!·.isEmpty)

/-- `pathExists` treats every metadata error as absence; unreadable paths must keep their error. -/
def pathPresent (path : System.FilePath) : IO Bool := do
  try
    let _ ← path.metadata
    return true
  catch e =>
    if e matches .noFileOrDirectory .. then return false
    throw e

/-- `IO.FS.writeFile` leaves the last block to the handle's close, whose error nobody sees (a full
disk cuts the file unnoticed): the flush reports it. -/
def writeText (path : System.FilePath) (body : String) : IO Unit := do
  let h ← IO.FS.Handle.mk path .write
  h.putStr body
  h.flush

/-- Per user and machine: entries are keyed by absolute paths, so a roaming profile would only
carry orphans. -/
def platformData : IO (Except String System.FilePath) := do
  if System.Platform.isWindows then
    if let some d ← envVar "LOCALAPPDATA" then return .ok d
    if let some h ← envVar "USERPROFILE" then return .ok (h / "AppData" / "Local")
  else
    let some h ← envVar "HOME" | return .error "cannot find the home folder; set FVTRACE_HOME"
    if System.Platform.isOSX then return .ok (h / "Library" / "Application Support")
    if let some x ← envVar "XDG_DATA_HOME" then
      if (System.FilePath.mk x).isAbsolute then return .ok x
    return .ok (h / ".local" / "share")
  return .error "cannot find the user's data folder; set FVTRACE_HOME"

/-- `PWD` when it is absolute and names `cwd` (a stale or relative one is dropped). -/
def logicalCwd (cwd : System.FilePath) : IO (Option System.FilePath) := do
  let some p ← envVar "PWD" | return none
  let p : System.FilePath := p
  unless p.isAbsolute do return none
  try return if (← IO.FS.realPath p) == (← IO.FS.realPath cwd) then some p else none
  catch _ => return none

def Env.detect : IO (Except String Env) := do
  let cwd ← IO.currentDir
  let logical ← logicalCwd cwd
  if let some h ← envVar "FVTRACE_HOME" then return .ok { home := absolute cwd h, cwd, logical }
  return (← platformData).map fun base => { home := base / "fvtrace", cwd, logical, own := true }

def ownerOnly : IO.FileRight := { user := { read := true, write := true, execution := true } }

/-- Makes the data folder when it is absent. In the place fvTrace chose, only this user can open it
(mode 0700, as the XDG Base Directory Specification asks): it holds every claim on record + the
error output of failed replays. A folder that exists, or that `FVTRACE_HOME` names, keeps the mode
the user gave it. -/
def ensureHome (home : System.FilePath) (own : Bool) : IO Unit := do
  if ← pathPresent home then return
  IO.FS.createDirAll home
  if own then IO.setAccessRights home ownerOnly

/-- A 255-byte component leaves room for `-` + twelve digest digits. -/
def entryPrefixBytes : Nat := 255 - 1 - 12

/-- `<bounded folder name>-<12 hex digits of SHA-256 of its real path>`: readable + distinct for
same-named folders; a short basename keeps its existing entry. -/
def entryName (project : System.FilePath) : IO String := do
  let name := (project.fileName.getD "project").map fun c =>
    if c.isAlphanum || c == '-' || c == '_' || c == '.' then c else '-'
  let mut stem := ""
  for c in name.toList do
    if stem.utf8ByteSize + c.utf8Size > entryPrefixBytes then break
    stem := stem.push c
  let digest ← Digest.ofString project.toString
  return s!"{stem}-{String.ofList (digest.toList.take 12)}"

structure Target where
  /-- The trace a command reads (`pin` + `review` write it back). -/
  trace : System.FilePath
  /-- The project folder (real path): receipts are checked against it. -/
  project : System.FilePath
  /-- The path that names the entry (`keyOf`): the project's real path, or the link it was named
  through; `project.json` records it. -/
  key : System.FilePath := project
  /-- The project's folder in the data folder (it may not exist yet). -/
  entry : System.FilePath
  /-- `Env.own` of its data folder. -/
  own : Bool := false

def Target.cacheFile (t : Target) : System.FilePath := t.entry / "cache.json"

/-- Every `pin --replay` + `verify --run` run, one D-canon JSON line each (`kernel.md` § Replay). -/
def Target.logFile (t : Target) : System.FilePath := t.entry / "replays.log"

def projectFile (entry : System.FilePath) : System.FilePath := entry / "project.json"

def projectJson (project : System.FilePath) : Value := .obj [("path", .str project.toString)]

/-- The project's data-folder entry, created with its `project.json` when absent. -/
def Target.ensureEntry (t : Target) : IO Unit := do
  if let some home := t.entry.parent then ensureHome home t.own
  IO.FS.createDirAll t.entry
  unless ← pathPresent (projectFile t.entry) do
    writeText (projectFile t.entry) (projectJson t.key).pretty

/-- `dir / name` with one separator: Lean's `/` adds one after a root's own (`/` + `usr` → `//usr`),
and a real path never holds two. -/
def childOf (dir : System.FilePath) (name : String) : System.FilePath :=
  if System.FilePath.pathSeparators.any (dir.toString.endsWith ·.toString) then dir.toString ++ name
  else dir / name

/-- `path` (present or a dangling link) is a link: its real path is not its folder's real path +
its name. Lean 4.35's `symlinkMetadata` follows links on Windows (it is `metadata` there), so the
test goes through real paths. -/
def isLink (path : System.FilePath) : IO Bool := do
  let some parent := path.parent | return false
  let some name := path.fileName | return false
  try return (← IO.FS.realPath path) != childOf (← IO.FS.realPath parent) name
  catch _ => return true

/-- The path that keys a project's entry: a folder that is itself a link (`current` → a release
folder; user ruling) = the link's own path, its parent resolved (a link above it, e.g. macOS `/tmp`,
changes nothing), so the trace stays when the link moves; any other folder = its real path. -/
def keyOf (p : System.FilePath) : IO System.FilePath := do
  -- `--project current/` names the link too: its trailing separators go.
  let cs := p.toString.toList.reverse.dropWhile (System.FilePath.pathSeparators.contains ·)
  let cs := cs.reverse
  let p : System.FilePath := if cs.isEmpty then p else String.ofList cs
  let real ← IO.FS.realPath p
  match p.parent, p.fileName with
  | some parent, some name =>
    -- `fileName` is `none` for `.`, `..` + a trailing separator; `normalize` (case on Windows)
    -- keeps a typed case from faking a link.
    let named := childOf (← IO.FS.realPath parent) name
    return if named.normalize != real.normalize then named else real
  | _, _ => return real

/-- The project recorded beside a trace in the data folder, if `file` is one. -/
def recordedProject (env : Env) (file : System.FilePath) :
    IO (Option (System.FilePath × System.FilePath)) := do
  try
    let some dir := file.parent | return none
    let some above := (← IO.FS.realPath dir).parent | return none
    unless above == (← IO.FS.realPath env.home) do return none
    match Json.parse (← IO.FS.readBinFile (projectFile dir)) with
    | .ok (.obj [("path", .str p)]) =>
      let p : System.FilePath := p
      unless ← p.isDir do return none
      return some (← IO.FS.realPath p, ← keyOf p)
    | _ => return none
  catch _ => return none

/-- Project = `--project DIR`, else the project recorded beside a data-folder `--trace`, else the
current folder. Trace = `--trace FILE`, else the project's trace in the data folder. -/
def resolve (env : Env) (project trace : Option String) : IO (Except String Target) := do
  let given ← match project with
    | some dir =>
      let p := absolute env.cwd dir
      unless ← p.isDir do return .error s!"no folder {dir}; give --project an existing folder"
      pure (some (← IO.FS.realPath p, ← keyOf p))
    | none => pure none
  let file := trace.map (absolute env.cwd)
  let recorded ← match given, file with
    | none, some f => recordedProject env f
    | _, _ => pure none
  let (root, key) ← match given <|> recorded with
    | some r => pure r
    | none => do
      let real ← IO.FS.realPath env.cwd
      pure (real, ← match env.logical with | some l => keyOf l | none => pure real)
  let entry := env.home / (← entryName key)
  return .ok { trace := file.getD (entry / "trace.json"), project := root, key, entry,
               own := env.own }

/-- Deletes `dir` and everything in it, removing each link itself instead of entering it (Lean
4.35's `removeDirAll` enters a link to a folder on Windows and deletes what it points at). -/
partial def removeTree (dir : System.FilePath) : IO Unit := do
  for ent in ← dir.readDir do
    if (← ent.path.isDir) && !(← isLink ent.path) then removeTree ent.path
    -- A link to a folder goes with rmdir on Windows, with unlink elsewhere.
    else try IO.FS.removeFile ent.path catch _ => IO.FS.removeDir ent.path
  IO.FS.removeDir dir

/-- A well-formed trace to start from: the analysis + the existing subject, nothing claimed. -/
def starter (project : System.FilePath) : Trace :=
  let name := project.fileName.getD ""
  let title := if Decode.validText name then name else "Analysis"
  { analysis := { id := "A", title,
                  summary := "Replace this summary with what the analysis sets out to show." },
    subjects := [{ id := "S", title, kind := .existing }],
    questions := [], facts := [], claims := [] }

end Fvtrace.Store
