"""The support surface (FIX.792): what a thing laid by the bake stands on. One rule: the drawn land (side_pieces.Ground: height_fine.bin with
its water and cuts), and nothing else.

No floor is a ground of its own. A room's floor number is no ground: a land room has a `floor` in heights.json although the land holds it, and
courses laid at such numbers hung over fallen land (45,000 side pieces on 2,671 sides, storage/rootcause-2026-12-02/findings/floating-TICKET.md).
A built or dug floor (a surface.json plate of kind built, floor) the planes stage holds IN the land over its own outline (surface_plates.plate_sd():
a built footprint wanders in from its rect), so the land is that floor; read as its rect's level it stood pieces under the land past the outline
(21813|119475). A deck or a bridge is drawn as a strip along its way (plate_sd(): BRIDGE_HALF across) and its way keeps every piece off it
(side_pieces.bridges_of(), T9); read as its cell's level it stood 1,052 stones, reeds and thickets up to 5 over the river's banks beside it.
Everything the bake stands on the ground reads of_folder(); a level as a free number is not a ground.

  python3 -m bake.support --world=DIR [--over=0.05]     count the pieces of DIR/side_pieces.bin that hang (hanging(); frame 0, storey 0)
"""
from __future__ import annotations

import os

import numpy as np


def of_folder(world_dir):
    """The support of a bake folder: its drawn land (world.json, height_fine.bin, cuts.bin, water_sheet.bin)."""
    from bake import side_pieces as sp
    return sp.ground_of(os.path.join(world_dir, "world.json"), os.path.join(world_dir, "height_fine.bin"))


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
