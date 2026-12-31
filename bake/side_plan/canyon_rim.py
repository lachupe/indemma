from __future__ import annotations

import numpy as np

from bake.shared.grid import STEEP_MIN


def canyon_rim(across, bed, depth, crossing):
    if across is None:
        return bed + depth
    return np.maximum(across, bed + np.minimum(depth, STEEP_MIN)) if crossing else across
