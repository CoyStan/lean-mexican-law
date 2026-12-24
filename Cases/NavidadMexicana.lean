import MxLaw.Basic
import MxLaw.Params
import MxLaw.IsrTarifas
import MxLaw.Gen.L_cpeum
import MxLaw.Gen.L_reforma_laboral
import MxLaw.Gen.L_lisr
import MxLaw.Gen.L_rlisr
import MxLaw.Gen.L_cff
import MxLaw.Gen.L_lamp
import MxLaw.Gen.L_lfpa
import MxLaw.Gen.L_lopjf
import MxLaw.Gen.L_codigo_penal_federal
import MxLaw.Gen.L_ley_federal_para_el_control_de_sustancias_quimicas_susceptibles_de_desvio_para_l
import MxLaw.Gen.L_ley_federal_de_los_trabajadores_al_servicio_del_estado_reglamentaria_del_apartad
import MxLaw.Gen.L_ley_reglamentaria_de_la_fraccion_xiii_bis_del_apartado_b_del_articulo_123_de_la
import MxLaw.Gen.L_ley_federal_de_armas_de_fuego_y_explosivos
import MxLaw.Gen.L_reglamento_ley_federal_armas_fuego_explosivos
import MxLaw.Gen.L_ley_de_premios_estimulos_y_recompensas_civiles
import MxLaw.Gen.L_reglamento_ley_general_desarrollo_forestal_sustentable
import Cases.LiquidacionLaboral

/-!
# Cases.NavidadMexicana

**QUARANTINED TOPICAL CASE STUDY (STRICTLY SEPARATE FROM `MxLaw/` AND `summary.json`).**

What Mexican federal law says about December 24 and 25: holiday pay, the aguinaldo and its tax,
deadlines, fireworks and Christmas trees. The full text of every article cited here, with its SHA-256,
is in `reviews/navidad_mexicana_2026_audit.json`, and `tools/check_evidence_parity.py` derives the
tables and constants below again from those texts.

## Sources
- LFT Arts. 66, 68, 71, 74, 75, 87, 715, 992, 994 and 1002 (`reforma-laboral`, edition `2026-05-14`).
- LISR Arts. 93 and 96 (edition `2026-11-13`), RLISR Art. 174, CPEUM Arts. 26 and 123.
- Lists of non-working days: CFF Art. 12, Ley de Amparo Art. 19, LFPA Arts. 28 and 29, LFCSQ Art. 54
  (chemical substances) and LOPJF Art. 229.
- Aguinaldo of public servants: LFTSE Art. 42 Bis and the law of fraction XIII Bis, Art. 14.
- Fireworks: LFAFE Art. 87 fr. IV and its Reglamento, Art. 88 (DOF `2026-11-20`). Trees: CPF Art. 418.
- UMA and minimum wages of 2026 (`MxLaw.Params`) and January 2027 (`Cases.LiquidacionLaboral`), pinned
  in `reviews/liquidacion_laboral/sources_manifest.json`.

## Three readings that change the result
1. **The minimum-wage shield is LISR Art. 93 fr. I, not Art. 96.** Art. 96, first paragraph, only stops
   the withholding for those who receive "únicamente" one minimum wage in the month. In the month of
   the aguinaldo that condition fails by its own words. Fr. I does exempt the benefits of minimum-wage
   workers up to the legal minimum, and fifteen days is the legal minimum.
2. **Fr. XIV still prints "salario mínimo general".** Reading it as UMA rests on CPEUM Art. 26 B and
   Art. 123 A fr. VI (DOF `2016-01-27`). Both readings are computed.
3. **Overtime on a holiday is added, not multiplied.** Art. 66 pays "un cien por ciento más de lo fijado
   para las horas ordinarias". The model takes the ordinary hour as the base, with or without holiday.

## Limits
- That a list does not print December 24 does not mean that offices are open: general vacations and
  suspensions of work, which the same articles mention, are published apart and are not modelled.
- The fine of LFT Art. 1002 is the residual one. A better aguinaldo agreed in a collective contract
  falls under Art. 1000 (250 to 5000 UMA) and is not modelled.
- The withholding on the aguinaldo is an estimate for someone whose other income of the month is the
  wage alone. It is a provisional payment and not the tax of the year.
- The Sunday premium is modelled for someone who works on a Sunday that is not their weekly rest day.
- This is not legal advice, a compliance ruling or a statement of *vigencia*.

Zero `sorry`, zero `native_decide`, standard Lean axioms only (`propext`, `Classical.choice`,
`Quot.sound`).
-/

namespace Cases.NavidadMexicana

set_option maxRecDepth 100000

open MxLaw
open Cases.LiquidacionLaboral (Fecha Centavos toEpochDay daysInMonth hasActiveArticle)

