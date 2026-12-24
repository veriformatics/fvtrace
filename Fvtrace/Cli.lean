import Fvtrace.Args
import Fvtrace.Assets
import Fvtrace.Check
import Fvtrace.Decode
import Fvtrace.Encode
import Fvtrace.Engine
import FvtraceSkill
import Fvtrace.Export
import Fvtrace.Evaluate
import Fvtrace.Json
import Fvtrace.Lint
import Fvtrace.Receipt
import Fvtrace.Render
import Fvtrace.Replace
import Fvtrace.Replay
import Fvtrace.Server
import Fvtrace.Session
import Fvtrace.Store
import Fvtrace.Version

namespace Fvtrace.Cli
open Fvtrace.Json

/-- One entry of the command list: the `fvtrace` word it starts with, its block in `usage`
(synopsis line, then description lines), and the shared paragraphs that apply to it. -/
structure Command where
  name : String
  block : List String
  /-- Works on a project: `--project`. -/
  project : Bool := true
  /-- Reads a trace file named by `--trace` (`init` + `path` take the project alone). -/
  trace : Bool := true
  /-- Reads `--whatif`, `--action`, `--cached` or `--json`. -/
  evaluates : Bool := false

def commands : List Command := [
  { name := "init", trace := false,
    block := ["  init",
      "      Create the trace of the project and show where it is. The new trace is",
      "      valid. It claims nothing."] },
  { name := "path", trace := false,
    block := ["  path",
      "      Print the location of the trace of the project."] },
  { name := "check",
    block := ["  check [--strict] [--json]",
      "      Check the trace, and the receipt of each verified fact against the project",
      "      folder. With --strict, a warning without a waiver, a stale receipt or the",
      "      notice of a failed replay also fails the check.",
      "      It reads the evidence files of every verified fact again."],
    evaluates := true },
  { name := "pin",
    block := ["  pin [--replay [--timeout S]]",
      "      Record the sha256 of each evidence artifact and statement in the trace.",
      "      With --replay, first run each replay command of the trace in the project",
      "      folder. Record the sha256 of its output. A replay that fails keeps the pin.",
      "      It leaves a notice on its fact until a later replay passes."] },
  { name := "verify",
    block := ["  verify [--run [--timeout S] | --log] [--json]",
      "      List the replay command of each fact. With --run, run each command in the",
      "      project folder. It passes when it exits with 0 and its output is unchanged",
      "      since pin --replay. A failed replay leaves a notice on its fact in the",
      "      trace. A passing replay removes it. When a command exits with 0 but",
      "      pin --replay did not record its output, the replay fails without a notice.",
      "      A command runs with your rights. Run only the commands of a trace that you",
      "      trust.",
      "      With --log, show every replay that ran for this project and how it ended."] },
  { name := "review",
    block := ["  review --reviewer NAME [--note TEXT]",
      "      Record that NAME reviewed the current content of the trace."] },
  { name := "claims",
    block := ["  claims [--question Q | --json]",
      "      Show what the analysis can and cannot claim, by question and verdict."],
    evaluates := true },
  { name := "gaps",
    block := ["  gaps",
      "      Show the facts whose verification makes the most claims available, and the",
      "      violated facts."],
    evaluates := true },
  { name := "experiments",
    block := ["  experiments",
      "      Show the suggested experiments, ranked by the claims that they make",
      "      available when they succeed."],
    evaluates := true },
  { name := "plan",
    block := ["  plan CLAIM",
      "      Show the cheapest coherent experiments that raise CLAIM as far as the",
      "      suggestions allow."],
    evaluates := true },
  { name := "eval",
    block := ["  eval [--details ITEM | --complete]",
      "      Print the full evaluation as JSON (fvtrace.evaluation/2). --details ITEM",
      "      prints the details of one item. For experiment:ID, it prints its",
      "      prerequisites, what its success raises and the claims it changes. For",
      "      claim:ID, it prints its sentence, the facts it needs that exclude each",
      "      other, and its full plan. For fact:ID, it prints the experiments that",
      "      raise it. --complete prints the evaluation and the details of every item."],
    evaluates := true },
  { name := "export",
    block := ["  export --html FILE | --bundle DIR",
      "      Share the claims. --html writes one page that opens in any browser, also",
      "      offline. In a browser that runs WebAssembly, it also evaluates what-ifs.",
      "      --bundle writes the trace and copies of its evidence files for another",
      "      computer with fvtrace."] },
  { name := "serve",
    block := ["  serve [--port N] [--host ADDRESS] [--token-file FILE] [--cached] [--no-browser]",
      "      Show the claims in your browser. The command opens it. The port is 8718",
      "      by default (0 = any free port). With --no-browser, or where it cannot open",
      "      a browser (an SSH session), it prints a link to open instead. With --host,",
      "      computers on your network can open the page at ADDRESS. The page is not",
      "      encrypted. Share it on a network that you trust. With --token-file, the",
      "      server takes its secret token from FILE. The token has at least 32",
      "      characters, each a letter, a digit, - or _. Use this option for a proxy",
      "      that logs users in and sends the token for them. The command then opens",
      "      no browser and prints no link."] },
  { name := "schema",
    block := ["  schema",
      "      Print the JSON Schema of the trace format."],
    project := false },
  { name := "skills",
    block := ["  skills install [--agent claude|agents | --dir DIR]",
      "      Install the fvtrace skill for coding agents. Claude Code reads it from",
      "      ~/.claude/skills. Other agents read it from ~/.agents/skills. The command",
      "      installs it to both by default."],
    project := false },
  { name := "skills",
    block := ["  skills show",
      "      Print the skill's instructions."],
    project := false }]

/-- Where a command finds its project + trace. -/
def projectText : String :=
  "fvTrace keeps one trace for each project folder in its data folder (FVTRACE_HOME,\n" ++
  "else the data folder of the platform). A command works on the project in the\n" ++
  "current folder.\n" ++
  "  --project DIR   Use the project in the folder DIR.\n"

/-- The trace override, for the commands that read a trace. -/
def traceLine : String :=
  "  --trace FILE    Read the trace in FILE (for example, a draft) instead.\n"

/-- The options the evaluating commands share. -/
def sharedText : String :=
  "claims, gaps, experiments, plan and eval accept --whatif FACT=STATUS,... to\n" ++
  "suppose statuses. They accept --action ID to apply a suggested what-if from the\n" ++
  "evaluation (such as plan:C2) on top of them. They accept --cached to reuse the\n" ++
  "digest of an evidence file that kept its size and modification time. This is\n" ++
  "faster for large files, but it misses an edit that keeps both. check, claims,\n" ++
  "gaps, experiments and plan accept --json for machine output.\n"

def exitText : String :=
  "Exit status: 0 = success, 1 = an invalid or failing trace, 2 = a usage error or a\n" ++
  "file that fvtrace cannot read or write.\n"

def usage : String :=
  "usage: fvtrace <command> [options]\n\n" ++ projectText ++ traceLine ++ "\nCommands:\n" ++
  String.join (commands.map fun c => String.join (c.block.map (· ++ "\n"))) ++ "\n" ++
  sharedText ++ "  --version   Print the fvTrace version.\n" ++
  "  --help      Print this help.\n\n" ++ exitText

/-- `fvtrace <name> --help`: the command's own block(s), each synopsis as a usage line, then the
shared paragraphs that apply to it. -/
def commandUsage (name : String) : Option String :=
  match commands.filter (·.name == name) with
  | [] => none
  | cs@(c :: _) =>
    let line := fun (l : String) =>
      if l.startsWith "      " then l else "usage: fvtrace " ++ (l.drop 2).toString
    some <| String.join (cs.map fun c => String.join (c.block.map (line · ++ "\n"))) ++
      (if c.project then "\n" ++ projectText ++ (if c.trace then traceLine else "") else "") ++
      (if c.evaluates then "\n" ++ sharedText else "") ++ "\n" ++ exitText

def say (line : String) : IO Unit := IO.println (Render.safe line)
def complain (line : String) : IO Unit := IO.eprintln (Render.safe line)

/-- Marks a usage error's message on its way to `dispatch`. -/
def usageMark : String := "fvtrace usage error: "

/-- Usage error: thrown to `dispatch`, which prints the message + a pointer to the command's help
(user ruling: the usage text would bury the message) and exits 2. -/
def usageError (message : String) : IO UInt32 := throw (IO.userError (usageMark ++ message))

