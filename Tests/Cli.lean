import Fvtrace
import Tests.Harness
import Tests.Scale

namespace Tests.Cli
open Tests

def tests : TestM Unit := do
  let (rc, out, _) ← capture (Fvtrace.Cli.run ["--version"])
  checkEq "cli: --version rc" rc 0
  checkEq "cli: --version prints the version" out s!"fvtrace {Fvtrace.version}\n"
  let (rc, out, _) ← capture (Fvtrace.Cli.run ["--help"])
  checkEq "cli: --help rc" rc 0
  check "cli: --help prints usage on stdout" (out.startsWith "usage: fvtrace")
  let (rc, out, err) ← capture (Fvtrace.Cli.run [])
  checkEq "cli: no command rc" rc 2
  check "cli: no command prints usage on stderr" (out.isEmpty && err.startsWith "usage: fvtrace")
  let (rc, _, err) ← capture (Fvtrace.Cli.run ["bogus"])
  checkEq "cli: unknown command rc" rc 2
  -- A usage error = its message + where the options are, no usage text (user ruling).
  checkEq "cli: unknown command named, then where the commands are" err
    "fvtrace: unknown command 'bogus'\nTo see the commands, run fvtrace --help.\n"
  let (rc, out, err) ← capture (Fvtrace.Cli.run ["claims", "--frob"])
  check "cli: an unknown option = its message + the command's help, rc 2"
    (rc == 2 && out.isEmpty &&
      err == "fvtrace: unknown option --frob\nTo see the options, run fvtrace claims --help.\n") err
  let (rc, out, err) ← capture (Fvtrace.Cli.run ["schema", "unexpected"])
  check "cli: schema names its unexpected argument, not an unknown command"
    (rc == 2 && out.isEmpty && count err "unexpected argument \"unexpected\"" == 1) err
  -- `<command> --help` (user ruling): that command's usage, rc 0; the full usage lists each.
  let words := ["init", "path", "check", "pin", "verify", "review", "claims", "gaps",
    "experiments", "plan", "eval", "export", "serve", "schema", "skills"]
  checkEq "cli: every command has its own usage"
    (words.filter fun w => (Fvtrace.Cli.commandUsage w).isNone) []
  checkEq "cli: the full usage carries every command's block"
    (Fvtrace.Cli.commands.filter fun c =>
      count Fvtrace.Cli.usage (String.join (c.block.map (· ++ "\n"))) != 1).length 0
  let (rc, out, err) ← capture (Fvtrace.Cli.run ["claims", "--question", "Q", "--help"])
  check "cli: claims --help prints its usage + the shared options, rc 0"
    (rc == 0 && err.isEmpty && out.startsWith "usage: fvtrace claims [--question Q | --json]\n" &&
      count out "--project DIR" == 1 && count out "--whatif FACT=STATUS" == 1) out
  let (rc, out, _) ← capture (Fvtrace.Cli.run ["schema", "-h"])
  check "cli: schema -h prints its usage alone (no project options), rc 0"
    (rc == 0 && out.startsWith "usage: fvtrace schema\n" && count out "--project" == 0) out
  let (rc, out, _) ← capture (Fvtrace.Cli.run ["skills", "install", "--help"])
  check "cli: skills --help prints both skills usages, rc 0"
    (rc == 0 && count out "usage: fvtrace skills install" == 1 &&
      count out "usage: fvtrace skills show" == 1) out
  let (rc, _, err) ← capture (Fvtrace.Cli.run ["bogus", "--help"])
  check "cli: an unknown command's --help stays a usage error"
    (rc == 2 && err.startsWith "fvtrace: unknown command 'bogus'") err
  for cmd in ["gaps", "experiments", "plan", "eval"] do
    let args := [cmd] ++ (if cmd == "plan" then ["C"] else []) ++ ["--question", "Q"]
    let (rc, out, err) ← capture (Fvtrace.Cli.run args)
    check s!"cli: {cmd} refuses the claims-only --question option"
      (rc == 2 && out.isEmpty && err.startsWith "fvtrace: unknown option --question\n") err

