import MxLaw.SalarioMinimoCascada

/-!
# MxLaw.CondominioMexico

Formal model of condominium-assembly governance across Mexico's states: quorum by call,
binding fractions, delinquency voting suspensions, dominant-owner brakes, proxy caps,
amendment and extinction thresholds, and fines.

## Coverage (pinned 824-law corpus)
* **27 states** through their standalone condominium statute, law id `<state>-ley-de-condominio`.
* **2 states** through their Civil Code: `chihuahua-codigo-civil` (arts. 963-981) and
  `jalisco-codigo-civil` (arts. 1001-1038).
* **3 states not modeled**, because no assembly rule is in the corpus:
  * Querétaro: `queretaro-codigo-civil` art. 25 refers condominiums to the "Código Urbano del
    Estado de Querétaro", which is not in the corpus.
  * Aguascalientes: `aguascalientes-codigo-civil` art. 2320-D refers to "la ley de la materia" and
    `aguascalientes-ley-municipal` art. 36 to the "Código Urbano para el Estado de
    Aguascalientes"; neither text is in the corpus.
  * Zacatecas: `zacatecas-codigo-civil` art. 253 defines the property regime but sets no quorum or
    vote, and arts. 253 and 282 refer to a "ley reglamentaria" / "leyes de propiedad en
    condominio", which are not in the corpus.

`Art. n` below is always an article of the state's law id just described.

## Modeling conventions
* A threshold is compared by cross-multiplication on `Nat`; no rounding is introduced.
* "Mayoría simple" of a total and "50% más uno" are read as strictly more than one half.
  Section 10 proves where the literal reading of "50% más uno" differs.
* The base (undivided value, headcount of condóminos, or "votantes") is recorded per state. A
  theorem quantified over an abstract weight `w` of a total `T` holds for any base. Theorems over
  "100 equal units" make value and headcount coincide.
* Where a text admits more than one reading, the theorem states the reading it uses.
* A condominium's deed or bylaws may set stricter rules where the statute allows it. The model
  covers the statutory default only.

## Disclaimer
Formal arithmetic specification of stated statutory texts, as consolidated in the pinned corpus.
It is NOT legal advice and makes no statement about current legal force (vigencia) or about any
person's or building's situation.
-/

namespace MxLaw.CondominioMexico

/-! ## 1. States and coverage -/

inductive Estado where
  | aguascalientes | bajaCalifornia | bajaCaliforniaSur | campeche | chiapas | chihuahua | cdmx
  | coahuila | colima | durango | edomex | guanajuato | guerrero | hidalgo | jalisco | michoacan
  | morelos | nayarit | nuevoLeon | oaxaca | puebla | queretaro | quintanaRoo | sanLuisPotosi
  | sinaloa | sonora | tabasco | tamaulipas | tlaxcala | veracruz | yucatan | zacatecas
  deriving Repr, DecidableEq

def todosLosEstados : List Estado :=
  [.aguascalientes, .bajaCalifornia, .bajaCaliforniaSur, .campeche, .chiapas, .chihuahua, .cdmx,
   .coahuila, .colima, .durango, .edomex, .guanajuato, .guerrero, .hidalgo, .jalisco, .michoacan,
   .morelos, .nayarit, .nuevoLeon, .oaxaca, .puebla, .queretaro, .quintanaRoo, .sanLuisPotosi,
   .sinaloa, .sonora, .tabasco, .tamaulipas, .tlaxcala, .veracruz, .yucatan, .zacatecas]

/-- States whose assembly rules are outside the corpus (see the header). -/
def sinTextoEnCorpus : List Estado := [.aguascalientes, .queretaro, .zacatecas]

/-! ## 2. Thresholds and quorum -/

/-- A threshold `num/den` of a total. `estricto = true` means "más de"; `false` means
    "cuando menos". -/
structure Piso where
  num : Nat
  den : Nat
  estricto : Bool
  deriving Repr, DecidableEq

def Piso.cumple (p : Piso) (parte total : Nat) : Bool :=
  if p.estricto then decide (p.num * total < p.den * parte)
  else decide (p.num * total ≤ p.den * parte)

/-- "Cuando menos `n`%". -/
abbrev pct (n : Nat) : Piso := ⟨n, 100, false⟩
/-- "Más del `n`%". -/
abbrev masDe (n : Nat) : Piso := ⟨n, 100, true⟩

/-- Installation rule for one call: a fixed floor, or "con los que asistan". -/
inductive Cuorum where
  | fijo (p : Piso)
  | asistentes
  deriving Repr, DecidableEq

def Cuorum.instala : Cuorum → (asiste total : Nat) → Bool
  | .fijo p, asiste, total => p.cumple asiste total
  | .asistentes, asiste, _ => decide (0 < asiste)

inductive Base where
  | valor     -- undivided share / value of the condominium
  | personas  -- headcount of condóminos
  | votantes  -- "votantes" / "votos computables"
  deriving Repr, DecidableEq

/-- Ordinary-assembly rule of one state. `convocatorias` lists the calls in order.
    `resuelveSi` is an attendance condition that the statute attaches to the *resolution*
    clause itself, apart from the installation quorum. -/
structure Regla where
  estado : Estado
  base : Base
  convocatorias : List Cuorum
  resuelveSi : Option Piso := none
  deriving Repr, DecidableEq

