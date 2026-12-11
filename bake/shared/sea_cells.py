import math

import numpy as np

from bake.shared.world_io import read_raster

MASK_FILE = "sea_mask.bin"
MASK_META = "sea_mask.json"


def read_sea_mask(folder, spec, file=MASK_FILE):
    return read_raster(folder, dict(spec, file=file)) >= 128


def mask_texels_per_cell(meta):
    classes = meta.get("classes") or {}
    height = meta.get("height") or {}
    return int(classes.get("texels_per_room", height.get("texels_per_room", 2)))


def touches_sea(mask: np.ndarray, box: dict, per: int, x: float, y: float) -> bool:
    """Whether any sea texel belongs to the cell containing the world point (x, y)."""
    i0 = math.floor(x - box["west"] + 0.5) * per
    j0 = math.floor(box["north"] - y + 0.5) * per
    i1, j1 = i0 + per, j0 + per
    if not (0 <= i0 < i1 <= mask.shape[1] and 0 <= j0 < j1 <= mask.shape[0]):
        return False
    return bool(mask[j0:j1, i0:i1].any())