-- ===========================================================================
-- 1. CORPUS ANCHORING
-- ===========================================================================

/-- Each law with the edition read and the articles cited. -/
def fuentes : List (Law × String × List String) :=
  [ (Gen.L_reforma_laboral.law, "2026-05-14",
      ["66", "68", "71", "74", "75", "87", "715", "992", "994", "1002"])
  , (Gen.L_lisr.law, "2026-11-13", ["93", "96"])
  , (Gen.L_rlisr.law, "2016-05-06", ["174"])
  , (Gen.L_cpeum.law, "2026-10-07", ["26", "123"])
  , (Gen.L_cff.law, "2026-04-09", ["12"])
  , (Gen.L_lamp.law, "2025-10-16", ["19"])
  , (Gen.L_lfpa.law, "2025-11-14", ["28", "29"])
  , (Gen.L_ley_federal_para_el_control_de_sustancias_quimicas_susceptibles_de_desvio_para_l.law,
      "2025-11-14", ["54"])
  , (Gen.L_lopjf.law, "2025-11-28", ["229"])
  , (Gen.L_ley_federal_de_los_trabajadores_al_servicio_del_estado_reglamentaria_del_apartad.law,
      "2026-01-15", ["42-bis"])
  , (Gen.L_ley_reglamentaria_de_la_fraccion_xiii_bis_del_apartado_b_del_articulo_123_de_la.law,
      "2025-11-14", ["14"])
  , (Gen.L_ley_federal_de_armas_de_fuego_y_explosivos.law, "2025-05-29", ["87"])
  , (Gen.L_reglamento_ley_federal_armas_fuego_explosivos.law, "2026-11-20", ["88"])
  , (Gen.L_codigo_penal_federal.law, "2026-11-13", ["418"])
  , (Gen.L_ley_de_premios_estimulos_y_recompensas_civiles.law, "2024-04-01", ["122"])
  , (Gen.L_reglamento_ley_general_desarrollo_forestal_sustentable.law, "2025-11-20",
      ["32", "69", "99"]) ]

/-- Theorem 1: the 16 instruments have the stated editions and each of the 30 cited articles is in
    the pinned text and not repealed. -/
theorem corpus_navidad_verificado :
    fuentes.all (fun (l, edicion, arts) =>
      l.edition == edicion && arts.all (hasActiveArticle l)) = true ∧
    fuentes.length = 16 ∧
    (fuentes.map (fun f => f.2.2.length)).sum = 30 := by
  decide +kernel

-- ===========================================================================
-- 2. LISTED DAYS (LFT ART. 74 AND FIVE LISTS OF NON-WORKING DAYS)
-- ===========================================================================

/-- Day of the week, `0 = Monday` to `6 = Sunday`. -/
def diaSemana (f : Fecha) : Nat := (toEpochDay f + 2) % 7

/-- The dates that an article prints: fixed days `(month, day)`, Mondays `(month, which)` and the day
    of the change of the Federal Executive every six years. -/
structure ListaDeDias where
  fijos : List (Nat × Nat)
  lunes : List (Nat × Nat) := []
  sexenal : Option (Nat × Nat) := none
  deriving Repr, DecidableEq

/-- The six federal articles compared. -/
inductive Ordenamiento where
  | lft74 | cff12 | amparo19 | lfpa28 | lfcsq54 | lopjf229
  deriving Repr, DecidableEq

def Ordenamiento.todos : List Ordenamiento :=
  [.lft74, .cff12, .amparo19, .lfpa28, .lfcsq54, .lopjf229]

/-- What each article prints. The electoral day of LFT Art. 74 fr. IX has no fixed date and is left out. -/
def lista : Ordenamiento → ListaDeDias
  | .lft74 => { fijos := [(1, 1), (5, 1), (9, 16), (12, 25)], lunes := [(2, 1), (3, 3), (11, 3)], sexenal := some (10, 1) }
  | .cff12 => { fijos := [(1, 1), (5, 1), (5, 5), (9, 16), (12, 25)], lunes := [(2, 1), (3, 3), (11, 3)], sexenal := some (12, 1) }
  | .amparo19 => { fijos := [(1, 1), (2, 5), (3, 21), (5, 1), (5, 5), (9, 14), (9, 16), (10, 12), (11, 20), (12, 25)] }
  | .lfpa28 => { fijos := [(1, 1), (2, 5), (3, 21), (5, 1), (5, 5), (9, 1), (9, 16), (11, 20), (12, 25)], sexenal := some (12, 1) }
  | .lfcsq54 => { fijos := [(1, 1), (5, 1), (9, 16), (12, 25)], lunes := [(2, 1), (3, 3), (11, 3)], sexenal := some (12, 1) }
  | .lopjf229 => { fijos := [(1, 1), (2, 5), (3, 21), (5, 1), (9, 14), (9, 16), (11, 20)] }

