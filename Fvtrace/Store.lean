import Fvtrace.Decode
import Fvtrace.Digest
import Fvtrace.Json
import Fvtrace.WriteText

/-!
# Where fvTrace keeps its files

One folder per project in fvTrace's data folder (`FVTRACE_HOME`, else the platform data folder +
`fvtrace`): `trace.json`, `project.json` (the project folder it belongs to), `cache.json`
(artifact digests) and `replays.log`; beside them `serve/` (mode 0700): the page that sends the
browser to a running `fvtrace serve`, the run's token inside (`Cli.openBrowser`). fvTrace writes
into the project folder only where the user points it there: `--trace` naming a file in it,
`FVTRACE_HOME` or `skills install --dir` inside it.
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

/-- `<bounded folder name>-<12 hex digits of SHA-256 of its path>`: readable + distinct for
same-named folders. `resolve` gives the path: the project's real path, or the link's own when the
project folder was named through one. -/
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
  /-- The trace a command reads (`pin`, `review` + `verify --run` write it back). -/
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

/-- `name` under `dir`, with one separator: Lean's `/` adds one after a root's own (`/` + `usr` →
`//usr`), and a real path never holds two. `name` is always appended: Lean's `/` returns an
absolute right side alone (a leading separator; on Windows a drive prefix, `C:x`), which would
take a path that a trace names out of the folder it belongs under. -/
def childOf (dir : System.FilePath) (name : String) : System.FilePath :=
  if System.FilePath.pathSeparators.any (dir.toString.endsWith ·.toString) then dir.toString ++ name
  else dir.toString ++ System.FilePath.pathSeparator.toString ++ name

/-- `inner` lies in the folder `outer`, or is that folder (both real paths). A root alone (`/`,
`C:\`) ends in an empty component, which no path below it repeats. -/
def within (outer inner : System.FilePath) : Bool :=
  let folder := outer.components
  let folder := if folder.getLast? == some "" then folder.dropLast else folder
  folder.isPrefixOf inner.components

/-- `path` (present or a dangling link) is a link: its real path is not its folder's real path +
its name. Lean 4.35's `symlinkMetadata` follows links on Windows (it is `metadata` there), so the
test goes through real paths. -/
def isLink (path : System.FilePath) : IO Bool := do
  let some parent := path.parent | return false
  let some name := path.fileName | return false
  try return (← IO.FS.realPath path) != childOf (← IO.FS.realPath parent) name
  catch _ => return true

/-- Why fvTrace writes no file of its own at `path` or below it: a link stands there. -/
def linkRefusal (path : System.FilePath) : IO.Error :=
  .userError s!"{path} is a link, and fvtrace does not write its own files through a link; \
    remove the link"

/-- Makes `dir`, a folder of fvTrace's own (a project's entry, `serve`), and refuses one that is a
link: its files would land in the folder that the link names, which another user of a shared data
folder may have chosen. Lean opens no folder by descriptor, so a link that takes the folder's
place after this test is not seen. -/
def ownFolder (dir : System.FilePath) : IO Unit := do
  IO.FS.createDirAll dir
  if ← isLink dir then throw (linkRefusal dir)

/-- A temporary file's name: short, since the file's own name can fill the 255 bytes a folder
allows, and random, so it meets no other file. -/
def freshName : IO String := return s!".fvtrace-{Digest.hex (← IO.getRandomBytes 8)}"

/-- `body` in a new file at `path` (exclusive create), closed on return. -/
private def writeNew (path : System.FilePath) (body : String) : IO Unit :=
  IO.FS.withFile path .writeNew fun h => do h.putStr body; h.flush

/-- A failed move onto the taken name `path`, as `alreadyExists`: Lean 4.37 words it on Windows as
text that ends in the system's error code (183 = ERROR_ALREADY_EXISTS), elsewhere by its kind. -/
def takenName (windows : Bool) (path : System.FilePath) (e : IO.Error) : IO.Error :=
  if windows && (toString e).endsWith ": 183"
    then .alreadyExists path.toString 183 "file already exists" else e

/-- `createNew` by a move that replaces nothing: the file is made under a name of its own beside
`path`, then takes the name in one step. -/
def createByMove (path : System.FilePath) (body : String) : IO Unit := do
  let tmp := path.withFileName (← freshName)
  try
    writeNew tmp body
    IO.FS.renameIfNew tmp path
  catch e =>
    try IO.FS.removeFile tmp catch _ => pure ()
    throw (takenName System.Platform.isWindows path e)

/-- Makes `path`, a name of fvTrace's own, a new file that holds `body`; a name that is taken
throws `alreadyExists`, whatever has it, a link that names no file included. One step takes the
name, so of the commands that make the file at once one does + none removes it. POSIX: the
exclusive create (`O_EXCL`, on every file system; the body follows, so a reader can meet the file
without it). Windows' own (`CREATE_NEW`) goes through a link that names no file + makes that file,
so there a move of the whole file decides. -/
def createNew (path : System.FilePath) (body : String) : IO Unit :=
  if System.Platform.isWindows then createByMove path body else writeNew path body

/-- The project's data-folder entry, created with its `project.json` when absent. The record is
written as a new file alone (`createNew`): one already there stays, a link to a file under its
name too, and no file is made through a link that names none. -/
def Target.ensureEntry (t : Target) : IO Unit := do
  if let some home := t.entry.parent then ensureHome home t.own
  ownFolder t.entry
  try createNew (projectFile t.entry) (projectJson t.key).pretty
  catch e => unless e matches .alreadyExists .. do throw e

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

/-- The project recorded beside a trace in the data folder: `none` = `file` is no such trace. A
record that names no folder is an error: another folder's files would then answer for the trace's
evidence. -/
def recordedProject (env : Env) (file : System.FilePath) :
    IO (Except String (Option (System.FilePath × System.FilePath))) := do
  let some dir := file.parent | return .ok none
  let inHome ← try pure ((← IO.FS.realPath dir).parent == some (← IO.FS.realPath env.home))
    catch _ => pure false
  unless inHome do return .ok none
  let record := projectFile dir
  unless ← pathPresent record do return .ok none
  let .ok (.obj [("path", .str p)]) := Json.parse (← IO.FS.readBinFile record)
    | return .error s!"{record} does not name the project folder of {file}; give --project DIR"
  let p : System.FilePath := p
  unless ← p.isDir do
    return .error s!"no folder {p}, the project folder of {file}; restore it, or give --project DIR"
  return .ok (some (← IO.FS.realPath p, ← keyOf p))

/-- The file of fvTrace's own in the project's entry that `trace` names, directly or through a link:
reading it as a trace, a command would then write its digests or its log over that trace. -/
def Target.ownFile (t : Target) : IO (Option System.FilePath) := do
  let real := fun (p : System.FilePath) => do try IO.FS.realPath p catch _ => pure p
  let trace ← real t.trace
  for p in [t.cacheFile, t.logFile, projectFile t.entry] do
    if (← real p) == trace then return some p
  return none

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
    | none, some f => match ← recordedProject env f with
      | .ok r => pure r
      | .error m => return .error m
    | _, _ => pure none
  let (root, key) ← match given <|> recorded with
    | some r => pure r
    | none => do
      let real ← IO.FS.realPath env.cwd
      pure (real, ← match env.logical with | some l => keyOf l | none => pure real)
  let entry := env.home / (← entryName key)
  let target : Target := { trace := file.getD (entry / "trace.json"), project := root, key, entry,
                           own := env.own }
  if let some p ← target.ownFile then
    return .error s!"{p} is a file that fvtrace keeps for this project, not a trace; give another \
      --trace"
  return .ok target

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
