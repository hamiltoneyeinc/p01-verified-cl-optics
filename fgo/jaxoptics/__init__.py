"""Independent JAX float64 ray-tracing and optical quadrature oracles."""
from .ray_oracle import (
    abcd_thick_tear_power,
    abcd_vertex_power,
    jax_annular_pupil_quadrature,
    snell_gp_lens_power_at_height,
    snell_on_eye_gp_defocus,
    snell_on_eye_gp_pupil_weighted,
    snell_tear_lens_power,
)

__all__ = [
    "abcd_vertex_power",
    "abcd_thick_tear_power",
    "snell_tear_lens_power",
    "snell_gp_lens_power_at_height",
    "snell_on_eye_gp_defocus",
    "snell_on_eye_gp_pupil_weighted",
    "jax_annular_pupil_quadrature",
]
