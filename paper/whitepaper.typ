// Compile from the repository root: typst compile --root . --creation-timestamp 1797465600 paper/whitepaper.typ paper/whitepaper.pdf
#import "opto_paper.typ": opto_paper, R, doi_link, toprule, midrule, bottomrule

#let data = json("../evidence/results.json")
#let expected = json("../evidence/expected.json")

// Gate limits come from the receipts. A missing or repeated gate aborts compilation.
#let gate(check_id) = {
  let hits = data.checks.filter(c => c.check_id == check_id)
  assert.eq(hits.len(), 1, message: "Gate not found exactly once in receipts: " + check_id)
  hits.first()
}
#let pow10(x) = $10^(#int(calc.round(calc.log(x))))$
#let sci(value) = {
  let (mantissa, exponent) = value.split("e")
  $#mantissa times 10^(#int(exponent))$
}

// Print the magnitude of a stored float with a fixed number of decimals.
#let fixed(x, digits) = {
  let unit = calc.pow(10, digits)
  let scaled = int(calc.round(calc.abs(x) * unit))
  let fraction = str(calc.rem(scaled, unit))
  str(calc.quo(scaled, unit)) + "." + "0" * (digits - fraction.len()) + fraction
}
#let snell(power, kind, pupil) = {
  let row = data.breakdown_rows.find(r => r.nominal_bvp_D == power)
  fixed(row.at(kind + "_" + str(pupil) + "mm_D"), 3)
}

// The stored Snell rows must reproduce every headline value.
#for (power, tag) in ((-10, "m10"), (8, "p8")) {
  for (kind, prefix) in (("air_marg", "air_sa"), ("oneye_marg", "oneye_marg"), ("oneye_mean", "oneye_mean")) {
    for pupil in (3, 5, 7) {
      let key = prefix + "_" + tag + "_" + str(pupil) + "mm_D"
      if key in data { assert.eq(snell(power, kind, pupil), R(data, key)) }
    }
  }
}
// The spherical-aberration section states that the 7 mm mean shift passes 0.25 D exactly when the power is at least 4 D.
#assert(data.breakdown_rows.all(r => (calc.abs(r.nominal_bvp_D) >= 4) == (calc.abs(r.oneye_mean_7mm_D) > 0.25)))

// Theorem counts come from the Lean sources and must match the receipts where a receipt exists.
#let count_lines(path, prefix) = read(path).matches(regex("(?m)^" + prefix + " ")).len()
#let core_count(module) = count_lines("../lean/OptoFormalCore/" + module + ".lean", "theorem")
#let core_total = ("Vergence", "PowerVector", "TearLens", "Multifocal").map(core_count).sum()
#assert.eq(count_lines("../lean/FormalGenP01Certificate.lean", "theorem"), data.fg_num_theorems)
#assert.eq(count_lines("../lean/FormalGenP01Certificate.lean", "#print axioms"), data.fg_num_axioms_audited)
#assert.eq(
  count_lines("../lean/Projects/P01.lean", "theorem"),
  data.bridge_identity_theorems + data.bridge_corollary_theorems,
)

