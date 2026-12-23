import Tests

def main (args : List String) : IO UInt32 := do
  -- The replay tests run this binary as their verifier (no shell on any OS).
  if let "--replay-fixture" :: steps := args then return ← Tests.Replay.fixture steps
  -- The page engine's differential test (tests/engine/) compares the WebAssembly build with this
  -- native engine, for requests a command line cannot carry (a NUL) too.
  if let ["--answer-snapshot", snapshot, requests] := args then
    return ← Tests.Snapshot.answerFile snapshot requests
  -- The imports that the build's link check lets in, for the loader's own test (tests/engine/).
  if args == ["--allowed-imports"] then
    IO.println (Fvtrace.Json.Value.arr (FvtraceWasm.Binary.allowedImports.map fun (m, n) =>
      .arr [.str m, .str n])).canonical
    return 0
  Tests.report (← Tests.exec Tests.all)
