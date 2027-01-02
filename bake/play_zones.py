#!/usr/bin/env python3
"""The play scale and play zone per room (FEAT.268): where a room is so large against its people that they are drawn small, the
scale s they are drawn at (SMALLEST..1) and the outline on the room's floor they stand inside. Written by the bake as
play_zones.json (one writer: this module, at the start of world_bake.py's planes stage, beside the sites); the game only reads it
(src/runtime/map/play_zone.gd). A room with no record keeps scale 1 and FEAT.303's active area: nothing changes.

Every place is in the ROOM'S OWN FRAME, never the world's: x east and z south of the room's middle, in room units of one cell
(16 across, as ActiveArea), so a room moved, a cavern lowered a storey or a frame changed keeps its zone. Rows are keyed by room id.

The sources, in order; the first that names a room wins (the others' rows for it are listed under `shadowed`):
  1. hand    data/overlays/play_zones_hand.json `play_zones` (read through bake/inputs/hand_layers.py), one row per place or room group:
             {id, place, scale, zone?, dressing?, rooms: {portable key: {zone?, scale?, dressing?, note?}}, reason, author, made}. A
             room's own zone, scale or dressing overrides the row's. A zone is one of
               {"disc": {"at": [x, z], "radius": r}}           radius default DISC_RADIUS * scale (FEAT.303's disc at the figure's size)
               {"rect": {"at": [x, z], "size": [w, d], "turn": degrees}}
               {"polygon": [[x, z], ...]}                     a simple outline, either winding
             Any other key in a row, a room or a zone stops the bake. A tower room's zone is a stated point in its own frame (the towers have no model yet: repoint the row when they come).
  2. cave    the cave shell's hook (FEAT.212, bake/cave_shell/): OUT/play_zones_cave.json, written by the cave step into the same
             bake folder BEFORE this one runs: {"rooms": {room id: {"scale": s, "zone": ZONE, "stand": [x, z]?, "why": text}}}, ZONE
             any of the forms above or a floor mask {"mask": {"origin": [x, z], "cell": units, "rows": ["0110", ...]}} (row 0 the
             northmost, a "1" a cell of standing floor), traced to its outline (mask_outline(): the largest piece). cave_row() makes
             and checks one such entry from the hollow's numbers. The release runs it: cave_shell.in_bake() writes the file, then this again.
  3. none    no record: scale 1, today's active area.

The record, per room id: {"scale": s, "zone": [[x, z], ...] (one winding, area2() > 0), "stand": [x, z]
(inside the zone: where the figure stands and the ways to the exits start), "dressing": one of DRESSINGS, "source": "hand"|"cave",
"row": the row's id}. The dressing (the user, 2026-11-24): "scaled", the room's human-sized dressing (props, furniture, clutter, the
terrain and feature dressing) laid as a full-size room and drawn at s about the stand point, a prop on a wall at s against its own
wall (the game's ZoneDressing); "none", no dressing at all, the place's model is the room (Durin's Bridge: "this is the room, this is
the bridge"). The floor, the sides, the ways, doors, the shell rock and the landmark and gem models stay full size either way.
Checks (fault() refuses the bake on a hand row; a cave row is dropped and listed under `refused`): s in [SMALLEST, 1]; the outline
simple with an area, inside the room (|x|, |z| <= HALF); the stand point inside it; room for one figure round it (FIGURE_ROOM * s).
No fight rule follows from it: narrowness is shown, not enforced; the ways to the exits stay (ActiveArea), so every exit is reached.

    python3 -m bake.play_zones --out=DIR      write DIR/play_zones.json (tools/preview_bake.sh --steps=play)
"""
from __future__ import annotations

import argparse
import json
import math
import os

from bake.shared import keys
from bake.inputs import hand_layers

