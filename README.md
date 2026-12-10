# Formal Verification of Coupled Contact-Lens First-Trial Optics: Proved Failure Regimes of Clinical Rules of Thumb, Independent Real-Ray Analysis, and Discrete Catalog Selection

> **Status: Preprint — not yet peer reviewed.** All formal Lean 4 theorems verify mathematical properties of the stated optical/physical models (`[propext, Classical.choice, Quot.sound]` only); numerical solvers and modeled witnesses are not clinical prescribing directives or regulatory clearances.

**Author:** Christopher Hamilton, O.D. (`christopherhamiltonresearch@gmail.com`)  

## What Is Proved & Verified Here
- **Unmodified FormalGen Static Proof Artifact (`84c9d2a5`):** 38 Lean 4.12.0 theorems and 69 audited declarations (`accepted = True`, zero `sorry`, standard axioms `{propext, Classical.choice, Quot.sound}` only).
- **Direct Lean Bridge & Shared `OptoFormalCore`:** 2 identity bridges importing the emitted FormalGen proof artifact module (`Projects.P01FormalGenCert`) + 2 corollaries + 25 shared optics theorems proving strictly in-domain clinical witnesses:
  - `+4.00 D` vertex shift at `12 mm`: `+0.2017 D` (`> 0.20 D` proved; flips `0.125 D` half-step).
  - Naive vs. meridional cylinder vertexing at `-6.00 -2.00` (`12 mm`): `0.2509 D` (`> 0.25 D` proved).
  - In-domain steep-cornea SAM-FAP tear-lens error (`r_K = 7.3 mm, r_b = 7.0 mm`): `0.4726 D` (`> 0.47 D` proved, below `0.56 D` proved upper bound).
  - Toric rotation residual at `10 deg` (`-2.00 D` cyl): `0.6946 D` (wrong-sign LARS doubles to `1.3681 D`).
- **Independent Non-Paraxial Snell Study (JAX float64, zero shared imports with production code):**
  - 4,096 paraxial vertex/tear cases agree with `2x2` ABCD matrices within `2.98e-16` (dimensionless).
  - Exact vector Snell converges quadratically to paraxial Gullstrand within `0.0000037 D` at `r/R = 1e-3`.
  - Quantifies isolated in-air marginal longitudinal spherical aberration (`2.780 D` at `7 mm` for `-10.00 D` GP) vs. tear-index-matched on-eye pupil-weighted defocus (`0.712 D` mean, `1.493 D` marginal at `7 mm`).
- **Property-Tested Discrete Catalog Selector:** 121 deterministic test fixtures across 4842 synthetic demo SKUs checked against exhaustive enumeration (`0` mismatches).

## Clinical & Regulatory Notice
All public code uses a **synthetic demo catalog** (`SYNTHETIC-DEMO`) and is an optical verification and first-trial reference only. Final contact lens prescribing requires slit-lamp physiological fitting, over-refraction, and verified manufacturer parameters.

## Quick Local Demo (Offline)
```bash
python3 demo/synthetic_demo.py --sphere -6.0 --cyl -2.0 --axis 180 --modality soft_toric
python3 demo/synthetic_demo.py --serve   # opens offline UI on http://127.0.0.1:8765
```

---

## Commercial Software & Licensing Inquiries

- **Practicing U.S. Optometrists:** The verified contact-lens optical equations from this preprint power the standalone commercial chairside reference suite ($36/year billed annually; automated U.S. O.D. NPI eligibility; browser-local math with zero clinical data transmission).
- **Enterprise / Lab Licensing:** Proprietary production catalogs and white-label schemas are held separately from this open-research repository. See `LICENSE-COMMERCIAL.md`. Commercial inquiries: `christopherhamiltonresearch@gmail.com`.
