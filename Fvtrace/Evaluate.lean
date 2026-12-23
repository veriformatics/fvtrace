import Fvtrace.Encode
import Fvtrace.Json
import Fvtrace.Lint
import Fvtrace.Request
import Fvtrace.Answers.Fast

/-!
# Evaluation envelope (`fvtrace.evaluation/2`)

The one JSON document every surface renders: CLI projections, the server, the export. Sentences
+ labels are engine output (contract § Sentences); a surface adds no judgment of its own.
-/

namespace Fvtrace
open Fvtrace.Json

namespace Evaluate

def strs (xs : List String) : Value := .arr (xs.map .str)

def countsJson (finals : List State) : Value :=
  .obj ([State.can, .conditional, .«open», .cannot].map fun st =>
    (st.name, .num (finals.filter (· == st)).length))

def stateCounts (A : Answers) (claims : List Claim) : Value := countsJson (claims.map A.final)

def moveJson (m : Scenario.Move) : Value :=
  .obj [("claim", .str m.claim), ("from", .str m.before.name), ("to", .str m.after.name)]

def coverageJson (c : Coverage) : List (String × Value) :=
  [("premises", strs c.premises), ("gaps", strs c.gaps), ("uncovered", strs c.uncovered),
   ("alternatives", .arr (c.alternatives.map fun a =>
     .obj [("need", .str a.need), ("experiment", .str a.experiment),
       ("status", .str a.status.name)]))]

def planJson : PlanResult → Value
  | .inconsistent cov => .obj ([("result", .str "inconsistent")] ++ coverageJson cov)
  | .tooLarge cov => .obj ([("result", .str "tooLarge")] ++ coverageJson cov)
  | .noImprovement cov => .obj ([("result", .str "noImprovement")] ++ coverageJson cov)
  | .planned cov exps st prem gaps contingent =>
    .obj ([("result", .str "planned"), ("experiments", strs exps), ("state", .str st.name),
      ("planPremises", strs prem), ("planGaps", strs gaps), ("contingent", .bool contingent)] ++
      coverageJson cov)

def factJson (A : Answers) (bindingFor : String → Option Receipt.Binding) (f : Fact) : Value :=
  let e := A.eff f.id
  let b := bindingFor f.id
  .obj ([("id", .str f.id), ("subject", .str f.subject), ("kind", .str f.kind.name),
    ("text", .str f.text), ("route", .str f.route.name), ("recorded", .str f.status.name),
    ("effective", .str e.name), ("ceiling", .str (f.ceiling (A.lookups.mustVerify f.id)).name),
    ("closable", .bool (A.closable f)),
    ("supposed", .bool ((A.override? f.id).isSome)),
    ("derivedFrom", .arr ((A.derivations f.id).map fun (x, src) =>
      .obj [("exclusion", .str x), ("source", .str src)])),
    ("trusts", strs f.trusts)] ++
    (match f.instantiates with | some src => [("instantiates", .str src)] | none => []) ++
    (match f.why with | some w => [("why", .str w)] | none => []) ++
    (match f.evidence with | some ev => [("evidence", Encode.evidence ev)] | none => []) ++
    (match b with
     | some b => [("receipt", .obj [("current", .bool b.current), ("reasons", strs b.reasons)])]
     | none => []))

/-- One record's receipt binding: the snapshot, `check --json` + the served view share it. -/
def bindingJson (b : Receipt.Binding) : Value :=
  .obj [("id", .str b.id), ("current", .bool b.current), ("reasons", .arr (b.reasons.map .str))]

def noticeJson (id : String) (x : ReplayFailure) : Value :=
  .obj [("id", .str id), ("date", .str x.date), ("reason", .str x.reason)]

/-- The recorded trace's replay notices (`kernel.md` V-env `notices`), absent when none: a
notice-free envelope keeps its v1 bytes. -/
def noticesJson (t : Trace) : List (String × Value) :=
  match t.notices with
  | [] => []
  | ns => [("notices", .arr (ns.map fun (id, x) => noticeJson id x))]