/-- Ordinary-assembly quorum by call, 29 states. -/
def reglas : List Regla := [
  -- Art. 36: "asistencia del 75% de los condóminos" / "mayoría simple del total" / "los que asistan"
  ⟨.bajaCalifornia, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 33: 75% / "50% más uno de los Condóminos" / "los Condóminos que asistan"
  ⟨.bajaCaliforniaSur, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 93: "90% de votantes" / "51% de votantes cuando menos" / "mayoría de los presentes"
  ⟨.campeche, .votantes, [.fijo (pct 90), .fijo (pct 51), .asistentes], none⟩,
  -- Art. 32
  ⟨.cdmx, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 55
  ⟨.chiapas, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Civil Code art. 965: 51% of "votantes" / "con los condóminos presentes"
  ⟨.chihuahua, .votantes, [.fijo (pct 51), .asistentes], none⟩,
  -- Art. 25o: 90% / 51% / "mayoría de los presentes"
  ⟨.coahuila, .votantes, [.fijo (pct 90), .fijo (pct 51), .asistentes], none⟩,
  -- Art. 21: 90% / 51% / "mayoría de los presentes"
  ⟨.colima, .votantes, [.fijo (pct 90), .fijo (pct 51), .asistentes], none⟩,
  -- Art. 27: "setenta y cinco por ciento" / "más del cincuenta por ciento" / "los que asistan"
  ⟨.durango, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 28: "más del cincuenta por ciento" / "con los asistentes"; but the same article lets the
  -- assembly resolve "cuando a ésta asistan el 50% más uno de los condóminos"
  ⟨.edomex, .personas, [.fijo (masDe 50), .asistentes], some (masDe 50)⟩,
  -- Art. 24
  ⟨.guanajuato, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 46
  ⟨.guerrero, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 35
  ⟨.hidalgo, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Civil Code art. 1023: 51% "sobre los derechos del condominio" / "con los que asistan"
  ⟨.jalisco, .valor, [.fijo (pct 51), .asistentes], none⟩,
  -- Art. 33: "cincuenta más uno de votos computables" / "mayoría simple de los presentes"
  ⟨.michoacan, .votantes, [.fijo (masDe 50), .asistentes], none⟩,
  -- Art. 31: 75% "del valor total" / 51% / "mayoría de los presentes"
  ⟨.morelos, .valor, [.fijo (pct 75), .fijo (pct 51), .asistentes], none⟩,
  -- Art. 28
  ⟨.nayarit, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 30: 51% "del Proindiviso" / "con los Condóminos presentes"
  ⟨.nuevoLeon, .valor, [.fijo (pct 51), .asistentes], none⟩,
  -- Art. 32
  ⟨.oaxaca, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 33: same two clauses as Estado de México art. 28
  ⟨.puebla, .personas, [.fijo (masDe 50), .asistentes], some (masDe 50)⟩,
  -- Art. 29: 75% "del proindiviso" / 51% / "los Condóminos que asistan"
  ⟨.quintanaRoo, .valor, [.fijo (pct 75), .fijo (pct 51), .asistentes], none⟩,
  -- Art. 63: 75% / "mayoría simple del total" / "por lo menos el veinticinco por ciento", or 75%
  -- of the comité de representantes (alternative path, not modeled)
  ⟨.sanLuisPotosi, .personas, [.fijo (pct 75), .fijo (masDe 50), .fijo (pct 25)], none⟩,
  -- Art. 26: 90% / 51% / "mayoría de los presentes"
  ⟨.sinaloa, .votantes, [.fijo (pct 90), .fijo (pct 51), .asistentes], none⟩,
  -- Art. 25
  ⟨.sonora, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 30
  ⟨.tabasco, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 33 (ordinary): 75% / 51% "del total de condóminos" / "los condóminos que asistan"
  ⟨.tamaulipas, .personas, [.fijo (pct 75), .fijo (pct 51), .asistentes], none⟩,
  -- Art. 44
  ⟨.tlaxcala, .personas, [.fijo (pct 75), .fijo (masDe 50), .asistentes], none⟩,
  -- Art. 47: 51% "del valor nominal" / "treinta y tres por ciento" / "los condóminos que asistan"
  -- (65% / 50% when the assembly appoints the administrator)
  ⟨.veracruz, .valor, [.fijo (pct 51), .fijo (pct 33), .asistentes], none⟩,
  -- Art. 33: 51% "de las cuotas de participación" / "los condóminos que asistan"
  ⟨.yucatan, .valor, [.fijo (pct 51), .asistentes], none⟩
]

/-- The table has 29 rows and, together with the three states without corpus text, accounts for
    each of the 32 states exactly once. -/
theorem coverage_complete :
    reglas.length = 29 ∧ todosLosEstados.length = 32 ∧
    todosLosEstados.all (fun e =>
      ((reglas.map (·.estado)) ++ sinTextoEnCorpus).count e == 1) = true := by
  decide +kernel

/-- Does a resolution taken by the majority of those present bind the whole condominium? -/
def Regla.obliga (r : Regla) (c : Cuorum) (asiste si total : Nat) : Bool :=
  c.instala asiste total &&
  (match r.resuelveSi with | none => true | some p => p.cumple asiste total) &&
  decide (asiste < 2 * si)

/-! ## 3. Last-call collapse: one attendee can bind the building -/

/-- At a "con los que asistan" call, an attendee of any positive weight `w` installs the assembly
    alone and binds the total `T`, however large. Dominant-owner brakes (section 7) are not part
    of `obliga`; at `w = 1` of `T = 100` none of them is active (`dominance_brake_divergence`). -/
theorem last_call_single_vote_binds (r : Regla) (hr : r.resuelveSi = none)
    (w T : Nat) (hw : 0 < w) : r.obliga .asistentes w w T = true := by
  simp only [Regla.obliga, Cuorum.instala, hr, Bool.and_true, Bool.and_eq_true, decide_eq_true_eq]
  omega

/-- The previous theorem applies, on the statutory default, in 26 of the 29 modeled states. The
    exceptions are Estado de México and Puebla (resolution clause needs "50% más uno" present)
    and San Luis Potosí (third call still needs 25%). Seven states reach it on the second call. -/
theorem last_call_collapse_26_of_29 :
    (reglas.filter fun r =>
      r.convocatorias.getLast? == some .asistentes && r.resuelveSi == none).length = 26 ∧
    ((reglas.filter fun r =>
      !(r.convocatorias.getLast? == some .asistentes && r.resuelveSi == none)).map (·.estado)
        = [.edomex, .puebla, .sanLuisPotosi]) ∧
    ((reglas.filter fun r => r.convocatorias[1]? == some .asistentes).map (·.estado)
        = [.chihuahua, .edomex, .jalisco, .michoacan, .nuevoLeon, .puebla, .yucatan]) := by
  decide +kernel

/-- Estado de México (art. 28) and Puebla (art. 33), read literally: the second-call assembly is valid "con los
    asistentes", yet with half or less present it cannot resolve anything under the same
    article's "50% más uno" resolution clause, even by unanimity. -/
theorem edomex_puebla_valid_but_powerless (r : Regla)
    (hr : r.resuelveSi = some (masDe 50)) (a y T : Nat) (ha : 0 < a) (hmin : 2 * a ≤ T) :
    Cuorum.asistentes.instala a T = true ∧ r.obliga .asistentes a y T = false := by
  refine ⟨by simp [Cuorum.instala, ha], ?_⟩
  have h : (masDe 50).cumple a T = false := by
    simp only [Piso.cumple, ite_true, decide_eq_false_iff_not]; omega
  simp [Regla.obliga, hr, h]

