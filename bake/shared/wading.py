"""How deep the water stands over the drawn land, and the most a figure wades. `land` and `sheet` are grids on height_fine's points
(`sheet` NaN where no water stands), `box` the world's box in cells; the one reader of a depth for walk_depth and the people's floor.
WADE_MOST is in units: SHALLOW's channel depth (bake/planes_faces.CHANNEL, 0.7) and a hair for the float16 land."""
import numpy as np

from bake.shared.grid import FINE

WADE_MOST = 0.8


def depths(land, sheet, box, easts, norths):
    """The water over the land at the fine point nearest each place (in cells), NaN where the place is dry or off the grid."""
    i = np.rint((np.asarray(easts, np.float64) - box["west"] + 0.5) * FINE - 0.5).astype(np.int64)
    j = np.rint((box["north"] + 0.5 - np.asarray(norths, np.float64)) * FINE - 0.5).astype(np.int64)
    on = (j >= 0) & (j < land.shape[0]) & (i >= 0) & (i < land.shape[1])
    out = np.full(i.shape, np.nan)
    out[on] = sheet[j[on], i[on]].astype(np.float64) - land[j[on], i[on]]
    return out