def warningJson (w : Lint.Warning) : Value :=
  .obj ([("rule", .str w.rule), ("claim", .str w.claim), ("path", .str w.path),
    ("message", .str w.message)] ++
    (match w.waived with | some r => [("waived", .str r)] | none => []))

/-- A plan's result kind + its state when planned (the envelope's plan; the whole = details). -/
def planSummaryJson : PlanSummary → Value
  | .planned st => .obj [("result", .str "planned"), ("state", .str st.name)]
  | .inconsistent => .obj [("result", .str "inconsistent")]
  | .tooLarge => .obj [("result", .str "tooLarge")]
  | .noImprovement => .obj [("result", .str "noImprovement")]

/-- The claim's label: its verdict + qualifiers, the creator's title as the token
`if-creator-runs` + `creator` = that experiment's id (`kernel.md` V-env: no text repeats per
claim). -/
def labelJson (A : Answers) (review : Receipt.ReviewState) (c : Claim) (v : ClaimView) : Value :=
  let title := if A.prospective c.subject then
      Scenario.creatorTitleWith A.lookups.subject? A.lookups.experiment? c.subject
    else none
  let quals := (Scenario.qualifiersWith v.changed review title v.valid).map fun q =>
    if title.any (fun t => q == s!"if {t} runs") then "if-creator-runs" else q
  let creator := if title.isSome then (A.lookups.subject? c.subject).bind (·.createdBy) else none
  .obj ([("verdict", .str v.final.verdict), ("qualifiers", strs quals)] ++
    (match creator with | some e => [("creator", .str e)] | none => []))

/-- A claim's member of the envelope, its derived fields read off its view. -/
def claimJson (A : Answers) (review : Receipt.ReviewState) (c : Claim) (v : ClaimView) :
    Value :=
  .obj ([("id", .str c.id), ("question", .str c.question), ("subject", .str c.subject),
    ("level", .str c.level.name), ("text", .str c.text)] ++
    (match c.headline with | some h => [("headline", .str h)] | none => []) ++
    [("latent", .bool c.latent), ("needs", strs c.needs)] ++
    (match c.entailment with | some e => [("entailment", .str e)] | none => []) ++
    [("restates", .bool c.restates),
    ("final", .str v.final.name), ("intrinsic", .str v.intrinsic.name),
    ("label", labelJson A review c v),
    ("verified", strs v.verified), ("premises", strs v.premises),
    ("gaps", strs v.gaps), ("blockers", strs v.blockers),
    ("incompatibleCount", .num v.incompatibleCount),
    ("hypothetical", .bool v.hypothetical), ("provisional", .bool (review != .reviewed)),
    ("plan", planSummaryJson v.plan)] ++
    (match c.variantOf with | some v => [("variantOf", .str v)] | none => []))

def overridesJson (o : Overrides) : Value :=
  .arr (o.map fun (k, st) => .obj [("fact", .str k), ("status", .str st.name)])

/-- `e`'s `requires`, followed, within its closure `cl` (trace order). A prerequisite is listed
before the experiment that names it (WF-outcome), so one pass from the last to the first reaches
all. -/
def requiredBy (A : Answers) (cl : List String) (e : Experiment) : List String :=
  let ix := Index.ofKeys compare cl
  let mark := fun (marks : Array Bool) (ids : List String) => ids.foldl (fun ms id =>
    match ix.first? (cmp := compare) id with
    | some i => ms.setIfInBounds i true
    | none => ms) marks
  let marks := cl.zipIdx.foldr (fun (id, i) ms =>
    if ms[i]?.getD false then
      match A.lookups.experiment? id with
      | some x => mark ms x.requires
      | none => ms
    else ms) (mark (Array.replicate cl.length false) e.requires)
  (cl.zipIdx.filter fun (_, i) => marks[i]?.getD false).map (·.1)

/-- The experiments of `e`'s closure `cl` that must run before `e`, in trace order (`kernel.md` §
Experiments): all of them, unless `e` prepares its own subject's data (the creator requires `e`):
then the creator runs after `e`, and `e`'s own prerequisites alone come first. -/
def runsAfter (A : Answers) (cl : List String) (e : Experiment) : List String :=
  match (A.lookups.subject? e.subject).bind (·.createdBy) with
  | some c =>
    if c != e.id && (A.closure [c]).contains e.id then requiredBy A cl e
    else cl.filter (· != e.id)
  | none => cl.filter (· != e.id)

