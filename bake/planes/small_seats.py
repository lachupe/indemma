"""FIX.1304: the seat of every small way-in piece (a waymark, a thicket) and the land laid for it. The game reads the row and hangs no foot."""

import numpy as np

from bake.planes import mouth_land as ml
from bake.planes import mouth_patch
from bake.shared import land_mask, secret_faces, vocab
from bake.shared.grid import FINE, east_cells, north_cells

MARKERS = ("waymark", "thicket")
SIZES = {("waymark", True): (2.0, 1.6), ("waymark", False): (2.0, 1.6), ("thicket", True): (2.8, 2.4), ("thicket", False): (7.0, 5.0), ("knob", True): (5.25, 5.25)}
KNOBS = ("knob", "free_rock")
BACK = 0.25
STEPS_IN = (0.0, 0.5, 1.0, 1.5, 2.0, 2.5)
FURTHER = (3.0, 3.5)
APRON = 1.5
APRON_HALF = 1.6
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


def fall(land, plate, letter, box, win, piece, inside, extra):
    """How far the land under the piece's place `extra` further in falls under its middle height."""
    under = sample(land, footprint(plate, letter, box, win, piece, inside, extra)[1])
    return float(np.median(under) - under.min())


def clear_of(plate, letter, box, win, piece, inside, extra, cores):
    """Whether the piece `extra` further in stays off the room's standing spot (knob_rows()) and off its `cores` (c0, c1, d0, d1 fine)."""
    deep = (plate.get("part") or [ml.CELL, ml.CELL])[0 if letter in "ew" else 1] / 2.0
    j, i = footprint(plate, letter, box, win, piece, inside, extra)[1]
    j, i = j + win[0], i + win[2]
    return span(piece, inside, extra)[0][0] >= 1.0 - deep and not any(
        ((j >= d0) & (j <= d1 - 1) & (i >= c0) & (i <= c1 - 1)).any() for c0, c1, d0, d1 in cores)


def step_in(land, plate, letter, box, win, piece, inside, further=()):
    """How far further in than its place at the side the piece stands: the first step of STEPS_IN, then of `further`, where the land under it
    falls no more than FILL under its middle height (a side line at a cliff's edge), else the step of STEPS_IN where it falls least."""
    steps = STEPS_IN + tuple(further)
    falls = [fall(land, plate, letter, box, win, piece, inside, extra) for extra in steps]
    fit = [extra for extra, drop in zip(steps, falls, strict=True) if drop <= FILL]
    return fit[0] if fit else STEPS_IN[int(np.argmin(falls[:len(STEPS_IN)]))]


def places(land, plate, letter, box, win, piece, inside, further):
    """The steps in a piece's pad is tried at: step_in()'s, then each other step under whose place the land falls no more than under it (or no
    more than FILL)."""
    first = step_in(land, plate, letter, box, win, piece, inside, further)
    most = max(fall(land, plate, letter, box, win, piece, inside, first), FILL) + 1e-6
    return [first] + [extra for extra in STEPS_IN + tuple(further) if extra != first and fall(land, plate, letter, box, win, piece, inside, extra) <= most]


def dry_under(spots, wet):
    """Which of the piece's spots are dry, all where none is."""
    dry = ~wet[np.rint(spots[0]).astype(int), np.rint(spots[1]).astype(int)]
    return dry if dry.any() else np.ones_like(dry)


def rim_holds(land, laid):
    """Whether the rim of the pad's laid points holds the step the check of the land allows a laid footprint (mouth_rims(), E21)."""
    up, down = ml.mouth_rim(land, laid)
    up_most, down_most = ml.rim_most("outcrop")
    return up <= up_most and down <= down_most


