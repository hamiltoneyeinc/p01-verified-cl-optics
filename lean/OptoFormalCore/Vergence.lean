import Mathlib.Data.Real.Basic
import Mathlib.Tactic

namespace OptoFormalCore

noncomputable def vertex (d F : ℝ) : ℝ := F / (1 - d * F)

theorem vertex_compose (d1 d2 F : ℝ) (h1 : 1 - d1 * F ≠ 0)
    (h12 : 1 - (d1 + d2) * F ≠ 0) :
    1 - d2 * vertex d1 F ≠ 0 ∧ vertex d2 (vertex d1 F) = vertex (d1 + d2) F := by
  have h : 1 - d2 * vertex d1 F = (1 - (d1 + d2) * F) / (1 - d1 * F) := by
    unfold vertex
    field_simp [h1]
    ring
  refine ⟨h ▸ div_ne_zero h12 h1, ?_⟩
  unfold vertex at h ⊢
  rw [h]
  field_simp [h1, h12]

theorem vertex_inv (d F : ℝ) (h : 1 - d * F ≠ 0) :
    vertex (-d) (vertex d F) = F := by
  simpa [vertex] using (vertex_compose d (-d) F h (by simp)).2

theorem vertex_strictMono (d F1 F2 : ℝ) (_hd : 0 ≤ d) (hF : F1 < F2)
    (h1 : 0 < 1 - d * F1) (h2 : 0 < 1 - d * F2) : vertex d F1 < vertex d F2 := by
  unfold vertex
  rw [div_lt_div_iff h1 h2]
  linarith only [hF, show F1 * (1 - d * F2) - F2 * (1 - d * F1) = F1 - F2 by ring]

theorem vertex_sign_pos (d F : ℝ) (h : 0 < 1 - d * F) (hF : 0 < F) :
    0 < vertex d F := div_pos hF h

theorem vertex_sign_neg (d F : ℝ) (h : 0 < 1 - d * F) (hF : F < 0) :
    vertex d F < 0 := div_neg_of_neg_of_pos hF h

theorem vertex_zero (d : ℝ) : vertex d 0 = 0 := by simp [vertex]

theorem vertex_4D_bound (d F : ℝ) (hF : |F| ≤ 4) (hd : 0 ≤ d)
    (hdmax : d ≤ 12 / 1000) : |vertex d F - F| < 21 / 100 := by
  obtain ⟨hlo, hhi⟩ := abs_le.mp hF
  have hsq : F ^ 2 ≤ 16 := by nlinarith [mul_nonneg (sub_nonneg.mpr hhi) (sub_nonneg.mpr hlo)]
  have hprod := mul_le_mul_of_nonneg_left hhi hd
  have hnum := mul_le_mul_of_nonneg_left hsq hd
  have hden : 0 < 1 - d * F := by linarith
  have herr : vertex d F - F = d * F ^ 2 / (1 - d * F) := by
    unfold vertex
    field_simp [ne_of_gt hden]
    ring
  rw [herr, abs_of_nonneg (div_nonneg (mul_nonneg hd (sq_nonneg F)) hden.le),
    div_lt_iff hden]
  linarith

theorem vertex_4D_witness : vertex (12 / 1000) 4 - 4 > 20 / 100 := by
  norm_num [vertex]

theorem meridional_vs_naive_cyl_error (d S C : ℝ) (hS : 1 - d * S ≠ 0)
    (hSC : 1 - d * (S + C) ≠ 0) (hC : 1 - d * C ≠ 0) :
    (vertex d (S + C) - vertex d S) - vertex d C =
      C * (d * S) * (2 - d * (S + C)) /
        ((1 - d * (S + C)) * (1 - d * S) * (1 - d * C)) := by
  unfold vertex
  field_simp [hS, hSC, hC]
  ring

theorem meridional_vs_naive_cyl_witness :
    |(vertex (12 / 1000) (-6 + -2) - vertex (12 / 1000) (-6)) -
      vertex (12 / 1000) (-2)| > 25 / 100 := by
  norm_num [vertex, abs_of_nonneg]

end OptoFormalCore
