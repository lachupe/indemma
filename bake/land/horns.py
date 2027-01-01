"""The hand's horns (FEAT.227 Ridges A; design: storage-notes canyons/canyon-design-2026-11-12.md section Ridges; Fable R1-R3, R8, R10):
data/overlays/land_hand.json `horns`, one row per mountain drawn as one summit with knife-edge aretes (Caradhras, Celebdil, Fanuidhol).
Round B lays them (lay_horns()): the horn's land is bake/land/horn_rule.py horn() (the max of its aretes' wedges and its seat) over the land
the mountain stands on, the mountain field's own relief only cutting gullies into the faces below it, nothing in the reach standing
over the horn's gentle cap (no new top), laid in the coarse land (world_bake.py, before the rooms and their bands), on the fine land
(the write stage) and again at the planes' join, where its points off the rooms are held (abrupt_face.Guard). A room's cell and the
half cell round it stay the tiles' (the plates are final; a walk is never walled in). The cones Caradhras had (LH.3, LH.12-16) are gone
(Ridges C); bake.json's warp reads the horn's point (warp.with_summit_cells()).

A row: {id, name, at [x, y] (MMapper cells of the drawn world, as `summits`), height, reach (cells: the horn owns the land within),
rock, face_angle (degrees), faces {compass word: degrees} (per-face overrides), aretes [{name, toward (degrees, 0 east, 90 north: the
first leg's bearing), points [[x, y, h], ...] from the summit down (h null on the last point: the floor of `ends_on`), ends_on (room id
or null for an arete ending in roomless land), knees [{at_point, why}], why}], seat ({at, radius, height, rooms, why}: a flat top a
place stands on, e.g. Durin's Tower), pass_top ({room, seat, crossing, why}), beyond [{room, why}] (tops past the reach, not the horn's),
checks [{kind, ...}], reason, author, made}.

    read_hand_horns(path=None)   the rows (refused without reason, author, date, as the summits are)
    faults(horn)                 the rules a row breaks (tests/test_horns.py holds the shipped rows to none)
    census(horns)                {"horns", "aretes", "knees", "seats", "pass_tops"}
    shape_checks(row, fine, box, per_cell, floors, places)   the row's own checks on the finished land: [(ok, text)]
    seat_summits(horns)          a seat as a summit row, for hand.summit_floors() (its room stands at the seat's height)
    lay(land, east, north, row, floors, rooms, keep)       (new land, held, parts) of one horn on a window
    lay_horns(grid, box, per_cell, horns, floors, room_cells, keep)   every horn on a grid (in place); its held points and a report
    peaks(land, inside, least)   the tops of `land` within `inside` with their prominence over `least`
    land_census(grid, box, per_cell, row, floors, room_cells)   one horn on the land as it stands: tops, extra tops, summit, aretes sharp

  python3 -m bake.land.horns          prints the census and each row's faults
"""
from __future__ import annotations

import json
import math

import numpy as np

from bake.land import horn_rule
from bake.inputs import hand_layers
from bake.shared import land_mask
from bake.shared.grid import FINE, east_cells, north_cells
from bake.shared.noise import smoothstep
from bake.shared.surface_math import box_blur

TOWARD_SLACK = 15.0         # degrees between an arete's `toward` and its first leg
APART = 45.0                # degrees between two aretes of one horn (distinct edges)
ARETES_LEAST = 3            # the design's three or four aretes
SEAT_RADIUS_MOST = 1.0      # cells: a seat is a small flat top, not a plateau
CHECKS = "checks"            # the row's own check list (not water.json's checks)
CHECK_KINDS = ("land_at_least", "rise_at_most", "slope_over_walk", "highest_road", "one_summit", "seat_flat")


def read_hand_horns(path=None):
    data = hand_layers.read(path or "land")
    return [dict(raw) for raw in data.get("horns") or [] if hand_layers.provenance_ok(raw)]


def bearing(a, b):
    return math.degrees(math.atan2(b[1] - a[1], b[0] - a[0])) % 360.0


def _gap(a, b):
    d = abs(a - b) % 360.0
    return min(d, 360.0 - d)


