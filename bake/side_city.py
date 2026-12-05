"""Which sides a city draws itself (borders design, the user 2026-11-05): the walls, gates and entrances of a city are on its icon or miniature,
so the side pieces leave them alone and list them in the file's header as drawn by someone else (`city`).

An edge touches a city when a room it borders is a CITY room (a map room of the CITY sector, on the land or a plate), or is a room of a settlement
or fortress landmark; and so does every edge of a town_wall chain that has such an edge (the chain is one wall): city_keys(). Of those, the city
keeps only its walls, gates and entrances (own_keys(), FEAT.67 S4b B6 and S4c C5, the user 2026-11-09: "in general all sides are decided and drawn
in bake"); every other side of a city (a hedge or a row of rocks between two of its rooms, a hall's, a kitchen's, a house's wall and the doorways
through them, an open street's side facing nothing or the open land, a stated hedge, fence or low garden wall) is the bake's.
"""
from __future__ import annotations

import json
import math

from bake.grid import CELL_UNITS as CELL  # noqa: E402  (FIX.800: the one home)
CITY_TERRAIN = "CITY"
CITY_LANDMARKS = ("settlement", "fortress")
TOWN_ICONS = ("town", "village")          # a miniature drawn on the land (heights doors list): the cells it stands on are the city's footprint
MARGIN = 17.0                             # units: a side within this of the footprint is the city's too (one room: the walls close the city, no bush beside them; the user, 2026-11-05)


def city_rooms(world):
    """The ids of the rooms a city holds: CITY sector rooms (land and plates) and the rooms of settlement and fortress landmarks. A frame's storey
    world (bake/side_frames.py storey_world()) has no landmarks: it carries the frames' answer as world["city_rooms"] (S4c C5)."""
    if world.get("city_rooms") is not None:
        return set(world["city_rooms"])
    rooms = {rid for rid, r in dict(world.get("plates") or {}, **world["rooms"]).items() if r.get("terrain") == CITY_TERRAIN}
    for lm in world.get("landmarks") or ():
        if lm.get("kind") in CITY_LANDMARKS:
            rooms.update(str(r) for r in lm.get("rooms", ()))
    return rooms


def city_keys(world, edges):
    """The keys of the edges a city draws: a room of the edge is a city room, or the edge's town_wall chain has one such edge."""
    rooms = city_rooms(world)
    hit = {e["key"] for e in edges if e.get("a") in rooms or e.get("b") in rooms}
    chains = {str(e.get("coarse")) for e in edges if e["key"] in hit and str(e.get("coarse") or "").startswith("town_wall")}
    return hit | {e["key"] for e in edges if str(e.get("coarse") or "") in chains}


def roofed_rooms(edges):
    """The rooms with a face under a roof: the edge bake's kit facts (KitFace.of(): `roofed`) of any face of theirs."""
    out = set()
    for e in edges:
        for room, facts in ((e.get("a"), e.get("kit_a")), (e.get("b"), e.get("kit_b"))):
            if room and isinstance(facts, dict) and facts.get("roofed"):
                out.add(room)
    return out


SIDE_STEP = {"north": (0, 1), "south": (0, -1), "east": (1, 0), "west": (-1, 0)}
GATE_WAYS = ("door", "gate", "gateway")   # a way through the town's edge the city keeps as its gate (a door's closure too); an arch, gap or ford is the bake's


