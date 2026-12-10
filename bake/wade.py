"""A SHALLOW room is waded, never swum (FIX.497): the client walks it (walker.room_water()), so its figure stands on the bed.

Two writes, one rule (a walked spot is never deeper than wading depth under the drawn water):
- shallows() is the planes stage's last word on such a room's bed inside its tile (planes_faces.carve_and_fill(), after every carve): its
  own points and its middle's disc stand at most `depth` (planes_faces.CHANNEL["SHALLOW"]) under the reach's level, whatever channel carved
  them: a canyon's (5002 Ford over the Nen-i-Sul in its ravine, 1.6 deep) or a river's run in from the room of water beside (3486 Mouth of
  Gully).
- walked_beds() is the last word on the whole land (tools/planes_join.join_tiles(), after the decks, just before the land is written): the
  join's passes after the tiles dig too (FIX.509: the pool under a real fall, water_verdict.sheet_beds() plunge_pools(), let 18 streambeds
  of the Sirannon, the Dimrill Stair and the Dark Stream down 0.9 to 1.6 under their water two points off the middle; a marsh's pool and a
  river's point inside a narrow room stood deeper too). Round the middle of every room the client stands on its bed (walked()), out to where
  its figure arrives (walker.player_spot(): PLAYER_INSET from the middle, at the room's scale) and WALK_MARGIN more, every wet point's bed
  is at most `depth` under the drawn sheet (water_verdict.sheet_grid(): a ramp's sheet under the level is what is drawn). Only raises.
bake/tools/walk_depth.py measures it on the shipped world; tests/test_walk_depth_ratchet.py holds the count."""
import numpy as np

from bake.shared.common import f16_up
from bake.shared.grid import FINE, UNIT

PLAYER_INSET = 3.0          # src/runtime/app/walker.gd PLAYER_INSET: units from the middle a figure arriving by a side stands (room's scale)
WALK_MARGIN = 1.0           # points past the arrival spots (a spot is read at the point nearest it)


def shallows(out, lev, wet, owner, disc_of, shallow_plates, depth):
    """`out` (the bed) with every wet point of the SHALLOW rooms' plates `shallow_plates` (by `owner`, or a middle's disc by `disc_of`) at
    most `depth` under its level `lev`. Only raises a bed."""
    if not shallow_plates:
        return out
    own = (np.isin(owner, shallow_plates) | np.isin(disc_of, shallow_plates)) & wet & np.isfinite(lev)
    return np.where(own, np.maximum(out, lev - depth), out)


def walked(heights_rooms, terrain_of, waded=()):
    """The point blocks (i0, i1, j0, j1: heights.json core plus insets, shape_checks.block_of()) of the rooms whose figures stand on the
    bed: every SHALLOW room (`terrain_of` {room id: terrain}) and every room of water the game wades (`waded`, water.json), none under
    the water."""
    waded = set(waded)
    out = []
    for rid, row in heights_rooms.items():
        if not row.get("core") or not row.get("inset") or row.get("under_water"):
            continue
        if terrain_of.get(rid) == "SHALLOW" or rid in waded:
            c, n = row["core"], row["inset"]
            out.append((c[0] - n[3], c[1] + n[1], c[2] - n[0], c[3] + n[2]))
    return out


def walk_area(block, shape):
    """(rows slice, columns slice, mask) of the points round a block's middle out to its arrival spots and WALK_MARGIN past them."""
    i0, i1, j0, j1 = block
    cx, cy = (i0 + i1) / 2.0 - 0.5, (j0 + j1) / 2.0 - 0.5
    rx = PLAYER_INSET / UNIT * (i1 - i0) / FINE + WALK_MARGIN
    ry = PLAYER_INSET / UNIT * (j1 - j0) / FINE + WALK_MARGIN
    y0, y1 = max(int(np.floor(cy - ry)), 0), min(int(np.ceil(cy + ry)) + 1, shape[0])
    x0, x1 = max(int(np.floor(cx - rx)), 0), min(int(np.ceil(cx + rx)) + 1, shape[1])
    yy, xx = np.mgrid[y0:y1, x0:x1]
    return slice(y0, y1), slice(x0, x1), ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0


def walked_beds(fine, sheet, blocks, depth):
    """Raises the bed `fine` (in place) at every wet point (`sheet` finite) of the walk areas of `blocks` to at most `depth` under the
    sheet (float16 at or over it: the land is shipped as float16, never a step deeper); returns the points raised."""
    raised = 0
    for block in blocks:
        rs, cs, area = walk_area(block, fine.shape)
        if area.size == 0:
            continue
        sh = sheet[rs, cs]
        wet = area & np.isfinite(sh)
        if not wet.any():
            continue
        land = fine[rs, cs]
        want = f16_up(np.where(wet, sh - depth, -np.inf))
        lift = wet & (land < want)
        raised += int(lift.sum())
        land[lift] = want[lift]
    return raised