/-- Whether the article prints the date. The day of the change of the Executive is counted in the
    years `2024 + 6k`. -/
def enLista (o : Ordenamiento) (f : Fecha) : Bool :=
  (lista o).fijos.any (fun d => d.1 == f.month && d.2 == f.day) ||
  (lista o).lunes.any (fun d => d.1 == f.month && (f.day + 6) / 7 == d.2 && diaSemana f == 0) ||
  (lista o).sexenal.any (fun d => d.1 == f.month && d.2 == f.day && f.year % 6 == 2)

/-- Theorem 2: in no year does any of the six articles print December 24. Five print December 25.
    The exception is Art. 229 of the organic law of the federal judiciary, which omits Christmas. -/
theorem nochebuena_en_ninguna_lista_navidad_en_cinco_de_seis (o : Ordenamiento) (y : Nat) :
    enLista o ⟨y, 12, 24⟩ = false ∧
    (enLista o ⟨y, 12, 25⟩ = true ↔ o ≠ .lopjf229) ∧
    (Ordenamiento.todos.filter (fun p => enLista p ⟨y, 12, 25⟩)).length = 5 := by
  refine ⟨?_, ?_, ?_⟩
  · cases o <;> rfl
  · cases o <;> simp [enLista, lista]
  · simp [Ordenamiento.todos, enLista, lista]

/-- A day on which the period does not run: Saturday, Sunday or a listed date. For labour matters LFT
    Art. 715 adds Saturdays and Sundays to the days of Art. 74. -/
def inhabil (o : Ordenamiento) (f : Fecha) : Bool :=
  5 ≤ diaSemana f || enLista o f

def diaSiguiente (f : Fecha) : Fecha :=
  if f.day < daysInMonth f.year f.month then { f with day := f.day + 1 }
  else if f.month < 12 then ⟨f.year, f.month + 1, 1⟩
  else ⟨f.year + 1, 1, 1⟩

/-- First working day from `f` on, looking at no more than `n` days. -/
def primerHabil (o : Ordenamiento) : Nat → Fecha → Option Fecha
  | 0, _ => none
  | n + 1, f => if inhabil o f then primerHabil o n (diaSiguiente f) else some f

/-- Theorem 3: a deadline that falls on Friday, December 25, 2026 moves to Monday the 28th under the
    three articles that print the extension (CFF 12, LFPA 29 and LFCSQ 54). One that falls on Thursday
    the 24th does not move. In general the search never returns a non-working day. -/
theorem vencimiento_navidad_2026_pasa_al_lunes_28 :
    diaSemana ⟨2026, 12, 24⟩ = 3 ∧ diaSemana ⟨2026, 12, 25⟩ = 4 ∧ diaSemana ⟨2026, 12, 28⟩ = 0 ∧
    [Ordenamiento.cff12, .lfpa28, .lfcsq54].all (fun o =>
      primerHabil o 7 ⟨2026, 12, 25⟩ == some ⟨2026, 12, 28⟩ &&
      primerHabil o 7 ⟨2026, 12, 24⟩ == some ⟨2026, 12, 24⟩) = true ∧
    (∀ o n f g, primerHabil o n f = some g → inhabil o g = false) := by
  refine ⟨by decide, by decide, by decide, by decide, ?_⟩
  intro o n
  induction n with
  | zero => intro f g h; simp [primerHabil] at h
  | succ n ih =>
    intro f g h
    unfold primerHabil at h
    split at h
    · exact ih _ _ h
    · rename_i hf
      cases h
      simpa using hf

/-- Theorem 4: the same Friday, December 25, 2026 is a non-working day for the Ley de Amparo and is
    not one in the list of the organic law of the same judiciary. -/
theorem navidad_2026_amparo_y_ley_organica_divergen :
    inhabil .amparo19 ⟨2026, 12, 25⟩ = true ∧
    inhabil .lopjf229 ⟨2026, 12, 25⟩ = false ∧
    primerHabil .amparo19 7 ⟨2026, 12, 25⟩ = some ⟨2026, 12, 28⟩ ∧
    primerHabil .lopjf229 7 ⟨2026, 12, 25⟩ = some ⟨2026, 12, 25⟩ := by
  decide

-- ===========================================================================
-- 3. PAY FOR WORKING ON DECEMBER 24 AND 25 (LFT ARTS. 66, 68, 71, 74, 75)
-- ===========================================================================

