from __future__ import annotations

import numpy as np

NEAR_CELLS = 16
TILE_CELLS = 16


def tile_name(key):
    return "%d_%d_%d" % key


def level(texel, tile, passes, apron):
    return {"texel": float(texel), "tile": int(tile), "passes": int(passes), "apron": int(apron)}


def side_of(spec_level):
    return spec_level["tile"] + 2 * spec_level["apron"]


def grown(cells, by):
    rows, columns = cells.shape
    total = np.pad(np.cumsum(np.cumsum(cells, 0, dtype=np.int64), 1), ((1, 0), (1, 0)))
    top, low = np.clip(np.arange(rows) - by, 0, rows), np.clip(np.arange(rows) + by + 1, 0, rows)
    left, right = np.clip(np.arange(columns) - by, 0, columns), np.clip(np.arange(columns) + by + 1, 0, columns)
    return total[np.ix_(low, right)] - total[np.ix_(top, right)] - total[np.ix_(low, left)] + total[np.ix_(top, left)] > 0


def near_tiles(land, cells):
    high, wide = land.array.shape[:2]
    said = np.array(cells, np.int64).reshape(-1, 2)
    columns, rows = said[:, 0] - land.left, -said[:, 1] - land.top
    inside = (rows >= 0) & (rows < high) & (columns >= 0) & (columns < wide)
    marked = np.zeros((high, wide), bool)
    marked[rows[inside], columns[inside]] = True
    rows, columns = np.nonzero(grown(marked, NEAR_CELLS) & (land.array > 0))
    tiles = np.unique(np.stack([(rows + land.top) // TILE_CELLS, (columns + land.left) // TILE_CELLS], 1), axis=0)
    return [(int(x), int(s)) for s, x in tiles]