def own_keys(world, edges):
    """The keys of the edges the city itself draws: ONLY its walls, gates and entrances (FEAT.67 S4c C5; the user 2026-11-09: "in general all
    sides are decided and drawn in bake"). Of city_keys():
      - a wall: every edge of a town_wall chain (the town's wall on the land, its gates in it), and a CITY room's side on its town's edge where its
        area states the edge is a town wall (world["town_edge"], town_edges(): Tharbad's);
      - an entrance: a way between the world's land and a frame (entrance_between(); world["frame_of"] {room: frame}, the edge table's
        frames_of()), or a way out to a room the table does not hold (an exit with no room across); a way between two local frames (a cellar
        and the dungeon behind it, Tharbad 11492:east|11696:west; the White Ship's gangway 1708 to the quays) is no city entrance: the bake's;
      - a gate: a door, gate or gateway in the town's outer edge (outer_faces(): Bree's wooden gate 117094 west); a way through a stated town wall.
    Every other side touching a city is the bake's, laid as anywhere else: a side between two city rooms, a hall's walls, a side towards a built
    room, an open street's side facing nothing or the open land (the land's course or the kit's wall), and a town edge regions.json states a
    hedge, fence or low garden wall (Bree's hedge, the Shire's fences, Rivendell's and Valinor's low walls: the bake's hedgerow, fence or low
    wall, with field-gate posts where a way crosses it).
    A frame's storey (bake/side_frames.py) holds only its own rooms: its answer is kept only where the land pass's agrees (world["city_own"])."""
    rooms = city_rooms(world)
    frame_of = world.get("frame_of")
    area_of, stated = world.get("town_edge") or ({}, {})
    touched = city_keys(world, edges)
    chains = {str(e.get("coarse")) for e in edges if e["key"] in touched and str(e.get("coarse") or "").startswith("town_wall")}
    outer = outer_faces(world, edges, touched)
    out = set()
    for e in edges:
        if e["key"] not in touched:
            continue
        a, b = e.get("a"), e.get("b")
        exits = e.get("exit_a") or e.get("exit_b")
        door = any((e.get(c) or {}).get("door") for c in ("closure_a", "closure_b"))
        if e.get("across") and str(e.get("coarse") or "") not in chains:
            continue                         # a way's face laid alone (side_portals.one_face()): the pair is no city entrance, else it stays whole
        if str(e.get("coarse") or "") in chains or entrance_between(e, frame_of):
            out.add(e["key"])                # a town wall; an entrance between the land and a frame
        elif exits and not b and a in rooms:
            out.add(e["key"])                # an entrance to a room the table does not hold
        elif e["key"] in outer and exits and (door or e.get("way_kind") in GATE_WAYS):
            out.add(e["key"])                # a gate in the town's edge (its stated wall is the ring's, bake/city_ring.py, FIX.535)
    return out


def entrance_between(e, frame_of):
    """Whether edge `e` is a city's entrance between frames (own_keys(), side_portals.apart()): a way between the world's land ("") and a local
    frame (`frame_of`: frames_of(), None for no frames). A way between two local frames is not (a cellar and a dungeon, a ship and its quays)."""
    if not e.get("b") or frame_of is None:
        return False
    fa, fb = frame_of.get(e.get("a"), ""), frame_of.get(e["b"], "")
    return fa != fb and "" in (fa, fb)


def outer_faces(world, edges, touched=None):
    """{key: the area of the city room it bounds, "" when none} of the edges on a town's outer edge (MapPresentation.outer_side()'s rule): a city
    room's side under the open sky facing no room or a room of the open land (neither a city's nor built: CITY, INDOORS, under a roof), or a CITY
    room's side on its area's stated town edge (world["town_edge"]) facing no room, or one neither built nor of the same area (under a roof too)."""
    rooms = city_rooms(world)
    terrain = {rid: r.get("terrain") for rid, r in dict(world.get("plates") or {}, **world["rooms"]).items()}
    area_of, stated = world.get("town_edge") or ({}, {})
    roofed = roofed_rooms(edges)
    touched = city_keys(world, edges) if touched is None else touched
    columns = town_columns(world, rooms)
    out = {}
    for e in edges:
        if e["key"] not in touched:
            continue
        a, b = e.get("a"), e.get("b")
        for here, there in ((a, b), (b, a)):
            built = there and (terrain.get(there) in ("CITY", "INDOORS") or there in roofed)
            if here not in rooms or built or stacked_town(here, e.get("dir_a") if here == a else e.get("dir_b") or opposite_side(e.get("dir_a") or ""), columns):
                continue
            if there not in rooms and here not in roofed or terrain.get(here) == CITY_TERRAIN and area_of.get(here) in stated \
                    and (not there or area_of.get(there) != area_of[here]):
                out[e["key"]] = area_of.get(here, "") if area_of.get(here) in stated else out.get(e["key"], "")
    return out


