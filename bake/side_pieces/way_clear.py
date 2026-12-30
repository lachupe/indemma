import numpy as np

from bake.shared.walk_opening import CLEAR_WAY as CLEAR_WAY
from bake.side_pieces.walk_step import WALK_STEP

WALL_H = 0.5
CLEAR_H = 0.4
LEAF_CLEAR_H = 0.0
TOUCH = 1e-6
NONBLOCK_ROLES = ("ford", "mouth", "kit_door", "kit_mouth")
BRIDGE_CLEAR_H = 0.05
BRIDGE_HALF_W = 6.0
BRIDGE_HALF_LEN = 16.0
HEAD_ROOM = 2.0


def ANY_GROUND(x, y):
    """corridor_hits()'s ground under every piece at any height: every piece counts whatever its base (the drawn file's view: it keeps no ground;
    side_pieces.verify() names the keys whose pieces stand over the way's head room in the header, bake/tools/place_walls_census.py reads them)."""
    return np.full(len(x), np.inf)


def corridor_hits(X, Y, R, H, Z, ground_at_xy, cx, cy, ax, ay, half_w, half_len, clear_h=CLEAR_H, lying=None):
    """Indices of the pieces that stand in an exit's corridor: a rectangle centred (cx, cy), long axis (ax, ay) (the way through), `half_w` each side
    of the way, `half_len` along it. A piece counts when taller than CLEAR_H, with its base under HEAD_ROOM over the ground, and its footprint
    reaches into the way by more than 0.05. The footprint is round (R); `lying` (YAW, THIN) names what lies along a line: R along its yaw, THIN to
    each side of it (side_kits.thin_of()), so a wall beside a way counts by its thickness, not its length."""
    dx, dy = X - cx, Y - cy
    along = dx * ax + dy * ay
    across = dx * (-ay) + dy * ax
    far, wide = R, R
    if lying is not None:
        yaw, thin = lying
        thin = np.minimum(R, thin)
        with_way, over_way = np.abs(np.cos(yaw) * ax + np.sin(yaw) * ay), np.abs(np.cos(yaw) * ay - np.sin(yaw) * ax)
        far, wide = np.minimum(R, R * with_way + thin * over_way), np.minimum(R, R * over_way + thin * with_way)
    near = (np.abs(along) < half_len + far) & (np.abs(across) < half_w + wide - 0.05)
    idx = np.nonzero(near & (H > clear_h))[0]
    if len(idx):
        g = ground_at_xy(X[idx], Y[idx])
        idx = idx[(Z[idx] - g) < HEAD_ROOM]
    return idx


def way_land_bad(ground, cx, cy, ax, ay, half_len):
    """Whether the land along an exit's way (centre line, 0.5 apart) has a step over WALK_STEP. Where the way walks into water the walker stands
    on the water's sheet, not its bed: side_land.Fine.level(), the one reading of the walker's surface (a Ground with a `sheet`)."""
    t = np.arange(-half_len, half_len + 0.01, 0.5)
    X, Y = cx + ax * t, cy + ay * t
    H = ground.at(X, Y)
    if getattr(ground, "sheet", None) is not None:
        from bake.side_pieces import side_land
        H = np.fmax(H, side_land.Fine(ground.fine, ground.west, ground.north, ground.per, sheet=ground.sheet).level(X, Y))
    return bool((np.abs(np.diff(H)) > WALK_STEP).any())
