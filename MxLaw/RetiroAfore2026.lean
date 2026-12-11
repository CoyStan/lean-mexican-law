import MxLaw.Params

/-!
# MxLaw.RetiroAfore2026

Formal model of AFORE (Ley 97) retirement thresholds and of the guaranteed pension matrix
(*pensión garantizada*) of the Ley del Seguro Social (LSS), with the 2021–2031 week ramp:

* **LSS Arts. 154, 162** — cesantía en edad avanzada (from age 60) and vejez (age 65), both with
  *"un mínimo de mil cotizaciones semanales"*; below that, withdraw the balance in one payment or
  keep contributing, with in-kind EyM health benefits from 750 weeks.
* **LSS Art. 170** — guaranteed pension for *"sesenta años o más de edad… mil o más semanas"*, by
  the printed table (5 wage rows × 6 ages × 11 week columns = 330 amounts).
* **Transitorio Cuarto, decree DOF `2020-12-16`** (in force `2021-01-01`) — *"serán setecientas
  cincuenta, y se incrementarán anualmente veinticinco semanas hasta alcanzar en el año 2031, las
  establecidas en dichos preceptos"*, with a table of week headers for 2021–2030 over the same
  330 amounts.
* **LSS Arts. 141, 158** — two rules that reuse the table (disability-pension floor; retirement
  before 60 if the annuity is *"superior en más del treinta por ciento de la pensión garantizada"*).
* **LSS Art. 168 fr. IV** — federal *cuota social* table (SM / UMA rows).
* **Transitorios Tercero and Undécimo of the LSS (in force `1997-07-01`)** and **Transitorio
  Segundo inc. c), decree DOF `2024-04-30`** (Fondo de Pensiones para el Bienestar).

## Pinned statutory provenance
- Base repository commit (`radar-normativo-mx`): `46852ba75a7f9726650eefe7ed6dc04ad3d8cfa8`.
- Text: `data/structured-laws/lss/document.json` (SHA-256 `707d24a17c22a65a…`), SCJN edition
  `2026-01-15`; articles above, `decree:25` (DOF 16-dic-2020), `decree:39` (DOF 30-abr-2024).
- Tables: in that text both are only editor's notes (*"VÉASE TABLA EN EL D.O.F. DE 16 DE DICIEMBRE
  DE 2020"*, pages 29 and 33), and in the Cámara de Diputados edition (last reform DOF 15-01-2026,
  `…/lss/official-sources/canonical-post/source.pdf`, SHA-256 `8a28a16e1dce1f8e…`) they are images
  on PDF pages 54 (Art. 170) and 155 (Transitorio Cuarto). The 330 amounts were transcribed by eye
  from those images. `art170_matrix_closed_form` is the check on the transcription: one rounded
  formula reproduces all 330 cells, so a misread digit would break the proof.
