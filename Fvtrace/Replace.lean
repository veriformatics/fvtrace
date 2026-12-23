import Fvtrace.Digest
import Fvtrace.Store

/-!
# Replacing a file whole

A reader never sees half a file, a failed write leaves the old one, and no other file beside it
changes: the new content goes into a temporary file of this call's own, then takes the file's name.
-/

namespace Fvtrace.Replace

@[extern "fvtrace_create_like"]
opaque createLikePosix (path like : @& String) : IO Unit

/-- Makes `path`, new + empty; an entry already there, a planted link included, stays as it is
(`alreadyExists`). Where `like` exists, `path` has its owner, group + mode, so a file the user made
private stays private while + after it is replaced; else the user's umask decides. -/
def createLike (path like : System.FilePath) : IO Unit := do
  if System.Platform.isWindows then let _ ← IO.FS.Handle.mk path .writeNew
  else createLikePosix path.toString like.toString

/-- A temporary file's name: short, since the file's own name can fill the 255 bytes a folder
allows, and random, so it meets no other file. -/
def freshName : IO String := return s!".fvtrace-{Digest.hex (← IO.getRandomBytes 8)}"

/-- Makes a file beside `file` under the first of `name`'s names that is free (8 tries). -/
def sibling (file : System.FilePath) (name : IO String) : IO System.FilePath := do
  let dir := file.parent.getD "."
  let rec go : Nat → IO System.FilePath
    | 0 => throw (IO.userError s!"no free name for a temporary file in {dir}")
    | tries + 1 => do
      let tmp := dir / (← name)
      try
        createLike tmp file
        return tmp
      catch e => if e matches .alreadyExists .. then go tries else throw e
  go 8

/-- Writes `body` to `file`. A link is followed: the file it names changes, the link stays. -/
def replaceFile (file : System.FilePath) (body : String) (name : IO String := freshName) :
    IO Unit := do
  let file ← if ← Store.pathPresent file then IO.FS.realPath file else pure file
  let tmp ← sibling file name
  try
    Store.writeText tmp body
    IO.FS.rename tmp file
  catch e =>
    try IO.FS.removeFile tmp catch _ => pure ()
    throw e

end Fvtrace.Replace