/-- San Luis Potosí art. 63 is the only final call with a numeric floor. On 100 units, 13 votes
    bind with 25 present, and 24 present cannot install the assembly. -/
theorem slp_only_floor_on_last_call :
    ((reglas.filter fun r => r.convocatorias.getLast? != some .asistentes).map (·.estado)
        = [.sanLuisPotosi]) ∧
    (Cuorum.fijo (pct 25)).instala 24 100 = false ∧
    (Cuorum.fijo (pct 25)).instala 25 100 = true ∧ 25 < 2 * 13 := by
  decide +kernel

/-- No state's floor rises from one call to the next ("con los que asistan" counts as 0). -/
theorem quorum_ladder_never_rises :
    reglas.all (fun r =>
      let f := r.convocatorias.map fun | .fijo p => p.num | .asistentes => 0
      (f.zip (f.drop 1)).all fun (a, b) => decide (b < a)) = true := by
  decide +kernel

/-! ## 4. Minimum binding fraction and boycott of the first call -/

/-- With an installation floor of `q`%, a majority of those present needs strictly more than
    `q/2`% of the whole: the binding fraction is half the quorum. -/
theorem binding_fraction_lower_bound (q a y T : Nat)
    (hq : (Cuorum.fijo (pct q)).instala a T = true) (hm : a < 2 * y) : q * T < 200 * y := by
  simp only [Cuorum.instala, Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_true_eq] at hq
  generalize q * T = x at *
  omega

/-- The bound is tight on second call in Veracruz (art. 47, 33%): 17 of 100 bind and 16 do not.
    In Campeche, Coahuila, Colima, Morelos, Quintana Roo, Sinaloa and Tamaulipas (51%) it takes
    26. -/
theorem veracruz_second_call_17_percent_binds :
    (Cuorum.fijo (pct 33)).instala 33 100 = true ∧ 33 < 2 * 17 ∧
    (∀ a y T : Nat, (Cuorum.fijo (pct 33)).instala a T = true → a < 2 * y → 33 * T < 200 * y) ∧
    (Cuorum.fijo (pct 51)).instala 51 100 = true ∧ ¬ 51 < 2 * 25 ∧ 51 < 2 * 26 := by
  refine ⟨by decide, by decide, ?_, by decide, by decide, by decide⟩
  intro a y T h1 h2
  exact binding_fraction_lower_bound 33 a y T h1 h2

/-- Owners holding more than `100 - q`% stop a `q`% call just by staying away. -/
theorem absence_blocks_call (q a ausente T : Nat) (hT : a + ausente = T) (hq : q ≤ 100)
    (h : (100 - q) * T < 100 * ausente) : (Cuorum.fijo (pct q)).instala a T = false := by
  simp only [Cuorum.instala, Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_false_iff_not]
  have h1 : q * T ≤ 100 * T := Nat.mul_le_mul_right T hq
  rw [Nat.sub_mul] at h
  generalize q * T = x at *
  omega

/-- Boycott cost of the first call, 100 equal units: 11 absentees suffice only in the four 90%
    states; 26 also suffice in the 75% states; every first call fails with 50 absent. -/
theorem first_call_boycott_map :
    ((reglas.filter fun r => (r.convocatorias.head?.map (·.instala 89 100)) == some false).map
        (·.estado) = [.campeche, .coahuila, .colima, .sinaloa]) ∧
    (reglas.filter fun r => (r.convocatorias.head?.map (·.instala 74 100)) == some false).length
        = 21 ∧
    (reglas.all fun r => (r.convocatorias.head?.map (·.instala 50 100)) == some false) = true := by
  decide +kernel

/-! ### Extraordinary assemblies whose floor never falls

`nl-ley-de-condominio` art. 30 ("en primera y en ulteriores convocatorias... cincuenta y un por
ciento del Proindiviso") and `chihuahua-codigo-civil` art. 965 keep 51% at every call.
`tamaulipas-ley-de-condominio` art. 33 falls only to 51% and provides no further call. -/

/-- Extraordinary floor by call number (0 = first). -/
def extraordinaria : Estado → Option (Nat → Piso)
  | .nuevoLeon | .chihuahua => some fun _ => pct 51
  | .tamaulipas => some fun n => if n = 0 then pct 75 else pct 51
  | _ => none

/-- In those three states, if half the condominium stays away, no number of calls ever installs
    an extraordinary assembly. -/
theorem extraordinary_permanent_deadlock (e : Estado) (f : Nat → Piso)
    (he : extraordinaria e = some f) (n a T : Nat) (hT : 0 < T) (ha : 2 * a ≤ T) :
    (f n).cumple a T = false := by
  have h51 : (pct 51).cumple a T = false := by
    simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_false_iff_not]; omega
  have h75 : (pct 75).cumple a T = false := by
    simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_false_iff_not]; omega
  cases e <;> simp only [extraordinaria, Option.some.injEq, reduceCtorEq] at he <;>
    subst he <;> first | exact h51 | (by_cases hn : n = 0 <;> simp only [hn, ite_true, ite_false] <;>
      first | exact h75 | exact h51)

/-! ## 5. Weighted-vote model with delinquent owners -/

/-- One owner. `peso` is the undivided share, or 1 under a headcount rule. A `moroso` owner's vote
    is suspended. -/
structure Owner where
  peso : Nat
  moroso : Bool
  asiste : Bool
  si : Bool
  deriving Repr, DecidableEq

def totalW : List Owner → Nat
  | [] => 0
  | o :: os => o.peso + totalW os

def morosoW : List Owner → Nat
  | [] => 0
  | o :: os => (if o.moroso then o.peso else 0) + morosoW os

def eligibleW : List Owner → Nat
  | [] => 0
  | o :: os => (if o.moroso then 0 else o.peso) + eligibleW os

def attendW : List Owner → Nat
  | [] => 0
  | o :: os => (if !o.moroso && o.asiste then o.peso else 0) + attendW os

def yesW : List Owner → Nat
  | [] => 0
  | o :: os => (if !o.moroso && o.asiste && o.si then o.peso else 0) + yesW os

theorem total_eq (us : List Owner) : totalW us = morosoW us + eligibleW us := by
  induction us with
  | nil => rfl
  | cons o os ih =>
    simp only [totalW, morosoW, eligibleW]
    cases o.moroso <;> simp <;> omega

theorem yes_le_attend (us : List Owner) : yesW us ≤ attendW us := by
  induction us with
  | nil => exact Nat.le_refl _
  | cons o os ih =>
    simp only [yesW, attendW]
    cases o.moroso <;> cases o.asiste <;> cases o.si <;> simp <;> omega

