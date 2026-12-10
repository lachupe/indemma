"""The surface's rooms and plates (surface.md section 3): the rooms' index, the plate rule, the terraces.

Moved verbatim from tools/surface_bake.py (docs/tasks/optimize/PLAN.md B5), which re-exports every name."""
from __future__ import annotations

import collections
import math

import numpy as np

from bake import socket_bed
from bake.shared.ctx import pt_of
from bake.shared.noise import value_noise
from bake.shared.grid import FINE, UNIT, rects_meet, rects_overlap
from bake.shared.surface_math import ang_dir, detail_of, east_units, north_units
from bake.shared.surface_recipe import (BRIDGE_HALF, BRIDGE_REACH, CLASS_OF, G, HALF, MOB_RING, PORTAL_ROOM, R0, ROCK_NAMES, CARVED_ROCK, ROCK_STAND, R_MIN,
                                 SQUEEZE_SHARE, TILT_MAX, UNIT)


class RectIndex:
    """Which rooms' rects hold a place: buckets by the cell a rect covers."""

    def __init__(self, rooms):
        self.rooms = rooms
        self.cells = collections.defaultdict(list)
        for i, r in rooms.items():
            w, s, ww, hh = r["rect"]
            for cx in range(int(math.floor(w + 0.5 + 1e-9)), int(math.ceil(w + ww - 0.5 - 1e-9)) + 1):
                for cy in range(int(math.floor(s + 0.5 + 1e-9)), int(math.ceil(s + hh - 0.5 - 1e-9)) + 1):
                    self.cells[(cx, cy)].append(i)

    def at(self, x, y, skip=None):
        """The smallest rect holding (x, y) cells, not `skip`."""
        best = None
        key = (int(math.floor(x + 0.5)), int(math.floor(y + 0.5)))
        for i in self.cells.get(key, ()):
            if i == skip:
                continue
            r = self.rooms[i]
            w, s, ww, hh = r["rect"]
            if w - 1e-6 <= x <= w + ww + 1e-6 and s - 1e-6 <= y <= s + hh + 1e-6:
                if best is None or ww * hh < best["rect"][2] * best["rect"][3]:
                    best = r
        return best

    def near(self, x, y, reach=1):
        out = []
        cx, cy = int(math.floor(x + 0.5)), int(math.floor(y + 0.5))
        for dx in range(-reach, reach + 1):
            for dy in range(-reach, reach + 1):
                out.extend(self.cells.get((cx + dx, cy + dy), ()))
        return sorted(set(out), key=int)


def class_of(m, spec):
    cls = CLASS_OF.get(m.get("terrain") or "FIELD", "field")
    if cls in ("mountains", "hills") and (ROCK_NAMES.search(m.get("name", "")) or spec.get("words")):
        return "rock"
    if (m.get("terrain") or "") == "INDOORS" and CARVED_ROCK.search(m.get("desc") or ""):     # the words reach here for hand floors (surface_io)
        return "rock"
    return cls


