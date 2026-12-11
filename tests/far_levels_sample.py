import hashlib
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)
import numpy as np  # noqa: E402
from bake.far import far_levels_file as flf, far_packed  # noqa: E402

LEVELS = [flf.level(2, 16, 3, 4), flf.level(8, 8, 2, 2)]
TILES = [(0, -1, -1), (0, 0, 0), (0, 3, -2), (1, 0, 0), (1, -5, 7)]
SAMPLES = [(0, 0), (5, 9), (15, 15), (7, 2)]
SPLIT = 2500
WINDOW_LEVELS = [flf.level(2, 16, 2, 4), flf.level(8, 16, 2, 4)]
WINDOW_TILES = [(0, x, s) for x in range(-2, 3) for s in range(-2, 3)] + [(1, 0, 0), (1, -1, 0)]


def pixels(key, index, side):
    y, x = np.mgrid[0:side, 0:side]
    seed = (key[0] * 7 + key[1] * 13 + key[2] * 31 + index * 3) & 255
    return np.stack([(x * 16 + seed) & 255, (y * 16 + 2 * seed) & 255, np.full_like(x, seed), (x * y + seed) & 255], -1).astype(np.uint8)


def sample(folder, limit=flf.PART_LIMIT):
    blobs, expected = {}, []
    for key in TILES:
        shape = LEVELS[key[0]]
        side = flf.side_of(shape)
        passes = [far_packed.encode_pass(shape, pixels(key, index, side)) for index in range(shape["passes"])]
        blobs[key] = flf.blob_of(shape, passes)
        decoded = [flf.mips_in(shape, p) for p in passes]
        expected.append({"level": key[0], "tile": [key[1], key[2]], "mips": flf.mips_of(shape), "bytes": flf.pass_bytes(shape),
                         "sha256": [hashlib.sha256(p).hexdigest() for p in passes],
                         "samples": [[[[int(v) for v in m[s % len(m), e % len(m)]] for e, s in SAMPLES] for m in d] for d in decoded]})
    parts = flf.write(folder, LEVELS, blobs, limit=limit)
    return {"levels": LEVELS, "parts": parts, "tiles": expected, "absent": [[0, 1, 0], [1, 0, 1], [2, 0, 0]], "samples": SAMPLES}


def window_sample(folder):
    blobs = {}
    for key in WINDOW_TILES:
        shape = WINDOW_LEVELS[key[0]]
        side = flf.side_of(shape)
        blobs[key] = flf.blob_of(shape, [far_packed.encode_pass(shape, pixels(key, index, side)) for index in range(shape["passes"])])
    flf.write(folder, WINDOW_LEVELS, blobs)


if __name__ == "__main__":
    folder = sys.argv[1]
    os.makedirs(folder, exist_ok=True)
    if len(sys.argv) > 2 and sys.argv[2] == "window":
        window_sample(folder)
        sys.exit(0)
    limit = int(sys.argv[2]) if len(sys.argv) > 2 else SPLIT
    with open(os.path.join(folder, "expected.json"), "w") as handle:
        json.dump(sample(folder, limit), handle)
