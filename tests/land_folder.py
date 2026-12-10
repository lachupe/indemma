import json
import os
import zlib

import numpy as np

from bake.fineio import write_fine

PER = 8
TEXELS = 2


def write_land(folder, box, heights=None, water=None, banks=None):
    """A land folder over `box` (west, east, south, north): `heights` {(x, y): fine height of the whole cell}, `water` {(x, y): the
    blue of each of its texels, a list of TEXELS * TEXELS or one value}, `banks` surface.json's borders.banks."""
    west, east, south, north = box
    wide, deep = east - west + 1, north - south + 1
    os.makedirs(folder, exist_ok=True)
    fine = np.zeros((deep * PER, wide * PER), np.float32)
    classes = np.zeros((deep * TEXELS, wide * TEXELS, 4), np.uint8)
    for (x, y), h in (heights or {}).items():
        fine[(north - y) * PER:(north - y + 1) * PER, (x - west) * PER:(x - west + 1) * PER] = h
    for (x, y), blue in (water or {}).items():
        blues = blue if isinstance(blue, (list, tuple)) else [blue] * (TEXELS * TEXELS)
        for n, b in enumerate(blues):
            classes[(north - y) * TEXELS + n // TEXELS, (x - west) * TEXELS + n % TEXELS, 2] = b
    codec, _, _ = write_fine(os.path.join(folder, "height_fine.bin"), fine, level=3)
    with open(os.path.join(folder, "classes.bin"), "wb") as handle:
        handle.write(zlib.compress(classes.tobytes()))
    with open(os.path.join(folder, "surface.json"), "w") as handle:
        json.dump({"borders": {"banks": banks or {}}}, handle)
    meta = {"schema": 1, "box": {"west": west, "east": east, "south": south, "north": north},
            "height_fine": {"file": "height_fine.bin", "width": wide * PER, "height": deep * PER, "codec": codec, "points_per_cell": PER},
            "classes": {"file": "classes.bin", "width": wide * TEXELS, "height": deep * TEXELS},
            "surface": {"document": "surface.json"}}
    with open(os.path.join(folder, "world.json"), "w") as handle:
        json.dump(meta, handle)
    return folder
