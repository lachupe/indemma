"""Nothing hangs (FIX.792): count the side pieces of a bake folder that stand neither on the support surface (bake/side_pieces/support.py: the drawn land)
nor on a piece of their side, or a kit wall on their line, that does. Read from the files alone, so it holds any bake (the check `support` of release step 7sy).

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

SAME_LINE = 1.0
PARALLEL = 0.02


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


def in_line(c, i, js):
    cos, sin = np.cos(c["yaw"][i]), np.sin(c["yaw"][i])
    across = np.abs((c["y"][js] - c["y"][i]) * cos - (c["x"][js] - c["x"][i]) * sin)
    turned = np.abs(np.sin(c["yaw"][js] - c["yaw"][i]))
    return (across <= SAME_LINE) & (turned <= PARALLEL)


def hanging(world_dir, over=SLACK):
    counted, bad, c, air = pieces_over(world_dir, over)
    keep = np.nonzero((c["frame"] == 0) & (c["storey"] == 0) & ~c["canopy"])[0]
    supported = np.zeros(len(c["x"]), bool)
    supported[keep] = air <= over
    order = np.argsort(c["edge"], kind="stable")
    edges = c["edge"][order]
    walls = keep[c["kit"][keep]]
    under = {}
    for i in bad:
        lo, hi = np.searchsorted(edges, c["edge"][i], "left"), np.searchsorted(edges, c["edge"][i], "right")
        js = order[lo:hi]
        if c["kit"][i]:
            js = np.union1d(js, walls[in_line(c, i, walls)])
        near = np.hypot(c["x"][js] - c["x"][i], c["y"][js] - c["y"][i]) < (c["w"][js] + c["w"][i]) / 2.0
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