def make_rooms(inputs):
    """The rooms the surface knows: plated rooms (stamped, not a deathtrap), deathtraps (no plate), bridges (a strip)."""
    mp = inputs["map"]
    traps = set(inputs.get("deathtraps") or [])
    realised = set(inputs.get("realised") or [])
    land_rooms = inputs.get("land_rooms") or {}
    miniatures = inputs.get("miniatures") or {}
    rooms, trap_rooms = {}, {}
    for spec in inputs["specs"]:
        i = spec["id"]
        order = int(i) if str(i).isdigit() else 0       # the room's identity, never its place in the list (ADR 0261: an edit stays local)
        m = mp[i]
        w, s, ww, hh = spec["rect"]
        rec = {"id": i, "name": m.get("name", ""), "terrain": m.get("terrain") or "FIELD", "desc": m.get("desc", ""), "cls": class_of(m, spec),
               "rect": tuple(spec["rect"]), "f": float(spec["f"]), "w": ww * 16.0, "h": hh * 16.0, "cx": w + ww / 2.0, "cy": s + hh / 2.0,
               "sides": inputs["info"][i]["sides"] if i in inputs["info"] else "FFFF", "words": bool(spec.get("words")),
               "exits": m.get("exits", []), "realised": i in realised, "kind": "blob", "order": order, "cell": (m.get("x"), m.get("y")),
               "natural": bool(m.get("natural")), "water_body": m.get("water_body"), "marsh": m.get("marsh", 0.0), "miniature": miniatures.get(i) if i in realised else None,
               "deck_front": m.get("deck_front")}
        if i in land_rooms and i in realised:
            # FEAT.118: a room of a miniature whose rooms are land rooms of the bake: a natural room of the land at its own level, not a built
            # footprint (plate_rule(), miniature_terraces()); held to its miniature's other rooms by their lifts (room_planes.solve())
            rec.update(land_room=True, lift=float(land_rooms[i]["lift"]), space=str(land_rooms[i]["space"]), scale=float(land_rooms[i].get("scale", 1.0)))
        if i in traps:
            trap_rooms[i] = rec
        else:
            rooms[i] = rec
    bridges = {}
    for i, e in (inputs.get("fixed") or {}).items():
        # A deck (a bridge drawn in its river's own cell, settle_input's `decks`: 7619 Hastily Built Bridge over a River) is a bridge of the
        # surface as much as one beside its river: the river's line runs on under it (water_bake.water_links()) and its cell's ground is the
        # surface's (owned_cells()). Left out (fix10, the user, 2026-10-18: "rivers dried out", "see through"), the river stopped at both
        # sides of the deck and the cell under it drew no ground: the sky showed between the planks and the bank.
        if e.get("kind") not in ("bridge", "deck") or i not in mp or i in rooms:
            continue
        m = mp[i]
        r = m.get("rect") or (m["x"] - 0.5, m["y"] - 0.5, 1.0, 1.0)
        dirs = {d for d, _, _ in m.get("exits", []) if d in ("north", "south", "east", "west")}
        along = "x" if ("east" in dirs or "west" in dirs) and not ("north" in dirs and "south" in dirs and not ("east" in dirs and "west" in dirs)) else "y"
        bridges[i] = {"id": i, "name": m.get("name", ""), "terrain": m.get("terrain") or "FIELD", "desc": m.get("desc", ""), "cls": "city", "rect": tuple(r),
                      "f": float(e["floor"]), "w": r[2] * 16.0, "h": r[3] * 16.0, "cx": r[0] + r[2] / 2.0, "cy": r[1] + r[3] / 2.0, "sides": "FFFF",
                      "words": False, "exits": m.get("exits", []), "realised": False, "kind": "bridge", "along": along}
    return rooms, trap_rooms, bridges


# =============================================================================================================================
# Plates (surface.md section 3)
# =============================================================================================================================
def base_points(C, js, is_):
    """B at integer points (the bake's coarse land and its detail), for the plate rule."""
    h = C.up_land.at(js, is_)
    wet = C.up_water.at(js, is_)
    mountain = getattr(C, "mountain", None)
    return h + C.detail * detail_of(h, wet, east_units(C.box, is_), north_units(C.box, js),
                                         mountain.at(js, is_) if mountain is not None else None)


def base_at(C, x, y):
    """B at one place in cells."""
    i, j = pt_of(x, y)
    i = min(max(int(round(i)), 0), C.columns - 1)
    j = min(max(int(round(j)), 0), C.rows - 1)
    return float(base_points(C, np.array([j]), np.array([i]))[0])


def bases_at(C, x, y):
    """base_at() at many places in cells (arrays): the same rounding (half to even) and clamping, one base_points() call (bake-speed 4c)."""
    i, j = pt_of(np.asarray(x, np.float64), np.asarray(y, np.float64))
    i = np.clip(np.round(i).astype(np.int64), 0, C.columns - 1)
    j = np.clip(np.round(j).astype(np.int64), 0, C.rows - 1)
    return np.asarray(base_points(C, j, i), np.float64)


def wet_at(C, x, y):
    i, j = pt_of(x, y)
    i = min(max(int(round(i)), 0), C.columns - 1)
    j = min(max(int(round(j)), 0), C.rows - 1)
    return float(C.up_water.at(np.array([j]), np.array([i]))[0])


