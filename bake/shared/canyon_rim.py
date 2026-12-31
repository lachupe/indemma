"""The level a canyon's wall stands to: canyon_planes draws the wall, closed_sides reads whether it is a cliff."""
import numpy as np

from bake.shared.grid import STEEP_MIN


def canyon_rim(across, bed, depth, crossing):
    if across is None:
        return bed + depth
    return np.maximum(across, bed + np.minimum(depth, STEEP_MIN)) if crossing else across