/-- Pay for one ordinary shift, in quarters of a daily wage: 4 for the day, 8 more on a mandatory rest
    day (Art. 75, "un salario doble" apart from the wage of the rest day) and 1 more on a Sunday
    (Art. 71, 25%). -/
def cuartosDeSalario (f : Fecha) : Nat :=
  4 + (if enLista .lft74 f then 8 else 0) + (if diaSemana f = 6 then 1 else 0)

/-- Pay for the shift in quarters of a centavo, so that the Sunday premium is exact. -/
def pagoCuartos (salario : Centavos) (f : Fecha) : Nat := salario * cuartosDeSalario f

/-- Theorem 5: in every year Christmas pays 3 daily wages, or 3.25 if it falls on a Sunday, and
    Christmas Eve pays 1, or 1.25 on a Sunday. From 2026 to 2038 the only Christmas on a Sunday is that
    of 2033. -/
theorem navidad_paga_triple_y_nochebuena_sencillo :
    (∀ y, cuartosDeSalario ⟨y, 12, 25⟩ = (if diaSemana ⟨y, 12, 25⟩ = 6 then 13 else 12) ∧
      cuartosDeSalario ⟨y, 12, 24⟩ = (if diaSemana ⟨y, 12, 24⟩ = 6 then 5 else 4)) ∧
    ((List.range 13).map (2026 + ·)).filter (fun y => diaSemana ⟨y, 12, 25⟩ == 6) = [2033] := by
  refine ⟨?_, by decide⟩
  intro y
  have h25 : enLista .lft74 ⟨y, 12, 25⟩ = true := by simp [enLista, lista]
  have h24 : enLista .lft74 ⟨y, 12, 24⟩ = false := rfl
  have c25 : cuartosDeSalario ⟨y, 12, 25⟩ = 12 + (if diaSemana ⟨y, 12, 25⟩ = 6 then 1 else 0) := by
    simp only [cuartosDeSalario, h25]; rfl
  have c24 : cuartosDeSalario ⟨y, 12, 24⟩ = 4 + (if diaSemana ⟨y, 12, 24⟩ = 6 then 1 else 0) := by
    simp only [cuartosDeSalario, h24]; rfl
  rw [c25, c24]
  constructor <;> split <;> rfl

/-- Theorem 6: amounts at the minimum wages of 2026. Christmas Eve pays $315.04 and Christmas $945.12
    ($440.87 and $1,322.61 in the northern border zone). A Christmas on a Sunday would pay $1,023.88
    at the general wage of 2026. -/
theorem pago_navidad_2026_en_pesos :
    pagoCuartos Params.smgGeneral2026 ⟨2026, 12, 24⟩ = 4 * 31504 ∧
    pagoCuartos Params.smgGeneral2026 ⟨2026, 12, 25⟩ = 4 * 94512 ∧
    pagoCuartos Params.smgZlfn2026 ⟨2026, 12, 24⟩ = 4 * 44087 ∧
    pagoCuartos Params.smgZlfn2026 ⟨2026, 12, 25⟩ = 4 * 132261 ∧
    pagoCuartos Params.smgGeneral2026 ⟨2033, 12, 25⟩ = 4 * 102388 := by
  decide

/-- Pay for an 8-hour shift plus `extra` hours at the double rate of Art. 66, in 1/32 of a daily wage:
    a quarter of the wage is 8 units and an hour at double rate is 2/8 of the wage. -/
def treintaidosavosConExtra (f : Fecha) (extra : Nat) : Nat :=
  8 * cuartosDeSalario f + 8 * extra

/-- Theorem 7: with an 8-hour shift, each double-rate hour adds a quarter of the daily wage. The most
    that fits in the day is 4 (Art. 66, and 12 hours in total under Art. 68), so December 25, 2026 pays
    no more than 4 daily wages, reached with exactly 4 hours. With 2 hours, the general minimum wage
    pays $1,102.64. -/
theorem navidad_con_horas_extra_llega_a_cuatro_salarios :
    (∀ extra, 8 + extra ≤ 12 →
      treintaidosavosConExtra ⟨2026, 12, 25⟩ extra ≤ 32 * 4 ∧
      (treintaidosavosConExtra ⟨2026, 12, 25⟩ extra = 32 * 4 ↔ extra = 4)) ∧
    Params.smgGeneral2026 * treintaidosavosConExtra ⟨2026, 12, 25⟩ 2 = 32 * 110264 := by
  have h : cuartosDeSalario ⟨2026, 12, 25⟩ = 12 := by decide
  refine ⟨?_, by decide⟩
  intro extra he
  unfold treintaidosavosConExtra
  rw [h]
  omega

-- ===========================================================================
-- 4. DEADLINES AND FINES OF THE AGUINALDO
-- ===========================================================================

