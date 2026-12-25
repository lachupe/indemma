"""FIX.1304: the seat of every small way-in piece (a waymark, a thicket) and the land laid for it. The game reads the row and hangs no foot."""

import numpy as np

from bake.planes import mouth_land as ml
from bake.shared import vocab
from bake.shared.grid import FINE, east_cells, north_cells

MARKERS = ("waymark", "thicket")
SIZES = {("waymark", True): (2.0, 1.6), ("waymark", False): (2.0, 1.6), ("thicket", True): (2.8, 2.4), ("thicket", False): (7.0, 5.0)}
BACK = 0.25
STEPS_IN = (0.0, 0.5, 1.0, 1.5, 2.0, 2.5)
LETTER = vocab.letters(4)
FILL = 0.5
GRADE = 0.5
POINT = 16.0 / FINE


def ways_of(edges):
    """{(room, dir name): (piece, stands inside the room, the room across)} of the side ways drawn as a small piece; a hand's model keeps its own place."""
    out = {}
    for e in edges:
        portal = e.get("portal") or {}
        face = portal.get("face")
        if face not in ("a", "b") or portal.get("gem") or portal.get("model"):
            continue
        name, room = str(e.get("dir_" + face, "")).lower(), str(e.get(face, ""))
        if name not in LETTER or not room:
            continue
        for look in (portal, *(portal.get("by_space") or {}).values()):
            if look.get("piece") in MARKERS:
                out.setdefault((room, name), (str(look["piece"]), bool(look.get("inside", True)), str(e.get("b" if face == "a" else "a") or "")))
    return out


def span(piece, inside, extra=0.0):
    """(out from the side, along it) of the piece's edges in units: inside, its back BACK behind the side line; else its inner edge on it; `extra` units further in."""
    wide, deep = SIZES[(piece, inside)]
    low, high = (-(BACK + deep), -BACK) if inside else (0.0, deep)
    low, high = low - extra, high - extra
    return (low, high), (-wide / 2.0, wide / 2.0)


def footprint(plate, letter, box, win, piece, inside, extra=0.0):
    """(the fine points of the window the pad is laid level on, the piece's own nine spots as fine (rows, columns) of the window). The pad
    takes one point round the piece: a waymark is narrower than the grid."""
    j0, j1, i0, i1 = win
    ex, ny = np.meshgrid(east_cells(box, np.arange(i0, i1)), north_cells(box, np.arange(j0, j1)))
    out, along, _half = ml.frame(plate, letter, ex, ny)
    (low, high), (left, right) = span(piece, inside, extra)
    mask = (out >= low - POINT) & (out <= high + POINT) & (along >= left - POINT) & (along <= right + POINT)
    (cx, cy), (pw, ph) = ml.middle(plate), (plate.get("part") or [ml.CELL, ml.CELL])[:2]
    out, along = np.meshgrid(np.linspace(low, high, 3), np.linspace(left, right, 3))
    sign = 1.0 if letter in "en" else -1.0
    past = sign * (out + (pw if letter in "ew" else ph) / 2.0) / ml.CELL
    ex, ny = (cx + past, cy + along / ml.CELL) if letter in "ew" else (cx + along / ml.CELL, cy + past)
    return mask, ((box["north"] + 0.5 - ny) * FINE - 0.5 - j0, (ex - box["west"] + 0.5) * FINE - 0.5 - i0)


def sample(land, spots):
    """The land at the spots (fine rows, columns), bilinear."""
    j, i = spots
    a, b = np.floor(j).astype(int), np.floor(i).astype(int)
    v, u = j - a, i - b
    return (land[a, b] * (1 - u) * (1 - v) + land[a, b + 1] * u * (1 - v) + land[a + 1, b] * (1 - u) * v + land[a + 1, b + 1] * u * v)


def nearest(mask):
    """Distance in units from every point of the window to its nearest point of `mask`."""
    points = np.argwhere(mask)
    apart = ((np.indices(mask.shape).reshape(2, -1).T[:, None, :] - points[None]) ** 2).sum(-1)
    return np.sqrt(apart.min(1)).reshape(mask.shape) * POINT


