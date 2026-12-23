import Lean
open Lean

/-!
`fvtrace-trust`: do fvTrace's own claims hold, and what does believing them rest on?

Usage: `lake exe fvtrace-trust [--proofs FILE | --statement CLAIM...]`.

- Claim = a `Prop`-valued definition in a module named `Fvtrace.Spec` or `Fvtrace.Spec.*`;
  proof = a theorem whose type is exactly that claim constant, declared outside the spec modules
  (so the spec text stays free of proof scripts).
- FAIL on: a claim with no proof; an escape hatch (`implemented_by`, `extern`, `unsafe`,
  `partial`, `opaque`) in a proof's closure outside Lean core; a claim whose statement never reaches
  shipped code (a non-spec `Fvtrace.*` constant), since such a claim certifies nothing about the
  binary; a project declaration, claimed or not, that rests on an axiom beyond `propext`,
  `Classical.choice`, `Quot.sound`; a theorem in a spec module; a `Fvtrace` source file that
  `import Fvtrace` does not reach (nothing would audit it).
- Lean core = modules whose `.olean` lies under the Lean sysroot, decided by file origin rather
  than module name, so a project-local module named `Lean.X` is still audited.
- Capabilities: each shipped module's OS access (programs, file reads + writes, network,
  environment, its own C functions) must match `capabilityAllowlist` exactly (no scanner reads
  Lean); a C function of Lean's runtime on neither list fails.
- `--proofs FILE` also writes the proof names, one per line, to FILE (for `leanexport` replay):
  one import of the environment serves both the audit and the replay.
-/

def standardAxioms : List Name := [``propext, ``Classical.choice, ``Quot.sound]

def modOf (env : Environment) (c : Name) : Name :=
  match env.getModuleIdxFor? c with
  | some i => env.header.moduleNames[i.toNat]!
  | none => .anonymous

def isSpecModule (m : Name) : Bool :=
  m == `Fvtrace.Spec || (`Fvtrace.Spec).isPrefixOf m

