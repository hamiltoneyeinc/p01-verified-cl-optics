"""Thibos (1997) power vectors, transposition, cross-cylinder algebra, and LARS rotation."""
from __future__ import annotations

import math
from typing import Literal


def rx_to_pv(sphere_D: float, cyl_D: float, axis_deg: float) -> tuple[float, float, float]:
    """Convert sphero-cylinder (S, C, axis_deg) to Thibos power vector (M, J0, J45)."""
    alpha = math.radians(axis_deg)
    M = sphere_D + 0.5 * cyl_D
    J0 = -0.5 * cyl_D * math.cos(2.0 * alpha)
    J45 = -0.5 * cyl_D * math.sin(2.0 * alpha)
    return (M, J0, J45)


def pv_to_minus_cyl(M: float, J0: float, J45: float, eps: float = 1e-12) -> tuple[float, float, float]:
    """Convert Thibos power vector (M, J0, J45) to canonical minus-cylinder (S, C <= 0, axis in (0,180])."""
    j_norm = math.hypot(J0, J45)
    if j_norm < eps:
        return (M, 0.0, 0.0)
    C = -2.0 * j_norm
    S = M - 0.5 * C  # = M + j_norm
    # Since J0 = -(C/2) cos(2a) = j_norm cos(2a), J45 = j_norm sin(2a)
    two_alpha = math.atan2(J45, J0)
    alpha_deg = (0.5 * math.degrees(two_alpha)) % 180.0
    if alpha_deg <= 1e-12:
        alpha_deg = 180.0
    return (S, C, alpha_deg)


def transpose_rx(sphere_D: float, cyl_D: float, axis_deg: float) -> tuple[float, float, float]:
    """Transpose between plus- and minus-cylinder forms."""
    if abs(cyl_D) < 1e-12:
        return (sphere_D, 0.0, 0.0)
    ax = (axis_deg + 90.0) % 180.0
    if ax <= 1e-12:
        ax = 180.0
    return (sphere_D + cyl_D, -cyl_D, ax)


def add_rx_same_plane(
    rx1: tuple[float, float, float],
    rx2: tuple[float, float, float],
) -> tuple[float, float, float]:
    """Add two sphero-cylindrical powers located in the SAME optical plane."""
    m1, j01, j451 = rx_to_pv(*rx1)
    m2, j02, j452 = rx_to_pv(*rx2)
    return pv_to_minus_cyl(m1 + m2, j01 + j02, j451 + j452)


def subtract_rx_same_plane(
    target_rx: tuple[float, float, float],
    lens_rx: tuple[float, float, float],
) -> tuple[float, float, float]:
    """Residual power (target - lens) in the SAME optical plane."""
    m1, j01, j451 = rx_to_pv(*target_rx)
    m2, j02, j452 = rx_to_pv(*lens_rx)
    return pv_to_minus_cyl(m1 - m2, j01 - j02, j451 - j452)


def rotated_cylinder_residual(cyl_D: float, rotation_deg: float) -> float:
    """Exact magnitude of residual cylinder when a cylinder C rotates by rotation_deg: 2*|C|*|sin(theta)|."""
    return 2.0 * abs(cyl_D) * abs(math.sin(math.radians(rotation_deg)))


def lars_compensate(
    target_axis_deg: float,
    observed_rotation_deg: float,
    direction: Literal["left_cw", "right_ccw"],
    cyl_D: float = -1.0,
) -> float:
    """Clinician-view LARS compensation (Left Add, Right Subtract) in (0, 180].

    When viewed facing the patient, a clockwise rotation (bottom mark rotates toward patient's right /
    clinician's left) ADDS to the ordered axis; counter-clockwise (clinician's right) SUBTRACTS.
    Returns 0.0 if cyl_D == 0 (axis undefined).
    """
    if abs(cyl_D) < 1e-12:
        return 0.0
    if observed_rotation_deg < 0:
        raise ValueError("observed_rotation_deg magnitude must be nonnegative; encode sign in direction")
    if direction == "left_cw":
        out = (target_axis_deg + observed_rotation_deg) % 180.0
    elif direction == "right_ccw":
        out = (target_axis_deg - observed_rotation_deg) % 180.0
    else:
        raise ValueError(f"Unknown LARS direction: {direction}")
    return 180.0 if out <= 1e-12 else out
