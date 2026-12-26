"""The cave mouths' body kept honest to the land round it (FEAT.224 E22; beside bake/planes/mouth_land.py, which calls it from lay()): the closed
hollows a raised body would leave against the land (close_hollows(): filled into the body, 18463 W's notch closed by the body's wall), and
the room's floor point no mouth moves (floor_points(): contract() reads the plate's floor there, so a body's skirt over it raised 111644
and 114356's floors 0.2 and their pockets' back walls read 4.4 on the final land); and the steps its footprint makes at its rim
(rim_steps(), E21 rule 1; moved from mouth_land for its size). Pure."""
from __future__ import annotations

import math

import numpy as np

from bake.planes import abrupt_face as af
from bake.shared import needles
from bake.shared.grid import FINE

HOLLOW_DEEPER = 1.0
HOLLOW_KEEP = 1.0
HOLLOW_LEFT = 2.5


def spill(land, drain):
    """The level water would fill each point of `land` (rows, columns) to, draining 8 ways over the window's edge and `drain` (bool): the
    land itself where it drains, a closed hollow's spill level where it does not (bake/land/pits.py spill_levels(), on one window of any shape)."""
    a = np.asarray(land, np.float64)
    rows, columns = a.shape
    fixed = np.asarray(drain, bool).copy()
    fixed[[0, -1], :] = True
    fixed[:, [0, -1]] = True
    level = np.where(fixed, a, np.inf)
    pad = np.full((rows + 2, columns + 2), np.inf)
    for _ in range(4 * rows * columns):
        pad[1:-1, 1:-1] = level
        low = level.copy()
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if dy or dx:
                    low = np.minimum(low, pad[1 + dy:rows + 1 + dy, 1 + dx:columns + 1 + dx])
        new = np.where(fixed, a, np.maximum(a, low))
        if np.array_equal(new, level):
            break
        level = new
    return level


def close_hollows(before, after, free, drain):
    """The closed hollows the mouth's land `after` makes against the land `before` it (E22): (land, filled, left). A point HOLLOW_DEEPER or
    more deeper under its spill level (spill(); `drain`: the pocket's ground, the rooms' stand areas and the water) than before is in a
    hollow the body closed; where `free` (the mouth may set it) it is filled to HOLLOW_KEEP under that level and is the mouth's own land
    (`filled`); `left`: the most such a hollow stays deep on land that is not free (over HOLLOW_LEFT the seat is refused). Pure."""
    a, b = np.asarray(before, np.float64), np.asarray(after, np.float64)
    was, now = spill(a, drain) - a, spill(b, drain)
    deep = (now - b > HOLLOW_DEEPER) & (now - b - was > HOLLOW_DEEPER)
    filled = deep & free
    out = np.where(filled, np.maximum(b, now - np.minimum(np.maximum(was, 0.0), HOLLOW_KEEP)), b)
    rest = deep & ~free
    left = float((now - b)[rest].max()) if rest.any() else 0.0
    return out.astype(np.asarray(after).dtype), filled, left


def blunt(level, land, raised):
    """`level` (rows, columns) with no point of `raised` (bool) more than needles.NEEDLE over its second highest 4-neighbour, none under
    its `land`: the body's round outline has corners one point wide beside the opening it never stands before (FIX.1770: a pyramid over
    three of its four neighbours beside 5706 W's mouth). Only lowers, until no point moves. Pure."""
    out = np.asarray(level, np.float64)
    pick = raised & (out > land)
    while True:
        pad = np.pad(out, 1, mode="edge")
        second = np.sort(np.stack([pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]]), axis=0)[2]
        new = np.where(pick, np.maximum(land, np.minimum(out, second + needles.NEEDLE)), out)
        if np.array_equal(new, out):
            return out
        out = new


def floor_points(plate, box, win):
    """Bool over the window `win` (j0, j1, i0, i1): the fine points the room's floor is read from (the 2 x 2 under the plate's point `c`,
    bilinear: tools/planes_faces_stage.py contract() sets the plate's `f` to the land there). No mouth moves them (E22). Pure."""
    j0, j1, i0, i1 = win
    out = np.zeros((j1 - j0, i1 - i0), bool)
    fi = (float(plate["c"][0]) - box["west"] + 0.5) * FINE - 0.5
    fj = (box["north"] + 0.5 - float(plate["c"][1])) * FINE - 0.5
    a, b = int(math.floor(fj)) - j0, int(math.floor(fi)) - i0
    out[max(a, 0):max(a + 2, 0), max(b, 0):max(b + 2, 0)] = True
    return out


CANYON_REACH = 2


