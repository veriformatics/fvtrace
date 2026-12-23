import Fvtrace
import Tests.Gen
import Tests.Harness
import Tests.Snapshot

/-! Reference paths (`kernel.md` V-action, V-details, V-request, V-complete): every expansion = the
complete what-if v1 listed, every item's lists = the ones v1's envelope carried. -/

namespace Tests.Details
open Tests Fvtrace Fvtrace.Json

/-- An answer as (value, refusal), comparable. -/
def outcome {α : Type} (r : Except String α) : Option α × String :=
  match r with
  | .ok a => (some a, "")
  | .error m => (none, m)

def detailsOf (sc : Scenario) (item : String) : Except String Value :=
  Evaluate.detailsWith sc (Answers.fast sc) "digest" .draft item

/-- The oracles on one scenario: each item's lists = the reference answers' (the `Scenario`
functions v1's envelope read), each expansion = v1's complete what-if. -/
def oracles (name : String) (sc : Scenario) : TestM Unit := do
  let t := sc.trace
  let A := Answers.fast sc
  let R := Answers.reference sc
  for (id, _, _, o) in Evaluate.actions sc do
    checkEq s!"details ({name}): {id} expands to v1's complete what-if, normalized"
      (Evaluate.expandWith t A id).toOption (some (Overrides.normalize o))
  for e in t.experiments do
    let got := match detailsOf sc s!"experiment:{e.id}" with
      | .ok d => ["closure", "runsAfter", "raises", "wins", "losses"].filterMap fun k =>
          (field d k).map (k, ·)
      | .error _ => []
    let cl := R.closure [e.id]
    checkEq s!"details ({name}): experiment:{e.id} = v1's lists" got
      (Evaluate.experimentLists R e cl (R.raised cl))
  for c in t.claims do
    let got := match detailsOf sc s!"claim:{c.id}" with
      | .ok d => (field d "plan", field d "sentence", field d "incompatible")
      | .error _ => (none, none, none)
    let want := (some (Evaluate.planJson (R.plan c)), some (Value.str (R.sentence c)),
      some (Evaluate.strs (R.incompatible c)))
    checkEq s!"details ({name}): claim:{c.id} = v1's plan, sentence + incompatible" got want
  for f in t.facts do
    checkEq s!"details ({name}): fact:{f.id} raisedBy = v1's derived list"
      ((detailsOf sc s!"fact:{f.id}").toOption.bind (field · "raisedBy"))
      (some (Evaluate.strs (((R.experimentOrder ()).filter fun e =>
        (R.raised (R.closure [e.id])).any (·.1 == f.id)).map (·.id))))
  -- The batch document: the envelope + every item's lists, one header.
  let all := Evaluate.completeWith sc A [] "digest" .draft
  checkEq s!"details ({name}): complete carries the envelope" (field all "envelope")
    (some (Evaluate.envelope sc [] "digest" .draft))
  let ids := (R.experimentOrder ()).map (s!"experiment:{·.id}") ++
    t.claims.map (s!"claim:{·.id}") ++ t.facts.map (s!"fact:{·.id}")
  -- An item = its details without the header that every details answer repeats.
  let header := ["schema", "mode", "overrides", "trace"]
  let want := ids.map fun id => (detailsOf sc id).toOption.map fun d =>
    Value.obj ((fields d).filter fun (k, _) => !header.contains k)
  let got := match field all "items" with | some (.arr xs) => xs.map some | _ => []
  let wrong := (ids.zip (got.zip want)).filter fun (_, g, w) => g != w
  check s!"details ({name}): complete = each ranked experiment, claim + fact with its details"
    (got.length == ids.length && wrong.isEmpty && want.all (·.isSome))
    s!"{got.length} of {ids.length} items, wrong: {repr ((wrong.take 5).map (·.1))}"

/-- What must run before each experiment (`kernel.md` § Experiments), from its own definition: each
`requires` edge + the creator of a prospective subject before every experiment on it, except those
the creator requires; followed to a fixed point. -/
def orderOracle (es : List Experiment) (creator : Option String) (e : Experiment) : List String :=
  let grow := fun (before : String → List String) =>
    (List.range es.length).foldl (fun got _ => (got ++ got.flatMap before).eraseDups)
  let requires := fun (id : String) => (es.filter (·.id == id)).flatMap (·.requires)
  let before := fun (id : String) => requires id ++ creator.toList.filter fun c =>
    c != id && !(grow requires (requires c)).contains id
  (es.map (·.id)).filter (grow before (before e.id)).contains

/-- V-details `runsAfter` over random prerequisites, with + without a creator among them. -/
def orderProperty (fixture : Trace) : TestM Unit := do
  let seed : UInt64 := 0x4F52444552
  let graph : Gen Trace := do
    let n := 1 + (← draw 6)
    let mut es : List Experiment := []
    for i in [:n] do
      let earlier ← (List.range i).filterM fun _ => return (← draw 3) == 0
      es := es ++ [{ fixture.experiments.head! with
        id := s!"E{i}", subject := "N", success := [("M1", .checked)], failure := [],
        requires := earlier.map (s!"E{·}") }]
    let creator ← pick (none :: (List.range n).map fun i => some s!"E{i}")
    return { fixture with
      experiments := es, subjects := fixture.subjects.map fun s =>
        if s.id == "N" then { s with createdBy := creator } else s }
  let mut wrong : List String := []
  let mut both := 0
  for t in sample seed (listOf 400 graph) do
    let creator := (t.subject? "N").bind (·.createdBy)
    for e in t.experiments do
      let sc : Scenario := { trace := t, current := fun _ => true }
      let got := (detailsOf sc s!"experiment:{e.id}").toOption.bind (field · "runsAfter")
      let want := orderOracle t.experiments creator e
      if (want.length + 1 < (sc.closure [e.id]).length) then both := both + 1
      unless got == some (Evaluate.strs want) do
        let requires := t.experiments.map fun x => (x.id, x.requires)
        wrong := wrong ++ [s!"{repr requires} {creator} {e.id}"]
  check s!"details: runsAfter = the real order constraints (seed={seed}, 400 graphs)" wrong.isEmpty
    (", ".intercalate (wrong.take 3))
  check "details: some closures hold more than what runs first" (both > 0)

def tests : TestM Unit := do
  let fixture ← Tests.Snapshot.traceOf "tests/fixtures/synthetic.trace.json"
  let synthetic ← Tests.Snapshot.traceOf "examples/synthetic/trace.json"
  let self ← Tests.Snapshot.traceOf "examples/fvtrace/trace.json"
  let base := fun (t : Trace) => ({ trace := t, current := fun _ => true } : Scenario)
  oracles "fixture" (base fixture)
  oracles "synthetic" (base synthetic)
  oracles "self-trace" (base self)
  oracles "synthetic, a what-if" ((base synthetic).withOverrides [("O2", .checked)])
  -- kernel.md V-details read off the fixture by hand, not through the serializer the oracles share:
  -- E1 succeeds with O2 checked (O2 open on record); E2 needs E1 first and assumes O4 (open).
  let fact := fun (f st : String) => Value.obj [("fact", .str f), ("status", .str st)]
  for (id, closure, raises) in [("E1", ["E1"], [fact "O2" "checked"]),
      ("E2", ["E1", "E2"], [fact "O2" "checked", fact "O4" "assumed"])] do
    checkEq s!"details (fixture): experiment:{id} closure + raises, by hand"
      ((detailsOf (base fixture) s!"experiment:{id}").toOption.map fun d =>
        (field d "closure", field d "raises"))
      (some (some (.arr (closure.map .str)), some (.arr raises)))
  orderProperty fixture
  -- A success that raises nothing leaves the recorded view recorded (mode from ω').
  let sc := base synthetic
  match synthetic.facts.find? (·.status == .assumed), synthetic.experiments.head? with
  | some f, some e =>
    let noop := { e with id := "XN", success := [(f.id, .assumed)], failure := [], requires := [] }
    let sc' := base { synthetic with experiments := synthetic.experiments ++ [noop] }
    checkEq "details: a success that raises nothing expands to the recorded view"
      (Evaluate.expandWith sc'.trace (Answers.fast sc') "success:XN").toOption (some [])
  | _, _ => check "details: the synthetic study has an assumed fact + an experiment" false
  -- Refusals (V-action, V-details): the token first.
  let A := Answers.fast sc
  checkEq "details: an action not suggested is refused"
    (outcome (Evaluate.expandWith synthetic A "plan:C9"))
    (none, "\"plan:C9\" is not a suggested what-if")
  checkEq "details: an action without a kind is refused"
    (outcome (Evaluate.expandWith synthetic A "O2")) (none, "\"O2\" is not a suggested what-if")
  for (item, msg) in [("E9", "\"E9\" is not of the form KIND:ID"),
      ("experiment:", "\"experiment:\" is not of the form KIND:ID"),
      ("thing:E1", "\"thing:E1\" is not of the form KIND:ID"),
      ("experiment:E9", "\"E9\" is not an experiment on record"),
      ("claim:C9", "\"C9\" is not a claim on record"),
      ("fact:F9", "\"F9\" is not a fact on record")] do
    checkEq s!"details: item {item} refused" (outcome (detailsOf sc item)) (none, msg)
  checkEq "details: the header names the item + the view"
    ((detailsOf sc "fact:O2").toOption.map fun d =>
      (field d "schema", field d "item", field d "mode"))
    (some (some (.str "fvtrace.details/1"), some (.str "fact:O2"), some (.str "recorded")))
  -- V-request: exact keys, string values.
  checkEq "request: whatif alone" (Request.parse "{\"whatif\":\"O2=checked\"}").toOption
    (some { whatif := "O2=checked" })
  checkEq "request: all three keys"
    (Request.parse "{\"whatif\":\"\",\"action\":\"plan:C2\",\"details\":\"claim:C2\"}").toOption
    (some { whatif := "", action := some "plan:C2", details := some "claim:C2" })
  for bad in ["{}", "{\"whatif\":1}", "{\"whatif\":\"\",\"extra\":\"x\"}", "[\"whatif\"]", "nope",
      "{\"whatif\":\"\",\"action\":null}"] do
    checkEq s!"request: {bad} refused" (outcome (Request.parse bad)) (none, Request.malformed)

end Tests.Details
