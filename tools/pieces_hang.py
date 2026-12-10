"""Nothing hangs (FIX.792): count the side pieces of a bake folder that stand neither on the support surface (bake/side_pieces/support.py: the drawn land)
nor on a piece of their side that does. Read from the files alone, so it holds any bake (tests/test_pieces_on_support.py).

  python3 -m tools.pieces_hang --world=DIR [--over=0.05]     the pieces of DIR/side_pieces.bin that hang (frame 0, storey 0, no canopy)
"""
from __future__ import annotations

import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project, for the package bake

from bake.side_pieces import piece_footing  # noqa: E402
from bake.side_pieces import support  # noqa: E402
from bake.side_pieces.support import SLACK, STACK_GAP  # noqa: E402
from tools import side_closers_census as census  # noqa: E402


def pieces_over(world_dir, over=SLACK):
    """(counted, over_indices, columns, air) of DIR/side_pieces.bin's pieces of the world frame's storey 0, not a canopy: those whose base stands
    more than `over` over the support under some point of their footprint (its middle and a ring at half its width, as T1 reads it)."""
    _, c = census.read_pieces(os.path.join(world_dir, "side_pieces.bin"))
    ground = support.of_folder(world_dir)
    keep = np.nonzero((c["frame"] == 0) & (c["storey"] == 0) & ~c["canopy"])[0]
    x, y, z, r = c["x"][keep], c["y"][keep], c["z"][keep], c["w"][keep] / 2.0
    px = x[:, None] + r[:, None] * piece_footing.RING_X[None, :]
    py = y[:, None] + r[:, None] * piece_footing.RING_Y[None, :]
    kit = c["kit"][keep]
    if kit.any():           # a kit module's foot is the line along its length (piece_footing.check_footing()'s ALONG), not a disc across a step
        t = r[kit, None] * piece_footing.RING_X[None, :]
        yaw = c["yaw"][keep][kit]
        px[kit] = x[kit, None] + t * np.cos(yaw)[:, None]
        py[kit] = y[kit, None] + t * np.sin(yaw)[:, None]
    air = (z[:, None] - ground.at(px, py)).min(axis=1)       # over the lowest support under it: a piece on a slope stands at its low side
    return len(keep), keep[air > over], c, air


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