- Ley del Seguro Social of 1973, Art. 138 (vejez: 65 years, *"un mínimo de quinientas
  cotizaciones"*): not in the pinned corpus; taken as quoted in the federal court theses
  I.6o.T.104 L (10a.) and I.6o.T.105 L (10a.).

## 2026 inputs (centavos), identical to `MxLaw.PensionesLss2030` / `MxLaw.ImssNomina2026`
- INEGI 2026 daily UMA `11731`; CONASAMI 2026 daily SMG `31504` (General), `44087` (ZLFN).

## Modeling choices
- Matrix amounts are the printed monthly pesos of 2020. The yearly February INPC update is not
  modeled; results compare cells of the same table, which that update scales together.
- Weeks and completed years of age between two printed headers take the lower header.
- The week requirement is that of the calendar year in which the pension starts (*"Año"* in the
  Transitorio Cuarto table). `minWeeks` is meaningful only for years `≥ 2021`.
- The wage for the row is the career-average SBC, INPC-updated, not the last wage.
- UMA wage rows are read as `1.99` = below 2 UMA, `2.99` = below 3 UMA, and so on.
- Not modeled: individual account balances and returns, *conservación de derechos*, the
  *"suficiencia del Fondo"* condition and the yearly update of the 2024 complement.

## Disclaimer
Formal arithmetic specification of stated statutory inputs. NOT legal, actuarial, tax or payroll
advice; not a determination of any person's pension right, of which provisions are in force, or of
compliance. Where a text admits two readings, both are stated without choosing one.
-/

namespace MxLaw.RetiroAfore2026

/-! Amounts are `Nat`: wages, the 2024 complement and the cuota social in centavos; matrix cells in
the monthly pesos printed in the 2020 tables. -/

/-- 2026 daily UMA, in centavos: $117.31. -/
def umaDaily2026 : Nat := MxLaw.Params.umaDaily2026

inductive Zone where
  | general
  | zlfn
  deriving Repr, DecidableEq

/-- 2026 daily minimum wage, in centavos: $315.04 General, $440.87 ZLFN. -/
def smg : Zone → Nat
  | .general => MxLaw.Params.smgGeneral2026
  | .zlfn => MxLaw.Params.smgZlfn2026

/-! ## 1. Transitorio Cuarto (DOF 2020-12-16): minimum-weeks ramp 2021–2031 -/

/-- Weeks required in `year` (≥ 2021): 750 plus 25 per year, up to the 1000 of Arts. 154/162/170. -/
def minWeeks (year : Nat) : Nat := min 1000 (750 + 25 * (year - 2021))

/-- In-kind EyM health benefits without pension (Art. 154 ¶4, Art. 162 ¶2). -/
def healthInKindWeeks : Nat := 750

/-- Age and weeks for cesantía (Art. 154) and the guaranteed pension (Art. 170). -/
abbrev pensionEligible (year age weeks : Nat) : Prop :=
  60 ≤ age ∧ minWeeks year ≤ weeks

inductive Outcome where
  /-- Under 60. -/
  | underAge
  /-- Art. 154 ¶3 / 162 ¶2: no pension; withdraw the balance or keep contributing. -/
  | lumpSumOnly
  /-- As `lumpSumOnly`, plus in-kind EyM health benefits. -/
  | lumpSumPlusHealthInKind
  | pension
  deriving Repr, DecidableEq

def outcome (year age weeks : Nat) : Outcome :=
  if age < 60 then .underAge
  else if minWeeks year ≤ weeks then .pension
  else if healthInKindWeeks ≤ weeks then .lumpSumPlusHealthInKind
  else .lumpSumOnly

/-- Theorem 1 (ramp): 750 weeks in 2021, 875 in 2026, 900 in 2027, 975 in 2030, 1000 in 2031;
    exactly +25 per year until 2031, constant at 1000 afterwards, never decreasing. -/
theorem transitorio_cuarto_ramp_2021_2031 :
    (minWeeks 2021 = 750 ∧ minWeeks 2026 = 875 ∧ minWeeks 2027 = 900 ∧
     minWeeks 2030 = 975 ∧ minWeeks 2031 = 1000) ∧
    (∀ y : Nat, 2021 ≤ y → y < 2031 → minWeeks (y + 1) = minWeeks y + 25) ∧
    (∀ y : Nat, 2031 ≤ y → minWeeks y = 1000) ∧
    (∀ y₁ y₂ : Nat, y₁ ≤ y₂ → minWeeks y₁ ≤ minWeeks y₂) := by
  refine ⟨by decide, ?_, ?_, ?_⟩ <;> intros <;> unfold minWeeks <;> omega

private theorem minWeeks_bounds (y : Nat) : 750 ≤ minWeeks y ∧ minWeeks y ≤ 1000 := by
  unfold minWeeks; omega

private theorem minWeeks_succ {y : Nat} (h1 : 2021 ≤ y) (h2 : y < 2031) :
    minWeeks (y + 1) = minWeeks y + 25 :=
  transitorio_cuarto_ramp_2021_2031.2.1 y h1 h2

/-- Theorem 2 (one-week cliff): in every year and at any age from 60, one week short of the
    requirement is no pension and the requirement is a pension. In 2026 at age 60: 874 weeks is a
    lump sum plus health benefits, 875 is a pension; 749 loses the health benefits too. -/
theorem one_week_cliff :
    (∀ y age : Nat, 60 ≤ age →
      outcome y age (minWeeks y - 1) ≠ .pension ∧ outcome y age (minWeeks y) = .pension) ∧
    outcome 2026 59 875 = .underAge ∧ outcome 2026 60 749 = .lumpSumOnly ∧
    outcome 2026 60 874 = .lumpSumPlusHealthInKind ∧ outcome 2026 60 875 = .pension := by
  refine ⟨?_, by decide⟩
  intro y age hage
  have hpos := (minWeeks_bounds y).1
  constructor
  · simp only [outcome]
    rw [ite_eq_right (by omega), ite_eq_right (by omega)]
    split <;> simp
  · simp only [outcome]
    rw [ite_eq_right (by omega), ite_eq_left (Nat.le_refl _)]

/-- Theorem 3 (1 January trap): a worker one week short in year `y` (2021–2030) who does not reach
    the requirement before 1 January needs exactly 26 more weeks in year `y + 1`, not 1.
    Witness: 874 weeks in 2026, then 875 to 899 in 2027 do not qualify; 900 does. -/
theorem january_first_trap :
    (∀ y age k : Nat, 2021 ≤ y → y < 2031 → 60 ≤ age →
      (pensionEligible (y + 1) age (minWeeks y - 1 + k) ↔ 26 ≤ k)) ∧
    pensionEligible 2026 60 875 ∧ ¬ pensionEligible 2027 60 875 ∧
    ¬ pensionEligible 2027 60 899 ∧ pensionEligible 2027 60 900 := by
  refine ⟨?_, by decide⟩
  intro y age k h1 h2 hage
  have hstep := minWeeks_succ h1 h2
  have hpos := (minWeeks_bounds y).1
  constructor
  · intro ⟨_, h⟩; omega
  · intro hk; exact ⟨hage, by omega⟩

/-- Theorem 4 (health-without-pension band): the weeks that give in-kind health benefits but no
    pension span `25 · (year − 2021)` weeks: none in 2021, 125 in 2026, 250 from 2031. -/
theorem health_only_band_width :
    (∀ y : Nat, 2021 ≤ y → y ≤ 2031 → minWeeks y - healthInKindWeeks = 25 * (y - 2021)) ∧
    (∀ y age w : Nat, 60 ≤ age →
      (outcome y age w = .lumpSumPlusHealthInKind ↔ 750 ≤ w ∧ w < minWeeks y)) ∧
    minWeeks 2026 - healthInKindWeeks = 125 ∧ minWeeks 2031 - healthInKindWeeks = 250 := by
  refine ⟨?_, ?_, by decide⟩
  · intro y h1 h2
    unfold minWeeks healthInKindWeeks
    omega
  · intro y age w hage
    have hk : healthInKindWeeks = 750 := rfl
    unfold outcome
    rw [ite_eq_right (by omega)]
    by_cases h1 : minWeeks y ≤ w
    · rw [ite_eq_left h1]; simp; omega
    · rw [ite_eq_right h1]
      by_cases h2 : healthInKindWeeks ≤ w
      · rw [ite_eq_left h2]; simp; omega
      · rw [ite_eq_right h2]; simp; omega

/-! ## 2. Art. 170 / Transitorio Cuarto: the 330-cell guaranteed pension matrix -/

/-- Printed monthly pesos, `[wage row][age 60..65+][week column 0..10]`. The Art. 170 table and
    the Transitorio Cuarto table print the same 330 amounts under different week headers. -/
def matrix : List (List (List Nat)) :=
  [ -- 1 SM a 1.99 UMA
    [ [2622, 2716, 2809, 2903, 2997, 3090, 3184, 3278, 3371, 3465, 3559],
      [2660, 2753, 2847, 2941, 3034, 3128, 3221, 3315, 3409, 3502, 3596],
      [2697, 2791, 2884, 2978, 3072, 3165, 3259, 3353, 3446, 3540, 3634],
      [2734, 2828, 2922, 3015, 3109, 3203, 3296, 3390, 3484, 3577, 3671],
      [2772, 2866, 2959, 3053, 3147, 3240, 3334, 3427, 3521, 3615, 3708],
      [2809, 2903, 2997, 3090, 3184, 3278, 3371, 3465, 3559, 3652, 3746] ],
    -- 2.0 a 2.99 UMA
    [ [3409, 3530, 3652, 3774, 3896, 4017, 4139, 4261, 4383, 4504, 4626],
      [3457, 3579, 3701, 3823, 3944, 4066, 4188, 4310, 4431, 4553, 4675],
      [3506, 3628, 3750, 3871, 3993, 4115, 4237, 4358, 4480, 4602, 4724],
      [3555, 3677, 3798, 3920, 4042, 4164, 4285, 4407, 4529, 4651, 4772],
      [3604, 3725, 3847, 3969, 4091, 4212, 4334, 4456, 4577, 4699, 4821],
      [3652, 3774, 3896, 4017, 4139, 4261, 4383, 4504, 4626, 4748, 4870] ],
    -- 3.0 a 3.99 UMA
    [ [4195, 4345, 4495, 4645, 4795, 4945, 5094, 5244, 5394, 5544, 5694],
      [4255, 4405, 4555, 4705, 4855, 5005, 5154, 5304, 5454, 5604, 5754],
      [4315, 4465, 4615, 4765, 4915, 5064, 5214, 5364, 5514, 5664, 5814],
      [4375, 4525, 4675, 4825, 4975, 5124, 5274, 5424, 5574, 5724, 5874],
      [4435, 4585, 4735, 4885, 5034, 5184, 5334, 5484, 5634, 5784, 5933],
      [4495, 4645, 4795, 4945, 5094, 5244, 5394, 5544, 5694, 5844, 5993] ],
    -- 4.0 a 4.99 UMA
    [ [4982, 5160, 5338, 5516, 5694, 5872, 6050, 6228, 6405, 6583, 6761],
      [5053, 5231, 5409, 5587, 5765, 5943, 6121, 6299, 6477, 6655, 6832],
      [5124, 5302, 5480, 5658, 5836, 6014, 6192, 6370, 6548, 6726, 6904],
      [5196, 5373, 5551, 5729, 5907, 6085, 6263, 6441, 6619, 6797, 6975],
      [5267, 5445, 5623, 5801, 5978, 6156, 6334, 6512, 6690, 6868, 7046],
      [5338, 5516, 5694, 5872, 6050, 6228, 6405, 6583, 6761, 6939, 7117] ],
    -- 5.0 UMA en adelante
    [ [5769, 5975, 6181, 6387, 6593, 6799, 7005, 7211, 7417, 7623, 7829],
      [5851, 6057, 6263, 6469, 6675, 6881, 7087, 7293, 7499, 7705, 7911],
      [5933, 6140, 6346, 6552, 6758, 6964, 7170, 7376, 7582, 7788, 7994],
      [6016, 6222, 6428, 6634, 6840, 7046, 7252, 7458, 7664, 7870, 8076],
      [6098, 6304, 6510, 6716, 6922, 7128, 7334, 7540, 7746, 7953, 8159],
      [6181, 6387, 6593, 6799, 7005, 7211, 7417, 7623, 7829, 8035, 8241] ] ]

def cell (row agePos col : Nat) : Nat :=
  ((matrix.getD row []).getD agePos []).getD col 0

/-- `60, 61, …, 64, 65 o más`. -/
def agePos (age : Nat) : Nat := min 5 (age - 60)

/-- Printed week column: 25-week steps from the year's requirement, last one "o más". -/
def weekCol (year weeks : Nat) : Nat := min 10 ((weeks - minWeeks year) / 25)

/-- Guaranteed pension in the table's 2020 pesos; `none` when age or weeks are short. -/
def pensionGarantizada (year age weeks : Nat) (row : Fin 5) : Option Nat :=
  if pensionEligible year age weeks then some (cell row (agePos age) (weekCol year weeks))
  else none

private theorem pg_some {year age weeks : Nat} {row : Fin 5}
    (ha : 60 ≤ age) (hw : minWeeks year ≤ weeks) :
    pensionGarantizada year age weeks row =
      some (cell row (agePos age) (weekCol year weeks)) := by
  unfold pensionGarantizada; exact ite_eq_left ⟨ha, hw⟩

private theorem pg_none {year age weeks : Nat} {row : Fin 5} (hw : weeks < minWeeks year) :
    pensionGarantizada year age weeks row = none := by
  unfold pensionGarantizada
  exact ite_eq_right (fun h => Nat.not_le_of_lt hw h.2)

private theorem agePos_lt (age : Nat) : agePos age < 6 := by unfold agePos; omega
private theorem weekCol_lt (y w : Nat) : weekCol y w < 11 := by unfold weekCol; omega

/-- Theorem 5 (closed form of all 330 cells): each printed amount is
    `2622.12 × (1 + 0.3·row) × (140 + 5·col + 2·agePos) / 140`, rounded to the peso. Each wage row
    adds 30% of the first; one 25-week column weighs 5 and one year of age weighs 2, so a year of
    age is worth 10 weeks. -/
theorem art170_matrix_closed_form :
    ∀ row : Fin 5, ∀ a : Fin 6, ∀ c : Fin 11,
      cell row a c =
        (262212 * (10 + 3 * row.val) * (140 + 5 * c.val + 2 * a.val) + 70000) / 140000 := by
  decide +kernel

/-- Theorem 6 (headers): the printed Transitorio Cuarto headers `750 + 25·(year − 2021) + 25·col`
    are this model's columns, from `750 … 1000 o más` (2021) and `875 … 1125 o más` (2026) to the
    permanent `1000 … 1250 o más` of Art. 170 (from 2031). -/
theorem week_headers_match :
    (∀ y c : Nat, c ≤ 10 → weekCol y (minWeeks y + 25 * c) = c) ∧
    (∀ y w : Nat, minWeeks y + 250 ≤ w → weekCol y w = 10) ∧
    weekCol 2021 1000 = 10 ∧ weekCol 2026 875 = 0 ∧ weekCol 2026 1000 = 5 ∧
    weekCol 2026 1125 = 10 ∧ weekCol 2031 1000 = 0 ∧ weekCol 2031 1250 = 10 := by
  refine ⟨?_, ?_, by decide⟩ <;> intros <;> unfold weekCol <;> omega

/-- Theorem 7 (2026 one-week cliff in pesos): the 875th week takes the guaranteed pension from
    nothing to between $2,622 (lowest row, age 60) and $6,181 (highest row, 65 or more). -/
theorem cliff_2026_874_vs_875 :
    (∀ age : Nat, ∀ row : Fin 5, pensionGarantizada 2026 age 874 row = none) ∧
    pensionGarantizada 2026 59 875 0 = none ∧
    pensionGarantizada 2026 60 875 0 = some 2622 ∧
    pensionGarantizada 2026 65 875 0 = some 2809 ∧
    pensionGarantizada 2026 60 875 4 = some 5769 ∧
    pensionGarantizada 2026 65 875 4 = some 6181 ∧
    pensionGarantizada 2026 60 1125 0 = some 3559 ∧
    pensionGarantizada 2026 65 1125 4 = some 8241 := by
  refine ⟨?_, by decide⟩
  intro age row
  exact pg_none (by decide)

/-- Theorem 8 (dead weeks): inside a 25-week step extra weeks add nothing (up to 24 of them), and
    past `requirement + 250` (1125 weeks in 2026) no further week ever adds anything. -/
theorem dead_weeks :
    (∀ y age w k : Nat, ∀ row : Fin 5, minWeeks y ≤ w → (w - minWeeks y) % 25 + k < 25 →
      pensionGarantizada y age (w + k) row = pensionGarantizada y age w row) ∧
    (∀ age w : Nat, ∀ row : Fin 5, 1125 ≤ w →
      pensionGarantizada 2026 age w row = pensionGarantizada 2026 age 1125 row) ∧
    pensionGarantizada 2026 60 899 0 = some 2622 ∧
    pensionGarantizada 2026 60 900 0 = some 2716 := by
  refine ⟨?_, ?_, by decide⟩
  · intro y age w k row hw hk
    have hcol : weekCol y (w + k) = weekCol y w := by unfold weekCol; omega
    unfold pensionGarantizada pensionEligible
    by_cases ha : 60 ≤ age
    · rw [ite_eq_left ⟨ha, by omega⟩, ite_eq_left ⟨ha, hw⟩, hcol]
    · rw [ite_eq_right (fun h => ha h.1), ite_eq_right (fun h => ha h.1)]
  · intro age w row hw
    have hm : minWeeks 2026 = 875 := by decide
    have hcol : weekCol 2026 w = weekCol 2026 1125 := by unfold weekCol; omega
    unfold pensionGarantizada pensionEligible
    by_cases ha : 60 ≤ age
    · rw [ite_eq_left ⟨ha, by omega⟩, ite_eq_left ⟨ha, by omega⟩, hcol]
    · rw [ite_eq_right (fun h => ha h.1), ite_eq_right (fun h => ha h.1)]

/-- Theorem 9 (age/weeks exchange rate): in every wage row, the amount at 65 equals exactly the
    amount at 60 with 50 more weeks (two columns). -/
theorem five_years_of_age_equal_fifty_weeks :
    ∀ row : Fin 5, ∀ c : Fin 9, cell row 5 c = cell row 0 (c.val + 2) := by
  decide +kernel

/-! ## 3. Waiting while the ramp rises -/

private theorem wait_cells :
    ∀ row : Fin 5, ∀ a : Fin 6, ∀ c : Fin 10,
      cell row (min 5 (a.val + 1)) c + 56 ≤ cell row a (c.val + 1) ∧
      cell row a (c.val + 1) ≤ cell row (min 5 (a.val + 1)) c + 207 := by
  decide +kernel

private theorem age_cells :
    ∀ row : Fin 5, ∀ a : Fin 6, ∀ c : Fin 11,
      cell row a c ≤ cell row (min 5 (a.val + 1)) c := by
  decide +kernel

private theorem agePos_succ {age : Nat} (h : 60 ≤ age) :
    agePos (age + 1) = min 5 (agePos age + 1) := by unfold agePos; omega

/-- Theorem 10 (waiting costs money until 2031): for someone who already qualifies in year
    `y ∈ 2021..2030` and stops contributing, starting the pension one year later, one year older:
    (a) with fewer than 25 spare weeks, loses the pension altogether;
    (b) with 25 to 274 spare weeks, lowers it by $56 to $207 a month, at any age and wage row;
    (c) adding 25 weeks during that year is enough never to end up lower. -/
theorem waiting_penalty_during_ramp :
    ∀ y age w : Nat, ∀ row : Fin 5, 2021 ≤ y → y < 2031 → 60 ≤ age → minWeeks y ≤ w →
      (w < minWeeks y + 25 → pensionGarantizada (y + 1) (age + 1) w row = none) ∧
      (minWeeks y + 25 ≤ w → w < minWeeks y + 275 →
        ∃ now later, pensionGarantizada y age w row = some now ∧
          pensionGarantizada (y + 1) (age + 1) w row = some later ∧
          later + 56 ≤ now ∧ now ≤ later + 207) ∧
      (∃ now later, pensionGarantizada y age w row = some now ∧
          pensionGarantizada (y + 1) (age + 1) (w + 25) row = some later ∧ now ≤ later) := by
  intro y age w row h1 h2 hage hw
  have hstep := minWeeks_succ h1 h2
  refine ⟨fun hlt => pg_none (by omega), ?_, ?_⟩
  · intro hlo hhi
    have hc : weekCol (y + 1) w < 10 := by unfold weekCol; omega
    have hcol : weekCol y w = weekCol (y + 1) w + 1 := by unfold weekCol; omega
    refine ⟨_, _, pg_some hage hw, pg_some (by omega) (by omega), ?_⟩
    rw [hcol, agePos_succ hage]
    exact wait_cells row ⟨agePos age, agePos_lt age⟩ ⟨weekCol (y + 1) w, hc⟩
  · have hcol : weekCol (y + 1) (w + 25) = weekCol y w := by unfold weekCol; omega
    refine ⟨_, _, pg_some hage hw, pg_some (by omega) (by omega), ?_⟩
    rw [hcol, agePos_succ hage]
    exact age_cells row ⟨agePos age, agePos_lt age⟩ ⟨weekCol y w, weekCol_lt y w⟩

private theorem five_year_cells :
    ∀ row : Fin 5, ∀ c : Fin 11,
      (c.val < 8 → cell row 5 c < cell row 0 (min 10 (c.val + 5))) ∧
      (c.val = 8 → cell row 5 c = cell row 0 (min 10 (c.val + 5))) ∧
      (8 < c.val → cell row 0 (min 10 (c.val + 5)) < cell row 5 c) := by
  decide +kernel

/-- Theorem 11 (60 in 2026 versus 65 in 2031, same weeks): in every wage row,
    875–999 weeks: a pension in 2026, none in 2031; 1000–1199: strictly lower in 2031;
    1200–1224: exactly equal; 1225 or more: strictly higher. Witness, lowest row, 1000 weeks:
    $3,090 at 60 in 2026 and $2,809 at 65 in 2031. -/
theorem five_year_wait_2026_vs_2031 :
    (∀ w : Nat, ∀ row : Fin 5, 875 ≤ w → w < 1000 →
      (pensionGarantizada 2026 60 w row).isSome ∧ pensionGarantizada 2031 65 w row = none) ∧
    (∀ w : Nat, ∀ row : Fin 5, 1000 ≤ w →
      ∃ at60 at65, pensionGarantizada 2026 60 w row = some at60 ∧
        pensionGarantizada 2031 65 w row = some at65 ∧
        (w < 1200 → at65 < at60) ∧ (1200 ≤ w → w < 1225 → at65 = at60) ∧
        (1225 ≤ w → at60 < at65)) ∧
    pensionGarantizada 2026 60 1000 0 = some 3090 ∧
    pensionGarantizada 2031 65 1000 0 = some 2809 := by
  have h26 : minWeeks 2026 = 875 := by decide
  have h31 : minWeeks 2031 = 1000 := by decide
  refine ⟨?_, ?_, by decide⟩
  · intro w row hlo hhi
    refine ⟨?_, pg_none (by omega)⟩
    rw [pg_some (by decide) (by omega)]; rfl
  · intro w row hw
    have hcol : weekCol 2026 w = min 10 (weekCol 2031 w + 5) := by
      unfold weekCol; rw [h26, h31]; omega
    have h := five_year_cells row ⟨weekCol 2031 w, weekCol_lt 2031 w⟩
    refine ⟨_, _, pg_some (by decide) (by omega), pg_some (by decide) (by omega), ?_⟩
    rw [hcol]
    refine ⟨fun hlt => h.1 ?_, fun hge hlt => h.2.1 ?_, fun hge => h.2.2 ?_⟩ <;>
      (show _ ; simp only [weekCol, h31]; omega)

/-! ## 4. Wage rows: bracket cliffs, the empty first row and the uncovered band -/

/-- Wage row by UMA multiple alone (first row = everything below 2 UMA). -/
def rowByUma (avgSbc : Nat) : Fin 5 :=
  if avgSbc < 2 * umaDaily2026 then 0
  else if avgSbc < 3 * umaDaily2026 then 1
  else if avgSbc < 4 * umaDaily2026 then 2
  else if avgSbc < 5 * umaDaily2026 then 3
  else 4

/-- Wage row by the printed bounds: the first row starts at `1 SM`, not at zero. -/
def rowAsPrinted (z : Zone) (avgSbc : Nat) : Option (Fin 5) :=
  if avgSbc < 2 * umaDaily2026 then
    if smg z ≤ avgSbc then some 0 else none
  else some (rowByUma avgSbc)

/-- Theorem 12 (one-centavo row cliffs): crossing 2, 3, 4 or 5 UMA of career-average SBC
    ($234.62, $351.93, $469.24, $586.55 a day in 2026) adds $786 to $1,124 a month at once; above
    5 UMA no further wage adds anything. -/
theorem wage_row_cliffs :
    (∀ row : Fin 4, ∀ a : Fin 6, ∀ c : Fin 11,
      cell row a c + 786 ≤ cell (row.val + 1) a c ∧
      cell (row.val + 1) a c ≤ cell row a c + 1124) ∧
    (rowByUma 23461 = 0 ∧ rowByUma 23462 = 1) ∧ (rowByUma 35192 = 1 ∧ rowByUma 35193 = 2) ∧
    (rowByUma 46923 = 2 ∧ rowByUma 46924 = 3) ∧ (rowByUma 58654 = 3 ∧ rowByUma 58655 = 4) ∧
    (∀ s : Nat, 58655 ≤ s → rowByUma s = 4) := by
  refine ⟨by decide +kernel, by decide, by decide, by decide, by decide, ?_⟩
  intro s hs
  have hu : umaDaily2026 = 11731 := rfl
  unfold rowByUma
  rw [ite_eq_right (by omega), ite_eq_right (by omega), ite_eq_right (by omega), ite_eq_right (by omega)]

/-- Theorem 13 (the first row is empty): for any minimum wage and UMA, the printed interval
    `1 SM a 1.99 UMA` has some wage in it exactly when `SM < 2 UMA`. In 2026 both minimum wages
    ($315.04 and $440.87) exceed 2 UMA ($234.62), so no wage falls in that row. -/
theorem art170_first_row_empty_2026 :
    (∀ sm uma : Nat, (∃ s, sm ≤ s ∧ s < 2 * uma) ↔ sm < 2 * uma) ∧
    (2 * umaDaily2026 < smg .general ∧ 2 * umaDaily2026 < smg .zlfn) ∧
    (∀ z : Zone, ∀ s : Nat, rowAsPrinted z s ≠ some 0) := by
  refine ⟨?_, by decide, ?_⟩
  · intro sm uma
    constructor
    · intro ⟨s, h1, h2⟩; omega
    · intro h; exact ⟨sm, Nat.le_refl _, h⟩
  · intro z s
    have hz : 2 * umaDaily2026 < smg z := by cases z <;> decide
    unfold rowAsPrinted
    by_cases h : s < 2 * umaDaily2026
    · rw [ite_eq_left h, ite_eq_right (by omega)]; simp
    · rw [ite_eq_right h]
      simp only [rowByUma]
      rw [ite_eq_right h]
      split <;> (try split) <;> (try split) <;> decide

/-- Theorem 14 (uncovered band): read by its printed bounds, the 2026 table assigns no row to any
    career-average SBC below 2 UMA (up to $234.61 a day), and assigns one to every SBC from
    $234.62. Read by UMA multiples alone, the first kind of wage goes to the first row. -/
theorem art170_uncovered_band_2026 :
    (∀ z : Zone, ∀ s : Nat, rowAsPrinted z s = none ↔ s ≤ 23461) ∧
    (∀ s : Nat, s ≤ 23461 → rowByUma s = 0) := by
  refine ⟨?_, ?_⟩
  · intro z s
    have hz : 2 * umaDaily2026 < smg z := by cases z <;> decide
    have hu : 2 * umaDaily2026 = 23462 := by decide
    unfold rowAsPrinted
    by_cases h : s < 2 * umaDaily2026
    · rw [ite_eq_left h, ite_eq_right (by omega)]; simp; omega
    · rw [ite_eq_right h]; simp; omega
  · intro s hs
    have hu : 2 * umaDaily2026 = 23462 := by decide
    unfold rowByUma
    rw [ite_eq_left (by omega)]

/-- Theorem 15 (one minimum wage, two rows): a career-average SBC of one 2026 minimum wage is in
    the first row by that row's label (`1 SM…`) but, counted in UMA, in the second row (General)
    or the third (ZLFN). At 60 with 875 weeks in 2026: $2,622 by label against $3,409 or $4,195. -/
theorem one_minimum_wage_two_readings_2026 :
    rowByUma (smg .general) = 1 ∧ rowByUma (smg .zlfn) = 2 ∧
    pensionGarantizada 2026 60 875 0 = some 2622 ∧
    pensionGarantizada 2026 60 875 (rowByUma (smg .general)) = some 3409 ∧
    pensionGarantizada 2026 60 875 (rowByUma (smg .zlfn)) = some 4195 ∧
    3409 - 2622 = 787 ∧ 4195 - 2622 = 1573 := by
  decide

/-! ## 5. Other LSS rules computed from the matrix (Arts. 141, 158) -/

/-- Sum of the eleven week columns of a wage row at age 60. -/
def age60RowSum (row : Nat) : Nat :=
  ((List.range 11).map (cell row 0)).foldl (· + ·) 0

/-- Theorem 16 (Art. 141 disability floor): *"promedio de las pensiones garantizadas, que
    corresponda a un salario mínimo y sesenta años de edad"* is $33,994 / 11 = $3,090.36 for the
    row labelled `1 SM`. The same average over the row that contains one 2026 minimum wage in UMA
    is $4,017.36 (General) or $4,944.54 (ZLFN). Centavos truncated. -/
theorem art141_disability_floor :
    age60RowSum 0 = 33994 ∧ age60RowSum 0 * 100 / 11 = 309036 ∧
    age60RowSum (rowByUma (smg .general)) * 100 / 11 = 401736 ∧
    age60RowSum (rowByUma (smg .zlfn)) * 100 / 11 = 494454 := by
  decide

/-- Art. 158 threshold in 2020 centavos: an annuity must exceed 130% of the guaranteed pension at
    60 for the same weeks and wage row. -/
def earlyThreshold (year weeks : Nat) (row : Fin 5) : Option Nat :=
  (pensionGarantizada year 60 weeks row).map (130 * ·)

private theorem age60_cells :
    ∀ row : Fin 5, ∀ c : Fin 11, 2622 ≤ cell row 0 c ∧ cell row 0 c ≤ 7829 := by
  decide +kernel

/-- Theorem 17 (Art. 158 early-retirement band): an annuity from 100% to 130% of the guaranteed
    pension is not enough before 60, while at 60 the pension itself is guaranteed. The band is
    $786.60 to $2,348.70 wide, $2,622.00–$3,408.60 for the lowest row at 875 weeks in 2026. Below
    the year's week requirement the table has no cell, so there is no threshold at all. -/
theorem art158_early_retirement_band :
    (∀ y w : Nat, ∀ row : Fin 5, minWeeks y ≤ w →
      ∃ pg t, pensionGarantizada y 60 w row = some pg ∧ earlyThreshold y w row = some t ∧
        t = 100 * pg + 30 * pg ∧ 78660 ≤ t - 100 * pg ∧ t - 100 * pg ≤ 234870) ∧
    (∀ y w : Nat, ∀ row : Fin 5, earlyThreshold y w row = none ↔ w < minWeeks y) ∧
    earlyThreshold 2026 875 0 = some 340860 := by
  refine ⟨?_, ?_, by decide⟩
  · intro y w row hw
    have hb := age60_cells row ⟨weekCol y w, weekCol_lt y w⟩
    refine ⟨_, 130 * cell row (agePos 60) (weekCol y w), pg_some (Nat.le_refl _) hw, ?_, ?_⟩
    · unfold earlyThreshold; rw [pg_some (Nat.le_refl _) hw]; rfl
    · have h60 : agePos 60 = 0 := by decide
      rw [h60]
      change 2622 ≤ cell row 0 (weekCol y w) ∧ cell row 0 (weekCol y w) ≤ 7829 at hb
      omega
  · intro y w row
    unfold earlyThreshold
    by_cases h : minWeeks y ≤ w
    · rw [pg_some (Nat.le_refl _) h]; simp; omega
    · rw [pg_none (by omega)]; simp; omega

/-! ## 6. Ley 73 / Ley 97: the 1 July 1997 boundary -/

/-- 1 July 1997 as `yyyymmdd` (entry into force of the LSS, Transitorio Primero). -/
def ley97Start : Nat := 19970701

/-- Transitorios Tercero and Undécimo: insured *"inscritos con anterioridad a la fecha de entrada
    en vigor"* may choose the pension rules of the 1973 law. -/
abbrev mayChooseLey73 (enrolled : Nat) : Prop := enrolled < ley97Start

/-- Transitorio Segundo c) (DOF 2024-04-30): complement for those who *"hayan iniciado la
    cotización… a partir del día primero de julio de mil novecientos noventa y siete"*. -/
