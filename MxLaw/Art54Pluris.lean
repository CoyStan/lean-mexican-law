/-!
Formalization of the arithmetic constraints stated in CPEUM Article 54,
fractions I–VI (500-seat Cámara de Diputados: 300 MR + 200 RP, 3% threshold,
300-seat cap, +8% overrepresentation cap, and MR-victories exception), and two
competing readings of fraction V: its reference to an individual political party
and its application to a coalition as a whole.

Provenance: CPEUM text pinned in `data/provenance.json` (SCJN consolidated
edition via radar-normativo-mx). This module proves mathematical consequences of
those readings and takes no position on which interpretation is legally
controlling. Nothing here is legal advice or a statement of vigencia.
-/

namespace MxLaw.Art54Pluris

/-- Total size of the Chamber of Deputies: 300 MR seats and 200 RP seats. -/
def chamberSize : Nat := 500

/-- Minimum integer number of seats reaching two thirds of the Chamber. -/
def supermajorityThreshold : Nat := 334

/-- Fraction II's party threshold, expressed as a percentage. -/
def thresholdPct : Nat := 3

/-- Fraction IV's maximum total seats for one party. -/
def maxSeatsPerParty : Nat := 300

/-- Fraction V's overrepresentation margin, expressed as a percentage. -/
def overrepMarginPct : Nat := 8

/-- Integer floor ceiling from fraction V, for positive national vote total. -/
def overrepCap (partyVne vne : Nat) : Nat :=
  (500 * partyVne + 40 * vne) / vne

/-- Fraction IV ceiling combined with the fraction V MR exception. -/
def statutoryMaxSeats (mr partyVne vne : Nat) : Nat :=
  min 300 (max mr (overrepCap partyVne vne))

/-- The two-thirds threshold is exactly 334 seats in a 500-seat chamber. -/
theorem supermajority_exact_threshold :
    3 * 334 ≥ 2 * 500 ∧ 3 * 333 < 2 * 500 := by
  omega

/-- Integer division gives the greatest whole-seat cap within the 8% bound. -/
theorem overrepCap_satisfies_8pct_bound (partyVne vne : Nat) (_hv : 0 < vne) :
    overrepCap partyVne vne * vne ≤ 500 * partyVne + 40 * vne := by
  have h := Nat.div_mul_le_self (500 * partyVne + 40 * vne) vne
  simpa [overrepCap] using h

/-- One seat above the integer cap strictly exceeds the fraction V bound. -/
theorem overrepCap_next_violates_8pct_bound (partyVne vne : Nat) (hv : 0 < vne) :
    (overrepCap partyVne vne + 1) * vne > 500 * partyVne + 40 * vne := by
  let n := 500 * partyVne + 40 * vne
  have hmod := Nat.mod_lt n hv
  have hdiv := Nat.div_add_mod n vne
  change (n / vne + 1) * vne > n
  have hstep : n < vne * (n / vne) + vne := by omega
  calc
    n < vne * (n / vne) + vne := hstep
    _ = (n / vne + 1) * vne := by
      rw [Nat.add_mul]
      simp [Nat.mul_comm]

/-- Fraction IV's 300-seat limit always binds the statutory maximum. -/
theorem statutoryMaxSeats_le_300 (mr partyVne vne : Nat) :
    statutoryMaxSeats mr partyVne vne ≤ 300 := by
  exact Nat.min_le_left 300 (max mr (overrepCap partyVne vne))

/-- Below the cap, the bound holds; above it, capped MR victories are retained. -/
theorem mr_exception_theorem (mr partyVne vne : Nat) :
    (mr ≤ overrepCap partyVne vne → 0 < vne →
      statutoryMaxSeats mr partyVne vne * vne ≤ 500 * partyVne + 40 * vne) ∧
    (overrepCap partyVne vne < mr → mr ≤ 300 →
      statutoryMaxSeats mr partyVne vne = mr) := by
  constructor
  · intro hm hv
    have hcap := overrepCap_satisfies_8pct_bound partyVne vne hv
    simp only [statutoryMaxSeats]
    have hmax : max mr (overrepCap partyVne vne) = overrepCap partyVne vne := by
      omega
    rw [hmax]
    exact Nat.le_trans (Nat.mul_le_mul_right vne (Nat.min_le_right 300 (overrepCap partyVne vne))) hcap
  · intro hcap hmr
    simp only [statutoryMaxSeats]
    have hmax : max mr (overrepCap partyVne vne) = mr := by omega
    rw [hmax, Nat.min_eq_right hmr]

/-- Removing positive votes from the denominator strictly raises each survivor's share. -/
theorem threshold_amplifies_share (partyVotes vne droppedVotes : Nat)
    (hp : 0 < partyVotes) (_hv : 0 < vne) (hd : 0 < droppedVotes) :
    partyVotes * (vne + droppedVotes) > partyVotes * vne := by
  have hsum : vne < vne + droppedVotes := Nat.lt_add_of_pos_right hd
  exact Nat.mul_lt_mul_of_pos_left hsum hp

