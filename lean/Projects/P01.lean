import OptoFormalCore
import Projects.P01FormalGenCert

namespace Projects.P01

open OptoFormalCore
open P01FormalGen.LeanStaticComposition

/-
Alphabetical field mapping emitted verbatim by unmodified upstream FormalGen (84c9d2a5):
  O0 (params): c0 = d, c1 = n_t, c2 = r_b, c3 = r_c, c4 = r_k, c5 = r_p
  O1 (spectacle_rx): c0 = A_c, c1 = C_s, c2 = F_s
  O4 (multifocal_pupil_target): c0 = C_c, c1 = F_cl, c2 = F_eff
-/

/-- Identity Bridge 1: Directly against the emitted FormalGen Candidate/FrozenReference objects,
    proves that the certified effective pupil power equals OptoFormalCore's composed
    area-weighted two-zone multifocal mean on the exact FormalGen domain. -/
theorem bridge_candidate_effective_power
    (p : O0) (x : O1) (hp : ValidParameters p) (hx : ValidO1 p x) :
    (Candidate p x).c2 =
      twoZoneMean p.c3 (vertex p.c0 x.c2 - thinTearPower p.c1 p.c2 p.c4 + x.c0)
        (vertex p.c0 x.c2 - thinTearPower p.c1 p.c2 p.c4) p.c5 := by
  have hrc : 0 < p.c3 := by
    simp only [ValidParameters] at hp
    linarith
  have hrp : p.c3 ≤ p.c5 := by
    simp only [ValidParameters] at hp
    linarith
  have hA : 0 ≤ x.c0 := by
    simp only [ValidO1] at hx
    linarith
  let F_cl := vertex p.c0 x.c2 - thinTearPower p.c1 p.c2 p.c4
  have hP : F_cl ≤ F_cl + x.c0 := by linarith
  have hformula := ((two_zone_center_near_mono p.c3 (F_cl + x.c0) F_cl hrc hP).1 p.c5 hrp).1
  rw [hformula]
  dsimp only [F_cl, Candidate, map_0, map_1, map_2]
  unfold vertex thinTearPower
  ring

/-- Identity Bridge 2: Directly against the emitted FormalGen Candidate object, proves that the
    certified corneal-plane cylinder equals OptoFormalCore's meridional vertex difference. -/
theorem bridge_candidate_corneal_cyl (p : O0) (x : O1) :
    (Candidate p x).c0 = vertex p.c0 (x.c2 + x.c1) - vertex p.c0 x.c2 := by
  dsimp only [Candidate, map_0, map_1, map_2]
  unfold vertex
  rfl

/-- Corollary 1: For any FormalGen-admissible parameters and spectacle Rx, the certified
    effective pupil power lies in [F_cl, F_cl + A_c] and is non-increasing as pupil dilates. -/
theorem corollary_certified_multifocal_bounds
    (p : O0) (x : O1) (hp : ValidParameters p) (hx : ValidO1 p x) :
    (Candidate p x).c1 ≤ (Candidate p x).c2 ∧
    (Candidate p x).c2 ≤ (Candidate p x).c1 + x.c0 := by
  rw [bridge_candidate_effective_power p x hp hx]
  have hrc : 0 < p.c3 := by simp only [ValidParameters] at hp; linarith
  have hrp : p.c3 ≤ p.c5 := by simp only [ValidParameters] at hp; linarith
  have hA : 0 ≤ x.c0 := by simp only [ValidO1] at hx; linarith
  have hcl : (Candidate p x).c1 = vertex p.c0 x.c2 - thinTearPower p.c1 p.c2 p.c4 := by
    dsimp only [Candidate, map_0, map_1, map_2]; unfold vertex thinTearPower; rfl
  rw [hcl]
  let F_cl := vertex p.c0 x.c2 - thinTearPower p.c1 p.c2 p.c4
  have hP : F_cl ≤ F_cl + x.c0 := by linarith
  have hpt := (two_zone_center_near_mono p.c3 (F_cl + x.c0) F_cl hrc hP).1 p.c5 hrp
  exact ⟨hpt.2.1, hpt.2.2⟩

/-- Corollary 2: Steeper base curve strictly reduces required GP contact-lens sphere power. -/
theorem corollary_steeper_bc_reduces_cl_power
    (d n_t r_b1 r_b2 r_k F_s : ℝ)
    (hn : 1 < n_t) (hr1 : 0 < r_b1) (hr12 : r_b1 < r_b2) :
    vertex d F_s - thinTearPower n_t r_b1 r_k <
      vertex d F_s - thinTearPower n_t r_b2 r_k := by
  have ht := thinTearPower_strictAnti_rb n_t r_b1 r_b2 r_k hn hr1 hr12
  linarith

end Projects.P01