/-- One payment: percentage of the aguinaldo and last day on time. -/
structure Exhibicion where
  porcentaje : Nat
  ultimoDia : Fecha
  deriving Repr, DecidableEq

structure RegimenAguinaldo where
  diasMinimos : Nat
  exhibiciones : List Exhibicion
  deriving Repr, DecidableEq

/-- LFT Art. 87: 15 days, "antes del día veinte de diciembre". The last day on time is the 19th. -/
def aguinaldoLft (y : Nat) : RegimenAguinaldo :=
  { diasMinimos := 15, exhibiciones := [⟨100, ⟨y, 12, 19⟩⟩] }

/-- LFTSE Art. 42 Bis: 40 days, "50 % antes del 15 de diciembre y el otro 50 % a más tardar el 15 de enero". -/
def aguinaldoBurocracia (y : Nat) : RegimenAguinaldo :=
  { diasMinimos := 40, exhibiciones := [⟨50, ⟨y, 12, 14⟩⟩, ⟨50, ⟨y + 1, 1, 15⟩⟩] }

/-- Law of fraction XIII Bis (public banking), Art. 14: 40 days, "antes del día 10 de diciembre". -/
def aguinaldoBancaPublica (y : Nat) : RegimenAguinaldo :=
  { diasMinimos := 40, exhibiciones := [⟨100, ⟨y, 12, 9⟩⟩] }

/-- Calendar days elapsed after the last day on time (`0` while the payment is on time). -/
def diasDeRetraso (e : Exhibicion) (hoy : Fecha) : Nat :=
  toEpochDay hoy - toEpochDay e.ultimoDia

/-- Percentage of the aguinaldo that is overdue on `hoy`. -/
def porcentajeVencido (r : RegimenAguinaldo) (hoy : Fecha) : Nat :=
  (r.exhibiciones.map (fun e => if 0 < diasDeRetraso e hoy then e.porcentaje else 0)).sum

/-- Theorem 8: on December 19, 2026 the aguinaldo of the LFT is on time, on the 20th it is one day late
    and on Christmas Eve five. -/
theorem aguinaldo_lft_en_nochebuena_lleva_cinco_dias_de_retraso :
    (aguinaldoLft 2026).exhibiciones.map (diasDeRetraso · ⟨2026, 12, 19⟩) = [0] ∧
    (aguinaldoLft 2026).exhibiciones.map (diasDeRetraso · ⟨2026, 12, 20⟩) = [1] ∧
    (aguinaldoLft 2026).exhibiciones.map (diasDeRetraso · ⟨2026, 12, 24⟩) = [5] ∧
    porcentajeVencido (aguinaldoLft 2026) ⟨2026, 12, 24⟩ = 100 := by
  decide

/-- Theorem 9: on Christmas Eve the three federal rules give three answers. An unpaid aguinaldo is
    wholly overdue in a private company (5 days) and in public banking (15 days). For public servants
    under Art. 42 Bis only half is overdue (10 days), and the other half is on time until January 15. -/
theorem nochebuena_tres_regimenes_de_aguinaldo :
    porcentajeVencido (aguinaldoLft 2026) ⟨2026, 12, 24⟩ = 100 ∧
    porcentajeVencido (aguinaldoBancaPublica 2026) ⟨2026, 12, 24⟩ = 100 ∧
    porcentajeVencido (aguinaldoBurocracia 2026) ⟨2026, 12, 24⟩ = 50 ∧
    (aguinaldoBancaPublica 2026).exhibiciones.map (diasDeRetraso · ⟨2026, 12, 24⟩) = [15] ∧
    (aguinaldoBurocracia 2026).exhibiciones.map (diasDeRetraso · ⟨2026, 12, 24⟩) = [10, 0] ∧
    porcentajeVencido (aguinaldoBurocracia 2026) ⟨2027, 1, 15⟩ = 50 ∧
    porcentajeVencido (aguinaldoBurocracia 2026) ⟨2027, 1, 16⟩ = 100 := by
  decide

/-- Fine in UMA, from `min` to `max`. -/
structure RangoUma where
  min : Nat
  max : Nat
  deriving Repr, DecidableEq

/-- LFT Art. 1002, for violations that the Title does not sanction elsewhere. -/
def multaArt1002 : RangoUma := { min := 50, max := 5000 }

/-- Articles whose breach LFT Art. 994 sanctions by number. Art. 87 is not among them. -/
def articulosEnArt994 : List String := ["61", "69", "76", "77", "132", "133", "357", "684 E"]

/-- Range in centavos at the UMA of 2026 for `n` workers. Art. 992 sanctions once for each worker
    affected. -/
def multaCentavos (r : RangoUma) (trabajadores : Nat) : Centavos × Centavos :=
  (trabajadores * r.min * Params.umaDaily2026, trabajadores * r.max * Params.umaDaily2026)