def plate_rule(C, r, index):
    """The plate of one room: radii per bearing from the drops, the content minimum, the tilt, the entrance rects. Returns the plate dict."""
    cls, f = r["cls"], r["f"]
    cx, cy = r["cx"], r["cy"]
    ci, cj = pt_of(cx, cy)
    nb, bare = [], []
    for k in range(8):
        ex, ny = ang_dir(45 * k)
        reach = 12.0 if k % 2 == 0 else 13.0
        found = None
        for step in (1.0, 2.0):
            o = index.at(cx + ex * reach * step / 16.0, cy + ny * reach * step / 16.0, skip=r["id"])
            if o is not None:
                found = o
                break
        if found is not None:
            nb.append((found["f"], found["id"]))
        elif (r["id"], k) in C.open_water:
            nb.append((f, None))                       # an open-water side: the water lies there at this room's level
        else:
            bare.append((k, cx + ex * 9.0 / 16.0, cy + ny * 9.0 / 16.0))
            nb.append(None)
    # the bearings with no room nor open water: the base land 9 units out, read at once (bases_at(): base_at()'s values; bake-speed 4c)
    if bare:
        for (k, _x, _y), v in zip(bare, bases_at(C, [b[1] for b in bare], [b[2] for b in bare])):
            nb[k] = (float(v), None)
    drops = [abs(v - f) for v, _ in nb]
    short = min(r["w"], r["h"])
    scale = max(1.0, short / 16.0)
    cap = 7.0 * scale if short >= 15.5 else SQUEEZE_SHARE * short
    r0 = R0[cls] * scale
    radii0 = [float(np.clip(HALF * scale - (d / G[cls]) / 2.0, R_MIN, r0)) for d in drops]
    ups = sorted({d for d, _, _ in r["exits"] if d in ("up", "down")})
    fits = []
    rects = []
    hw_part, hh_part = r["w"] / 2.0 - 0.9, r["h"] / 2.0 - 0.9
    lim = [hw_part, hw_part, hh_part, hh_part]
    # A portal's side leaves room for the face its door is set into (docs/tasks/archive/height-field/entrances.md): clip (west, east, south, north).
    for k_side, letter in ((0, "w"), (1, "e"), (2, "s"), (3, "n")):
        if (r["id"], letter) in getattr(C, "portal_sides", {}):
            lim[k_side] = min(lim[k_side], (r["w"] if letter in "we" else r["h"]) / 2.0 - PORTAL_ROOM)
    lim = tuple(lim)
    if MOB_RING > cap + 1e-6:
        fits.append("mobs ring 1 needs %.1f, the part allows %.1f" % (MOB_RING, cap))
    # EDGE content (stairwells, ways up and down, doors, entrances, way ends) is not the plate's: it stands on the plate's edge or in the corridor toward its
    # target, on at() (the user, 2026-10-17). Only STAND content (the landing spot, the mobs' ring 1, the props' slots) must fit the plate.
    edge = list(ups) + sorted({d for d, _, fl in r["exits"] if d in ("north", "south", "east", "west") and any("DOOR" in str(x) for x in fl)})
    # on rock no plate is smaller than the stand area (root C: a disc of the mobs' ring on a steep slope stood as a cone's tip)
    least = min(ROCK_STAND if cls in ("rock", "mountains") else MOB_RING, cap)
    radii = [float(min(max(v, least), cap)) for v in radii0]
    gx = gy = 0.0
    for k, (v, _) in enumerate(nb):
        ex, ny = ang_dir(45 * k)
        D = 16.0 if k % 2 == 0 else 22.6
        gx += (v - f) / D * ex / 4.0
        gy += (v - f) / D * ny / 4.0
    mag = math.hypot(gx, gy)
    kind = plate_kind(r)
    if cls in ("city", "water", "rock") or f >= 128.0 or mag < 1e-9 or kind == "floor":
        gx = gy = 0.0
    elif mag > TILT_MAX:
        gx, gy = gx / mag * TILT_MAX, gy / mag * TILT_MAX
    iid = int(r["id"])
    return {"order": r.get("order", 0), "id": r["id"], "name": r["name"], "cls": cls, "f": f, "ci": ci, "cj": cj, "cx": cx, "cy": cy, "w": r["w"], "h": r["h"], "cap": cap,
            "radii0": radii0, "radii": radii, "tilt": (gx, gy), "phase": (iid * 0.7137 % 6.283, iid * 1.913 % 6.283), "rects": rects,
            "clip": (lim[0], lim[1], lim[2], lim[3]), "least": least, "stair": ups, "edge": edge, "fits": fits, "nb": nb, "kind": kind,
            "reach": cap + 10.0 + (8.0 if rects else 0.0)}


def plate_kind(r):
    """A room's plate: "built" (a miniature's footprint, its terrace: miniature_terraces()) for a realised room but a land room (FEAT.118) and
    a room of water on its ground (the surface's `realised` leaves it out: fine.water_of_the_land()); "floor" for a built or dug floor the
    client keeps (PLATE_TERRAINS) but a natural place (world_bake.natural_places(): INDOORS under rock, a cave's mouth in the open), the land's;
    else "blob" (the land's and the water's rooms)."""
    if r["realised"] and not r.get("land_room"):
        return "built"
    return "floor" if r["terrain"] in PLATE_TERRAINS and not r.get("natural") else "blob"


# The terrains whose floor the client keeps as a plate (MapElevation.PLATE_TERRAINS): every other room of the grid is the land's.
PLATE_TERRAINS = ("INDOORS", "TUNNEL", "CAVERN", "UNDERWATER")
TERRACE_WANDER = 2.4           # units: how far in a miniature terrace's outline wanders off its rounded rect (plate_sd())
FLOOR_OVER = 0.5                # how far past its rect a built floor's plate holds the land at its floor (a point's spacing is 4 a cell)

