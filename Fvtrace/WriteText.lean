/-!
# Writing a text file

A module of its own: the shipped commands (`Store`) and the page engine's build tool
(`FvtraceWasm.Build`, which the engine's own closure must not pull in) share it.
-/

namespace Fvtrace

/-- `IO.FS.writeFile` leaves the last block to the handle's close, whose error nobody sees (a full
disk cuts the file unnoticed): the flush reports it. -/
def writeText (path : System.FilePath) (body : String) : IO Unit := do
  let h ← IO.FS.Handle.mk path .write
  h.putStr body
  h.flush

end Fvtrace
