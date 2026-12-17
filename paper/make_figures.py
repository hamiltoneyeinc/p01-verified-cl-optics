#!/usr/bin/env python3
"""Generate the two figures of paper/whitepaper.typ as vector PDFs with matching 300-DPI PNGs.

Run from the repository root: python3 paper/make_figures.py

Figure 1 evaluates the production functions in fgo.optics. Figure 2 plots the stored Snell results
in evidence/results.json. check_receipts() recomputes the analytical witnesses first and stops the
run if any of them disagrees with the receipts. Figures are drawn at their placed width, so font
sizes print at true size.
"""
import json
import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from matplotlib import font_manager
from matplotlib.lines import Line2D

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT))

from fgo.optics import (  # noqa: E402
    gp_residual_astigmatism,
    naive_cyl_vertex_error,
    rotated_cylinder_residual,
    sam_fap_linear_approx,
    thin_tear_power,
    vertex_power,
)

OUT = ROOT / "paper" / "figures"
results = json.loads((ROOT / "evidence" / "results.json").read_text(encoding="utf-8"))
rows = sorted(results["breakdown_rows"], key=lambda row: row["nominal_bvp_D"])

WIDTH = 6.80  # placed width in inches (letter page, 0.85 in side margins)

# Study inputs
VERTEX_M = 0.012
RADIUS_MIN_MM, RADIUS_MAX_MM = 7.0, 8.6  # domain of sam_fap_rule_error_bound
SAM_FAP_BOUND_D = 0.56  # upper bound proved by sam_fap_rule_error_bound
STEP_D, HALF_STEP_D = 0.25, 0.125
PUPILS_MM = (3, 5, 7)

BLACK = "#000000"
GRID = "#5a6772"
# Okabe-Ito colors
BLUE = "#0072B2"
SKY = "#56B4E9"
ORANGE = "#E69F00"
VERMILLION = "#D55E00"

# Stop if Liberation Sans is missing instead of silently substituting another font.
font_manager.findfont("Liberation Sans", fallback_to_default=False)
plt.rcParams.update({
    "font.family": "sans-serif",
    "font.sans-serif": ["Liberation Sans", "DejaVu Sans"],
    "mathtext.fontset": "dejavusans",
    "font.size": 8.5,
    "axes.titlesize": 9,
    "axes.titlepad": 6,
    "axes.labelsize": 8.5,
    "xtick.labelsize": 8.5,
    "ytick.labelsize": 8.5,
    "legend.fontsize": 8.5,
    "text.color": BLACK,
    "axes.edgecolor": BLACK,
    "axes.labelcolor": BLACK,
    "xtick.color": BLACK,
    "ytick.color": BLACK,
    "axes.linewidth": 0.6,
    "xtick.major.width": 0.6,
    "ytick.major.width": 0.6,
    "xtick.major.size": 3,
    "ytick.major.size": 3,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "axes.axisbelow": True,
    "pdf.fonttype": 42,
    "ps.fonttype": 42,
})


def require(condition, message):
    if not condition:
        raise ValueError(f"Receipt check failed: {message}")


def cylinder_error(sphere, cylinder):
    """Absolute difference between meridional and separate cylinder vertexing (D)."""
    return abs(naive_cyl_vertex_error(float(sphere), float(cylinder), VERTEX_M))


def sam_fap_error(r_b_mm, r_k_mm):
    """Absolute difference between exact thin tear-lens power and the linear rule (D)."""
    for radius in (r_b_mm, r_k_mm):
        require(RADIUS_MIN_MM - 1e-9 <= radius <= RADIUS_MAX_MM + 1e-9, f"radius {radius} mm outside the proved domain")
    r_b, r_k = r_b_mm / 1000.0, r_k_mm / 1000.0
    return abs(thin_tear_power(r_b, r_k) - sam_fap_linear_approx(r_b, r_k))


def row_at(power):
    return next(row for row in rows if row["nominal_bvp_D"] == power)