/-- Theorem 10: Art. 994 does not name Art. 87, so the residual fine of Art. 1002 applies: from
    $5,865.50 to $586,550.00 for each worker. For every payroll the minimum fine is at least the
    aguinaldo owed at the general minimum wage, and ten workers bring it to $58,655.00. -/
theorem multa_por_aguinaldo_omitido_2026 :
    "87" ∉ articulosEnArt994 ∧
    multaCentavos multaArt1002 1 = (586550, 58655000) ∧
    multaCentavos multaArt1002 10 = (5865500, 586550000) ∧
    (∀ n, n * (15 * Params.smgGeneral2026) ≤ (multaCentavos multaArt1002 n).1) := by
  refine ⟨by decide, by decide, by decide, ?_⟩
  intro n
  simp only [multaCentavos, multaArt1002, Params.smgGeneral2026, Params.umaDaily2026]
  omega

-- ===========================================================================
-- 5. INCOME TAX ON THE AGUINALDO (LISR ARTS. 93 FRS. I AND XIV, 96; RLISR ART. 174)
-- ===========================================================================

/-- Minimum aguinaldo of LFT Art. 87. -/
def aguinaldoMinimo (salario : Nat) : Nat := 15 * salario

/-- Taxable part of the minimum aguinaldo. `unidad` is the unit of the thirty days of fr. XIV.
    A minimum-wage worker is exempt under fr. I, because the benefit does not exceed the legal minimum. -/
def aguinaldoGravado (smg unidad salario : Nat) : Nat :=
  if salario = smg then 0 else aguinaldoMinimo salario - 30 * unidad

/-- LISR Art. 96, first paragraph: no withholding if in the month the person receives "únicamente" one
    minimum wage. -/
def sinRetencionArt96 (smgDelMes salarioDelMes otrosPagos : Centavos) : Prop :=
  salarioDelMes = smgDelMes ∧ otrosPagos = 0

/-- Theorem 11: fifteen days of minimum wage exceed thirty UMA exactly when the minimum wage exceeds
    two UMA. In 2026 it does ($315.04 against $234.62), so thirty UMA ($3,519.30) cover the minimum
    aguinaldo of nobody who earns a legal daily wage. -/
theorem treinta_uma_no_cubren_ningun_aguinaldo_legal :
    (∀ smg uma : Nat, 30 * uma < aguinaldoMinimo smg ↔ 2 * uma < smg) ∧
    30 * Params.umaDaily2026 = 351930 ∧
    (∀ salario, Params.smgGeneral2026 ≤ salario → 30 * Params.umaDaily2026 < aguinaldoMinimo salario) := by
  refine ⟨?_, by decide, ?_⟩
  · intro (smg : Nat) (uma : Nat)
    change 30 * uma < 15 * smg ↔ 2 * uma < smg
    omega
  · intro (salario : Nat) (h : 31504 ≤ salario)
    change 30 * 11731 < 15 * salario
    omega

/-- Theorem 12: the aguinaldo of the two minimum wages of 2026 ($4,725.60 and $6,613.05) passes the
    thirty UMA by $1,206.30 and $3,093.75, and fr. I leaves both with nothing taxable. Art. 96 could not
    do it: in the month of the aguinaldo its condition is false for every positive aguinaldo. -/
theorem escudo_del_salario_minimo_es_la_fraccion_i :
    aguinaldoMinimo Params.smgGeneral2026 - 30 * Params.umaDaily2026 = 120630 ∧
    aguinaldoMinimo Params.smgZlfn2026 - 30 * Params.umaDaily2026 = 309375 ∧
    aguinaldoGravado Params.smgGeneral2026 Params.umaDaily2026 Params.smgGeneral2026 = 0 ∧
    aguinaldoGravado Params.smgZlfn2026 Params.umaDaily2026 Params.smgZlfn2026 = 0 ∧
    (∀ smgDelMes salarioDelMes aguinaldo, 0 < aguinaldo →
      ¬ sinRetencionArt96 smgDelMes salarioDelMes aguinaldo) := by
  refine ⟨by decide, by decide, by decide, by decide, ?_⟩
  intro _ _ a ha h
  exact Nat.ne_of_gt ha h.2

/-- Withholding on the taxable aguinaldo in 1/10000 of a centavo, at the rate of `tramo`. RLISR Art. 174
    obtains the rate from the tax that one monthly share (30.4/365) adds to the ordinary income. -/
def retencionEscalada (tramo : IsrTarifas.Bracket) (gravado : Centavos) : Nat :=
  gravado * tramo.rateBps