def _arete_faults(horn, arete):
    name = "%s %s" % (horn.get("id"), arete.get("name"))
    points = arete.get("points") or []
    out = []
    if len(points) < 2:
        return ["%s: fewer than two points" % name]
    first = points[0]
    if list(first[:2]) != list(horn["at"]) or first[2] != horn["height"]:
        out.append("%s: does not start at the summit" % name)
    heights = [p[2] for p in points]
    if any(h is None for h in heights[:-1]):
        out.append("%s: only the last point may take the end room's floor" % name)
    if heights[-1] is None and arete.get("ends_on") is None:
        out.append("%s: a floor end needs an ends_on room" % name)
    known = [h for h in heights if h is not None]
    if any(b >= a for a, b in zip(known, known[1:])):
        out.append("%s: an arete only falls from the summit" % name)
    if _gap(bearing(first, points[1]), float(arete.get("toward", -999))) > TOWARD_SLACK:
        out.append("%s: toward %s is not its first leg (%.1f)" % (name, arete.get("toward"), bearing(first, points[1])))
    for knee in arete.get("knees") or ():
        if not 0 < knee.get("at_point", 0) < len(points) - 1 or not knee.get("why"):
            out.append("%s: a knee is an inner point with a why" % name)
    return out


def faults(horn):
    """The rules `horn` breaks ([] when none)."""
    out = [] if hand_layers.provenance_ok(horn) else ["%s: no reason, author or date" % horn.get("id")]
    aretes = horn.get("aretes") or []
    if len(aretes) < ARETES_LEAST:
        out.append("%s: %d aretes, a horn has at least %d" % (horn.get("id"), len(aretes), ARETES_LEAST))
    for arete in aretes:
        out += _arete_faults(horn, arete)
    towards = [float(a.get("toward", 0)) for a in aretes]
    for i, a in enumerate(towards):
        for b in towards[i + 1:]:
            if _gap(a, b) < APART:
                out.append("%s: two aretes %g and %g closer than %g degrees" % (horn.get("id"), a, b, APART))
    at, reach = horn.get("at"), float(horn.get("reach") or 0)
    for other in horn.get("beyond") or ():
        if not other.get("why"):
            out.append("%s: a top beyond the reach says why" % horn.get("id"))
    seat = horn.get("seat")
    if seat and (float(seat.get("radius", 99)) > SEAT_RADIUS_MOST or seat.get("height") != horn.get("height")
                 or math.dist(seat.get("at") or (1e9, 1e9), at) > float(seat.get("radius", 0))):
        out.append("%s: a seat is a small flat top at the summit's height round its point" % horn.get("id"))
    for check in horn.get(CHECKS) or ():
        if check.get("kind") not in CHECK_KINDS:
            out.append("%s: unknown check %r" % (horn.get("id"), check.get("kind")))
    return out


def census(horns):
    return {"horns": len(horns), "aretes": sum(len(h.get("aretes") or ()) for h in horns),
            "knees": sum(len(a.get("knees") or ()) for h in horns for a in h.get("aretes") or ()),
            "seats": sum(1 for h in horns if h.get("seat")),
            "pass_tops": sum(1 for h in horns if h.get("pass_top"))}


CAP_ANGLE = 35.0            # degrees of the gentle cap over a horn's reach: nothing there stands over it (no new top, Fable R3)
CAP_EXTRA = 1.0             # cells past the reach the cap still holds, easing out (a field top beside an arete just past the reach)
CAP_EASE = 60.0             # units the cap rises over CAP_EXTRA
FADE = 1.0                  # cells inside the reach over which the horn eases into the land round it
ROOM_CLEAR = 0.5            # cells off a room's cell the horn is laid whole (the tiles own a room's land and its walks)
ROOM_FADE = 0.5             # cells past that over which it eases in
ROOM_EARLY = (0.0, 0.25)    # (clear, fade) in the coarse land and the fine land before the tiles: only a room's own cell is left
WALK_HALF = 0.5             # cells either side of a walk's line that are the walk's (a cell wide: the join eases the horn in past them)
CARVE_FULL = 8.0            # units off a crest from which the field's gullies cut whole (0 on the held edge)
CARVE_MOST = 12.0           # units: the deepest gully the field cuts into a face
SHARP_SLACK = 10.0          # degrees under the face angle an arete's face may read and still be sharp (Fable R8)
PROMINENCE = 5.0            # units: a top this far over the col to higher land is a top of its own (Fable R8)


def seat_summits(horns):
    """Each seat as a summit row ({id, at, height}): hand.summit_floors() stands the room on it at the seat's height (38005 on
    Celebdil's seat at 190)."""
    return [{"id": h["id"], "at": tuple(h["seat"]["at"]), "height": float(h["seat"]["height"]), "radius": float(h["seat"]["radius"])}
            for h in horns if h.get("seat")]


