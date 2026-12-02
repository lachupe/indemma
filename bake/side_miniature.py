"""A miniature is seated, not fenced (FEAT.216 points 3-5, batch D3; the plan: storage/packages/batch-d-plan.md, decided by Fable 2026-11-26).

A miniature is a found space the bake draws small, no cave: an IN-PLACE one (display `miniature`, no frame of the edge table: its rooms stand
on the land at found's `realised` rects, drawn smaller than their cells) or a FRAME one (a table frame of kind `miniature` or `portal`: its
rooms stand in the frame; on the land it is the model or icon on its found footprint). Its footprint is found's `footprint` (the cells it
takes on the land, storey 0), the one footprint the client's ground (LayoutLand.ground_cells(), FIX.662), the bake's land cells
(spaces.land_cells()) and the walls census (tools/place_walls_census.py --miniatures) read.

The rules, one function each, read by the side pass (bake/side_compose.py compose(), bake/side_pieces.run()) and the census alike:
  own_side()   an edge with a face that is a room of an in-place miniature is the miniature's own side: laid at the room's scale on its own
               rectangle (bake/side_small.py), never as a land body's mass on the cell's line (land_edges() drops a LINE_BODIES mark of such
               an edge): the band of rock spikes across Fornost (3952 north, MAPEDIT.615; 3973, FIX.370) was the ridge and escarpment
               bodies' sides of its rooms, laid at full size on the cell lines through its footprint. Its words, closure and a hand's line
               (bake/side_hand.py hand_of(): side_compose reads them for every room it composes, the frames' storeys too, side_frames.py)
               decide it as any room's.
  held_keys()  a land side (no face a miniature's room, laid at the land's scale) whose line touches the footprint at all (touches(): a point of
               it on a footprint cell, or the line running along the outline) lays nothing (held `miniature`): ONE OWNER PER LINE, the land meets
               the miniature as terrain, its enclosure and gates stand on its own sides. A side meeting the footprint only at a corner is not
               touching it. A line that is a room's side of ANY in-place miniature is that miniature's own side (own_side()), also where it
               stands on another miniature's footprint (two miniatures one on the other: a layout fault, the census's overlap_sides).
  touches()    the one test of a line against a footprint, read by held_keys() and the census alike (no half-on share: a line half on the
               footprint was laid by neither or both).
  on_footprint()  the share of a set of points standing on the footprint grown by a margin (touches() is built on it).
"""
from __future__ import annotations

import json
from collections import defaultdict
import os

CELL = 16.0
MINI_KINDS = ("miniature", "portal")             # the table's frame kinds that are miniatures
NATURAL_ICONS = ("", "cave", "shaft", "stair", "thicket", "waymark")     # a portal whose icons are all these is a cave's mouth, no built miniature
MARGIN = 3.0            # units: a side's line this near the footprint stands on it (the census's OFF_LINE: a side's band reaches about this far)
ALONG_SHARE = 0.5       # the share of a side's line within MARGIN of the footprint from which the side hugs its outline (touches(): a side meeting it at a corner does not)
SAMPLES = 9             # points along a side's line that on_footprint() reads
COURSE = "course"       # DoorLook.PIECE_COURSE: a field gate the place is drawn as (FIX.569)
HELD = "miniature"      # the held reason of a land side along or inside a miniature (side_pieces.bin header `held`)
BODY_MARKS = ("forest", "marsh", "ridge", "escarpment", "hand")      # coarse_bodies.LINE_BODIES: the land bodies laid on the cell's line at full size


