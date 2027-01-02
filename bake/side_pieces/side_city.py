"""The sides beside a city (borders design, the user 2026-11-05; "in general all sides are decided and drawn in bake", the user 2026-11-09).

An edge touches a city when a room it borders is a CITY room (a map room of the CITY sector, on the land or a plate), or is a room of a settlement
or fortress landmark; and so does every edge of a town_wall chain that has such an edge (the chain is one wall): city_keys(). Every side of a city
is the bake's, composed and laid as anywhere else: its walls, gates and entrances too (the hunt of 2026-12-09: the game drew 115 of them itself
from a port of boundary(), a second decider of what stands on a side). The interface (interface_keys(): sides within MARGIN of a town's
footprint that are not the city's and that no hand line names) is left bare.
"""
from __future__ import annotations

import math

from bake.shared.grid import CELL_UNITS as CELL, rects_overlap, sized
from bake.side_plan.side_hand import hand_of
from bake.sockets import waterway
CITY_TERRAIN = "CITY"
CITY_LANDMARKS = ("settlement", "fortress")
TOWN_ICONS = ("town", "village")
MARGIN = 17.0


def city_rooms(world):
    """The ids of the rooms a city holds: CITY sector rooms (land and plates) and the rooms of settlement and fortress landmarks. A frame's storey
    world (bake/side_pieces/side_frames.py storey_world()) has no landmarks: it carries the frames' answer as world["city_rooms"] (S4c C5)."""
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
    """{(x, y): [(sized rectangle, storey)]}, by cell, of the town's rooms (city_rooms()) where they stand: world["stands"] (stands_of()) else the room's cell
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
        entry = (sized(st), st[4])
        for cell in cells_of(st[:4]):
            column.setdefault(cell, []).append(entry)
    return column, where


def cells_of(rect, eps=1e-6):
    """The integer cells whose square [c - 0.5, c + 0.5) a rectangle (west, south, east, north) overlaps by area."""
    x0, y0, x1, y1 = rect
    return [(cx, cy) for cx in range(math.floor(x0 + 0.5 + eps), math.ceil(x1 - 0.5 - eps) + 1) for cy in range(math.floor(y0 + 0.5 + eps), math.ceil(y1 - 0.5 - eps) + 1)]


def overlapping_storeys(column, bounds):
    rect = sized(bounds)
    for cell in cells_of(bounds):
        for other, storey in column.get(cell, ()):
            if rects_overlap(rect, other):
                yield storey


def stacked_town(here, side, columns):
    """Whether town rooms stand across `here`'s `side` at another storey, or over its own cells (a bridge over a street, Tharbad's 11526 over 11575,
    their rooms in a frame): the side looks under the town, not out of it, so it is no outer edge (MapPresentation.town_stacked(): the game's
    rule, keep the two alike). `columns` is town_columns()."""
    column, where = columns
    if here not in where or side not in SIDE_STEP:
        return False
    bounds, z = where[here]
    x0, y0, x1, y1 = bounds
    probe = {"north": (x0, y1, x1, y1 + 0.5), "south": (x0, y0 - 0.5, x1, y0), "east": (x1, y0, x1 + 0.5, y1), "west": (x0 - 0.5, y0, x0, y1)}[side]
    return any(oz != z for oz in overlapping_storeys(column, probe)) or any(oz > z for oz in overlapping_storeys(column, bounds))


def town_edges(map_path, overlays_dir):
    """({room: area} of the map's rooms with an area, {area: edge} of the areas regions.json states a town edge for, MapOverlay.town_edge()):
    the stated town edges of outer_faces() and the town's ring (town_ring.towns())."""
    import os
    from bake.shared import keyed_table, mapxml
    areas = keyed_table.load(os.path.join(overlays_dir, "regions.json"))["areas"]
    stated = {name: str(edge) for name, edge in keyed_table.column(areas, "town_edge").items() if edge}
    return {m.id: m.area for m in mapxml.rooms_of(map_path) if m.area}, stated


def frames_of(table):
    """{room: frame id} of the edge table (the world's rooms "", each local frame's rooms its id)."""
    out = {rid: "" for rid in table.get("world") or ()}
    for fid, frame in (table.get("frames") or {}).items():
        out.update({rid: fid for rid in frame["rooms"]})
    return out


NO_EXIT = ("closed", "void")
LAND_HELD = False


def interface_keys(world, edges):
    """The keys of the interface: the sides within MARGIN of a city's footprint that are not the city's own and that no sides_hand line names. Nothing is drawn on them (no bake
    piece, and the client's old builders stand down too; the user, 2026-11-05: "this bush south of Bree is not required, the city has walls").
    FIX.532 (decided by Fable, 2026-11-15; the user, 2026-11-13: "north is fully open, though there is no exit at all"): inside a place (a
    frame's storey, `framed`: a town's own space, a hall, a cave) only a WAY's side, never a side with no exit. Exits decide passage beside a
    town's streets as anywhere else, so such a side gets what closes it (its stated closure, a building's wall, its course): 56 sides with
    no exit of towns and other places stood bare by this rule on main's bake.
    On the world's land the same holds by the rule (Hills before a Gate 120584 south: "exit south must be blocked"; 119 sides), but it is
    closed too (LAND_HELD False since 2026-11-15): the land's course there is a low bank or a shore on 53 of them, which bake/tools/doors_census.py
    counts `d_soft_closed`; the user raised that ceiling 5442 -> 5471 (tests/doors_census_ratchet.json). Measured: T0-T9 0, walkable sides 0.
    LAND_HELD True would hold the land back again."""
    closed = {e["key"] for e in edges if e.get("kind") in NO_EXIT} if world.get("framed") or not LAND_HELD else set()
    doors = {e["key"] for e in edges if isinstance(e.get("door"), dict) and e["door"] and (e.get("exit_a") or e.get("exit_b"))}
    hand = world.get("hand_sides")
    named = {e["key"] for e in edges if hand_of(hand, [(e.get(k), None, e.get("dir_" + k)) for k in ("a", "b")])}
    return near_keys(world, edges) - city_keys(world, edges) - closed - doors - named


def town_cells(meta):
    """The land cells a town miniature stands on (world.json `meta` doors.list, icon town or village): {(x, y)}. Empty when it has none."""
    doors = (meta.get("doors") or {}).get("list") or ()
    return {(int(c[0]), int(c[1])) for d in doors if d.get("icon") in TOWN_ICONS for c in d.get("cells") or ()}


def keep_rings(sp, world, edges, rings, pieces, geos, support, ways, counts):
    """The paved ring of a walled room (aloft_tree.walled_rings()) stays clear: the pieces that close a side of it without an exit stand on the
    neighbour's side of the line and wholly outside the ring, moved straight out across the side; one then on unfit ground or in a way goes."""
    for e in edges:
        key = e["key"]
        rid, side = next(((e[f], e["dir_" + f]) for f in ("a", "b") if e.get(f) in rings), ("", ""))
        g = geos.get(key)
        if not rid or e.get("exit_a") or e.get("exit_b") or g is None or not pieces.get(key):
            continue
        room, (nx, ny) = world["rooms"][rid], sp.pw.SIDES[side]
        turn = 1.0 if rid == e.get("a") else -1.0
        keep, moved = [], []
        for p in pieces[key]:
            out = (p.x - room["x"] * CELL) * nx + (p.y - room["y"] * CELL) * ny
            short = max(CELL / 2.0, rings[rid] + p.wr) - out
            if short > 0.0:
                p.v += turn * short
                p.x, p.y = g.xy(p.u, p.v)
                moved.append(p)
            else:
                keep.append(p)
        stood, _ = sp.stand(support.of(key), moved, side=g)
        stood, _ = sp.clear_ways(stood, ways, support.of(key))
        counts["moved_off_ring"] += len(stood)
        counts["dropped_at_ring"] += len(moved) - len(stood)
        pieces[key] = keep + stood


def laid_keys(edges, rooms, walled=frozenset()):
    """The keys of the sides of `rooms`, whose floor, walls and gate a dressed city draws itself (aloft_tree.laid_rooms()), and of the sides with
    an exit of the `walled` rooms, whose standing parts are their wall (aloft_tree.walled_rooms()): a side of those without an exit keeps its
    closing piece, so it never looks walkable."""
    return {e["key"] for e in edges
            if e.get("a") in rooms or e.get("b") in rooms or ((e.get("a") in walled or e.get("b") in walled) and (e.get("exit_a") or e.get("exit_b")))}


def footprints(world, out_dir):
    """Reads what stands on the land on its own footprint into `world`: the town miniatures' cells (town_cells(), world.json) and the drawn gems
    that draw their own sides (gem_sides(), surface.json `sockets`, FEAT.287)."""
    from bake.shared import world_io
    world["town_cells"] = town_cells(world_io.as_folder(out_dir).meta)
    sockets = ((world_io.surface_of(out_dir) or {}).get("sockets") or {}).get("list") or ()
    world["gem_sides"] = gem_sides(sockets)
    world["gem_openings"] = waterway.portal_sides(sockets)
    world["gem_rings"] = gem_rings(sockets)
    world["gem_walls"] = gem_walls(sockets)


def gem_sides(sockets):
    """The drawn gems that own their sides (surface.json `sockets`, `replaces` sides; FEAT.287, the design note's section 4): [(cells, rooms)],
    `cells` the gem's listed footprint cells {(x, y)}, `rooms` the rooms on or atop it; `sockets` surface.json's `sockets.list` rows."""
    return [({(int(c[0]), int(c[1])) for c in row.get("cells") or ()}, {str(r) for r, place in (row.get("rooms") or {}).items() if place in ("on", "atop")})
            for row in sockets if row.get("laid") and row.get("drawn") and "sides" in (row.get("replaces") or ())]


def gem_rings(sockets):
    """The drawn gems whose ring the side pass lays (city_ring.gem_rings(): a course kind, Bree's hedge; FIX.773) of surface.json's `sockets.list` rows."""
    from bake.side_pieces import city_ring
    return city_ring.gem_rings(sockets)


def gem_walls(sockets):
    """{space: curtain spec} of the drawn gems that name a wall kit round their outside (gems_hand.json `curtain`)."""
    return {str(row["space"]): dict(row["curtain"]) for row in sockets or ()
            if isinstance(row, dict) and row.get("laid") and row.get("drawn") and row.get("space") and isinstance(row.get("curtain"), dict)}


def model_floors(rows):
    """The rooms whose floor is a drawn hand model and no ground (`floor_of` of surface.json's `sockets.floor` rows)."""
    return {str(rid) for row in rows or () if row.get("drawn") for rid in row.get("floor_of") or ()}


GEM_MARGIN = 1.0


def gem_keys(world, edges):
    """The keys of the sides a gem in its socket draws itself (gem_sides(): the gem `replaces` sides): every side of a room on or atop it, and
    every land side along its footprint's outline (12998's south side onto the Dunlending camp's palisade). No piece stands there: the gem
    is its walls and gates, the land pass lays the land up to it (FEAT.216 rule 3, as a city's sides: side_pieces.run() `city`).
    A building's room off the gem (the edge's `kit_<face>` facts say `built`: its kit wall) keeps its own wall on the outline: the gem stands
    outside it, and from inside nothing else closes it (93651, Tharbad's sentry box, south onto the Swanfleet cabin's gem: open to the land,
    2026-11-30)."""
    from bake.coarse_plan import plan_world as pw
    openings = world.get("gem_openings") or ()
    out = {e["key"] for e in edges if openings and any((str(e.get(k)), e.get("dir_" + k)) in openings for k in ("a", "b"))}
    gems = world.get("gem_sides") or ()
    if not gems:
        return out
    by_room, lines = {}, []
    for e in edges:
        for k in ("a", "b"):
            if e.get(k):
                by_room.setdefault(e.get(k), []).append(e)
        room = world["rooms"].get(e.get("a"))
        if room is None or e.get("dir_a") not in pw.SIDES:
            continue
        p, q = pw.corners_of(room, e["dir_a"])
        lines.append((e, p[0] * CELL - CELL / 2, p[1] * CELL - CELL / 2, q[0] * CELL - CELL / 2, q[1] * CELL - CELL / 2))
    for cells, members in gems:
        out |= {e["key"] for r in members for e in by_room.get(r, ())}
        if not cells:
            continue
        reach = GEM_MARGIN + CELL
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
        {(rooms[r]["x"], rooms[r]["y"]) for r in city_rooms(world) if r in rooms}
    return cells | set(world.get("town_cells") or ())


def along_dist(cells, px, py, qx, qy, margin=MARGIN):
    """The least distance in units from the side (p, q) (world units, one cell long, north-south or east-west) to a footprint cell's square side it
    runs ALONG (FIX.437): parallel to it, overlapping it over a stretch (not only meeting it at a corner) and within `margin` of its line. A side
    that meets the city only at a corner, or runs away from it, is inf."""
    best = math.inf
    eps = 1e-6
    if isinstance(cells, (set, frozenset)) and len(cells) > 16:
        cells = cells_within(cells, px, py, qx, qy, margin)
    for cx, cy in cells:
        x0, x1, y0, y1 = cx * CELL - CELL / 2, cx * CELL + CELL / 2, cy * CELL - CELL / 2, cy * CELL + CELL / 2
        if abs(py - qy) < eps:
            if min(px, qx) < x1 - eps and max(px, qx) > x0 + eps:
                best = min(best, abs(py - y0), abs(py - y1))
        elif abs(px - qx) < eps:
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
    from bake.coarse_plan import plan_world as pw
    cells = footprint(world)
    if not cells:
        return set()
    rooms, out = world["rooms"], set()
    for e in edges:
        room = rooms.get(e.get("a"))
        if room is None or e.get("dir_a") not in pw.SIDES:
            continue
        p, q = pw.corners_of(room, e["dir_a"])
        if along_dist(cells, p[0] * CELL - CELL / 2, p[1] * CELL - CELL / 2, q[0] * CELL - CELL / 2, q[1] * CELL - CELL / 2, margin) <= margin:
            out.add(e["key"])
    return out