theorem attend_le_eligible (us : List Owner) : attendW us ≤ eligibleW us := by
  induction us with
  | nil => exact Nat.le_refl _
  | cons o os ih =>
    simp only [attendW, eligibleW]
    cases o.moroso <;> cases o.asiste <;> simp <;> omega

/-- Same building and same delinquents, but every owner attends and votes yes. -/
def unanime (us : List Owner) : List Owner :=
  us.map fun o => { o with asiste := true, si := true }

theorem yesW_unanime (us : List Owner) : yesW (unanime us) = eligibleW us := by
  induction us with
  | nil => rfl
  | cons o os ih =>
    simp only [unanime, List.map_cons, yesW, eligibleW] at *
    cases o.moroso <;> simp [ih]

/-! ## 6. Delinquency lock: suspended votes that stay in the denominator -/

/-- **Delinquency lock.** If a resolution needs `t`% of the *total* and more than `100 - t`% of
    the total is suspended for delinquency, no vote can pass it. -/
theorem delinquency_lock (t : Nat) (ht : t ≤ 100) (us : List Owner)
    (h : (100 - t) * totalW us < 100 * morosoW us) :
    (pct t).cumple (yesW us) (totalW us) = false := by
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_false_iff_not]
  have h1 := total_eq us
  have h2 := Nat.le_trans (yes_le_attend us) (attend_le_eligible us)
  have h3 : t * totalW us ≤ 100 * totalW us := Nat.mul_le_mul_right _ ht
  rw [Nat.sub_mul] at h
  generalize t * totalW us = x at *
  omega

/-- The lock is exact: with every paid-up owner present and in favor, the resolution passes if and
    only if delinquency is at most `100 - t`%. -/
theorem delinquency_lock_iff (t : Nat) (ht : t ≤ 100) (us : List Owner) :
    (pct t).cumple (yesW (unanime us)) (totalW us) = true ↔
      100 * morosoW us ≤ (100 - t) * totalW us := by
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_true_eq, yesW_unanime]
  have h1 := total_eq us
  have h3 : t * totalW us ≤ 100 * totalW us := Nat.mul_le_mul_right _ ht
  rw [Nat.sub_mul]
  generalize t * totalW us = x at *
  omega

/-- A matter decided by `umbral`% of the total, in a state that suspends delinquents' votes
    without exempting that matter and without rescaling the denominator. -/
structure Candado where
  estado : Estado
  umbral : Nat
  deriving Repr, DecidableEq

/-- Reading used: the text fixes the percentage over the *total* (of value or of condóminos) and
    the suspension clause removes the vote and, at most, the quorum count. -/
def candados : List Candado := [
  -- Bylaw amendment: art. 55 "setenta y cinco por ciento del valor total"; suspension art. 38
  ⟨.bajaCalifornia, 75⟩,
  -- Forced sale of a breaching owner's unit: art. 19 "setenta y cinco por ciento de votos de la
  -- totalidad de los condóminos" (art. 26 defines the base); suspension art. 30
  ⟨.guanajuato, 75⟩,
  -- Deed and bylaw amendment: art. 11 "75% del valor total"; suspension art. 30
  ⟨.nayarit, 75⟩,
  -- Forced sale: art. 44 "75% del indiviso del Condominio"; suspension art. 32
  ⟨.quintanaRoo, 75⟩,
  -- Bylaw amendment: art. 45 "setenta y cinco por ciento del valor total"; suspension art. 36
  ⟨.tamaulipas, 75⟩,
  -- Bylaw amendment: art. 10 "cincuenta por ciento del Proindiviso total"; art. 34 exempts deed
  -- amendment, extinction and common-property dominion, but not the bylaws
  ⟨.nuevoLeon, 50⟩,
  -- Bylaw amendment: art. 52 "51% del valor del indiviso"; art. 34's exemptions (deed,
  -- extinction, dominion) omit the bylaws
  ⟨.cdmx, 51⟩,
  -- New works: art. 30 "51 % del valor total"; suspension art. 37
  ⟨.hidalgo, 51⟩,
  -- Bylaw amendment: art. 52; same omission in art. 34
  ⟨.oaxaca, 51⟩,
  -- Bylaw amendment: art. 50; same omission in art. 31
  ⟨.sonora, 51⟩,
  -- Bylaw amendment: art. 40 "51 % del valor del indiviso"; suspension art. 49
  ⟨.tabasco, 51⟩,
  -- Bylaw amendment: art. 50 "51% de los Condóminos"; same omission in art. 46
  ⟨.tlaxcala, 51⟩
]

/-- In each of these 12 states, once delinquency exceeds the critical share `100 - umbral`, the
    listed matter is locked for every building and every vote. The critical share is 25% in five
    states, 50% in Nuevo León and 49% in the other six. -/
theorem delinquency_lock_by_state :
    (∀ c ∈ candados, ∀ us : List Owner,
      (100 - c.umbral) * totalW us < 100 * morosoW us →
        (pct c.umbral).cumple (yesW us) (totalW us) = false) ∧
    candados.length = 12 ∧
    (candados.filter fun c => 100 - c.umbral == 25).map (·.estado)
      = [.bajaCalifornia, .guanajuato, .nayarit, .quintanaRoo, .tamaulipas] ∧
    (candados.filter fun c => 100 - c.umbral == 50).map (·.estado) = [.nuevoLeon] ∧
    (candados.filter fun c => 100 - c.umbral == 49).map (·.estado)
      = [.cdmx, .hidalgo, .oaxaca, .sonora, .tabasco, .tlaxcala] := by
  refine ⟨?_, by decide +kernel, by decide +kernel, by decide +kernel, by decide +kernel⟩
  intro c hc us h
  have hall : ∀ c ∈ candados, c.umbral ≤ 100 := by decide +kernel
  exact delinquency_lock c.umbral (hall c hc) us h

/-- **Enforcement paradox** (Guanajuato arts. 19, 26 and 30; Quintana Roo arts. 32 and 44). The
    forced sale against a breaching owner needs 75% of the total, so with 26% of the building
    delinquent it fails even if every paid-up owner votes for it; with 25% it can pass. Reading
    used: the forced sale of one unit is outside Guanajuato's exemption for assemblies called to
    "afectar el dominio del inmueble", under which delinquents do vote. -/
