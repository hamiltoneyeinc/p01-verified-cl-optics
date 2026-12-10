"""Independent float64 JAX ray-transfer (ABCD), exact Snell ray tracer, and pupil quadrature oracle.

CRITICAL INDEPENDENCE INVARIANT: This module MUST NOT import anything from fgo.optics.
"""
from __future__ import annotations

import jax
jax.config.update("jax_enable_x64", True)
import jax.numpy as jnp
from typing import Sequence


def abcd_vertex_power(F_D: float, d_m: float) -> float:
    """Recover corneal-plane back-vertex power from 2x2 ABCD propagation (thin lens F + free space d).

    Start with collimated ray (y0=1, u0=0). After lens F: u1 = -F*y0. After transfer d: y2 = y0 + d*u1, u2 = u1.
    Back-vertex power at plane d is -u2 / y2.
    """
    M_lens = jnp.array([[1.0, 0.0], [-jnp.asarray(F_D, dtype=jnp.float64), 1.0]], dtype=jnp.float64)
    M_free = jnp.array([[1.0, jnp.asarray(d_m, dtype=jnp.float64)], [0.0, 1.0]], dtype=jnp.float64)
    ray0 = jnp.array([1.0, 0.0], dtype=jnp.float64)
    ray_out = M_free @ (M_lens @ ray0)
    return float(-ray_out[1] / ray_out[0])


def abcd_thick_tear_power(
    r_bozr_m: float,
    r_cornea_m: float,
    vault_m: float,
    n_tear: float = 1.336,
) -> float:
    """Independent 2x2 ABCD optical-invariant (y, n*u) propagation of an in-air tear slab."""
    n0 = jnp.float64(1.0)
    nt = jnp.asarray(n_tear, dtype=jnp.float64)
    F1 = (nt - n0) / jnp.asarray(r_bozr_m, dtype=jnp.float64)
    F2 = (n0 - nt) / jnp.asarray(r_cornea_m, dtype=jnp.float64)
    R1 = jnp.array([[1.0, 0.0], [-F1, 1.0]], dtype=jnp.float64)
    T12 = jnp.array([[1.0, jnp.asarray(vault_m, dtype=jnp.float64) / nt], [0.0, 1.0]], dtype=jnp.float64)
    R2 = jnp.array([[1.0, 0.0], [-F2, 1.0]], dtype=jnp.float64)
    M = R2 @ T12 @ R1
    # Equivalent power of a system in air is -M[1, 0]
    return float(-M[1, 0])


def _refract_spherical_surface(
    z_ray: jnp.ndarray,
    y_ray: jnp.ndarray,
    dz: jnp.ndarray,
    dy: jnp.ndarray,
    z_vertex: jnp.ndarray,
    radius: jnp.ndarray,
    n1: jnp.ndarray,
    n2: jnp.ndarray,
) -> tuple[jnp.ndarray, jnp.ndarray, jnp.ndarray, jnp.ndarray]:
    """Exact non-paraxial 2D meridional vector Snell refraction at a spherical surface.

    Sphere center at (z_c = z_vertex + radius, y_c = 0). Ray direction (dz, dy) normalized with dz > 0.
    """
    zc = z_vertex + radius
    oz = z_ray - zc
    oy = y_ray
    # Solve |o + s*d|^2 = R^2 -> s^2 + 2*(o.d)*s + (|o|^2 - R^2) = 0
    b = oz * dz + oy * dy
    c = oz * oz + oy * oy - radius * radius
    disc = jnp.maximum(b * b - c, 0.0)
    # Choose intersection nearest to vertex z_vertex
    s1 = -b - jnp.sqrt(disc)
    s2 = -b + jnp.sqrt(disc)
    z1 = z_ray + s1 * dz
    z2 = z_ray + s2 * dz
    s = jnp.where(jnp.abs(z1 - z_vertex) < jnp.abs(z2 - z_vertex), s1, s2)

    zi = z_ray + s * dz
    yi = y_ray + s * dy
    # Unit normal pointing against incoming ray (nz < 0)
    nx_raw = zi - zc
    ny_raw = yi
    n_norm = jnp.sqrt(nx_raw * nx_raw + ny_raw * ny_raw)
    nz = nx_raw / n_norm
    ny = ny_raw / n_norm
    # Ensure normal opposes incident ray: d . n < 0
    dot_dn = dz * nz + dy * ny
    flip = jnp.where(dot_dn > 0.0, -1.0, 1.0)
    nz = nz * flip
    ny = ny * flip
    cos_i = -(dz * nz + dy * ny)
    eta = n1 / n2
    k = 1.0 - eta * eta * (1.0 - cos_i * cos_i)
    cos_t = jnp.sqrt(jnp.maximum(k, 0.0))
    dz_new = eta * dz + (eta * cos_i - cos_t) * nz
    dy_new = eta * dy + (eta * cos_i - cos_t) * ny
    d_norm = jnp.sqrt(dz_new * dz_new + dy_new * dy_new)
    return zi, yi, dz_new / d_norm, dy_new / d_norm


