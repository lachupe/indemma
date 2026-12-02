"""The support surface (FIX.792): what a thing laid by the bake stands on. One rule: the drawn land everywhere, except inside the rectangle of a
floor the game DRAWS (a plate of surface.json with a `kind`: a built floor, a dug floor, a deck, a bridge), where it is that floor's level.

A room's floor number is not ground: a land room has a `floor` in heights.json although the land holds it and no plate is drawn there. Courses
laid at such a number hung over fallen land (45,000 side pieces on 2,671 sides, storage/rootcause-2026-12-02/findings/floating-TICKET.md).
Everything the bake stands on the ground reads Support.at(); a level as a free number is not a ground.

  python3 -m bake.support --world=DIR [--over=0.05]     count the pieces of DIR/side_pieces.bin that hang (hanging(); frame 0, storey 0)
"""
from __future__ import annotations

import json
import os

import numpy as np

UNIT = 16.0                 # units of a cell (Grid.SIZE)
DRAWN_KINDS = ("built", "floor", "deck", "bridge")      # surface.json plates the game draws as a floor of their own; the rest are the land's


def drawn_plates(surface_doc):
    """[(id, x0, x1, y0, y1, level)] of the plates of a surface document (surface.json) the game draws as floors, in units of the world frame."""
    out = []
    for pid, p in (surface_doc.get("plates") or {}).items():
        if p.get("kind") not in DRAWN_KINDS:
            continue
        cx, cy = float(p["c"][0]) * UNIT, float(p["c"][1]) * UNIT
        hw, hh = float((p.get("part") or [UNIT, UNIT])[0]) / 2.0, float((p.get("part") or [UNIT, UNIT])[1]) / 2.0
        out.append((str(pid), cx - hw, cx + hw, cy - hh, cy + hh, float(p["f"])))
    return out


class Support:
    """The ground a laid thing stands on: `ground` (side_pieces.Ground: the drawn land, its water and cuts), and inside each drawn plate its level.
    Reads the rest (water_at, cut_at, closed, ...) from `ground`."""

    def __init__(self, ground, plates):
        self.ground = ground
        self.land_of = ground
        self.plates = list(plates)
        self._cells = {}
        for index, (_, x0, x1, y0, y1, _) in enumerate(self.plates):
            for i in range(int(np.floor(x0 / UNIT)), int(np.floor((x1 - 1e-6) / UNIT)) + 1):
                for j in range(int(np.floor(y0 / UNIT)), int(np.floor((y1 - 1e-6) / UNIT)) + 1):
                    self._cells.setdefault((i, j), []).append(index)

    def __getattr__(self, name):
        return getattr(self.ground, name)

    def plate_at(self, X, Y):
        """Per point the level of the drawn plate holding it, NaN where none does (the highest where two do)."""
        X, Y = np.asarray(X, float), np.asarray(Y, float)
        flat_x, flat_y = X.ravel(), Y.ravel()
        out = np.full(flat_x.shape, np.nan)
        if self._cells and flat_x.size:
            ci, cj = np.floor(flat_x / UNIT).astype(np.int64), np.floor(flat_y / UNIT).astype(np.int64)
            for n in range(flat_x.size) if flat_x.size < 64 else np.nonzero(_in_cells(ci, cj, self._cells))[0]:
                for index in self._cells.get((int(ci[n]), int(cj[n])), ()):
                    _, x0, x1, y0, y1, level = self.plates[index]
                    if x0 <= flat_x[n] <= x1 and y0 <= flat_y[n] <= y1 and not level <= out[n]:
                        out[n] = level
        return out.reshape(X.shape)

    def at(self, X, Y):
        land = np.asarray(self.ground.at(X, Y), float)
        plate = self.plate_at(X, Y)
        return np.where(np.isnan(plate), land, plate)


def _in_cells(ci, cj, cells):
    keys = ci * 1000003 + cj
    wanted = np.fromiter((i * 1000003 + j for i, j in cells), np.int64, len(cells))
    return np.isin(keys, wanted)


def of_folder(world_dir):
    """The Support of a bake folder: its land (world.json, height_fine.bin, cuts.bin) and the drawn plates of its surface.json."""
    from bake import side_pieces as sp
    ground = sp.ground_of(os.path.join(world_dir, "world.json"), os.path.join(world_dir, "height_fine.bin"))
    with open(os.path.join(world_dir, "surface.json"), encoding="utf-8") as handle:
        return Support(ground, drawn_plates(json.load(handle)))