KIND = "play_zone_room"         # the rooms with a play zone as pieces, {room id: its source}, for the steps after 7k
FILE = "play_zones.json"
CAVE_FILE = "play_zones_cave.json"
BY = "play_zones"
SMALLEST = 0.3                  # the user, 2026-11-13: the smallest figure scale
HALF = 8.0                      # half a room of one cell (Grid.SIZE 16)
DISC_RADIUS = 4.0               # ActiveArea.RADIUS: the outdoor disc at full size
DISC_SIDES = 24
FIGURE_ROOM = 0.35              # the floor one figure keeps round its feet at full size
SOURCES = ("hand", "cave")
DRESSINGS = ("scaled", "none")  # the first the default
FILE_KEYS = ("schema", "_comment", "play_zones", "open_floors")
ROW_KEYS = ("id", "place", "scale", "zone", "dressing", "rooms", "reason", "author", "made")
ROOM_KEYS = ("zone", "scale", "dressing", "stand", "note")
ZONE_KEYS = {"disc": ("at", "radius"), "rect": ("at", "size", "turn")}


def refuse_unknown(where, given, known):
    """Stops the bake on a key of a hand row nothing reads: what it says would otherwise be lost without a word."""
    unknown = sorted(set(given) - set(known))
    if unknown:
        raise hand_layers.HandLayerError("%s: unknown key %s (known: %s)" % (where, ", ".join(map(repr, unknown)), ", ".join(known)))


def hand_rows(name, hand=None):
    """The rows of the list `name` in the hand's file (`hand`, else the shipped one); a key at its top that is none of FILE_KEYS stops the bake."""
    held = hand_layers.read(hand or "play_zones")
    refuse_unknown("hand layer %s" % os.path.basename(hand_layers.path_of("play_zones") if hand in (None, "play_zones") else hand), held, FILE_KEYS)
    return list(held.get(name) or ())


def _known_zone(where, zone):
    """Stops the bake on a hand zone that is not exactly one of the forms of the module's head, with keys something reads."""
    forms = (*ZONE_KEYS, "polygon")
    refuse_unknown(where, zone, forms)
    if len(zone) != 1:
        raise hand_layers.HandLayerError("%s: says %s, a zone is one of %s" % (where, ", ".join(sorted(zone)) or "nothing", ", ".join(forms)))
    for form, said in zone.items():
        if not isinstance(said, dict if form in ZONE_KEYS else list):
            raise hand_layers.HandLayerError("%s: %s says %r" % (where, form, said))
        if form in ZONE_KEYS:
            refuse_unknown("%s: %s" % (where, form), said, ZONE_KEYS[form])


def _points(raw):
    return [(float(p[0]), float(p[1])) for p in raw]


def area2(points):
    """Twice the signed area of an outline (x east, z south): positive is counter-clockwise seen from above."""
    return sum(a[1] * b[0] - a[0] * b[1] for a, b in zip(points, points[1:] + points[:1]))


def _crosses(a, b, c, d):
    def side(p, q, r):
        return (q[0] - p[0]) * (r[1] - p[1]) - (q[1] - p[1]) * (r[0] - p[0])
    return side(a, b, c) * side(a, b, d) < 0 and side(c, d, a) * side(c, d, b) < 0


def simple(points):
    """Whether no two edges of an outline that do not share a corner cross."""
    edges = list(zip(points, points[1:] + points[:1]))
    for i, (a, b) in enumerate(edges):
        for j in range(i + 2, len(edges)):
            if i == 0 and j == len(edges) - 1:
                continue
            if _crosses(a, b, *edges[j]):
                return False
    return True


def inside(points, at):
    """Whether `at` lies inside the outline (even-odd)."""
    x, z, hit = at[0], at[1], False
    for (ax, az), (bx, bz) in zip(points, points[1:] + points[:1]):
        if (az > z) != (bz > z) and x < ax + (z - az) * (bx - ax) / (bz - az):
            hit = not hit
    return hit


def edge_distance(points, at):
    best = math.inf
    for (ax, az), (bx, bz) in zip(points, points[1:] + points[:1]):
        dx, dz = bx - ax, bz - az
        t = max(0.0, min(1.0, ((at[0] - ax) * dx + (at[1] - az) * dz) / max(dx * dx + dz * dz, 1e-12)))
        best = min(best, math.hypot(at[0] - ax - t * dx, at[1] - az - t * dz))
    return best


