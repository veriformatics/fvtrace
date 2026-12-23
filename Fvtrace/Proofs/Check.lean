import Fvtrace.Spec.WellFormed
import Fvtrace.Proofs.Lookups

/-! Proofs of `Fvtrace.Spec.CheckAcceptsExactlyWellFormed` + `CheckViolationsSound`. -/

-- Proof scripts keep generous simp sets: an unused lemma costs nothing in soundness.
set_option linter.unusedSimpArgs false

namespace Fvtrace.Proofs.Check
open Fvtrace Fvtrace.Check Fvtrace.Spec Fvtrace.Proofs.Lookups

/-- Reads each `Lookups.reference` answer as the original expression it stands for. -/
local macro "ref_simp" : tactic => `(tactic| try simp only [ref_fact?, ref_subject?, ref_claim?,
  ref_experiment?, ref_factSubject?, ref_hasQuestion, ref_hasSubject, ref_hasFact, ref_hasClaim,
  ref_hasExperiment, ref_idsNodup, ref_soleEntailment, ref_soleRestater, ref_earlierFact,
  ref_earlierExperiment, ref_earlierPair, ref_waiversNodup, ref_nodup])

theorem ensure_eq_nil {ok : Bool} {p m : String} : ensure ok p m = [] ↔ ok = true := by
  unfold ensure; cases ok <;> simp

/-- A per-element finding list over `zipIdx` is empty iff every element passes. -/
theorem flatMap_zipIdx_eq_nil {α β : Type} {l : List α} {g : α × Nat → List β} {P : α → Prop}
    (h : ∀ x i, g (x, i) = [] ↔ P x) : l.zipIdx.flatMap g = [] ↔ ∀ x ∈ l, P x := by
  rw [List.flatMap_eq_nil_iff]
  constructor
  · intro hg x hx
    have : x ∈ l.zipIdx.map Prod.fst := by rw [List.zipIdx_map_fst]; exact hx
    obtain ⟨q, hq, rfl⟩ := List.mem_map.mp this
    exact (h q.1 q.2).mp (hg q hq)
  · intro hp q hq
    exact (h q.1 q.2).mpr (hp q.1 (List.fst_mem_of_mem_zipIdx hq))

theorem ids_iff (t : Trace) : Check.ids (Lookups.reference t) = [] ↔ IdsUnique t := by
  simp [Check.ids, ensure_eq_nil, IdsUnique]

theorem needs_iff (t : Trace) : Check.needs (Lookups.reference t) t = [] ↔ NeedsProper t := by
  unfold Check.needs NeedsProper
  rw [flatMap_zipIdx_eq_nil (P := fun c => c.needs ≠ [] ∧ c.needs.Nodup)]
  intro c i
  simp [ensure_eq_nil]


theorem claimRefs_iff (t : Trace) (c : Claim) (i : Nat) : claimRefs (Lookups.reference t) c i = [] ↔
    (c.question ∈ t.questionIds ∧ c.subject ∈ t.subjectIds ∧ (∀ n ∈ c.needs, n ∈ t.factIds) ∧
      (∀ e, c.entailment = some e → e ∈ t.factIds) ∧
      ∀ v, c.variantOf = some v → v ∈ t.claimIds) := by
  unfold claimRefs
  cases c.variantOf <;> cases c.entailment <;> simp [ensure_eq_nil, List.flatMap_eq_nil_iff]

theorem factRefs_iff (t : Trace) (f : Fact) (i : Nat) : factRefs (Lookups.reference t) f i = [] ↔
    (f.subject ∈ t.subjectIds ∧ ∀ s, f.instantiates = some s → s ∈ t.factIds) := by
  unfold factRefs
  cases f.instantiates <;> simp [ensure_eq_nil]

theorem experimentRefs_iff (t : Trace) (e : Experiment) (i : Nat) :
    experimentRefs (Lookups.reference t) e i = [] ↔
    (e.subject ∈ t.subjectIds ∧ (∀ p ∈ e.success ++ e.failure, p.1 ∈ t.factIds) ∧
      ∀ r ∈ e.requires, r ∈ t.experimentIds) := by
  unfold experimentRefs
  simp [ensure_eq_nil, List.flatMap_eq_nil_iff, or_imp, forall_and, and_assoc]

theorem exclusionRefs_iff (t : Trace) (x : Exclusion) (i : Nat) :
    exclusionRefs (Lookups.reference t) x i = [] ↔
    (x.subject ∈ t.subjectIds ∧ x.between.1 ∈ t.factIds ∧ x.between.2 ∈ t.factIds) := by
  unfold exclusionRefs
  simp [ensure_eq_nil]

theorem subjectRefs_iff (t : Trace) (s : Subject) (i : Nat) :
    subjectRefs (Lookups.reference t) s i = [] ↔
    ∀ e, s.createdBy = some e → e ∈ t.experimentIds := by
  unfold subjectRefs
  cases s.createdBy <;> simp [ensure_eq_nil]

theorem waiverRefs_iff (t : Trace) (w : Waiver) (i : Nat) :
    waiverRefs (Lookups.reference t) w i = [] ↔
    w.claim ∈ t.claimIds := by
  unfold waiverRefs
  simp [ensure_eq_nil]

theorem refs_iff (t : Trace) : Check.refs (Lookups.reference t) t = [] ↔ RefsResolve t := by
  unfold Check.refs RefsResolve
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (fun c i => claimRefs_iff t c i),
    flatMap_zipIdx_eq_nil (fun f i => factRefs_iff t f i),
    flatMap_zipIdx_eq_nil (fun e i => experimentRefs_iff t e i),
    flatMap_zipIdx_eq_nil (fun x i => exclusionRefs_iff t x i),
    flatMap_zipIdx_eq_nil (fun s i => subjectRefs_iff t s i),
    flatMap_zipIdx_eq_nil (fun w i => waiverRefs_iff t w i)]
  simp only [and_assoc]

/-- Index-aware variant: the per-element condition may depend on the position. -/
theorem flatMap_zipIdx_eq_nil_idx {α β : Type} {l : List α} {g : α × Nat → List β}
    {P : Nat → α → Prop} (h : ∀ x i, g (x, i) = [] ↔ P i x) :
    l.zipIdx.flatMap g = [] ↔ ∀ i (hi : i < l.length), P i l[i] := by
  rw [List.flatMap_eq_nil_iff]
  constructor
  · intro hg i hi
    have hmem : (l[i], i) ∈ l.zipIdx := by
      rw [List.mem_zipIdx_iff_getElem?]; simp
    exact (h _ _).mp (hg _ hmem)
  · intro hp q hq
    rw [List.mem_zipIdx_iff_getElem?] at hq
    obtain ⟨hi, heq⟩ := List.getElem?_eq_some_iff.mp hq
    have := hp q.2 hi
    rw [heq] at this
    exact (h q.1 q.2).mpr this

theorem kind_iff (t : Trace) : Check.kind (Lookups.reference t) t = [] ↔ KindsProper t := by
  unfold Check.kind KindsProper
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun f => f.kind = .instantiation ↔ f.instantiates.isSome)
      (fun f i => by simp only [ensure_eq_nil]; cases f.instantiates <;> cases f.kind <;> simp),
    flatMap_zipIdx_eq_nil_idx (P := fun i f => ∀ s, f.instantiates = some s → s ∈ t.factIds →
        ∃ d ∈ t.facts.take i, d.id = s)
      (fun f i => by
        unfold sourceEarlier
        cases f.instantiates with
        | none => simp
        | some s =>
          ref_simp
          simp [ensure_eq_nil, List.any_eq_true, Bool.or_eq_true]
          constructor
          · rintro (h | h) hs
            · exact absurd hs h
            · exact h
          · intro h
            by_cases hs : s ∈ t.factIds
            · exact Or.inr (h hs)
            · exact Or.inl hs)]

theorem onSubject_iff (t : Trace) (id s : String) :
    onSubject (Lookups.reference t) id s = true ↔ OnSubject t id s := by
  unfold onSubject OnSubject
  simp only [Fvtrace.Proofs.Lookups.ref_factSubject?]
  cases h : t.factSubject? id <;> simp

theorem subject_iff (t : Trace) : Check.subject (Lookups.reference t) t = [] ↔ SubjectsAgree t := by
  unfold Check.subject SubjectsAgree
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun c => ∀ n ∈ c.needsAll, OnSubject t n c.subject)
      (fun c i => by simp [claimSubjects, ensure_eq_nil, List.flatMap_eq_nil_iff, onSubject_iff]),
    flatMap_zipIdx_eq_nil (P := fun e => ∀ p ∈ e.success ++ e.failure, OnSubject t p.1 e.subject)
      (fun e i => by
        simp [experimentSubjects, ensure_eq_nil, List.flatMap_eq_nil_iff, onSubject_iff, or_imp,
          forall_and]),
    flatMap_zipIdx_eq_nil
      (P := fun x => OnSubject t x.between.1 x.subject ∧ OnSubject t x.between.2 x.subject)
      (fun x i => by simp [exclusionSubjects, ensure_eq_nil, onSubject_iff]),
    flatMap_zipIdx_eq_nil (P := fun f => ∀ s, f.instantiates = some s → ∀ sub,
        t.factSubject? s = some sub → sub ≠ f.subject)
      (fun f i => by
        unfold instantiationSubject
        cases hf : f.instantiates with
        | none => simp
        | some s => cases h : t.factSubject? s <;> simp [ensure_eq_nil, h])]
  simp only [and_assoc]

theorem entailmentKind_iff (t : Trace) (id : String) :
    entailmentKind (Lookups.reference t) id = true ↔
      ∀ f, t.fact? id = some f → f.kind = .entailment := by
  unfold entailmentKind
  simp only [Fvtrace.Proofs.Lookups.ref_fact?]
  cases h : t.fact? id <;> simp

theorem needNotEntailment_iff (t : Trace) (id : String) :
    needNotEntailment (Lookups.reference t) id = true ↔
      ∀ f, t.fact? id = some f → f.kind ≠ .entailment := by
  unfold needNotEntailment
  simp only [Fvtrace.Proofs.Lookups.ref_fact?]
  cases h : t.fact? id <;> simp

theorem entailUnique_iff (t : Trace) (c : Claim) (e : String) :
    (t.claims.all fun d => d.entailment != some e || d.id == c.id) = true ↔
      ∀ d ∈ t.claims, d.entailment = some e → d.id = c.id := by
  simp only [List.all_eq_true, Bool.or_eq_true, bne_iff_ne, ne_eq, beq_iff_eq]
  constructor
  · intro h d hd he
    rcases h d hd with h' | h'
    · exact absurd he h'
    · exact h'
  · intro h d hd
    by_cases he : d.entailment = some e
    · exact Or.inr (h d hd he)
    · exact Or.inl he

theorem resultKind_iff (t : Trace) (id : String) :
    resultKind (Lookups.reference t) id = true ↔ ∀ f, t.fact? id = some f → f.kind = .result := by
  unfold resultKind
  simp only [Fvtrace.Proofs.Lookups.ref_fact?]
  cases h : t.fact? id <;> simp

theorem restateUnique_iff (t : Trace) (c : Claim) :
    (t.claims.all fun d => !d.restates || d.needs != c.needs || d.id == c.id) = true ↔
      ∀ d ∈ t.claims, d.restates = true → d.needs = c.needs → d.id = c.id := by
  simp only [List.all_eq_true, Bool.or_eq_true, Bool.not_eq_true', bne_iff_ne, ne_eq, beq_iff_eq]
  constructor
  · intro h d hd hr hn
    rcases h d hd with (h' | h') | h'
    · simp [hr] at h'
    · exact absurd hn h'
    · exact h'
  · intro h d hd
    by_cases hr : d.restates = true
    · by_cases hn : d.needs = c.needs
      · exact Or.inr (h d hd hr hn)
      · exact Or.inl (Or.inr hn)
    · exact Or.inl (Or.inl (by simpa using hr))

theorem restating_iff (t : Trace) (c : Claim) (p : String) :
    restating (Lookups.reference t) c p = [] ↔
    ((c.needs.length = 1 ∧ ∀ n ∈ c.needs, ∀ f, t.fact? n = some f → f.kind = .result) ∧
      ∀ d ∈ t.claims, d.restates = true → d.needs = c.needs → d.id = c.id) := by
  unfold restating
  ref_simp
  rw [List.append_eq_nil_iff, ensure_eq_nil, ensure_eq_nil, restateUnique_iff]
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, resultKind_iff]

theorem entailmentFact_iff (t : Trace) (c : Claim) (p e : String) :
    entailmentFact (Lookups.reference t) c p e = [] ↔
    ((∀ f, t.fact? e = some f → f.kind = .entailment) ∧ e ∉ c.needs ∧
      ∀ d ∈ t.claims, d.entailment = some e → d.id = c.id) := by
  unfold entailmentFact
  ref_simp
  rw [List.append_eq_nil_iff, List.append_eq_nil_iff, ensure_eq_nil, ensure_eq_nil, ensure_eq_nil,
    entailmentKind_iff, entailUnique_iff]
  simp [and_assoc]

theorem entail_iff (t : Trace) :
    Check.entail (Lookups.reference t) t = [] ↔ EntailmentsProper t := by
  unfold Check.entail EntailmentsProper
  rw [flatMap_zipIdx_eq_nil]
  intro c i
  unfold claimEntail
  cases hr : c.restates <;> cases he : c.entailment <;>
    simp [hr, he, List.append_eq_nil_iff, ensure_eq_nil, List.flatMap_eq_nil_iff,
      needNotEntailment_iff, entailmentFact_iff, restating_iff]

theorem route_iff (t : Trace) : Check.route (Lookups.reference t) t = [] ↔ RoutesRespected t := by
  unfold Check.route RoutesRespected
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun f => f.allows (t.mustVerify f.id) f.status = true)
      (fun f i => by simp [ensure_eq_nil]),
    flatMap_zipIdx_eq_nil (P := fun e => ∀ p ∈ e.success ++ e.failure, ∀ f, t.fact? p.1 = some f →
        f.allows (t.mustVerify p.1) p.2 = true)
      (fun e i => by
        unfold outcomeRoutes outcomeSide
        ref_simp
        simp only [List.append_eq_nil_iff, List.flatMap_eq_nil_iff, List.forall_mem_append]
        refine and_congr ?_ ?_ <;>
          (refine forall_congr' fun p => imp_congr_right fun _ => ?_
           cases t.fact? p.1 <;> simp [ensure_eq_nil])),
    flatMap_zipIdx_eq_nil (P := fun x => x.route.allows x.status = true)
      (fun x i => by simp [ensure_eq_nil])]
  simp only [and_assoc]

theorem outcome_iff (t : Trace) :
    Check.outcome (Lookups.reference t) t = [] ↔ OutcomesProper t := by
  unfold Check.outcome OutcomesProper
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun e => e.success ≠ [] ∧ (∀ p ∈ e.success, p.2.asserted = true) ∧
        ∀ p ∈ e.failure, p.2 = .violated)
      (fun e i => by simp [ensure_eq_nil, List.flatMap_eq_nil_iff]),
    flatMap_zipIdx_eq_nil_idx (P := fun i e => ∀ r ∈ e.requires,
        ∃ d ∈ t.experiments.take i, d.id = r ∧ d.subject = e.subject)
      (fun e i => by
        simp [requiresEarlier, ensure_eq_nil, List.flatMap_eq_nil_iff, List.any_eq_true])]

theorem receiptOk_iff (s : Status) (e : Option Evidence) :
    receiptOk s e = true ↔ ReceiptComplete s e := by
  unfold receiptOk ReceiptComplete
  cases hv : s.verified <;> cases e <;> simp [List.all_eq_true, and_assoc]

theorem receipt_iff (t : Trace) : Check.receipt t = [] ↔ ReceiptsComplete t := by
  unfold Check.receipt ReceiptsComplete
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun f => ReceiptComplete f.status f.evidence)
      (fun f i => by simp [ensure_eq_nil, receiptOk_iff]),
    flatMap_zipIdx_eq_nil (P := fun x => ReceiptComplete x.status x.evidence)
      (fun x i => by simp [ensure_eq_nil, receiptOk_iff])]

theorem path_iff (t : Trace) : Check.path t = [] ↔ PathsSafe t := by
  unfold Check.path PathsSafe
  simp [List.flatMap_eq_nil_iff, ensure_eq_nil, or_imp, forall_and, forall_exists_index, and_imp]

theorem subjectKind_iff (t : Trace) (id : String) (k : SubjectKind) :
    subjectKind (Lookups.reference t) id k = true ↔ ∀ s, t.subject? id = some s → s.kind = k := by
  unfold subjectKind
  simp only [Fvtrace.Proofs.Lookups.ref_subject?]
  cases t.subject? id <;> simp

theorem prospective_iff (t : Trace) :
    Check.prospective (Lookups.reference t) t = [] ↔ SubjectsProper t := by
  unfold Check.prospective SubjectsProper
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun s => (s.kind = .prospective ↔ s.createdBy.isSome) ∧
        ∀ e, s.createdBy = some e → ∀ x, t.experiment? e = some x → x.subject = s.id)
      (fun s i => by
        unfold subjectProper
        ref_simp
        cases hc : s.createdBy with
        | none => cases hk : s.kind <;> simp [ensure_eq_nil, hk]
        | some e =>
          cases hx : t.experiment? e <;> cases hk : s.kind <;> simp [ensure_eq_nil, hx, hk]),
    flatMap_zipIdx_eq_nil (P := fun f => ∀ s, t.subject? f.subject = some s →
        s.kind = .prospective → f.status = .«open»)
      (fun f i => by
        unfold prospectiveOpen
        ref_simp
        cases hs : t.subject? f.subject with
        | none => simp [ensure_eq_nil]
        | some s => cases hk : s.kind <;> simp [ensure_eq_nil, hk])]
  simp [ensure_eq_nil, List.any_eq_true, and_assoc]

theorem variant_iff (t : Trace) :
    Check.variant (Lookups.reference t) t = [] ↔ VariantsProper t := by
  unfold Check.variant VariantsProper
  rw [flatMap_zipIdx_eq_nil]
  intro c i
  cases hv : c.variantOf with
  | none => simp [hv]
  | some v =>
    cases hd : t.claim? v <;> simp [ensure_eq_nil, subjectKind_iff, hd, hv]

theorem samePair_iff (x y : Exclusion) : samePair x y = true ↔
    (x.subject = y.subject ∧ (x.between = y.between ∨ x.between = y.between.swap)) := by
  simp [samePair]

theorem exclusion_iff (t : Trace) :
    Check.exclusion (Lookups.reference t) t = [] ↔ ExclusionsProper t := by
  unfold Check.exclusion ExclusionsProper
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun x => x.between.1 ≠ x.between.2)
      (fun x i => by simp [ensure_eq_nil]),
    flatMap_zipIdx_eq_nil_idx (P := fun i x => ∀ y ∈ t.exclusions.take i,
        ¬ (x.subject = y.subject ∧ (x.between = y.between ∨ x.between = y.between.swap)))
      (fun x i => by simp [ensure_eq_nil, List.any_eq_false, samePair_iff])]

theorem assertedFact_iff (t : Trace) (id : String) :
    assertedFact (Lookups.reference t) id = true ↔
      ∃ f, t.fact? id = some f ∧ f.status.asserted = true := by
  unfold assertedFact
  simp only [Fvtrace.Proofs.Lookups.ref_fact?]
  cases t.fact? id <;> simp

theorem consistent_iff (t : Trace) :
    Check.consistent (Lookups.reference t) t = [] ↔ RecordedConsistent t := by
  unfold Check.consistent RecordedConsistent
  rw [flatMap_zipIdx_eq_nil]
  intro x i
  simp only [ensure_eq_nil, Bool.not_eq_true', Bool.and_eq_false_iff, ← assertedFact_iff]
  cases x.status.asserted <;> cases assertedFact (Lookups.reference t) x.between.1 <;>
    cases assertedFact (Lookups.reference t) x.between.2 <;>
    simp

theorem waiver_iff (t : Trace) : Check.waiver (Lookups.reference t) t = [] ↔ WaiversProper t := by
  unfold Check.waiver WaiversProper
  simp only [List.append_eq_nil_iff]
  rw [flatMap_zipIdx_eq_nil (P := fun w => w.rule ∈ lintRules) (fun w i => by simp [ensure_eq_nil])]
  simp [ensure_eq_nil]

theorem rule_check_iff (r : Check.Rule) (t : Trace) :
    r.check (Lookups.reference t) t = [] ↔ Rule.Holds r t := by
  cases r
  · exact ids_iff t
  · exact refs_iff t
  · exact subject_iff t
  · exact entail_iff t
  · exact needs_iff t
  · exact route_iff t
  · exact outcome_iff t
  · exact receipt_iff t
  · exact path_iff t
  · exact prospective_iff t
  · exact variant_iff t
  · exact exclusion_iff t
  · exact consistent_iff t
  · exact waiver_iff t
  · exact kind_iff t

/-- `violations` reads the trace through its indexes; they answer as its lists do. -/
theorem violations_eq_reference (t : Trace) :
    violations t = violationsWith (Lookups.reference t) t := by
  rw [violations, fast_eq_reference]

theorem violations_eq_nil (t : Trace) :
    violations t = [] ↔ ∀ r ∈ Check.Rule.all, Rule.Holds r t := by
  rw [violations_eq_reference]
  unfold violationsWith
  simp only [List.flatMap_eq_nil_iff, List.map_eq_nil_iff]
  exact forall_congr' fun r => imp_congr_right fun _ => rule_check_iff r t

theorem checkAcceptsExactlyWellFormed : Spec.CheckAcceptsExactlyWellFormed := by
  intro t
  rw [violations_eq_nil]
  simp [Check.Rule.all, Rule.Holds, WellFormed]

theorem checkViolationsSound : Spec.CheckViolationsSound := by
  intro t v hv
  rw [violations_eq_reference] at hv
  unfold violationsWith at hv
  obtain ⟨r, _, hr⟩ := List.mem_flatMap.mp hv
  obtain ⟨⟨p, m⟩, hpm, rfl⟩ := List.mem_map.mp hr
  intro hholds
  have := (rule_check_iff r t).mpr hholds
  rw [this] at hpm
  simp at hpm

/-- WF-ids: no two facts share an id. -/
theorem factIds_nodup (t : Trace) (h : IdsUnique t) : (t.facts.map (·.id)).Nodup := by
  unfold IdsUnique Trace.allIds at h
  have hs : (t.facts.map (·.id)).Sublist
      (t.subjectIds ++ t.questionIds ++ t.factIds ++ t.claimIds ++ t.experimentIds ++
        t.exclusionIds) := by
    unfold Trace.factIds
    exact ((List.sublist_append_right _ _).trans (List.sublist_append_left _ _)).trans
      ((List.sublist_append_left _ _).trans (List.sublist_append_left _ _))
  exact h.sublist hs

/-- On a well-formed trace every source sits before its reuse, so the list-order definition reads
the source's own answer (`Spec.MustVerifyFollowsReuses`). -/
theorem mustVerifyFollowsReuses : Spec.MustVerifyFollowsReuses := by
  intro t hwf f hf
  obtain ⟨hids, -, -, -, -, -, -, -, -, -, -, -, -, -, -, horder⟩ := hwf
  have hnd := factIds_nodup t hids
  obtain ⟨i, hi, rfl⟩ := List.getElem_of_mem hf
  have hpos : t.facts.findIdx? (·.id == t.facts[i].id) = some i := by
    refine List.findIdx?_eq_some_iff_getElem.mpr ⟨hi, by simp, fun j hj hjeq => ?_⟩
    have hj' : j < t.facts.length := by omega
    have : (t.facts.map (·.id))[j]'(by simpa using hj') = (t.facts.map (·.id))[i]'(by simpa) := by
      simpa using hjeq
    have := (List.Nodup.getElem_inj hnd).mp this
    omega
  unfold Trace.mustVerify
  rw [hpos, Option.any_some, mustVerifyAt, List.getElem?_eq_getElem hi]
  simp only
  congr 2
  cases hs : t.facts[i].instantiates with
  | none => rfl
  | some s =>
    simp only [Option.any_some]
    cases hj : t.facts.findIdx? (·.id == s) with
    | none => rfl
    | some j =>
      simp only [Option.any_some]
      obtain ⟨hjl, hjs, -⟩ := List.findIdx?_eq_some_iff_getElem.mp hj
      have hmem : s ∈ t.factIds := by
        unfold Trace.factIds
        exact List.mem_map.mpr ⟨_, List.getElem_mem hjl, by simpa using hjs⟩
      obtain ⟨d, hd, hds⟩ := horder i hi s hs hmem
      have hany : (t.facts.findIdx? (·.id == s)).any (· < i) = true := by
        rw [findIdx?_any_lt, List.any_eq_true]
        exact ⟨d, hd, by simp [hds]⟩
      rw [hj, Option.any_some] at hany
      simp [of_decide_eq_true hany]

end Fvtrace.Proofs.Check
