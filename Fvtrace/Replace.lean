import Fvtrace.Digest
import Fvtrace.Store

/-!
# Replacing a file whole

A reader never sees half a file, a failed write leaves the old one, and no other file beside it
changes: the new content goes into a temporary file of this call's own, then takes the file's name.
-/

namespace Fvtrace.Replace

@[extern "fvtrace_write_like"]
opaque writeLikePosix (path like body : @& String) : IO Unit

/-- Writes `body` to `path`, a new file; an entry already there, a planted link included, stays as
it is (`alreadyExists`), a failed write leaves no file. Where `like` exists, `path` has its owner,
group + mode, so a file the user made private stays private while + after it is replaced; else the
user's umask decides. -/
def writeNew (path like : System.FilePath) (body : String) : IO Unit := do
  unless System.Platform.isWindows do
    return ← writeLikePosix path.toString like.toString body
  let h ← IO.FS.Handle.mk path .writeNew
  try
    h.putStr body
    h.flush
  catch e =>
    try IO.FS.removeFile path catch _ => pure ()
    throw e

/-- A temporary file's name: short, since the file's own name can fill the 255 bytes a folder
allows, and random, so it meets no other file. -/
def freshName : IO String := return s!".fvtrace-{Digest.hex (← IO.getRandomBytes 8)}"

/-- Writes `body` to a file beside `file`, under the first of `name`'s names that is free
(8 tries); `like` = the file whose owner + mode it takes (`writeNew`). -/
def writeBeside (file : System.FilePath) (body : String) (name : IO String)
    (like : System.FilePath := file) : IO System.FilePath := do
  let dir := file.parent.getD "."
  let rec go : Nat → IO System.FilePath
    | 0 => throw (IO.userError s!"no free name for a temporary file in {dir}")
    | tries + 1 => do
      let tmp := dir / (← name)
      try
        writeNew tmp like body
        return tmp
      catch e => if e matches .alreadyExists .. then go tries else throw e
  go 8

/-- Gives the temporary file `tmp` the name `file`; a failed move leaves no temporary file. -/
def moveInto (tmp file : System.FilePath) : IO Unit := do
  try IO.FS.rename tmp file
  catch e =>
    try IO.FS.removeFile tmp catch _ => pure ()
    throw e

/-- Writes `body` to `file`. A link is followed: the file it names changes, the link stays. -/
def replaceFile (file : System.FilePath) (body : String) (name : IO String := freshName) :
    IO Unit := do
  let file ← if ← Store.pathPresent file then IO.FS.realPath file else pure file
  moveInto (← writeBeside file body name) file

/-- Writes `body` to `file`, a file of fvTrace's own that no user names (the digest cache,
`serve`'s page). A link under its name is replaced, never followed: the new file takes the name
itself, so a link that another user of a shared data folder planted sends the write nowhere. The
new file has the old one's owner + mode unless the old one is a link (then the user's umask). -/
def replaceOwn (file : System.FilePath) (body : String) (name : IO String := freshName) :
    IO Unit := do
  -- `""` names no file: `writeNew` then leaves the mode to the umask.
  let link ← Store.isLink file
  moveInto (← writeBeside file body name (if link then "" else file)) file

end Fvtrace.Replace