def _room_distance(px, py, room_cells):
    """Cells from each place to the nearest room cell (a cell's square, 0 inside)."""
    out = np.full(px.shape, np.inf)
    if not room_cells:
        return out
    x0, x1, y0, y1 = px.min() - 2, px.max() + 2, py.min() - 2, py.max() + 2
    for cx, cy in room_cells:
        if x0 <= cx <= x1 and y0 <= cy <= y1:
            out = np.minimum(out, np.hypot(np.maximum(np.abs(px - cx) - 0.5, 0.0), np.maximum(np.abs(py - cy) - 0.5, 0.0)))
    return out


WALK_CELLS = 1.0            # cells: the walk a slope_over_walk check reads, from the room's middle toward the side
SIDE_BEARING = {"n": 90.0, "ne": 45.0, "e": 0.0, "se": 315.0, "s": 270.0, "sw": 225.0, "w": 180.0, "nw": 135.0}
SPUR_MARGIN = 2.0           # units a land_at_least spur ends over its checked height (the points round the cell's middle meet it too)
SLOPE_SPUR = 2.0            # a slope_over_walk spur ends this many hardest climbs over its room's floor (too steep to climb, with room)


def _spur(row, cx, cy, height, why):
    """A spur arete from the nearest point of the row's aretes, at its profile there, falling straight to (cx, cy) at `height`; None
    where the arete there stands no higher (an arete only falls) or passes over the place itself."""
    best = None
    for arete in row.get("aretes") or ():
        pts = horn_rule.arete_heights(arete, None)
        for (ax, ay, ah), (bx, by, bh) in zip(pts, pts[1:]):
            vx, vy = bx - ax, by - ay
            t = min(1.0, max(0.0, ((cx - ax) * vx + (cy - ay) * vy) / max(vx * vx + vy * vy, 1e-12)))
            gap = math.hypot(cx - ax - t * vx, cy - ay - t * vy)
            if best is None or gap < best[0]:
                best = (gap, ax + t * vx, ay + t * vy, ah + (bh - ah) * t)
    if not best or best[3] <= height or best[0] <= 1e-6:
        return None
    return {"name": "spur", "points": [[best[1], best[2], best[3]], [cx, cy, height]], "ends_on": None, "why": why}


def with_spurs(row, floors=None, places=None, climb_max=None):
    """The row with a spur arete (_spur()) for each place a check asks the horn to stand on, so the land stands there as a shoulder of the
    horn, never a top of its own: a `land_at_least` cell (15279's sheer rock face east, over 15280's cell) at its height and SPUR_MARGIN,
    and, given the rooms' `floors` and `places` {room id: (x, y)}, a `slope_over_walk` room's walk end (WALK_CELLS toward its side) at
    SLOPE_SPUR hardest climbs (`climb_max`, bake.json heights) over its floor (15264's north-west, "much too steep to climb": the faces
    between two aretes fell under its floor). A check the arete there already stands over is left to the verify."""
    spurs = []
    for check in row.get(CHECKS) or ():
        if check.get("kind") == "land_at_least" and check.get("cell"):
            spurs.append(_spur(row, *check["cell"], float(check["height"]) + SPUR_MARGIN, check.get("why", "")))
        elif check.get("kind") == "slope_over_walk" and floors and places:
            at, floor = places.get(str(check["room"])), floors.get(str(check["room"]))
            if at is None or floor is None:
                continue
            if climb_max is None:
                from bake.shared.grid import limits
                climb_max = limits()["climb_max"]
            angle = math.radians(SIDE_BEARING[check.get("side", "nw")])
            spurs.append(_spur(row, at[0] + WALK_CELLS * math.cos(angle), at[1] + WALK_CELLS * math.sin(angle),
                               float(floor) + SLOPE_SPUR * float(climb_max), check.get("why", "")))
    spurs = [s for s in spurs if s]
    return dict(row, aretes=list(row.get("aretes") or ()) + spurs) if spurs else row