/-- Third bracket of the monthly tariff of 2026 (10.88%). -/
def tercerTramo : IsrTarifas.Bracket := IsrTarifas.bracketAt 2

/-- Aguinaldo after the withholding, in 1/10000 of a centavo, for wages in the third bracket. -/
def aguinaldoNetoEscalado (salario : Nat) : Nat :=
  10000 * aguinaldoMinimo salario -
    retencionEscalada tercerTramo (aguinaldoGravado Params.smgGeneral2026 Params.umaDaily2026 salario)

/-- Theorem 13: one peso a day over the general minimum wage loses fr. I. The aguinaldo rises $15.00, the
    taxable part goes from $0 to $1,221.30 and the withholding is $132.88 (rounded), so the worker takes
    home $117.88 less. The third bracket holds for a month of 30, 30.4 or 31 days: alone, with the monthly
    share of the aguinaldo (RLISR Art. 174) and with all of its taxable part (LISR Art. 96). The last sum
    stays within the income limit of the employment subsidy, so the two methods give the same amount. -/
theorem un_peso_sobre_el_minimo_baja_el_aguinaldo :
    let salario := Params.smgGeneral2026 + 100
    aguinaldoMinimo salario = aguinaldoMinimo Params.smgGeneral2026 + 1500 ∧
    aguinaldoGravado Params.smgGeneral2026 Params.umaDaily2026 salario = 122130 ∧
    [30 * salario, 304 * salario / 10, 31 * salario].all (fun mes =>
      IsrTarifas.findBracket mes == some tercerTramo &&
      IsrTarifas.findBracket (mes + 122130 * 304 / 3650 + 1) == some tercerTramo &&
      IsrTarifas.findBracket (mes + 122130) == some tercerTramo &&
      decide (mes + 122130 ≤ IsrTarifas.subsidyLimit2026)) = true ∧
    (retencionEscalada tercerTramo 122130 + 5000) / 10000 = 13288 ∧
    (aguinaldoNetoEscalado Params.smgGeneral2026 - aguinaldoNetoEscalado salario + 5000) / 10000 = 11788 := by
  decide +kernel

/-- Theorem 14: the loss lasts for every daily wage from $315.05 to $324.85. Within the third bracket,
    the net aguinaldo reaches again that of the minimum wage at $324.86. -/
theorem zona_muerta_del_aguinaldo_2026 (salario : Nat) (h : Params.smgGeneral2026 < salario) :
    aguinaldoNetoEscalado salario < aguinaldoNetoEscalado Params.smgGeneral2026 ↔ salario < 32486 := by
  have hs : aguinaldoGravado Params.smgGeneral2026 Params.umaDaily2026 salario =
      15 * salario - 30 * 11731 := ite_eq_right (Nat.ne_of_gt h)
  have hn : aguinaldoNetoEscalado salario =
      10000 * (15 * salario) - (15 * salario - 30 * 11731) * 1088 := by
    unfold aguinaldoNetoEscalado; rw [hs]; rfl
  have hm : aguinaldoNetoEscalado Params.smgGeneral2026 = 4725600000 := by decide
  rw [hn, hm]
  have h' : 31504 < (salario : Nat) := h
  clear hs hn hm h
  omega

/-- Theorem 15: the two readings of fr. XIV. With the printed unit (minimum wage) the minimum aguinaldo is
    exempt for every daily wage up to twice the minimum, and the peso of Theorem 13 costs nothing. With
    the UMA every wage over the minimum has a taxable part. -/
theorem lectura_literal_contra_uma (salario : Nat) (h : Params.smgGeneral2026 < salario) :
    (aguinaldoGravado Params.smgGeneral2026 Params.smgGeneral2026 salario = 0 ↔
      salario ≤ 2 * Params.smgGeneral2026) ∧
    0 < aguinaldoGravado Params.smgGeneral2026 Params.umaDaily2026 salario := by
  have hs (unidad : Nat) : aguinaldoGravado Params.smgGeneral2026 unidad salario =
      15 * salario - 30 * unidad := ite_eq_right (Nat.ne_of_gt h)
  rw [hs, hs]
  have h' : 31504 < (salario : Nat) := h
  change (15 * salario - 30 * 31504 = 0 ↔ salario ≤ 2 * 31504) ∧ 0 < 15 * salario - 30 * 11731
  clear hs h
  omega

/-- Theorem 16: with the minimum wages of January 2027 ($348.12 and $462.91) and the UMA of 2026, in force
    until January 31, the part over thirty UMA grows from $1,206.30 to $1,702.50 and from $3,093.75 to
    $3,424.35. The UMA would have to reach $174.06, 48% more than the present one, to cover fifteen days of
    the new general wage. -/