def miniatures_of(table, found):
    """[{"id", "kind" (the frame's kind, or `land` for an in-place miniature), "display", "family", "frame" (the table's frame name, '' in place),
    "rooms" {room: (rect, scale)}, "footprint" [(x, y)], "space" (found's row)}]: the miniatures of the edge table `table` and found.json `found`
    (the parsed file). An in-place miniature's rects are found's `realised` ones (cells), a frame miniature's its frame's rows."""
    bake = found.get("bake") or {}
    spaces, realised, out = bake.get("spaces") or {}, bake.get("realised") or {}, []
    for sid, sp in sorted(spaces.items()):
        frame = (table.get("frames") or {}).get(sid)
        icons = {str(p.get("icon") or "") for p in sp.get("portals") or () if isinstance(p, dict)}
        if sp.get("family") == "cave" or frame is not None and frame.get("kind") == "portal" and icons <= set(NATURAL_ICONS):
            continue                              # a cave (its rooms are rock, not a building's) or a portal that is only a cave's mouth
        if frame is not None and frame.get("kind") in MINI_KINDS:
            rooms = {rid: (row[:4], float(row[6]) if len(row) > 6 else 1.0) for rid, row in frame["rooms"].items()}
            kind = frame["kind"]
        elif frame is None and sp.get("display") == "miniature" and any(r in realised for r in sp.get("rooms") or ()):
            drawn = table.get("world") or {}
            rooms = {rid: (realised[rid][:4], scale_of_row(drawn.get(rid) or realised[rid])) for rid in sp["rooms"] if rid in realised}
            kind = "land"
        else:
            continue
        foot = sorted({(int(c[0]), int(c[1])) for c in sp.get("footprint") or () if len(c) < 3 or int(c[2]) == 0})
        out.append({"id": sid, "kind": kind, "display": sp.get("display", ""), "family": sp.get("family", ""), "frame": sid if frame is not None else "",
                    "rooms": rooms, "footprint": foot, "space": sp})
    return out


def scale_of_row(row):
    """The scale a room is drawn at from its row [west, south, width, height, storey(, scale)] (the edge table's `world`, found's `realised`):
    its sixth column, else the square root of its area (side_small.scales_of()'s rule), at most 1."""
    import math
    return min(1.0, float(row[5]) if len(row) > 5 else math.sqrt(float(row[2]) * float(row[3])))


def read_found(overlays_dir):
    """found.json of `overlays_dir`, parsed ({} without it)."""
    path = os.path.join(overlays_dir, "found.json")
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        return json.load(handle)


def load(world, table, overlays_dir, found=None):
    """Reads the miniatures into the side pass's `world`: world["mini_cells"] {cell: space id} (every miniature's footprint) and
    world["mini_rooms"] {room: space id} (the rooms of the in-place ones, which stand on the land)."""
    minis = miniatures_of(table, read_found(overlays_dir) if found is None else found)
    world["mini_cells"] = {c: m["id"] for m in minis for c in m["footprint"]}
    world["mini_rooms"] = {r: m["id"] for m in minis if m["kind"] == "land" for r in m["rooms"]}
    world["mini_storeys"] = storeys_of(table, read_found(overlays_dir) if found is None else found)
    return world


LEVEL_HEIGHT = 4.6      # Grid.LEVEL_HEIGHT: a storey, at the room's scale
OPEN_FAMILY = "perch"   # an open space (MapLayout.in_open_space()): its rooms stand off each other's level on the land, all on one storey
STEP_CLEAN = 0.15       # a lift off the entrance's within this share of a storey of a whole storey is that storey; else unknown


def storeys_of(table, found):
    """{room: (space, storey)} of the rooms of the miniatures realised into the world (found.json's `levels`: their lift off the space's
    ground; not an open space's, OPEN_FAMILY, whose lifts are the land's), the storey off the entrance's (the room the front portal leads to): -1 a cellar, 1 a loft (MapLayout's lifted.subs, which
    Storeys.drawn_with() reads). A lift not a whole storey at the room's scale (a perch's hill, an open space's step) is no storey: left out.
    On the map of 2026-11-28 it agrees with the game's subs for every room it gives."""
    bake = found.get("bake") or {}
    levels, spaces, realised = bake.get("levels") or {}, bake.get("spaces") or {}, bake.get("realised") or {}
    drawn = table.get("world") or {}
    front = {sid: next((str(p.get("to") or "") for p in sp.get("portals") or () if isinstance(p, dict) and p.get("front")), "")
             for sid, sp in spaces.items() if isinstance(sp, dict)}
    out = {}
    for rid, lv in levels.items():
        if not isinstance(lv, dict):
            continue
        sid = str(lv.get("space") or "")
        if (spaces.get(sid) or {}).get("family") == OPEN_FAMILY:
            continue
        entrance = levels.get(front.get(sid, ""))
        row = drawn.get(rid) or realised.get(rid)
        if not isinstance(entrance, dict) or not row:
            continue
        step = (float(lv.get("offset", 0.0)) - float(entrance.get("offset", 0.0))) / (LEVEL_HEIGHT * scale_of_row(row))
        if abs(step - round(step)) <= STEP_CLEAN:
            out[rid] = (sid, int(round(step)))
    return out


