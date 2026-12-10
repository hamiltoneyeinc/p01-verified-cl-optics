"""Finite-annulus concentric multifocal pupil-weighted effective power and defocus variance."""
from __future__ import annotations

import math
from typing import Sequence


def annular_weighted_power(
    zone_outer_radii_mm: Sequence[float],
    zone_powers_D: Sequence[float],
    pupil_radius_mm: float,
    target_power_D: float | None = None,
) -> dict[str, float]:
    """Compute exact area-weighted mean power and variance over a circular pupil of radius pupil_radius_mm.

    Zones are contiguous annuli [0, r0], [r0, r1], ..., [r_{k-2}, r_{k-1}] with strictly increasing
    outer radii covering at least pupil_radius_mm.
    """
    if len(zone_outer_radii_mm) != len(zone_powers_D) or len(zone_powers_D) == 0:
        raise ValueError("zone_outer_radii_mm and zone_powers_D must have matching non-zero length")
    if pupil_radius_mm <= 0:
        raise ValueError("pupil_radius_mm must be positive")
    if zone_outer_radii_mm[-1] < pupil_radius_mm:
        raise ValueError("Outer lens optic zone must cover pupil_radius_mm")

    r_prev = 0.0
    weights: list[float] = []
    powers: list[float] = []
    for r_out, pwr in zip(zone_outer_radii_mm, zone_powers_D):
        if r_out <= r_prev:
            raise ValueError("zone_outer_radii_mm must be strictly increasing")
        if r_prev >= pupil_radius_mm:
            break
        r_hi = min(r_out, pupil_radius_mm)
        area_frac = (r_hi * r_hi - r_prev * r_prev) / (pupil_radius_mm * pupil_radius_mm)
        weights.append(area_frac)
        powers.append(float(pwr))
        r_prev = r_hi

    mean_p = sum(w * p for w, p in zip(weights, powers))
    var_p = sum(w * (p - mean_p) ** 2 for w, p in zip(weights, powers))
    f0 = mean_p if target_power_D is None else float(target_power_D)
    mse_f0 = sum(w * (p - f0) ** 2 for w, p in zip(weights, powers))
    return {
        "mean_power_D": mean_p,
        "variance_D2": var_p,
        "rms_spread_D": math.sqrt(max(0.0, var_p)),
        "mse_from_target_D2": mse_f0,
        "min_active_power_D": min(powers),
        "max_active_power_D": max(powers),
    }
