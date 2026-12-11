"""The bake's hashed lattice noise and the smoothstep, on numpy arrays. This module owns its definition: nothing requires it to
agree with the client (layout_land.gd's lattice, the same arithmetic, is only the miniatures' own wander; the land's detail
is baked, BAKE.15). Moved verbatim from tools/world_bake.py, where surface_bake.py held a byte-identical copy; both
re-export these names."""
from __future__ import annotations

import numpy as np


def _lattice(i, j):
    """The lattice value at integer points (i, j), on integer arrays."""
    h = (i * 374761393 + j * 668265263) & 0x7FFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


_A, _B, _K, _M = np.uint32(374761393), np.uint32(668265263), np.uint32(1274126177), np.uint32(0x7FFFFFFF)


def cell_hash(a, b, salt=0):
    with np.errstate(over="ignore"):
        h = (np.asarray(a).astype(np.int64).astype(np.uint32) * np.uint32(1597334677)) ^ \
            (np.asarray(b).astype(np.int64).astype(np.uint32) * np.uint32(3812015801)) ^ \
            (np.asarray(salt).astype(np.int64).astype(np.uint32) * np.uint32(2654435761))
        h ^= h >> np.uint32(15)
        h *= np.uint32(2246822519)
        h ^= h >> np.uint32(13)
    return (h & np.uint32(16777215)).astype(np.float64) / 16777215.0


def _mixed(s):
    """_lattice() of the sum s = i * 374761393 + j * 668265263 taken mod 2 ** 32 (uint32): every step of _lattice() keeps only the low 31
    bits, which the low 32 bits of each product and sum determine, so the same values as _lattice() on int64 (FEAT.107)."""
    h = s & _M
    h = ((h ^ (h >> np.uint32(13))) * _K) & _M
    return ((h ^ (h >> np.uint32(16))) & np.uint32(0xFFFF)) / 65535.0


def value_noise(px, py):
    """layout_land.gd value_noise(), on arrays: 0 to 1. The lattice in uint32 with each row's and column's product made once
    (_mixed()): the same floats as _lattice() on int64, about a third faster (FEAT.107, tests.test_bake_speedups)."""
    fx, fy = np.floor(px), np.floor(py)
    tx, ty = px - fx, py - fy
    tx, ty = tx * tx * (3.0 - 2.0 * tx), ty * ty * (3.0 - 2.0 * ty)
    with np.errstate(over="ignore"):
        ia = np.asarray(fx).astype(np.int64).astype(np.uint32) * _A
        jb = np.asarray(fy).astype(np.int64).astype(np.uint32) * _B
        a, b = _mixed(ia + jb), _mixed(ia + _A + jb)
        c, d = _mixed(ia + jb + _B), _mixed(ia + _A + jb + _B)
    top = a + (b - a) * tx
    return top + ((c + (d - c) * tx) - top) * ty


def _smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


smoothstep = _smoothstep