def snell_tear_lens_power(
    r_bozr_m: float,
    r_cornea_m: float,
    vault_m: float,
    ray_height_m: float,
    n_tear: float = 1.336,
) -> float:
    """Exact non-paraxial Snell effective power of an in-air tear slab at marginal height ray_height_m.

    Traces a collimated ray at height y0 parallel to the optical axis through front (r_bozr) and
    back (r_cornea) spherical surfaces separated by vault_m. Effective power = -tan(u_out) / y0
    (and back-vertex power = -tan(u_out) / y_exit). Returns equivalent power -sin(u_out)/y0?
    Using exact axial intercept: z_f = z2 - y2 * (dz2 / dy2), equivalent focal length f_eq = -y0 / tan(u_out),
    so F_eq = -dy2 / (dz2 * y0).
    """
    y0 = jnp.asarray(ray_height_m, dtype=jnp.float64)
    z0 = jnp.float64(-0.005)
    dz0 = jnp.float64(1.0)
    dy0 = jnp.float64(0.0)
    z1, y1, dz1, dy1 = _refract_spherical_surface(
        z0, y0, dz0, dy0,
        jnp.float64(0.0), jnp.asarray(r_bozr_m, dtype=jnp.float64),
        jnp.float64(1.0), jnp.asarray(n_tear, dtype=jnp.float64),
    )
    z2, y2, dz2, dy2 = _refract_spherical_surface(
        z1, y1, dz1, dy1,
        jnp.asarray(vault_m, dtype=jnp.float64), jnp.asarray(r_cornea_m, dtype=jnp.float64),
        jnp.asarray(n_tear, dtype=jnp.float64), jnp.float64(1.0),
    )
    return float(-dy2 / (dz2 * y0))


def snell_gp_lens_power_at_height(
    r_front_m: float,
    r_back_m: float,
    center_thickness_m: float,
    n_lens: float,
    ray_height_m: float,
) -> dict[str, float]:
    """Exact non-paraxial Snell back-vertex power of a spherical GP lens in air at height ray_height_m."""
    y0 = jnp.asarray(ray_height_m, dtype=jnp.float64)
    z0 = jnp.float64(-0.005)
    z1, y1, dz1, dy1 = _refract_spherical_surface(
        z0, y0, jnp.float64(1.0), jnp.float64(0.0),
        jnp.float64(0.0), jnp.asarray(r_front_m, dtype=jnp.float64),
        jnp.float64(1.0), jnp.asarray(n_lens, dtype=jnp.float64),
    )
    z2, y2, dz2, dy2 = _refract_spherical_surface(
        z1, y1, dz1, dy1,
        jnp.asarray(center_thickness_m, dtype=jnp.float64), jnp.asarray(r_back_m, dtype=jnp.float64),
        jnp.asarray(n_lens, dtype=jnp.float64), jnp.float64(1.0),
    )
    # Back focal intercept measured from back vertex z = center_thickness_m
    # Ray exits at (z2, y2) with slope dy2/dz2; crosses axis at z_f = z2 - y2 * dz2 / dy2
    # Back-vertex power F_v = 1 / (z_f - t)
    z_f = z2 - y2 * (dz2 / dy2)
    f_bvp = 1.0 / (z_f - jnp.asarray(center_thickness_m, dtype=jnp.float64))
    f_eq = -dy2 / (dz2 * y0)
    return {
        "bvp_D": float(f_bvp),
        "equiv_power_D": float(f_eq),
        "exit_height_m": float(y2),
    }