theorem forced_sale_enforcement_paradox :
    (pct 75).cumple (yesW [⟨26, true, true, false⟩, ⟨74, false, true, true⟩]) 100 = false ∧
    (pct 75).cumple (yesW [⟨25, true, true, false⟩, ⟨75, false, true, true⟩]) 100 = true := by
  decide +kernel

/-- **Rescaling removes the lock.** Chiapas art. 82 ("los porcentajes de votación... se reajustaran
    con los condóminos restantes que estén al corriente") and San Luis Potosí art. 70 ("para el
    quórum y la votación no serán considerados los condóminos suspendidos") drop delinquents from
    the denominator, so unanimity of paid-up owners always passes. -/
theorem rescaled_base_never_locks (t : Nat) (ht : t ≤ 100) (us : List Owner) :
    (pct t).cumple (yesW (unanime us)) (eligibleW us) = true := by
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_true_eq, yesW_unanime]
  exact Nat.mul_le_mul_right _ ht

/-- The price of rescaling is concentration. Chiapas, 100 units with 60 delinquent: on second call
    (simple majority of 40) 21 attend and 11 votes bind all 100. -/
theorem chiapas_rescaled_concentration :
    (Cuorum.fijo (masDe 50)).instala 21 40 = true ∧ 21 < 2 * 11 ∧
    (Cuorum.fijo (masDe 50)).instala 20 40 = false := by
  decide

/-! ### Nuevo León: delinquents who vote but are not counted as present

Art. 34 lets delinquents vote on deed amendments, while its last paragraph leaves them out of "el
quórum de instalación". Art. 30 fixes that quorum at 51% at every call; art. 12 asks 65% of the
total. `T` is the total share and `M` the delinquent share. -/

/-- If the 51% runs over the whole Proindiviso, then with more than 49% delinquent the assembly
    cannot install although every owner is present and in favor. If it runs over the paid-up
    share only, the same meeting installs. -/
theorem nl_vote_without_quorum_paradox (T M : Nat) (hM : M ≤ T) (h : 49 * T < 100 * M) :
    (pct 65).cumple T T = true ∧
    (pct 51).cumple (T - M) T = false ∧
    (pct 51).cumple (T - M) (T - M) = true := by
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_true_eq,
    decide_eq_false_iff_not]
  omega

/-- Delinquents holding more than 35% veto any deed amendment, though uncounted for quorum. -/
theorem nl_delinquents_hold_deed_veto (T M y : Nat) (hy : y + M ≤ T) (h : 35 * T < 100 * M) :
    (pct 65).cumple y T = false := by
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_false_iff_not]
  omega

/-! ## 7. Dominant-owner brakes -/

/-- Ownership share that activates an extra approval requirement when one owner holds it. -/
structure Freno where
  estado : Estado
  gatillo : Piso
  deriving Repr, DecidableEq

/-- 22 states. No such clause was found for Estado de México, Jalisco, Puebla, San Luis Potosí or
    Yucatán. Durango (art. 27) and Veracruz (art. 47) have clauses of another kind (developers;
    commercial complexes) and are left out. -/
def frenos : List Freno := [
  ⟨.guerrero, masDe 10⟩,          -- art. 44: "más del diez por ciento" (non-constituent owner)
  ⟨.quintanaRoo, pct 20⟩,         -- art. 28: "el 20% o más del proindiviso"
  ⟨.nuevoLeon, pct 30⟩,           -- art. 29: "el treinta por ciento o más del Proindiviso"
  ⟨.michoacan, masDe 48⟩,         -- art. 32: "más del 48%" (special-majority matters)
  ⟨.colima, pct 50⟩,              -- art. 20: "cuando menos el 50% de los votos"
  ⟨.bajaCalifornia, masDe 50⟩,    -- art. 35
  ⟨.bajaCaliforniaSur, masDe 50⟩, -- art. 32
  ⟨.campeche, masDe 50⟩,          -- art. 91
  ⟨.cdmx, masDe 50⟩,              -- art. 31
  ⟨.chiapas, masDe 50⟩,           -- art. 54
  ⟨.chihuahua, masDe 50⟩,         -- Civil Code art. 964 (counterweight: 25% of the rest)
  ⟨.coahuila, masDe 50⟩,          -- art. 24o
  ⟨.guanajuato, masDe 50⟩,        -- art. 24 (counterweight: majority by headcount)
  ⟨.hidalgo, masDe 50⟩,           -- art. 34
  ⟨.morelos, masDe 50⟩,           -- art. 30
  ⟨.nayarit, masDe 50⟩,           -- art. 27
  ⟨.oaxaca, masDe 50⟩,            -- art. 31
  ⟨.sinaloa, masDe 50⟩,           -- art. 25
  ⟨.sonora, masDe 50⟩,            -- art. 25 (counterweight: majority by headcount)
  ⟨.tabasco, masDe 50⟩,           -- art. 29
  ⟨.tamaulipas, masDe 50⟩,        -- art. 32
  ⟨.tlaxcala, masDe 50⟩           -- art. 42
]

def frenosActivos (d : Nat) : List Estado :=
  (frenos.filter fun f => f.gatillo.cumple d 100).map (·.estado)

/-- Brakes active for an owner of `d`% of the building: none at 10%, one at 11%, three at 30%,
    four at 49%, five at exactly 50%, all 22 at 51%. -/
theorem dominance_brake_divergence :
    frenosActivos 10 = [] ∧
    frenosActivos 11 = [.guerrero] ∧
    frenosActivos 20 = [.guerrero, .quintanaRoo] ∧
    frenosActivos 30 = [.guerrero, .quintanaRoo, .nuevoLeon] ∧
    frenosActivos 49 = [.guerrero, .quintanaRoo, .nuevoLeon, .michoacan] ∧
    frenosActivos 50 = [.guerrero, .quintanaRoo, .nuevoLeon, .michoacan, .colima] ∧
    (frenosActivos 51).length = 22 := by
  decide +kernel

/-- "Half of the remaining votes" turns a simple majority into more than 75% of the building: an
    owner of share `d > T/2` plus `r` votes with `2r ≥ T - d` exceed three quarters of `T`. -/
theorem dominance_brake_effective_75 (T d r : Nat) (hd : T < 2 * d) (hdT : d ≤ T)
    (hr : T - d ≤ 2 * r) : 3 * T < 4 * (d + r) := by
  omega

/-- Chihuahua's counterweight (25% of the rest) yields an effective 62.5%. -/
theorem chihuahua_brake_effective_62_5 (T d r : Nat) (hd : T < 2 * d) (hdT : d ≤ T)
    (hr : T - d ≤ 4 * r) : 5 * T < 8 * (d + r) := by
  omega