abbrev complementByDate (firstContribution : Nat) : Prop := ley97Start ≤ firstContribution

/-- Age and weeks for the vejez pension of the 1973 law, Art. 138 (65 years, 500 weeks). -/
abbrev vejezLey73 (age weeks : Nat) : Prop := 65 ≤ age ∧ 500 ≤ weeks

/-- Theorem 18 (one-day boundary): for anyone whose enrolment and first contribution share a date,
    the Ley 73 choice and the 2024 complement are mutually exclusive and cover every date:
    30 June 1997 gives only the first, 1 July 1997 only the second. Since the two rules count
    different events, someone enrolled before the date and first contributing after it meets both. -/
theorem ley73_ley97_one_day_boundary :
    (∀ d : Nat, (mayChooseLey73 d ∨ complementByDate d) ∧
      ¬ (mayChooseLey73 d ∧ complementByDate d)) ∧
    (mayChooseLey73 19970630 ∧ ¬ complementByDate 19970630) ∧
    (¬ mayChooseLey73 19970701 ∧ complementByDate 19970701) ∧
    (∀ enrolled first : Nat, enrolled < ley97Start → ley97Start ≤ first →
      mayChooseLey73 enrolled ∧ complementByDate first) := by
  refine ⟨?_, by decide, by decide, fun _ _ h1 h2 => ⟨h1, h2⟩⟩
  intro d
  unfold mayChooseLey73 complementByDate
  omega