def pad(before, foot, spots, wet, keep):
    """(after, seat): the land of `foot` laid level, cut into the uphill side and raised at most FILL, running out at GRADE: beyond it no point moves further than the pad itself did. No point of `keep`
    or of the window's edge moves, and none near one moves more than GRADE allows. The seat is the lowest dry land under the piece after,
    so no air shows under it where the pad could not be laid."""
    read = dry_under(spots, wet)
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
    """The rows {"room:dir": {piece, inside, back behind the side line, rise over the room's floor, raised, cut, laid}} of every small piece, its pad laid on `fine`
    at the first of places() whose rim holds (rim_holds()); where none does, no pad is laid and the piece stands on the land as it is."""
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
        own = [rect for other, rect in cores if str(other) == room]
        further = [more for more in FURTHER if clear_of(plate, letter, box, win, piece, inside, more, own)]
        steps = places(before, plate, letter, box, win, piece, inside, further)
        for extra in steps:
            after, seat = pad(before, *footprint(plate, letter, box, win, piece, inside, extra), wet_here, keep)
            moved = np.abs(after - before) > 0.005
            land = np.where(moved, ml.stored(after), before)
            if rim_holds(land, moved):
                break
        else:
            extra, moved, after, land = steps[0], np.zeros(before.shape, bool), before, before
            spots = footprint(plate, letter, box, win, piece, inside, extra)[1]
            seat = float(sample(before, spots)[dry_under(spots, wet_here)].min())
        row["back"] = extra + (BACK if inside else 0.0)
        land_mask.write(fine, land, moved, win, keep)
        row.update(rise=round(seat - ml.door_floor(plate), 2), raised=round(float(np.max((after - before)[moved], initial=0.0)), 2),
                   cut=round(float(np.max((before - after)[moved], initial=0.0)), 2), laid=" ".join("%d:%d-%d" % tuple(run) for run in ml.runs_of(moved, j0, i0)))
    return rows


def open_mouth(before, plate, letter, box, win, extra, keep):
    j0, j1, i0, i1 = win
    ex, ny = np.meshgrid(east_cells(box, np.arange(i0, i1)), north_cells(box, np.arange(j0, j1)))
    out, along, _half = ml.frame(plate, letter, ex, ny)
    (low, high), (left, right) = span("knob", True, extra)
    under = (out >= low) & (out <= high) & (along >= left) & (along <= right)
    level = float(before[under].min())
    apron = (out >= low - APRON) & (out <= low + POINT) & (np.abs(along) <= APRON_HALF)
    keep = keep.copy()
    keep[[0, -1], :] = True
    keep[:, [0, -1]] = True
    far = nearest(apron)
    want = np.minimum(before, level + GRADE * far) - before
    want = np.maximum(want, -np.maximum(-want[apron].min(initial=0.0) - GRADE * far, 0.0))
    after = before + np.maximum(want, -GRADE * nearest(keep))
    moved = after < before - 0.005
    land = np.where(moved, ml.stored(after), before)
    if not moved.any() or not rim_holds(land, moved):
        return before, np.zeros(before.shape, bool)
    return land, moved


def on_a_way(plate, letter, corridors, inside, extra):
    """Whether a corridor's own width reaches the knob's square, at its level: a way more than the knob's size above or below it passes."""
    (low, high), (left, right) = span("knob", inside, extra)
    tall, floor = SIZES[("knob", True)][0], ml.door_floor(plate)
    for c in corridors:
        line = np.array(c[8]).reshape(-1, 3)
        points = (line[:-1] + (line[1:] - line[:-1]) * np.linspace(0.0, 1.0, 33)[:, None, None]).reshape(-1, 3)
        out, along, _half = ml.frame(plate, letter, points[:, 0], points[:, 1])
        reached = np.hypot(out - np.clip(out, low, high), along - np.clip(along, left, right)) <= float(c[2]) / 2.0
        if (reached & (np.abs(points[:, 2] - floor) < tall)).any():
            return True
    return False