def pieces_over(world_dir, over=0.05):
    """(counted, over_indices, columns, air) of DIR/side_pieces.bin's pieces of the world frame's storey 0, not a canopy: those whose base stands
    more than `over` over the support under some point of their footprint (its middle and a ring at half its width, as T1 reads it)."""
    import importlib.util
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    spec = importlib.util.spec_from_file_location("side_closers_census", os.path.join(root, "tools", "side_closers_census.py"))
    census = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(census)
    _, c = census.read_pieces(os.path.join(world_dir, "side_pieces.bin"))
    support = of_folder(world_dir)
    from bake import side_checks as chk
    keep = np.nonzero((c["frame"] == 0) & (c["storey"] == 0) & ~c["canopy"])[0]
    x, y, z, r = c["x"][keep], c["y"][keep], c["z"][keep], c["w"][keep] / 2.0
    px = x[:, None] + r[:, None] * chk.RING_X[None, :]
    py = y[:, None] + r[:, None] * chk.RING_Y[None, :]
    kit = c["kit"][keep]
    if kit.any():           # a kit module's foot is the line along its length (side_checks.check_footing()'s ALONG), not a disc across a step
        t = r[kit, None] * chk.RING_X[None, :]
        yaw = c["yaw"][keep][kit]
        px[kit] = x[kit, None] + t * np.cos(yaw)[:, None]
        py[kit] = y[kit, None] + t * np.sin(yaw)[:, None]
    air = (z[:, None] - support.at(px, py)).min(axis=1)       # over the lowest support under it: a piece on a slope stands at its low side
    return len(keep), keep[air > over], c, air


STACK_GAP = 0.15            # a piece stands on the one under it when its base is no more than this over that one's top
SLACK = 0.05                # the most a piece's base stands over what holds it (side_checks.FLOAT, T1)


def hanging(world_dir, over=SLACK):
    """(counted, hanging indices, columns, air): the pieces of DIR/side_pieces.bin of the world frame's storey 0, not a canopy, that stand neither on
    the support (pieces_over(): within `over` of it under all of their footprint) nor on a piece of their side that does, their footprints
    overlapping and its top within STACK_GAP of their base (a wall's upper course on its lower one, a block over the joint of two). Nothing hangs: the one rule the files can be held to without the
    bake's own records (FIX.792; tests/test_pieces_on_support.py)."""
    counted, bad, c, air = pieces_over(world_dir, over)
    keep = np.nonzero((c["frame"] == 0) & (c["storey"] == 0) & ~c["canopy"])[0]
    supported = np.zeros(len(c["x"]), bool)
    supported[keep] = air <= over
    order = np.argsort(c["edge"], kind="stable")
    edges = c["edge"][order]
    under = {}
    for i in bad:
        lo, hi = np.searchsorted(edges, c["edge"][i], "left"), np.searchsorted(edges, c["edge"][i], "right")
        js = order[lo:hi]
        near = np.hypot(c["x"][js] - c["x"][i], c["y"][js] - c["y"][i]) < (c["w"][js] + c["w"][i]) / 2.0      # footprints overlap: a block over the joint of two below (a bond)
        top = c["z"][js] + c["h"][js]
        under[i] = js[(js != i) & near & (top >= c["z"][i] - STACK_GAP) & (c["z"][js] < c["z"][i] - over)]
    changed = True
    while changed:
        changed = False
        for i, js in under.items():
            if not supported[i] and len(js) and supported[js].any():
                supported[i] = changed = True
    left = np.array([i for i in bad if not supported[i]], np.int64)
    full = np.full(len(c["x"]), np.nan)
    full[keep] = air
    return counted, left, c, full


def main(argv=None):
    import argparse
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--world", default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "world"))
    parser.add_argument("--over", type=float, default=0.05)
    args = parser.parse_args(argv)
    counted, left, c, air = hanging(args.world, args.over)
    a = air[left]
    print("support: %d pieces of the world's storey 0 (no canopy); hanging (neither on the support nor on a piece that is): %d on %d sides; "
          "over it by 0.5: %d; by 1.5: %d; by 5: %d" % (counted, len(left), len(set(c["edge"][left].tolist())), int((a > 0.5).sum()),
                                                        int((a > 1.5).sum()), int((a > 5.0).sum())))
    return 1 if len(left) else 0


if __name__ == "__main__":
    raise SystemExit(main())