/-- Theorem 19 (week gap at 65): the weeks that meet the 1973 vejez requirement but not the 1997
    one are 500–874 in 2026 (375 weeks) and 500–999 from 2031 (500 weeks). Nobody aged 65 or more
    meets the 1997 requirement without meeting the 1973 one. -/
theorem ley73_ley97_week_gap_at_65 :
    (∀ w : Nat, (vejezLey73 65 w ∧ ¬ pensionEligible 2026 65 w) ↔ (500 ≤ w ∧ w < 875)) ∧
    (∀ y w : Nat, 2031 ≤ y →
      ((vejezLey73 65 w ∧ ¬ pensionEligible y 65 w) ↔ (500 ≤ w ∧ w < 1000))) ∧
    (∀ y age w : Nat, 65 ≤ age → pensionEligible y age w → vejezLey73 age w) ∧
    875 - 500 = 375 ∧ 1000 - 500 = 500 := by
  refine ⟨?_, ?_, ?_, by decide⟩
  · intro w
    have h26 : minWeeks 2026 = 875 := by decide
    simp only [vejezLey73, pensionEligible, h26]
    omega
  · intro y w hy
    have h31 := transitorio_cuarto_ramp_2021_2031.2.2.1 y hy
    simp only [vejezLey73, pensionEligible, h31]
    omega
  · intro y age w hage ⟨_, hw⟩
    have := (minWeeks_bounds y).1
    exact ⟨hage, by omega⟩

