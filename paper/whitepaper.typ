#import "opto_paper.typ": opto_paper, R

#let data = json("../evidence/results.json")

#show: opto_paper.with(
  title: "Formal Verification of Coupled Contact-Lens First-Trial Optics: Proved Failure Regimes of Clinical Rules of Thumb, Independent Real-Ray Analysis, and Discrete Catalog Selection",
  header_title: "Coupled Contact-Lens First-Trial Optics & Heuristic Failure Bounds",
  subtitle: "Machine-Checked Lean 4.12.0 Optical Core, Independent Non-Paraxial Snell Analysis, and 16 CFR §315.2 Discrete Catalog Separation",
  authors: ("Christopher Hamilton, O.D.",),
  affiliations: ("Hamilton Eye, Brandon, Florida, USA", "christopherhamiltonresearch@gmail.com"),
  date: "December 9, 2026",
  keywords: (
    "contact lens optics",
    "formal verification",
    "Lean 4",
    "FormalGen",
    "vertex distance",
    "power vectors",
    "LARS rotation",
    "spherical aberration",
    "16 CFR 315.2",
  ),
  abstract: [
    Routine contact-lens prescribing relies on clinical heuristics—including the ±4.00 D vertex-cutoff threshold, separate sphere/cylinder vertexing, the linear SAM-FAP tear-lens approximation (0.05 mm = 0.25 D), and paraxial power transfer—whose failure boundaries can exceed a 0.25 D prescribing step. We apply the FormalGen compositional verification framework (Lean 4.12.0 with Mathlib, zero `sorry`, standard Lean axioms only) alongside an independent float64 JAX ray-transfer and non-paraxial vector Snell ray-tracing study to formally verify a coupled contact-lens first-trial optical core (meridional vertex transfer, Thibos power vectors, LARS toric rotation compensation, thin and thick Gullstrand tear-lens optics, and concentric multifocal pupil-weighted power). Unmodified upstream FormalGen verifies a 3-map coupled static model (#R(data, "fg_num_theorems") theorems; #R(data, "fg_num_axioms_audited") audited declarations), linked directly via #R(data, "bridge_identity_theorems") Lean identity bridges (plus #R(data, "bridge_corollary_theorems") corollaries) importing the emitted FormalGen proof module to #R(data, "core_p01_theorems") shared optics theorems. Within proved domains, Lean witnesses establish a vertex shift >0.20 D at +4.00 D (12 mm; exact #R(data, "vertex_4D_12mm_shift_D") D), a naive-vs.-meridional cylinder error >0.25 D at −6.00 −2.00 (12 mm; exact #R(data, "meridional_vs_naive_m6_m2_D") D), and an in-domain steep-cornea SAM-FAP error >0.47 D at r_K = 7.3 mm, r_b = 7.0 mm (exact #R(data, "sam_fap_steep_7p3_err_D") D). Independent non-paraxial Snell tracing distinguishes isolated in-air marginal longitudinal spherical aberration (#R(data, "air_sa_m10_7mm_D") D at 7 mm for a −10.00 D spherical GP lens) from tear-index-matched on-eye pupil-weighted defocus (#R(data, "oneye_mean_m10_7mm_D") D mean, #R(data, "oneye_marg_m10_7mm_D") D marginal at 7 mm). Finally, we separate continuous optical targets from discrete parameter tuples representing the lens-parameter subset of 16 CFR §315.2, property-tested across #R(data, "sku_cases_tested") fixtures with #R(data, "sku_mismatches") mismatches against exhaustive enumeration.
  ],
  epistemic_note: [
    Lean 4 proves internal mathematical, dimensional, and domain-preservation consistency of the declared optical equations. Independent JAX ABCD and non-paraxial Snell traces verify numerical implementation and quantify paraxial-to-real-ray departure. Property tests verify discrete catalog selection over a synthetic demo catalog. None of these replaces on-eye clinical fitting: central keratometry omits full-chord corneal sagittal height (SAG) and HVID, lid-driven toric rotation requires slit-lamp verification, and multifocal visual performance requires patient-specific pupillometry and over-refraction.
  ],
  coi_note: [
    The author is a practicing optometrist developing separately licensed clinical contact-lens calculation software. The formally verified mathematical core, Lean 4 proof artifacts, independent validation scripts, and synthetic-catalog demo described here are released openly under Apache-2.0 for peer verification; commercial multi-brand catalog feeds and OEM integrations are maintained separately outside this public release.
  ],
)

