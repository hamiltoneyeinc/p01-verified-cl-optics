"""Public synthetic-catalog contact-lens first-trial demo (CLI + offline 127.0.0.1 web app).

Uses ONLY clearly labeled SYNTHETIC demo SKUs (zero real manufacturer catalogs).
Clinical notice: First-trial optical reference only; final lens prescription requires
on-eye slit-lamp physiological assessment and over-refraction.
"""
from __future__ import annotations

import argparse
import json
import math
from dataclasses import asdict, dataclass
from http.server import BaseHTTPRequestHandler, HTTPServer
from typing import Literal

from fgo.optics import (
    lars_compensate,
    naive_cyl_vertex_error,
    pv_to_minus_cyl,
    rx_to_pv,
    thin_tear_power,
    vertex_spherocyl_meridional,
)


@dataclass(frozen=True)
class SyntheticSKU:
    sku_id: str
    manufacturer: str
    brand: str
    material: str
    modality: Literal["soft_sphere", "soft_toric", "soft_multifocal", "gp_sphere"]
    base_curve_mm: float
    diameter_mm: float
    sphere_D: float
    cyl_D: float = 0.0
    axis_deg: float = 0.0
    add_D: float = 0.0
    add_tier: str = ""
    dk_t: float = 100.0


def build_synthetic_demo_catalog() -> list[SyntheticSKU]:
    """Build a compact discrete synthetic catalog for reproducible open demos and testing."""
    skus: list[SyntheticSKU] = []
    # 1. Synthetic soft sphere (-10.00 to +6.00 in 0.25/0.50 D realistic steps, BC 8.4 and 8.7)
    spheres = [round(-10.0 + 0.5 * i, 2) for i in range(9)] + [round(-5.75 + 0.25 * i, 2) for i in range(48)]
    for bc in (8.4, 8.7):
        for s in spheres:
            skus.append(SyntheticSKU(
                sku_id=f"SYN-SPH-{bc:.1f}-{s:+.2f}",
                manufacturer="Synthetic Optics Demo Lab",
                brand="SynthAir Sphere (SYNTHETIC-DEMO)",
                material="demo-silicone-hydrogel",
                modality="soft_sphere",
                base_curve_mm=bc,
                diameter_mm=14.2,
                sphere_D=s,
                dk_t=120.0,
            ))
    # 2. Synthetic soft toric (-8.00 to +4.00 in 0.25 D, cyl -0.75/-1.25/-1.75/-2.25, axis every 10 deg)
    t_spheres = [round(-8.0 + 0.25 * i, 2) for i in range(49)]
    for s in t_spheres:
        for c in (-0.75, -1.25, -1.75, -2.25):
            for ax in range(10, 190, 10):
                skus.append(SyntheticSKU(
                    sku_id=f"SYN-TOR-8.6-{s:+.2f}_{c:.2f}x{ax:03d}",
                    manufacturer="Synthetic Optics Demo Lab",
                    brand="SynthToric Pro (SYNTHETIC-DEMO)",
                    material="demo-silicone-hydrogel",
                    modality="soft_toric",
                    base_curve_mm=8.6,
                    diameter_mm=14.5,
                    sphere_D=s,
                    cyl_D=c,
                    axis_deg=float(ax),
                    dk_t=110.0,
                ))
    # 3. Synthetic soft multifocal (-8.00 to +4.00 in 0.25 D, LOW/MED/HIGH add)
    for s in t_spheres:
        for add_tier, add_val in (("LOW", 1.0), ("MED", 1.75), ("HIGH", 2.5)):
            skus.append(SyntheticSKU(
                sku_id=f"SYN-MF-8.5-{s:+.2f}-{add_tier}",
                manufacturer="Synthetic Optics Demo Lab",
                brand="SynthMulti CenterNear (SYNTHETIC-DEMO)",
                material="demo-silicone-hydrogel",
                modality="soft_multifocal",
                base_curve_mm=8.5,
                diameter_mm=14.2,
                sphere_D=s,
                add_D=add_val,
                add_tier=add_tier,
                dk_t=115.0,
            ))
    # 4. Synthetic GP sphere (BC 7.20 to 8.40 in 0.10 mm, sphere -12.00 to +8.00 in 0.25 D)
    for bc_i in range(72, 85):
        bc = round(bc_i / 10.0, 2)
        for s_i in range(-48, 33):
            s = round(s_i * 0.25, 2)
            skus.append(SyntheticSKU(
                sku_id=f"SYN-GP-{bc:.2f}-{s:+.2f}",
                manufacturer="Synthetic Optics Demo Lab",
                brand="SynthGP Custom (SYNTHETIC-DEMO)",
                material="demo-fluorosilicone-acrylate",
                modality="gp_sphere",
                base_curve_mm=bc,
                diameter_mm=9.4,
                sphere_D=s,
                dk_t=140.0,
            ))
    return skus