def step_in(land, plate, letter, box, win, piece, inside):
    """How far further in than its place at the side the piece stands: the first step where the land under it falls no more than FILL under
    its middle height (a side line at a cliff's edge), else the step where it falls least."""
    falls = []
    for extra in STEPS_IN:
        under = sample(land, footprint(plate, letter, box, win, piece, inside, extra)[1])
        falls.append(float(np.median(under) - under.min()))
    fit = [extra for extra, fall in zip(STEPS_IN, falls, strict=True) if fall <= FILL]
    return fit[0] if fit else STEPS_IN[int(np.argmin(falls))]


def pad(before, foot, spots, wet, keep):
    """(after, seat): the land of `foot` laid level, cut into the uphill side and raised at most FILL, running out at GRADE: beyond it no point moves further than the pad itself did. No point of `keep`
    or of the window's edge moves, and none near one moves more than GRADE allows. The seat is the lowest dry land under the piece after,
    so no air shows under it where the pad could not be laid."""
    dry = ~wet[np.rint(spots[0]).astype(int), np.rint(spots[1]).astype(int)]
    read = dry if dry.any() else np.ones_like(dry)
    under = sample(before, spots)[read]
    level = min(float(np.median(under)), float(under.min()) + FILL)
    keep = keep.copy()
    keep[[0, -1], :] = True
    keep[:, [0, -1]] = True
    far = nearest(foot)
    want = np.minimum(np.clip(before, level - GRADE * far, level + GRADE * far), before + FILL) - before
    deep = float(np.abs(want[foot]).max())
    most = np.minimum(GRADE * nearest(keep), np.maximum(deep - GRADE * far, 0.0))
    after = before + np.clip(want, -most, most)
    return after, float(sample(after, spots)[read].min())


def lay(edges, plates, fine, box, wet, cores, corridors, held):
    """The rows {"room:dir": {piece, inside, back behind the side line, rise over the room's floor, raised, cut, laid}} of every small piece, its pad laid on `fine`."""
    rows, boxes = {}, ml.corridor_boxes(corridors)
    for (room, name), (piece, inside, _across) in sorted(ways_of(edges).items()):
        row = {"piece": piece, "inside": inside}
        rows["%s:%s" % (room, name)] = row
        plate = plates.get(room)
        if not plate or "c" not in plate:
            row["no_ground"] = "no plate"
            continue
        letter = LETTER[name]
        win = ml.window_of(plate, letter, box, 0.5)
        j0, j1, i0, i1 = win
        if j0 < 0 or i0 < 0 or j1 > fine.shape[0] or i1 > fine.shape[1]:
            row["no_ground"] = "the window leaves the map"
            continue
        wet_here = wet[j0:j1, i0:i1]
        keep = held[j0:j1, i0:i1] | wet_here | ml.corridor_lines(ml.near_rows(corridors, boxes, win, box), win, box) | ml.floor_points(plate, box, win)
        for other, (c0, c1, d0, d1) in cores:
            if str(other) != room and c1 > i0 and c0 < i1 and d1 > j0 and d0 < j1:
                keep[max(d0 - j0, 0):d1 - j0, max(c0 - i0, 0):c1 - i0] = True
        before = fine[j0:j1, i0:i1].astype(float)
        extra = step_in(before, plate, letter, box, win, piece, inside)
        row["back"] = extra + (BACK if inside else 0.0)
        after, seat = pad(before, *footprint(plate, letter, box, win, piece, inside, extra), wet_here, keep)
        moved = np.abs(after - before) > 0.005
        fine[j0:j1, i0:i1][moved] = ml.stored(after)[moved]
        row.update(rise=round(seat - ml.door_floor(plate), 2), raised=round(float(np.max(after - before)), 2),
                   cut=round(float(np.max(before - after)), 2), laid=" ".join("%d:%d-%d" % tuple(run) for run in ml.runs_of(moved, j0, i0)))
    return rows