= Introduction

Empirical first-trial contact lens selection is one of the highest-frequency mathematical workflows in clinical optometry. Despite its routine appearance, errors in clinical calculators arise from two distinct sources: (1) _mathematical and implementation defects_—silent sign flips in LARS toric rotation, separate vertexing of sphere and cylinder, mixing spectacle-plane and corneal-plane powers without plane transfer, or linearizing nonlinear corneal curvature formulas—and (2) _unobserved ocular anatomy and dynamics_, including full-chord corneal sagittal height differences across soft lens designs (van der Worp & Mertz, 2015), eyelid-driven toric rotation, and individual pupil size under clinical illumination.

Recent advances in compositional scientific verification—specifically the FormalGen framework (Marom & Buehler, 2026)—make it possible to compile physical law chains into machine-checked Lean 4 proofs audited strictly against standard mathematical axioms (`propext`, `Classical.choice`, `Quot.sound`) while testing predictions against independent numerical solvers. Here we construct and formally verify a reusable contact-lens optics library, prove exact in-domain error bounds on routine clinical heuristics, and compare paraxial predictions against exact non-paraxial Snell refraction both in air and on the eye.

= Formal Mathematical Model and Proved Theorems

All FormalGen native static proof artifacts use exact SI units (`m`, `1/m`, dimensionless `1`), leaving upstream FormalGen (`84c9d2a5`, Apache-2.0) completely unmodified.

== Coupled Three-Map FormalGen Static Composition and Direct Lean Bridge

We encode the coupled clinical chain from spectacle-plane principal meridians and near add $(F_s, C_s, A_c)$ through (1) exact meridional vertex transfer at distance $d$, (2) thin tear-lens compensation between back optic zone radius $r_b$ and corneal radius $r_k$ ($n_t = 1.336$), and (3) two-zone center-near concentric multifocal pupil area weighting ($r_c <= r_p$):

$ F_"c1" = F_s / (1 - d F_s), quad C_c = (F_s + C_s) / (1 - d (F_s + C_s)) - F_"c1", quad F_"cl" = F_"c1" - (n_t - 1) (1 / r_b - 1 / r_k), quad F_"eff" = F_"cl" + A_c (r_c / r_p)^2. $

Unmodified upstream `formalgen.verification.verify(..., representation="static_maps")` compiled and audited #R(data, "fg_num_theorems") theorems and #R(data, "fg_num_axioms_audited") categorical, domain, and unit declarations with `accepted = True` and zero `sorry` or custom axioms. Companion Lean modules directly import the emitted FormalGen proof module and prove #R(data, "bridge_identity_theorems") identity bridges directly on the generated `LeanStaticComposition.Candidate` object (`bridge_candidate_effective_power`, `bridge_candidate_corneal_cyl`) plus #R(data, "bridge_corollary_theorems") derived domain corollaries, eliminating manual transcription gaps between FormalGen and the domain optics theorems.

== Proved Clinical Rule-of-Thumb Failure Bounds (Lean 4.12.0)

Beyond categorical wiring, the companion Lean modules prove #R(data, "core_p01_theorems") domain-specific optical theorems (all audited strictly within `{propext, Classical.choice, Quot.sound}`):