/-- **Minority veto.** Opponents with more than half of the remainder block every resolution. The
    veto bloc `(T - d)/2` shrinks as the dominant owner grows. -/
theorem minority_veto (T d r n : Nat) (hsum : d + r + n ≤ T) (hn : T - d < 2 * n) :
    ¬ T - d ≤ 2 * r := by
  omega

/-- 2 units of 100 veto an owner of 98; against an owner of 51 the veto takes 25. -/
theorem minority_veto_two_percent :
    (100 - 98 < 2 * 2) ∧ ¬ (100 - 98 < 2 * 1) ∧ (100 - 51 < 2 * 25) ∧ ¬ (100 - 51 < 2 * 24) := by
  decide

/-! ### Attendance cliff (8 states)

Near-identical text in Baja California art. 35, CDMX art. 31, Chiapas art. 54, Hidalgo art. 34,
Nayarit art. 27, Oaxaca art. 31, Tabasco art. 29 and Tlaxcala art. 42: an owner with more than 50%
needs "la mitad de los votos restantes"; but "de no asistir cuando menos el 75% del valor total"
there is a second call where agreements need "cuando menos el 75% de los votos de los asistentes".
Reading used: at 75% attendance or more the first rule applies; below 75%, the second. -/

/-- `d` dominant share (votes yes), `r` yes among the rest, `a` total attendance including `d`. -/
def apruebaDominante (T d r a : Nat) : Bool :=
  if 3 * T ≤ 4 * a then decide (T - d ≤ 2 * r) else decide (3 * a ≤ 4 * (d + r))

/-- An owner with 56.25% or more wins alone whenever attendance stays under 75%, and never wins
    alone once it reaches 75%: the minority's veto exists only if it shows up. -/
theorem attendance_cliff (T d a : Nat) (hd : 9 * T ≤ 16 * d) (hdT : d < T) :
    (4 * a < 3 * T → apruebaDominante T d 0 a = true) ∧
    (3 * T ≤ 4 * a → apruebaDominante T d 0 a = false) := by
  constructor
  · intro h
    have : ¬ 3 * T ≤ 4 * a := by omega
    simp only [apruebaDominante, this, ite_false, decide_eq_true_eq]
    omega
  · intro h
    simp only [apruebaDominante, h, ite_true, decide_eq_false_iff_not]
    omega

/-- **Non-monotonicity.** Owner of 60 of 100. With 74 present and only that owner in favor, it
    passes. With 75 present and *all* 75 in favor, it fails, because 15 votes are not half of the
    remaining 40. -/
theorem attendance_cliff_not_monotone :
    apruebaDominante 100 60 0 74 = true ∧ apruebaDominante 100 60 15 75 = false := by
  decide

/-- Baja California Sur states two different brakes for an owner above 50%: art. 32 asks half of
    the remaining share; art. 32 Bis asks for a notary at a simple majority. An owner of 60 with
    nobody else in favor passes under 32 Bis and fails under 32. -/
theorem bcs_art32_vs_32bis_conflict :
    decide (100 - 60 ≤ 2 * 0) = false ∧ decide (100 < 2 * 60) = true := by
  decide

/-- **One building, opposite outcomes.** Two owners, 99 equal units and 1 unit, both present; the first
    votes yes and the second no. -/
def edificio99a1 : Estado → Option Bool
  | .edomex => some (decide (2 < 2 * 1))          -- art. 28: housing, "un solo voto" per owner
  | .sanLuisPotosi => some (decide (100 < 2 * 99)) -- arts. 65 and 68: per unit, no brake
  | .yucatan => some (decide (100 < 2 * 99))      -- art. 34: by share, no brake
  | .cdmx => some (apruebaDominante 100 99 0 100) -- art. 31: half of the remaining votes
  | .chihuahua => some (decide (100 - 99 ≤ 4 * 0)) -- Civil Code art. 964: 25% of the rest
  | .guanajuato => some (decide (2 < 2 * 1))      -- art. 24: majority by headcount as well
  | _ => none

/-- The 99-unit owner prevails in San Luis Potosí and Yucatán, and is blocked in Estado de México,
    CDMX, Chihuahua and Guanajuato. -/
theorem same_building_different_outcomes :
    (todosLosEstados.filter fun e => edificio99a1 e == some true)
      = [.sanLuisPotosi, .yucatan] ∧
    (todosLosEstados.filter fun e => edificio99a1 e == some false)
      = [.chihuahua, .cdmx, .edomex, .guanajuato] := by
  decide +kernel

/-! ## 8. Amending the deed or bylaws -/

/-- A threshold over the total carries a hidden quorum: if `t`% of the total must vote yes, at
    least `t`% must be present, so the third-call relaxation is useless for it. -/
theorem absolute_threshold_hidden_quorum (t a y T : Nat) (hya : y ≤ a)
    (h : (pct t).cumple y T = true) : (pct t).cumple a T = true := by
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_true_eq] at *
  exact Nat.le_trans h (Nat.mul_le_mul_left 100 hya)

/-- Thresholds over *those present*. Durango art. 13: "dos terceras partes de votos de la totalidad
    de los integrantes presentes". Guerrero art. 11: 75% of the units "representadas válidamente en
    la Asamblea". -/
def enmiendaPorPresentes : Estado → Option Piso
  | .durango => some ⟨2, 3, false⟩
  | .guerrero => some (pct 75)
  | _ => none

/-- **One-person amendment.** In Durango (arts. 13, 27) and Guerrero (arts. 11, 46), on third call
    and on the statutory default, a lone attendee of any weight meets the amendment threshold;
    the same vote fails a 75%-of-total rule whenever it holds less than 75%. -/
theorem one_person_can_amend (e : Estado) (p : Piso) (he : enmiendaPorPresentes e = some p)
    (w T : Nat) (hw : 0 < w) (hT : 100 * w < 75 * T) :
    Cuorum.asistentes.instala w T = true ∧ p.cumple w w = true ∧
    (pct 75).cumple w T = false := by
  refine ⟨by simp [Cuorum.instala, hw], ?_, ?_⟩
  · cases e <;> simp only [enmiendaPorPresentes, Option.some.injEq, reduceCtorEq] at he <;>
      subst he <;> simp [Piso.cumple] <;> omega
  · simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_false_iff_not]; omega

/-- San Luis Potosí sends amendments to the general assembly (art. 16) under a simple majority of
    those present (art. 68) with a 25% third-call floor (art. 63): 13 of 100 can amend. -/