def mask_outline(mask):
    """The outline of a floor mask's largest piece: the boundary of its "1" cells, traced corner to corner."""
    rows, cell = mask["rows"], float(mask.get("cell", 1.0))
    ox, oz = (float(v) for v in mask.get("origin", (0.0, 0.0)))
    filled = {(i, j) for j, row in enumerate(rows) for i, ch in enumerate(row) if ch == "1"}
    nexts = {}
    for i, j in filled:     # each cell's edges that face an empty cell, wound so the floor lies on the left seen from above
        for (di, dj), a, b in (((0, -1), (i, j), (i + 1, j)), ((1, 0), (i + 1, j), (i + 1, j + 1)),
                               ((0, 1), (i + 1, j + 1), (i, j + 1)), ((-1, 0), (i, j + 1), (i, j))):
            if (i + di, j + dj) not in filled:
                nexts.setdefault(a, []).append(b)
    loops = []
    while nexts:
        start = next(iter(nexts))
        loop, at = [start], start
        while True:
            b = nexts[at].pop()
            if not nexts[at]:
                del nexts[at]
            if b == start:
                break
            loop.append(b)
            at = b
        loops.append(loop)
    if not loops:
        return []
    best = max(loops, key=lambda lp: abs(area2(lp)))
    kept = [p for k, p in enumerate(best) if not _straight(best[k - 1], p, best[(k + 1) % len(best)])]
    return [(ox + i * cell, oz + j * cell) for i, j in kept]


def _straight(a, b, c):
    return (b[0] - a[0]) * (c[1] - b[1]) == (b[1] - a[1]) * (c[0] - b[0])


def outline(zone, scale):
    """A zone (the forms of the module's head) as its outline, counter-clockwise, and its own stand point (its middle, or None)."""
    if "disc" in zone:
        x, z = _points([zone["disc"]["at"]])[0]
        r = float(zone["disc"].get("radius", DISC_RADIUS * scale))
        pts = [(x + r * math.cos(t), z - r * math.sin(t)) for t in (2 * math.pi * k / DISC_SIDES for k in range(DISC_SIDES))]
        at = (x, z)
    elif "rect" in zone:
        x, z = _points([zone["rect"]["at"]])[0]
        w, d = (float(v) * 0.5 for v in zone["rect"]["size"])
        turn = math.radians(float(zone["rect"].get("turn", 0.0)))
        c, s = math.cos(turn), math.sin(turn)
        pts = [(x + px * c - pz * s, z + px * s + pz * c) for px, pz in ((-w, -d), (w, -d), (w, d), (-w, d))]
        at = (x, z)
    elif "polygon" in zone:
        pts, at = _points(zone["polygon"]), None
    elif "mask" in zone:
        pts, at = mask_outline(zone["mask"]), None
    else:
        raise ValueError("a zone is a disc, a rect, a polygon or a mask, not %s" % sorted(zone))
    if area2(pts) < 0:
        pts.reverse()
    return pts, at


def centroid(points):
    a = area2(points)
    if abs(a) < 1e-9:
        return (sum(p[0] for p in points) / len(points), sum(p[1] for p in points) / len(points))
    cx = sum((p[0] + q[0]) * (p[1] * q[0] - p[0] * q[1]) for p, q in zip(points, points[1:] + points[:1])) / (3 * a)
    cz = sum((p[1] + q[1]) * (p[1] * q[0] - p[0] * q[1]) for p, q in zip(points, points[1:] + points[:1])) / (3 * a)
    return (cx, cz)


def record(scale, zone, stand=None, source="hand", row="", dressing=DRESSINGS[0], half=None):
    """One room's record from a scale and a zone (and a stand point, else the zone's own middle) and how its dressing is drawn."""
    pts, at = outline(zone, float(scale))
    if stand is not None:
        at = _points([stand])[0]
    elif at is None or not inside(pts, at):
        at = centroid(pts)
    out = {"scale": round(float(scale), 4), "zone": [[round(x, 4), round(z, 4)] for x, z in pts],
           "stand": [round(at[0], 4), round(at[1], 4)], "dressing": dressing, "source": source, "row": row}
    if half is not None:      # a room grown past one cell (tools/cavern_space.py): its half width and depth, which the zone may fill
        out["half"] = [float(half[0]), float(half[1])]
    return out


