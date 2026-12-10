import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Algebra.BigOperators.Fin
import Mathlib.Tactic

open scoped BigOperators

namespace OptoFormalCore

noncomputable section

def weightedMean {m : ℕ} (w P : Fin m → ℝ) : ℝ :=
  (∑ i, w i * P i) / (∑ i, w i)

theorem weightedMean_bounds {m : ℕ} (w P : Fin m → ℝ) (lo hi : ℝ)
    (hw : ∀ i, 0 ≤ w i) (hW : 0 < ∑ i, w i)
    (hP : ∀ i, lo ≤ P i ∧ P i ≤ hi) : lo ≤ weightedMean w P ∧ weightedMean w P ≤ hi := by
  unfold weightedMean
  rw [le_div_iff₀ hW, div_le_iff₀ hW]
  simp only [Finset.mul_sum]
  exact ⟨Finset.sum_le_sum (fun i _ => by
    rw [mul_comm lo]
    exact mul_le_mul_of_nonneg_left (hP i).1 (hw i)),
    Finset.sum_le_sum (fun i _ => by
      rw [mul_comm hi]
      exact mul_le_mul_of_nonneg_left (hP i).2 (hw i))⟩

theorem mean_square_decomp {m : ℕ} (w P : Fin m → ℝ) (F0 : ℝ)
    (_hw : ∀ i, 0 ≤ w i) (hW : 0 < ∑ i, w i) :
    let W := ∑ i, w i
    ∑ i, (w i / W) * (P i - F0) ^ 2 =
      (weightedMean w P - F0) ^ 2 + ∑ i, (w i / W) * (P i - weightedMean w P) ^ 2 := by
  dsimp only
  let W := ∑ i, w i
  let μ := weightedMean w P
  have hnorm : ∑ i, w i / W = 1 := by rw [← Finset.sum_div, div_self hW.ne']
  have hcenter : ∑ i, (w i / W) * (P i - μ) = 0 := by
    simp only [mul_sub, Finset.sum_sub_distrib, ← Finset.sum_mul, hnorm, one_mul]
    simp only [div_mul_eq_mul_div, ← Finset.sum_div, μ, W, weightedMean, sub_self]
  calc
    _ = ∑ i, ((w i / W) * (P i - μ) ^ 2 +
          ((w i / W) * (P i - μ)) * (2 * (μ - F0)) + (w i / W) * (μ - F0) ^ 2) := by
      apply Finset.sum_congr rfl
      intro i _
      ring
    _ = _ := by
      simp only [Finset.sum_add_distrib, ← Finset.sum_mul, hnorm, hcenter,
        zero_mul, add_zero, zero_add, one_mul, add_comm]

def twoZoneMean (r_c P_c P_o r : ℝ) : ℝ :=
  weightedMean (fun i : Fin 2 => if i = 0 then Real.pi * r_c ^ 2 else Real.pi * (r ^ 2 - r_c ^ 2))
    (fun i => if i = 0 then P_c else P_o)

theorem two_zone_center_near_mono (r_c P_c P_o : ℝ) (hc : 0 < r_c) (hP : P_o ≤ P_c) :
    (∀ r ∈ Set.Ici r_c, twoZoneMean r_c P_c P_o r = P_o + (P_c - P_o) * (r_c / r) ^ 2 ∧
      P_o ≤ twoZoneMean r_c P_c P_o r ∧ twoZoneMean r_c P_c P_o r ≤ P_c) ∧
    AntitoneOn (twoZoneMean r_c P_c P_o) (Set.Ici r_c) := by
  have hformula (r : ℝ) (hr : r ∈ Set.Ici r_c) :
      twoZoneMean r_c P_c P_o r = P_o + (P_c - P_o) * (r_c / r) ^ 2 := by
    have hr0 : 0 < r := hc.trans_le hr
    norm_num [twoZoneMean, weightedMean, Fin.sum_univ_two]
    rw [show Real.pi * r_c ^ 2 + Real.pi * (r ^ 2 - r_c ^ 2) = Real.pi * r ^ 2 by ring]
    field_simp [Real.pi_ne_zero, hr0.ne']
    ring
  constructor
  · intro r hr
    refine ⟨hformula r hr, ?_⟩
    rw [hformula r hr]
    have hr0 : 0 < r := hc.trans_le hr
    have hq : 0 ≤ r_c / r := div_nonneg hc.le hr0.le
    have hq1 : r_c / r ≤ 1 := (div_le_iff₀ hr0).mpr (by simpa using hr)
    have hsq : (r_c / r) ^ 2 ≤ 1 := by nlinarith [mul_nonneg hq (sub_nonneg.mpr hq1)]
    constructor
    · exact le_add_of_nonneg_right (mul_nonneg (sub_nonneg.mpr hP) (sq_nonneg _))
    · linarith [mul_le_mul_of_nonneg_left hsq (sub_nonneg.mpr hP)]
  · intro r1 hr1 r2 hr2 h12
    rw [hformula r1 hr1, hformula r2 hr2]
    have hp1 : 0 < r1 := hc.trans_le hr1
    have hp2 : 0 < r2 := hc.trans_le hr2
    have hq : r_c / r2 ≤ r_c / r1 := by
      rw [div_le_div_iff hp2 hp1]
      exact mul_le_mul_of_nonneg_left h12 hc.le
    have hsq : (r_c / r2) ^ 2 ≤ (r_c / r1) ^ 2 := by
      have h := div_nonneg hc.le hp2.le
      nlinarith [mul_nonneg (sub_nonneg.mpr hq) (add_nonneg (h.trans hq) h)]
    exact add_le_add_left (mul_le_mul_of_nonneg_left hsq (sub_nonneg.mpr hP)) _

end
end OptoFormalCore
