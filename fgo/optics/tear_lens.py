"""Thin and thick Gullstrand tear-lens optics, sagitta geometry, and GP residual astigmatism."""
from __future__ import annotations

import math
from .power_vector import pv_to_minus_cyl, rx_to_pv


def sagitta_m(radius_m: float, chord_m: float) -> float:
    """Exact spherical sagitta s = R - sqrt(R^2 - (c/2)^2) with strict domain guard."""
    half_c = 0.5 * chord_m
    if radius_m <= 0 or half_c <= 0 or half_c >= radius_m:
        raise ValueError(f"Invalid sagitta domain: R={radius_m}, chord={chord_m}")
    return radius_m - math.sqrt(radius_m * radius_m - half_c * half_c)


def thin_tear_power(r_bozr_m: float, r_k_m: float, n_tear: float = 1.336) -> float:
    """Thin tear-lens power (D): (n_t - 1) * (1/r_b - 1/r_k)."""
    if r_bozr_m <= 0 or r_k_m <= 0 or n_tear <= 1.0:
        raise ValueError("Radii must be positive and n_tear > 1")
    return (n_tear - 1.0) * (1.0 / r_bozr_m - 1.0 / r_k_m)


def sam_fap_linear_approx(r_bozr_m: float, r_k_m: float) -> float:
    """Clinical SAM-FAP linear rule: 0.05 mm steeper -> +0.25 D (slope 5000 D/m)."""
    return 5000.0 * (r_k_m - r_bozr_m)


def thick_gullstrand_tear_power(
    r_bozr_m: float,
    r_k_m: float,
    vault_m: float,
    n_tear: float = 1.336,
) -> tuple[float, float, float]:
    """Thick-lens Gullstrand equivalent power of an in-air tear slab bounded by r_bozr and r_k.

    Front surface of tear lens matches lens back surface (air->tear): F1 = (n_t - 1) / r_bozr
    Back surface of tear lens matches cornea (tear->air in-air model): F2 = (1 - n_t) / r_k
    Equivalent power: F_eq = F1 + F2 - (v / n_t) * F1 * F2.
    """
    if r_bozr_m <= 0 or r_k_m <= 0 or vault_m < 0 or n_tear <= 1.0:
        raise ValueError("Invalid thick tear-lens domain")
    F1 = (n_tear - 1.0) / r_bozr_m
    F2 = (1.0 - n_tear) / r_k_m
    F_eq = F1 + F2 - (vault_m / n_tear) * F1 * F2
    return (F_eq, F1, F2)


def gp_residual_astigmatism(
    corneal_rx: tuple[float, float, float],
    k_flat_D: float,
    k_steep_D: float,
    flat_axis_deg: float,
    n_tear: float = 1.336,
    n_k: float = 1.3375,
) -> dict[str, float | tuple[float, float, float]]:
    """Predict spherical GP residual astigmatism J_res = J_rx(corneal) - rho * J_K."""
    if k_steep_D < k_flat_D:
        raise ValueError("k_steep_D must be >= k_flat_D")
    rho = (n_tear - 1.0) / (n_k - 1.0)
    _, j0_rx, j45_rx = rx_to_pv(*corneal_rx)
    # Corneal astigmatism in minus-cylinder convention has C_K = -(k_steep - k_flat) at flat meridian axis
    c_k = -(k_steep_D - k_flat_D)
    _, j0_k, j45_k = rx_to_pv(k_flat_D, c_k, flat_axis_deg)
    j0_res = j0_rx - rho * j0_k
    j45_res = j45_rx - rho * j45_k
    c_res_mag = 2.0 * math.hypot(j0_res, j45_res)
    _, c_res, ax_res = pv_to_minus_cyl(0.0, j0_res, j45_res)
    return {
        "rho": rho,
        "J0_res": j0_res,
        "J45_res": j45_res,
        "residual_cyl_D": c_res,
        "residual_axis_deg": ax_res,
        "residual_mag_D": c_res_mag,
        "rho_one_error_bound_D": 2.0 * abs(1.0 - rho) * math.hypot(j0_k, j45_k),
    }
