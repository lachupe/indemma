import numpy as np

COVER_MOST = 0.6
ACROSS = 2.5
ACROSS_SHARE = 0.25
BELOW, OVER = 1.5, 0.5
ALONG = 0.7


def on_line(cols, idx, line, floor, scale=1.0, open_air=False, level=True):
    """The pieces among `idx` (indices into numpy columns `cols`: x, y, z, h, w, yaw, closes, linear) that close a room's side where the game
    draws it: on its line, ACROSS (or ACROSS_SHARE of the room's depth) off it, laid along it, inside its stretch, and at the room's floor
    (BELOW, OVER at the room's `scale`; not asked with `level` False, nor for a room in the `open_air`: a course on the land follows the land).
    `line` (axis, at, lo, hi, depth) in units: axis "x" a west/east side at x = at, along y lo..hi; "y" a north/south one; depth the room's
    across it. `cols["z"]` is the height each piece stands at, as `floor` is given. Returns (indices, [(a, b)] their spans along the side)."""
    axis, at, lo, hi, depth = line
    across = min(ACROSS, ACROSS_SHARE * depth)
    if not len(idx):
        return [], []
    pos = cols["x"][idx] if axis == "x" else cols["y"][idx]
    along = cols["y"][idx] if axis == "x" else cols["x"][idx]
    z, h = cols["z"][idx], cols["h"][idx]
    yaw = cols["yaw"][idx]
    lined = np.abs(np.sin(yaw) if axis == "x" else np.cos(yaw)) >= ALONG
    at_floor = stands_at(z, h, floor, scale) if level and not open_air else True
    keep = cols["closes"][idx] & (np.abs(pos - at) <= across) & at_floor & (along >= lo) & (along <= hi) & (lined | ~cols["linear"][idx])
    sel = idx[keep]
    half = np.maximum(cols["w"][sel], 0.5) / 2.0
    al = along[keep]
    return sel.tolist(), list(zip((al - half).tolist(), (al + half).tolist()))


def stands_at(z, h, floor, scale=1.0):
    """Whether a piece standing at height `z`, `h` tall (numbers or numpy columns) closes a room at `floor`: it stands at most BELOW over that floor
    and its top is at least OVER above it, times the room's `scale` (a room drawn small has its walls laid at its scale, bake/side_pieces/side_small.py). The
    one band of B5's "at the room's floor": on_line() (the census, the share a side's closers cover) and T0's twin (side_pieces.unproven_holds())."""
    k = min(1.0, max(scale, 0.05))
    return (z <= floor + BELOW * k) & (z + h >= floor + OVER * k)
