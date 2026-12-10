"""Production vergence and meridional vertex transfer (float64 and exact Fraction)."""
from __future__ import annotations

from fractions import Fraction
from typing import Union

Number = Union[float, Fraction]


def vertex_power(F: Number, d_m: Number) -> Number:
    """Transfer optical power F (D) across vertex distance d_m (m): F / (1 - d_m * F)."""
    denom = 1 - d_m * F
    if denom <= 0:
        raise ValueError(f"Vertex pole/branch violation: 1 - d*F = {denom} <= 0 (F={F}, d={d_m})")
    return F / denom


def vertex_spherocyl_meridional(
    sphere_D: float,
    cyl_D: float,
    axis_deg: float,
    d_m: float,
) -> tuple[float, float, float]:
    """Exact meridional vertexing of both principal meridians, returning canonical minus-cyl form."""
    f1 = sphere_D
    f2 = sphere_D + cyl_D
    fc1 = float(vertex_power(f1, d_m))
    fc2 = float(vertex_power(f2, d_m))
    # Canonical minus-cyl: sphere = max meridian (most plus / least minus), cyl = -(fc_max - fc_min)
    axis_norm = axis_deg % 180.0
    if axis_norm == 0.0:
        axis_norm = 180.0
    if fc1 >= fc2:
        c_out = fc2 - fc1
        ax_out = 0.0 if abs(c_out) < 1e-12 else axis_norm
        return (fc1, 0.0 if abs(c_out) < 1e-12 else c_out, ax_out)
    else:
        c_out = fc1 - fc2
        ax_rot = (axis_norm + 90.0) % 180.0
        if ax_rot == 0.0:
            ax_rot = 180.0
        return (fc2, c_out, ax_rot)


def naive_cyl_vertex_error(sphere_D: float, cyl_D: float, d_m: float) -> float:
    """Difference between exact meridional corneal cylinder and naive V(d, C)."""
    fc1 = float(vertex_power(sphere_D, d_m))
    fc2 = float(vertex_power(sphere_D + cyl_D, d_m))
    meridional_cyl = fc2 - fc1
    naive_cyl = float(vertex_power(cyl_D, d_m))
    return meridional_cyl - naive_cyl