def knob_rows(edges, drawn, plates, fine, box, wet, cores, corridors, sites, laid, apart=None):
    from bake.planes import building_fronts, mouth_choice
    rows, boxes = {}, ml.corridor_boxes(corridors)
    held = {}
    for owner, runs in (laid or {}).items():
        for run in runs.split():
            j, between = run.split(":")
            a, b = between.split("-")
            held.update(((int(j), i), owner) for i in range(int(a), int(b)))
    for key, edge, portal in mouth_choice.ways_in(edges):
        if key in rows or (drawn.get(key) or {}).get("drawn") not in KNOBS:
            continue
        rows[key] = row = {"piece": "knob", "inside": True}
        room, name = key.split(":")
        plate, letter = plates.get(room), LETTER.get(name)
        hand = portal.get("hand_front") or {}
        if edge.get("way_kind") != "portal":
            row["no_place"] = "not a way to walk through"
        elif building_fronts.set_into_of(sites, str(edge.get("key", ""))) == "building":
            row["no_place"] = "a building's doorway"
        elif "depth" in hand or "width" in hand:
            row["no_place"] = "a hand's front keeps its place"
        elif not plate or "c" not in plate or not letter:
            row["no_place"] = "no plate"
        if "no_place" in row:
            continue
        win = ml.window_of(plate, letter, box, 1.0)
        j0, j1, i0, i1 = win
        if j0 < 0 or i0 < 0 or j1 > fine.shape[0] or i1 > fine.shape[1]:
            row["no_place"] = "the window leaves the map"
            continue
        hidden = None if apart is None else apart.get(key)
        under_way = None if hidden is None else mouth_patch.Window(mouth_patch.reach(win, hidden.get("h")), fine, None, None)
        if under_way is not None:
            mouth_patch.write(fine, hidden.get("h"))
        land = fine[j0:j1, i0:i1].astype(float)
        extra = step_in(land, plate, letter, box, win, "knob", True)
        foot, spots = footprint(plate, letter, box, win, "knob", True, extra)
        across = str(edge.get("b" if portal.get("face") == "a" else "a") or "")
        walks = [c for c in ml.near_rows(corridors, boxes, win, box) if {str(c[0]), str(c[1])} != {room, across}]
        deep = (plate.get("part") or [ml.CELL, ml.CELL])[0 if letter in "ew" else 1] / 2.0
        under = sample(wet[j0:j1, i0:i1].astype(float), spots)
        if fall(land, plate, letter, box, win, "knob", True, extra) > FILL:
            row["no_place"] = "no level step"
        elif under.max() > 0.5:
            row["no_place"] = "water under it"
        elif span("knob", True, extra)[0][0] < 1.0 - deep:
            row["no_place"] = "the room's standing spot"
        elif on_a_way(plate, letter, walks, True, extra):
            row["no_place"] = "a walked way"
        elif any(held.get((j0 + int(j), i0 + int(i)), key) != key for j, i in np.argwhere(foot)):
            row["no_place"] = "another seat"
        else:
            row["back"] = extra + BACK
            keep = wet[j0:j1, i0:i1] | ml.corridor_lines(ml.near_rows(corridors, boxes, win, box), win, box) | ml.floor_points(plate, box, win)
            keep |= np.array([[held.get((j, i), key) != key for i in range(i0, i1)] for j in range(j0, j1)])
            for other, (c0, c1, d0, d1) in cores:
                if str(other) != room and c1 > i0 and c0 < i1 and d1 > j0 and d0 < j1:
                    keep[max(d0 - j0, 0):d1 - j0, max(c0 - i0, 0):c1 - i0] = True
            after, moved = open_mouth(land, plate, letter, box, win, extra, keep)
            if moved.any():
                land_mask.write(fine, after, moved, win, keep)
                runs = ml.runs_of(moved, j0, i0)
                row["laid"] = " ".join("%d:%d-%d" % tuple(run) for run in runs)
                held.update(((j, i), key) for j, a, b in runs for i in range(a, b))
        if under_way is not None:
            runs_held = " ".join(filter(None, ((laid or {}).get(key), row.get("laid"))))
            hidden.update(under_way.patch(runs_held))
    return rows


def knob_sides(doc):
    letters = vocab.letters(4)
    sides = (key.rsplit(":", 1) for key, row in (doc.get("markers") or {}).items() if row.get("piece") in KNOBS)
    return {(room, letters.get(word, word)) for room, word in sides}


def seat_knobs(world, edges, plates, fine, box, wet, cores, corridors, sites, say):
    doc = world.load(ml.SEATS)
    hidden, patches = secret_faces.hidden_ways(doc), doc.get(mouth_patch.KEY) or {}
    apart = {key: dict(patches.get(key) or {}) for key in hidden}
    theirs = mouth_patch.apart("laid")
    rows = knob_rows(edges, doc["drawn"], plates, fine, box, wet, cores, corridors, sites,
                     {**doc.get(theirs, {}), **doc.get("laid", {})}, apart)
    cut = {key: row.pop("laid") for key, row in rows.items() if "laid" in row}
    for name, keys in (("laid", set(cut) - hidden), (theirs, set(cut) & hidden)):
        if keys or name == "laid":
            doc[name] = dict(sorted({**doc.get(name, {}), **{key: " ".join(filter(None, (doc.get(name, {}).get(key), cut[key]))) for key in keys}}.items()))
    if hidden:
        doc[mouth_patch.KEY] = dict(sorted((key, patch) for key, patch in {**patches, **apart}.items() if patch))
    doc["markers"] = {**doc.get("markers", {}), **rows}
    world.dump(ml.SEATS, doc, end="\n", indent="\t", ensure_ascii=False)
    say("knob seats: %d, land cut before %d, no place %s" % (len(rows), len(cut), {key: row["no_place"] for key, row in rows.items() if "no_place" in row}))