def opposite_side(side):
    return {"north": "south", "south": "north", "east": "west", "west": "east"}.get(side, "")


def stands_of(table):
    """{room: (west, south, east, north, storey)} of the edge table's rooms where the game draws them (cell c spanning [c - 0.5, c + 0.5)): the
    world's rows and every frame's rows (a town drawn in a frame, Tharbad's, has its storeys here, not at the map's cells). stacked_town()'s input."""
    out = {}
    for rid, row in (table.get("world") or {}).items():
        out[rid] = (row[0], row[1], row[0] + row[2], row[1] + row[3], int(row[4]))
    for frame in (table.get("frames") or {}).values():
        for rid, row in frame["rooms"].items():
            out[rid] = (row[0], row[1], row[0] + row[2], row[1] + row[3], int(row[4]))
    return out


def town_columns(world, rooms=None):
    """{(x, y): [(room, storey)]}, by cell, of the town's rooms (city_rooms()) where they stand: world["stands"] (stands_of()) else the room's cell
    at its z. Returned with {room: (rect, storey)}. stacked_town()'s input."""
    every = dict(world.get("plates") or {}, **world["rooms"])
    stands = world.get("stands") or {}
    column, where = {}, {}
    for rid in city_rooms(world) if rooms is None else rooms:
        r = every.get(rid)
        st = stands.get(rid) or (r["x"] - 0.5, r["y"] - 0.5, r["x"] + 0.5, r["y"] + 0.5, r.get("z", 0)) if r is not None else stands.get(rid)
        if st is None:
            continue
        where[rid] = (st[:4], st[4])
        for cell in cells_of(st[:4]):
            column.setdefault(cell, []).append((rid, st[4]))
    return column, where


def cells_of(rect, eps=1e-6):
    """The integer cells whose square [c - 0.5, c + 0.5) a rectangle (west, south, east, north) overlaps by area."""
    x0, y0, x1, y1 = rect
    return [(cx, cy) for cx in range(math.floor(x0 + 0.5 + eps), math.ceil(x1 - 0.5 - eps) + 1) for cy in range(math.floor(y0 + 0.5 + eps), math.ceil(y1 - 0.5 - eps) + 1)]


def stacked_town(here, side, columns):
    """Whether town rooms stand across `here`'s `side` at another storey, or over its own cells (a bridge over a street, Tharbad's 11526 over 11575,
    their rooms in a frame): the side looks under the town, not out of it, so it is no outer edge (MapPresentation.town_stacked(): the game's
    rule, keep the two alike). `columns` is town_columns()."""
    column, where = columns
    if here not in where or side not in SIDE_STEP:
        return False
    (x0, y0, x1, y1), z = where[here]
    probe = {"north": (x0, y1, x1, y1 + 0.5), "south": (x0, y0 - 0.5, x1, y0), "east": (x1, y0, x1 + 0.5, y1), "west": (x0 - 0.5, y0, x0, y1)}[side]
    return any(o != here and oz != z for cell in cells_of(probe) for o, oz in column.get(cell, ())) or \
        any(o != here and oz > z for cell in cells_of((x0, y0, x1, y1)) for o, oz in column.get(cell, ()))