def isFvtraceModule (m : Name) : Bool :=
  (`Fvtrace).isPrefixOf m

/-- Worklist closure: `expand c` = successors of `c`, `none` = stop at `c`. -/
partial def closure (roots : Array Name) (expand : Name → Option (Array Name)) : Array Name :=
  go roots.toList {} #[]
where
  go : List Name → Std.HashSet Name → Array Name → Array Name
    | [], _, out => out
    | c :: rest, seen, out =>
      if seen.contains c then go rest seen out
      else go (((expand c).getD #[]).toList ++ rest) (seen.insert c) (out.push c)

/-- Constructor field dependencies are absent from an inductive's own type; theorem bodies
add no compiled code and their axioms are collected separately. -/
def meaningDeps (ci : ConstantInfo) : Array Name :=
  let ty := ci.type.getUsedConstants
  match ci with
  | .defnInfo d => ty ++ d.value.getUsedConstants
  | .inductInfo i => ty ++ i.ctors.toArray
  | _ => ty

/-- Lean 4.36+ implements each inductive's `T.ctorIdx` (its constructor index, defined by
`casesOn`) by the compiler's own `T.ctorIdx._impl := fun … x => getObjTagNat x`, a read of the
object's tag (`Lean.Meta.Constructions.CtorIdx`): the compiler, already in the trusted base, not a
hand-written escape. Accepted for exactly that pair, the implementation's body read. -/
def coreCtorIdxImpl (env : Environment) (c impl : Name) : Bool :=
  match c, env.find? c, env.find? impl with
  | .str t "ctorIdx", some (.defnInfo d), some (.defnInfo v) =>
    match env.find? t with
    | some (.inductInfo i) =>
      impl == .str c "_impl" && i.ctors.length > 1 && !Compiler.LCNF.isRuntimeBuiltinType t &&
        indexes t i d.value && tagRead v.value
    | _ => false
  | _, _, _ => false
where
  body : Expr → Expr
    | .lam _ _ b _ => body b
    | e => e
  /-- The logical side: `T.casesOn params motive indices x alts` on the bound value `x` itself
  (a hand-written one could case on another value), its k-th alternative (under its fields)
  literal k. -/
  indexes (t : Name) (i : InductiveVal) (e : Expr) : Bool :=
    let e := body e
    let args := e.getAppArgs
    let major := i.numParams + 1 + i.numIndices
    let n := i.ctors.length
    e.getAppFn.isConstOf (.str t "casesOn") && args.size == major + 1 + n &&
      args[major]! == .bvar 0 &&
      (List.range n).all fun k => body args[major + 1 + k]! == .lit (.natVal k)
  /-- The compiled side: the object's tag, read from the bound value itself. -/
  tagRead (e : Expr) : Bool :=
    let e := body e
    e.isAppOfArity `getObjTagNat 2 && e.appArg! == .bvar 0

/-- Every constant that the meaning of `root` rests on, walked through project code alone (Lean core
is trusted, so its constants end the walk). -/
def meaning (env : Environment) (core : Std.HashSet Name) (root : Name) : Array Name :=
  closure #[root] fun n =>
    if core.contains (modOf env n) then none else (env.find? n).map meaningDeps

def escapeHatches (env : Environment) (c : Name) (ci : ConstantInfo) : Array String := Id.run do
  let mut fs := #[]
  if let some impl := Compiler.implementedByAttr.getParam? env c then
    unless coreCtorIdxImpl env c impl do fs := fs.push "implemented_by"
  if isExtern env c then fs := fs.push "extern"
  if ci.isUnsafe then fs := fs.push "unsafe"
  if ci.isPartial then fs := fs.push "partial"
  if let .opaqueInfo _ := ci then fs := fs.push "opaque"
  return fs

structure Finding where
  claim : Name
  issue : String

def coreModules (env : Environment) : IO (Std.HashSet Name) := do
  let sys ← IO.FS.realPath ((← findSysroot) / "lib" / "lean")
  let mut core := {}
  for m in env.header.moduleNames do
    let f ← IO.FS.realPath (← findOLean m)
    if f.toString.startsWith (sys.toString ++ "/") then core := core.insert m
  return core

def audit (core : Std.HashSet Name) : CoreM (Array (Name × Array Name) × Array Finding) := do
  let env ← getEnv
  let isCore := fun c => core.contains (modOf env c)
  let mut claims : Array Name := #[]
  let mut findings := #[]
  for (n, ci) in env.constants.toList do
    unless isSpecModule (modOf env n) do continue
    -- A claim is any constant of type `Prop`: a filter on names or kinds would hide a private or
    -- `_`-named definition, a `def eq_1` or a `structure … : Prop` from the proof audit.
    -- Reducibility hints on a type alias cannot hide one either.
    let type ← (Meta.withTransparency .all (Meta.whnf ci.type)).run'
    if type == .sort .zero then claims := claims.push n
    -- Source ranges separate a written theorem from the ones Lean generates (equation lemmas).
    if ci.isTheorem && (← findDeclarationRangesCore? n).isSome then
      findings := findings.push { claim := n, issue := "a theorem in a spec module" }
  claims := claims.qsort Name.lt
  let mut proofsOf : Std.HashMap Name (Array Name) := {}
  for (n, ci) in env.constants.toList do
    if let .thmInfo t := ci then
      if let .const c [] := t.type then
        if !isSpecModule (modOf env n) then
          proofsOf := proofsOf.insert c ((proofsOf.getD c #[]).push n)
  let mut out := #[]
  for c in claims do
    let prfs := (proofsOf.getD c #[]).qsort Name.lt
    out := out.push (c, prfs)
    if prfs.isEmpty then findings := findings.push { claim := c, issue := "no proof" }
    unless (meaning env core c).any fun n =>
        isFvtraceModule (modOf env n) && !isSpecModule (modOf env n) do
      findings := findings.push { claim := c, issue := "statement reaches no shipped code" }
    for p in prfs do
      for n in meaning env core p do
        if let some ci := env.find? n then
          unless isCore n do
            for f in escapeHatches env n ci do
              findings := findings.push { claim := c, issue := s!"{p} reaches {f} {n}" }
  return (out, findings)

/-- Axioms beyond the standard three under any project declaration, claimed or not (`native_decide`
adds one per use). One walk through every body, core's included: the axiom lists that Lean records
in `.olean` files are not trusted. -/
def axiomFindings (env : Environment) (core : Std.HashSet Name) : Array Finding := Id.run do
  let deps := fun (n : Name) => (env.find? n).map fun ci =>
    let body := ((ci.value? (allowOpaque := true)).map (·.getUsedConstants)).getD #[]
    let ctors := match ci with | .inductInfo i => i.ctors.toArray | _ => #[]
    ci.type.getUsedConstants ++ body ++ ctors
  let own := (env.constants.toList.map (·.1)).toArray.filter fun n => !core.contains (modOf env n)
  let mut out := #[]
  for ax in closure own deps do
    let some (.axiomInfo _) := env.find? ax | continue
    if standardAxioms.contains ax then continue
    let users := (own.filter fun n => n != ax && ((deps n).getD #[]).contains ax).qsort Name.lt
    let named := ", ".intercalate ((users.toList.take 3).map toString)
    out := out.push { claim := ax, issue :=
      s!"an axiom beyond {standardAxioms}, used by {if users.isEmpty then "Lean core" else named}" }
  return out

/-- Source files of the library that `import Fvtrace` does not load. -/
def unimportedFindings (env : Environment) : IO (Array Finding) := do
  let mut out := #[]
  for f in ← System.FilePath.walkDir "Fvtrace" do
    unless f.extension == some "lean" do continue
    let m := (f.withExtension "").components.foldl .str .anonymous
    unless env.header.moduleNames.contains m do
      out := out.push { claim := m, issue := "import Fvtrace does not reach it" }
  return out

/-! ## Capabilities: which shipped module may touch the operating system, and how

No scanner reads Lean, so this audit holds the security-relevant OS access of the shipped code to
an exact list: a new use (a route that reads files, a command that runs a program) fails until
reviewed and listed here; a listed use no definition makes fails too. A Lean program reaches the
OS through C functions (`@[extern]`), so the audit walks each project definition through Lean's
own library down to them and reads their C names: a wrapper's Lean name (`Std.Async.TCP`,
`withFile`) moves or grows between releases. A definition answers for itself alone: the walk stops
at every other project definition (a caller of `Store.removeTree` is not charged with `write`). -/

/-- Library entries that grant one narrow capability although they reach wider ones (the local time
reads `TZ` + the system's time zone files): the walk stops there. -/
def capabilityEntries : List (Name × String) :=
  [(``Std.Time.PlainDate.now, "local time"), (``Std.Time.PlainDateTime.now, "local time")]

/-- C functions by capability; a prefix ends in `*`. -/
def capabilityPrimitives : List (String × List String) :=
  [("process", ["lean_io_process_spawn", "lean_io_process_set_current_dir", "lean_uv_chdir"]),
   ("read", ["lean_io_read_dir"]),
   ("write", ["lean_chmod", "lean_io_create_dir", "lean_io_create_tempdir",
      "lean_io_create_tempfile", "lean_io_hard_link", "lean_io_remove_dir", "lean_io_remove_file",
      "lean_io_rename", "lean_io_rename_if_new"]),
   ("environment", ["lean_io_getenv", "lean_uv_os_environ", "lean_uv_os_getenv",
      "lean_uv_os_setenv", "lean_uv_os_unsetenv"]),
   ("network", ["lean_uv_tcp_*", "lean_uv_udp_*", "lean_uv_dns_*"])]

/-- C functions that grant nothing by themselves: memory, threads, clocks, randomness, the standard
streams, a path's metadata, an open handle or child (its opening or spawn is what counts:
`handleCaps` reads the mode of `lean_io_prim_handle_mk`). -/
def inertPrimitives : List String :=
  ["lean_st_*", "lean_io_basemutex_*", "lean_io_promise_*", "lean_io_as_task", "lean_io_bind_task",
   "lean_io_map_task", "lean_io_wait", "lean_io_get_task_state", "lean_uv_timer_*",
   "lean_get_current_time", "lean_get_windows_local_timezone_id_at",
   "lean_windows_get_next_transition", "lean_io_mono_ms_now", "lean_io_get_random_bytes",
   "lean_get_stdout", "lean_get_stderr", "lean_io_metadata", "lean_io_realpath",
   "lean_io_current_dir", "lean_io_prim_handle_*", "lean_io_process_child_*"]

def names (patterns : List String) (c : String) : Bool :=
  patterns.any fun p => if p.endsWith "*" then c.startsWith (p.dropEnd 1).toString else c == p

/-- What the `IO.FS.Handle.mk` calls in `e` grant: the mode decides; a mode passed in as a value, or
the bare function, counts as both. -/
def handleCaps (e : Expr) : List String :=
  if !e.getUsedConstants.contains ``IO.FS.Handle.mk then [] else
    let opens (p : Expr → Bool) :=
      (e.find? fun x => x.isAppOfArity ``IO.FS.Handle.mk 2 && p x.appArg!).isSome
    let reads := (·.isConstOf ``IO.FS.Mode.read)
    let writes (m : Expr) := [``IO.FS.Mode.write, ``IO.FS.Mode.writeNew, ``IO.FS.Mode.readWrite,
      ``IO.FS.Mode.append].any m.isConstOf
    let unknown := !opens (fun _ => true) || opens fun m => !(reads m || writes m)
    (if unknown || opens reads then ["read"] else []) ++
      if unknown || opens writes then ["write"] else []

/-- What the compiled code of `c` calls: a `partial` definition's body sits under its
`_unsafe_rec` name, an `implemented_by` runs in place of the definition. -/
def codeDeps (env : Environment) (c : Name) : Array Name :=
  let impl := (Compiler.implementedByAttr.getParam? env c).toArray
  match env.find? c with
  | some (.defnInfo d) => impl ++ d.value.getUsedConstants
  | some (.opaqueInfo o) =>
    let body := Compiler.mkUnsafeRecName c
    impl ++ if env.contains body then #[body] else o.value.getUsedConstants
  | _ => impl

/-- What the project definition `root` reaches: capabilities, its own C function as `C <name>`, an
OS primitive on neither list as `unclassified C function <name>`. -/
def capabilitiesOf (env : Environment) (core : Std.HashSet Name) (root : Name) : Array String :=
  let own (c : Name) := !core.contains (modOf env c)
  let reached := closure #[root] fun c =>
    if isExtern env c || (own c && c != root) || (capabilityEntries.lookup c).isSome then none
    else some (codeDeps env c)
  reached.flatMap fun c =>
    if let some cap := capabilityEntries.lookup c then #[cap] else
    match env.find? c with
    | none => #[]
    | some ci =>
      if isExtern env c then
        let f := (getExternNameFor env `c c).getD "inline C"
        if own c then (if c == root then #[s!"C {f}"] else #[])
        else if !ci.type.getUsedConstants.any [``IO, ``BaseIO, ``EIO, ``ST, ``EST].contains then #[]
        else match capabilityPrimitives.find? (names ·.2 f) with
          | some (cap, _) => #[cap]
          | none => if names inertPrimitives f then #[] else #[s!"unclassified C function {f}"]
      else if own c && c != root then #[]
      else ((ci.value?.map handleCaps).getD []).toArray

/-- The capabilities of each shipped module; every other module, none. -/
def capabilityAllowlist : List (Name × List String) :=
  [(`Fvtrace.Cli, ["local time", "process", "read", "write"]),
   (`Fvtrace.Digest,
     ["read", "C fvtrace_sha256_new", "C fvtrace_sha256_update", "C fvtrace_sha256_finish"]),
   (`Fvtrace.Export, ["read", "write"]),
   (`Fvtrace.Receipt, ["local time", "read", "write"]),
   (`Fvtrace.Replace, ["write", "C fvtrace_write_like"]),
   (`Fvtrace.Replay, ["process"]),
   (`Fvtrace.Server, ["network"]),
   (`Fvtrace.Session, ["read"]),
   (`Fvtrace.Store, ["environment", "read", "write"]),
   (`Fvtrace.WriteText, ["write"])]

/-- (module, capability) ↦ the definitions that use it, over every project module that
`import Fvtrace` loads (the embedded files' modules included). -/
def capabilityUses (env : Environment) (core : Std.HashSet Name) :
    Std.HashMap (Name × String) (Array Name) := Id.run do
  let mut out := {}
  for (n, ci) in env.constants.toList do
    let m := modOf env n
    if core.contains m || ci matches .thmInfo _ then continue
    for cap in (capabilitiesOf env core n).toList.eraseDups do
      out := out.insert (m, cap) ((out.getD (m, cap) #[]).push n)
  return out

/-- A use outside the list, or a listed use no definition makes. -/
def capabilityFindings (env : Environment) (core : Std.HashSet Name) : Array Finding := Id.run do
  let uses := capabilityUses env core
  let allowed := fun (m : Name) (cap : String) =>
    ((capabilityAllowlist.lookup m).getD []).contains cap
  let mut out := #[]
  for ((m, cap), defs) in uses.toList do
    unless allowed m cap do
      let names := ", ".intercalate ((defs.qsort Name.lt).toList.map toString)
      out := out.push { claim := m, issue := s!"uses {cap} outside the capability list ({names})" }
  for (m, caps) in capabilityAllowlist do
    for cap in caps do
      unless uses.contains (m, cap) do
        out := out.push
          { claim := m, issue := s!"capability list names {cap}, which it no longer uses" }
  return out.qsort fun a b => toString a.claim ++ a.issue < toString b.claim ++ b.issue

/-- The statement fingerprint of claims (replay verifier of the self-trace, `tools/statement.sh`):
per claim a header (format, Lean version, claim), then every non-core constant its statement
reaches, sorted by name, with its type + its value when it is a definition. The same definitions
print the same bytes; a changed definition the statement reads changes them. -/
def statement (env : Environment) (core : Std.HashSet Name) (c : Name) : Except String String := do
  unless env.contains c do throw s!"no constant {c}"
  let reached := (meaning env core c).filter fun n => !core.contains (modOf env n)
  let lines := (reached.qsort Name.lt).toList.filterMap fun n =>
    (env.find? n).map fun ci =>
      let value := match ci with | .defnInfo d => s!"\n  := {d.value}" | _ => ""
      s!"{n} : {ci.type}{value}"
  return s!"fvtrace-statement 1 {Lean.versionString} {c}\n" ++ "\n".intercalate lines ++ "\n"

def main (args : List String) : IO UInt32 := do
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := `Fvtrace }] {}
  let core ← coreModules env
  let ctx : Core.Context := { fileName := "<fvtrace-trust>", fileMap := default }
  let ((claims, findings), _) ← (audit core).toIO ctx { env }
  let findings := findings ++ axiomFindings env core ++ capabilityFindings env core ++
    (← unimportedFindings env)
  match args with
  | ["--proofs", file] =>
    IO.FS.writeFile file (String.join (claims.toList.flatMap fun (_, prfs) =>
      prfs.toList.map (s!"{·}\n")))
  | "--statement" :: names@(_ :: _) =>
    for f in findings do IO.eprintln s!"FAIL {f.claim}: {f.issue}"
    for n in names do
      match statement env core n.toName with
      | .ok text => IO.print text
      | .error m => IO.eprintln s!"fvtrace-trust: {m}"; return 2
    return if findings.isEmpty then 0 else 1
  | [] => pure ()
  | _ => IO.eprintln "usage: fvtrace-trust [--proofs FILE | --statement CLAIM...]"; return 2
  for (c, prfs) in claims do
    let shown := if prfs.isEmpty then "UNPROVEN" else ", ".intercalate (prfs.toList.map toString)
    IO.println s!"claim {c}: {shown}"
  for f in findings do
    IO.eprintln s!"FAIL {f.claim}: {f.issue}"
  IO.println s!"trust: {claims.size} claims, {findings.size} findings"
  return if findings.isEmpty then 0 else 1
