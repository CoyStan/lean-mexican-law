import MxLaw.Calc.Core
import MxLaw.IsrTarifas
import MxLaw.Gen.L_lisr

/-!
# MxLaw.Calc.Isr: `isr_payroll_2026`

Monthly wage withholding with the functions of `MxLaw.IsrTarifas`. The subsidy amount of that module
is the one for February to December 2026, so January is rejected.
-/

namespace MxLaw.Calc.Isr

open Lean (Json)
open MxLaw.IsrTarifas

structure Payroll where
  gross : Nat
  isrBeforeSubsidy : Nat
  subsidyCredit : Nat
  isrWithheld : Nat
  netPay : Nat
  effectiveRateBps : Nat
  deriving Repr, DecidableEq

def payroll (gross : Nat) (eligible : Bool) : Payroll :=
  let withheld := if eligible then netIsrWithSubsidy gross else grossIsrCentavos gross
  { gross := gross
    isrBeforeSubsidy := grossIsrCentavos gross
    subsidyCredit := if eligible then subsidy2026 gross else 0
    isrWithheld := withheld
    netPay := if eligible then netPayWithSubsidy gross else netPayArt96 gross
    effectiveRateBps := withheld * 10000 / gross }

/-- Pay above the limit of the subsidy and below the recovery point. -/
def inDeadZone (gross : Nat) : Bool := decide (subsidyLimit2026 < gross ∧ gross ≤ breakEvenMinus1)

/-- Nothing is lost between gross pay, tax and net pay. -/
theorem payroll_adds_up (gross : Nat) (eligible : Bool) :
    (payroll gross eligible).netPay + (payroll gross eligible).isrWithheld = gross := by
  have h : (grossIsrCentavos gross : Nat) ≤ gross := gross_isr_le_income gross
  cases eligible
  · exact Nat.sub_add_cancel h
  · exact Nat.sub_add_cancel (Nat.le_trans (Nat.sub_le _ _) h)

/-- **The warning is exact.** It is raised for the gross amounts above the limit whose net pay is lower
    than the net pay at the limit, and for no other. -/
theorem dead_zone_flag_exact (gross : Nat) :
    inDeadZone gross = true ↔
      subsidyLimit2026 < gross ∧ netPayWithSubsidy gross < netPayWithSubsidy subsidyLimit2026 := by
  obtain ⟨_, hlow, _, hhigh⟩ := dead_zone_theorem_2026
  have hl : (subsidyLimit2026 : Nat) = 1149266 := rfl
  simp only [inDeadZone, decide_eq_true_eq]
  constructor
  · rintro ⟨h1, h2⟩
    exact ⟨h1, hlow gross ⟨by rw [hl] at h1; exact h1, h2⟩⟩
  · rintro ⟨h1, h2⟩
    refine ⟨h1, ?_⟩
    rcases Nat.lt_or_ge breakEvenMinus1 gross with h | h
    · exact absurd h2 (Nat.not_lt.mpr (hhigh gross h))
    · exact h

def warnings (gross : Nat) (eligible : Bool) : List Warning :=
  (if eligible && gross == subsidyLimit2026 then
    [⟨"subsidy_cliff_at_limit", "This is the last centavo with the employment subsidy. One more centavo of gross pay lowers net pay by 53564 centavos."⟩]
  else []) ++
  (if eligible && inDeadZone gross then
    [⟨"subsidy_dead_zone", "Gross pay is above 1149266 centavos and below 1209370. Net pay is lower than at 1149266 centavos of gross pay."⟩]
  else []) ++
  [ ⟨"scope", "Covers LISR Art. 96 and the employment subsidy for one full month of one employer. Excludes IMSS and INFONAVIT contributions, exempt income, annual adjustment and state payroll taxes. LISR Art. 96 also bars withholding on workers who earn only the minimum wage, which an amount alone does not show."⟩
  , ⟨"rounding", "Tax is truncated to the centavo. Payroll software that rounds half up can differ by one centavo."⟩ ]

def bracketJson (gross : Nat) : Json :=
  match findBracket gross with
  | some b => .mkObj
      [ ("lower_limit_cents", b.lower)
      , ("upper_limit_cents", match b.upper with | some u => (u : Json) | none => .null)
      , ("fixed_fee_cents", b.fixedFee), ("rate_bps", b.rateBps) ]
  | none => .null

def basis : Json := .mkObj
  [ ("law_editions", .mkObj [("lisr", MxLaw.Gen.L_lisr.law.edition)])
  , ("articles", strings ["LISR Art. 96"])
  , ("instruments", strings
      [ "RMF 2026 Anexo 8 (DOF 2025-12-28), monthly tariff"
      , "Decreto del subsidio para el empleo (DOF 2024-05-01, amended DOF 2025-12-31)" ])
  , ("parameters", .mkObj
      [ ("subsidy_income_limit_cents", (subsidyLimit2026 : Nat))
      , ("subsidy_monthly_cents", (flatSubsidy2026 : Nat)) ])
  , ("period", "2026-02-01 to 2026-12-31") ]

def run : Read Report := do
  onlyFields ["gross_monthly_cents", "month", "subsidy_eligible"]
  let gross ← reqNat "gross_monthly_cents" 1 10000000000000
  let month ← optNat? "month" 1 12
  if month == some 1 then
    report "month" .unsupported "January 2026 used another subsidy amount, which is not in the model"
  if month.isNone then markDefault "month"
  let eligible ← boolOr "subsidy_eligible" true
  let p := payroll gross eligible
  return {
    result := .mkObj
      [ ("gross_cents", p.gross)
      , ("bracket", bracketJson gross)
      , ("isr_before_subsidy_cents", p.isrBeforeSubsidy)
      , ("subsidy_credit_cents", p.subsidyCredit)
      , ("isr_withheld_cents", p.isrWithheld)
      , ("net_pay_cents", p.netPay)
      , ("effective_rate_bps", p.effectiveRateBps)
      , ("in_subsidy_dead_zone", eligible && inDeadZone gross)
      , ("net_pay_at_subsidy_limit_cents", (netPayWithSubsidy subsidyLimit2026 : Nat))
      , ("gross_that_recovers_net_pay_cents", (firstBreakEven : Nat)) ]
    inputsEcho := .mkObj
      [ ("gross_monthly_cents", gross)
      , ("month", match month with | some m => (m : Json) | none => "february_to_december")
      , ("subsidy_eligible", eligible) ]
    basis := basis
    warnings := warnings gross eligible
    theorems :=
      [ ``MxLaw.Calc.Isr.payroll_adds_up
      , ``MxLaw.Calc.Isr.dead_zone_flag_exact
      , ``MxLaw.IsrTarifas.brackets_cover_all_positive
      , ``MxLaw.IsrTarifas.brackets_disjoint
      , ``MxLaw.IsrTarifas.gross_isr_le_income
      , ``MxLaw.IsrTarifas.subsidio_empleo_cliff_2026
      , ``MxLaw.IsrTarifas.dead_zone_theorem_2026
      , ``MxLaw.IsrTarifas.subsidy_effective_zero_tax_band ] }

end MxLaw.Calc.Isr