theorem brecha_aguinaldo_crece_en_enero_2027 :
    aguinaldoMinimo LiquidacionLaboral.smgGeneral2027 = 522180 ∧
    aguinaldoMinimo LiquidacionLaboral.smgGeneral2027 - 30 * Params.umaDaily2026 = 170250 ∧
    aguinaldoMinimo LiquidacionLaboral.smgZlfn2027 = 694365 ∧
    aguinaldoMinimo LiquidacionLaboral.smgZlfn2027 - 30 * Params.umaDaily2026 = 342435 ∧
    (∀ uma, aguinaldoMinimo LiquidacionLaboral.smgGeneral2027 ≤ 30 * uma ↔ 17406 ≤ uma) ∧
    148 * Params.umaDaily2026 < 100 * 17406 := by
  refine ⟨by decide, by decide, by decide, by decide, ?_, by decide⟩
  intro (uma : Nat)
  change 15 * 34812 ≤ 30 * uma ↔ 17406 ≤ uma
  omega

-- ===========================================================================
-- 6. FIREWORKS, TREES AND THE WORD "NAVIDAD"
-- ===========================================================================

/-- Reglamento LFAFE Art. 88: an establishment with a general permit may sell up to ten kilograms of
    fireworks, for their own use, to someone without a permit. -/
def limitePirotecniaGramos : Nat := 10000

def ventaSinPermisoDelComprador (vendedorConPermiso : Bool) (gramos : Nat) : Bool :=
  vendedorConPermiso && decide (gramos ≤ limitePirotecniaGramos)

/-- LFAFE Art. 87: fine for selling to someone without a permit above that quantity (fr. IV). -/
def multaVentaPirotecnia : RangoUma := { min := 2, max := 100 }

/-- CPF Art. 418, first paragraph, and third paragraph (violence or profit). -/
def multaTala : RangoUma := { min := 100, max := 3000 }
def multaTalaConLucro : RangoUma := { min := 500, max := 5000 }

/-- CPF Art. 418 fr. II: to cut "algún o algunos árboles" outside urban zones without authorization. -/
def talaTipica (autorizada zonaUrbana : Bool) (arboles : Nat) : Bool :=
  !autorizada && !zonaUrbana && decide (1 ≤ arboles)

/-- Every active article of the 824 texts that contains "navidad" or "navideña", and whether it is about
    trees. -/
structure Mencion where
  lawId : String
  articulo : String
  arboles : Bool
  deriving Repr, DecidableEq

def menciones : List Mencion :=
  [ ⟨"edomex-codigo-penal", "229-bis", true⟩
  , ⟨"ley-de-premios-estimulos-y-recompensas-civiles", "122", false⟩
  , ⟨"morelos-codigo-penal", "242-ter", true⟩
  , ⟨"reglamento-interior-secretaria-medio-ambiente-recursos-naturales", "71", true⟩
  , ⟨"reglamento-ley-general-desarrollo-forestal-sustentable", "32", true⟩
  , ⟨"reglamento-ley-general-desarrollo-forestal-sustentable", "69", true⟩
  , ⟨"reglamento-ley-general-desarrollo-forestal-sustentable", "99", true⟩ ]

/-- Theorem 17: with a permitted seller, a buyer without a permit may take exactly up to 10 kg of
    fireworks. The fine for selling more goes from $234.62 to $11,731.00. -/
theorem cohetes_hasta_diez_kilos_sin_permiso :
    (∀ g, ventaSinPermisoDelComprador true g = true ↔ g ≤ 10000) ∧
    (∀ g, ventaSinPermisoDelComprador false g = false) ∧
    multaCentavos multaVentaPirotecnia 1 = (23462, 1173100) := by
  refine ⟨?_, fun _ => rfl, by decide⟩
  intro g
  exact decide_eq_true_iff

/-- Theorem 18: one tree cut without authorization outside an urban zone is enough for CPF Art. 418, with a
    fine from $11,731.00 to $351,930.00. For profit, its ceiling of 5000 UMA equals that of the unpaid
    aguinaldo of one worker. Of the seven articles that say "navidad" or "navideña", six are about trees
    and the other is a category of a ceramics prize. -/
theorem un_pino_basta_y_navidad_es_palabra_de_arboles :
    (∀ n, talaTipica false false n = true ↔ n ≠ 0) ∧
    multaCentavos multaTala 1 = (1173100, 35193000) ∧
    multaTala.max < multaArt1002.max ∧ multaTalaConLucro.max = multaArt1002.max ∧
    menciones.length = 7 ∧ (menciones.filter (·.arboles)).length = 6 := by
  refine ⟨?_, by decide, by decide, by decide, by decide, by decide⟩
  intro n
  simp [talaTipica]
  omega

end Cases.NavidadMexicana
