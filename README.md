# Formal Verification of Coupled Contact-Lens First-Trial Optics: Proved Failure Regimes of Clinical Rules of Thumb, Independent Real-Ray Analysis, and Discrete Catalog Selection

> **Status: Preprint — not yet peer reviewed.** All formal Lean 4 theorems verify mathematical properties of the stated optical/physical models (`[propext, Classical.choice, Quot.sound]` only); numerical solvers and modeled witnesses are not clinical prescribing directives or regulatory clearances.

**Author:** Christopher Hamilton, O.D. (ORCID [0009-0007-5367-8615](https://orcid.org/0009-0007-5367-8615); `christopherhamiltonresearch@gmail.com`)

- **Preprint PDF (7 pages, v1.1.0):** [`paper/whitepaper.pdf`](paper/whitepaper.pdf) (SHA-256 `8edbe70e2ad0b5173c569a57351249c9945e233d6545a188c457c6263926ddfe`)
- **Zenodo DOI (`v1.1.0`):** [`10.5281/zenodo.25330542`](https://doi.org/10.5281/zenodo.25330542) (evergreen concept DOI: [`10.5281/zenodo.25052788`](https://doi.org/10.5281/zenodo.25052788); historical `v1.0.0`: [`10.5281/zenodo.25052789`](https://doi.org/10.5281/zenodo.25052789))

## What Is Proved & Verified Here
- **Unmodified FormalGen Static Proof Artifact (`84c9d2a5`):** 38 Lean 4.12.0 theorems and 69 audited declarations (`accepted = True`, zero `sorry`, standard axioms `{propext, Classical.choice, Quot.sound}` only; verifies categorical, domain, and unit consistency rather than clinical error bounds).
- **Direct Lean Bridge & Shared `OptoFormalCore`:** 2 identity bridges importing the emitted FormalGen proof artifact module (`Projects.P01FormalGenCert`) + 2 corollaries + **27** shared optics theorems (`10 + 7 + 7 + 3`, correcting the hand-entered count `25` reported in v1.0.0) proving strictly in-domain clinical inequalities (computed Python values at the same inputs below):
  - `+4.00 D` vertex shift at `12 mm`: `+0.2017 D` (`> 0.20 D` proved; exceeds `0.125 D` half-step).
  - Naive vs. meridional cylinder vertexing at `-6.00 -2.00` (`12 mm`): `0.2509 D` (`> 0.25 D` proved).
  - In-domain steep-cornea SAM-FAP tear-lens error (`r_K = 7.3 mm, r_b = 7.0 mm`): `0.4726 D` (`> 0.47 D` proved, below `0.56 D` proved upper bound).
  - Toric rotation residual at `10 deg` (`-2.00 D` cyl): `0.6946 D` (wrong-sign LARS doubles angle to `1.3681 D`).
- **Independent Non-Paraxial Snell Study (JAX float64, zero shared imports with production code):**
  - 4,096 paraxial vertex/tear cases agree with `2x2` ABCD matrices within `2.98e-16` (dimensionless).
  - Exact vector Snell converges quadratically to paraxial Gullstrand within `0.0000037 D` at `r/R = 1e-3`.
  - Compares like-for-like marginal spherical aberration (`2.780 D` in air vs. `1.493 D` on eye at `7 mm` for `-10.00 D` GP) alongside tear-index-matched on-eye pupil-weighted mean defocus (`0.712 D` at `7 mm`, exceeding `0.25 D` across all simulated lenses `>= 4.00 D` magnitude).
- **Property-Tested Discrete Catalog Selector:** 121 deterministic test fixtures across 4842 synthetic demo SKUs checked against exhaustive enumeration (`0` mismatches; tests selection given the production optical target).

## Clinical & Regulatory Notice
All public code uses a **synthetic demo catalog** (`SYNTHETIC-DEMO`) and is an optical verification and first-trial reference only. Final contact lens prescribing requires slit-lamp physiological fitting, over-refraction, and verified manufacturer parameters.

## Reproduce Figures & Paper (Offline)
```bash
python3 paper/make_figures.py
typst compile --root . --creation-timestamp 1797379200 paper/whitepaper.typ paper/whitepaper.pdf
sha256sum -c SHA256SUMS
```

*(Note: Rebuilding the Lean 4.12.0 proofs requires a separate Lean project with Mathlib and FormalGen's `Static` module, and rerunning `sim/run_p01_study.py` requires the FormalGen driver summary; neither build input is bundled in this public release.)*

## Release History
- **v1.1.0 (2026-12-17):** Rewrites the manuscript for cleaner presentation and bibliography (`harvard-cite-them-right` with clickable DOIs), redraws Figures 1–2 as pure sans-serif vector PDFs (`paper/make_figures.py`) adding a like-for-like on-eye marginal comparison panel and table, corrects the hand-entered shared-library theorem count (`27` in `lean/OptoFormalCore/`, vs. `25` in v1.0.0), and discloses standalone rebuild prerequisites. All v1.0.0 Lean files, optics code, study script, and `evidence/results.json` are preserved unchanged.
- **v1.0.0 (2026-12-09):** First public release (`10.5281/zenodo.25052789`).

## Quick Local Demo (Offline)
```bash
python3 demo/synthetic_demo.py --sphere -6.0 --cyl -2.0 --axis 180 --modality soft_toric
python3 demo/synthetic_demo.py --serve   # opens offline UI on http://127.0.0.1:8765
```

---

## Commercial Software & Licensing Inquiries

- **Practicing U.S. Optometrists:** The verified contact-lens optical equations from this preprint power the standalone commercial chairside reference suite ($36/year billed annually; automated U.S. O.D. NPI eligibility; browser-local math with zero clinical data transmission).
- **Enterprise / Lab Licensing:** Proprietary production catalogs and white-label schemas are held separately from this open-research repository. See `LICENSE-COMMERCIAL.md`. Commercial inquiries: `christopherhamiltonresearch@gmail.com`.
