"""What a laid planes tile does to the land inside the reach of a later tile, as one digest (BAKE.108).

The land a tile's solve sees is a fold: for every point the surface's land, then the results of the earlier tiles whose window holds the point, in
the colours' order. So a tile's key names the surface's land and water in its reach (planes_keep.TILE_READS `land.*`) and, for each earlier
tile near it, this digest: that tile's result cut to the reach. It holds every effect the laying (planes_faces.write_world()) has there on what
a solve reads, and nothing of what the result does elsewhere:

  - the weight and the heights it eases in, and which points are its own cells (the water that lay there goes);
  - its water: which points are one reach, and each such reach's level;
  - the bed under its sheet. The sheet at a point hangs on water far from it (a chamfer over a whole block), so the sheet itself is in, not the
    labels round it; and the feet and lips of its falls that stand within their own reach of the points;
  - the rooms of water it names a reach for, with the reach's kind, wherever that reach's water lies.

A reach is named by its first point here, never by its number, which moves with water elsewhere. What hangs on the land before the tile (old
water, the sea) hangs on it at the point alone, so the surface's part and the earlier cuts hold it. One thing reaches past a point: a bed that
would stand as a needle settles against the ring round it (land_mask.write()). The digest covers READ_CELLS round the later tile, its solve
reads planes_keep.seen_window(): the points between are the room for that.
"""
from __future__ import annotations

import numpy as np

from bake.planes import planes_faces as pf
from bake.shared.grid import FINE
from bake.shared.tile_pieces import digest_of
from bake.water import water_model, water_verdict


def _meet(a, b):
    return max(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), min(a[3], b[3])


class Laid:
    """One tile's result `res` as it is laid on a grid of `shape` points over `box`, whatever land lies under it."""

    def __init__(self, res, shape, box):
        self.win, self.core, self.box = res["win"], pf.core_points(res), box
        j0, _j1, i0, _i1 = self.win
        J0, J1, I0, I1 = self.core
        own = (slice(J0 - j0, J1 - j0), slice(I0 - i0, I1 - i0))
        ins, self.weight = pf.own_weight(res)
        self.land = np.where(self.weight > 0.0, res["land"], np.float32(0.0))
        water = res["game"]["water"]
        self.label = np.where(ins, water["_label"], 0)
        steps = pf.laid_steps(res)
        doc = {"reaches": [dict(reach, id=n + 1) for n, reach in enumerate(water["_reaches"])], "steps": steps}
        self.model = water_verdict.SheetModel(doc)
        self.sheet = np.full(ins.shape, np.nan, np.float32)
        if (self.label > 0).any():
            y0, y1, x0, x1 = pf.bed_box([self.core], shape)
            final = np.zeros((y1 - y0, x1 - x0), np.int32)
            there = (slice(J0 - y0, J1 - y0), slice(I0 - x0, I1 - x0))
            final[there] = self.label[own]
            self.sheet[own] = water_verdict.sheet_grid(final, doc)[there]
        self.falls = []
        for step in steps:
            upper, lower = int(step["upper"]), int(step["lower"])
            if min(upper, lower) * self.model.count + max(upper, lower) in self.model.parted_set:
                self.falls.append(("foot", lower, float(step["drop"]), step["foot"], water_verdict.PLUNGE_REACH))
                self.falls.append(("lip", upper, 0.0, step["lip"], water_verdict.LIP_REACH))
        rooms = res["game"]["rooms"]
        self.rooms = {rid: reach["kind"] for reach in water["_reaches"] for rid in reach["rooms"]
                      if rid in rooms and water_model.paints_room(rooms[rid], box, self.core, FINE)}
        self.room_records = rooms

    def cut(self, reach):
        """The digest of all this tile does inside the points `reach` (j0, j1, i0, i1)."""
        win = _meet(self.win, reach)
        a, b, c, d = win
        if a >= b or c >= d:
            return digest_of(None)
        j0, _j1, i0, _i1 = self.win
        here = (slice(a - j0, b - j0), slice(c - i0, d - i0))
        label = self.label[here]
        ids, first = np.unique(label, return_index=True)
        ids = ids[np.argsort(first)]
        ids = ids[ids > 0]
        rank = np.zeros(self.model.count, np.int64)
        rank[ids] = np.arange(1, len(ids) + 1)
        falls = []
        for part, reach_id, drop, points, far in self.falls:
            near = [[int(x), int(y)] for x, y in points if a - far <= y < b + far and c - far <= x < d + far]
            if rank[reach_id] and near:
                falls.append([part, int(rank[reach_id]), drop, near])
        rooms = sorted((rid, kind) for rid, kind in self.rooms.items() if water_model.paints_room(self.room_records[rid], self.box, win, FINE))
        return digest_of([win, _meet(self.core, win), self.weight[here], self.land[here], rank[label], self.model.level[ids], self.model.shallow[ids],
                          self.sheet[here], falls, rooms])