BRIDGE_UNDER = 1.0              # a room under a deck (a ledge in the bridge's cell) lower than this keeps its own land: the strip leaves its rect


def bridge_plate(C, b):
    ci, cj = pt_of(b["cx"], b["cy"])
    # Rooms standing under the deck in its cell (8207 Ledge under 8088 A Sloping Bridge, MAPEDIT.49): the deck's strip is not land
    # over them (review 19/21: the deck is a slab over the ledge, the body stands under it), their own plate and the membrane are.
    under = []
    for k in C.index.near(b["cx"], b["cy"], 1):
        r = C.rooms.get(k)
        if r is not None and r["f"] < b["f"] - BRIDGE_UNDER and rects_overlap(r["rect"], b["rect"]):
            under.append(tuple(r["rect"]))
    return {"id": b["id"], "name": b["name"], "cls": "city", "f": b["f"], "ci": ci, "cj": cj, "cx": b["cx"], "cy": b["cy"], "w": b["w"], "h": b["h"],
            "cap": BRIDGE_REACH, "radii0": [3.2] * 8, "radii": [3.2] * 8, "tilt": (0.0, 0.0), "phase": (0.0, 0.0), "rects": [], "clip": (8.0,) * 4,
            "stair": [], "fits": [], "nb": [], "kind": "bridge", "along": b["along"], "reach": 12.0, "gorge": (getattr(C, "gorges", None) or {}).get(str(b["id"])),
            "under": under}


def bed_plate(b, socket, half, turn, at=None):
    """The plate of an AWAY gem's own bed (FEAT.349; `b` socket_bed.bed_room()'s record), shaped like bridge_plate(): a "socket" plate, flat at
    the bed's level, its outline the bed (socket_bed.socket_sd(), `off` 0: centred on its record), no stand radii of a room. `at` the cells'
    points (ctx.pt_of; None outside a surface: no ci, cj)."""
    ci, cj = at(b["cx"], b["cy"]) if at is not None else (None, None)
    least = float(min(half))
    p = {"order": 0, "id": b["id"], "name": b["name"], "cls": b["cls"], "f": b["f"], "ci": ci, "cj": cj, "cx": b["cx"], "cy": b["cy"], "w": b["w"],
         "h": b["h"], "cap": float(math.hypot(*half)), "radii0": [least] * 8, "radii": [least] * 8, "tilt": (0.0, 0.0), "phase": (0.0, 0.0),
         "rects": [], "clip": (99.0,) * 4, "least": least, "stair": [], "edge": [], "fits": [], "nb": [], "kind": "socket", "half": tuple(half),
         "turn": float(turn), "off": (0.0, 0.0), "socket": socket}
    p["reach"] = socket_bed.socket_reach(p)
    return p


def radius_at(p, ang):
    pos = (ang % (2 * math.pi)) / (math.pi / 4)
    k0 = np.floor(pos).astype(int) % 8
    t = pos - np.floor(pos)
    s = (1 - np.cos(np.pi * t)) / 2
    radii = np.array(p["radii"])
    v = radii[k0] * (1 - s) + radii[(k0 + 1) % 8] * s
    p1, p2 = p["phase"]
    wob = 1.0 + 0.12 * (0.6 * np.sin(3 * ang + p1) + 0.4 * np.sin(5 * ang + p2))
    out = np.maximum(v * wob, p.get("least", min(MOB_RING, p["cap"])))
    return np.minimum(out, p["cap"])


def centre_points(X, Y, cx0, cy0):
    """The points round a plate's centre (cx0, cy0 in the same point frame as X, Y): the four nearest, the one it stands on when it falls on
    a point. They are always the plate's own, in the land (raster_plates(): the stand spot reads exactly the floor) and in the paint's floor
    share (surface_paint.plate_share(): the floor's material is the room's at its middle), however thin the plate: a quarter-cell strip is
    two points deep, each a unit from its edge, where the rim's softness and a cell line's hold leave less than the whole (MAPEDIT.1307)."""
    return (np.abs(X - cx0) < 1.0) & (np.abs(Y - cy0) < 1.0)


