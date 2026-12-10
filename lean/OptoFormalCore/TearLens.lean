import Mathlib.Data.Real.Basic
import Mathlib.Tactic

namespace OptoFormalCore

noncomputable section

def thinTearPower (n_t r_b r_k : ℝ) : ℝ := (n_t - 1) * (1 / r_b - 1 / r_k)

theorem thinTearPower_matched (n_t r_b r_k : ℝ) (h : r_b = r_k) :
    thinTearPower n_t r_b r_k = 0 := by simp [thinTearPower, h]

theorem thinTearPower_strictAnti_rb (n_t r_b1 r_b2 r_k : ℝ) (hn : 1 < n_t)
    (hr : 0 < r_b1) (hlt : r_b1 < r_b2) :
    thinTearPower n_t r_b2 r_k < thinTearPower n_t r_b1 r_k :=
  mul_lt_mul_of_pos_left (sub_lt_sub_right (one_div_lt_one_div_of_lt hr hlt) _) (sub_pos.mpr hn)

theorem sam_fap_rule_error_bound (n_t r_b r_k : ℝ) (hn : n_t = 1336 / 1000)
    (hb : r_b ∈ Set.Icc (70 / 10000) (86 / 10000))
    (hk : r_k ∈ Set.Icc (70 / 10000) (86 / 10000))
    (hδ : |r_k - r_b| ≤ 3 / 10000) :
    |thinTearPower n_t r_b r_k - 5000 * (r_k - r_b)| ≤ 56 / 100 := by
  have hb0 : 0 < r_b := by linarith [hb.1]
  have hk0 : 0 < r_k := by linarith [hk.1]
  have hp := mul_pos hb0 hk0
  have hlo : (70 / 10000 : ℝ) * (70 / 10000) ≤ r_b * r_k :=
    mul_le_mul hb.1 hk.1 (by norm_num) hb0.le
  have hhi : r_b * r_k ≤ (86 / 10000 : ℝ) * (86 / 10000) :=
    mul_le_mul hb.2 hk.2 hk0.le (by norm_num)
  have hs : |(n_t - 1) / (r_b * r_k) - 5000| ≤ 1860 := by
    apply abs_le.mpr
    constructor
    · have h : 3140 ≤ (n_t - 1) / (r_b * r_k) := by
        rw [le_div_iff₀ hp]
        linarith
      linarith
    · have h : (n_t - 1) / (r_b * r_k) ≤ 6860 := by
        rw [div_le_iff₀ hp]
        linarith
      linarith
  have herr : thinTearPower n_t r_b r_k - 5000 * (r_k - r_b) =
      ((n_t - 1) / (r_b * r_k) - 5000) * (r_k - r_b) := by
    unfold thinTearPower
    field_simp [hb0.ne', hk0.ne']
    ring
  rw [herr, abs_mul]
  calc
    _ ≤ 1860 * (3 / 10000) := mul_le_mul hs hδ (abs_nonneg _) (by norm_num)
    _ ≤ _ := by norm_num

/-- In-domain steep-cornea SAM-FAP error witness (r_b = 7.0 mm, r_k = 7.3 mm, both in [7.0, 8.6] mm). -/
theorem sam_fap_steep_witness :
    |thinTearPower (1336 / 1000) (70 / 10000) (73 / 10000) -
      5000 * (73 / 10000 - 70 / 10000)| > 47 / 100 := by
  norm_num [thinTearPower, abs_of_nonneg]

def ρ (n_t n_k : ℝ) : ℝ := (n_t - 1) / (n_k - 1)

theorem gp_residual_astig_error (n_t n_k J_rx J_k : ℝ) :
    |(J_rx - ρ n_t n_k * J_k) - (J_rx - J_k)| = |1 - ρ n_t n_k| * |J_k| := by
  rw [← abs_mul]
  congr 1
  ring

def gullstrandPower (F1 F2 v n_t : ℝ) : ℝ := F1 + F2 - (v / n_t) * F1 * F2

theorem gullstrand_vault_shift (F1 F2 v1 v2 n_t : ℝ) :
    gullstrandPower F1 F2 v2 n_t - gullstrandPower F1 F2 v1 n_t =
      -((v2 - v1) / n_t) * F1 * F2 := by
  simp only [gullstrandPower, sub_div]
  ring

theorem gullstrand_vault_shift_neg (F1 F2 v1 v2 n_t : ℝ) (hn : 0 < n_t)
    (hF : F1 * F2 < 0) (hv : v2 < v1) :
    gullstrandPower F1 F2 v2 n_t - gullstrandPower F1 F2 v1 n_t < 0 := by
  rw [gullstrand_vault_shift, mul_assoc]
  exact mul_neg_of_pos_of_neg (neg_pos.mpr (div_neg_of_neg_of_pos (sub_neg.mpr hv) hn)) hF

end
end OptoFormalCore