/-- The line after a usage error: where the options of `cmd` are. -/
def helpPointer (cmd : String) : String :=
  if (commandUsage cmd).isSome then s!"To see the options, run fvtrace {cmd} --help."
  else "To see the commands, run fvtrace --help."

/-- Writes `t` in place; a body past the decoder's limit (D-json) is refused, the file kept as it
was, since the next read would refuse it. -/
def writeTrace (file : System.FilePath) (t : Trace) : IO Unit := do
  match Session.traceText t with
  | .ok body => Replace.replaceFile file body
  | .error m => throw (IO.userError s!"{m}; {file} stays as it was. Shorten its texts, or split \
      the analysis into two traces.")

def diagJson (code path message : String) : Value :=
  .obj [("code", .str code), ("path", .str path), ("message", .str message)]

/-- Writes `t` over the trace that `cmd` read as `read`, unless the file's content changed since
(another writer's edit, for example during the replays, wins: the file stays, rc 2). -/
def writeOver (cmd : String) (tg : Store.Target) (explicit : Bool) (read t : Trace) : IO Unit := do
  let same ← match ← Session.read tg explicit with
    | .ok (.ok now) => pure (now == read)
    | _ => pure false
  unless same do
    throw (IO.userError s!"{tg.trace} changed while fvtrace {cmd} ran; it stays as it was, so \
      run the command again")
  writeTrace tg.trace t

/-- `; last run failed on DATE: REASON`, or nothing (the `verify` listing's suffix). -/
def noticeSuffix (x? : Option ReplayFailure) : String :=
  match x? with
  | some x => s!"; last run failed on {x.date}: {x.reason}"
  | none => ""

/-- `(date, dateTHH:MM:SS)`: two digits each. -/
def stampOf (date : String) (hour minute second : Nat) : String × String :=
  let two := fun (n : Nat) => if n < 10 then s!"0{n}" else toString n
  (date, s!"{date}T{two hour}:{two minute}:{two second}")

/-- The local date + date-time of a run (`kernel.md` § Replay: notice date, log `at`). -/
def stamp : IO (String × String) := do
  let now ← Std.Time.PlainDateTime.now
  return stampOf (toString now.date) now.time.hour.val.toNat now.time.minute.val.toNat
    now.time.second.val.toNat

/-- One replay log line (`kernel.md` § Replay, Log); `trace` = the trace's real path, so a link
and its target log the same draft. -/
def logEntry (tg : Store.Target) (trace : System.FilePath) (at_ run id : String)
    (command reasons : List String) (res : Except String Replay.Run) : Value :=
  .obj ([("at", .str at_), ("run", .str run), ("trace", .str trace.toString),
    ("project", .str tg.project.toString), ("id", .str id),
    ("command", .arr (command.map .str)), ("passed", .bool reasons.isEmpty),
    ("reasons", .arr (reasons.map .str))] ++
    (match res with
     | .ok r => if r.stderrTail.isEmpty then [] else [("stderr", .str r.stderrTail)]
     | .error _ => []))

/-- Reads `h` from its place to the end: whether that end lies inside a line. A command that died
while it wrote a log entry left it there, and the next entry would join it, both unreadable. -/
def endsMidLine (h : IO.FS.Handle) : IO Bool := do
  let mut last : UInt8 := 10
  repeat
    let chunk ← h.read 1048576
    if chunk.isEmpty then break
    last := chunk[chunk.size - 1]!
  return last != 10

/-- Appends `entry` to the project's replay log, right after its run (an interrupted command
keeps the events before it); `some why` = it could not. -/
def appendLog (tg : Store.Target) (entry : Value) : IO (Option String) := do
  try
    tg.ensureEntry
    -- `Store.createNew` makes the log when nothing has its name. A link under the name is refused:
    -- the line would go into the file it names. No file is made through a link that names none.
    try discard <| Store.createNew tg.logFile
    catch e => unless e matches .alreadyExists .. do throw e
    if ← Store.isLink tg.logFile then throw (Store.linkRefusal tg.logFile)
    -- `.readWrite` reads the log, then writes at its end.
    let h ← IO.FS.Handle.mk tg.logFile .readWrite
    -- One exclusive lock over the look at the log's end + the line: commands that append at once
    -- would each mend the same cut line, and interleave lines longer than the stream's buffer.
    h.lock
    try
      let broken ← endsMidLine h
      h.putStr s!"{if broken then "\n" else ""}{entry.canonical}\n"
      h.flush
    finally
      h.unlock
    return none
  catch e => return some (toString e)

/-- `appendLog` for one run of a command, whose first failure is told once + ends its logging: the
replays still run, and the command exits 2. True once the log has failed (`failed` = before). -/
def logRun (tg : Store.Target) (failed : Bool) (entry : Value) : IO Bool := do
  if failed then return true
  let some e ← appendLog tg entry | return false
  complain s!"fvtrace: cannot write the replay log {tg.logFile}: {e}. Make its folder \
    writable, or set FVTRACE_HOME to another data folder."
  return true

/-- Flags every command that works on a trace accepts. -/
def located : List String := ["--project", "--trace"]

def parseArgs (spec : Args.Spec) (args : List String) : IO (Except UInt32 Args.Parsed) := do
  match Args.parse spec args with
  | .ok p => return .ok p
  | .error m => return .error (← usageError m)

def target (env : Store.Env) (p : Args.Parsed) : IO (Except UInt32 Store.Target) := do
  match ← Store.resolve env (p.value? "--project") (p.value? "--trace") with
  | .ok t => return .ok t
  | .error m => complain s!"fvtrace: {m}"; return .error 2

/-- Says why a trace cannot be used; returns the exit code. -/
def report : Session.Problem → IO UInt32
  | .noTrace project => do
    complain s!"fvtrace: no trace for the project {project} yet; run fvtrace init"
    return 2
  | .unreadable file reason => do
    complain s!"fvtrace: cannot read {file}: {reason}. Make it readable, or give another --trace."
    return 2
  | .undecodable file _ => do
    complain s!"fvtrace: {file} does not decode; run fvtrace check"
    return 1
  | .illFormed file _ => do
    complain s!"fvtrace: {file} is not well-formed; run fvtrace check"
    return 1
  | .badWhatif m => usageError m
  | .badAction m => usageError m
  | .badItem m => usageError m

/-- Reads the target's trace (decoded or not), reporting a missing or unreadable file. -/
def readTarget (p : Args.Parsed) (t : Store.Target) :
    IO (Except UInt32 (Except (Array Decode.Diag) Trace)) := do
  match ← Session.read t (p.value? "--trace").isSome with
  | .ok d => return .ok d
  | .error prob => return .error (← report prob)

/-- The target's decoded trace, or the exit code once the reason is reported. -/
def decodedTarget (p : Args.Parsed) (tg : Store.Target) : IO (Except UInt32 Trace) := do
  match ← readTarget p tg with
  | .ok (.ok t) => return .ok t
  | .ok (.error _) =>
    complain s!"fvtrace: {tg.trace} does not decode; run fvtrace check"; return .error 1
  | .error rc => return .error rc

def initCmd (env : Store.Env) (args : List String) : IO UInt32 := do
  let p ← match ← parseArgs { valued := ["--project"] } args with
    | .ok p => pure p
    | .error rc => return rc
  let t ← match ← target env p with
    | .ok t => pure t
    | .error rc => return rc
  if ← Store.pathPresent t.trace then
    complain s!"fvtrace: {t.trace} already exists. To start again, remove it first."
    return 2
  t.ensureEntry
  writeTrace t.trace (Store.starter t.project)
  say s!"Created the trace {t.trace}"
  say s!"for the project folder {t.project}."
  say "Describe the analysis in it (or let your coding agent draft it), then run fvtrace check."
  return 0

def pathCmd (env : Store.Env) (args : List String) : IO UInt32 := do
  let p ← match ← parseArgs { valued := ["--project"] } args with
    | .ok p => pure p
    | .error rc => return rc
  match ← target env p with
  | .ok t => say t.trace.toString; return 0
  | .error rc => return rc

def checkSpec : Args.Spec := { valued := located, switches := ["--json", "--strict"] }

def pinSpec : Args.Spec := { valued := located ++ ["--timeout"], switches := ["--replay"] }

def verifySpec : Args.Spec :=
  { valued := located ++ ["--timeout"], switches := ["--run", "--log", "--json"] }

/-- `--timeout S` (whole seconds ≥ 1), accepted beside the flag that runs commands alone. -/
def timeoutArg (p : Args.Parsed) (runs : Bool) (flag : String) : Except String (Option Nat) :=
  match p.value? "--timeout" with
  | none => .ok none
  | some v =>
    if !runs then .error s!"--timeout needs {flag}"
    else match v.toNat? with
      | some n => if n ≥ 1 then .ok (some n) else .error "--timeout is whole seconds, at least 1"
      | none => .error "--timeout is whole seconds, at least 1"

/-- Runs one replay command, saying first what runs (on stderr when stdout carries JSON; flushed, so
a reader sees it while a long command runs) + why it failed with its stderr's tail. -/
def runReplay (tg : Store.Target) (id : String) (r : Replay) (timeout : Option Nat)
    (note : String → IO Unit) (reasons : Except String Replay.Run → List String) :
    IO (Except String Replay.Run) := do
  note s!"  {id}: running {Replay.display r.command}"
  (← IO.getStdout).flush
  (← IO.getStderr).flush
  let res ← Replay.run tg.project r.command timeout
  if let .ok run := res then
    unless (reasons res).isEmpty || run.stderrTail.isEmpty do
      note s!"  {id}: its error output ends with: {run.stderrTail.trimAscii.toString}"
  return res

def reviewSpec : Args.Spec := { valued := located ++ ["--reviewer", "--note"] }

def check (env : Store.Env) (args : List String) : IO UInt32 := do
  let p ← match ← parseArgs checkSpec args with
    | .ok p => pure p
    | .error rc => return rc
  let tg ← match ← target env p with
    | .ok t => pure t
    | .error rc => return rc
  let decoded ← match ← readTarget p tg with
    | .ok d => pure d
    | .error rc => return rc
  -- One lookup record serves the checker, the lints + the receipts.
  let (errors, warnings, trace?) :
      List (String × String × String) × List Lint.Warning × Option (Trace × Lookups) :=
    match decoded with
    | .error ds => (ds.toList.map fun d => (d.code, d.path, d.message), [], none)
    | .ok t =>
      let L := Lookups.fast t
      ((Check.violationsWith L t).map fun v => (v.rule.code, v.path, v.message),
        Lint.warningsWith L t, some (t, L))
  let mut receipts : List Receipt.Binding := []
  let mut review : Option (Receipt.ReviewState × Option Review) := none
  if let some (t, L) := trace? then
    review := some (← Receipt.reviewState t, t.review)
    if errors.isEmpty then
      let cache ← Session.openCache tg
      -- Every command reads each evidence file by default: the size + mtime cache could miss an
      -- edit that keeps both. The evaluation commands + serve reuse it on --cached alone.
      receipts ← Receipt.bindings t tg.project cache true L
      Session.closeCache tg cache
  let stale := receipts.filter (!·.current)
  let notices := match trace? with | some (t, _) => t.notices | none => []
  if p.has "--json" then
    IO.print (Value.obj ([("trace", .str tg.trace.toString),
      ("project", .str tg.project.toString), ("valid", .bool errors.isEmpty),
      ("errors", .arr (errors.map fun (c, path, m) => diagJson c path m)),
      ("warnings", .arr (warnings.map Evaluate.warningJson))] ++
      (if errors.isEmpty then [("receipts", .arr (receipts.map Evaluate.bindingJson))] else []) ++
      (if notices.isEmpty then []
       else [("notices", .arr (notices.map fun (id, x) => Evaluate.noticeJson id x))]) ++
      (match review with
       | some (st, r) => [("review", .obj ([("state", .str st.name)] ++
           (match r with
            | some r => [("reviewer", .str r.reviewer), ("date", .str r.date)]
            | none => [])))]
       | none => []))).pretty
  else
    say s!"{tg.trace}: {if errors.isEmpty then "valid" else "invalid"}"
    say s!"  project: {tg.project}"
    for (code, path, message) in errors do say s!"  error {code} {path}: {message}"
    for w in warnings do
      let tail := match w.waived with | some r => s!" (waived: {r})" | none => ""
      say s!"  warning {w.rule} {w.path}: {w.message}{tail}"
    for b in receipts do
      let state := if b.current then "current" else s!"stale ({", ".intercalate b.reasons})"
      say s!"  receipt {b.id}: {state}"
    for (id, x) in notices do say s!"  replay {id}: last run failed on {x.date} ({x.reason})"
    if let some (st, r) := review then
      let by_ := match r with | some r => s!" by {r.reviewer} on {r.date}" | none => ""
      say s!"  review: {st.name}{by_}"
  let strictFail := p.has "--strict" &&
    (warnings.any (·.waived.isNone) || !stale.isEmpty || !notices.isEmpty)
  return if !errors.isEmpty || strictFail then 1 else 0

def pin (env : Store.Env) (args : List String) : IO UInt32 := do
  let p ← match ← parseArgs pinSpec args with
    | .ok p => pure p
    | .error rc => return rc
  let timeout ← match timeoutArg p (p.has "--replay") "--replay" with
    | .ok t => pure t
    | .error m => return ← usageError m
  let tg ← match ← target env p with
    | .ok t => pure t
    | .error rc => return rc
  let t ← match ← readTarget p tg with
    | .ok (.ok t) => pure t
    | .ok (.error ds) =>
      for d in ds do complain s!"  error {d.code} {d.path}: {d.message}"
      complain s!"fvtrace: {tg.trace} does not decode, so nothing was pinned; fix the errors above"
      return 1
    | .error rc => return rc
  -- Every replay runs before any receipt is hashed: a verifier may rewrite an artifact.
  let mut results : Array (Option String × Replay.NoticeChange) := #[]
  let mut failed := 0
  let mut logFailed := false
  let tracePath ← try IO.FS.realPath tg.trace catch _ => pure tg.trace
  if p.has "--replay" then
    for (id, r) in Replay.targets t do
      let res ← runReplay tg id r timeout say Replay.pinReasons
      let (date, at_) ← stamp
      let why := Replay.pinReasons res
      match res with
      | .ok { exit := some 0, digest, .. } =>
        results := results.push (some digest, Replay.pinChange date res)
        say s!"  {id}: output pinned"
      | _ =>
        results := results.push (none, Replay.pinChange date res)
        failed := failed + 1
        complain s!"  {id}: output not pinned ({", ".intercalate why}); a notice records the \
          failure until a replay passes"
      logFailed ← logRun tg logFailed (logEntry tg tracePath at_ "pin" id r.command why res)
  let cache ← Session.openCache tg
  let (pinned, problems) ←
    Receipt.pin (Replay.withResults t results) tg.project cache
  Session.closeCache tg cache
  if pinned != t then writeOver "pin" tg (p.value? "--trace").isSome t pinned
  for prob in problems do
    complain s!"  cannot pin {prob}: restore the file, or correct its path in the trace"
  let tail := (if problems.isEmpty then "" else s!", {problems.length} artifact(s) not found") ++
    (if failed == 0 then "" else s!", {failed} replay(s) failed")
  say s!"{tg.trace}: pinned against {tg.project}{tail}"
  return if logFailed then 2 else if problems.isEmpty && failed == 0 then 0 else 1

/-- `verify --log`: the project's replay log, one line per run (`kernel.md` § Replay, Log). Reads
no trace, so the history of a deleted or broken draft stays readable. -/
def showLog (tg : Store.Target) (json : Bool) : IO UInt32 := do
  let file := tg.logFile
  -- Entries name real paths (`logEntry`): the project's own trace, as one.
  let ownTrace := tg.entry / "trace.json"
  let own := (← (try IO.FS.realPath ownTrace catch _ => pure ownTrace)).toString
  -- `runs` serves --json alone; text output keeps a count.
  let mut runs : Array Value := #[]
  let mut entries := 0
  let mut bad := 0
  -- Line by line: the log only grows.
  let h? ← try pure (some (← IO.FS.Handle.mk file .read)) catch e =>
    if e matches .noFileOrDirectory .. then pure none else throw e
  repeat
    let some h := h? | break
    let raw ← h.getLine
    if raw.isEmpty then break
    match Json.parse raw.trimAsciiEnd.toString.toUTF8 with
    | .ok v@(.obj kvs) =>
      match kvs.lookup "at", kvs.lookup "run", kvs.lookup "id", kvs.lookup "passed",
        kvs.lookup "reasons", kvs.lookup "trace" with
      | some (.str at_), some (.str run), some (.str id), some (.bool passed),
        some (.arr reasons), some (.str trace) =>
        let why := reasons.filterMap fun | .str r => some r | _ => none
        if why.length != reasons.length then bad := bad + 1; continue
        entries := entries + 1
        if json then runs := runs.push v
        else
          let result := if passed then "passed" else s!"failed ({", ".intercalate why})"
          let other := if trace == own then "" else s!" in {trace}"
          say s!"{at_} {run} {id}: {result}{other}"
      | _, _, _, _, _, _ => bad := bad + 1
    | _ => bad := bad + 1
  if json then
    -- Its real path, as the entries name theirs (`/var` is a link on macOS, `RUNNER~1` a short
    -- name on Windows).
    let shown ← try IO.FS.realPath file catch _ =>
      try pure ((← IO.FS.realPath tg.entry) / "replays.log") catch _ => pure file
    IO.print (Value.obj [("schema", .str "fvtrace.replays/1"), ("log", .str shown.toString),
      ("runs", .arr runs.toList)]).pretty
  else if entries == 0 && bad == 0 then say "No replay has run for this project yet."
  if bad > 0 then
    complain s!"fvtrace: {bad} line(s) of {file} are not replay log entries; they were skipped. \
      Remove those lines to stop this message."
  return if bad == 0 then 0 else 1

def verify (env : Store.Env) (args : List String) : IO UInt32 := do
  let p ← match ← parseArgs verifySpec args with
    | .ok p => pure p
    | .error rc => return rc
  let runs := p.has "--run"
  if p.has "--log" && (runs || (p.value? "--timeout").isSome) then
    return ← usageError "--log runs nothing: it takes neither --run nor --timeout"
  let timeout ← match timeoutArg p runs "--run" with
    | .ok t => pure t
    | .error m => return ← usageError m
  let tg ← match ← target env p with
    | .ok t => pure t
    | .error rc => return rc
  let json := p.has "--json"
  if p.has "--log" then return ← showLog tg json
  let t ← match ← decodedTarget p tg with
    | .ok t => pure t
    | .error rc => return rc
  unless (Check.violations t).isEmpty do
    complain s!"fvtrace: {tg.trace} is not well-formed; run fvtrace check"
    return 1
  let note := fun (line : String) => if json then complain line else say line
  let targets := Replay.targets t
  if targets.isEmpty then note "No fact or exclusion declares a replay command."
  else if !runs then
    note s!"{targets.length} replay command(s). None runs without --run:"
    for (id, r) in targets do
      let pinned := if r.output.isSome then "output pinned" else "output not pinned yet"
      note s!"  {id}: {Replay.display r.command} ({pinned}{noticeSuffix r.failed})"
  let mut rows : Array (List (String × Value)) := #[]
  let mut results : Array (Option String × Replay.NoticeChange) := #[]
  let mut failed := 0
  let mut logFailed := false
  let tracePath ← try IO.FS.realPath tg.trace catch _ => pure tg.trace
  for (id, r) in targets do
    let mut fields := [("id", Value.str id), ("command", .arr (r.command.map .str)),
      ("pinned", .bool r.output.isSome), ("ran", .bool runs)]
    if runs then
      let res ← runReplay tg id r timeout note (Replay.reasons r.output)
      let (date, at_) ← stamp
      results := results.push (none, Replay.verifyChange date r.output res)
      let why := Replay.reasons r.output res
      if why.isEmpty then note s!"  {id}: passed"
      else
        failed := failed + 1
        note s!"  {id}: failed ({", ".intercalate why})"
      logFailed ← logRun tg logFailed (logEntry tg tracePath at_ "verify" id r.command why res)
      fields := fields ++ [("passed", .bool why.isEmpty), ("reasons", .arr (why.map .str))]
    else fields := fields ++ [("reasons", .arr [])]
    if json then rows := rows.push fields
  -- The notices are written once, after every run, and only when one changed.
  let after := Replay.withResults t results
  if after != t then writeOver "verify" tg (p.value? "--trace").isSome t after
  if runs && !targets.isEmpty then
    note s!"{targets.length - failed} of {targets.length} replay(s) passed."
  if json then
    -- One row per target, in their order; a result changes no target.
    let rowJson := fun ((fields, _, r) : List (String × Value) × String × Replay) =>
      Value.obj (fields ++ match r.failed with
        | some x => [("failed", .obj [("date", .str x.date), ("reason", .str x.reason)])]
        | none => [])
    IO.print (Value.obj [("schema", .str "fvtrace.verify/1"), ("trace", .str tg.trace.toString),
      ("project", .str tg.project.toString),
      ("replays", .arr ((rows.toList.zip (Replay.targets after)).map rowJson))]).pretty
  return if logFailed then 2 else if failed == 0 then 0 else 1

/-- `sign` = the review record's maker (a test edits the trace inside it). -/
def review (env : Store.Env) (args : List String)
    (sign : Trace → String → Option String → IO Trace := Receipt.review) : IO UInt32 := do
  let p ← match ← parseArgs reviewSpec args with
    | .ok p => pure p
    | .error rc => return rc
  let some reviewer := p.value? "--reviewer" | return ← usageError "review needs --reviewer NAME"
  unless Decode.validText reviewer && (p.value? "--note").all Decode.validText do
    return ← usageError s!"--reviewer and --note need {Decode.textRule}"
  let tg ← match ← target env p with
    | .ok t => pure t
    | .error rc => return rc
  let t ← match ← decodedTarget p tg with
    | .ok t => pure t
    | .error rc => return rc
  unless (Check.violations t).isEmpty do
    complain s!"fvtrace: {tg.trace} is not well-formed; run fvtrace check before reviewing"
    return 1
  let reviewed ← sign t reviewer (p.value? "--note")
  writeOver "review" tg (p.value? "--trace").isSome t reviewed
  say s!"{tg.trace}: reviewed by {reviewer}"
  say "The review vouches that the claims and facts match the study, that each headline says no \
    more than its exact statement, and that the universal premises hold: honest records, working \
    instruments, correct labels."
  return 0

/-! ## Evaluation commands -/

def evalSpec : Args.Spec :=
  { valued := located ++ ["--whatif", "--action"], switches := ["--json", "--cached"] }

def claimsSpec : Args.Spec :=
  { evalSpec with valued := evalSpec.valued ++ ["--question"],
                  exclusive := [("--question", "--json")] }

def planSpec : Args.Spec := { evalSpec with positional := ["CLAIM"] }

/-- `eval` also takes `--details ITEM` + `--complete`; it always emits JSON. -/
def evalOnlySpec : Args.Spec :=
  { evalSpec with valued := evalSpec.valued ++ ["--details"],
                  switches := evalSpec.switches ++ ["--complete"],
                  exclusive := [("--details", "--complete")] }

abbrev Loaded := Session.Loaded

/-- Reads, checks + binds the target's trace; prints why not and returns the exit code
otherwise. -/
def load (env : Store.Env) (p : Args.Parsed) : IO (Except UInt32 Loaded) := do
  let tg ← match ← target env p with
    | .ok t => pure t
    | .error rc => return .error rc
  let cache ← Session.openCache tg
  let r ← Session.load tg (p.value? "--trace").isSome (p.value? "--whatif") (!p.has "--cached")
    cache
  Session.closeCache tg cache
  let r := r.bind fun l => match p.value? "--action" with
    | some a => Session.expand l a
    | none => .ok l
  match r with
  | .ok l => return .ok l
  | .error prob => return .error (← report prob)

def envelopeOf (l : Loaded) : Value := Session.envelope l

/-- The envelope's members named in `keys`, in envelope order (contract CLI projections). -/
def project (env : Value) (keys : List String) : Value :=
  match env with
  | .obj kvs => .obj (kvs.filter fun (k, _) => keys.contains k)
  | v => v

def projectionKeys : List String := ["schema", "mode", "overrides", "trace"]

def withLoaded (env : Store.Env) (args : List String) (k : Args.Parsed → Loaded → IO UInt32)
    (spec : Args.Spec := evalSpec) : IO UInt32 := do
  let p ← match ← parseArgs spec args with
    | .ok p => pure p
    | .error rc => return rc
  match ← load env p with
  | .ok l => k p l
  | .error rc => return rc

def footer (l : Loaded) : IO Unit := do
  let mode := if l.scenario.overrides.isEmpty then "recorded statuses" else
    "what-if: " ++ ", ".intercalate (l.scenario.overrides.map fun (k, st) => s!"{k}={st.name}")
  let review := match l.review with
    | .reviewed => "reviewed"
    | .draft => "draft: every verdict is provisional until a reviewer signs off"
    | .stale => "the trace changed since its review: every verdict is provisional"
  say s!"({mode}; {review})"
  say s!"(project: {l.target.project})"

/-- The claims of question `q`, in trace order, through an index of the claims by question. -/
def claimsOf (ix : Index String) (claims : Array Claim) (q : String) : List Claim :=
  (ix.group (cmp := compare) q).filterMap (claims[·]?)

/-- The prospective subjects with claims among `mine`, in subject order, each with those claims in
trace order: `subjects.filter prospective` × `mine.filter (·.subject == id)`, empty groups left
out, through an index of `subjects` (ids are unique in a well-formed trace). -/
def prospectiveGroups (subjects : Array Subject) (subjectAt : String → Option Nat)
    (mine : List Claim) : List (Subject × List Claim) :=
  let pairs := mine.filterMap fun c => (subjectAt c.subject).bind fun p =>
    (subjects[p]?).bind fun sub => if sub.kind == .prospective then some (p, c) else none
  let sorted := pairs.mergeSort fun a b => a.1 ≤ b.1
  let groups := sorted.foldl (init := (#[] : Array (Nat × Array Claim))) fun acc (p, c) =>
    match acc.back? with
    | some (q, cs) => if q == p then acc.pop.push (q, cs.push c) else acc.push (p, #[c])
    | none => acc.push (p, #[c])
  groups.toList.filterMap fun (p, cs) => (subjects[p]?).map (·, cs.toList)

/-- Every sentence printed beside a verdict keeps the engine's complete label. -/
def claimLine (A : Answers) (review : Receipt.ReviewState) (c : Claim) : String :=
  let qual := A.qualifiers c review
  let tail := if qual.isEmpty then "" else s!" [{", ".intercalate qual}]"
  s!"{c.id} {(A.final c).verdict}{tail}: {A.sentence c}"

def claimsCmd (env : Store.Env) (args : List String) : IO UInt32 :=
  withLoaded env args (spec := claimsSpec) fun p l => do
    let sc := l.scenario
    if let some id := p.value? "--question" then
      unless sc.trace.questions.any (·.id == id) do return ← usageError s!"no question \"{id}\""
    if p.has "--json" then
      IO.print (project (envelopeOf l) (projectionKeys ++ ["subjects", "counts", "claims"])).pretty
      return 0
    let A := Answers.fast sc
    let qs := sc.trace.questions.filter fun q => (p.value? "--question").all (· == q.id)
    let byQuestion := Index.ofKeys compare (sc.trace.claims.map (·.question))
    let claimsArr := sc.trace.claims.toArray
    let subjects := sc.trace.subjects.toArray
    let subjectIx := Index.ofKeys compare (sc.trace.subjects.map (·.id))
    for q in qs do
      say s!"{q.id} {q.title}: {q.text}"
      let mine := claimsOf byQuestion claimsArr q.id
      let groups : List (String × List Claim) :=
        [State.can, .conditional, .«open», .cannot].map (fun st =>
          (st.verdict, mine.filter fun c =>
            !c.latent && !A.prospective c.subject && A.final c == st)) ++
        [("Overlooked directions", mine.filter fun c => c.latent && !A.prospective c.subject)] ++
        ((prospectiveGroups subjects (subjectIx.first? (cmp := compare)) mine).map fun (sub, cs) =>
          let creator := Scenario.creatorTitleWith A.lookups.subject? A.lookups.experiment? sub.id
          (s!"If {creator.getD sub.title} runs", cs))
      for (title, cs) in groups do
        unless cs.isEmpty do
          say s!"  {title}"
          for c in cs do
            say s!"    {claimLine A l.review c}"
            let list := fun (xs : List String) => ", ".intercalate xs
            let detail :=
              (if (A.blockers c).isEmpty then [] else [s!"violated: {list (A.blockers c)}"]) ++
              (if (A.incompatible c).isEmpty then []
               else [s!"needs both sides of: {list (A.incompatible c)}"]) ++
              (if (A.gaps c).isEmpty then [] else [s!"gaps: {", ".intercalate (A.gaps c)}"]) ++
              (if (A.premises c).isEmpty || A.final c == .conditional then []
               else [s!"assumes: {", ".intercalate (A.premises c)}"])
            unless detail.isEmpty do say s!"      {"; ".intercalate detail}"
    footer l
    return 0

def claimList (ids : List String) : String := if ids.isEmpty then "none" else ", ".intercalate ids

/-- `a`, `a and b`, `a, b and c`: built left to right, once (a nested append would copy the list's
tail at every item). -/
def andList (xs : List String) : String :=
  match xs.dropLast, xs.getLast? with
  | [], some a => a
  | init, some last => ", ".intercalate init ++ " and " ++ last
  | _, none => ""

/-- Each claim's gaps + final state by its id, read on its first question alone: both read every
need of the claim, and each fact that gates it asks for them (`neededBy`). -/
structure ClaimReads where
  ix : Index String
  reads : Array (Thunk (List String × State))

def ClaimReads.of (A : Answers) (claims : List Claim) : ClaimReads :=
  { ix := Index.ofKeys compare (claims.map (·.id))
    reads := (claims.map fun c => Thunk.mk fun _ => (A.gaps c, A.final c)).toArray }

def ClaimReads.read? (R : ClaimReads) (id : String) : Option (List String × State) :=
  ((R.ix.first? (cmp := compare) id).bind (R.reads[·]?)).map (·.get)

/-- A work row's claims beyond those it makes available alone, each with the facts it needs
together with this one (its gaps, minus the row's fact), a blocked one also flagged. -/
def neededBy (R : ClaimReads) (w : Scenario.Work) : List String :=
  let alone := Index.ofKeys compare w.unlocks
  (w.gates.filter fun id => (alone.first? (cmp := compare) id).isNone).filterMap fun id =>
    (R.read? id).map fun (gaps, final) =>
      let others := gaps.filter (· != w.fact)
      let together := if others.isEmpty then "" else s!", together with {andList others}"
      match final with
      | .cannot => if others.isEmpty then s!"Needed by {id}, which is not possible as worded."
        else s!"Needed by {id}{together}, but {id} is not possible as worded."
      | .conditional => s!"Needed by {id}, which holds only if it is true."
      | _ => s!"Needed by {id}{together}."

/-- The work rows: each closable fact, the claims it makes available alone + those it helps. -/
def printWork (A : Answers) (claims : List Claim) : IO Unit := do
  let work := A.work ()
  let reads := ClaimReads.of A claims
  if work.isEmpty then
    say "No fact that a claim needs can rise further: each one is violated or has the \
      strongest status that its route allows."
  else say "Facts to verify, most useful first:"
  for w in work do
    say s!"  {w.fact} {A.factText w.fact}"
    let alone := if w.unlocks.isEmpty then []
      else [s!"Makes available alone: {", ".intercalate w.unlocks}."]
    say s!"      {" ".intercalate (alone ++ neededBy reads w)}"

def gapsCmd (env : Store.Env) (args : List String) : IO UInt32 :=
  withLoaded env args fun p l => do
    let sc := l.scenario
    if p.has "--json" then
      IO.print (project (envelopeOf l) (projectionKeys ++ ["work", "blockers"])).pretty
      return 0
    let A := Answers.fast sc
    printWork A sc.trace.claims
    let blockers := A.blockerFacts ()
    unless blockers.isEmpty do
      say "Violated facts (reword the claims or collect new data):"
      for (f, cs) in blockers do
        say s!"  {f} {A.factText f}"
        say s!"      Blocks: {claimList cs}."
    footer l
    return 0

/-- One sentence for the claims whose state changes, each part like `C2 changes from Pending
verification to Conditional`, joined by `; `. -/
def movesText (ms : List Scenario.Move) : String :=
  if ms.isEmpty then "no claim changes."
  else "; ".intercalate (ms.map fun m =>
    s!"{m.claim} changes from {m.before.verdict} to {m.after.verdict}") ++ "."

def experimentsCmd (env : Store.Env) (args : List String) : IO UInt32 :=
  withLoaded env args fun p l => do
    let sc := l.scenario
    if p.has "--json" then
      IO.print (project (envelopeOf l) (projectionKeys ++ ["experiments"])).pretty
      return 0
    if sc.trace.experiments.isEmpty then say "The trace suggests no experiment."
    else say "Suggested experiments, most useful first:"
    let A := Answers.fast sc
    for e in A.experimentOrder () do
      let cl := A.closure [e.id]
      let created := if A.creates e then "; creates new data"
        else if A.prospective e.subject then "; on new data" else ""
      say s!"  {e.id} {e.title} ({e.kind.name}, {e.effort.name}{created})"
      let first := Evaluate.runsAfter A cl e
      unless first.isEmpty do say s!"      Runs after: {", ".intercalate first}."
      -- The creator of the new data that `e` prepares, with what it requires: no order to state.
      let early := Index.ofKeys compare first
      let others := cl.filter fun id => id != e.id && (early.first? (cmp := compare) id).isNone
      let also := if others.isEmpty then "" else
        s!" This also counts the success of {andList others}."
      let contingent := (A.merged cl).any fun (k, _) => A.isResult k
      let when := if contingent then "If it succeeds and the result is observed" else
        "If it succeeds"
      say s!"      {when}: {movesText (A.successMoves cl)}{also}"
      unless e.failure.isEmpty do
        say s!"      If it fails: {movesText (A.failureMoves e)}"
    footer l
    return 0

def planCmd (env : Store.Env) (args : List String) : IO UInt32 :=
  withLoaded env args (spec := planSpec) fun p l => do
    let sc := l.scenario
    let A := Answers.fast sc
    let id := p.positional[0]!
    let some c := A.lookups.claim? id | return ← usageError s!"no claim \"{id}\""
    if p.has "--json" then
      let env := Evaluate.envelopeWith sc A l.bindings l.digest l.review
      let claim := match env with
        | .obj kvs => match kvs.lookup "claims" with
          | some (.arr cs) => cs.find? fun (v : Value) => match v with
            | .obj ckv => ckv.lookup "id" == some (Value.str id)
            | _ => false
          | _ => none
        | _ => none
      IO.print (Value.obj ((match project env projectionKeys with
        | .obj kvs => kvs | _ => []) ++ [("claim", claim.getD .null),
          ("plan", Evaluate.planJson (A.plan c))])).pretty
      return 0
    say (claimLine A l.review c)
    -- Each fact's experiments + what no suggested one raises, whatever the plan's result.
    let coverage := fun (cov : Coverage) => do
      unless cov.alternatives.isEmpty do
        say "  Experiments for each fact:"
        for a in cov.alternatives do say s!"    {a.need}: {a.experiment} sets {a.status.name}"
      let (violated, rest) := cov.uncovered.partition (A.eff · == .violated)
      let (open_, settled) := rest.partition fun n => (A.lookups.fact? n).any A.closable
      -- A ruling establishes a fact only where the route tops out at `assumed`: never a fact that
      -- must be verified.
      let (ruled, verify) := open_.partition fun n => (A.lookups.fact? n).any fun f =>
        f.ceiling (A.lookups.mustVerify n) == .assumed
      unless violated.isEmpty do
        say s!"  Violated: {", ".intercalate violated} (reword the claim or collect new data)."
      for (ids, what) in [(verify, "a new experiment"), (ruled, "a new experiment or a ruling")] do
        unless ids.isEmpty do
          let they := if ids.length == 1 then "It needs" else "They need"
          say s!"  No suggested experiment raises {", ".intercalate ids}. {they} {what}."
      unless settled.isEmpty do
        say s!"  Stays as it is: {", ".intercalate settled} (no route allows a stronger status)."
    match A.plan c with
    | .planned cov exps st _ _ contingent =>
      say s!"  Plan: {", ".intercalate exps}. If the plan succeeds, the claim reads {st.verdict}."
      say "  The plan shows coverage, not scientific priority."
      if contingent then
        say "  The plan touches a result fact: it holds only if the result is observed."
      coverage cov
    | .noImprovement cov =>
      say "  No set of suggested experiments raises this claim."
      coverage cov
    | .inconsistent cov =>
      say "  The what-if conflicts on this subject, so no plan applies."
      coverage cov
    | .tooLarge cov =>
      say s!"  More than {maxRelevant} suggested experiments apply: no best plan is claimed."
      coverage cov
    footer l
    return 0

def evalCmd (env : Store.Env) (args : List String) : IO UInt32 :=
  withLoaded env args (spec := evalOnlySpec) fun p l => do
    if let some item := p.value? "--details" then
      match Session.details l item with
      | .ok v => IO.print v.pretty; return 0
      | .error prob => return ← report prob
    IO.print (if p.has "--complete" then Session.complete l else envelopeOf l).pretty
    return 0

/-! ## Agent skill -/

/-- `~/.claude/skills` (Claude Code) and `~/.agents/skills` (Codex, Gemini CLI, Copilot, Cursor). -/
def skillDirs (agent : Option String) : IO (Except String (List System.FilePath)) := do
  let some home ← Store.envVar (if System.Platform.isWindows then "USERPROFILE" else "HOME")
    | return .error "cannot find the home folder; give --dir DIR"
  let home : System.FilePath := home
  match agent with
  | none => return .ok [home / ".claude" / "skills", home / ".agents" / "skills"]
  | some "claude" => return .ok [home / ".claude" / "skills"]
  | some "agents" => return .ok [home / ".agents" / "skills"]
  | some a => return .error s!"--agent is claude or agents, got \"{a}\""

/-- The marker an installed copy carries, so a reinstall replaces it and nothing else. -/
def skillMarker : String := ".fvtrace-skill"

/-- Writes the skill into `root/fvtrace`; refuses a folder that fvtrace did not write. -/
def installSkill (root : System.FilePath) : IO (Except String System.FilePath) := do
  let dir := root / "fvtrace"
  if ← Store.pathPresent dir then
    -- A link would make the replacement delete the files it points at.
    if ← Store.isLink dir then
      return .error s!"{dir} is a link; remove it or give --dir"
    unless ← Store.pathPresent (dir / skillMarker) do
      return .error s!"{dir} exists and was not written by fvtrace; remove it or give --dir"
    Store.removeTree dir
  for (path, body) in FvtraceSkill.files do
    let dest := dir / path
    if let some parent := dest.parent then IO.FS.createDirAll parent
    writeText dest body
  writeText (dir / skillMarker) s!"fvtrace {version}\n"
  return .ok dir

def skillsSpec : Args.Spec :=
  { valued := ["--agent", "--dir"], exclusive := [("--agent", "--dir")] }

def skillsCmd (args : List String) : IO UInt32 := do
  match args with
  | "show" :: [] =>
    IO.print ((FvtraceSkill.files.lookup "SKILL.md").getD "")
    return 0
  | "install" :: rest =>
    let p ← match ← parseArgs skillsSpec rest with
      | .ok p => pure p
      | .error rc => return rc
    let roots ← match p.value? "--dir" with
      | some d => pure [Store.absolute (← IO.currentDir) d]
      | none => match ← skillDirs (p.value? "--agent") with
        | .ok ds => pure ds
        | .error m => return ← usageError m
    let mut rc : UInt32 := 0
    for root in roots do
      match ← installSkill root with
      | .ok dir => say s!"Installed the fvtrace skill in {dir}"
      | .error m => complain s!"fvtrace: {m}"; rc := 2
    if rc == 0 then say "Start a new session of your coding agent to load it."
    return rc
  | _ => usageError "skills takes install [--agent claude|agents | --dir DIR], or show"

/-! ## Sharing -/

def exportSpec : Args.Spec := { valued := located ++ ["--html", "--bundle"] }

/-- The real path `dest` would have, when its folder exists; refuses the project folder. -/
def outside (tg : Store.Target) (dest : System.FilePath) : IO (Except String System.FilePath) := do
  let some parent := dest.parent
    | return .error s!"{dest} is not inside a folder; give a path below one"
  unless ← parent.isDir do return .error s!"no folder {parent}; create it first"
  -- An existing destination resolves through its own links too (a link into the project).
  let real ← if ← Store.pathPresent dest then IO.FS.realPath dest
    else pure ((← IO.FS.realPath parent) / (dest.fileName.getD ""))
  if Store.within tg.project real then
    return .error s!"{dest} lies in the project folder; fvtrace writes nothing there"
  return .ok real

def exportCmd (env : Store.Env) (args : List String) : IO UInt32 := do
  let p ← match ← parseArgs exportSpec args with
    | .ok p => pure p
    | .error rc => return rc
  let (dest, html) ← match p.value? "--html", p.value? "--bundle" with
    | some f, none => pure (f, true)
    | none, some d => pure (d, false)
    | _, _ => return ← usageError "export needs either --html FILE or --bundle DIR"
  let tg ← match ← target env p with
    | .ok t => pure t
    | .error rc => return rc
  let real ← match ← outside tg (Store.absolute env.cwd dest) with
    | .ok r => pure r
    | .error m => complain s!"fvtrace: {m}"; return 2
  let cache ← Session.openCache tg
  let r ← Session.load tg (p.value? "--trace").isSome none true cache
  Session.closeCache tg cache
  let l ← match r with
    | .ok l => pure l
    | .error prob => return ← report prob
  if html then
    Replace.replaceFile real (← Export.page l)
    say s!"Wrote {real}: the claims of {tg.project}. Its what-ifs run in the browser."
    return 0
  if ← Store.pathPresent real then
    unless (← real.readDir).isEmpty do
      complain s!"fvtrace: {real} is not empty; give a new or empty folder"
      return 2
  let problems ← Export.writeBundle l.scenario.trace tg.project real
  for prob in problems do
    complain s!"  cannot copy {prob}: restore the file, or correct its path in the trace"
  let tail := if problems.isEmpty then "" else s!", {problems.length} artifact(s) not found"
  say s!"Wrote the bundle {real}{tail}."
  return if problems.isEmpty then 0 else 1

/-! ## The GUI server -/

def serveSpec : Args.Spec :=
  { valued := located ++ ["--port", "--host", "--token-file"],
    switches := ["--cached", "--no-browser"] }

/-- 8718 = U+220E ∎, the end of a proof (an easter egg: the help leaves it unsaid). -/
def defaultPort : UInt16 := 8718

/-- An IPv6 address as a browser writes it in a URL + its `Host` header (WHATWG URL Standard, IPv6
serializer): lowercase hex, the first longest run of two or more zero pieces as `::`, no dotted
IPv4 part. The server answers the `Host` it is given, so another spelling would refuse the page. -/
def urlHost (a : Std.Net.IPv6Addr) : String :=
  let pieces := a.segments.toList.map (·.toNat)
  let runs := (List.range 8).map fun i => (pieces.drop i).takeWhile (· == 0) |>.length
  let longest := runs.foldl max 0
  let hex := fun (ps : List Nat) =>
    ":".intercalate (ps.map fun p => String.ofList (Nat.toDigits 16 p))
  if longest < 2 then s!"[{hex pieces}]" else
    let start := runs.idxOf longest
    s!"[{hex (pieces.take start)}::{hex (pieces.drop (start + longest))}]"

/-- The bind address + its name in a URL: loopback, or the one `--host` names (an address others use
to reach this computer; a wildcard address has no single name to allow as `Host`). -/
def bindAddress (host : Option String) (port : UInt16) :
    Except String (Std.Net.SocketAddress × String) :=
  match host with
  | none => .ok (.v4 { addr := Std.Net.IPv4Addr.ofParts 127 0 0 1, port }, "127.0.0.1")
  | some h =>
    match Std.Net.IPv4Addr.ofString h, Std.Net.IPv6Addr.ofString h with
    | some a, _ =>
      if a == Std.Net.IPv4Addr.ofParts 0 0 0 0 then .error wildcard
      else .ok (.v4 { addr := a, port }, toString a)
    | none, some a =>
      if a == Std.Net.IPv6Addr.ofParts 0 0 0 0 0 0 0 0 then .error wildcard
      else .ok (.v6 { addr := a, port }, urlHost a)
    | none, none => .error s!"--host needs an IP address, got \"{h}\""
where
  wildcard := "--host needs the address that others use to reach this computer, \
    not a wildcard address"

/-- The token in a `--token-file`: its text without surrounding white space, at least 32 letters,
digits, `-` or `_` (hex and base64url fit; a proxy sends it in a header, so no space or control
character). -/
def tokenOf (text : String) : Option String :=
  let t := text.trimAscii.toString
  if t.length ≥ 32 && t.all (fun c => c.isAlphanum || c == '-' || c == '_') then some t else none

/-- The `Host` values that name `name` on `port`. A URL drops `http`'s default port (WHATWG URL
Standard), so on port 80 a browser sends the name alone. -/
def hostsOf (port : UInt16) (name : String) : List String :=
  s!"{name}:{port}" :: if port == 80 then [name] else []

/-- `Host` names a loopback server answers: the browser's `fvtrace.localhost`, plus `localhost` and
both addresses for a link typed by hand. -/
def loopbackHosts (port : UInt16) : List String :=
  ["fvtrace.localhost", "localhost", "127.0.0.1", "[::1]"].flatMap (hostsOf port)

/-- What a server bound to `port` answers to + its page's address: under `--host`, the name
`bindAddress` gave alone; else the loopback names. -/
def served (shared : Option String) (port : UInt16) : List String × String :=
  match shared with
  | some name => (hostsOf port name, s!"http://{name}:{port}/")
  | none => (loopbackHosts port, s!"http://fvtrace.localhost:{port}/")

/-- What a failed bind's message suggests. -/
def portHint : String := "Give another --port (0 = any)."

/-- Under `--host`, Lean's libuv mapping makes an address that no interface holds (EADDRNOTAVAIL)
or a family this computer lacks (EAFNOSUPPORT) an `unsupportedOperation`: every port fails alike
(e.g. a service started at boot before its network). -/
def bindHint (host : Bool) : IO.Error → String
  | .unsupportedOperation .. =>
    if host then "No network interface on this computer has that address now. Give another \
      address with --host, or start fvtrace again when the address exists." else portHint
  | _ => portHint

/-- Serves on `127.0.0.1:port` and `[::1]:port`: `localhost` names reach either address (Chromium
tries `::1` first), so a program holding the other one would own the page's origin. `[::1]` busy:
refused on a fixed port, another free port under `port = 0`; no IPv6: IPv4 alone. `start` binds one
address → the bound port + the action that stops that listener (a test stands in for the OS, which
cannot be made to pick a port another program holds on `[::1]`). -/
def serveLoopback (port : UInt16) (start : Std.Net.SocketAddress → IO (UInt16 × IO Unit)) :
    IO (Except String UInt16) := do
  for _ in [0:5] do
    let (bound, stopV4) ← start (.v4 { addr := .ofParts 127 0 0 1, port })
    try
      let _ ← start (.v6 { addr := .ofParts 0 0 0 0 0 0 0 1, port := bound })
      return .ok bound
    catch e =>
      match e with
      | .unsupportedOperation .. => return .ok bound
      | .resourceBusy .. =>
        stopV4
        if port != 0 then return .error s!"another program serves [::1]:{bound}"
      | e => stopV4; throw e
  return .error "no port is free on both loopback addresses"

/-- A path from a Windows drive's root (`C:\…`), read alike on every platform (a test asks on
Linux, where `FilePath.isAbsolute` knows no drive). -/
def fromDriveRoot (p : String) : Bool :=
  match p.toList with
  | drive :: ':' :: sep :: _ => drive.isAlpha && (sep == '\\' || sep == '/')
  | _ => false

/-- The program that opens a file in this computer's browser, or `none` where that browser would
be the wrong one or none exists: an SSH session (the user's browser is on the other computer),
WSL (its browser cannot read this file system's paths), Linux or BSD without a display. Windows
looks for a bare program name in the current folder before its system folders (`CreateProcess`),
so a file named `explorer.exe` in a project or an unpacked bundle would run in its place: there
the opener is the path under `SystemRoot`, and none without that folder. `open` + `xdg-open`
stay names: they are looked up in `PATH` alone, which is the user's own. -/
def browserOpener (getEnv : String → Option String) (windows macos : Bool) : Option String :=
  let set := fun (n : String) => (getEnv n).any (!·.isEmpty)
  if set "SSH_CONNECTION" || set "SSH_TTY" then none
  else if windows then ((getEnv "SystemRoot").filter fromDriveRoot).map (· ++ "\\explorer.exe")
  else if macos then some "open"
  else if set "WSL_DISTRO_NAME" || !(set "DISPLAY" || set "WAYLAND_DISPLAY") then none
  else some "xdg-open"

/-- A page that sends the browser on to `link`: the opener gets this file's path, never the link,
since a command line shows in every user's process list. -/
def redirectPage (link : String) : String :=
  "<!doctype html>\n<html lang=\"en\">\n<head>\n<meta charset=\"utf-8\" />\n" ++
  s!"<meta http-equiv=\"refresh\" content=\"0;url={link}\" />\n<title>fvTrace</title>\n" ++
  s!"</head>\n<body>\n<p><a href=\"{link}\">Open fvTrace</a></p>\n</body>\n</html>\n"

/-- A name that `serve` gives its redirect pages: `open-<port>.html`. -/
def ownPage (name : String) : Bool :=
  let cs := name.toList
  name.startsWith "open-" && name.endsWith ".html" && cs.length > 10 &&
    ((cs.drop 5).take (cs.length - 10)).all Char.isDigit

/-- Opens `link` through a redirect page in the data folder's `serve` folder (mode 0700, set on
every run before the write; earlier runs' pages, each with a dead token, are removed by their own
name, any other file stays); `true` = the opener started and did not fail within 3 s (it may keep
running as the browser itself; `explorer.exe` reports 1 even when it opened the page). A `serve`
that is a link is refused (`false`: the link is printed instead): the page, the run's token
inside, + the removals would land in the folder that it names. -/
def openBrowser (env : Store.Env) (opener : String) (port : UInt16) (link : String) :
    IO Bool := do
  try
    Store.ensureHome env.home env.own
    let dir := env.home / "serve"
    Store.ownFolder dir
    IO.setAccessRights dir Store.ownerOnly
    for old in ← dir.readDir do
      if ownPage old.fileName then try IO.FS.removeFile old.path catch _ => pure ()
    let page := dir / s!"open-{port}.html"
    Replace.replaceOwn page (redirectPage link)
    let child ← IO.Process.spawn
      { cmd := opener, args := #[page.toString], stdin := .null, stdout := .null, stderr := .null }
    for _ in [0:30] do
      match ← child.tryWait with
      | some code => return code == 0 || System.Platform.isWindows
      | none => IO.sleep 100
    return true
  catch _ => return false

/-- A run's token (server.md GUI token): 16 random bytes as lowercase hex. -/
def newToken : IO String := return Digest.hex (← IO.getRandomBytes 16)

def serveCmd (env : Store.Env) (args : List String) : IO UInt32 := do
  let p ← match ← parseArgs serveSpec args with
    | .ok p => pure p
    | .error rc => return rc
  let port ← match p.value? "--port" with
    | none => pure defaultPort
    | some v => match v.toNat? with
      | some n => if n < 65536 then pure n.toUInt16 else return ← usageError "--port is 0 to 65535"
      | none => return ← usageError "--port is 0 to 65535"
  let host := p.value? "--host"
  let (addr, name) ← match bindAddress host port with
    | .ok a => pure a
    | .error m => return ← usageError m
  let tg ← match ← target env p with
    | .ok t => pure t
    | .error rc => return rc
  let tokenFile := p.value? "--token-file"
  let token ← match tokenFile with
    | none => newToken
    | some f =>
      match tokenOf <$> (← (IO.FS.readFile f).toBaseIO) with
      | .error e =>
        complain s!"fvtrace: cannot read the token file {f}: {(toString e).replace "\n" " "}"
        return 2
      | .ok (some t) => pure t
      | .ok none =>
        complain s!"fvtrace: the token file {f} must hold one token of at least 32 letters, \
          digits, - or _ (for example, the output of: openssl rand -hex 32)"
        return 2
  let cache ← Session.openCache tg
  let kept ← Std.Mutex.new ({} : Server.Kept)
  let cfg ← IO.mkRef ({ target := tg, explicit := (p.value? "--trace").isSome, token, hosts := [],
                        cached := p.has "--cached", shared := host.isSome || tokenFile.isSome } :
                        Server.Config)
  let started ← try
      if host.isSome then pure (.ok (← Server.start cfg addr cache kept).2)
      else (·.mapError (·, portHint)) <$> serveLoopback port fun a => do
        let (server, bound) ← Server.start cfg a cache kept
        return (bound, Server.stop server)
    catch e => pure (.error (toString e, bindHint host.isSome e))
  let bound ← match started with
    | .ok b => pure b
    | .error (why, hint) =>
      complain s!"fvtrace: cannot serve on {name}:{port}: {why}. {hint}"
      return 2
  let (hosts, site) := served (host.map fun _ => name) bound
  cfg.modify ({ · with hosts })
  -- The recorded view, evaluated at launch (kernel.md P-cache): the page's first request finds it
  -- kept, or waits for it on the same lock.
  let launched ← cfg.get
  discard <| IO.asTask (Server.answer launched cache kept none "{\"whatif\":\"\"}")
  -- The token rides after `#`: a browser sends that part to no server, log or Referer.
  let link := s!"{site}#token={token}"
  say s!"Serving the project {tg.project}"
  let vars ← ["SSH_CONNECTION", "SSH_TTY", "WSL_DISTRO_NAME", "DISPLAY", "WAYLAND_DISPLAY",
    "SystemRoot"].mapM fun n => do return (n, ← Store.envVar n)
  let opener := if p.has "--no-browser" || host.isSome || tokenFile.isSome then none
    else browserOpener (fun n => (vars.lookup n).join) System.Platform.isWindows
      System.Platform.isOSX
  let opened ← match opener with
    | some o => openBrowser env o bound link
    | none => pure false
  if opened then
    say s!"Opened the claims in your browser: {site}"
    -- An opener's success does not prove the page loaded (a Snap browser cannot read hidden
    -- folders; macOS may hand HTML files to another app).
    say s!"If the page did not open, use this link: {link}"
  else match tokenFile with
    -- A token the user made stays out of the output: a service's output lands in logs.
    | some f => say s!"Serving {site} with the token in {f}."
    | none => say s!"Open {link}"
  if host.isSome then
    if tokenFile.isSome then
      say "Anyone on your network who has the token can see the trace (the page is not encrypted)."
    else
      say "Anyone on your network who has this link can see the trace (the link is not encrypted)."
  say "Stop with Ctrl+C."
  (← IO.getStdout).flush
  repeat IO.sleep 3600000
  return 0

/-- The command `args` name; a usage error throws (`usageError`). -/
def command (env : Store.Env) (args : List String) : IO UInt32 := do
  match args with
  | ["--version"] => IO.println s!"fvtrace {version}"; pure 0
  | ["--help"] | ["-h"] => IO.print usage; pure 0
  | "schema" :: rest =>
    match rest with
    | [] => IO.print Assets.traceSchema; pure 0
    | arg :: _ => usageError s!"schema takes no arguments; unexpected argument \"{arg}\""
  | "init" :: rest => initCmd env rest
  | "path" :: rest => pathCmd env rest
  | "check" :: rest => check env rest
  | "pin" :: rest => pin env rest
  | "verify" :: rest => verify env rest
  | "review" :: rest => review env rest
  | "claims" :: rest => claimsCmd env rest
  | "gaps" :: rest => gapsCmd env rest
  | "experiments" :: rest => experimentsCmd env rest
  | "plan" :: rest => planCmd env rest
  | "eval" :: rest => evalCmd env rest
  | "serve" :: rest => serveCmd env rest
  | "export" :: rest => exportCmd env rest
  | "skills" :: rest => skillsCmd rest
  | [] => IO.eprint usage; pure 2
  | cmd :: _ => usageError s!"unknown command '{cmd}'"

/-- `fvtrace <command> … --help` (or `-h`): that command's usage, when it names one. -/
def helpOf : List String → Option String
  | cmd :: rest => if rest.any (fun a => a == "--help" || a == "-h") then commandUsage cmd else none
  | [] => none

/-- Exit codes: 0 = success, 1 = an invalid or failing trace, 2 = usage or I/O error. -/
def dispatch (env : Store.Env) (args : List String) : IO UInt32 := do
  if let some text := helpOf args then
    IO.print text
    return 0
  try command env args
  catch e =>
    let msg := toString e
    unless msg.startsWith usageMark do throw e
    complain s!"fvtrace: {(msg.drop usageMark.length).toString}"
    complain (helpPointer (args.headD ""))
    return 2

/-- An unanticipated I/O failure, including environment detection, uses the CLI's exit-2
boundary. So does output that no file or pipe took: what still sits in the buffer leaves here, since
its loss at the process's end would go unseen. -/
def withIOErrors (action : IO UInt32) : IO UInt32 := do
  try
    let rc ← action
    (← IO.getStdout).flush
    return rc
  catch e =>
    complain s!"fvtrace: {(toString e).replace "\n" " "}"
    return 2

/-- A command in `env`, with I/O failures reported as exit 2. -/
def runIn (env : Store.Env) (args : List String) : IO UInt32 :=
  withIOErrors (dispatch env args)

/-- The process entry: reads the data folder + current folder once. -/
def run (args : List String) : IO UInt32 := withIOErrors do
  match ← Store.Env.detect with
  | .ok env => dispatch env args
  | .error m =>
    match args with
    | ["--version"] | ["--help"] | ["-h"] | ["schema"] | [] =>
      dispatch { home := ".", cwd := "." } args
    | _ =>
      if (helpOf args).isSome then dispatch { home := ".", cwd := "." } args
      else complain s!"fvtrace: {m}"; pure 2

end Fvtrace.Cli