def plate_sd(p, dx, dy):
    """A signed distance estimate (units, <= 0 inside) of the plate at offsets (east, north) in units from its centre. Not for bridges."""
    if p["kind"] == "bridge":
        al, ac = (dx, dy) if p["along"] == "x" else (dy, dx)
        return np.maximum(np.abs(al) - BRIDGE_REACH, np.abs(ac) - BRIDGE_HALF)
    if p["kind"] == "socket":
        return socket_bed.socket_sd(p, dx, dy)          # FEAT.287: a gem's bed, flat, its outline the gem's footprint and a border
    if p["kind"] == "floor":
        # a built or dug floor the client keeps as a plate (PLATE_TERRAINS): its whole rect and FLOOR_OVER past it, so the plate's
        # sides meet the land at its floor by construction (one ground, 2026-10-17 part D)
        qx, qy = np.abs(dx) - (p["w"] / 2.0 + FLOOR_OVER), np.abs(dy) - (p["h"] / 2.0 + FLOOR_OVER)
        return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0)
    if p["kind"] == "built":
        # a footprint of a miniature: its rect less a unit, the corners rounded; toward another room of its terrace (miniature_terraces())
        # it reaches a unit past its side, so the terrace is one plate over the whole footprint
        gw, ge, gs, gn = p.get("grow", (-1.0, -1.0, -1.0, -1.0))
        g = 1.0 + TERRACE_WANDER / 2.0
        x0, x1 = -p["w"] / 2.0 + 2.5 - (gw + 1.0) * g, p["w"] / 2.0 - 2.5 + (ge + 1.0) * g
        y0, y1 = -p["h"] / 2.0 + 2.5 - (gs + 1.0) * g, p["h"] / 2.0 - 2.5 + (gn + 1.0) * g
        mx, my = (x0 + x1) / 2.0, (y0 + y1) / 2.0
        qx, qy = np.abs(dx - mx) - (x1 - x0) / 2.0, np.abs(dy - my) - (y1 - y0) / 2.0
        # its outline wanders as a room's border does (FEAT.67: no straight side, none on a cell's line): two noises of the place, in by
        # TERRACE_WANDER at the most, out by half a unit (the four points round each room's middle stay its own: raster_plates()); toward
        # a member across a side it reaches past it by the wander more, so the terrace stays one plate
        ex, ny = p["ci"] * UNIT + dx, -p["cj"] * UNIT + dy
        wander = TERRACE_WANDER * (0.65 * value_noise(ex / 5.3 + 13.1, ny / 5.3 + 7.7) + 0.35 * value_noise(ex / 2.2 + 3.9, ny / 2.2 + 41.3)) - 0.5
        sd = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - 1.5 + wander
        # the stand round the room's middle (the mobs' ring 1) is the terrace's whatever the wander; not a room of water's (its middle is
        # the water's: a miniature's shallows over a river room, 105885)
        return sd if p["cls"] == "water" else np.minimum(sd, np.hypot(dx, dy) - MOB_RING)
    d = np.hypot(dx, dy)
    sd = d - radius_at(p, np.arctan2(dy, dx))
    if p.get("cls") == "water":
        # a room of water owns its rounded area: no entrance rect, no clip at the cell's lines (those exist to join land plates; water track S7)
        return sd
    for (e0, n0, e1, n1) in p["rects"]:
        sd = np.minimum(sd, np.maximum(np.maximum(e0 - dx, dx - e1), np.maximum(n0 - dy, dy - n1)))
    cw, ce, cs, cn = p["clip"]
    return np.maximum(sd, np.maximum(np.maximum(-dx - cw, dx - ce), np.maximum(-dy - cs, dy - cn)))


RIM_BEARINGS = 32       # the published rim: the plate's edge at this many bearings from east, counter clockwise (surface.json plates `rim`)
RIM_WINDOW = np.linspace(-0.5, 0.5, 5)   # the rays of one bearing's window, in steps of bearing
RIM_SCAN = 0.25        # the outward scan's step (units) before the bisection; every rect and clip feature of a plate is wider
RIM_BISECT = 14        # halvings of the last step: 0.25 / 2**14 is far below the published two decimals