/-! ## 7. Transitorio Segundo c), DOF 2024-04-30 (Fondo de Pensiones para el Bienestar) -/

/-- Printed 2024 cap: $16,777.68 a month. -/
def bienestarCap2024 : Nat := 1677768

/-- Monthly pension plus complement: from 65, a pension up to the cap is raised to the last salary,
    up to the cap. Assumes the 1997 date condition is met and the Fund suffices. -/
def withComplement (cap age lastSalary pension : Nat) : Nat :=
  if 65 ≤ age ∧ pension ≤ cap then max pension (min lastSalary cap) else pension

/-- Theorem 20 (the complement erases the matrix): from 65, every pension up to
    `min(last salary, cap)` ends at that same total, so two workers with the same last salary and
    different weeks or career averages (any two cells of the matrix below it) are paid the same.
    At 64 nothing is added: turning 65 adds exactly `min(last salary, cap) − pension`. -/
theorem bienestar_complement_flattens_matrix :
    (∀ cap age sal p : Nat, 65 ≤ age → p ≤ min sal cap →
      withComplement cap age sal p = min sal cap) ∧
    (∀ cap age sal : Nat, ∀ r₁ r₂ : Fin 5, ∀ c₁ c₂ : Fin 11, 65 ≤ age →
      100 * cell r₁ 5 c₁ ≤ min sal cap → 100 * cell r₂ 5 c₂ ≤ min sal cap →
      withComplement cap age sal (100 * cell r₁ 5 c₁) =
        withComplement cap age sal (100 * cell r₂ 5 c₂)) ∧
    (∀ cap sal p : Nat, p ≤ min sal cap →
      withComplement cap 65 sal p = withComplement cap 64 sal p + (min sal cap - p)) ∧
    (∀ cap age sal p : Nat, p ≤ withComplement cap age sal p) := by
  have key : ∀ cap age sal p : Nat, 65 ≤ age → p ≤ min sal cap →
      withComplement cap age sal p = min sal cap := by
    intro cap age sal p ha hp
    unfold withComplement
    rw [ite_eq_left ⟨ha, Nat.le_trans hp (Nat.min_le_right _ _)⟩]
    exact Nat.max_eq_right hp
  refine ⟨key, ?_, ?_, ?_⟩
  · intro cap age sal r₁ r₂ c₁ c₂ ha h1 h2
    rw [key _ _ _ _ ha h1, key _ _ _ _ ha h2]
  · intro cap sal p hp
    rw [key _ _ _ _ (Nat.le_refl _) hp]
    have h64 : withComplement cap 64 sal p = p := by
      unfold withComplement
      exact ite_eq_right (fun h => absurd h.1 (by decide))
    rw [h64]; omega
  · intro cap age sal p
    unfold withComplement
    split
    · exact Nat.le_max_left _ _
    · exact Nat.le_refl _