def compute_first_trial_recommendation(
    sphere_D: float,
    cyl_D: float,
    axis_deg: float,
    add_D: float,
    k_flat_D: float,
    k_steep_D: float,
    modality: Literal["soft_sphere", "soft_toric", "soft_multifocal", "gp_sphere"],
    vertex_mm: float = 12.0,
    observed_rotation_deg: float = 0.0,
    rotation_dir: Literal["left_cw", "right_ccw"] = "left_cw",
    gp_bozr_mm: float | None = None,
    catalog: list[SyntheticSKU] | None = None,
) -> dict:
    """Compute exact corneal-plane optical target and select deterministic stocked synthetic SKU."""
    cat = catalog if catalog is not None else build_synthetic_demo_catalog()
    d_m = vertex_mm / 1000.0
    sc, cc, axc = vertex_spherocyl_meridional(sphere_D, cyl_D, axis_deg, d_m)
    naive_err = naive_cyl_vertex_error(sphere_D, cyl_D, d_m) if abs(cyl_D) > 1e-12 else 0.0

    # Optional LARS adjustment after observed trial rotation
    ax_adj = (
        lars_compensate(axc, observed_rotation_deg, rotation_dir, cc)
        if (abs(cc) > 1e-12 and observed_rotation_deg > 0.0)
        else axc
    )

    # Corneal radius from keratometric index 1.3375
    r_k_flat_mm = 337.5 / k_flat_D
    tear_lens_D = 0.0
    target_bc_mm: float | None = None
    if modality == "gp_sphere":
        bozr = gp_bozr_mm if gp_bozr_mm is not None else round(r_k_flat_mm, 1)
        tear_lens_D = thin_tear_power(bozr / 1000.0, r_k_flat_mm / 1000.0)
        target_s = sc - tear_lens_D
        target_c = 0.0
        target_ax = 0.0
        target_bc_mm = bozr
    elif modality in ("soft_sphere", "soft_multifocal"):
        # Spherical equivalent at corneal plane for non-toric soft modalities
        m_eq, _, _ = rx_to_pv(sc, cc, ax_adj)
        target_s, target_c, target_ax = m_eq, 0.0, 0.0
        target_bc_mm = 8.4 if k_flat_D >= 44.0 else 8.7 if modality == "soft_sphere" else 8.5
    else:
        target_s, target_c, target_ax = sc, cc, ax_adj
        target_bc_mm = 8.6

    tM, tJ0, tJ45 = rx_to_pv(target_s, target_c, target_ax)
    best_row = None
    for sku in cat:
        if sku.modality != modality:
            continue
        m, j0, j45 = rx_to_pv(sku.sphere_D, sku.cyl_D, sku.axis_deg)
        pv_err = math.sqrt((m - tM) ** 2 + (j0 - tJ0) ** 2 + (j45 - tJ45) ** 2)
        add_err = abs(sku.add_D - (add_D if modality == "soft_multifocal" else 0.0))
        bc_err = abs(sku.base_curve_mm - target_bc_mm) if target_bc_mm is not None else 0.0
        if pv_err <= 0.50 and add_err <= 0.50 and bc_err <= 0.40:
            key = (round(pv_err, 9), round(add_err, 9), round(bc_err, 9), sku.sku_id)
            if best_row is None or key < best_row[0]:
                best_row = (key, pv_err, add_err, bc_err, sku)

    out = {
        "clinical_notice": "First-trial optical reference only (SYNTHETIC DEMO CATALOG); final Rx requires slit-lamp fitting & over-refraction.",
        "input_rx": {"sphere_D": sphere_D, "cyl_D": cyl_D, "axis_deg": axis_deg, "add_D": add_D, "vertex_mm": vertex_mm},
        "corneal_plane_rx": {"sphere_D": sc, "cyl_D": cc, "axis_deg": axc, "lars_axis_deg": ax_adj},
        "naive_cyl_vertex_error_D": naive_err,
        "tear_lens_D": tear_lens_D,
        "optical_target": {"sphere_D": target_s, "cyl_D": target_c, "axis_deg": target_ax, "M": tM, "J0": tJ0, "J45": tJ45, "target_bc_mm": target_bc_mm},
        "unmeasured_fit_warnings": [
            "Central K does not measure full-chord corneal sagittal height (SAG) or HVID.",
            "On-eye toric rotation depends on lid geometry and must be verified on slit lamp.",
            "Multifocal add performance depends on photopic/mesopic pupil size and dominance.",
        ],
    }
    if best_row is None:
        out["status"] = "no_match"
        out["selected_sku"] = None
    else:
        _, pv_err, add_err, bc_err, sku = best_row
        out["status"] = "matched"
        out["pv_residual_D"] = pv_err
        out["add_residual_D"] = add_err
        out["bc_residual_mm"] = bc_err
        out["selected_sku"] = asdict(sku)
    return out