def drawn_with(storeys, room, body):
    """Whether room `room` is drawn with the body in room `body` as far as their miniature's storeys go (side_checks.storey_drawn(),
    Storeys.drawn_with()): rooms of two miniatures, or of none, or a storey not known (storeys_of()), are."""
    from bake import side_checks as chk
    a, b = storeys.get(room), storeys.get(body)
    if a is None or b is None or a[0] != b[0]:
        return True
    return chk.storey_drawn(b[1], a[1])


def faces(e):
    """The rooms of edge `e`: its faces, else its key's."""
    if "a" in e:
        return [r for r in (e.get("a"), e.get("b")) if r]
    return [h.split(":")[0] for h in str(e.get("key") or "").split("|") if ":" in h]


def own_side(world, e):
    """The in-place miniature whose own side edge `e` is (a face is one of its rooms), else ''."""
    rooms = world.get("mini_rooms") or {}
    return next((rooms[r] for r in faces(e) if r in rooms), "")


def land_edges(world, edges):
    """The side pass's edges of the land as the miniatures' own sides read them, every reader's one path (side_compose.compose(),
    side_pieces.run() and their verify):
    - no land body's mark (BODY_MARKS) on a miniature's own side (own_side()): such a side is composed and laid as the room's own, at its
      scale on its rectangle. The edge table keeps the mark; every reader of the side pass's edges sees it dropped;
    - the rest of an in-place miniature room's side past the stretches its ways share, as the room's own wall: side_frames.rests(), the
      frames' one rest maker (FIX.417), keyed "rest:<side>/<room>#i" (FIX.663: white-square 2463 east's 20 units and road-to-the-hill
      2433 south's last 5 carried nothing beside their doors, the land pass having no rests). Laid once: a rest already among `edges` stays."""
    if not world.get("mini_rooms"):
        return edges
    out = []
    for e in edges:
        if str(e.get("coarse") or "").split(":")[0] in BODY_MARKS and own_side(world, e):
            e = {k: v for k, v in e.items() if k not in ("coarse", "coarse_why")}
        out.append(e)
    return out + rests_of(world, out)


def rests_of(world, edges):
    """The rests (side_frames.rests()) of the in-place miniatures' rooms drawn on their own rectangles, each deck of them, not on a city's side."""
    from bake import side_frames          # side_frames reads side_compose, which reads this module
    from bake import side_city
    from bake import coarse_bodies as cb
    rooms = world.get("rooms") or {}
    here = {r: rooms[r] for r in world.get("mini_rooms") or {} if r in rooms and "rect" in rooms[r]}
    if not here:
        return []
    seen = {e["key"] for e in edges}
    mine = [e for e in edges if any(r in here for r in faces(e))]
    city = frozenset(side_city.own_keys(world, edges))
    rects = {r: room["rect"] for r, room in here.items()}
    made = [rest for deck in sorted({int(room.get("deck", 0)) for room in here.values()}) for rest in side_frames.rests(here, rects, mine, deck, city)]
    if not made:
        return []
    # rests() reads the stretches of its rooms' own edges; on the land a line also carries edges of rooms that are not the miniature's (a
    # land room's lone face, another miniature's): their stretch is theirs, the rest stops short of it (14427 east: a twin of such an edge,
    # held and unseen, T0).
    taken = defaultdict(list)          # (fixed coordinate index, value, level) -> [(lo, hi)]
    lines = {(1 if r["dir_a"] in ("north", "south") else 0, round(r["stretch"][0][1 if r["dir_a"] in ("north", "south") else 0], 4)) for r in made}
    for e in edges:
        if e.get("dir_a") not in cb.SIDES or e.get("a") not in rooms or any(r in here for r in faces(e)):
            continue
        st = cb.stretch_of(rooms, e)
        if st is None:
            continue
        (p, q), k = st, 1 if e["dir_a"] in ("north", "south") else 0
        if (k, round(p[k], 4)) in lines:
            taken[(k, round(p[k], 4), cb.level_of(rooms, e))].append((p[1 - k], q[1 - k]))
    out = []
    for rest in made:
        k = 1 if rest["dir_a"] in ("north", "south") else 0
        (p, q) = sorted(tuple(c) for c in rest["stretch"])
        left = [(p[1 - k], q[1 - k])]
        for lo, hi in taken.get((k, round(p[k], 4), cb.level_of(rooms, rest)), ()):
            left = [part for a, b in left for part in ((a, min(b, lo)), (max(a, hi), b)) if part[1] - part[0] > side_frames.REST_LEAST]
        for i, (lo, hi) in enumerate(left):
            st = [[lo, p[1]], [hi, p[1]]] if k == 1 else [[p[0], lo], [p[0], hi]]
            one = dict(rest, stretch=st, key=rest["key"] if len(left) == 1 and (lo, hi) == (p[1 - k], q[1 - k]) else "%s.%d" % (rest["key"], i))
            if one["key"] not in seen:
                seen.add(one["key"])
                out.append(one)
    return out