#show: opto_paper.with(
  title: "Formal Verification of Coupled Contact-Lens First-Trial Optics",
  running_title: "Coupled Contact-Lens First-Trial Optics",
  subtitle: [Proved Failure Regimes of Clinical Rules of Thumb, Independent Real-Ray Analysis, and Discrete Catalog Selection],
  authors: ("Christopher Hamilton, O.D.",),
  affiliations: ("Hamilton Eye, Brandon, Florida, USA",),
  orcid: "0009-0007-5367-8615",
  email: "christopherhamiltonresearch@gmail.com",
  date: "December 17, 2026 (v1.1.0; first released December 9, 2026)",
  doi: "10.5281/zenodo.25330542",
  concept_doi: "10.5281/zenodo.25052788",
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
    First-trial contact-lens selection relies on clinical shortcuts: a ±4.00 D cutoff for vertex compensation, separate vertexing of sphere and cylinder, a linear tear-lens rule (0.05 mm = 0.25 D), and paraxial power transfer. We formalize the coupled optics in Lean 4 with the FormalGen framework and prove error bounds and in-domain witnesses for the first three shortcuts. At a 12 mm vertex distance, the vertex shift exceeds 0.20 D at +4.00 D (computed value #R(data, "vertex_4D_12mm_shift_D")~D), and separate cylinder vertexing errs by more than 0.25 D at −6.00 −2.00 (#R(data, "meridional_vs_naive_m6_m2_D")~D). The linear tear-lens rule errs by more than 0.47 D for a 7.0 mm back optic zone radius on a 7.3 mm cornea (#R(data, "sam_fap_steep_7p3_err_D")~D). Exact Snell ray tracing then tests the fourth shortcut. For a −10.00 D spherical gas-permeable lens and a 7 mm pupil, the marginal ray departs from paraxial power by #R(data, "air_sa_m10_7mm_D")~D in air and by #R(data, "oneye_marg_m10_7mm_D")~D on a model eye with a tear film, where the pupil-weighted mean departure is #R(data, "oneye_mean_m10_7mm_D")~D. We also separate the continuous optical target from a discrete registry of the lens parameters named in 16~CFR~§315.2. Across #R(data, "sku_cases_tested") synthetic test cases, property tests and exhaustive enumeration of a demo catalog find #R(data, "sku_mismatches") mismatches. The proofs establish properties of the stated equations, and the ray traces test their numerical implementation. Neither replaces on-eye fitting, slit-lamp evaluation, or over-refraction.
  ],
)

= Introduction

Choosing a first trial contact lens is a routine calculation in clinical optometry, and errors enter it from two distinct sources. The first is mathematical and implementation defects. Examples are a silent sign flip in LARS (left add, right subtract) toric rotation, separate vertexing of sphere and cylinder, mixing spectacle-plane and corneal-plane powers without plane transfer, and linearizing nonlinear corneal curvature formulas. The second is unobserved ocular anatomy and dynamics. These include sagittal height, which differs across soft lens designs @vanderworp2015, eyelid-driven toric rotation, and individual pupil size under clinical illumination.

This paper addresses the first source. Clinical shortcuts such as the ±4.00 D vertex cutoff and the linear SAM-FAP (steeper add minus, flatter add plus) tear-lens rule are approximations, and their error depends on the prescription and the cornea. We ask where that error becomes comparable to a 0.25 D prescribing step or its 0.125 D half-step.

The FormalGen framework @marom2026 compiles chains of physical laws into machine-checked Lean 4 proofs. It audits the proofs against the standard axioms `propext`, `Classical.choice`, and `Quot.sound`, while independent numerical solvers test the predictions. We use it to build a reusable contact-lens optics library and to prove in-domain error bounds for routine clinical shortcuts. We then compare paraxial predictions with exact, non-paraxial Snell refraction in air and on a model eye. Finally, we separate the continuous optical target from the discrete catalog of lenses that can be ordered.

= Formal Model

== Coupled Three-Map Chain

The model takes the spectacle-plane principal powers and the near add $(F_s, C_s, A_c)$ through three maps. The first is exact meridional vertex transfer over the distance $d$. The second is thin tear-lens compensation between the back optic zone radius $r_b$ and the corneal radius $r_k$, with tear index $n_t$. The third is area weighting of a two-zone, center-near multifocal with near-zone radius $r_c$ inside a pupil of radius $r_p >= r_c$:

$ F_"c1" = F_s / (1 - d F_s), quad C_c = (F_s + C_s) / (1 - d (F_s + C_s)) - F_"c1", \
  F_"cl" = F_"c1" - (n_t - 1) (1 / r_b - 1 / r_k), quad F_"eff" = F_"cl" + A_c (r_c / r_p)^2. $