HTML_PAGE = """<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>OptoFormal P01 Contact Lens First-Trial Demo</title>
<style>body{font-family:system-ui,sans-serif;max-width:780px;margin:2rem auto;padding:0 1rem;color:#142334}
.warn{background:#fff8e6;border-left:4px solid #c47f17;padding:.75rem 1rem;margin-bottom:1rem;font-size:.92rem}
.grid{display:grid;grid-template-columns:repeat(3,1fr);gap:.75rem}label{display:flex;flex-direction:column;font-size:.85rem;font-weight:600}
input,select{padding:.45rem;margin-top:.2rem;border:1px solid #b8c4d0;border-radius:4px}
button{margin-top:1rem;padding:.6rem 1.2rem;background:#16324f;color:#fff;border:0;border-radius:4px;cursor:pointer;font-weight:600}
pre{background:#f4f7fa;padding:1rem;border-radius:6px;overflow:auto;font-size:.85rem}</style></head>
<body><h1>OptoFormal P01 — Verified Contact Lens First-Trial Demo</h1>
<div class="warn"><strong>Clinical Boundary:</strong> First-trial optical reference using a <em>synthetic demo catalog</em>. Final lens selection requires on-eye slit-lamp evaluation, over-refraction, and verified manufacturer parameters.</div>
<div class="grid">
<label>Sphere (D)<input id="sphere" type="number" step="0.25" value="-6.00"></label>
<label>Cylinder (D)<input id="cyl" type="number" step="0.25" value="-2.00"></label>
<label>Axis (deg)<input id="axis" type="number" step="1" value="180"></label>
<label>Add (D)<input id="add" type="number" step="0.25" value="0.00"></label>
<label>Flat K (D)<input id="kflat" type="number" step="0.25" value="43.00"></label>
<label>Steep K (D)<input id="ksteep" type="number" step="0.25" value="44.50"></label>
<label>Vertex (mm)<input id="vertex" type="number" step="0.5" value="12.0"></label>
<label>Modality<select id="mod"><option value="soft_toric">Soft Toric</option><option value="soft_sphere">Soft Sphere</option><option value="soft_multifocal">Soft Multifocal</option><option value="gp_sphere">GP Sphere</option></select></label>
<label>Observed Rotation (deg)<input id="rot" type="number" step="1" value="0"></label>
</div>
<button onclick="runCalc()">Compute Verified First-Trial Suggestion</button>
<pre id="out">Click compute to evaluate using the single Lean-verified Python kernel...</pre>
<script>
async function runCalc(){
  const body={sphere_D:+sphere.value,cyl_D:+cyl.value,axis_deg:+axis.value,add_D:+add.value,
    k_flat_D:+kflat.value,k_steep_D:+ksteep.value,vertex_mm:+vertex.value,modality:mod.value,observed_rotation_deg:+rot.value};
  const r=await fetch('/api/calc',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  out.textContent=JSON.stringify(await r.json(),null,2);
}
</script></body></html>"""


def serve_local(host: str = "127.0.0.1", port: int = 8765) -> None:
    cat = build_synthetic_demo_catalog()

    class Handler(BaseHTTPRequestHandler):
        def do_GET(self) -> None:
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.end_headers()
            self.wfile.write(HTML_PAGE.encode("utf-8"))

        def do_POST(self) -> None:
            if self.path != "/api/calc":
                self.send_error(404)
                return
            length = int(self.headers.get("Content-Length", "0"))
            req = json.loads(self.rfile.read(length).decode("utf-8"))
            res = compute_first_trial_recommendation(catalog=cat, **req)
            data = json.dumps(res).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.end_headers()
            self.wfile.write(data)

        def log_message(self, fmt: str, *args: object) -> None:
            return

    HTTPServer((host, port), Handler).serve_forever()


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description="OptoFormal P01 Contact-Lens First-Trial Synthetic Demo")
    ap.add_argument("--serve", action="store_true", help="Serve offline local web app on 127.0.0.1:8765")
    ap.add_argument("--sphere", type=float, default=-6.0)
    ap.add_argument("--cyl", type=float, default=-2.0)
    ap.add_argument("--axis", type=float, default=180.0)
    ap.add_argument("--add", type=float, default=0.0)
    ap.add_argument("--k-flat", type=float, default=43.0)
    ap.add_argument("--k-steep", type=float, default=44.5)
    ap.add_argument("--vertex", type=float, default=12.0)
    ap.add_argument("--modality", default="soft_toric", choices=["soft_sphere", "soft_toric", "soft_multifocal", "gp_sphere"])
    args = ap.parse_args()
    if args.serve:
        serve_local()
    else:
        print(json.dumps(compute_first_trial_recommendation(
            args.sphere, args.cyl, args.axis, args.add, args.k_flat, args.k_steep, args.modality, args.vertex
        ), indent=2))