/-- The fraction V margin scales linearly with the number of registrations. -/
theorem coalition_bonus_scales_with_party_count (k : Nat) :
    (2 ≤ k → 40 * k > 40) ∧ (40 * 3 = 120 ∧ 120 - 40 = 80) := by
  constructor
  · intro hk
    omega
  · omega

/-- One concrete allocation used to compare the two fraction V readings. -/
structure PartyAllocation where
  partyVne : Nat
  mrSeats : Nat
  rpSeats : Nat
  deriving Repr

/-- Total seats assigned to a party. -/
def PartyAllocation.totalSeats (p : PartyAllocation) : Nat := p.mrSeats + p.rpSeats

/-- Coalition partners A, B and C, followed by the opposition. -/
def witnessA : PartyAllocation := ⟨410, 160, 60⟩
def witnessB : PartyAllocation := ⟨80, 56, 4⟩
def witnessC : PartyAllocation := ⟨50, 40, 14⟩
def witnessOpposition : PartyAllocation := ⟨460, 44, 122⟩

/-- Concrete 500-seat election: 300 MR seats, 200 RP seats, 1000 VNE votes. -/
def witnessElection : List PartyAllocation :=
  [witnessA, witnessB, witnessC, witnessOpposition]

/-- The witness has the specified total votes, MR seats, RP seats, and Chamber seats. -/
theorem witnessElection_totals :
    witnessA.partyVne + witnessB.partyVne + witnessC.partyVne + witnessOpposition.partyVne = 1000 ∧
    witnessA.mrSeats + witnessB.mrSeats + witnessC.mrSeats + witnessOpposition.mrSeats = 300 ∧
    witnessA.rpSeats + witnessB.rpSeats + witnessC.rpSeats + witnessOpposition.rpSeats = 200 ∧
    witnessA.totalSeats + witnessB.totalSeats + witnessC.totalSeats + witnessOpposition.totalSeats = chamberSize := by
  decide

/-- Every allocation is within its individual Fr. IV and Fr. V limits. -/
theorem witnessElection_party_bounds :
    (∀ p ∈ witnessElection, p.totalSeats ≤ maxSeatsPerParty) ∧
    (∀ p ∈ witnessElection,
      p.totalSeats * 1000 ≤ 500 * p.partyVne + 40 * 1000) := by
  constructor
  · intro p hp
    simp [witnessElection] at hp
    rcases hp with rfl | rfl | rfl | rfl | hfalse
    all_goals decide
  · intro p hp
    simp [witnessElection] at hp
    rcases hp with rfl | rfl | rfl | rfl | hfalse
    all_goals decide

/-- The per-party literal reading permits the coalition's 334-seat majority. -/
theorem coalition_per_party_supermajority :
    witnessA.totalSeats + witnessB.totalSeats + witnessC.totalSeats ≥ supermajorityThreshold := by
  decide

/-- Applying the 8% ceiling to the coalition's combined vote share yields 310. -/
theorem coalition_per_coalition_cap :
    (500 * (witnessA.partyVne + witnessB.partyVne + witnessC.partyVne) + 40 * 1000) / 1000 = 310 ∧
    (500 * (witnessA.partyVne + witnessB.partyVne + witnessC.partyVne) + 40 * 1000) / 1000 <
      supermajorityThreshold := by
  decide

/-- The two readings differ by at least 24 seats on this same allocation. -/
theorem coalition_vs_party_supermajority_divergence :
    witnessA.partyVne + witnessB.partyVne + witnessC.partyVne + witnessOpposition.partyVne = 1000 ∧
    witnessA.mrSeats + witnessB.mrSeats + witnessC.mrSeats + witnessOpposition.mrSeats = 300 ∧
    witnessA.rpSeats + witnessB.rpSeats + witnessC.rpSeats + witnessOpposition.rpSeats = 200 ∧
    witnessA.totalSeats + witnessB.totalSeats + witnessC.totalSeats + witnessOpposition.totalSeats = 500 ∧
    witnessA.totalSeats ≤ 300 ∧ witnessB.totalSeats ≤ 300 ∧
    witnessC.totalSeats ≤ 300 ∧ witnessOpposition.totalSeats ≤ 300 ∧
    witnessA.totalSeats * 1000 ≤ 500 * witnessA.partyVne + 40 * 1000 ∧
    witnessB.totalSeats * 1000 ≤ 500 * witnessB.partyVne + 40 * 1000 ∧
    witnessC.totalSeats * 1000 ≤ 500 * witnessC.partyVne + 40 * 1000 ∧
    witnessOpposition.totalSeats * 1000 ≤ 500 * witnessOpposition.partyVne + 40 * 1000 ∧
    witnessA.totalSeats + witnessB.totalSeats + witnessC.totalSeats ≥ 334 ∧
    (500 * (witnessA.partyVne + witnessB.partyVne + witnessC.partyVne) + 40 * 1000) / 1000 = 310 ∧
    witnessA.totalSeats + witnessB.totalSeats + witnessC.totalSeats - 310 ≥ 24 := by
  decide

end MxLaw.Art54Pluris
