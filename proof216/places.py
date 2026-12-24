import sys, collections
import numpy as np
import data
from data import cc, far, W, N
PLACES = {"1": (440, -158), "1b": (209, -77), "2": (217, -77), "2b": (262, -166), "3": (398, -67), "3b": (43, -48), "4": (361, -143), "4b": (456, -49), "5": (258, -174), "5b": (64, -67), "6": (163, -82), "6b": (361, -67), "7": (515, -153), "8": (84, -77)}
if __name__ == "__main__":
    own = np.unpackbits(np.frombuffer(data.raw("surface_mask.bin"), np.uint8), bitorder="little")[:data.WD * data.HT].reshape(data.HT, data.WD)
    paint, ways = [np.frombuffer(data.raw(f), np.uint8).reshape(1952, 4640, 4) for f in ("paint.bin", "paint_ways.bin")]
    for k, (cx, cy) in PLACES.items():
        r, c = N - cy, cx - W
        s = np.s_[r - 3:r + 4, c - 3:c + 4]
        g = far("grounds")[s]
        kind = np.floor(g[..., 3] / 28 + .5).astype(int) - 1
        reg = far("cover_region")[s]
        road = collections.Counter((cc.ROAD_SURFACES[(int(a[3]) >> 4) & 15], cc.ROAD_CONDITIONS[(int(a[0]) >> 5) & 3]) for a in reg.reshape(-1, 4))
        base = collections.Counter(list(cc.B)[list(cc.B.values()).index(int(b) & 31)] if (int(b) & 31) in cc.B.values() else "none" for b in far("cover_base")[s][..., 0].ravel())
        r0, c0 = (-14 - cy - 3) * 8 , (cx - 28 - 3) * 8
        p, w = paint[r0:r0 + 56, c0:c0 + 56], ways[r0:r0 + 56, c0:c0 + 56]
        on = (w[..., 3] > 127) & (p[..., 2] >= 115)
        print(k, (cx, cy), "owned", own[s].mean().round(2), "kinds", dict(collections.Counter(kind.ravel().tolist())), "marked pts", int(on.sum()), "half", np.round(np.percentile(w[..., 2][on] / 32, [0, 50, 100]), 2) if on.any() else None, "walk pts", int(((w[..., 3] > 127) & (p[..., 2] > 5) & (p[..., 2] < 115)).sum()))
        print("    roads", dict(road)); print("    cover", dict(base))
NAMES = {
    "1": "Lorien: The Heart of Lorien and the Forest Road (white elven paving)",
    "1b": "Old East Road: Small Path through Some Hills (field cobbles, kerb, gravel way)",
    "2": "Chetwood: Mature and Overgrown Coppice, Logging Trail (dirt way over forest walks)",
    "3": "Ettenmoors: Loudwater Plains at the Wild Forest (forest edge)",
    "4": "Redhorn Pass: Among the Mountains (rock and scree)",
    "5": "Swanfleet: The Glanduin and its marsh (water room, marsh, shore)",
    "6": "The Shire: A Furrowed Field and Lush Farmland (crop rows, plot edges)",
    "7": "Southern Mirkwood: Black Hills (the thinnest paths)",
    "8": "Extra place: the largest bare rock ground (map cell 84 east, 77 south)"}