theorem slp_amendment_13_percent :
    (Cuorum.fijo (pct 25)).instala 25 100 = true ∧ 25 < 2 * 13 ∧
    (pct 75).cumple 13 100 = false := by
  decide

/-! ## 9. Conflicting thresholds inside a single law -/

/-- Two articles of the same law that set different thresholds for the same decision. -/
structure Antinomia where
  estado : Estado
  bajo : Nat
  alto : Nat
  deriving Repr, DecidableEq

def antinomias : List Antinomia := [
  ⟨.cdmx, 51, 75⟩,     -- bylaw amendment: art. 52 (51%) vs. art. 11 (75%)
  ⟨.chiapas, 51, 75⟩,  -- bylaw amendment: art. 79 vs. art. 12
  ⟨.nayarit, 51, 75⟩,  -- bylaw amendment: art. 40 vs. art. 11
  ⟨.oaxaca, 51, 75⟩,   -- bylaw amendment: art. 52 vs. art. 11
  ⟨.tlaxcala, 51, 75⟩, -- bylaw amendment: art. 50 vs. art. 12
  ⟨.nayarit, 75, 100⟩, -- voluntary extinction: art. 63 (75% of value) vs. art. 13 (unanimity)
  ⟨.tlaxcala, 75, 100⟩ -- voluntary extinction: art. 37 (75% of value) vs. art. 14 (unanimity)
]

/-- For each pair, every vote share in `[bajo, alto)` satisfies one article and violates the other,
    and the interval is never empty. -/
theorem same_law_threshold_conflict :
    (∀ a ∈ antinomias, ∀ y T : Nat, a.bajo * T ≤ 100 * y → 100 * y < a.alto * T →
      (pct a.bajo).cumple y T = true ∧ (pct a.alto).cumple y T = false) ∧
    (∀ a ∈ antinomias, (pct a.bajo).cumple a.bajo 100 = true ∧
      (pct a.alto).cumple a.bajo 100 = false) := by
  refine ⟨?_, by decide +kernel⟩
  intro a _ y T h1 h2
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_true_eq, decide_eq_false_iff_not]
  omega

/-! ## 10. "50% más uno" and odd-sized buildings -/

/-- Estado de México art. 28 and Puebla art. 33 install with "más del cincuenta por ciento" and
    resolve with "el 50% más uno". Read literally (`a ≥ N/2 + 1`) they agree for even `N`; for odd
    `N = 2k+1`, exactly `k+1` owners install an assembly that falls half a person short. -/
theorem fifty_plus_one_odd_gap (k : Nat) :
    (2 * k + 1 < 2 * (k + 1) ∧ ¬ (2 * k + 1) + 2 ≤ 2 * (k + 1)) ∧
    (∀ a : Nat, 2 * k < 2 * a ↔ 2 * k + 2 ≤ 2 * a) := by
  refine ⟨by omega, ?_⟩
  intro a
  omega

/-! ## 11. Voluntary extinction of the regime -/

/-- Express extinction thresholds, for states with one unambiguous figure over the total. Left
    out: Nayarit and Tlaxcala (two conflicting figures, section 9), Guerrero (share of those
    represented, art. 14), Veracruz (single owner of every unit, art. 24), and states whose text
    sets no figure. -/
def extincion : List (Estado × Nat × Nat) := [
  (.nuevoLeon, 65, 100),         -- art. 12
  (.durango, 2, 3),              -- art. 10
  (.tabasco, 2, 3),              -- art. 11
  (.bajaCaliforniaSur, 75, 100), -- art. 15
  (.campeche, 75, 100),          -- art. 74
  (.cdmx, 75, 100),              -- art. 13
  (.chiapas, 75, 100),           -- art. 15
  (.coahuila, 75, 100),          -- art. 7o ("acuerdo unánime de un mínimo del 75%")
  (.colima, 75, 100),            -- art. 6
  (.guanajuato, 75, 100),        -- art. 11
  (.jalisco, 75, 100),           -- Civil Code arts. 1021 and 1023
  (.oaxaca, 75, 100),            -- art. 13
  (.quintanaRoo, 75, 100),       -- art. 13
  (.sonora, 75, 100),            -- art. 11
  (.tamaulipas, 75, 100),        -- art. 14
  (.yucatan, 75, 100),           -- art. 9
  (.michoacan, 1, 1),            -- art. 10: unanimity
  (.puebla, 1, 1),               -- art. 16: unanimity
  (.sinaloa, 1, 1)               -- art. 6o: unanimity
]

def extingue (y : Nat) : List Estado :=
  (extincion.filter fun (_, n, d) => decide (n * 100 ≤ d * y)).map (·.1)

/-- In 100 equal units, 66 votes dissolve the regime only in Nuevo León; 70 add Durango and
    Tabasco; 75 reach 16 of the 19 states; and 99 still fail in Michoacán, Puebla and Sinaloa,
    where a single unit holds out. -/
theorem extinction_divergence :
    extingue 64 = [] ∧
    extingue 66 = [.nuevoLeon] ∧
    extingue 70 = [.nuevoLeon, .durango, .tabasco] ∧
    (extingue 75).length = 16 ∧ (extingue 99).length = 16 ∧ (extingue 100).length = 19 := by
  decide +kernel

/-! ## 12. Proxy caps -/

/-- Owners each physical attendee may represent, per 100 equal units. Percentage caps are
    instantiated at 100 units. The cap is read as counting proxies only, besides the attendee's
    own unit. Other states set no numeric cap or leave it to the bylaws. -/
def topeApoderado : List (Estado × Nat) := [
  (.bajaCalifornia, 2),      -- art. 35
  (.cdmx, 2),                -- art. 31
  (.chiapas, 2),             -- art. 54
  (.hidalgo, 2),             -- art. 34
  (.nayarit, 2),             -- art. 27
  (.oaxaca, 2),              -- art. 31
  (.tamaulipas, 2),          -- art. 32
  (.tlaxcala, 2),            -- art. 42
  (.puebla, 3),              -- art. 33
  (.nuevoLeon, 4),           -- art. 29
  (.guerrero, 10),           -- art. 44: "diez por ciento del valor de los indivisos"
  (.quintanaRoo, 20),        -- art. 28: 20% of condóminos
  (.bajaCaliforniaSur, 50),  -- art. 32: 50% of condóminos
  (.guanajuato, 50),         -- art. 24: 50% of condóminos
  (.sonora, 50)              -- art. 25: 50% of condóminos
]

