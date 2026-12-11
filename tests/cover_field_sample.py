import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake.surface import cover_field as cf, cover_stage, land_table  # noqa: E402


def write(cover_path, cells_wide, cells_deep, west, north, folder):
    with open(cover_path, "rb") as handle:
        tex = np.frombuffer(handle.read(), np.uint8).reshape(cells_deep, cells_wide * cf.cc.TEXELS_PER_CELL, 4)
    window = cover_stage.field_window(tex, {"west": west, "north": north})
    tiles = {at: cf.tile(window, at[0], at[1], land_table.NEAR_FADE) for at in cf.tiles_of(window)}
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, cf.FILE), "wb") as handle:
        handle.write(cf.pack_file(tiles))
    with open(os.path.join(folder, "field.json"), "w") as handle:
        json.dump(cf.spec(), handle)


if __name__ == "__main__":
    write(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), sys.argv[6])