def rim_of(p):
    """The plate's edge, RIM_BEARINGS radii (units) from its centre toward bearings k * 360 / RIM_BEARINGS degrees from east, counter clockwise:
    where plate_sd() last crosses 0 along a ray (a plate's centre is taken to be inside it), the least over the RIM_WINDOW rays within half a
    step of the bearing, so a spike narrower than a step (an entrance rect) does not lend its length to the eased curve beside it. The one
    rim the client reads (RoomGround.holds(), GroundHeight.edge_point()) and eases linearly bearing to bearing (PlateRim.radius_toward(); BAKE.5 P3)."""
    step = 2.0 * math.pi / RIM_BEARINGS
    angles = ((np.arange(RIM_BEARINGS)[:, None] + RIM_WINDOW[None, :]) * step).ravel()
    if p["kind"] == "socket":
        reach = socket_bed.socket_reach(p)
    elif p["kind"] in ("built", "floor"):
        reach = max(p["w"], p["h"]) + 2.0 * (TERRACE_WANDER + FLOOR_OVER) + 4.0 + max([abs(v) for v in p.get("grow", ())] + [0.0]) * (1.0 + TERRACE_WANDER / 2.0)
    else:
        reach = max([float(p["cap"])] + [abs(v) for r in p["rects"] for v in r]) + 2.0      # (radius_at() never passes cap; a rect ends where it says)
    steps = np.arange(0.0, reach + RIM_SCAN, RIM_SCAN)
    c, s_ = np.cos(angles)[:, None], np.sin(angles)[:, None]
    inside = plate_sd(p, c * steps[None, :], s_ * steps[None, :]) <= 0.0
    last = np.where(inside.any(axis=1), steps.size - 1 - np.argmax(inside[:, ::-1], axis=1), -1)
    lo = np.where(last >= 0, steps[np.maximum(last, 0)], 0.0)
    hi = lo + RIM_SCAN
    for _ in range(RIM_BISECT):
        mid = (lo + hi) / 2.0
        ok = plate_sd(p, c[:, 0] * mid, s_[:, 0] * mid) <= 0.0
        lo, hi = np.where(ok, mid, lo), np.where(ok, hi, mid)
    reach_at = np.where(last >= 0, lo, 0.0).reshape(RIM_BEARINGS, RIM_WINDOW.size)
    return [round(float(v), 2) for v in reach_at.min(axis=1)]


def rim_radius(rim, bearing):
    """The plate's rim (surface.json plates `rim`: radii at len(rim) bearings from east, counter clockwise) toward `bearing` (radians, an
    array or a number), eased linearly bearing to bearing as the client reads it (PlateRim.radius_toward())."""
    n = len(rim)
    pos = (np.asarray(bearing, float) % (2.0 * math.pi)) / (2.0 * math.pi / n)
    k0 = np.floor(pos).astype(int) % n
    t = pos - np.floor(pos)
    r = np.asarray(rim, float)
    return r[k0] * (1.0 - t) + r[(k0 + 1) % n] * t


def box_on_plate(rim, centre, box, margin):
    """Whether the plan box (x0, y0, x1, y1) lies on the plate of `rim` round `centre` (east, north, the box's units) `margin` inside its rim:
    its corners and the middles of its sides (RoomGround.opening_on(), the game's footing check of a way's opening)."""
    x0, y0, x1, y1 = box
    xs = np.array([x0, x1, x1, x0, (x0 + x1) / 2.0, x1, (x0 + x1) / 2.0, x0]) - centre[0]
    ys = np.array([y0, y0, y1, y1, y0, (y0 + y1) / 2.0, y1, (y0 + y1) / 2.0]) - centre[1]
    return bool(np.all(np.hypot(xs, ys) + margin <= rim_radius(rim, np.arctan2(ys, xs))))


def eased_rim(r8):
    """The rim of a plate moved onto a core box (planes_faces.box_radii(): eight radii whose linear easing stays inside the box): those eight
    eased linearly to RIM_BEARINGS, as the client eases a rim, so its curve stays inside the box. Knots at every fourth bearing are the eight."""
    turns = np.arange(RIM_BEARINGS) * (8.0 / RIM_BEARINGS)
    k, t = np.floor(turns).astype(int) % 8, turns - np.floor(turns)
    return [round(float(r8[a] + (r8[(a + 1) % 8] - r8[a]) * u), 3) for a, u in zip(k, t)]