def outline_fault(pts, half):
    """Why an outline cannot be a zone in a room of that half width and depth, or ""."""
    if len(pts) < 3 or abs(area2(pts)) < 1e-6:
        return "the zone has no area"
    if not simple(pts):
        return "the zone's outline crosses itself"
    hx, hz = half
    if any(abs(x) > hx + 1e-6 or abs(z) > hz + 1e-6 for x, z in pts):
        return "the zone reaches out of the room (|x| > %.0f or |z| > %.0f)" % (hx, hz)
    return ""


def fault(rec):
    """Why a room's record cannot stand, or "" (the checks of the module's head)."""
    s, pts, at = rec["scale"], _points(rec["zone"]), tuple(rec["stand"])
    if not SMALLEST - 1e-9 <= s <= 1.0:
        return "scale %.3f outside %.1f..1" % (s, SMALLEST)
    if rec.get("dressing", DRESSINGS[0]) not in DRESSINGS:
        return "dressing %r is none of %s" % (rec.get("dressing"), ", ".join(DRESSINGS))
    why = outline_fault(pts, rec.get("half") or (HALF, HALF))
    if why:
        return why
    if not inside(pts, at):
        return "the stand point %s is outside the zone" % (list(at),)
    if edge_distance(pts, at) < FIGURE_ROOM * s - 1e-6:
        return "no room for a figure round the stand point (%.2f < %.2f)" % (edge_distance(pts, at), FIGURE_ROOM * s)
    return ""


def hand_records(rows):
    """{portable room key: record} from the hand's rows; a row without provenance or a room's record that fails stops the bake."""
    out = {}
    for row in rows:
        ident = row["id"]
        refuse_unknown("play zone %s" % ident, row, ROW_KEYS)
        if "zone" in row:
            _known_zone("play zone %s: zone" % ident, row["zone"])
        if not hand_layers.provenance_ok(row):
            raise hand_layers.HandLayerError("play zone %s: no reason, author or made" % ident)
        for room, own in hand_layers.room_rows(ident, row.get("rooms") or {}).items():
            own = own or {}
            where = "play zone %s: room %s" % (ident, room)
            refuse_unknown(where, own, ROOM_KEYS)
            if "zone" in own:
                _known_zone(where + ": zone", own["zone"])
            zone = own.get("zone") or row.get("zone")
            if zone is None:
                raise hand_layers.HandLayerError("play zone %s: room %s has no zone (nor the row)" % (ident, room))
            rec = record(own.get("scale", row["scale"]), zone, own.get("stand"), "hand", ident,
                         own.get("dressing", row.get("dressing", DRESSINGS[0])))
            why = fault(rec)
            if why:
                raise hand_layers.HandLayerError("play zone %s: room %s: %s" % (ident, room, why))
            if str(room) in out:
                raise hand_layers.HandLayerError("play zone %s: room %s is in row %s too" % (ident, room, out[str(room)]["row"]))
            out[str(room)] = rec
    return out


def cave_row(scale, zone, stand=None, why="", half=None):
    """The cave shell's entry for one room (the hook): its scale from the hollow, its zone (any form, a mask best) and stand point, and
    for a room grown past one cell (tools/cavern_space.py) its half width and depth in units, which the zone may fill."""
    entry = {"scale": round(float(scale), 4), "zone": zone, "why": why}
    if half is not None and tuple(half) != (HALF, HALF):
        entry["half"] = [float(half[0]), float(half[1])]
    if stand is not None:
        entry["stand"] = [float(stand[0]), float(stand[1])]
    return entry