/-- Two flags that a command refuses together read as a choice (`|`) in its synopsis; the refusal
comes before the command reads anything, a project or trace that does not exist included. -/
def exclusiveTests : TestM Unit := do
  for (cmd, spec) in [("claims", Fvtrace.Cli.claimsSpec), ("eval", Fvtrace.Cli.evalOnlySpec),
      ("skills", Fvtrace.Cli.skillsSpec)] do
    check s!"cli: {cmd} has flags that exclude each other" (!spec.exclusive.isEmpty)
    for (a, b) in spec.exclusive do
      let line := (((Fvtrace.Cli.commandUsage cmd).getD "").splitOn "\n").headD ""
      let between := (((line.splitOn a).getD 1 "").splitOn b).headD ""
      check s!"cli: {cmd}'s synopsis offers {a} or {b}"
        (count line b == 1 && count between " | " == 1 && count between "]" == 0) line
      let value := fun (f : String) => if spec.valued.contains f then [f, "x"] else [f]
      let words := (if cmd == "skills" then ["skills", "install"] else [cmd]) ++ value a ++ value b
      let (rc, out, err) ← capture (Fvtrace.Cli.runIn { home := "absent", cwd := "." } <|
        words ++ if spec.valued.contains "--trace" then ["--trace", "absent.json"] else [])
      check s!"cli: {cmd} refuses {a} with {b} before it reads anything"
        (rc == 2 && out.isEmpty &&
          err == s!"fvtrace: give {a} or {b}, not both\n{Fvtrace.Cli.helpPointer cmd}\n") err