def suma : List Nat → Nat
  | [] => 0
  | x :: xs => x + suma xs

/-- People in the room (each with their own unit plus at most `c` proxies) cannot represent more
    than `(c+1)` units each, so a `q`% quorum of `N` units needs `q·N ≤ 100·(c+1)·people`. -/
theorem proxy_cap_body_count (c q N : Nat) (proxies : List Nat) (hc : ∀ p ∈ proxies, p ≤ c)
    (hq : (pct q).cumple (proxies.length + suma proxies) N = true) :
    q * N ≤ 100 * ((c + 1) * proxies.length) := by
  have hs : proxies.length + suma proxies ≤ (c + 1) * proxies.length := by
    clear hq
    induction proxies with
    | nil => simp [suma]
    | cons p ps ih =>
      have hp := hc p (by simp)
      have hps := ih fun x hx => hc x (by simp [hx])
      simp only [suma, List.length_cons, Nat.mul_add, Nat.mul_one]
      omega
  simp only [Piso.cumple, Bool.false_eq_true, ite_false, decide_eq_true_eq] at hq
  exact Nat.le_trans hq (Nat.mul_le_mul_left 100 hs)

/-- Smallest number of people in the room who can fill a 75-unit quorum of 100. -/
def personasMinimas75 (c : Nat) : Nat := (75 + c) / (c + 1)

/-- For a 75-of-100 quorum: 25 people under a two-proxy cap, but 2 in Baja California Sur,
    Guanajuato and Sonora (first-call floor of 75% in all eleven). -/
theorem proxy_cap_bodies_divergence :
    personasMinimas75 2 = 25 ∧ personasMinimas75 50 = 2 ∧
    ((topeApoderado.filter fun (_, c) => c == 2).length = 8) ∧
    ((topeApoderado.filter fun (_, c) => c == 50).map (·.1)
      = [.bajaCaliforniaSur, .guanajuato, .sonora]) := by
  decide +kernel

/-- **An assembly of one.** Under the 50% caps, a single owner with 50 proxies of 100 equal units
    holds 51: enough for a second call ("más del cincuenta por ciento") and for its majority.
    Under a two-proxy cap that takes 17 people. -/
theorem proxy_one_person_second_call :
    (Cuorum.fijo (masDe 50)).instala (1 + 50) 100 = true ∧ 51 < 2 * 51 ∧
    (Cuorum.fijo (masDe 50)).instala (16 * 3) 100 = false ∧
    (Cuorum.fijo (masDe 50)).instala (17 * 3) 100 = true := by
  decide

/-! ## 13. Fines: UMA and minimum wage

2026 values (centavos) come from `MxLaw.SalarioMinimoCascada`: UMA $117.31, general minimum wage
$315.04 (general zone). `cpeum` art. 123 apartado A fr. VI says the minimum wage "no podrá ser utilizado como
índice, unidad, base, medida o referencia para fines ajenos a su naturaleza". The "literal"
figures below are arithmetic on each text and do not say which unit governs. -/

open MxLaw.SalarioMinimoCascada (uma2026 smgGeneral2026)

inductive Unidad where
  | uma | salarioMinimo
  deriving Repr, DecidableEq

def Unidad.centavos : Unidad → Nat
  | .uma => uma2026
  | .salarioMinimo => smgGeneral2026

/-- Maximum fine for not paying maintenance fees. -/
def multaMora : List (Estado × Unidad × Nat) := [
  (.edomex, .uma, 20),               -- art. 47
  (.puebla, .uma, 20),               -- art. 49
  (.tabasco, .uma, 50),              -- art. 69
  (.cdmx, .uma, 100),                -- art. 87
  (.hidalgo, .uma, 100),             -- art. 81
  (.sonora, .uma, 100),              -- art. 76
  (.tamaulipas, .uma, 100),          -- art. 75
  (.nuevoLeon, .uma, 150),           -- art. 62 (its "cuota" is one daily UMA)
  (.chiapas, .salarioMinimo, 100),   -- art. 122
  (.oaxaca, .salarioMinimo, 100),    -- art. 87
  (.veracruz, .salarioMinimo, 100),  -- art. 67
  (.quintanaRoo, .salarioMinimo, 150) -- art. 67
]

def multaCentavos (u : Unidad) (n : Nat) : Nat := u.centavos * n

/-- Literal 2026 ceilings for the same conduct run from $2,346.20 (Estado de México, Puebla) to
    $47,256.00 (Quintana Roo), more than 20 times as much. Read in UMA, Quintana Roo's 150 units
    equal Nuevo León's $17,596.50. -/
theorem late_fee_fine_extremes :
    (multaMora.all fun (_, u, n) =>
      decide (234620 ≤ multaCentavos u n) && decide (multaCentavos u n ≤ 4725600)) = true ∧
    multaCentavos .uma 20 = 234620 ∧ multaCentavos .salarioMinimo 150 = 4725600 ∧
    20 * 234620 < 4725600 ∧ multaCentavos .uma 150 = 1759650 := by
  decide +kernel

/-- Fines stated in minimum wages are literally more than 2.68 times the same number of UMAs. -/
theorem smg_fine_exceeds_uma (n : Nat) (hn : 0 < n) :
    268 * multaCentavos .uma n < 100 * multaCentavos .salarioMinimo n := by
  simp only [multaCentavos, Unidad.centavos, uma2026, smgGeneral2026, MxLaw.Params.umaDaily2026, MxLaw.Params.smgGeneral2026]
  omega

/-- San Luis Potosí art. 137 sets fines in UMA while art. 139 says fines "se calcularán tomando como
    base el Salario Mínimo General": the 100-unit ceiling is $11,731.00 or $31,504.00. -/
theorem slp_fine_unit_conflict :
    multaCentavos .uma 100 = 1173100 ∧ multaCentavos .salarioMinimo 100 = 3150400 := by
  decide +kernel

/-- San Luis Potosí art. 137: late-payment fine as a percentage of unpaid fees, by days late. -/
def slpMultaPct (dias : Nat) : Nat := if dias < 30 then 0 else if dias ≤ 90 then 50 else 100

/-- Two cliffs: from 0% to 50% at day 30, and doubling to 100% at day 91. -/
theorem slp_late_fee_cliffs :
    slpMultaPct 29 = 0 ∧ slpMultaPct 30 = 50 ∧ slpMultaPct 90 = 50 ∧ slpMultaPct 91 = 100 := by
  decide

end MxLaw.CondominioMexico