def town_edges(map_path, overlays_dir):
    """({room: area} of the map's rooms with an area, {area: edge} of the areas regions.json states a town edge for, MapOverlay.town_edge()):
    own_keys()'s stated town edges."""
    import os
    from bake import mapxml
    with open(os.path.join(overlays_dir, "regions.json"), encoding="utf-8") as handle:
        areas = json.load(handle).get("areas") or {}
    stated = {name: str(a["town_edge"]) for name, a in areas.items() if isinstance(a, dict) and a.get("town_edge")}
    return {m.id: m.area for m in mapxml.rooms_of(map_path) if m.area}, stated


def frames_of(table):
    """{room: frame id} of the edge table (the world's rooms "", each local frame's rooms its id): own_keys()'s ways between frames."""
    out = {rid: "" for rid in table.get("world") or ()}
    for fid, frame in (table.get("frames") or {}).items():
        out.update({rid: fid for rid in frame["rooms"]})
    return out


NO_EXIT = ("closed", "void")       # an edge's kinds with no way through it
LAND_HELD = False                  # FIX.532: the world's land closes its sides with no exit too (the user, 2026-11-15: d_soft_closed 5442 -> 5471; interface_keys())


def interface_keys(world, edges):
    """The keys of the interface: the sides within MARGIN of a city's footprint that are not the city's own. Nothing is drawn on them (no bake
    piece, and the client's old builders stand down too; the user, 2026-11-05: "this bush south of Bree is not required, the city has walls").
    FIX.532 (decided by Fable, 2026-11-15; the user, 2026-11-13: "north is fully open, though there is no exit at all"): inside a place (a
    frame's storey, `framed`: a town's own space, a hall, a cave) only a WAY's side, never a side with no exit. Exits decide passage beside a
    town's streets as anywhere else, so such a side gets what closes it (its stated closure, a building's wall, its course): 56 sides with
    no exit of towns and other places stood bare by this rule on main's bake.
    On the world's land the same holds by the rule (Hills before a Gate 120584 south: "exit south must be blocked"; 119 sides), but it is
    closed too (LAND_HELD False since 2026-11-15): the land's course there is a low bank or a shore on 53 of them, which tools/doors_census.py
    counts `d_soft_closed`; the user raised that ceiling 5442 -> 5471 (tests/doors_census_ratchet.json). Measured: T0-T9 0, walkable sides 0.
    LAND_HELD True would hold the land back again."""
    closed = {e["key"] for e in edges if e.get("kind") in NO_EXIT} if world.get("framed") or not LAND_HELD else set()
    # FIX.922 slice 5 (B, Fable 2026-12-05: "no leaf in nothing"): a door's way is never the interface's: nothing drawn there left its leaf
    # standing in nothing (15547 E). The side pass composes it as any land way (side_kits.decide() None: its course and its gap), whose
    # entrance row is the opening (side_pieces.cut_of()).
    doors = {e["key"] for e in edges if isinstance(e.get("door"), dict) and e["door"] and (e.get("exit_a") or e.get("exit_b"))}
    return near_keys(world, edges) - city_keys(world, edges) - closed - doors


def town_cells(world_json_path):
    """The land cells a town miniature stands on (world.json doors.list, icon town or village): {(x, y)}. Empty when the file has none."""
    with open(world_json_path, encoding="utf-8") as handle:
        doors = (json.load(handle).get("doors") or {}).get("list") or ()
    return {(int(c[0]), int(c[1])) for d in doors if d.get("icon") in TOWN_ICONS for c in d.get("cells") or ()}


def footprints(world, out_dir):
    """Reads what stands on the land on its own footprint into `world`: the town miniatures' cells (town_cells(), world.json) and the drawn gems
    that draw their own sides (gem_sides(), surface.json `sockets`, FEAT.287)."""
    import os
    world["town_cells"] = town_cells(os.path.join(out_dir, "world.json"))
    world["gem_sides"] = gem_sides(os.path.join(out_dir, "surface.json"))
    world["gem_rings"] = gem_rings(os.path.join(out_dir, "surface.json"))