def cave_records(out_dir):
    """{room id: record} from the cave step's file in the bake folder, and the refused [{room, why}]; nothing without the file."""
    try:
        with open(os.path.join(out_dir, CAVE_FILE), encoding="utf-8") as handle:
            rooms = json.load(handle).get("rooms") or {}
    except FileNotFoundError:
        return {}, []
    kept, refused = {}, []
    for room, entry in rooms.items():
        try:
            rec = record(entry["scale"], entry["zone"], entry.get("stand"), "cave", "cave_shell", entry.get("dressing", DRESSINGS[0]), entry.get("half"))
            why = fault(rec)
        except (KeyError, ValueError, TypeError, ZeroDivisionError) as error:
            why = "unreadable: %s" % error
        if why:
            refused.append({"room": str(room), "why": why})
        else:
            kept[str(room)] = rec
    return kept, refused


def _open_floor_rooms(rows, resolve):
    """Room ids bound by the hand's `open_floors` rows; only generated cave play zones yield to them."""
    out = set()
    for row in rows or ():
        ident = row["id"]
        for key in hand_layers.room_rows(ident, row.get("rooms") or {}):
            room = resolve(key)
            if room is not None:
                out.add(str(room))
    return out


def build(hand_rows, out_dir=None, *, resolve, open_floor_rows=()):
    """The document: each source's rooms, the first source that names a room winning (SOURCES' order).
    Generated cave rows yield to hand `open_floors` (listed under `shadowed` as by `open_floor`); hand play zones do not,
    so a hand play zone / hand open floor conflict still stops step 8p."""
    hand = {}
    cave, refused = cave_records(out_dir) if out_dir else ({}, [])
    for key, rec in hand_records(hand_rows).items():
        room = resolve(key)
        if room is None:
            refused.append({"room": key, "why": "hand room key does not bind to this map"})
        elif str(room) in hand:
            raise hand_layers.HandLayerError("play zone %s: room %s is in row %s too" % (rec["row"], key, hand[str(room)]["row"]))
        else:
            hand[str(room)] = rec
    opened = _open_floor_rooms(open_floor_rows, resolve)
    layers = {"hand": hand, "cave": cave}
    rooms, shadowed = {}, []
    for source in SOURCES:
        for room, rec in sorted(layers[source].items(), key=lambda kv: int(kv[0]) if kv[0].isdigit() else kv[0]):
            if room in rooms:
                shadowed.append({"room": room, "source": source, "by": rooms[room]["source"]})
            elif source == "cave" and room in opened:
                shadowed.append({"room": room, "source": source, "by": "open_floor"})
            else:
                rooms[room] = rec
    return {"schema": 1, "tool": "bake/play_zones.py", "rooms": rooms, "shadowed": shadowed, "refused": refused,
            "census": {source: len(layers[source]) for source in SOURCES}}


def write(out, say=print, hand=None, map_path=None):
    """OUT/play_zones.json from the hand layer (`hand`, a file, else the shipped one) and OUT's cave file."""
    rows = hand_rows("play_zones", hand)
    open_rows = hand_rows("open_floors", hand)
    own = bool(hand and hand != "play_zones" and os.path.realpath(hand) != os.path.realpath(hand_layers.path_of("play_zones")))
    document = build(rows, out, resolve=keys.map_resolver(map_path, own=own), open_floor_rows=open_rows)
    with open(os.path.join(out, FILE), "w", encoding="utf-8") as handle:
        json.dump(document, handle, ensure_ascii=False, separators=(",", ":"))
        handle.write("\n")
    say("  play zones: %d rooms (%s); %d shadowed, %d rows refused" % (
        len(document["rooms"]), ", ".join("%s %d" % kv for kv in document["census"].items()), len(document["shadowed"]),
        len(document["refused"])))
    return document


def put(store_path, document):
    """The rooms of `document` as pieces of KIND, one a room; a room that lost its zone loses its piece."""
    from bake.shared.store import Store
    store = Store(store_path)
    try:
        with store.tx() as tx:
            for room, rec in document["rooms"].items():
                tx.put(KIND, room, rec["source"], BY)
            for room in tx.keys(KIND):
                if room not in document["rooms"]:
                    tx.remove(KIND, room, BY)
    finally:
        store.close()


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--out", required=True, help="the bake folder")
    p.add_argument("--hand", help="another hand layer (a test's)")
    p.add_argument("--map", help="the map the hand layer names")
    a = p.parse_args(argv)
    write(a.out, hand=a.hand, map_path=a.map)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