/-- `serve`'s bind address: loopback by default, a concrete `--host`, wildcards refused. -/
def bindTests : TestM Unit := do
  let v4 := fun (h : Option String) (want : Std.Net.IPv4Addr) (name : String) =>
    match Fvtrace.Cli.bindAddress h 8642 with
    | .ok (.v4 a, n) => a.addr == want && a.port == 8642 && n == name
    | _ => false
  check "serve: loopback 127.0.0.1 by default" (v4 none (Std.Net.IPv4Addr.ofParts 127 0 0 1)
    "127.0.0.1")
  check "serve: --host takes a concrete IPv4 address"
    (v4 (some "192.168.1.5") (Std.Net.IPv4Addr.ofParts 192 168 1 5) "192.168.1.5")
  -- The name = the address as a browser writes it (WHATWG URL Standard; each expected value =
  -- `new URL("http://[…]/").hostname` in Node).
  for (typed, name) in [("fe80::1", "[fe80::1]"), ("0:0:0:0:0:0:0:1", "[::1]"),
      ("2001:DB8:0:0:1:0:0:1", "[2001:db8::1:0:0:1]"), ("1:0:0:2:0:0:0:3", "[1:0:0:2::3]"),
      ("1:0:2:3:4:5:6:7", "[1:0:2:3:4:5:6:7]"), ("fe80:0:0:0:0:0:0:0", "[fe80::]"),
      ("::ffff:1.2.3.4", "[::ffff:102:304]")] do
    checkEq s!"serve: --host {typed} is named as browsers write it"
      (match Fvtrace.Cli.bindAddress (some typed) 8642 with | .ok (.v6 _, n) => n | _ => "") name
  check "serve: the IPv4 wildcard is refused"
    ((Fvtrace.Cli.bindAddress (some "0.0.0.0") 8642).toOption.isNone)
  check "serve: the IPv6 wildcard is refused"
    ((Fvtrace.Cli.bindAddress (some "::") 8642).toOption.isNone)
  check "serve: a host name is refused"
    ((Fvtrace.Cli.bindAddress (some "lab") 8642).toOption.isNone)
  checkEq "serve: the default port is 8718" Fvtrace.Cli.defaultPort 8718
  let hex := "0123456789abcdef0123456789abcdef"
  checkEq "serve: a token file's hex token, its newline dropped" (Fvtrace.Cli.tokenOf s!"{hex}\n")
    (some hex)
  checkEq "serve: a token file's base64url token, white space around it dropped"
    (Fvtrace.Cli.tokenOf s!" \t{hex}-_AZ\r\n") (some s!"{hex}-_AZ")
  checkEq "serve: a token of 31 characters is refused" (Fvtrace.Cli.tokenOf (hex.drop 1).toString)
    none
  checkEq "serve: an empty token file is refused" (Fvtrace.Cli.tokenOf "\n") none
  -- server.md: a run's token = 16 random bytes, hex.
  let t1 ← Fvtrace.Cli.newToken
  let t2 ← Fvtrace.Cli.newToken
  check "serve: a run's token is 32 lowercase hex digits, new each run"
    (t1.length == 32 && t1.all (fun c => c.isDigit || ('a' ≤ c && c ≤ 'f')) && t1 != t2) t1
  -- kernel.md § Replay, Log: `at` = the local date-time, two digits each field.
  checkEq "replay log: a run's time stamp pads each field to two digits"
    (Fvtrace.Cli.stampOf "2000-01-02" 10 9 0, Fvtrace.Cli.stampOf "2000-01-02" 23 59 10)
    (("2000-01-02", "2000-01-02T10:09:00"), ("2000-01-02", "2000-01-02T23:59:10"))
  for bad in [" ", "+", "/", "=", ".", "é", "\x00"] do
    checkEq s!"serve: a token holding {repr bad} is refused" (Fvtrace.Cli.tokenOf s!"{hex}{bad}x")
      none
  -- A recording `start` (bound port = 40000 + call number), `[::1]` busy on its first try.
  let log ← IO.mkRef (#[] : Array String)
  let served ← Fvtrace.Cli.serveLoopback 0 fun a => do
    let n := (← log.get).size
    log.modify (·.push (toString a))
    if a matches .v6 _ && n == 1 then throw (.resourceBusy 98 "address already in use")
    return ((40000 + n).toUInt16, log.modify (·.push s!"stop {a}"))
  checkEq "serve: under --port 0 a busy [::1] stops the IPv4 listener and takes another port"
    ((match served with | .ok p => s!"ok {p}" | .error e => e), (← log.get).toList)
    ("ok 40003", ["127.0.0.1:0", "[::1]:40000", "stop 127.0.0.1:0", "127.0.0.1:0", "[::1]:40003"])
  -- `serve` removes its earlier pages by their own name alone; a name near that form stays.
  checkEq "serve: only open-<digits>.html counts as a page of its own"
    (["open-8718.html", "open-1.html", "open-.html", "open-871x.html", "abcde8718.html",
      "abcde123vwxyz", "open-8718.htm", "notes.txt"].map Fvtrace.Cli.ownPage)
    [true, true, false, false, false, false, false, false]
  let opener := fun (vars : List (String × String)) (windows macos : Bool) =>
    Fvtrace.Cli.browserOpener (fun n => vars.lookup n) windows macos
  checkEq "serve: Linux with a display opens through xdg-open"
    (opener [("DISPLAY", ":0")] false false, opener [("WAYLAND_DISPLAY", "wayland-0")] false false)
    (some "xdg-open", some "xdg-open")
  checkEq "serve: Linux without a display prints the link"
    (opener [] false false, opener [("DISPLAY", "")] false false) (none, none)
  checkEq "serve: macOS opens through open" (opener [] false true) (some "open")
  -- Windows looks for a bare program name in the current folder before its system folders.
  checkEq "serve: Windows opens through explorer.exe by its path under the system folder"
    (opener [("SystemRoot", "C:\\Windows")] true false, opener [("SystemRoot", "d:/w")] true false)
    (some "C:\\Windows\\explorer.exe", some "d:/w\\explorer.exe")
  checkEq "serve: Windows without an absolute system folder prints the link"
    (["", "Windows", "C:Windows", "\\Windows", "C:", "1:\\Windows"].map fun root =>
      opener [("SystemRoot", root)] true false)
    [none, none, none, none, none, none]
  checkEq "serve: Windows with no system folder named prints the link" (opener [] true false) none
  checkEq "serve: an SSH session prints the link (the browser is on the other computer)"
    ([false, true].map fun w => (opener [("SSH_CONNECTION", "a"), ("DISPLAY", ":0")] w (!w),
      opener [("SSH_TTY", "/dev/pts/1"), ("DISPLAY", ":0")] w false)) [(none, none), (none, none)]
  checkEq "serve: WSL prints the link (its browser cannot read this file system)"
    (opener [("WSL_DISTRO_NAME", "Ubuntu"), ("DISPLAY", ":0")] false false) none
  let link := "http://fvtrace.localhost:8718/#token=00ff"
  let page := Fvtrace.Cli.redirectPage link
  check "serve: the redirect page sends the browser on to the link"
    (count page s!"content=\"0;url={link}\"" == 1 &&
      count page s!"href=\"{link}\"" == 1 && count page "http://" == 2) page
  -- A missing opener only exits non-zero; a folder it cannot write is what throws.
  IO.FS.withTempDir fun dir => do
    IO.FS.writeFile (dir / "serve") ""
    checkEq "serve: a redirect page it cannot write leaves the link to open by hand"
      (← Fvtrace.Cli.openBrowser { home := dir, cwd := dir } "xdg-open" 8718 link) false

/-- `skills install --dir` + `skills show` (no store: pure suite). -/
def skillTests : TestM Unit := do
  let (rc, out, _) ← capture (Fvtrace.Cli.run ["skills", "show"])
  checkEq "skills: show rc" rc 0
  check "skills: show prints SKILL.md" (out.startsWith "---\nname: fvtrace\n")
  IO.FS.withTempDir fun dir => do
    let (rc, out, _) ← capture (Fvtrace.Cli.run ["skills", "install", "--dir", dir.toString])
    checkEq "skills: install rc" rc 0
    check "skills: install names the folder"
      (count out (dir / "fvtrace").toString == 1) out
    check "skills: install says how to load it"
      (count out "Start a new session of your coding agent to load it." == 1) out
    let mut same := true
    for (path, body) in FvtraceSkill.files do
      same := same && (← IO.FS.readFile (dir / "fvtrace" / path)) == body
    check "skills: every file installed byte-equal" same
    IO.FS.writeFile (dir / "fvtrace" / "SKILL.md") "edited"
    let (rc, _, _) ← capture (Fvtrace.Cli.run ["skills", "install", "--dir", dir.toString])
    checkEq "skills: reinstall replaces its own copy rc" rc 0
    check "skills: reinstall restores the skill"
      ((← IO.FS.readFile (dir / "fvtrace" / "SKILL.md")) ==
        (FvtraceSkill.files.lookup "SKILL.md").get!)
    IO.FS.removeFile (dir / "fvtrace" / ".fvtrace-skill")
    let (rc, out, err) ← capture (Fvtrace.Cli.run ["skills", "install", "--dir", dir.toString])
    checkEq "skills: a folder fvtrace did not write is refused" rc 2
    check "skills: a refused install does not say it loads"
      (count out "Start a new session" == 0) out
    check "skills: the refusal names the folder"
      (count err "was not written by fvtrace" == 1) err
  IO.FS.withTempDir fun dir => do
    let target := dir / "elsewhere"
    IO.FS.createDirAll target
    IO.FS.writeFile (target / ".fvtrace-skill") "planted"
    IO.FS.writeFile (target / "keep.txt") "the user's file"
    IO.FS.createDirAll (dir / "skills")
    let linked ← symlink target (dir / "skills" / "fvtrace")
    check "skills: the linked skill folder exists" linked
    let (rc, _, _) ← capture (Fvtrace.Cli.run ["skills", "install", "--dir",
      (dir / "skills").toString])
    checkEq "skills: a linked skill folder is refused" rc 2
    check "skills: the link's target keeps its files" (← (target / "keep.txt").pathExists)
    check "skills: a link reads as a link, its target as a folder"
      ((← Fvtrace.Store.isLink (dir / "skills" / "fvtrace")) && !(← Fvtrace.Store.isLink target))
    unlink (dir / "skills" / "fvtrace")
    IO.FS.writeFile (dir / "gone.txt") "soon gone"
    let dangling ← symlink (dir / "gone.txt") (dir / "dangling")
    IO.FS.removeFile (dir / "gone.txt")
    check "skills: a dangling link reads as a link"
      (dangling && (← Fvtrace.Store.isLink (dir / "dangling")))
    unlink (dir / "dangling")
    -- A link planted inside an installed copy goes with the copy; what it points at stays.
    let (rc, _, _) ← capture (Fvtrace.Cli.run ["skills", "install", "--dir",
      (dir / "skills").toString])
    checkEq "skills: install beside the removed link rc" rc 0
    let planted ← symlink target (dir / "skills" / "fvtrace" / "planted")
    check "skills: a link can be planted in the installed copy" planted
    let (rc, _, _) ← capture (Fvtrace.Cli.run ["skills", "install", "--dir",
      (dir / "skills").toString])
    checkEq "skills: reinstall over a planted link rc" rc 0
    check "skills: reinstall removes the planted link, not what it points at"
      ((← (target / "keep.txt").pathExists) &&
        !(← (dir / "skills" / "fvtrace" / "planted").pathExists))
  let (rc, _, _) ← capture (Fvtrace.Cli.run ["skills", "install", "--agent", "vim"])
  checkEq "skills: an unknown agent rc" rc 2
  let (rc, _, _) ← capture (Fvtrace.Cli.run ["skills"])
  checkEq "skills: no subcommand rc" rc 2

/-- Whether a file's mode is exactly `mode` (Lean's `Metadata` carries none). -/
def hasMode (file : System.FilePath) (mode : String) : IO Bool := do
  let out ← IO.Process.output { cmd := "find", args := #[file.toString, "-perm", mode] }
  return out.stdout.trimAscii.toString == file.toString

/-- kernel.md ` Replay, Notice (writes): the file is replaced whole; nothing beside it changes. -/
def writeTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let entries := do return ((← dir.readDir).map (·.fileName)).qsort (· < ·)
    let victim := dir / "victim.txt"
    IO.FS.writeFile victim "keep"
    let linked ← symlink victim (dir / "taken")
    check "write: a link can be planted at the temporary name" linked
    let names ← IO.mkRef ["taken", "taken", "free"]
    let next := names.modifyGet fun ns => (ns.headD "free", ns.tail)
    let file := dir / "trace.json"
    Fvtrace.Replace.replaceFile file "new" next
    checkEq "write: a taken temporary name is left alone, the next free one is used"
      ((← IO.FS.readFile victim), (← IO.FS.readFile file), (← names.get), (← entries).toList)
      ("keep", "new", [], ["taken", "trace.json", "victim.txt"])
    names.set (List.replicate 8 "taken" ++ ["free"])
    let result ← (Fvtrace.Replace.replaceFile file "newer" next).toBaseIO
    check "write: eight taken temporary names leave the file as it was"
      ((result matches .error _) && (← names.get) == ["free"] &&
        (← IO.FS.readFile file) == "new" && (← IO.FS.readFile victim) == "keep")
    unlink (dir / "taken")
    IO.FS.writeFile (dir / "trace.json.fvtrace-tmp") "the user's own"
    Fvtrace.Replace.replaceFile file "second"
    checkEq "write: a file of the user's beside it stays, no temporary file is left"
      ((← IO.FS.readFile file), (← IO.FS.readFile (dir / "trace.json.fvtrace-tmp")),
        (← entries).toList)
      ("second", "the user's own", ["trace.json", "trace.json.fvtrace-tmp", "victim.txt"])
    -- More than one write's worth, with bytes outside ASCII: all of it, at its size in bytes.
    let large := "é".pushn 'x' 3000000 ++ "é"
    Fvtrace.Replace.replaceFile file large
    check "write: a large body arrives whole" ((← IO.FS.readFile file) == large)
    -- Windows refuses a path past MAX_PATH (260) whatever writes it.
    unless System.Platform.isWindows do
      let long := dir / "".pushn 'n' 250
      Fvtrace.Replace.replaceFile long "long"
      checkEq "write: a name near the folder's limit is written" (← IO.FS.readFile long) "long"
    let alias := dir / "alias.json"
    let linked ← symlink file alias
    Fvtrace.Replace.replaceFile alias "through"
    check "write: a file named through a link is replaced, the link stays"
      (linked && (← IO.FS.readFile file) == "through" && (← Fvtrace.Store.isLink alias))
    unlink alias
    let blocked := dir / "blocked"
    IO.FS.createDir blocked
    let before ← entries
    let result ← (Fvtrace.Replace.replaceFile blocked "temporary body").toBaseIO
    check "write: a failed rename keeps its destination and removes its temporary"
      ((result matches .error _) && (← blocked.isDir) && (← blocked.readDir).isEmpty &&
        (← entries) == before)
      (match result with | .ok _ => "write succeeded" | .error e => toString e)
    unless System.Platform.isWindows do
      for (mode, rights) in [("600", ({ user := { read := true, write := true } } : IO.FileRight)),
          ("640", { user := { read := true, write := true }, group := { read := true } }),
          ("664", { user := { read := true, write := true },
                    group := { read := true, write := true }, other := { read := true } })] do
        IO.setAccessRights file rights
        let tmp := dir / "mode-probe"
        Fvtrace.Replace.writeNew tmp file "temporary"
        let atOnce ← hasMode tmp mode
        IO.FS.removeFile tmp
        Fvtrace.Replace.replaceFile file mode
        check s!"write: a file of mode {mode} keeps it, its temporary file has it too"
          (atOnce && (← hasMode file mode) && (← IO.FS.readFile file) == mode)

/-- kernel.md D-json: a trace of exactly 16 MiB is written; one byte more is refused, the file
left as it was. Native (`cli-store` area): a 16 MiB string costs ~45 s under the interpreter. -/
def sizeCapTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let t0 ← fixture
    let sized := fun (n : Nat) =>
      { t0 with analysis := { t0.analysis with summary := String.ofList (List.replicate n 'x') } }
    let base := (Fvtrace.Encode.trace (sized 1)).pretty.utf8ByteSize
    let atCap := sized (1 + Fvtrace.maxTraceBytes - base)
    let capFile := dir / "cap.json"
    Fvtrace.Cli.writeTrace capFile atCap
    checkEq "write: a trace of exactly the size limit is written"
      (← capFile.metadata).byteSize.toNat Fvtrace.maxTraceBytes
    let over ← (Fvtrace.Cli.writeTrace capFile (sized (2 + Fvtrace.maxTraceBytes - base))).toBaseIO
    check "write: one byte past the size limit is refused, the file kept"
      ((over matches .error _) && (← capFile.metadata).byteSize.toNat == Fvtrace.maxTraceBytes)

/-- A trace is read only from a regular file and only up to one byte past the size limit. -/
def readTests : TestM Unit := do
  IO.FS.withTempDir fun dir => do
    let at_ := fun (limit : Nat) (file : System.FilePath) =>
      Fvtrace.Session.readWithin limit { trace := file, project := dir, entry := dir / "e" } true
    let codes := fun (r : Except Fvtrace.Session.Problem (Except (Array Fvtrace.Decode.Diag)
        Fvtrace.Trace)) =>
      match r with
      | .ok (.error ds) => ds.toList.map fun d => d.code ++ ": " ++ d.message
      | .ok (.ok _) => ["ok"]
      | .error (.unreadable _ why) => [s!"unreadable: {why}"]
      | .error _ => ["other problem"]
    let spaces := dir / "spaces.json"
    IO.FS.writeFile spaces "           "
    checkEq "read: a trace over the limit is refused by its size" (codes (← at_ 10 spaces))
      ["size: the trace has 11 bytes; the limit is 10 bytes"]
    checkEq "read: a trace at the limit reaches the parser"
      ((codes (← at_ 11 spaces)).map (·.startsWith "syntax")) [true]
    let valid := dir / "valid.json"
    -- The canonical form ends in `}`: a byte short of it no longer parses (the pretty form's
    -- final newline would).
    let text := (Fvtrace.Encode.trace (Fvtrace.Store.starter dir)).canonical
    IO.FS.writeFile valid text
    checkEq "read: a valid trace of exactly the limit decodes whole"
      (codes (← at_ text.utf8ByteSize valid)) ["ok"]
    unless System.Platform.isWindows do
      checkEq "read: a device is never read" (codes (← at_ 10 "/dev/null"))
        ["unreadable: not a regular file"]
      let loop := dir / "loop.json"
      let linked ← symlink loop loop
      check "read: a looping trace link can be made" linked
      let result ← Fvtrace.Session.readWithin 10 { trace := loop, project := dir, entry := dir }
        false
      check "read: an unreadable implicit trace is not reported absent"
        (result matches .error (.unreadable ..))
      unlink loop
      let result ← Fvtrace.Session.readWithin 10 { trace := loop, project := dir, entry := dir }
        false
      check "read: an absent implicit trace is reported absent"
        (result matches .error (.noTrace ..))
    let big := dir / "big.bin"
    IO.FS.writeBinFile big (ByteArray.mk (Array.replicate 1048586 7))
    checkEq "read: a prefix past one chunk stops at its length"
      (← Fvtrace.Session.readPrefix big 1048581).size 1048581
    checkEq "read: a shorter file comes back whole"
      (← Fvtrace.Session.readPrefix big 2000000).size 1048586
    checkEq "read: a prefix of 0 bytes reads nothing" (← Fvtrace.Session.readPrefix big 0).size 0
    -- D-json: a file that grows between its size check and its read yields at most one byte past
    -- the limit (the reader appends before it reads, as a writer racing the check would).
    let growing := dir / "growing.json"
    IO.FS.writeFile growing "abcd"
    let grow := fun (path : System.FilePath) (n : Nat) => do
      let h ← IO.FS.Handle.mk path .append
      h.putStr "efghij"
      h.flush
      Fvtrace.Session.readPrefix path n
    match ← Fvtrace.Session.readRawWithin 4
        { trace := growing, project := dir, entry := dir / "e" } true grow with
    | .ok (.ok bytes) =>
      checkEq "read: a file grown after its size check yields the limit + 1 bytes" bytes.size 5
    | _ => check "read: a file grown after its size check yields the limit + 1 bytes" false

private def groupClaim (id sub : String) : Fvtrace.Claim :=
  { id, subject := sub, question := "Q", level := .descriptive, text := id,
    needs := [id ++ "R"], restates := true }

private def groupFact (id sub : String) : Fvtrace.Fact :=
  { id := id ++ "R", subject := sub, kind := .result, route := .runtimeChecker,
    status := .«open», text := id }

private def groupCreator (id sub result : String) : Fvtrace.Experiment :=
  { id, subject := sub, kind := .dry, effort := .hours, title := id, method := id,
    resources := id, success := [(result, .checked)], caveat := id }

/-- `claims` groups a question's claims on prospective subjects: one group per subject in subject
order, its claims in trace order (the original `subjects.filter prospective` ×
`claims.filter (·.subject == id)`, empty groups dropped). Claims interleave across subjects. -/
def groupTests : TestM Unit := do
  let t : Fvtrace.Trace :=
    { analysis := { id := "A", title := "A", summary := "A" },
      subjects := [{ id := "S", title := "S", kind := .existing },
        { id := "P", title := "P", kind := .prospective, createdBy := some "EP" },
        { id := "T", title := "T", kind := .prospective, createdBy := some "ET" }],
      questions := [{ id := "Q", title := "Q", text := "Q" }],
      facts := [groupFact "T1" "T", groupFact "P1" "P", groupFact "P2" "P", groupFact "T2" "T",
        groupFact "S1" "S"],
      claims := [groupClaim "T1" "T", groupClaim "P1" "P", groupClaim "P2" "P",
        groupClaim "T2" "T", groupClaim "S1" "S"],
      experiments := [groupCreator "EP" "P" "P1R", groupCreator "ET" "T" "T1R"] }
  checkEq "cli groups: the trace is well-formed" (Fvtrace.Check.violations t).length 0
  let ix := Fvtrace.Index.ofKeys compare (t.subjects.map (·.id))
  let groups :=
    Fvtrace.Cli.prospectiveGroups t.subjects.toArray (ix.first? (cmp := compare)) t.claims
  let got := groups.map fun (sub, cs) => (sub.id, cs.map (·.id))
  let want := ((t.subjects.filter (·.kind == .prospective)).map fun sub =>
    (sub.id, (t.claims.filter (·.subject == sub.id)).map (·.id))).filter (!·.2.isEmpty)
  checkEq "cli groups: subject order, then trace order inside a subject" got want
  checkEq "cli groups: P before T, each claim once" got [("P", ["P1", "P2"]), ("T", ["T1", "T2"])]

/-- The count comes back into the answer, or the compiler would drop the call as unused. -/
@[noinline] private unsafe def countedImpl {α : Type} (calls : IO.Ref Nat) (other : α)
    (f : Unit → α) : α :=
  if unsafeBaseIO (calls.modifyGet fun n => (n + 1, n + 1)) == 0 then other else f ()

/-- `f ()`, each evaluation counted in `calls`. -/
@[implemented_by countedImpl] private def counted {α : Type} (_calls : IO.Ref Nat) (_other : α)
    (f : Unit → α) : α := f ()

/-- `gaps` asks for a claim's gaps + state at every fact that gates it; both read each of its needs,
so each is read once per claim (`kernel.md` P-shell). -/
def workReadTests : TestM Unit := do
  let deep := Tests.Scale.deep 20
  let t := { deep with facts := deep.facts.map fun f =>
    if f.kind == .statistical then { f with status := .assumed, route := .lean } else f }
  let A := Fvtrace.Answers.fast { trace := t, current := fun _ => true }
  let gaps ← IO.mkRef 0
  let final ← IO.mkRef 0
  let B := { A with
    gaps := fun c => counted gaps [] fun _ => A.gaps c
    final := fun c => counted final .cannot fun _ => A.final c }
  let (_, out, _) ← capture (Fvtrace.Cli.printWork B t.claims)
  checkEq "cli: 20 rows that name one claim read its gaps + its state once"
    (count out "Needed by C0, together with E.", ← gaps.get, ← final.get) (20, 1, 1)

/-- A command's help names --trace exactly when its parser takes it (resolving a project hashes
its path: native suite). serve, schema + skills aside: serve would start serving, the others work
on no project. -/
def helpTraceTests : TestM Unit :=
  IO.FS.withTempDir fun dir => do
    let words := Fvtrace.Cli.commands.map (·.name) |>.eraseDups
    let wrong ← words.filterM fun w => do
      if ["serve", "schema", "skills"].contains w then return false
      let (_, _, err) ← capture
        (Fvtrace.Cli.runIn { home := dir, cwd := dir } [w, "--trace", (dir / "none.json").toString])
      let takes := count err "unknown option --trace" == 0
      let shows := count ((Fvtrace.Cli.commandUsage w).getD "") "--trace FILE" == 1
      return takes != shows
    checkEq "cli: each command's help names --trace exactly when the command takes it" wrong []

end Tests.Cli
