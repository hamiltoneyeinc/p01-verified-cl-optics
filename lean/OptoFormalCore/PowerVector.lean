import Mathlib.Analysis.SpecialFunctions.Trigonometric.Basic
import Mathlib.Tactic

namespace OptoFormalCore

noncomputable def pv (S C α : ℝ) : ℝ × ℝ × ℝ :=
  (S + C / 2, -(C / 2) * Real.cos (2 * α), -(C / 2) * Real.sin (2 * α))

theorem pv_transpose (S C α : ℝ) : pv (S + C) (-C) (α + Real.pi / 2) = pv S C α := by
  unfold pv
  rw [show 2 * (α + Real.pi / 2) = 2 * α + Real.pi by ring, Real.cos_add_pi, Real.sin_add_pi]
  congr 1
  · ring
  · congr 1 <;> ring

theorem pv_axis_periodic (S C α : ℝ) : pv S C (α + Real.pi) = pv S C α := by
  unfold pv
  rw [show 2 * (α + Real.pi) = 2 * α + 2 * Real.pi by ring,
    Real.cos_add_two_pi, Real.sin_add_two_pi]

theorem pv_minus_cyl_injective (S1 C1 α1 S2 C2 α2 : ℝ)
    (hC1 : C1 < 0) (hC2 : C2 < 0) (hα1 : α1 ∈ Set.Ico 0 Real.pi)
    (hα2 : α2 ∈ Set.Ico 0 Real.pi) (h : pv S1 C1 α1 = pv S2 C2 α2) :
    S1 = S2 ∧ C1 = C2 ∧ α1 = α2 := by
  have hM := congrArg Prod.fst h
  have hJ := congrArg (fun p : ℝ × ℝ × ℝ => p.2.1) h
  have hK := congrArg (fun p : ℝ × ℝ × ℝ => p.2.2) h
  simp only [pv] at hM hJ hK
  have hnorm (C α : ℝ) :
      (-(C / 2) * Real.cos (2 * α)) ^ 2 + (-(C / 2) * Real.sin (2 * α)) ^ 2 =
        (C / 2) ^ 2 := by
    rw [mul_pow, mul_pow, ← mul_add, add_comm, Real.sin_sq_add_cos_sq]
    ring
  have hcSq : (C1 / 2) ^ 2 = (C2 / 2) ^ 2 := by
    rw [← hnorm C1 α1, hJ, hK, hnorm]
  have hc : C1 = C2 := by
    rcases (sq_eq_sq_iff_eq_or_eq_neg).mp hcSq with heq | heq <;> linarith
  rw [hc] at hJ hK
  have hn : -(C2 / 2) ≠ 0 := by linarith
  have hcos := mul_left_cancel₀ hn hJ
  have hsin := mul_left_cancel₀ hn hK
  have hdiff : Real.cos (2 * α1 - 2 * α2) = 1 := by
    rw [Real.cos_sub, hcos, hsin]
    nlinarith only [Real.sin_sq_add_cos_sq (2 * α2)]
  have hangle := (Real.cos_eq_one_iff_of_lt_of_lt
    (show -(2 * Real.pi) < 2 * α1 - 2 * α2 by linarith [hα1.1, hα2.2])
    (show 2 * α1 - 2 * α2 < 2 * Real.pi by linarith [hα1.2, hα2.1])).mp hdiff
  exact ⟨by linarith, hc, by linarith⟩

def pvSub (p q : ℝ × ℝ × ℝ) : ℝ × ℝ × ℝ :=
  (p.1 - q.1, p.2.1 - q.2.1, p.2.2 - q.2.2)

noncomputable def cylinderMagnitude (p : ℝ × ℝ × ℝ) : ℝ :=
  Real.sqrt (4 * (p.2.1 ^ 2 + p.2.2 ^ 2))

theorem rotation_residual_cyl (C α θ : ℝ) :
    let r := pvSub (pv (-C / 2) C α) (pv (-C / 2) C (α + θ))
    r.1 = 0 ∧ 4 * (r.2.1 ^ 2 + r.2.2 ^ 2) = (2 * C * Real.sin θ) ^ 2 ∧
      cylinderMagnitude r = 2 * |C| * |Real.sin θ| := by
  dsimp only
  have hcos : Real.cos (2 * α - 2 * (α + θ)) = 1 - 2 * Real.sin θ ^ 2 := by
    rw [show 2 * α - 2 * (α + θ) = -(2 * θ) by ring, Real.cos_neg, Real.cos_two_mul]
    nlinarith only [Real.sin_sq_add_cos_sq θ]
  rw [Real.cos_sub] at hcos
  have hadd :
      (Real.cos (2 * α) - Real.cos (2 * (α + θ))) ^ 2 +
        (Real.sin (2 * α) - Real.sin (2 * (α + θ))) ^ 2 = 4 * Real.sin θ ^ 2 := by
    nlinarith only [hcos, Real.sin_sq_add_cos_sq (2 * α),
      Real.sin_sq_add_cos_sq (2 * (α + θ))]
  have hsq : 4 * ((pvSub (pv (-C / 2) C α) (pv (-C / 2) C (α + θ))).2.1 ^ 2 +
      (pvSub (pv (-C / 2) C α) (pv (-C / 2) C (α + θ))).2.2 ^ 2) =
      (2 * C * Real.sin θ) ^ 2 := by
    simp only [pv, pvSub, ← mul_sub, mul_pow, ← mul_add, hadd]
    ring
  refine ⟨sub_self _, hsq, ?_⟩
  rw [cylinderMagnitude, hsq, Real.sqrt_sq_eq_abs, abs_mul, abs_mul, abs_of_pos (by norm_num : (0 : ℝ) < 2)]

theorem rotation_30deg_witness (C : ℝ) : 2 * |C| * |Real.sin (Real.pi / 6)| = |C| := by
  rw [Real.sin_pi_div_six, abs_of_nonneg (by norm_num : (0 : ℝ) ≤ 1 / 2)]
  ring

theorem lars_exact_cancel (C α ρ : ℝ) :
    pvSub (pv (-C / 2) C α) (pv (-C / 2) C (α - ρ + ρ)) = (0, 0, 0) := by
  simp [pvSub]

theorem lars_wrong_sign_doubled (C α ρ : ℝ) :
    cylinderMagnitude (pvSub (pv (-C / 2) C α) (pv (-C / 2) C (α + ρ + ρ))) =
      2 * |C| * |Real.sin (2 * ρ)| := by
  rw [show α + ρ + ρ = α + 2 * ρ by ring]
  exact (rotation_residual_cyl C α (2 * ρ)).2.2

end OptoFormalCore
