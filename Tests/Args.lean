import Fvtrace.Args
import Tests.Harness

namespace Tests.Args
open Tests Fvtrace

def spec : Args.Spec :=
  { valued := ["--project", "--trace"], switches := ["--json"], positional := ["FROM", "TO"],
    exclusive := [("--trace", "--json")] }

def parsed (args : List String) : Option (List String × List (String × String) × List String) :=
  (Args.parse spec args).toOption.map fun p => (p.positional, p.values, p.switches)

def failure (args : List String) : Option String :=
  match Args.parse spec args with
  | .ok _ => none
  | .error m => some m

def tests : TestM Unit := do
  checkEq "args: positional, value + switch" (parsed ["a", "--project", "p", "b", "--json"])
    (some (["a", "b"], [("--project", "p")], ["--json"]))
  checkEq "args: order of positionals kept" (parsed ["a", "--json", "b"])
    (some (["a", "b"], [], ["--json"]))
  checkEq "args: unknown option" (failure ["t.json", "--nope"]) (some "unknown option --nope")
  checkEq "args: missing value" (failure ["t.json", "--project"]) (some "--project needs a value")
  checkEq "args: an option of the command in place of a value = the value left out"
    (failure ["--project", "--json"], failure ["--project", "--trace", "t"])
    (some "--project needs a value", some "--project needs a value")
  checkEq "args: another text that starts with -- is a value"
    (parsed ["a", "b", "--project", "--draft"]) (some (["a", "b"], [("--project", "--draft")], []))
  checkEq "args: two flags that exclude each other"
    (failure ["a", "b", "--json", "--trace", "t"]) (some "give --trace or --json, not both")
  checkEq "args: repeated value" (failure ["t", "--project", "a", "--project", "b"])
    (some "--project given twice")
  checkEq "args: repeated switch" (failure ["t", "--json", "--json"]) (some "--json given twice")
  checkEq "args: a missing positional is named" (failure [], failure ["a"])
    (some "FROM is missing", some "TO is missing")
  checkEq "args: an extra positional is named" (failure ["a", "b", "c", "d"])
    (some "unexpected argument \"c\"")
  checkEq "args: a command declaring no positionals takes none"
    ((Args.parse {} []).toOption.isSome, (Args.parse {} ["x"]).toOption.isSome) (true, false)
  check "args: lookups" ((Args.parse spec ["t", "u", "--project", "p"]).toOption.all fun p =>
    p.value? "--project" == some "p" && p.value? "--other" == none && !p.has "--json")

end Tests.Args
