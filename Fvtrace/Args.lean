/-!
# Command-line options

`fvtrace <command> [positional…] [--flag [value]]…`. Each command declares its flags; an unknown
flag, a missing value, a missing or extra argument or two flags that exclude each other = a usage
error (exit 2), refused before the command reads anything.
-/

namespace Fvtrace.Args

structure Spec where
  /-- Flags taking a value (`--project DIR`). -/
  valued : List String := []
  /-- Flags without a value (`--json`). -/
  switches : List String := []
  /-- What each positional argument is (`CLAIM`), in order; all are required. -/
  positional : List String := []
  /-- Pairs of flags of which a command takes one. -/
  exclusive : List (String × String) := []

structure Parsed where
  positional : List String := []
  values : List (String × String) := []
  switches : List String := []

def Parsed.value? (p : Parsed) (flag : String) : Option String := p.values.lookup flag
def Parsed.has (p : Parsed) (flag : String) : Bool := p.switches.contains flag

def parse (spec : Spec) (args : List String) : Except String Parsed :=
  go args {}
where
  go : List String → Parsed → Except String Parsed
    | [], p =>
      let given := fun f => p.has f || (p.value? f).isSome
      let positional := p.positional.reverse
      if let missing :: _ := spec.positional.drop positional.length then
        .error s!"{missing} is missing"
      else if let extra :: _ := positional.drop spec.positional.length then
        .error s!"unexpected argument \"{extra}\""
      else if let some (a, b) := spec.exclusive.find? fun (a, b) => given a && given b then
        .error s!"give {a} or {b}, not both"
      else .ok { p with positional }
    | a :: rest, p =>
      if a.startsWith "--" then
        if spec.switches.contains a then
          if p.switches.contains a then .error s!"{a} given twice"
          else go rest { p with switches := a :: p.switches }
        else if spec.valued.contains a then
          match rest with
          | v :: rest' =>
            -- An option of the command here = the value left out.
            if (spec.valued ++ spec.switches).contains v then .error s!"{a} needs a value"
            else if p.values.any (·.1 == a) then .error s!"{a} given twice"
            else go rest' { p with values := (a, v) :: p.values }
          | [] => .error s!"{a} needs a value"
        else .error s!"unknown option {a}"
      else go rest { p with positional := a :: p.positional }

end Fvtrace.Args
