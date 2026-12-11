/-!
# MxLaw.Params

Single source of truth for pinned 2026 Mexican statutory monetary indices in exact centavo
arithmetic (`Centavos := Nat`, `$0.01 MXN = 1`). Zero imports; pure core Lean 4.

## Official Gazette Provenance
- **UMA 2026 (INEGI):** published in the Diario Oficial de la Federación (DOF `2026-01-09`),
  effective `2026-02-01` — daily `$117.31` (`11731` centavos), annual `$42,794.64` (`4279464`
  centavos).
- **Salario Mínimo General 2026 (CONASAMI):** published in the DOF (`2025-12-19`), effective
  `2026-01-01` — Zona General `$315.04/day` (`31504` centavos), Zona Libre de la Frontera Norte
  (ZLFN) `$440.87/day` (`44087` centavos).

Declared as `abbrev` so downstream statutory proofs unfold directly to exact `Nat` values.
-/

namespace MxLaw.Params

abbrev Centavos := Nat

/-- INEGI 2026 daily UMA (`$117.31 MXN`, DOF 2026-01-09, eff. 2026-02-01). -/
abbrev umaDaily2026 : Centavos := 11731

/-- INEGI 2026 annual UMA (`$42,794.64 MXN`, DOF 2026-01-09, eff. 2026-02-01). -/
abbrev umaAnnual2026 : Centavos := 4279464

/-- CONASAMI 2026 Zona General daily minimum wage (`$315.04 MXN`, DOF 2025-12-19, eff. 2026-01-01). -/
abbrev smgGeneral2026 : Centavos := 31504

/-- CONASAMI 2026 Zona Libre de la Frontera Norte daily minimum wage (`$440.87 MXN`, DOF 2025-12-19, eff. 2026-01-01). -/
abbrev smgZlfn2026 : Centavos := 44087

/-- Structural ordering of 2026 statutory indices that drives UMA-vs-SMG dead bands and cliffs:
    `2 × UMA < SMG General < 3 × UMA < SMG ZLFN < 4 × UMA`. -/
theorem params_2026_ordering :
    0 < umaDaily2026 ∧
    2 * umaDaily2026 < smgGeneral2026 ∧
    smgGeneral2026 < 3 * umaDaily2026 ∧
    3 * umaDaily2026 < smgZlfn2026 ∧
    smgZlfn2026 < 4 * umaDaily2026 ∧
    smgGeneral2026 < smgZlfn2026 ∧
    umaAnnual2026 = 4279464 := by
  decide

end MxLaw.Params