#figure(
  table(
    columns: (auto, 1fr, auto),
    inset: 6pt,
    stroke: 0.4pt + luma(170),
    fill: (x, y) => if y == 0 { rgb("#e9eff5") } else { none },
    [*Lean Theorem*], [*Proved Statement (in Lean 4.12.0)*], [*Numeric Value at Witness*],
    [`vertex_4D_bound` & `witness`], [For $abs(F) <= 4$ D and $d <= 12$ mm, $abs(V(d, F) - F) < 0.21$ D; proved witness $> 0.20$ D exceeds the $0.125$ D half-step threshold], [$+4.00$ D @ 12 mm: +#R(data, "vertex_4D_12mm_shift_D") D],
    [`meridional_vs_naive_cyl_error` & `witness`], [Closed-form error between meridional $V(d, S+C) - V(d, S)$ and naive $V(d, C)$; proved witness $> 0.25$ D], [$-6.00 space -2.00$: #R(data, "meridional_vs_naive_m6_m2_D") D],
    [`pv_transpose` & `injective`], [Thibos (1997) $(M, J_0, J_45)$ invariance under transposition and uniqueness in canonical minus-cylinder form], [Exact identity for all $(S, C, alpha)$],
    [`rotation_residual_cyl` & `lars`], [Cylinder $C$ rotated by $theta$ leaves $M=0$ and $C_"res" = 2 abs(C) abs(sin theta)$; correct LARS cancels residual; wrong sign yields $2 abs(C) abs(sin 2 theta)$], [$-2.00$ D @ $10 degree$: #R(data, "rot_10deg_2D_res_D") D (wrong LARS: #R(data, "lars_wrong_10deg_2D_res_D") D)],
    [`sam_fap_rule_error_bound` & `steep_witness`], [For $r_b, r_k in [7.0, 8.6]$ mm and $abs(Delta r) <= 0.3$ mm, error $<= 0.56$ D; proved in-domain witness ($r_b = 7.0$, $r_k = 7.3$ mm) $> 0.47$ D], [$r_k = 7.3$ mm, $r_b = 7.0$ mm: #R(data, "sam_fap_steep_7p3_err_D") D],
    [`gp_residual_astig_error`], [Spherical GP residual $J_"res" = J_"rx" - rho J_K$ with $rho = (n_t - 1)/(n_k - 1) =$ #R(data, "gp_rho_value"); assuming $rho = 1$ errs by $abs(1 - rho) abs(J_K)$], [$C_K = 2.00$ D ($abs(J_K)=1.00$ D): $Delta J =$ #R(data, "gp_rho1_J_err_2D_D") D ($Delta C =$ #R(data, "gp_rho1_cyl_err_2D_D") D)],
    [`two_zone_center_near_mono`], [Area-weighted concentric center-near power stays in $[F_"cl", F_"cl" + A_c]$ and is non-increasing ($<=$) under pupil dilation], [Exact mean-square variance split],
  ),
  caption: [Non-trivial Lean 4.12.0 contact-lens optics theorems with strictly in-domain proved witnesses.],
)

#figure(
  image("../evidence/fig1_heuristic_errors.png", width: 96%),
  caption: [(A) Exact discrepancy between meridional and naive separate cylinder vertexing at $d = 12$ mm, crossing $0.25$ D at $-6.00 space -2.00$ (#R(data, "meridional_vs_naive_m6_m2_D") D) and reaching #R(data, "meridional_vs_naive_m10_m3_D") D at $-10.00 space -3.00$. (B) Curvature-dependent error of the linear SAM-FAP rule strictly inside the proved domain ($r_b = r_k - 0.30$ mm for $r_k in [7.3, 8.6]$ mm, so $r_b in [7.0, 8.3]$ mm): #R(data, "sam_fap_steep_7p3_err_D") D at $r_k = 7.3$ mm and #R(data, "sam_fap_flat_8p6_err_D") D at $r_k = 8.6$ mm, staying below the Lean-proved $0.56$ D upper bound.],
)

= Independent Numerical Verification and Non-Paraxial Ray-Tracing Study

All numerical gates and analytical witnesses were declared in `expected.json` before executing the study inside a network-isolated `bwrap` sandbox. An AST import test verifies that the float64 JAX oracle (`fgo/jaxoptics/ray_oracle.py`) shares zero imports with production `fgo.optics`.

== Algebraic Implementation Check and Small-Angle Snell Convergence

Across #R(data, "n_abcd_cases") deterministic float64 clinical prescriptions ($F in [-16, +12]$ D, $d in [0, 18]$ mm), production `fgo.optics` agreed with an independent `2x2` ABCD ray-transfer matrix implementation within bounded relative error $|Delta F| / (1 + |F|) <=$ #R(data, "max_abcd_rel_err") (dimensionless; checks implementation equivalence rather than new physics). To test paraxial assumptions against exact non-paraxial physics, vector Snell rays were traced through an in-air thick tear slab ($r_b = 7.5$ mm, $r_k = 8.0$ mm, $v = 250 space mu "m"$) across three ray-height refinements, converging quadratically to the closed-form Gullstrand equivalent power:

- At $r / r_b = 10^(-1)$: $abs(Delta F) =$ #R(data, "snell_parax_err_1e1_D") D
- At $r / r_b = 10^(-2)$: $abs(Delta F) =$ #R(data, "snell_parax_err_1e2_D") D
- At $r / r_b = 10^(-3)$: $abs(Delta F) =$ #R(data, "snell_parax_err_1e3_D") D (gate: $<= 10^(-4)$ D)

Independent JAX radial area quadrature (`u = (r/R_p)^2`) matched the closed-form two-zone multifocal theorem to #R(data, "mf_quad_err_4096_D") D on dyadic boundaries (`N = 4096`) and converged monotonically on non-dyadic boundaries ($r_c = 1.5$ mm, $R_p = 2.5$ mm) from #R(data, "mf_nd_err_256_D") D (`N = 256`) to #R(data, "mf_nd_err_1024_D") D (`N = 1024`) to #R(data, "mf_nd_err_4096_D") D (`N = 4096`).

== Isolated In-Air vs. Tear-Matched On-Eye Spherical Aberration

Evaluating spherical gas-permeable lenses ($r_"back" = 7.8$ mm, $n = 1.44$, realistic center thickness $0.18$ mm for minus lenses and $0.38$ mm for plus lenses) reveals a crucial physical distinction between bench lensometry in air and on-eye wear where tears ($n_t = 1.336$) neutralize most back-surface refractive index step (reducing back-surface power from $-56.4$ D in air to $-13.3$ D on tear film):

- *Isolated in-air marginal longitudinal spherical aberration (bench/lensometer regime):* At $-10.00$ D nominal back-vertex power, marginal ray shift reaches #R(data, "air_sa_m10_3mm_D") D (3 mm), #R(data, "air_sa_m10_5mm_D") D (5 mm), and #R(data, "air_sa_m10_7mm_D") D (7 mm); at $+8.00$ D, the 7 mm in-air marginal shift is #R(data, "air_sa_p8_7mm_D") D.
- *On-eye GP + tear ($n = 1.336$, $50 space mu "m"$) + anterior cornea ($n = 1.376$, $r_K = 7.8$ mm) relative to bare cornea:* Tear index-matching cuts the shift substantially—at $-10.00$ D and a 7 mm pupil, pupil-area-weighted mean defocus shift is #R(data, "oneye_mean_m10_7mm_D") D (#R(data, "oneye_mean_m10_3mm_D") D at 3 mm, #R(data, "oneye_mean_m10_5mm_D") D at 5 mm; marginal ray shift #R(data, "oneye_marg_m10_7mm_D") D). At $+8.00$ D and 7 mm, on-eye pupil-weighted mean shift is #R(data, "oneye_mean_p8_7mm_D") D (marginal #R(data, "oneye_marg_p8_7mm_D") D).

Thus, while isolated in-air focimetry exaggerates spherical aberration on high-power spherical GPs, even tear-matched on-eye optics exhibit measurable ($>0.25$ D) pupil-weighted departure on high-power spherical designs at large pupils, bounding where paraxial formulas cease to describe full-pupil focus.

#figure(
  image("../evidence/fig2_snell_breakdown.png", width: 96%),
  caption: [(A) Isolated in-air marginal longitudinal spherical aberration of spherical GP lenses ($r_"back" = 7.8$ mm, $n = 1.44$). (B) Tear-index-matched on-eye pupil-area-weighted mean defocus shift relative to the bare cornea ($n_t = 1.336$, $n_"cornea" = 1.376$), showing dramatic attenuation by the tear interface yet measurable $>0.25$ D shift on high-power spherical lenses at large pupils.],
)

= Discrete Catalog Separation (`16 CFR §315.2` Lens Parameters)

Under the U.S. Contact Lens Rule (`16 CFR §315.2`), a complete prescription includes patient, prescriber, and expiration fields alongside discrete lens parameters (manufacturer/material, base curve, diameter, and power). Our software isolates the continuous optical target from a discrete SKU tuple registry storing only the lens-parameter subset (leaving patient/prescriber/expiration data to clinical EHR systems) so unstocked parameter combinations are never fabricated by rounding onto Cartesian grids. Across #R(data, "sku_cases_tested") deterministic synthetic-catalog test fixtures spanning #R(data, "sku_catalog_size") discrete demo SKUs (plus out-of-range inputs), automated property tests and an exhaustive brute-force enumerator oracle recorded #R(data, "sku_mismatches") mismatches for catalog membership, minimum Thibos power-vector residual, transposition invariance, idempotency at $d = 0$, and explicit `no_match` out of range.

= Verification Scope, Limitations, and Proposed Bench Validation

#figure(
  table(
    columns: (auto, 1fr),
    inset: 6pt,
    stroke: 0.4pt + luma(170),
    fill: (x, y) => if y == 0 { rgb("#e9eff5") } else { none },
    [*Epistemic Layer*], [*Scope & Verification Status in This Study*],
    [Mathematically Proved (Lean 4.12.0)], [Internal algebraic, dimensional, monotonicity, transposition, LARS sign, in-domain SAM-FAP bound/witness, and multifocal dilation-bound consistency of the declared equations, directly bridged to the FormalGen-emitted `Candidate` object (zero `sorry`; standard axioms only).],
    [Numerically Verified & Property-Tested], [#R(data, "n_abcd_cases")-case ABCD implementation check ($<=$ #R(data, "max_abcd_rel_err")), 3-level Snell convergence ($<=$ #R(data, "snell_parax_err_1e3_D") D), quadrature convergence, in-air vs. tear-matched on-eye spherical aberration comparison, and #R(data, "sku_cases_tested")-case brute-force catalog selector verification (#R(data, "sku_mismatches") mismatches).],
    [Requires Bench / Clinical Validation], [Real on-eye fit accuracy depends on unmeasured corneal sagittal height (SAG/HVID), eyelid-driven toric rotation, tear-film dehydration, GP flexure, crystalline-lens internal aberration, and neural blur adaptation. Proposed next step: physical lensometer/focimeter bench check of rotated torics and high-power GP lenses, followed by a de-identified retrospective first-trial fit-rate audit with an independent academic contact-lens laboratory.],
  ),
  caption: [Explicit separation of formally proved mathematics, numerical/property checks, and unvalidated clinical factors.],
)

= References

1. Marom, L., & Buehler, M. J. (2026). FormalGen: Agentic formalization and verification of physical mechanisms for compositional design. _arXiv:2611.41809_, `https://github.com/lamm-mit/FormalGen` (Apache-2.0).
2. Thibos, L. N., Wheeler, W., & Horner, D. (1997). Power vectors: an application of Fourier analysis to the description and statistical analysis of refractive error. _Optometry and Vision Science_, 74(6), 367–375. DOI: `10.1097/00006324-199706000-00019`, PMID: `9255814`.
3. van der Worp, E., & Mertz, C. (2015). Sagittal height differences of frequent replacement silicone hydrogel contact lenses. _Contact Lens and Anterior Eye_, 38(3), 157–162. DOI: `10.1016/j.clae.2015.01.004`, PMID: `25704462`.
4. U.S. Federal Trade Commission. Contact Lens Rule, _16 CFR Part 315_ (§315.2 Definitions), Code of Federal Regulations.