def gem_sides(surface_json_path):
    """The drawn gems that own their sides (surface.json `sockets`, `replaces` sides; FEAT.287, the design note's section 4): [(cells, rooms)],
    `cells` the gem's listed footprint cells {(x, y)}, `rooms` the rooms on or atop it. Empty when the file has none."""
    try:
        with open(surface_json_path, encoding="utf-8") as handle:
            rows = ((json.load(handle).get("sockets") or {}).get("list")) or ()
    except OSError:
        return []
    return [({(int(c[0]), int(c[1])) for c in row.get("cells") or ()}, {str(r) for r, place in (row.get("rooms") or {}).items() if place in ("on", "atop")})
            for row in rows if row.get("laid") and row.get("drawn") and "sides" in (row.get("replaces") or ())]


def gem_rings(surface_json_path):
    """The drawn gems whose ring the side pass lays (city_ring.gem_rings(): a course kind, Bree's hedge; FIX.773), surface.json `sockets` rows."""
    from bake import city_ring
    try:
        with open(surface_json_path, encoding="utf-8") as handle:
            return city_ring.gem_rings((json.load(handle).get("sockets") or {}).get("list"))
    except OSError:
        return []


GEM_MARGIN = 1.0      # units: a side on a gem's footprint's outline (its own cells' sides, not the room beyond as a city's MARGIN)


def gem_keys(world, edges):
    """The keys of the sides a gem in its socket draws itself (gem_sides(): the gem `replaces` sides): every side of a room on or atop it, and
    every land side along its footprint's outline (12998's south side onto the Dunlending camp's palisade). No piece stands there: the gem
    is its walls and gates, the land pass lays the land up to it (FEAT.216 rule 3, as a city's sides: side_pieces.run() `city`).
    A building's room off the gem (the edge's `kit_<face>` facts say `built`: its kit wall) keeps its own wall on the outline: the gem stands
    outside it, and from inside nothing else closes it (93651, Tharbad's sentry box, south onto the Swanfleet cabin's gem: open to the land,
    2026-11-30)."""
    from bake import coarse_bodies as cb
    out = set()
    gems = world.get("gem_sides") or ()
    if not gems:
        return out
    by_room, lines = {}, []          # the edges by their rooms, and each land side's line once (not once a gem: one pass over the edges)
    for e in edges:
        for k in ("a", "b"):
            if e.get(k):
                by_room.setdefault(e.get(k), []).append(e)
        room = world["rooms"].get(e.get("a"))
        if room is None or e.get("dir_a") not in cb.SIDES:
            continue
        p, q = cb.corners_of(room, e["dir_a"])
        lines.append((e, p[0] * CELL - CELL / 2, p[1] * CELL - CELL / 2, q[0] * CELL - CELL / 2, q[1] * CELL - CELL / 2))
    for cells, members in gems:
        out |= {e["key"] for r in members for e in by_room.get(r, ())}
        if not cells:
            continue
        reach = GEM_MARGIN + CELL          # along_dist() finds nothing farther than this from the footprint's squares
        x0, x1 = min(c[0] for c in cells) * CELL - reach, max(c[0] for c in cells) * CELL + reach
        y0, y1 = min(c[1] for c in cells) * CELL - reach, max(c[1] for c in cells) * CELL + reach
        for e, px, py, qx, qy in lines:
            if max(px, qx) < x0 or min(px, qx) > x1 or max(py, qy) < y0 or min(py, qy) > y1:
                continue
            if any((e.get("kit_" + k) or {}).get("built") for k in ("a", "b") if e.get(k) and e.get(k) not in members):
                continue
            if along_dist(cells, px, py, qx, qy, GEM_MARGIN) <= GEM_MARGIN:
                out.add(e["key"])
    return out