/-- Theorem 21 (complement cap): with the printed $16,777.68, a last salary up to the cap is fully
    replaced and a higher one is replaced only up to the cap; a pension above the cap gets nothing. -/
theorem bienestar_cap_2024 :
    (∀ sal p : Nat, p ≤ sal → sal ≤ bienestarCap2024 →
      withComplement bienestarCap2024 65 sal p = sal) ∧
    (∀ sal p : Nat, p ≤ bienestarCap2024 → bienestarCap2024 ≤ sal →
      withComplement bienestarCap2024 65 sal p = bienestarCap2024) ∧
    (∀ age sal p : Nat, bienestarCap2024 < p → withComplement bienestarCap2024 age sal p = p) := by
  refine ⟨?_, ?_, ?_⟩
  · intro sal p h1 h2
    rw [bienestar_complement_flattens_matrix.1 _ _ _ _ (Nat.le_refl _)
      (Nat.le_min.2 ⟨h1, Nat.le_trans h1 h2⟩)]
    exact Nat.min_eq_left h2
  · intro sal p h1 h2
    rw [bienestar_complement_flattens_matrix.1 _ _ _ _ (Nat.le_refl _)
      (Nat.le_min.2 ⟨Nat.le_trans h1 h2, h1⟩)]
    exact Nat.min_eq_right h2
  · intro age sal p h
    unfold withComplement
    exact ite_eq_right (fun hc => Nat.not_le_of_lt h hc.2)