def lay(land, east, north, row, floors=None, room_cells=(), keep=None, clear=None, walks=None):
    """One horn on a window of land (rows north to south; `east`, `north` the columns' and rows' cell places; at least the reach and
    CAP_EXTRA round the summit): (the new land, the held mask, the parts). In the reach the land is the horn's envelope over the land
    the mountain stands on (the smoothed land on the reach's ring along the ray from the summit: no knob of the field inside), the
    field's own relief cutting only gullies below it, fading from 0 at a held edge to full at CARVE_FULL; nothing in the reach (and
    CAP_EXTRA past it, easing out) stands over the cap (the aretes' wedges at CAP_ANGLE). Eased out over FADE inside the reach and
    within ROOM_CLEAR + ROOM_FADE of a room's cell (with `walks`, only on a room's walks: _weights(); off them the horn only raises that
    ring, never digs under the land the tiles laid beside a room); `keep` points (a plate's) never move. Held: the points laid whole."""
    land = np.asarray(land, np.float64)
    px, py = np.meshgrid(np.asarray(east, np.float64), np.asarray(north, np.float64))
    x0, y0 = row["at"]
    reach = float(row["reach"])
    d = np.hypot(px - x0, py - y0)
    env, parts, o = horn_rule.horn(px, py, row, floors)
    cap = horn_rule.horn(px, py, dict(row, face_angle=CAP_ANGLE, faces={}), floors)[0]
    per = max(1, int(round(1.0 / abs(float(east[1]) - float(east[0]))))) if len(east) > 1 else 1
    smooth = box_blur(land, max(1, per // 2))
    theta = np.arctan2(py - y0, px - x0)
    ri = np.clip(np.rint((x0 + reach * np.cos(theta) - float(east[0])) / (float(east[1]) - float(east[0]))), 0, land.shape[1] - 1)
    rj = np.clip(np.rint((y0 + reach * np.sin(theta) - float(north[0])) / (float(north[1]) - float(north[0]))), 0, land.shape[0] - 1)
    base = smooth[rj.astype(np.int64), ri.astype(np.int64)]
    shaped = np.minimum(np.maximum(env, base), cap)
    shaped += np.clip(land - smooth, -CARVE_MOST, 0.0) * smoothstep(horn_rule.CREST_HALF, CARVE_FULL, o)
    w_room, w = _weights(px, py, row, room_cells, clear, walks)
    out = land + w * (shaped - land)
    ease = np.where(d <= reach, 0.0, np.where(d <= reach + CAP_EXTRA, (d - reach) / CAP_EXTRA * CAP_EASE, np.inf))
    capped = np.minimum(out, cap + ease)
    out = out + w_room * (capped - out)
    held = w >= WHOLE
    out = np.where(held, one_top(out, d <= reach, _nearest_point(px, py, row)), out)     # (through a room's land too, cut only where held)
    if walks is not None:       # (the ring the tiles laid round a room off its walks: the horn stands over it, a rock face, never digs under it)
        out = np.where(_room_distance(px, py, room_cells) < ROOM_CLEAR + ROOM_FADE, np.maximum(out, land), out)
    if keep is not None:
        out = np.where(keep, land, out)
        held &= ~np.asarray(keep, bool)
    return out, held, parts


WHOLE = 0.999               # a point laid whole (held, and where the census reads the horn)


SIDE_WAYS = ("north", "east", "south", "west")


def walks_of(middles, exits):
    """The rooms' walks for lay_horns(): [(ax, ay, bx, by)] the part off the two rooms' cells of the line between the middles of two
    rooms on the land an exit joins (`middles` {room id: (x, y)}, the plates' `c`; `exits` {room id: [(way, to or [to, ...], flags), ...]},
    the map's): a door into a room off the land (a cave behind a rock face) and up/down are no walk."""
    out = set()
    for rid, ways in exits.items():
        a = middles.get(str(rid))
        if a is None:
            continue
        for way in ways or ():
            if way[0] not in SIDE_WAYS:
                continue
            for to in ([way[1]] if isinstance(way[1], (str, int)) else way[1]):
                b = middles.get(str(to))
                if b is None:
                    continue
                dx, dy = b[0] - a[0], b[1] - a[1]
                t = min(0.5, 0.5 / max(abs(dx), abs(dy), 1e-9))
                seg = (a[0] + t * dx, a[1] + t * dy, b[0] - t * dx, b[1] - t * dy)
                out.add(tuple(round(v, 4) for v in min(seg, seg[2:] + seg[:2])))
    return sorted(out)


def _walk_distance(px, py, walks):
    """Cells from each place to the nearest walk (a segment between two rooms' middles an exit joins), less WALK_HALF: 0 on the walk."""
    out = np.full(px.shape, np.inf)
    x0, x1, y0, y1 = px.min() - 2, px.max() + 2, py.min() - 2, py.max() + 2
    for ax, ay, bx, by in walks or ():
        if max(ax, bx) < x0 or min(ax, bx) > x1 or max(ay, by) < y0 or min(ay, by) > y1:
            continue
        vx, vy = bx - ax, by - ay
        t = np.clip(((px - ax) * vx + (py - ay) * vy) / max(vx * vx + vy * vy, 1e-12), 0.0, 1.0)
        out = np.minimum(out, np.hypot(px - ax - t * vx, py - ay - t * vy))
    return np.maximum(out - WALK_HALF, 0.0)


def _weights(px, py, row, room_cells, clear=None, walks=None):
    """(the rooms' weight, the whole weight) of the horn at cell places: eased out over FADE inside the reach and near a room's cell
    (`clear` (cells off it laid whole from, cells eased over): (ROOM_CLEAR, ROOM_FADE) at the join, where the tiles have laid the rooms'
    land and walks; ROOM_EARLY in the land the tiles start from, so the rooms' near walls are the horn's: 15279's). With `walks` (the
    join: walks_of()) the land past a room's cell is the tiles' only on its walks (WALK_HALF either side), eased as ROOM_EARLY: off them
    the horn stands right at the cell's side, so a closed side (no exit, or a door into the rock: 15279's east, the Old Orc Caves) is the
    mountain's face, not the band the tiles lay half way to the room across (a ring of ROOM_CLEAR + ROOM_FADE round every room's cell left
    the cell between 15279 and 15264 wholly the tiles': the rock face east of 15279 stood 116, not 150, and 15264's north-west was flat)."""
    near, ease = clear or (ROOM_CLEAR, ROOM_FADE)
    d = _room_distance(px, py, room_cells)
    if walks is not None:
        near, ease = ROOM_EARLY
        d = np.minimum(d, _walk_distance(px, py, walks))
    w_room = smoothstep(near, near + ease, d)
    reach = float(row["reach"])
    return w_room, smoothstep(reach, reach - FADE, np.hypot(px - row["at"][0], py - row["at"][1])) * w_room


def _off_seat(row, room_cells):
    """The room cells less those on the horn's seat: the seat's rooms (38005 on Celebdil's) stand at its height (seat_summits()), so the
    horn lays the seat round them and the plate keeps its own points (`keep`)."""
    seat = row.get("seat")
    if not seat:
        return room_cells
    sx, sy = seat["at"]
    return {c for c in room_cells if math.hypot(c[0] - sx, c[1] - sy) > float(seat["radius"])}


def _nearest_point(px, py, row):
    seat = row.get("seat")
    x, y = seat["at"] if seat else row["at"]
    j, i = np.unravel_index(np.argmin(np.hypot(px - x, py - y)), px.shape)
    return int(j), int(i)


def one_top(land, inside, seed):
    """`land` with every top inside `inside` but the one at `seed` cut to its col (a priority flood from the seed, the highest first:
    each point no higher than the neighbour it was reached from), so each point has a path to the seed that never falls: the field's
    gullies cut between two faces leave no island standing (Fable R3: the field never makes a top in a horn)."""
    import heapq
    land = np.asarray(land, np.float64)
    out = land.copy()
    H, W = land.shape
    seen = ~np.asarray(inside, bool)
    seen[seed] = True
    heap = [(-out[seed], seed[0], seed[1])]
    while heap:
        v, j, i = heapq.heappop(heap)
        for a in (-1, 0, 1):
            for b in (-1, 0, 1):
                q, r = j + a, i + b
                if 0 <= q < H and 0 <= r < W and not seen[q, r]:
                    seen[q, r] = True
                    out[q, r] = min(land[q, r], -v)
                    heapq.heappush(heap, (-out[q, r], q, r))
    return out


def _window(box, per_cell, shape, at, cells):
    rows, columns = shape
    j0 = max(0, int((box["north"] + 0.5 - (at[1] + cells)) * per_cell))
    j1 = min(rows, int((box["north"] + 0.5 - (at[1] - cells)) * per_cell) + 1)
    i0 = max(0, int((at[0] - cells - box["west"] + 0.5) * per_cell))
    i1 = min(columns, int((at[0] + cells - box["west"] + 0.5) * per_cell) + 1)
    return j0, j1, i0, i1


def lay_horns(grid, box, per_cell, horns, floors=None, room_cells=(), keep=None, clear=None, walks=None, places=None, cuts=None):
    """Every horn laid on `grid` (rows north to south, `per_cell` points a cell; in place): (held flat indices, their values, parts,
    report {horn id: points laid, held}). `floors` {room id: floor} (an arete's end on a room), `room_cells` {(x, y)} the rooms' cells
    the horn eases out round, `keep` (bool, the grid's shape) the points never moved (a plate's), `clear` the rooms' ease and `walks` the rooms' walks (_weights()), `places` {room id: (x, y)} the rooms' middles (with_spurs()).
    On the fine grid a lone needle or pit of the horn settles (land_mask.write(), `cuts` the land's cut bits), its summit never; on a coarser one
    the horn is laid as it is, where such a step between two points is a slope."""
    flat, values, parts, report = [], [], [], {}
    for row in horns:
        row = with_spurs(row, floors, places)
        rooms = _off_seat(row, room_cells)
        j0, j1, i0, i1 = _window(box, per_cell, grid.shape, row["at"], float(row["reach"]) + CAP_EXTRA + 1.0)
        if j0 >= j1 or i0 >= i1:
            continue
        east = east_cells(box, np.arange(i0, i1), per_cell)
        north = north_cells(box, np.arange(j0, j1), per_cell)
        old = grid[j0:j1, i0:i1].astype(np.float64)
        kept = None if keep is None else keep[j0:j1, i0:i1]
        new, held, part = lay(old, east, north, row, floors, rooms, kept, clear, walks)
        if per_cell < FINE:
            land_mask.lay_window(grid, (j0, j1, i0, i1), new)
        else:
            still = np.zeros(held.shape, bool) if kept is None else kept.copy()
            still[_nearest_point(*np.meshgrid(east, north), row)] = True
            land_mask.write(grid, new, win=(j0, j1, i0, i1), keep=still, cuts=cuts, own_only=True)
        jj, ii = np.nonzero(held)
        flat.append((jj + j0) * grid.shape[1] + (ii + i0))
        values.append(grid[jj + j0, ii + i0])
        parts.append(part[jj, ii])
        report[row["id"]] = {"moved": int((np.abs(new - old) > 1e-3).sum()), "held": int(held.sum())}
    cat = (lambda xs, t: np.concatenate(xs).astype(t) if xs else np.zeros(0, t))
    return cat(flat, np.int64), cat(values, np.float32), cat(parts, np.int8), report


def rooms_of(rooms, left_out=()):
    """The room cells {(x, y)} of the world's rooms on the land (world_bake.py's `rooms`, storey 0): every cell of their rectangles."""
    from bake.inputs.rect_points import world_room_cells
    return world_room_cells(rooms, left_out)


def places_of(rooms, left_out=()):
    """{room id: (x, y)} the cells of the world's rooms on the land (world_bake.py's `rooms`, storey 0), as rooms_of()."""
    return {str(k): (float(r["x"]), float(r["y"])) for k, r in rooms.items() if r["z"] == 0 and k not in left_out}


def lay_flat(grid, rows, width, box, per_cell, horns, floors, room_cells, places=None):
    """The horns laid early (world_bake.py: the coarse land as a flat list, the fine land before the tiles), easing out only over a
    room's own cell (ROOM_EARLY): `floors` {room id: floor | a heights row}, `places` {room id: (x, y)} (places_of()). Returns the report."""
    land = np.asarray(grid, np.float64).reshape(rows, width)
    floors = {str(k): float(v["floor"] if isinstance(v, dict) else v) for k, v in (floors or {}).items()
              if not isinstance(v, dict) or "floor" in v}
    report = lay_horns(land, box, per_cell, horns, floors, room_cells, clear=ROOM_EARLY, places=places)[3]
    land_mask.lay_window(grid, None, land)
    return report


def peaks(land, inside, least=PROMINENCE):
    """The tops of `land` among the points `inside` (8-neighbours): [(row, column, height, prominence)] with prominence over `least`,
    highest first (the highest's prominence infinite): each top's height over the highest col to higher ground within `inside`."""
    land = np.asarray(land, np.float64)
    inside = np.asarray(inside, bool)
    H, W = land.shape
    order = sorted(zip(*np.nonzero(inside)), key=lambda p: -land[p])
    parent, top = {}, {}

    def find(p):
        while parent[p] != p:
            parent[p] = parent[parent[p]]
            p = parent[p]
        return p
    prom = {}
    for p in order:
        roots = {find(q) for q in ((p[0] + a, p[1] + b) for a in (-1, 0, 1) for b in (-1, 0, 1) if a or b) if q in parent}
        parent[p] = p
        if not roots:
            top[p] = p
            continue
        best = max(roots, key=lambda r: land[top[r]])
        for r in roots - {best}:
            prom[top[r]] = land[top[r]] - land[p]
            parent[r] = best
        parent[p] = best
    for r in {find(p) for p in parent}:
        prom[top[r]] = math.inf
    out = [(int(j), int(i), float(land[j, i]), float(v)) for (j, i), v in prom.items() if v > least]
    return sorted(out, key=lambda t: -t[2])


def _sample(grid, box, per_cell, x, y):
    fi = (np.asarray(x) - box["west"] + 0.5) * per_cell - 0.5
    fj = (box["north"] + 0.5 - np.asarray(y)) * per_cell - 0.5
    i0 = np.clip(np.floor(fi).astype(np.int64), 0, grid.shape[1] - 2)
    j0 = np.clip(np.floor(fj).astype(np.int64), 0, grid.shape[0] - 2)
    a, b = np.clip(fi - i0, 0, 1), np.clip(fj - j0, 0, 1)
    def g(j, i):
        return np.asarray(grid[j, i], np.float64)
    return ((1 - a) * (1 - b) * g(j0, i0) + a * (1 - b) * g(j0, i0 + 1) + (1 - a) * b * g(j0 + 1, i0) + a * b * g(j0 + 1, i0 + 1))


def land_census(grid, box, per_cell, row, floors=None, room_cells=()):
    """One horn on the land as it stands (Fable R8): {summit (the land at its point), tops (prominence over the row's one_summit check or
    PROMINENCE, in the reach off the rooms), extra_tops (tops besides the summit and the declared knees), sharp / samples (arete points
    whose two faces read within SHARP_SLACK of the face angle, measured 2-6 units off the line, off the rooms and the arete's two ends)}."""
    least = next((float(c.get("prominence", PROMINENCE)) for c in row.get(CHECKS) or () if c.get("kind") == "one_summit"), PROMINENCE)
    reach = float(row["reach"])
    j0, j1, i0, i1 = _window(box, per_cell, grid.shape, row["at"], reach)
    east = east_cells(box, np.arange(i0, i1), per_cell)
    north = north_cells(box, np.arange(j0, j1), per_cell)
    px, py = np.meshgrid(east, north)
    if j0 >= j1 or i0 >= i1:
        return None                         # (the horn is not on this grid)
    room_cells = _off_seat(row, room_cells)
    whole = _weights(px, py, row, room_cells)[1] >= WHOLE
    tops = [t for t in peaks(grid[j0:j1, i0:i1], np.hypot(px - row["at"][0], py - row["at"][1]) <= reach, least) if whole[t[0], t[1]]]
    knees = [(a["points"][k["at_point"]][0], a["points"][k["at_point"]][1]) for a in row.get("aretes") or () for k in a.get("knees") or ()]
    summit_reach = 0.5 + float((row.get("seat") or {}).get("radius", 0.0))      # (the summit or anywhere on its flat seat)
    extra = [t for t in tops if not any(math.hypot(px[t[0], t[1]] - kx, py[t[0], t[1]] - ky) <= 0.5 for kx, ky in knees)
             and math.hypot(px[t[0], t[1]] - row["at"][0], py[t[0], t[1]] - row["at"][1]) > summit_reach]
    sharp = samples = 0
    for arete in row.get("aretes") or ():
        pts = horn_rule.arete_heights(arete, floors)
        for (ax, ay, _), (bx, by, _) in zip(pts[:-1], pts[1:]):
            n = max(2, int(math.hypot(bx - ax, by - ay) * 4))
            for t in np.linspace(0.0, 1.0, n):
                x, y = ax + (bx - ax) * t, ay + (by - ay) * t
                if math.hypot(x - row["at"][0], y - row["at"][1]) < 0.75 + float((row.get("seat") or {}).get("radius", 0.0)) \
                        or math.hypot(x - pts[-1][0], y - pts[-1][1]) < 1.0:
                    continue
                if _room_distance(np.array([x]), np.array([y]), room_cells)[0] < ROOM_CLEAR + ROOM_FADE + 0.25:
                    continue
                L = math.hypot(bx - ax, by - ay) or 1.0
                nx, ny = -(by - ay) / L, (bx - ax) / L
                ok, proud = True, False
                crest = float(_sample(grid, box, per_cell, x, y))
                for s in (1.0, -1.0):
                    near_ = _sample(grid, box, per_cell, x + s * nx * 2 / 16, y + s * ny * 2 / 16)
                    far_ = _sample(grid, box, per_cell, x + s * nx * 6 / 16, y + s * ny * 6 / 16)
                    if crest - float(far_) > 4.0:      # (a side the land beside buries is no face: a rim, one side sharp)
                        proud = True
                        ang = float(horn_rule.horn_face_angle(row, np.array([x + s * nx * 4 / 16]), np.array([y + s * ny * 4 / 16]))[0])
                        ok &= math.degrees(math.atan2(float(near_ - far_), 4.0)) >= ang - SHARP_SLACK
                if not proud:
                    continue        # (the arete buried in the land it runs down onto: no edge to read)
                samples += 1
                sharp += int(ok)
    at_top = grid[j0:j1, i0:i1][np.hypot(px - row["at"][0], py - row["at"][1]) <= 0.35]
    if not at_top.size:
        return None
    top = float(at_top.max())
    return {"summit": round(top, 2), "tops": len(tops), "extra_tops": len(extra),
            "extra_at": [[round(float(px[t[0], t[1]]), 2), round(float(py[t[0], t[1]]), 2), round(t[2], 1), round(t[3], 1)] for t in extra],
            "sharp": sharp, "samples": samples}


ROAD_SLACK = 0.5            # units a road floor may stand over the pass top's (a tile's rounding)


def shape_checks(row, fine, box, per_cell, floors, places, climb_max, saddles=(), tolerance=0.5):
    """The row's own checks (`checks`) on the finished fine land: [(ok, text)], rules of shape, no map numbers of their own. `floors`
    {room id str: floor}, `places` {room id str: (x, y)} the rooms' cells, `climb_max` the hardest climb (bake.json heights). one_summit is
    land_census()'s extra_tops (verify.py). land_at_least with a `cell`: the land there stands at least the height (a place the horn
    must cover). rise_at_most: at each of its `cells` the land stands at most `rise` over the `room`'s floor (a shoulder kept low beside
    a road room: the user, 2026-11-12, by 15279). highest_road: no
    floor of the rooms of the pass chain (`saddles`, landform_field.Land.saddles: the one whose top is the `room`) stands over the `room`'s. slope_over_walk: from the room's middle WALK_CELLS toward the `side`, the land rises
    more than `climb_max` over the room's floor (a slope too steep to climb, the hardest climb being what a walk can gain in a cell)."""
    out = []
    for check in row.get(CHECKS) or ():
        kind = check.get("kind")
        if kind == "land_at_least" and check.get("cell"):
            got = float(_sample(fine, box, per_cell, check["cell"][0], check["cell"][1]))
            out.append((got >= float(check["height"]) - tolerance, "%s land at %s %.1f, wants at least %.1f" % (
                row["id"], list(check["cell"]), got, float(check["height"]))))
        elif kind == "rise_at_most":
            floor = floors.get(str(check["room"]))
            if floor is None:
                continue
            for x, y in check.get("cells") or ():
                rise = float(_sample(fine, box, per_cell, x, y)) - floor
                out.append((rise <= float(check["rise"]) + tolerance, "%s land at %s rises %.1f over %s's floor, wants at most %.1f" % (
                    row["id"], [x, y], rise, check["room"], float(check["rise"]))))
        elif kind == "highest_road":
            top = floors.get(str(check["room"]))
            chain = next((s for s in saddles if str(s["top"]) == str(check["room"])), None)
            road = {str(r): floors[str(r)] for r in (chain or {}).get("members") or () if str(r) in floors}
            if top is None or not road:
                continue
            over = {r: f for r, f in road.items() if f > top + ROAD_SLACK}
            out.append((not over, "%s road: %s stands at %.1f, the highest of its %d rooms%s" % (
                row["id"], check["room"], top, len(road), "" if not over else ", but %s stand higher" % sorted(over.items())[:4])))
        elif kind == "slope_over_walk":
            at, floor = places.get(str(check["room"])), floors.get(str(check["room"]))
            if at is None or floor is None:
                continue
            angle = math.radians(SIDE_BEARING[check.get("side", "nw")])
            rise = float(_sample(fine, box, per_cell, at[0] + WALK_CELLS * math.cos(angle), at[1] + WALK_CELLS * math.sin(angle))) - floor
            out.append((rise > climb_max, "%s %s slope %s: rises %.1f over the walk, wants more than %.1f" % (
                row["id"], check["room"], check.get("side", "nw"), rise, climb_max)))
    return out


def main():
    horns = read_hand_horns()
    print(json.dumps(census(horns), sort_keys=True))
    for horn in horns:
        print(horn["id"], horn.get("name"), faults(horn) or "ok")


if __name__ == "__main__":
    main()
