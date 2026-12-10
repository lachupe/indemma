"""The surface's solvers: the quick SOR membrane and the release spline in tension (conjugate gradients).

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import math

import numpy as np

from bake.shared.surface_recipe import CG_ITERATIONS, CG_TOL, EPS, SOR_OMEGA, SOR_SWEEPS


# =============================================================================================================================
# The solvers
# =============================================================================================================================
def lap(r, wh, wv):
    """The graph Laplacian (Lr)_p = sum over neighbours q of w (r_p - r_q), edge weights wh (H, W-1) and wv (H-1, W); no neighbour beyond the window."""
    out = np.zeros_like(r)
    d = (r[:, 1:] - r[:, :-1]) * wh
    out[:, :-1] -= d
    out[:, 1:] += d
    d = (r[1:, :] - r[:-1, :]) * wv
    out[:-1, :] -= d
    out[1:, :] += d
    return out


def quick_solve(fixed, fval, ch, cv, sweeps=SOR_SWEEPS, omega=SOR_OMEGA):
    """The membrane of the residual: red-black SOR sweeps, the fixed values held, no sweep across a cut, zero beyond the window."""
    H, W = fixed.shape
    r = np.where(fixed, fval, 0.0)
    wl = np.ones((H, W)); wr = np.ones((H, W)); wu = np.ones((H, W)); wd = np.ones((H, W))
    wr[:, :-1] = ~ch
    wl[:, 1:] = ~ch
    wd[:-1, :] = ~cv
    wu[1:, :] = ~cv
    wsum = np.maximum(wl + wr + wu + wd, 1.0)
    jj, ii = np.mgrid[0:H, 0:W]
    reds = [((ii + jj) % 2 == c) & ~fixed for c in (0, 1)]
    for _ in range(sweeps):
        for upd in reds:
            nb = np.zeros_like(r)
            nb[:, 1:] += wl[:, 1:] * r[:, :-1]
            nb[:, :-1] += wr[:, :-1] * r[:, 1:]
            nb[1:, :] += wu[1:, :] * r[:-1, :]
            nb[:-1, :] += wd[:-1, :] * r[1:, :]
            r = np.where(upd, r + omega * (nb / wsum - r), r)
    return r


def release_solve(hard, hv, sw, st, T, ch, cv, r0, iterations=CG_ITERATIONS, tol=CG_TOL):
    """Minimise sum T c (dr)^2 + (1-T) (L_c r)^2 + sw (r - st)^2 + eps r^2 with r = hv on `hard`, by conjugate gradients from r0
    (matrix free, float64, stopped by the tolerance, the cap never met by a sound tile). Returns (r, iterations used, final relative residual)."""
    H, W = hard.shape
    wh = (~ch).astype(np.float64)
    wv = (~cv).astype(np.float64)
    Th = (T[:, :-1] + T[:, 1:]) / 2.0 * wh
    Tv = (T[:-1, :] + T[1:, :]) / 2.0 * wv
    S = 1.0 - T
    diag = sw + EPS
    free = ~hard

    def A(r):
        return lap(r, Th, Tv) + lap(S * lap(r, wh, wv), wh, wv) + diag * r

    rh = np.where(hard, hv, 0.0)
    b = sw * st - A(rh)
    b[hard] = 0.0
    x = np.where(hard, 0.0, r0 - rh)
    res = b - A(x)
    res[hard] = 0.0
    p = res.copy()
    rs = float((res * res).sum())
    b2 = max(float((b * b).sum()), 1e-30)
    used = 0
    for used in range(1, iterations + 1):
        Ap = A(p)
        Ap[hard] = 0.0
        denom = float((p * Ap).sum())
        if denom <= 0:
            break
        alpha = rs / denom
        x += alpha * p
        res -= alpha * Ap
        rs_new = float((res * res).sum())
        if rs_new <= tol * tol * b2:
            rs = rs_new
            break
        p = res + (rs_new / rs) * p
        rs = rs_new
    return rh + np.where(free, x, 0.0), used, math.sqrt(rs / b2)