All FormalGen quantities use SI units (m, 1/m, or dimensionless 1). The declared domain is $0 <= d <= 20$ mm, $1.3 <= n_t <= 1.4$, $6 <= r_b, r_k <= 10$ mm, $0.5 <= r_c <= 2.5$ mm, $1 <= r_p <= 4$ mm, and $A_c >= 0$. Both vertex denominators ($1 - d F_s$ and $1 - d (F_s + C_s)$) must be positive; the separate-vertexing comparison below also requires $1 - d C_s != 0$. Every numerical result below uses $n_t = 1.336$.

Unmodified upstream FormalGen (commit `84c9d2a5`, Apache-2.0) accepts this chain through `formalgen.verification.verify(..., representation="static_maps")`. The emitted artifact contains #R(data, "fg_num_theorems") theorems and audits the axioms of #R(data, "fg_num_axioms_audited") categorical, domain, and unit declarations, with `accepted = True`, zero `sorry`, and no custom axioms. These theorems cover definedness, domain preservation, nonempty domains, unit consistency, and equality between the composed maps and a frozen reference formula. They do not bound any clinical error.

The companion module `Projects.P01` imports the emitted proof module, republished under its own namespace, and links it to our shared optics library. The #R(data, "bridge_identity_theorems") identity bridges are stated directly on the generated `Candidate` object. `bridge_candidate_effective_power` identifies its effective power with the library's area-weighted mean, and `bridge_candidate_corneal_cyl` identifies its corneal cylinder with the library's meridional vertex difference. These bridges remove manual transcription between FormalGen and the library theorems. Of the #R(data, "bridge_corollary_theorems") companion corollaries, `corollary_certified_multifocal_bounds` proves $F_"cl" <= F_"eff" <= F_"cl" + A_c$ directly on `Candidate`, while `corollary_steeper_bc_reduces_cl_power` proves on real-valued inputs that a steeper back optic zone radius strictly lowers the required lens power.

== Proved Failure Bounds

The shared library, `OptoFormalCore`, contains #core_total theorems: #core_count("Vergence") on vergence, #core_count("PowerVector") on power vectors, #core_count("TearLens") on tear-lens optics, and #core_count("Multifocal") on multifocal weighting. @tbl:theorems lists the clinically relevant results. Each Lean witness proves an inequality. The computed values come from the production Python functions, evaluated at the same inputs and rounded for display.

