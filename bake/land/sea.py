"""The world's sea apart from its lakes (FEAT.54, BAKE.16): the bake's own sea mask, made from the classes it wrote.

The bake's classes have one water class for the sea and the lakes (blue 255; rivers 200), so the world's shader could not tell the
Gulf from Lake Evendim. The mask is 255 on the sea's water (the water texels, blue 230 and over, joined four ways to the edge of
the world's box through water alone: rivers are not crossed) and 0 everywhere else, lakes included.

It is a stage of the bake, never a file a person reruns: the planes stage makes it from this bake's classes.bin before its tiles
(planes_faces_stage.write_sea_mask) and again when the tiles are done, and writes sea_mask.bin with sea_mask.json's
`classes_sha256` (the client checks it at load: WorldSurface.sea_mask_current). A bake reads no sea mask a bake left."""
import numpy as np

from bake.shared import land_codecs  # noqa: E402

WATER = land_codecs.WATER_SEA_READ


def _runs(water):
    """The rows' runs of water: (rows, starts, ends), ends exclusive, in row then column order."""
    height, width = water.shape
    padded = np.zeros((height, width + 2), np.int8)
    padded[:, 1:-1] = water
    step = np.diff(padded, axis=1)
    rows, starts = np.nonzero(step == 1)
    _rows, ends = np.nonzero(step == -1)
    return rows, starts, ends


def sea_mask(classes, width, height):
    """255 on the water texels joined to the box's edge through water (four ways), 0 elsewhere: the rows' runs of water joined where
    runs of neighbouring rows share a column, the groups that reach the edge kept."""
    water = np.frombuffer(classes, np.uint8)[2::4][:width * height].reshape(height, width) >= WATER
    rows, starts, ends = _runs(water)
    span = width + 1
    start_key, end_key = rows * span + starts, rows * span + ends
    lo = np.searchsorted(end_key, (rows + 1) * span + starts, "right")
    hi = np.searchsorted(start_key, (rows + 1) * span + ends, "left")
    count = np.maximum(hi - lo, 0)
    above = np.repeat(np.arange(len(rows)), count)
    below = np.repeat(lo, count) + (np.arange(int(count.sum())) - np.repeat(np.cumsum(count) - count, count))
    parent = list(range(len(rows)))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for a, b in zip(above.tolist(), below.tolist()):
        ra, rb = root(a), root(b)
        if ra != rb:
            parent[max(ra, rb)] = min(ra, rb)
    roots = np.array([root(i) for i in range(len(rows))], np.int64)
    edge = (rows == 0) | (rows == height - 1) | (starts == 0) | (ends == width)
    sea = np.isin(roots, roots[edge])
    marks = np.zeros((height, width + 1), np.int32)
    np.add.at(marks, (rows[sea], starts[sea]), 1)
    np.add.at(marks, (rows[sea], ends[sea]), -1)
    return bytearray(np.where(np.cumsum(marks, axis=1)[:, :width] > 0, 255, 0).astype(np.uint8).tobytes())