def miniature_terraces(rooms, plate_by_id, held=(), lifted=()):
    """Each miniature's footprint is one terrace (the coordinator's decision, 2026-10-18, the user: "Miniatures are bigger problems. We draw them
    flat"): its realised rooms side by side are one plate at one level (the median of their floors), no tilt, reaching over the sides they share,
    with the land's skirt round it as round any plate. A miniature on a slope steps (terrace_steps(), ADR 0180: the user, 2026-11-30, of Bree's
    villages at the foot of Bree-hill, "Step a village on a slope"): each of its rooms stands at the land's height under it, the plate of each
    flat at its own level, reaching only over the sides it shares with a room of its level; `held` (the hand's stated rooms) keep their floors.
    A room `lifted` off its ground (miniature_levels.on_ground()) keeps its plane, as a held room keeps its floor, and has no step: the land
    does not rise to it (room_planes.write_levels(), FIX.366), and ADR 0180 steps the rooms standing on the land under them.
    Sets the plates in place (a stepped room's plate carries `step`, its level less the terrace's, for miniature_levels()); returns
    [{"rooms", "level", "steps"?}] for surface.json."""
    built = sorted((i for i, p in plate_by_id.items() if p.get("kind") == "built"), key=int)
    parent = {i: i for i in built}

    def find(a):
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a
    index = RectIndex({i: rooms[i] for i in built})
    for i in built:
        r = rooms[i]
        for j in index.near(r["cx"], r["cy"], int(math.ceil(max(r["rect"][2], r["rect"][3]))) + 1):
            if j != i and j in parent and rects_meet(r["rect"], rooms[j]["rect"]):
                a, b = find(i), find(j)
                if a != b:
                    parent[max(a, b, key=int)] = min(a, b, key=int)
    # And the rooms of one miniature, touching or not (FIX.330): the client stands a miniature at one level (LayoutLand.settle_on_land()),
    # so its terrace is one; the ruins of Fornost fell into two groups on the castle hill (12.36 and 14.20) under its one level 12.95.
    first_of = {}
    for i in built:
        space = rooms[i].get("miniature")
        if space is None:
            continue
        if space in first_of:
            a, b = find(i), find(first_of[space])
            if a != b:
                parent[max(a, b, key=int)] = min(a, b, key=int)
        else:
            first_of[space] = i
    groups = collections.defaultdict(list)
    for i in built:
        groups[find(i)].append(i)
    out = []
    land = RectIndex({i: rooms[i] for i, p in plate_by_id.items() if p.get("kind") == "blob" and p.get("cls") != "water" and i in rooms})
    for root in sorted(groups, key=int):
        members = groups[root]
        level = float(np.float16(float(np.median([rooms[m]["f"] for m in members]))))
        kept = set(lifted) & set(members)
        steps = terrace_steps(members, rooms, land, set(held) | kept, level)
        at = {m: float(np.float16(rooms[m]["f"] if steps and m in kept else level + steps.get(m, 0.0))) for m in members}
        steps = {m: v for m, v in steps.items() if m not in kept}
        for m in members:
            p = plate_by_id[m]
            p["f"] = at[m]
            rooms[m]["f"] = at[m]
            p["tilt"] = (0.0, 0.0)
            if m in steps:
                p["step"] = round(at[m] - level, 4)
            w, s, ww, hh = rooms[m]["rect"]
            grow = []
            for k, (ex, ny) in enumerate(((-1, 0), (1, 0), (0, -1), (0, 1))):
                # a member across this side (a probe a little past its middle) on this room's level: reach over it
                px = w + ww / 2.0 + ex * (ww / 2.0 + 0.05)
                py = s + hh / 2.0 + ny * (hh / 2.0 + 0.05)
                o = index.at(px, py, skip=m)
                grow.append(1.0 if o is not None and find(o["id"]) == root and abs(at[o["id"]] - at[m]) < STEP_SAME else -1.0)
            p["grow"] = tuple(grow)
            p["terrace"] = root
        row = {"rooms": sorted(members, key=int), "level": level}
        if steps:
            row["steps"] = {m: round(at[m] - level, 4) for m in sorted(members, key=int) if m in steps}
            if any(m in held for m in members):
                row["held"] = sorted((m for m in members if m in held), key=int)
        out.append(row)
    return out


## A miniature on a slope steps (ADR 0180, terrace_steps()): a village of two rooms or more in the open (no room dug or under water:
## DUG_TERRAINS); the land's rooms within SLOPE_RING cells of its rooms give the slope; their floors spread over SLOPE_LEAST, each room of the
## miniature stands at their floors' weighted mean at its middle (the nearer, the more), within their spread, centred on the terrace's own level
## (the village as a whole stays where the solve put it: only its houses spread up and down the slope), two touching rooms of it at most
## STEP_MOST apart (a way between them walked: GroundWays' stair rule allows more). A spread under SPREAD_LEAST is level land, over SPREAD_MOST a
## cliff or a mountain beside it, not a slope: one level as before. Rooms within STEP_SAME are one level: their plates reach over the side they share.
SLOPE_RING = 1
SLOPE_LEAST = 1.5
SPREAD_LEAST = 0.5
SPREAD_MOST = 6.0
STEP_MOST = 1.2
STEP_SAME = 0.05
DUG_TERRAINS = ("TUNNEL", "CAVERN", "UNDERWATER")