def footprint(world):
    """The land cells a city stands on: the city rooms of the land (not the plates, whose map cells lie elsewhere) and the cells of its miniatures
    (world["town_cells"], from town_cells())."""
    rooms = world["rooms"]
    cells = {(rooms[r]["x"], rooms[r]["y"]) for r in rooms if rooms[r].get("terrain") == CITY_TERRAIN} if world.get("framed") else \
        {(rooms[r]["x"], rooms[r]["y"]) for r in city_rooms(world) if r in rooms}     # a frame's storey: its CITY rooms, as before landmarks reached it
    return cells | set(world.get("town_cells") or ())


def along_dist(cells, px, py, qx, qy, margin=MARGIN):
    """The least distance in units from the side (p, q) (world units, one cell long, north-south or east-west) to a footprint cell's square side it
    runs ALONG (FIX.437): parallel to it, overlapping it over a stretch (not only meeting it at a corner) and within `margin` of its line. A side
    that meets the city only at a corner, or runs away from it, is inf."""
    best = math.inf
    eps = 1e-6
    if isinstance(cells, (set, frozenset)) and len(cells) > 16:      # only the cells within reach can be along it: those, not every footprint cell
        cells = cells_within(cells, px, py, qx, qy, margin)
    for cx, cy in cells:
        x0, x1, y0, y1 = cx * CELL - CELL / 2, cx * CELL + CELL / 2, cy * CELL - CELL / 2, cy * CELL + CELL / 2
        if abs(py - qy) < eps:          # an east-west side: along the square's south or north side
            if min(px, qx) < x1 - eps and max(px, qx) > x0 + eps:
                best = min(best, abs(py - y0), abs(py - y1))
        elif abs(px - qx) < eps:        # a north-south side: along its west or east side
            if min(py, qy) < y1 - eps and max(py, qy) > y0 + eps:
                best = min(best, abs(px - x0), abs(px - x1))
    return best if best <= margin else math.inf


def cells_within(cells, px, py, qx, qy, margin):
    """The cells of `cells` whose square (CELL wide about the cell's number times CELL) comes within `margin` of the box of side (p, q): the
    only ones along_dist() can find along it, so the same answer as all of them."""
    reach = margin + CELL
    i0, i1 = int(math.floor((min(px, qx) - reach) / CELL)), int(math.ceil((max(px, qx) + reach) / CELL))
    j0, j1 = int(math.floor((min(py, qy) - reach) / CELL)), int(math.ceil((max(py, qy) + reach) / CELL))
    if (i1 - i0 + 1) * (j1 - j0 + 1) > len(cells):
        return cells
    return [(i, j) for i in range(i0, i1 + 1) for j in range(j0, j1 + 1) if (i, j) in cells]


def near_keys(world, edges, margin=MARGIN):
    """The keys of the land edges whose side runs ALONG the footprint's outline (along_dist(): parallel to a footprint square's side, within
    `margin` of it, FIX.437): the sides along a city's walls. A side meeting the city only at a corner (11214's west side at Tharbad's
    (247,-173)), or running away from it, is not listed: it gets the bake's own course."""
    from bake import coarse_bodies as cb
    cells = footprint(world)
    if not cells:
        return set()
    rooms, out = world["rooms"], set()
    for e in edges:
        room = rooms.get(e.get("a"))
        if room is None or e.get("dir_a") not in cb.SIDES:
            continue
        p, q = cb.corners_of(room, e["dir_a"])
        if along_dist(cells, p[0] * CELL - CELL / 2, p[1] * CELL - CELL / 2, q[0] * CELL - CELL / 2, q[1] * CELL - CELL / 2, margin) <= margin:
            out.add(e["key"])
    return out



def city_twins(sides, by_key, own):
    """The keys of the sides on a city's own side's line (side_compose's `same_as`: a room stacked on a city room's rectangle, 18548 the Isengard
    watchtower on the guardpost 18534): the city draws them as it draws their twin, never nobody (the study of 2026-11-11, cause C)."""
    return {k for k, rec in sides.items() if rec.get("same_as") in own and k in by_key}
