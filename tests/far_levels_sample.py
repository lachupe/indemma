import hashlib
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake import bc3, far_levels_file as flf  # noqa: E402

LEVELS = [flf.level(2, 16, 3), flf.level(8, 8, 2)]
TILES = [(0, -1, -1), (0, 0, 0), (0, 3, -2), (1, 0, 0), (1, -5, 7)]
SAMPLES = [(0, 0), (5, 9), (15, 15), (7, 2)]


def pixels(key, index, side):
    y, x = np.mgrid[0:side, 0:side]
    seed = (key[0] * 7 + key[1] * 13 + key[2] * 31 + index * 3) & 255
    return np.stack([(x * 16 + seed) & 255, (y * 16 + 2 * seed) & 255, np.full_like(x, seed), (x * y + seed) & 255], -1).astype(np.uint8)


def sample(folder, limit=flf.PART_LIMIT):
    blobs, expected = {}, []
    for key in TILES:
        shape = LEVELS[key[0]]
        passes = [bc3.encode(pixels(key, index, shape["tile"])) for index in range(shape["passes"])]
        blobs[key] = flf.blob_of(shape, passes)
        decoded = [bc3.decode(p, shape["tile"], shape["tile"]) for p in passes]
        expected.append({"level": key[0], "tile": [key[1], key[2]],
                         "sha256": [hashlib.sha256(p).hexdigest() for p in passes],
                         "samples": [[[int(v) for v in d[s % shape["tile"], e % shape["tile"]]] for e, s in SAMPLES] for d in decoded]})
    spec = flf.write(folder, LEVELS, blobs, limit=limit)
    return {"spec": spec, "tiles": expected, "absent": [[0, 1, 0], [1, 0, 1], [2, 0, 0]], "samples": SAMPLES}


if __name__ == "__main__":
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    limit = int(sys.argv[2]) if len(sys.argv) > 2 else flf.PART_LIMIT
    with open(os.path.join(folder, "expected.json"), "w") as handle:
        json.dump(sample(folder, limit), handle)