def terrace_steps(members, rooms, land, held, level):
    """{room: its step over `level`} for the rooms of one terrace on a slope (see SLOPE_LEAST), {} for a terrace on level land or one with no
    land's rooms round it (`land`: a RectIndex of the land's rooms, not the water's). A `held` room (a hand's statement) keeps its own floor and
    the others ease round it."""
    if len(members) < 2 or any(rooms[m].get("terrain") in DUG_TERRAINS for m in members):
        return {}
    ring = set()
    for m in members:
        r = rooms[m]
        ring.update(j for j in land.near(r["cx"], r["cy"], SLOPE_RING) if j not in members)
    ring = sorted(ring, key=int)
    if not ring:
        return {}
    floors = [float(rooms[j]["f"]) for j in ring]
    low, high = min(floors), max(floors)
    if high - low <= SLOPE_LEAST:
        return {}
    want = {}
    for m in members:
        r = rooms[m]
        if m in held:
            want[m] = float(r["f"])
            continue
        weights = [1.0 / max(math.hypot(rooms[j]["cx"] - r["cx"], rooms[j]["cy"] - r["cy"]), 0.25) ** 2 for j in ring]
        want[m] = min(max(sum(w * f for w, f in zip(weights, floors)) / sum(weights), low), high)
    free = [m for m in members if m not in held]
    spread = max(want[m] for m in free) - min(want[m] for m in free) if free else 0.0
    if not SPREAD_LEAST <= spread <= SPREAD_MOST:
        return {}
    if len(free) == len(members):
        mid = float(np.median([want[m] for m in members]))
        for m in members:
            want[m] += level - mid
    pairs = [(a, b) for k, a in enumerate(members) for b in members[k + 1:] if rects_meet(rooms[a]["rect"], rooms[b]["rect"])]
    for _ in range(64):
        moved = False
        for a, b in pairs:
            gap = want[a] - want[b]
            over = abs(gap) - STEP_MOST
            if over <= 1e-6:
                continue
            sign = 1.0 if gap > 0 else -1.0
            if a in held and b in held:
                continue
            if a in held:
                want[b] += sign * over
            elif b in held:
                want[a] -= sign * over
            else:
                want[a] -= sign * over / 2.0
                want[b] += sign * over / 2.0
            moved = True
        if not moved:
            break
    if len(free) == len(members):          # (centred again: the walk's easing moved the ends)
        mid = float(np.median([want[m] for m in members]))
        for m in members:
            want[m] += level - mid
    return {m: want[m] - level for m in members}


def plate_plane(p, dx, dy):
    return p["f"] + p["tilt"][0] * dx + p["tilt"][1] * dy


FLOOR_READ = 0.05


def centre_held(plate, box):
    """Whether the four fine points the land is read from at the plate's centre (bilinearly, as the game and the checks read it) all lie
    inside the plate's flat (its least rim radius): only then does the land at its centre read its floor. A plate narrower than the fine grid
    (a stepped terrace room of a miniature, ADR 0180) holds none of them: its centre reads its neighbours' steps."""
    fx = (plate["c"][0] - box["west"] + 0.5) * FINE - 0.5
    fy = (box["north"] + 0.5 - plate["c"][1]) * FINE - 0.5
    i0, j0 = math.floor(fx), math.floor(fy)
    reach = min(plate.get("rim") or [0.0])
    return all(math.hypot((i - fx) * UNIT, (j - fy) * UNIT) <= reach for i in (i0, i0 + 1) for j in (j0, j0 + 1))


def refloor_unheld_steps(plates, terraces, floors, read, box):
    """A stepped terrace room (`terraces`: surface.json's terraces list, its `steps`) whose centre the land cannot hold (centre_held()) takes
    the floor the land reads there (`read(c)`: the land at a plate's centre, or None off the grid), once the land is final
    (planes_faces_stage.contract()): its plate's `f`, its step in its terrace row and its room's floor (`floors`: heights.json rooms) move
    together, so the game's floor, the plate and the land agree, and a stand it carries moves with it. No other room's row is read off its
    floor (miniature_levels.off_storey_rows() reads the land under a room on another storey, and a room of water under the water): nothing
    else moves. A room the hand states (the row's `held`) keeps its floor (ADR 0180). Returns the rooms moved."""
    moved = []
    for terrace in terraces:
        steps = terrace.get("steps") or {}
        held = set(terrace.get("held") or ())
        for rid in sorted(steps, key=int):
            plate = plates.get(rid)
            if rid in held or plate is None or plate.get("kind") != "built" or centre_held(plate, box):
                continue
            value = read(plate["c"])
            if value is None or abs(value - plate["f"]) <= FLOOR_READ:
                continue
            value = round(float(value), 4)
            steps[rid] = round(float(steps[rid]) + value - float(plate["f"]), 4)
            plate["f"] = value
            row = floors.get(rid)
            if row is not None and "floor" in row:
                if "stand" in row:
                    row["stand"] = round(float(row["stand"]) + value - float(row["floor"]), 4)
                row["floor"] = value
            moved.append(rid)
    return moved