#figure(
  {
    show table: set text(size: 8.5pt)
    table(
      columns: (1.82in, 1fr, 1.56in),
      inset: (x: 4.5pt, y: 2.3pt),
      align: left + top,
    toprule,
    table.header([*Lean theorem*], [*Proved statement*], [*Computed value*]),
    midrule,
    [`vertex_4D_bound` \ `vertex_4D_witness`],
    [With $V(d, F) = F\/(1 - d F)$, $abs(V(d, F) - F) < 0.21$ D whenever $abs(F) <= 4$ D and $0 <= d <= 12$ mm. At +4.00 D and 12 mm the shift is $> 0.20$ D, which exceeds the 0.125 D half-step.],
    [+4.00 D at 12 mm: \ +#R(data, "vertex_4D_12mm_shift_D")~D],
    [`meridional_vs_naive_cyl_error` \ `meridional_vs_naive_cyl_witness`],
    [Closed form for the meridional cylinder $V(d, S + C) - V(d, S)$ minus the separately vertexed cylinder $V(d, C)$ whenever $1 - d S != 0$, $1 - d(S + C) != 0$, and $1 - d C != 0$. The magnitude is $> 0.25$ D at the witness.],
    [−6.00 −2.00 at 12 mm: \ #R(data, "meridional_vs_naive_m6_m2_D")~D],
    [`pv_transpose` \ `pv_minus_cyl_injective`],
    [The Thibos vector $(M, J_0, J_45)$ is invariant under transposition. It determines $(S, C, alpha)$ uniquely when $C < 0$ and $0 <= alpha < pi$.],
    [Exact identity],
    [`rotation_residual_cyl` \ `lars_exact_cancel` \ `lars_wrong_sign_doubled`],
    [A cylinder $C$ rotated by $theta$ leaves $M = 0$ and a residual cylinder $2 abs(C) abs(sin theta)$. The correct LARS adjustment cancels the residual. The wrong sign doubles the angle and leaves $2 abs(C) abs(sin 2 theta)$.],
    [−2.00 D at 10°: #R(data, "rot_10deg_2D_res_D")~D \ Wrong sign: #R(data, "lars_wrong_10deg_2D_res_D")~D],
    [`sam_fap_rule_error_bound` \ `sam_fap_steep_witness`],
    [With $n_t = 1.336$, the linear rule errs by $<= 0.56$ D whenever $r_b$ and $r_k$ lie in $[7.0, 8.6]$ mm and $abs(r_k - r_b) <= 0.3$ mm. The error is $> 0.47$ D at the in-domain witness.],
    [$r_b = 7.0$, $r_k = 7.3$ mm: \ #R(data, "sam_fap_steep_7p3_err_D")~D],
    [`gp_residual_astig_error`],
    [For a spherical gas-permeable lens, $J_"res" = J_"rx" - rho J_K$ with $rho = (n_t - 1)\/(n_k - 1)$. Assuming $rho = 1$ errs by exactly $abs(1 - rho) abs(J_K)$.],
    [$rho =$ #R(data, "gp_rho_value") ($n_k = 1.3375$) \ $C_K = 2.00$ D: $Delta J =$ #R(data, "gp_rho1_J_err_2D_D")~D \ $2 Delta J =$ #R(data, "gp_rho1_cyl_err_2D_D")~D (aligned)],
    [`two_zone_center_near_mono` \ `mean_square_decomp`],
    [If the center power is at least the outer power, the area-weighted power stays between the two and is non-increasing ($<=$) as the pupil dilates beyond $r_c$. The mean-square error splits exactly into squared bias plus variance.],
    [Exact formula and \ bounds],
    bottomrule,
    )
  },
  caption: [Clinically relevant theorems of the shared Lean 4.12.0 optics library. Every numerical witness lies inside the domain of the matching bound. The middle column is proved in Lean. The right column is computed in Python at the stated inputs, where $C_K$ is the corneal astigmatism, $abs(J_K) = C_K\/2$ is its power-vector magnitude, and $n_k$ is the keratometric index.],
) <tbl:theorems>

Power vectors follow #cite(<thibos1997>, form: "prose"). The remaining theorems prove that vertex transfer composes and inverts wherever its denominators are nonzero, that it preserves sign and is strictly increasing wherever they are positive, that the cylinder axis has period $pi$, and that weighted means stay within the range of their inputs. For thick tear lenses, they give the exact change in Gullstrand power when the vault changes.

@fig:heuristics shows how the two largest errors vary. Separate cylinder vertexing has no error at plano and grows with the magnitude of the sphere. At −10.00 −3.00 the error reaches #R(data, "meridional_vs_naive_m10_m3_D")~D. The linear tear-lens rule is most wrong on steep corneas. For a lens 0.30 mm steeper than the cornea, the error is #R(data, "sam_fap_steep_7p3_err_D")~D at $r_k = 7.3$ mm but only #R(data, "sam_fap_flat_8p6_err_D")~D at $r_k = 8.6$ mm. By contrast, assuming $rho = 1$ for a spherical gas-permeable lens changes the predicted residual astigmatism by at most a cylinder-equivalent vector error bound of $2 Delta J =$ #R(data, "gp_rho1_cyl_err_2D_D")~D when corneal astigmatism is 2.00 D (attained when axes align; scalar cylinder magnitude change depends on relative axis).

#figure(
  image("figures/fig1_heuristic_errors.pdf", width: 100%),
  caption: [Errors of two clinical shortcuts. (a) Absolute difference between meridional and separate cylinder vertexing at $d = 12$ mm for three spectacle cylinders. Points mark −6.00 −2.00 (#R(data, "meridional_vs_naive_m6_m2_D")~D) and −10.00 −3.00 (#R(data, "meridional_vs_naive_m10_m3_D")~D). Horizontal lines mark a 0.25 D prescribing step and its 0.125 D half-step. (b) Absolute error of the linear tear-lens rule for lenses 0.15 and 0.30 mm steeper than the cornea, plotted only where $r_b$ and $r_k$ both lie in $[7.0, 8.6]$ mm. Points mark $r_k = 7.3$ mm (#R(data, "sam_fap_steep_7p3_err_D")~D) and $r_k = 8.6$ mm (#R(data, "sam_fap_flat_8p6_err_D")~D) for the 0.30 mm curve. The error falls to zero near 8.3 mm, where the rule changes from underestimating to overestimating the tear power. The solid line is the bound proved in Lean (0.56 D).],
) <fig:heuristics>

= Numerical Verification

The gate tolerances and #expected.frozen_analytical_predictions.len() analytical predictions were declared in `expected.json` before the study ran inside a network-isolated `bwrap` sandbox. This ordering is reported by the author and is not independently timestamped. The float64 JAX oracle (`fgo/jaxoptics/ray_oracle.py`) shares no imports with the production package `fgo.optics`, which a syntax-tree import test enforces. All #data.checks.len() numerical gates pass, and the analytical predictions match within #pow10(gate("frozen_analytical_predictions_all_match").limit).

== Implementation and Convergence

*Vertex transfer.* Over #R(data, "n_abcd_cases") seeded random prescriptions ($F in [-16, +12]$ D, $d in [0, 18]$ mm), the production code agrees with an independent $2 times 2$ ABCD ray-transfer implementation. The maximum bounded relative error $abs(Delta F)\/(1 + abs(F))$, with $F$ the transferred power, is $approx$ #sci(R(data, "max_abcd_rel_err")) (under $2.99 times 10^(-16)$, dimensionless; gate #pow10(gate("abcd_4096_paraxial").limit)\; a separate thick-tear ABCD check passes the same gate). The ABCD product reduces to the same closed form, so this test checks equivalence of implementations rather than new physics.

*Snell convergence.* We trace exact vector Snell rays through a thick tear slab in air ($r_b = 7.5$ mm, $r_k = 8.0$ mm, vault 250 µm) at three relative ray heights. The result converges quadratically to the closed-form Gullstrand equivalent power. The absolute error is $approx$ #R(data, "snell_parax_err_1e1_D")~D at $r\/r_b = 10^(-1)$, $approx$ #R(data, "snell_parax_err_1e2_D")~D at $10^(-2)$, and $approx$ #R(data, "snell_parax_err_1e3_D")~D (under 0.0000038 D) at $10^(-3)$, where the gate is #pow10(gate("snell_paraxial_convergence_1e3").limit)~D.

*Pupil quadrature.* Independent JAX quadrature, uniform in the area coordinate $u = (r\/r_p)^2$, reproduces the closed-form two-zone mean. When the zone boundary falls on a grid edge ($r_c = 1.5$ mm, $r_p = 3.0$ mm), the error is zero in float64 at $N = 4096$ (#R(data, "mf_quad_err_4096_D")~D; gate #pow10(gate("annular_quadrature_dyadic").limit)~D). When it does not ($r_c = 1.5$ mm, $r_p = 2.5$ mm), the error falls monotonically from #R(data, "mf_nd_err_256_D")~D at $N = 256$ to #R(data, "mf_nd_err_1024_D")~D at $N = 1024$ and #R(data, "mf_nd_err_4096_D")~D at $N = 4096$.

== Spherical Aberration

Paraxial formulas assign one power to the whole lens, whereas a real spherical lens refracts marginal rays more strongly. We trace spherical gas-permeable lenses (back radius 7.8 mm, $n = 1.44$) with center thicknesses of 0.18 mm for minus lenses and 0.38 mm for plus lenses. The in-air trace reports the marginal back-vertex power minus its paraxial value, which is the bench lensometer setting.

The on-eye trace adds a 50 µm tear film ($n = 1.336$) and a spherical anterior cornea ($n = 1.376$, $r_k = 7.8$ mm). It reports the power induced relative to the bare cornea, minus its paraxial value. The tear film partly neutralizes the back surface, whose power falls from #calc.round((1 - 1.44) / 0.0078, digits: 1)~D in air to #calc.round((1.336 - 1.44) / 0.0078, digits: 1)~D against tears. We report both the marginal shift and the mean over 32 rays that sample the pupil area uniformly.

#figure(
  table(
    columns: (1fr, 1fr, 1.2fr, 1.2fr, 1.4fr),
    align: (center, center, center, center, center),
    toprule,
    table.header(
      [*Lens power (D)*], [*Pupil (mm)*], [*In air, \ marginal ray (D)*], [*On eye, \ marginal ray (D)*], [*On eye, \ pupil-weighted mean (D)*],
    ),
    midrule,
    ..for (power, label) in ((-10, [−10.00]), (8, [+8.00])) {
      for pupil in (3, 5, 7) {
        (
          if pupil == 3 { label } else { [] },
          [#pupil],
          snell(power, "air_marg", pupil),
          snell(power, "oneye_marg", pupil),
          snell(power, "oneye_mean", pupil),
        )
      }
    },
    bottomrule,
  ),
  caption: [Magnitude of the departure from paraxial power for two spherical gas-permeable lenses. Every shift has the same sign as the lens power. The two marginal-ray columns are the like-for-like comparison of air and eye. The last column also averages over the pupil.],
) <tbl:aberration>

@tbl:aberration and @fig:snell show the result. For the −10.00 D lens and a 7 mm pupil, the marginal shift falls from #R(data, "air_sa_m10_7mm_D")~D in air to #R(data, "oneye_marg_m10_7mm_D")~D on the eye. The pupil-weighted mean shift on the eye is #R(data, "oneye_mean_m10_7mm_D")~D. For the +8.00 D lens, the corresponding values are #R(data, "air_sa_p8_7mm_D")~D, #R(data, "oneye_marg_p8_7mm_D")~D, and #R(data, "oneye_mean_p8_7mm_D")~D. The predeclared gate compared the on-eye mean with the in-air marginal value. That comparison combines the effect of the tears with the effect of pupil averaging, so we report the marginal values side by side.

In-air focimetry therefore exaggerates the spherical aberration of high-power spherical lenses, but the effect does not vanish on the eye. At a 7 mm pupil, the mean on-eye shift exceeds 0.25 D for every simulated lens of 4.00 D or more in magnitude, and for neither ±2.00 D lens. This departure limits where a single paraxial power describes full-pupil focus for spherical designs.

#figure(
  image("figures/fig2_snell_breakdown.pdf", width: 100%),
  caption: [Absolute departure from paraxial power for spherical gas-permeable lenses (back radius 7.8 mm, $n = 1.44$), on one shared vertical scale. (a) Marginal ray in air. (b) Marginal ray on the model eye ($n_t = 1.336$, corneal index 1.376), relative to the bare cornea. (c) Pupil-area-weighted mean on the same model eye. Labels give the value for the −10.00 D lens at a 7 mm pupil. The tear film attenuates the shift, yet the pupil mean still exceeds 0.25 D for higher powers at large pupils. Minus and plus lenses have different center thicknesses, so their points are not joined.],
) <fig:snell>

= Catalog Selection

Under the U.S. Contact Lens Rule, 16~CFR~§315.2 @ftc315, a complete prescription includes patient, prescriber, and expiration fields alongside discrete lens parameters: power, material or manufacturer (and, for private-label lenses, the name of the manufacturer, trade name of the private label brand, and equivalent brand name if applicable), base curve or appropriate designation, and diameter when appropriate. Our software computes the continuous optical target first. It then searches a separate registry of discrete stock-keeping units (SKUs) that stores only the lens-parameter subset. Patient, prescriber, and expiration data stay in the clinical health record, so the registry alone is not a complete prescription. Because the selector returns only registry members, it cannot fabricate an unstocked parameter combination by rounding onto a Cartesian grid.

We test the selector on #R(data, "sku_cases_tested") deterministic cases against a synthetic demo catalog of #R(data, "sku_catalog_size") SKUs. Of these, #(data.sku_cases_tested - 1) are seeded prescriptions spread over four lens types, and one is deliberately out of range. An exhaustive enumerator checks catalog membership and the minimum Thibos power-vector residual within fixed acceptance windows. Further property tests check transposition invariance for every seeded case, idempotency at $d = 0$ for matched soft lenses, and an explicit `no_match` for the out-of-range case. The tests record #R(data, "sku_mismatches") mismatches. The enumerator reuses the production optical target, so it verifies the selection step and not the target itself.

= Verification Scope and Limitations

@tbl:scope separates what is proved, what is numerically checked, and what still needs bench or clinical validation.

#figure(
  table(
    columns: (1.35in, 1fr),
    align: left + top,
    toprule,
    table.header([*Evidence layer*], [*Scope and status in this study*]),
    midrule,
    [Mathematically proved \ (Lean 4.12.0)],
    [`FormalGenP01Certificate.lean` (#R(data, "fg_num_theorems") theorems; #R(data, "fg_num_axioms_audited") `#print axioms` checks covering 61 generated and 8 upstream `FormalGen.StaticFamily` declarations, mirrored without audit commands in `Projects.P01FormalGenCert`) proves definedness, domain preservation, dimensional/unit consistency, and reference equality. `Projects.P01` proves two identity bridges and one multifocal-bounds corollary directly on `Candidate`, plus one real-valued steep-base-curve corollary (`corollary_steeper_bc_reduces_cl_power`). Separately in `OptoFormalCore`, #core_total theorems prove algebraic, monotonicity, transposition, LARS sign, in-domain tear-lens bound/witness, and multifocal dilation/variance properties (all zero `sorry`, standard axioms only).],
    [Numerically verified and property-tested],
    [#R(data, "n_abcd_cases")-case vertex ABCD check (max error $approx$ #sci(R(data, "max_abcd_rel_err")), under $2.99 times 10^(-16)$) plus thick-tear ABCD check, three-level Snell convergence ($approx$ #R(data, "snell_parax_err_1e3_D")~D, under 0.0000038 D at $10^(-3)$), quadrature convergence, the comparison of spherical aberration in air and on the eye, and the #R(data, "sku_cases_tested")-case catalog selector check (#R(data, "sku_mismatches") mismatches).],
    [Requires bench or clinical validation],
    [On-eye fit accuracy, which depends on unmeasured sagittal height (SAG) and horizontal visible iris diameter (HVID), eyelid-driven toric rotation, tear-film dehydration, gas-permeable lens flexure, internal aberration of the crystalline lens, and neural blur adaptation.],
    bottomrule,
  ),
  caption: [Explicit separation of proved mathematics, numerical and property checks, and clinical factors that this study does not validate.],
) <tbl:scope>

*What the checks establish.* Lean 4 proves the internal mathematical, dimensional, and domain-preservation consistency of the declared optical equations. The independent ABCD and Snell traces verify the numerical implementation and quantify the departure of real rays from paraxial power. The property tests verify discrete selection over a synthetic demo catalog. The Python code is tested against these equations and is not itself formally verified.

*What they do not replace.* None of these results replaces on-eye clinical fitting. Central keratometry omits full-chord corneal SAG and HVID. Lid-driven toric rotation requires slit-lamp verification. Multifocal visual performance requires patient-specific pupillometry and over-refraction.

*Model limits.* The ray traces use rotationally symmetric spherical surfaces, one lens index, one back radius, and one aligned tear film. They stop at the anterior cornea. Aspheric lens designs or aspheric corneas would change the anterior-cornea values in @tbl:aberration; internal ocular aberrations (crystalline lens and posterior cornea) leave those defined anterior-cornea endpoints unchanged while altering retinal focus and visual performance.

*Axiom audit.* The public tree prints the axioms of all #R(data, "fg_num_axioms_audited") FormalGen declarations and of the #(data.bridge_identity_theorems + data.bridge_corollary_theorems) bridge results. The shared library modules contain no `sorry` and declare no axioms. The release review records a clean axiom audit that includes `sam_fap_steep_witness`, but the public tree has no audit commands for the shared library itself.

= Conclusion and Discussion

Machine-checked results now describe the error of three familiar shortcuts on explicit domains. The ±4.00 D vertex cutoff hides a shift that can exceed a half-step, but within the cutoff and at vertex distances up to 12 mm the shift stays below one 0.25 D step. Separate vertexing of sphere and cylinder passes a full step at −6.00 −2.00. The linear tear-lens rule can err by nearly two steps on a steep cornea, even for a base-curve change of only 0.30 mm.

These results suggest simple design rules for clinical calculators. Transfer each principal meridian separately, and recover the cylinder only after the transfer. Evaluate the tear lens from the two radii instead of a fixed diopter-per-millimeter slope. Keep the continuous target separate from the discrete catalog, and report no match when nothing suitable is stocked. The same analysis shows where precision adds little. For 2.00 D of corneal astigmatism, correcting the index ratio $rho$ changes the predicted cylinder by far less than a 0.25 D step.

Whether better arithmetic improves first-trial success remains an open clinical question. We propose two next steps. The first is a physical lensometer or focimeter bench check of rotated torics and high-power gas-permeable lenses. The second is a de-identified retrospective audit of first-trial fit rates with an independent academic contact-lens laboratory.

= Disclosures and Commercial Availability

*Competing interests.* The author is a practicing optometrist developing separately licensed clinical contact-lens calculation software. The project repository also advertises a paid chairside reference suite that uses the equations described here, together with separate enterprise licensing.

*Open release.* The formally verified mathematical core, Lean 4 proof artifacts, independent validation scripts, and synthetic-catalog demo described here are released openly under Apache-2.0 for peer verification. Commercial multi-brand catalog feeds and original-equipment-manufacturer (OEM) integrations are maintained separately outside this public release.

*Availability.* Code, proofs, and receipts are at #link("https://github.com/hamiltoneyeinc/p01-verified-cl-optics") and on Zenodo (#doi_link("10.5281/zenodo.25330542")\; concept DOI #doi_link("10.5281/zenodo.25052788")). FormalGen is at #link("https://github.com/lamm-mit/FormalGen"). Rebuilding the proofs requires a Lean project with Mathlib, an `OptoFormalCore` aggregate import module, and FormalGen's `Static` module. Rerunning the study script requires the FormalGen driver summary. The public tree does not include these build inputs. The figures (requiring Python 3.12+ with `numpy`, `matplotlib`, and the Liberation Sans font) and this document (Typst 0.15.1) can be regenerated from the repository root:

```bash
python3 paper/make_figures.py
typst compile --root . --creation-timestamp 1797465600 paper/whitepaper.typ paper/whitepaper.pdf
```

*Version history.* Version 1.1.0 revises the text and figures and leaves the v1.0.0 (#doi_link("10.5281/zenodo.25052789")) proofs, study code, and receipts unchanged (note that the preserved `evidence/receipt.json` records an earlier intermediate build PDF digest `5ffdd2f0...`, distinct from the locked v1.0.0 PDF `0200b87e...` and v1.1.0 PDF). It also corrects one count. Version 1.0.0 reported #R(data, "core_p01_theorems") shared library theorems, a number entered by hand in the study script. A direct count of the released Lean sources gives #core_total.

#bibliography("refs.bib", style: "harvard-cite-them-right", title: [References])