def canyon_sunk(part, land, floor):
    """The window's canyon parts (int8 abrupt_face parts, 0 off the held points) with the canyon's sunk land read as its bed: a point
    within CANYON_REACH of a held point (bed, wall or lip) whose land lies under the door's `floor` is the canyon's, the slope its body
    carved down to the bed where no wall is held (111644 N: the bed held 2 points off the side, the free slope between them read as the
    mouth's drop of 8.5, "would tear the land"). lay_all() lays a mouth with it and lists those points in its row's `canyon` (as BED),
    so --verify reads them the same. The canyon's head the same way: a free point within CANYON_REACH of its held bed whose land stands
    over the door's `floor` by more than LIP and over that bed is its WALL, the end the bed meets the land at (a gorge's axis stops and
    nothing is held past it, bake/planes/canyon_planes.py: 118750 E beside 118738's gorge, its bed 49 against the land 61 read as the mouth's drop
    of 10.8). Pure."""
    if part is None or not (part > 0).any():
        return part
    from bake.planes.mouth_land import LIP, dist_points
    a = np.asarray(land, np.float64)
    near = dist_points(part > 0, CANYON_REACH + 1) <= CANYON_REACH
    out = np.where((part == 0) & near & (a < floor), af.BED, part).astype(np.int8)
    bed = part == af.BED
    if bed.any():
        head = (out == 0) & (dist_points(bed, CANYON_REACH + 1) <= CANYON_REACH) & (a > floor + LIP) & (a > float(a[bed].max()) + LIP)
        out = np.where(head, af.WALL, out).astype(np.int8)
    return out


def canyon_rim(part, floor):
    """rim_steps()'s canyon keywords for a window's canyon parts (int8 bake/planes/abrupt_face.py parts, 0 off the held points; None: no canyon): its
    wall and lip skipped, its bed read no lower than the door's `floor` (FEAT.227: the canyon's cliff is its own, not the mouth's)."""
    if part is None:
        return {}
    return {"walled": (part == af.WALL) | (part == af.LIP), "beds": part == af.BED, "floor": floor}


def rim_steps(land, footprint, surface=None, walled=None, beds=None, floor=None):
    """(up, down): the most the land of `footprint` (bool) stands over a point beside it outside it (4-neighbours), and the most such a point
    stands over it: the steps the mouth's land makes at its rim (E21 rule 1). 0 where none. `surface`: a bank's water level (its floor):
    land under it reads as the water's surface (the bank's face comes up out of the water). A canyon's held points (FEAT.227, abrupt_face
    parts) are the canyon's own cliff, not the mouth's (Fable E7/E12: the mouth owns the land behind its room, the canyon its wall and bed):
    `walled` (bool), its wall and lip points: no step against one counts; `beds` (bool), its bed points: read no lower than `floor` (the
    door's: the drop from the room's floor into the canyon is the canyon's wall). Pure."""
    up = down = 0.0
    a = land.astype(np.float64)
    if surface is not None:
        a = np.where(footprint, a, np.maximum(a, surface))
    if beds is not None and floor is not None:
        a = np.where(beds & ~footprint, np.maximum(a, floor), a)
    outside = footprint if walled is None else footprint | walled
    for axis in (0, 1):
        for sl_in, sl_out in ((np.s_[:-1], np.s_[1:]), (np.s_[1:], np.s_[:-1])):
            fi = footprint[sl_in, :] if axis == 0 else footprint[:, sl_in]
            fo = outside[sl_out, :] if axis == 0 else outside[:, sl_out]
            li = a[sl_in, :] if axis == 0 else a[:, sl_in]
            lo = a[sl_out, :] if axis == 0 else a[:, sl_out]
            rim = fi & ~fo
            if rim.any():
                d = li[rim] - lo[rim]
                up = max(up, float(d.max()))
                down = max(down, float(-d.min()))
    return max(up, 0.0), max(down, 0.0)


def stood_of(footprint, land, before, floor):
    """Bool: the points of a mouth's `footprint` it left as they stood (`land` within 0.05 of `before`) over the door's `floor` by more
    than LIP: the face as the land already stood it (a band lip raises only where the land does not stand as the step; a rock face's
    pocket is cut into rock that stands). Their steps to the land beside them are the land's own, not a cliff the mouth made (E21 rule
    1; 115228 S, a canyon member's mouth: the rise beyond its side stood 13 over the sunk floor). Pure."""
    from bake.planes.mouth_land import LIP
    a, b = np.asarray(land, np.float64), np.asarray(before, np.float64)
    return np.asarray(footprint, bool) & (np.abs(a - b) <= 0.05) & (a - floor > LIP)


def mouth_rim(land, footprint, stood=None, surface=None, walled=None, beds=None, floor=None):
    """rim_steps() of the land a mouth made: its `footprint` less the points that `stood` (stood_of()), which count as walled (no step
    against one counts, as a canyon's own wall). The bake's check (lay()) and --verify's (mouth_rims(): `stood` from mouth_seats.json). Pure."""
    if stood is not None and np.asarray(stood).any():
        stood = np.asarray(stood, bool)
        walled = stood if walled is None else (walled | stood)
        footprint = np.asarray(footprint, bool) & ~stood
    return rim_steps(land, footprint, surface, walled, beds, floor)

