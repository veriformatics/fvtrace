import Lean

/-!
Where `tools/mutate.mjs` may change one Lean file, read from Lean's own syntax tree: a site is an
operator, literal or name as the compiler reads it, inside a string's `{…}` too, never in the text
of a string, a comment, an attribute or `set_option`. Prints one line per site: byte offset, byte
length, line, source text, replacement, divided by tabs.
Usage: `lake env lean --run tools/mutation-sites.lean FILE` (the file's imports must be built; a
file that uses syntax of its own is refused, since nothing here elaborates it).
-/

open Lean Parser

/-- The default operators: a syntax node's kind → its own symbol's replacement. -/
def operators : List (Name × String) := [
  (`«term_==_», "!="), (`«term_!=_», "=="),
  (`«term_<_», "<="), (`«term_<=_», "<"), (`«term_≤_», "<"),
  (`«term_>_», ">="), (`«term_>=_», ">"), (`«term_≥_», ">"),
  (`«term_&&_», "||"), (`«term_||_», "&&"),
  (`«term_+_», "-"), (`«term_-_», "+"),
  (`term!_, "")]

/-- An integer literal plus one, in hexadecimal where the source is. -/
def next (raw : String) (n : Nat) : String :=
  if raw.startsWith "0x" || raw.startsWith "0X" then
    "0x" ++ (String.ofList (Nat.toDigits 16 (n + 1))).toUpper
  else toString (n + 1)

partial def sites (stx : Syntax) (found : Array (Syntax × String)) : Array (Syntax × String) :=
  match stx with
  | .node _ kind args =>
    if kind == ``Term.attributes || kind == ``Command.set_option || kind == ``Term.set_option
        || kind == ``Tactic.set_option then found
    else
      let found := match operators.lookup kind, args.find? (·.isAtom) with
        | some to, some symbol => found.push (symbol, to)
        | _, _ => found
      let found := match stx.isNatLit?, args[0]? with
        | some n, some literal => found.push (literal, next literal.getAtomVal n)
        | _, _ => found
      args.foldl (fun found arg => sites arg found) found
  | .ident _ _ name _ =>
    if name == `true || name == `Bool.true then found.push (stx, "false")
    else if name == `false || name == `Bool.false then found.push (stx, "true")
    else found
  | _ => found

partial def commands (ctx : InputContext) (pmctx : ParserModuleContext) (state : ModuleParserState)
    (log : MessageLog) (found : Array (Syntax × String)) :
    MessageLog × Array (Syntax × String) :=
  let (command, state, log) := parseCommand ctx pmctx state log
  if isTerminalCommand command then (log, found)
  else commands ctx pmctx state log (sites command found)

unsafe def main : List String → IO UInt32
  | [path] => do
    enableInitializersExecution
    let text ← IO.FS.readFile path
    let ctx := mkInputContext text path
    let (header, state, log) ← parseHeader ctx
    let (env, log) ← Elab.processHeader header {} log ctx
    let (log, found) := commands ctx { env, options := {} } state log #[]
    if log.hasErrors then
      for m in log.toList do IO.eprint (← m.toString)
      return 1
    let found := found.filterMap fun (stx, to) => do
      let range ← stx.getRange?
      some (range, to)
    for (range, to) in found.qsort (·.1.start < ·.1.start) do
      let line := (ctx.fileMap.toPosition range.start).line
      IO.println s!"{range.start.byteIdx}\t{range.stop.byteIdx - range.start.byteIdx}\t{line}\t{
        range.start.extract text range.stop}\t{to}"
    return 0
  | _ => do
    IO.eprintln "usage: lake env lean --run tools/mutation-sites.lean FILE"
    return 2