def check_receipts():
    """Stop unless the production functions and the stored Snell rows reproduce the receipts."""
    # A spherical gas-permeable lens on a cornea with 2.00 D of keratometric astigmatism.
    gp = gp_residual_astigmatism((-4.0, -2.0, 180.0), 42.0, 44.0, 180.0)
    witnesses = {
        "vertex_4D_12mm_shift_D": vertex_power(4.0, VERTEX_M) - 4.0,
        "meridional_vs_naive_m6_m2_D": cylinder_error(-6.0, -2.0),
        "meridional_vs_naive_m10_m3_D": cylinder_error(-10.0, -3.0),
        "rot_10deg_2D_res_D": rotated_cylinder_residual(-2.0, 10.0),
        "lars_wrong_10deg_2D_res_D": rotated_cylinder_residual(-2.0, 20.0),
        "sam_fap_steep_7p3_err_D": sam_fap_error(7.0, 7.3),
        "sam_fap_flat_8p6_err_D": sam_fap_error(8.3, 8.6),
        "gp_rho_value": gp["rho"],
        "gp_rho1_cyl_err_2D_D": gp["rho_one_error_bound_D"],
        "gp_rho1_J_err_2D_D": 0.5 * gp["rho_one_error_bound_D"],
    }
    for key, value in witnesses.items():
        require(f"{value:.4f}" == results[key], f"{key}: computed {value:.4f}, stored {results[key]}")

    compared = 0
    for power, tag in ((-10.0, "m10"), (8.0, "p8")):
        for prefix, column in (("air_sa", "air_marg"), ("oneye_marg", "oneye_marg"), ("oneye_mean", "oneye_mean")):
            for pupil in PUPILS_MM:
                key = f"{prefix}_{tag}_{pupil}mm_D"
                if key in results:
                    value = abs(row_at(power)[f"{column}_{pupil}mm_D"])
                    require(f"{value:.3f}" == results[key], f"{key}: row {value:.3f}, stored {results[key]}")
                    compared += 1
    require(compared == 10, f"expected 10 headline Snell values, compared {compared}")
    for row in rows:
        require(abs(row["paraxial_air_D"] - row["nominal_bvp_D"]) < 1e-5, "paraxial power of a Snell row")
    print(f"Receipts agree: {len(witnesses)} recomputed witnesses, {compared} stored Snell values")


def add_axes_inches(fig, left, bottom, width, height):
    """Add axes at a position given in inches."""
    fig_w, fig_h = fig.get_size_inches()
    return fig.add_axes([left / fig_w, bottom / fig_h, width / fig_w, height / fig_h])


def add_grid(ax):
    ax.grid(linestyle="--", linewidth=0.5, color=GRID, alpha=0.3)


def reference_line(ax, value, label, style):
    """Draw a horizontal reference with its label just outside the right edge of the axes."""
    ax.axhline(value, linestyle=style, linewidth=0.9, color=BLACK, zorder=2)
    ax.annotate(label, (1, value), xycoords=("axes fraction", "data"), xytext=(4, 0), textcoords="offset points",
                ha="left", va="center", annotation_clip=False)


def witness(ax, x, y):
    ax.plot([x], [y], linestyle="none", marker="o", markersize=4.5, color=BLACK, zorder=5, clip_on=False)


def save(fig, name):
    """Write the vector PDF embedded in the paper and a matching 300-DPI PNG."""
    OUT.mkdir(parents=True, exist_ok=True)
    pdf_path, png_path = OUT / f"{name}.pdf", OUT / f"{name}.png"
    fig.savefig(pdf_path, metadata={"CreationDate": None})
    fig.savefig(png_path, dpi=300)
    plt.close(fig)
    print(f"Generated {pdf_path.relative_to(ROOT)} and {png_path.relative_to(ROOT)}")


def fig1_heuristic_errors():
    fig = plt.figure(figsize=(WIDTH, 2.75))

    # (a) Separate vertexing of the cylinder. The grid contains S = 0, where the error vanishes.
    ax = add_axes_inches(fig, 0.55, 0.48, 2.20, 1.95)
    spheres = np.linspace(-12.0, 8.0, 401)
    for cylinder, color, style in ((-3.0, VERMILLION, "-."), (-2.0, BLUE, "-"), (-1.0, SKY, "--")):
        ax.plot(spheres, [cylinder_error(sphere, cylinder) for sphere in spheres], color=color, linestyle=style,
                linewidth=1.6, zorder=3, label=f"C = −{abs(cylinder):.2f} D")
    reference_line(ax, STEP_D, "0.25 D", "--")
    reference_line(ax, HALF_STEP_D, "0.125 D", ":")
    first, second = cylinder_error(-6.0, -2.0), cylinder_error(-10.0, -3.0)
    witness(ax, -6.0, first)
    witness(ax, -10.0, second)
    ax.annotate(f"{first:.4f} D", (-6.0, first), xytext=(-3.2, 0.46), textcoords="data", ha="left", va="center",
                zorder=5, arrowprops=dict(arrowstyle="-", linewidth=0.6, color=BLACK, shrinkA=1, shrinkB=3,
                                          relpos=(0, 0.2)))
    ax.text(-9.3, 0.61, f"{second:.4f} D", ha="left", va="center", zorder=5)
    ax.set_xlim(-12, 8)
    ax.set_xticks([-12, -8, -4, 0, 4, 8])
    ax.set_ylim(0, 0.96)
    ax.set_yticks([0, 0.25, 0.50, 0.75])
    ax.set_xlabel("Spectacle sphere power (D), 12 mm vertex")
    ax.set_ylabel("Absolute cylinder error (D)")
    ax.set_title("(a) Separate cylinder vertexing")
    add_grid(ax)
    ax.legend(loc="upper center", bbox_to_anchor=(0.56, 1.00), frameon=True, facecolor="white", edgecolor="none",
              framealpha=0.95, handlelength=2.2, handletextpad=0.5, labelspacing=0.25, borderpad=0.2, borderaxespad=0)

    # (b) Linear tear-lens rule, strictly inside the proved domain of both radii.
    ax = add_axes_inches(fig, 4.00, 0.48, 2.15, 1.95)
    for offset, color, style in ((0.30, VERMILLION, "-"), (0.15, BLUE, "--")):
        corneas = np.linspace(RADIUS_MIN_MM + offset, RADIUS_MAX_MM, 400)
        errors = [sam_fap_error(r_k - offset, r_k) for r_k in corneas]
        require(max(errors) <= SAM_FAP_BOUND_D, "linear-rule error exceeds the proved bound")
        ax.plot(corneas, errors, color=color, linestyle=style, linewidth=1.6, zorder=3)
    reference_line(ax, SAM_FAP_BOUND_D, "0.56 D", "-")
    reference_line(ax, STEP_D, "0.25 D", "--")
    steep, flat = sam_fap_error(7.0, 7.3), sam_fap_error(8.3, 8.6)
    witness(ax, 7.3, steep)
    witness(ax, 8.6, flat)
    ax.text(7.36, steep + 0.018, f"{steep:.4f} D", ha="left", va="center", zorder=5)
    ax.text(8.64, 0.140, f"{flat:.4f} D", ha="right", va="center", zorder=5)
    ax.text(7.48, 0.420, "0.30 mm steeper", ha="left", va="center", color=VERMILLION, zorder=5)
    ax.text(7.14, 0.042, "0.15 mm steeper", ha="left", va="center", color=BLUE, zorder=5)
    ax.set_xlim(7.1, 8.65)
    ax.set_xticks([7.2, 7.6, 8.0, 8.4])
    ax.set_ylim(0, 0.65)
    ax.set_yticks([0, 0.25, 0.50])
    ax.set_xlabel("Corneal radius (mm)")
    ax.set_ylabel("Absolute tear-lens error (D)")
    ax.set_title("(b) Linear tear-lens rule")
    add_grid(ax)
    save(fig, "fig1_heuristic_errors")


