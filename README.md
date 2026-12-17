# Formal Verification of Coupled Contact-Lens First-Trial Optics: Proved Failure Regimes of Clinical Rules of Thumb, Independent Real-Ray Analysis, and Discrete Catalog Selection

> **Status: Preprint — not yet peer reviewed.** All formal Lean 4 theorems verify mathematical properties of the stated optical/physical models (`[propext, Classical.choice, Quot.sound]` only); numerical solvers and modeled witnesses are not clinical prescribing directives or regulatory clearances.

**Author:** Christopher Hamilton, O.D. (ORCID [0009-0007-5367-8615](https://orcid.org/0009-0007-5367-8615); `christopherhamiltonresearch@gmail.com`)

[Paper (PDF)](paper/whitepaper.pdf) · [Typst source](paper/whitepaper.typ) · [Figure script](paper/make_figures.py) · [Results](evidence/results.json) · [Expected gates](evidence/expected.json) · [Historical receipt](evidence/receipt.json) · [Review receipt](review/adversarial_review_receipt.json) · [Lean proofs](lean/) · [License](LICENSE) · [Commercial terms](LICENSE-COMMERCIAL.md)

- **Preprint PDF (6 pages, v1.1.0):** [`paper/whitepaper.pdf`](paper/whitepaper.pdf) (SHA-256 `e95c2b0308e8ff58a71fcf7420acf74584b898a782d26d3b57f9953c5ddead05`)
- **Zenodo DOI (`v1.1.0`):** [`10.5281/zenodo.25330542`](https://doi.org/10.5281/zenodo.25330542) (evergreen concept DOI: [`10.5281/zenodo.25052788`](https://doi.org/10.5281/zenodo.25052788); historical `v1.0.0`: [`10.5281/zenodo.25052789`](https://doi.org/10.5281/zenodo.25052789))

## What Is Proved & Verified Here
- **Unmodified FormalGen Static Proof Artifact (`84c9d2a5`):** 38 Lean 4.12.0 theorems and 69 audited declarations (`accepted = True`, zero `sorry`, standard axioms `{propext, Classical.choice, Quot.sound}` only; verifies categorical, domain, and unit consistency rather than clinical error bounds).
- **Direct Lean Bridge & Shared `OptoFormalCore`:** 2 identity bridges importing the emitted FormalGen proof artifact module (`Projects.P01FormalGenCert`) + 2 corollaries + **27** shared optics theorems (`10 + 7 + 7 + 3`, correcting the hand-entered count `25` reported in v1.0.0) proving strictly in-domain clinical inequalities (computed Python values at the same inputs below):
  - `+4.00 D` vertex shift at `12 mm`: `+0.2017 D` (`> 0.20 D` proved; exceeds `0.125 D` half-step).
  - Naive vs. meridional cylinder vertexing at `-6.00 -2.00` (`12 mm`): `0.2509 D` (`> 0.25 D` proved).
  - In-domain steep-cornea SAM-FAP tear-lens error (`r_K = 7.3 mm, r_b = 7.0 mm`): `0.4726 D` (`> 0.47 D` proved, below `0.56 D` proved upper bound).
  - Toric rotation residual at `10 deg` (`-2.00 D` cyl): `0.6946 D` (wrong-sign LARS doubles angle to `1.3681 D`).
- **Independent Non-Paraxial Snell Study (JAX float64, zero shared imports with production code):**
  - 4,096 vertex-transfer cases agree with `2x2` ABCD matrices within `< 2.99e-16` (`≈ 2.98e-16`, dimensionless; a separate thick-tear ABCD comparison passes the same `1e-10` gate).
  - Exact vector Snell converges quadratically to paraxial Gullstrand within `< 0.0000038 D` (`≈ 0.0000037 D`) at `r/R = 1e-3`.
  - Compares like-for-like marginal spherical aberration (`2.780 D` in air vs. `1.493 D` on eye at `7 mm` for `-10.00 D` GP) alongside tear-index-matched on-eye pupil-weighted mean defocus (`0.712 D` at `7 mm`, exceeding `0.25 D` across all simulated lenses `>= 4.00 D` magnitude).
- **Property-Tested Discrete Catalog Selector:** 121 deterministic test fixtures across 4842 synthetic demo SKUs checked against exhaustive enumeration (`0` mismatches; tests selection given the production optical target).

## Clinical & Regulatory Notice
All public code uses a **synthetic demo catalog** (`SYNTHETIC-DEMO`) and is an optical verification and first-trial reference only. Final contact lens prescribing requires slit-lamp physiological fitting, over-refraction, and verified manufacturer parameters.

## Reproduce Figures & Paper (Offline)
Requires Python 3.12+ with `numpy`, `matplotlib`, and the `Liberation Sans` system font (for `paper/make_figures.py`), plus `typst` (`0.15.1`):

```bash
python3 paper/make_figures.py
typst compile --root . --creation-timestamp 1797465600 paper/whitepaper.typ paper/whitepaper.pdf
sha256sum -c SHA256SUMS
```

*(Note on full proof & study replay: Rebuilding the Lean 4.12.0 proofs via `lake build` requires an external Lean project bundling Mathlib, an `OptoFormalCore` aggregate import module, and FormalGen's `Static` module; re-running the numerical study via `PYTHONPATH="$PWD/demo" python3 -m sim.run_p01_study evidence/expected.json /tmp/p01_out` requires `jax` plus the external FormalGen driver summary at `evidence/formalgen_cert/driver_summary.json` and `evidence/demo/` symlink/path resolution. Neither external build input is bundled in this public release. The preserved historical `evidence/receipt.json` records an earlier intermediate build PDF digest `5ffdd2f0...`, distinct from the locked v1.0.0 PDF `0200b87e...` and the v1.1.0 PDF above.)*

## Release History
- **v1.1.0 (2026-12-17):** Rewrites the manuscript for cleaner presentation and bibliography (`harvard-cite-them-right` with clickable DOIs), redraws Figures 1–2 as pure sans-serif vector PDFs (`paper/make_figures.py`) adding a like-for-like on-eye marginal comparison panel and table, corrects the hand-entered shared-library theorem count (`27` in `lean/OptoFormalCore/`, vs. `25` in v1.0.0), clarifies Lean bridge vs. library scope and denominator conditions, and discloses standalone rebuild prerequisites. All v1.0.0 Lean files, optics code, study script, and `evidence/results.json` are preserved unchanged.
- **v1.0.0 (2026-12-09):** First public release (`10.5281/zenodo.25052789`).

## Quick Local Demo (Offline)
```bash
python3 -m demo.synthetic_demo --sphere -6.0 --cyl -2.0 --axis 180 --modality soft_toric
python3 -m demo.synthetic_demo --serve   # opens offline UI on http://127.0.0.1:8765
```

## Citation
```bibtex
@misc{hamilton2026p01cloptics,
  author    = {Hamilton, Christopher},
  title     = {Formal Verification of Coupled Contact-Lens First-Trial Optics: Proved Failure Regimes of Clinical Rules of Thumb, Independent Real-Ray Analysis, and Discrete Catalog Selection},
  year      = {2026},
  month     = dec,
  publisher = {Zenodo},
  version   = {1.1.0},
  doi       = {10.5281/zenodo.25330542},
  url       = {https://doi.org/10.5281/zenodo.25330542}
}
```

---

## Commercial Software & Licensing Inquiries

- **Practicing U.S. Optometrists:** The verified contact-lens optical equations from this preprint power the standalone commercial chairside reference suite ($36/year billed annually; automated U.S. O.D. NPI eligibility; browser-local math with zero clinical data transmission).
- **Enterprise / Lab Licensing:** Proprietary production catalogs and white-label schemas are held separately from this open-research repository. See `LICENSE-COMMERCIAL.md`. Commercial inquiries: `christopherhamiltonresearch@gmail.com`.