/-- An experiment's lists (`kernel.md` V-details) from its closure `cl` + the overrides `raised`
that its success raises: both, those of the closure that must run first, the moves of its success +
its failure. -/
def experimentLists (A : Answers) (e : Experiment) (cl : List String) (raised : Overrides) :
    List (String × Value) :=
  let losses := if e.failure.isEmpty then [] else A.failureMoves e
  [("closure", strs cl), ("runsAfter", strs (runsAfter A cl e)),
   ("raises", overridesJson raised),
   ("wins", .arr ((A.successMoves cl).map moveJson)), ("losses", .arr (losses.map moveJson))]

/-- An experiment's member of the envelope, its counts + flags read off its row (P-rows). -/
def experimentJson (A : Answers) (r : ExperimentRow) : Value :=
  let e := r.experiment
  .obj [("id", .str e.id), ("subject", .str e.subject), ("kind", .str e.kind.name),
    ("effort", .str e.effort.name), ("title", .str e.title), ("method", .str e.method),
    ("resources", .str e.resources), ("caveat", .str e.caveat),
    ("success", Encode.outcome e.success), ("failure", Encode.outcome e.failure),
    ("requires", strs e.requires), ("applied", .bool r.applied),
    ("contingent", .bool r.contingent),
    ("prospective", .bool (A.prospective e.subject)), ("creates", .bool (A.creates e)),
    ("lights", .num r.lights), ("clears", .num r.clears), ("lowers", .num r.lowers),
    ("breaks", .num r.breaks)]

/-- The one-click what-ifs from this scenario, each as the complete what-if it leads to (so a
click replaces the what-if): suppose a closable fact at its route's ceiling, an experiment's
success or failure, a claim's plan (`claimPlans` = each claim with its plan, in trace order). -/
def actionsWith (t : Trace) (A : Answers) (claimPlans : List (Claim × PlanResult)) :
    List (String × String × String × Overrides) :=
  (t.facts.filter A.closable).map (fun f =>
      (s!"suppose:{f.id}", "suppose", f.id,
        A.withOverrides [(f.id, f.ceiling (A.lookups.mustVerify f.id))])) ++
  t.experiments.map (fun e =>
      (s!"success:{e.id}", "success", e.id, A.withOverrides (A.raised (A.closure [e.id])))) ++
  (t.experiments.filter (!·.failure.isEmpty)).map (fun e =>
      (s!"failure:{e.id}", "failure", e.id,
        A.withOverrides (e.failure.map fun (k, _) => (k, .violated)))) ++
  claimPlans.filterMap fun (c, p) =>
    match p with
    | .planned _ exps .. => some (s!"plan:{c.id}", "plan", c.id, A.withOverrides (A.raised exps))
    | _ => none

/-- The one-click domain as references (`kernel.md` V-env actions): the ids, kinds + targets
`actionsWith` lists, in its order, without building any what-if. -/
def actionRefs (t : Trace) (A : Answers) (claimPlans : List (Claim × PlanSummary)) :
    List (String × String × String) :=
  (t.facts.filter A.closable).map (fun f => (s!"suppose:{f.id}", "suppose", f.id)) ++
  t.experiments.map (fun e => (s!"success:{e.id}", "success", e.id)) ++
  (t.experiments.filter (!·.failure.isEmpty)).map
    (fun e => (s!"failure:{e.id}", "failure", e.id)) ++
  claimPlans.filterMap fun (c, p) =>
    match p with
    | .planned _ => some (s!"plan:{c.id}", "plan", c.id)
    | _ => none

/-- The one-click what-ifs from this scenario (`actionsWith` on its fast answers). -/
def actions (sc : Scenario) : List (String × String × String × Overrides) :=
  let A := Answers.fast sc
  actionsWith sc.trace A (sc.trace.claims.map fun c => (c, A.plan c))