/-! ## 8. Art. 168 fr. IV: the federal cuota social table -/

/-- Daily *cuota social* (printed base amounts, before the quarterly INPC update):
    `1.00 SM` $10.75; up to 1.50 UMA $10.00; 2.00 $9.25; 2.50 $8.50; 3.00 $7.75; 3.50 $7.00;
    4.00 $6.25; nothing above. -/
def cuotaSocial (z : Zone) (sbc : Nat) : Nat :=
  if sbc ≤ smg z then 1075
  else if 100 * sbc ≤ 150 * umaDaily2026 then 1000
  else if 100 * sbc ≤ 200 * umaDaily2026 then 925
  else if 100 * sbc ≤ 250 * umaDaily2026 then 850
  else if 100 * sbc ≤ 300 * umaDaily2026 then 775
  else if 100 * sbc ≤ 350 * umaDaily2026 then 700
  else if 100 * sbc ≤ 400 * umaDaily2026 then 625
  else 0

/-- Theorem 22 (dead cuota social rows): in 2026 three of the seven rows ($10.00, $9.25, $8.50) are
    never paid in the General zone, and five ($10.00 to $7.00) are never paid in the ZLFN. One
    centavo of SBC above the minimum wage drops the daily deposit from $10.75 to $7.75 (General)
    or $6.25 (ZLFN). -/