def fig2_snell_breakdown():
    height = 2.75
    styles = {
        3: dict(color=BLUE, marker="o", markersize=4.2),
        5: dict(color=ORANGE, marker="s", markersize=4.0),
        7: dict(color=VERMILLION, marker="^", markersize=4.8),
    }
    for style in styles.values():
        style.update(linewidth=1.5, markeredgecolor=BLACK, markeredgewidth=0.4)
    reference = dict(linestyle="--", linewidth=0.9, color=BLACK)

    fig = plt.figure(figsize=(WIDTH, height))
    handles = [Line2D([], [], label=f"{pupil} mm pupil", **styles[pupil]) for pupil in PUPILS_MM]
    handles.append(Line2D([], [], label="0.25 D reference", **reference))
    fig.legend(handles=handles, loc="center", bbox_to_anchor=(0.5, 2.62 / height), ncol=4, frameon=False,
               handlelength=2.2, handletextpad=0.5, columnspacing=1.6, borderpad=0)

    panels = (
        ("air_marg", "(a) In air, marginal ray", False),
        ("oneye_marg", "(b) On eye, marginal ray", True),
        ("oneye_mean", "(c) On eye, pupil mean", True),
    )
    # Minus and plus lenses use different center thicknesses, so their points are not joined.
    branches = ([row for row in rows if row["nominal_bvp_D"] < 0], [row for row in rows if row["nominal_bvp_D"] > 0])
    for index, (column, title, show_reference) in enumerate(panels):
        ax = add_axes_inches(fig, 0.50 + index * 2.07, 0.48, 1.90, 1.70)
        for pupil in PUPILS_MM:
            key = f"{column}_{pupil}mm_D"
            for branch in branches:
                ax.plot([row["nominal_bvp_D"] for row in branch], [abs(row[key]) for row in branch], zorder=3,
                        **styles[pupil])
        if show_reference:
            ax.axhline(STEP_D, zorder=2, **reference)
        value = abs(row_at(-10.0)[f"{column}_7mm_D"])
        ax.annotate(f"{value:.3f} D", (-10.0, value), xytext=(4, 3), textcoords="offset points", ha="left",
                    va="bottom", zorder=5)
        ax.set_xlim(-13, 9.5)
        ax.set_xticks([-12, -8, -4, 0, 4, 8])
        ax.set_ylim(0, 3.6)
        ax.set_yticks([0, 1, 2, 3])
        ax.set_xlabel("Back-vertex power (D)")
        ax.set_title(title)
        if index == 0:
            ax.set_ylabel("Absolute power shift (D)")
        else:
            ax.tick_params(axis="y", labelleft=False)
        add_grid(ax)
    save(fig, "fig2_snell_breakdown")


if __name__ == "__main__":
    check_receipts()
    fig1_heuristic_errors()
    fig2_snell_breakdown()