/-- The action `id`'s complete what-if (`kernel.md` V-action): the first entry `actionsWith` lists
under that id, computed alone (a plan action plans its own claim only), normalized as a parsed
what-if is. -/
def expandWith (t : Trace) (A : Answers) (id : String) : Except String Overrides :=
  let refuse : Except String Overrides := .error s!"\"{id}\" is not a suggested what-if"
  let done := fun (extra : Overrides) => Except.ok (Overrides.normalize (A.withOverrides extra))
  match id.splitOn ":" with
  | [kind, target] =>
    match kind with
    | "suppose" =>
      match t.facts.find? (fun f => f.id == target && A.closable f) with
      | some f => done [(f.id, f.ceiling (A.lookups.mustVerify f.id))]
      | none => refuse
    | "success" =>
      match t.experiments.find? (·.id == target) with
      | some e => done (A.raised (A.closure [e.id]))
      | none => refuse
    | "failure" =>
      match t.experiments.find? (fun e => e.id == target && !e.failure.isEmpty) with
      | some e => done (e.failure.map fun (k, _) => (k, .violated))
      | none => refuse
    | "plan" =>
      let planned := t.claims.findSome? fun c =>
        if c.id != target then none
        else match A.plan c with
          | .planned _ exps .. => some exps
          | _ => none
      match planned with
      | some exps => done (A.raised exps)
      | none => refuse
    | _ => refuse
  | _ => refuse

/-- The envelope's `trace` member: the review digest + the review state. -/
def traceJson (t : Trace) (digest : String) (review : Receipt.ReviewState) : Value :=
  .obj ([("digest", .str digest), ("review", .obj ([("state", .str review.name)] ++
    (match t.review with
     | some r => [("reviewer", .str r.reviewer), ("date", .str r.date)]
     | none => [])))])

/-- A claim's lists (`kernel.md` V-details): its details + each claim of the batch document. -/
def claimLists (A : Answers) (c : Claim) : List (String × Value) :=
  [("sentence", .str (A.sentence c)), ("incompatible", strs (A.incompatible c)),
    ("plan", planJson (A.plan c))]

/-- An item's lists (`kernel.md` V-details), the item resolved by its first match. -/
def itemLists (t : Trace) (A : Answers) : Item → Except String (List (String × Value))
  | .experiment id => match t.experiments.find? (·.id == id) with
    | some e =>
      let cl := A.closure [e.id]
      .ok (experimentLists A e cl (A.raised cl))
    | none => .error s!"\"{id}\" is not an experiment on record"
  | .claim id => match A.lookups.claim? id with
    | some c => .ok (claimLists A c)
    | none => .error s!"\"{id}\" is not a claim on record"
  | .fact id => match A.lookups.fact? id with
    | some _ => .ok [("raisedBy", strs (A.raisers id))]
    | none => .error s!"\"{id}\" is not a fact on record"

/-- The details document of one item (`fvtrace.details/1`), or the item's refusal. -/
def detailsWith (sc : Scenario) (A : Answers) (digest : String) (review : Receipt.ReviewState)
    (item : String) : Except String Value := do
  let it ← Item.parse item
  let lists ← itemLists sc.trace A it
  return .obj ([("schema", .str "fvtrace.details/1"),
    ("mode", .str (if sc.overrides.isEmpty then "recorded" else "what-if")),
    ("overrides", overridesJson sc.overrides), ("trace", traceJson sc.trace digest review),
    ("item", .str it.name)] ++ lists)