theorem cuota_social_dead_rows_2026 :
    (∀ s : Nat, cuotaSocial .general s = 1075 ∨ cuotaSocial .general s ≤ 775) ∧
    (∀ s : Nat, cuotaSocial .zlfn s = 1075 ∨ cuotaSocial .zlfn s ≤ 625) ∧
    (cuotaSocial .general 31504 = 1075 ∧ cuotaSocial .general 31505 = 775) ∧
    (cuotaSocial .zlfn 44087 = 1075 ∧ cuotaSocial .zlfn 44088 = 625) := by
  refine ⟨?_, ?_, by decide, by decide⟩
  · intro s
    have hu : umaDaily2026 = 11731 := rfl
    have hz : smg .general = 31504 := rfl
    unfold cuotaSocial
    by_cases h : s ≤ smg .general
    · rw [ite_eq_left h]; exact Or.inl rfl
    · rw [ite_eq_right h, ite_eq_right (by omega), ite_eq_right (by omega), ite_eq_right (by omega)]
      right
      split <;> (try split) <;> (try split) <;> omega
  · intro s
    have hu : umaDaily2026 = 11731 := rfl
    have hz : smg .zlfn = 44087 := rfl
    unfold cuotaSocial
    by_cases h : s ≤ smg .zlfn
    · rw [ite_eq_left h]; exact Or.inl rfl
    · rw [ite_eq_right h, ite_eq_right (by omega), ite_eq_right (by omega), ite_eq_right (by omega), ite_eq_right (by omega),
        ite_eq_right (by omega)]
      right
      split <;> omega

end MxLaw.RetiroAfore2026