def on_footprint(cells, points, margin):
    """The share of `points` [(x, y)] in world units standing on the footprint `cells` {(x, y)} grown by `margin` units."""
    if not points or not cells:
        return 0.0
    n = 0
    for x, y in points:
        cx, cy = int(round(x / CELL)), int(round(y / CELL))
        for i in (cx - 1, cx, cx + 1):
            for j in (cy - 1, cy, cy + 1):
                if (i, j) in cells and abs(x - i * CELL) <= CELL / 2 + margin and abs(y - j * CELL) <= CELL / 2 + margin:
                    n += 1
                    break
            else:
                continue
            break
    return n / float(len(points))


def line_points(p, q, n=SAMPLES):
    """`n` points along the lattice stretch (p, q) (coarse_bodies.stretch_of()), in world units (a lattice corner c at c * CELL - CELL / 2)."""
    (x0, y0), (x1, y1) = p, q
    return [((x0 + (x1 - x0) * (i + 0.5) / n) * CELL - CELL / 2, (y0 + (y1 - y0) * (i + 0.5) / n) * CELL - CELL / 2) for i in range(n)]


HELD_KINDS = ("closed", "void", "opening", "drawn", "open")       # the edge kinds a side pass lays something on


def touches(cells, points):
    """Whether a line, given as its sampled `points` [(x, y)] in world units, touches the footprint `cells` {(x, y)}: any point of it on a footprint
    cell itself (it crosses or lies in the footprint, or on its outline), or ALONG_SHARE of them within MARGIN of the footprint (it hugs its
    outline a little off). A line meeting the footprint at a corner only (its first points within MARGIN of the corner) touches nothing.
    The one test of ownership of a line against a miniature: the side pass holds the land's side by it (held_keys()), the census counts by it."""
    return (on_footprint(cells, points, 0.0) > 0.0) or on_footprint(cells, points, MARGIN) >= ALONG_SHARE


def held_keys(world, edges):
    """{edge key: space id} of the land's sides along or inside a miniature (the module's words): an edge with no face a miniature's room whose line
    (coarse_bodies.stretch_of(), a smaller room's own rectangle's too) touches the footprint at all (touches()): a closed
    side, or a way between two rooms of the land there (the miniature's own sides frame its gates). side_pieces.run() keeps a building's own
    kit wall and a tree room's canopy (kept())."""
    from bake import coarse_bodies as cb
    cells = world.get("mini_cells") or {}
    if not cells:
        return {}
    rooms, out = world["rooms"], {}
    for e in edges:
        if e.get("kind") not in HELD_KINDS or e.get("dir_a") not in cb.SIDES or own_side(world, e) or course_gate(e):
            continue
        if any(r not in rooms for r in faces(e)):
            continue
        st = cb.stretch_of(rooms, e)
        if st is None:
            continue
        pts = line_points(*st)
        if touches(cells, pts):
            hits = [cells.get((int(round(x / CELL)), int(round(y / CELL)))) for x, y in pts]
            out[e["key"]] = next((h for h in hits if h), next(iter(cells.values())))
    return out


def course_gate(e):
    """Whether way `e` is a gate of the land's course (its portal's piece DoorLook.PIECE_COURSE, FIX.569): its hedge or fence and the gate in
    it are the land's side, laid by the side pass, never held for the miniature behind (Birch Gate 10332 east stood with nothing at all)."""
    return (e.get("portal") or {}).get("piece") == COURSE


def kept(rec):
    """Whether a held side's composed record `rec` stands all the same: a building's own kit wall (side_kits.KIT) or a tree room's canopy, never the
    land's (as the interface beside a city keeps them, side_pieces.run())."""
    from bake import side_canopy as cn, side_kits as sk
    return rec.get("blocker") in (sk.KIT, cn.CANOPY)


def held(result, key):
    """Whether side_pieces.run()'s `result` holds side `key` for a miniature: the stage's decision, which its verify (T7, T8) and the census read."""
    return (result.get("held") or {}).get(key) == HELD