/-- The full envelope for one snapshot (trace + receipt bindings + overrides + review state), read
off the answers `A`. -/
def envelopeWith (sc : Scenario) (A : Answers) (bindings : List Receipt.Binding) (digest : String)
    (review : Receipt.ReviewState) : Value :=
  let t := sc.trace
  -- Paired by `map`, never `List.zip`: Init's zip specialization recurses once per claim, which
  -- overflows the page engine's WebAssembly stack near 9,600 claims.
  let views := t.claims.map fun c => (c, A.claimView c)
  let finals := (views.filter fun x => !A.prospective x.1.subject).map (·.2.final)
  let byId := Receipt.BindingIndex.of bindings
  .obj ([("schema", .str "fvtrace.evaluation/2"),
    ("mode", .str (if sc.overrides.isEmpty then "recorded" else "what-if")),
    ("overrides", overridesJson sc.overrides),
    ("trace", traceJson t digest review),
    ("analysis", Encode.analysis t.analysis),
    ("subjects", .arr (t.subjects.map fun sub =>
      .obj [("id", .str sub.id), ("title", .str sub.title), ("kind", .str sub.kind.name),
        ("valid", .bool (A.valid sub.id)), ("conflicts", strs (A.conflicts sub.id))])),
    ("counts", countsJson finals),
    ("prospectiveCounts", .arr ((t.subjects.filter (·.kind == .prospective)).map fun sub =>
      .obj [("subject", .str sub.id), ("counts", stateCounts A (A.claimsOn sub.id))])),
    ("questions", .arr (t.questions.map Encode.question)),
    ("facts", .arr (t.facts.map (factJson A byId.find))),
    ("claims", .arr (views.map fun (c, v) => claimJson A review c v)),
    ("work", .arr ((A.work ()).map fun w =>
      .obj [("fact", .str w.fact), ("unlocks", strs w.unlocks), ("gates", strs w.gates)])),
    ("blockers", .arr ((A.blockerFacts ()).map fun (f, cs) =>
      .obj [("fact", .str f), ("claims", strs cs)])),
    ("experiments", .arr ((A.experimentRows ()).map (experimentJson A))),
    ("exclusions", .arr (t.exclusions.map fun x =>
      .obj [("id", .str x.id), ("subject", .str x.subject),
        ("between", strs [x.between.1, x.between.2]), ("text", .str x.text),
        ("recorded", .str x.status.name), ("effective", .str (sc.exclusionEff x).name),
        ("active", .bool (A.active x))])),
    ("lints", .arr ((Lint.warningsWith A.lookups t).map warningJson)),
    ("actions", .arr ((actionRefs t A (views.map fun (c, v) => (c, v.plan))).map
        fun (id, kind, target) =>
      .obj [("id", .str id), ("kind", .str kind), ("target", .str target)]))] ++
    noticesJson t)

/-- The full envelope for one snapshot, read off the scenario's fast answers (`Answers.fast`,
proved equal to the `Scenario` functions for every scenario: `Spec.AnswersAgree`). -/
def envelope (sc : Scenario) (bindings : List Receipt.Binding) (digest : String)
    (review : Receipt.ReviewState) : Value :=
  envelopeWith sc (Answers.fast sc) bindings digest review

/-- The batch document (`fvtrace.complete/1`, `kernel.md` V-complete): the envelope + the lists of
every item, one header for all: each experiment (envelope order), each claim, each fact. -/
def completeWith (sc : Scenario) (A : Answers) (bindings : List Receipt.Binding) (digest : String)
    (review : Receipt.ReviewState) : Value :=
  let t := sc.trace
  let item := fun (name : String) (lists : List (String × Value)) =>
    Value.obj ([("item", .str name)] ++ lists)
  let order := (A.experimentOrder ()).toArray
  -- Each experiment's closure + raised facts once: its lists, and the facts it raises beside them.
  let runs := order.toList.map fun e =>
    let cl := A.closure [e.id]
    let raised := A.raised cl
    (item s!"experiment:{e.id}" (experimentLists A e cl raised), raised.map (·.1))
  -- Inverted: a fact's raisers in experiment order.
  let raisers := Index.build compare (runs.zipIdx.flatMap fun ((_, facts), p) => facts.map (·, p))
  .obj [("schema", .str "fvtrace.complete/1"),
    ("envelope", envelopeWith sc A bindings digest review),
    ("items", .arr (runs.map (·.1) ++
      t.claims.map (fun c => item s!"claim:{c.id}" (claimLists A c)) ++
      t.facts.map (fun f => item s!"fact:{f.id}" [("raisedBy", strs
        ((raisers.group (cmp := compare) f.id).filterMap fun p => (order[p]?).map (·.id)))])))]

end Evaluate
end Fvtrace