def snell_on_eye_gp_defocus(
    r_front_m: float,
    r_back_m: float,
    center_thickness_m: float,
    n_lens: float,
    r_cornea_ant_m: float,
    vault_m: float,
    ray_height_m: float,
    n_tear: float = 1.336,
    n_cornea: float = 1.376,
) -> dict[str, float]:
    """Exact non-paraxial on-eye Snell trace: air(1.0) -> GP(n_lens) -> tear(1.336) -> cornea(1.376).

    Computes the on-eye back-vertex vergence in corneal medium (n_cornea / (z_f - z_cornea))
    for both the GP+tear+cornea stack and the bare cornea (air -> cornea), so spherical aberration
    can be evaluated accurately with tear-film index matching at the GP back surface.
    """
    y0 = jnp.asarray(ray_height_m, dtype=jnp.float64)
    z0 = jnp.float64(-0.005)
    # 1. GP + tear + anterior cornea stack
    z1, y1, dz1, dy1 = _refract_spherical_surface(
        z0, y0, jnp.float64(1.0), jnp.float64(0.0),
        jnp.float64(0.0), jnp.asarray(r_front_m, dtype=jnp.float64),
        jnp.float64(1.0), jnp.asarray(n_lens, dtype=jnp.float64),
    )
    z2, y2, dz2, dy2 = _refract_spherical_surface(
        z1, y1, dz1, dy1,
        jnp.asarray(center_thickness_m, dtype=jnp.float64), jnp.asarray(r_back_m, dtype=jnp.float64),
        jnp.asarray(n_lens, dtype=jnp.float64), jnp.asarray(n_tear, dtype=jnp.float64),
    )
    z_c = jnp.asarray(center_thickness_m + vault_m, dtype=jnp.float64)
    z3, y3, dz3, dy3 = _refract_spherical_surface(
        z2, y2, dz2, dy2,
        z_c, jnp.asarray(r_cornea_ant_m, dtype=jnp.float64),
        jnp.asarray(n_tear, dtype=jnp.float64), jnp.asarray(n_cornea, dtype=jnp.float64),
    )
    zf_stack = z3 - y3 * (dz3 / dy3)
    vergence_stack_D = jnp.asarray(n_cornea, dtype=jnp.float64) / (zf_stack - z_c)

    # 2. Bare cornea reference (air -> cornea at same z_c)
    zb, yb, dzb, dyb = _refract_spherical_surface(
        z0, y0, jnp.float64(1.0), jnp.float64(0.0),
        z_c, jnp.asarray(r_cornea_ant_m, dtype=jnp.float64),
        jnp.float64(1.0), jnp.asarray(n_cornea, dtype=jnp.float64),
    )
    zf_bare = zb - yb * (dzb / dyb)
    vergence_bare_D = jnp.asarray(n_cornea, dtype=jnp.float64) / (zf_bare - z_c)

    return {
        "on_eye_stack_vergence_D": float(vergence_stack_D),
        "bare_cornea_vergence_D": float(vergence_bare_D),
        "induced_power_vs_bare_D": float(vergence_stack_D - vergence_bare_D),
    }


def snell_on_eye_gp_pupil_weighted(
    r_front_m: float,
    r_back_m: float,
    center_thickness_m: float,
    n_lens: float,
    r_cornea_ant_m: float,
    vault_m: float,
    pupil_diam_mm: float,
    n_rays: int = 32,
) -> dict[str, float]:
    """Area-weighted on-eye longitudinal spherical aberration across circular pupil diameter."""
    parax = snell_on_eye_gp_defocus(
        r_front_m, r_back_m, center_thickness_m, n_lens, r_cornea_ant_m, vault_m, 1e-6
    )
    r_max_m = 0.5 * pupil_diam_mm / 1000.0
    # Area-uniform radial sampling u = (r / r_max)^2 in (0, 1)
    shifts = []
    for k in range(n_rays):
        u = (k + 0.5) / float(n_rays)
        yh = r_max_m * float(jnp.sqrt(jnp.float64(u)))
        r = snell_on_eye_gp_defocus(
            r_front_m, r_back_m, center_thickness_m, n_lens, r_cornea_ant_m, vault_m, yh
        )
        shifts.append(r["induced_power_vs_bare_D"] - parax["induced_power_vs_bare_D"])
    marg = snell_on_eye_gp_defocus(
        r_front_m, r_back_m, center_thickness_m, n_lens, r_cornea_ant_m, vault_m, r_max_m
    )
    mean_shift = sum(shifts) / len(shifts)
    rms_shift = float(jnp.sqrt(jnp.mean(jnp.array(shifts, dtype=jnp.float64) ** 2)))
    return {
        "paraxial_induced_D": parax["induced_power_vs_bare_D"],
        "marginal_shift_D": marg["induced_power_vs_bare_D"] - parax["induced_power_vs_bare_D"],
        "pupil_weighted_mean_shift_D": mean_shift,
        "pupil_rms_shift_D": rms_shift,
    }


def jax_annular_pupil_quadrature(
    zone_outer_radii_mm: Sequence[float],
    zone_powers_D: Sequence[float],
    pupil_radius_mm: float,
    n_points: int = 2048,
) -> dict[str, float]:
    """Independent midpoint radial quadrature over circular pupil [0, R_p] (in r^2 area coordinate u = r^2)."""
    # Exact change of variable u = (r / R_p)^2 in [0, 1] integrates annular piecewise constants accurately
    R_p = jnp.asarray(pupil_radius_mm, dtype=jnp.float64)
    u = (jnp.arange(n_points, dtype=jnp.float64) + 0.5) / float(n_points)
    r = R_p * jnp.sqrt(u)
    radii = jnp.asarray(zone_outer_radii_mm, dtype=jnp.float64)
    powers = jnp.asarray(zone_powers_D, dtype=jnp.float64)
    idx = jnp.searchsorted(radii, r, side="left")
    idx = jnp.minimum(idx, powers.shape[0] - 1)
    p_samples = powers[idx]
    mean_p = jnp.mean(p_samples)
    var_p = jnp.mean((p_samples - mean_p) ** 2)
    return {"mean_power_D": float(mean_p), "variance_D2": float(var_p), "n_points": n_points}
