"""The sides of rooms drawn smaller than their cell in the world's frame (FEAT.210, FEAT.67 S3.4 step E; the user's S3.4 Q7): a hut in a field, a
farmhouse drawn in its yard, a miniature village's houses, a room the map edits draw in half its cell.

Such a room's side stands on its own rectangle (coarse_bodies.drawn_at() gives it its `rect` and `scale`, stretch_of() takes its side where the room
across stands on its cell's line: the strip between is open ground), and is laid at the room's scale: the side is laid as a full room's side in
room units (a virtual side 1 / scale as long and as deep, about the side's middle), then every piece is shrunk by the scale onto the real side,
so a hedge, a fence or a house's kit wall is the room's own size, as its contents are drawn (MapWindow.drawn_scale()). An entrance is planned in
room units too: its `along` in the `entrances` row is from the room's side middle in the room's own units (what its view hangs the leaf at).

Rooms drawn smaller than their cell in a local frame (a miniature realised into an instance, FEAT.210 step 2) are laid here too: side_frames'
storey world gives each its rectangle and `scale` from the frame's row (storey_rooms()), world["scales"], and lays the storey with side_pieces.run().
"""
from __future__ import annotations

import json
import math
import os
from types import SimpleNamespace
import random
from collections import defaultdict

import numpy as np

from bake.edges import edge_pieces
from bake.shared import common, keyed_table, secret_faces, side_key
from bake.layout_py.overlay_check import MODEL_BUILT
from bake.planes.building_size import drawn_box, model_size, named_fit
from bake.room_rules import model_doors
from bake.side_pieces import side_frame as fr, side_kits as sk, side_water as sw, side_canopy as cn
from bake.side_plan import side_stand as sstand

FULL = 0.999
BRIDGES = "data/props/bridges.json"
LEVEL = ("north", "south", "east", "west")


def scales_of(table):
    """{room: scale} of the edge table's world rows drawn smaller than their cell (FrameGeometry.world_moved(): [west, south, width, height, storey,
    scale]; a table before FEAT.210 has no scale column: the square root of the area, MapLayout.scale_of()'s own rule)."""
    out = {}
    for rid, row in (table.get("world") or {}).items():
        s = float(row[5]) if len(row) > 5 else min(1.0, math.sqrt(float(row[2]) * float(row[3])))
        if min(float(row[2]), float(row[3]), s) < FULL:
            out[str(rid)] = min(1.0, s)
    return out


def course_pool(main, total, whys, courses):
    """The kinds a run's secondary stretches may take: a run whose main kind is a built course stays that course, another built kind mixed in only where a room's
    words, a hand or the closure name it (`whys`: each edge's {kind: what said it}). The user, 2026-11-23, on a white wall in the corral 114937's fence.
    A natural run (bramble, forest edge, cliff) keeps its mix. `courses`: the man-made kinds."""
    if main not in courses:
        return dict(total)
    return {k: v for k, v in total.items() if k not in courses or any(why.get(k) in ("words", "hand", "closure") for why in whys)}


def join_kind(own, kind, courses):
    """What a closed side lays where it meets an opening's enclosure at their corner: a man-made course goes on as itself up to the corner (the pale wall in the corral 114937's
    fence, the Inn's building back joined on, the user 2026-11-23); a natural side, or a natural enclosure (a shore, a cliff), keeps the enclosure's kind."""
    return own if own in courses and kind in courses else kind


SHELL = "shell"
SHELL_STOREY = "shell_storey"


def model_rooms(world, edges):
    scales = world.get("scales") or {}
    out = {}
    for e in edges:
        p = e.get("portal") or {}
        if p.get("model") and p.get("model") != MODEL_BUILT:
            room = e.get("b") if p.get("face", "a") == "a" else e.get("a")
            if room and room in scales:
                out[room] = "portal"
    built = {str(r) for r in world.get("building_models") or ()}
    out.update({r: "building" for r in built})
    shelled = {str(r) for shell in (world.get("shells") or {}).values() for r in shell["rooms"] if str(r) not in built}
    out.update({r: SHELL for r in shelled})
    for e in edges:
        if {e.get("a"), e.get("b")} <= built and "down" in (e.get("dir_a"), e.get("dir_b")):
            out[e["a"] if e.get("dir_a") == "down" else e["b"]] = "storey"
        if {e.get("a"), e.get("b")} <= shelled and "down" in (e.get("dir_a"), e.get("dir_b")):
            out[e["a"] if e.get("dir_a") == "down" else e["b"]] = SHELL_STOREY
    out.update({str(r): "inside" for r in world.get("models_inside") or () if str(r) in built})
    return out


from bake.shared.grid import CELL_UNITS as GRID  # noqa: E402
from bake.side_pieces import gap_rule
from bake.shared import code_ran
from bake.shared.common import PROJECT
def drawn_footprint(rects, size):
    """(west, south, east, north) in room units of a building model of `size` (x, y, z) as MapRoof.build_turf_model() stands it over rooms whose
    rectangles are `rects` (in cells): in the middle of their union, scaled alike every way to fit inside it but no taller than HOUSE_TALLEST
    (named_fit()). A hand's model smaller than its rooms stands in their middle (the Dunland round house over
    the Chieftain's Quarters 13233, the Storage Hut 13234 and the Private Corral 13235). Its turn is the door's, unknown here: the model's
    longer side lies along the area's longer side."""
    w, s, e, n = drawn_box(rects)
    sx, sy, sz = size
    long_x = (e - w) >= (n - s)
    mx, mz = (max(sx, sz), min(sx, sz)) if long_x else (min(sx, sz), max(sx, sz))
    scale = named_fit(e - w, n - s, (mx, sy, mz))
    cx, cy, hx, hy = (w + e) / 2.0, (s + n) / 2.0, mx * scale / 2.0, mz * scale / 2.0
    return (cx - hx, cy - hy, cx + hx, cy + hy)


def shell_footprint(shell, size):
    at, fit = shell.get("at"), shell.get("fit")
    if not at or not fit or not size:
        return None
    at_x, at_y = float(at[0]), float(at[1])
    fit_x, fit_y = float(fit[0]), float(fit[1])
    facing = float(shell.get("facing", 0.0))
    quarter = round(facing / 90.0) % 2 == 1
    across, deep = (fit_y, fit_x) if quarter else (fit_x, fit_y)
    grown = float(shell.get("model_scale", 1.0))
    tallest = float(shell["model_height"]) if "model_height" in shell else math.inf
    sx, sy, sz = size
    own_size = str(shell.get("model", "")).startswith(model_doors.SHELLS)
    scale = 1.0 if own_size else min(across * grown / max(sx, 0.001), deep * grown / max(sz, 0.001), tallest / max(sy, 0.001))
    mx, mz = sx * scale, sz * scale
    front = -mz / 2.0 if own_size else -deep / 2.0
    theta = -math.radians(facing)
    ct, st = math.cos(theta), math.sin(theta)
    moved = shell.get("model_shift") or (0.0, 0.0)
    mx0, mz0 = float(moved[0]), float(moved[1])
    xs, ys = [], []
    for lx in (-mx / 2.0, mx / 2.0):
        for lz in (front, front + mz):
            xs.append(at_x * GRID + lx * ct + lz * st + mx0)
            ys.append(at_y * GRID - (-lx * st + lz * ct) - mz0)
    return (min(xs), min(ys), max(xs), max(ys))


def rect_cells(room):
    """A world room's rectangle in cells (side_compose's lattice): its `rect` where it has one, else its cell's."""
    if room.get("rect"):
        return tuple(float(v) for v in room["rect"])
    return (float(room["x"]), float(room["y"]), float(room["x"]) + 1.0, float(room["y"]) + 1.0)


def model_off(table):
    return frozenset(room for house in table.get("houses") or () if house.get("house_stands")
                     for room in house["rooms"] if room not in house["house_stands"])


def model_boxes(world, over, edges):
    """{room: (west, south, east, north) world units of the side pass (a lattice corner c at c * GRID - GRID / 2)} of every room a building model
    stands over (`over` "building"), in the rooms of `world`: the model is drawn over its building's rooms (those of one model path a way joins,
    MapBuildings.key_of(): MapRoof's lid) at its fit scale (drawn_footprint()). A side is the model's over the spans that box stands on
    (model_spans(), bake/side_pieces/side_takers.py: within ACROSS of the line); the rest is laid from its words (decision 9, batch D4b, decided by Fable
    2026-11-26, its REACH replaced by ACROSS and spans: Fable's houses review, 2026-12-02). A room whose model or rectangle is unknown is
    left out (held as before). Cached on `world`."""
    if "_model_boxes" in world:
        return world["_model_boxes"]
    paths, rooms = world.get("model_paths") or {}, world.get("rooms") or {}
    mine = {r for r, k in (over or {}).items() if k == "building" and r in rooms and paths.get(r)}
    parent = {r: r for r in mine}

    def find(r):
        while parent[r] != r:
            parent[r] = parent[parent[r]]
            r = parent[r]
        return r

    for e in edges:
        a, b = e.get("a"), e.get("b")
        if a in mine and b in mine and paths[a] == paths[b] and (e.get("exit_a") or e.get("exit_b")):
            parent[find(a)] = find(b)
    groups = defaultdict(list)
    for r in mine:
        groups[find(r)].append(r)
    out = {}
    for members in groups.values():
        size = model_size(paths[members[0]])
        if not size:
            continue
        stood = [r for r in members if r not in world.get("model_off", ())] or members
        w, s, e, n = drawn_footprint([rect_cells(rooms[r]) for r in stood], size)
        for r in members:
            out[r] = (w - GRID / 2.0, s - GRID / 2.0, e - GRID / 2.0, n - GRID / 2.0)
    for shell in (world.get("shells") or {}).values():
        box = shell_footprint(shell, model_size(shell.get("model") or ""))
        if box is None:
            continue
        for r in shell.get("rooms") or ():
            rid = str(r)
            if (over or {}).get(rid) == SHELL and rid in rooms:
                out[rid] = box
    world["_model_boxes"] = out
    return out


def model_spans(boxes, e, g):
    """The spans (u0, u1) of side Geo `g` (edge `e`) the drawn models of its faces' rooms (`boxes`, model_boxes()) stand on
    (side_takers.spans_on()); [] where none does."""
    from bake.side_pieces import side_takers
    return side_takers.spans_on(g, [(boxes[r], "model " + r) for r in rooms_of(e) if r in boxes])


class OldEdgeTable(ValueError):
    pass


def table_over(table):
    """model_rooms() of a whole edge table (its `models`, its rooms' scales and every way's portal): what the land pass, its storeys and the frames
    hold, since a storey's or a frame's edges alone miss a portal laid in another one (the Dunland huts round Central Hearth 13232 in their frame)."""
    if table.get("schema") != edge_pieces.SCHEMA:
        raise OldEdgeTable("the side stage reads an edge table of schema %d, not %r: remake it (bake/edges/transform_edges.py)" % (edge_pieces.SCHEMA, table.get("schema")))
    return model_rooms({"scales": scales_of(table), "building_models": table.get("models") or {}, "models_inside": table.get("models_inside") or (),
                        "shells": table.get("shells") or {}}, table.get("edges") or ())


DOOR_AT_WAY = 0.05


def plot_faces(edges, table):
    """`edges` (split into faces), each street face a plot home is the wall of marked `home.house` "plot" (legend_house_face()): the home's
    entrance is a room of the edge table's `plots`, whose design LegendHouse.build() stands across that face with its own walls and door.
    Only where the home closes the face whole and its door stands at the way: the face lies within the wall of the home's cell
    (plots.legend_cell()), on the same floor, and the design's open door is at the face's middle. Any other face, and a covered way, keeps
    what it lays."""
    from bake.edges import plots
    frames = table.get("frames") or {}
    homes = {str(room): (plots.Plot.read(made["design"]), at) for made in table.get("plots") or () for at, room in enumerate(made["rooms"])}
    return [{**e, "home": {**e["home"], "house": "plot"}} if _plot_front(e, homes, frames) else e for e in edges]


def _plot_front(e, homes, frames):
    from bake.edges import plots
    from bake.inputs import open_air
    from bake.shared.grid import CELL_UNITS
    from bake.side_pieces import side_portals
    own, side = _home_across(e), e.get("dir_a")
    if own not in homes or side not in plots.OPPOSITE or side_portals.covered_on(e, "a"):
        return False
    home = plots.home_frame_of(frames, [own])
    front = (frames.get(home) or {}).get("front") or {}
    parent, cell = plots.legend_cell(frames, home, own)
    if not cell or (str(front.get("room")), front.get("dir")) != (str(e["a"]), side):
        return False
    street = frames[parent]["rooms"][str(e["a"])]
    reach = (cell[2 if side in ("north", "south") else 3] - street[2 if side in ("north", "south") else 3]) / 2.0 * CELL_UNITS
    offset = plots.front_offset(street, cell, side)
    plot, at = homes[own]
    door = list(plot.cells.values())[at].get(plots.OPPOSITE[side])
    return (door is not None and abs(open_air.floor_of(street) - open_air.floor_of(cell)) < 1e-6
            and abs(offset) <= reach + 1e-6 and abs(door.at - offset) < DOOR_AT_WAY)


def _home_across(e):
    """The home's own room where side `e` is the street's face of its way, split into its faces; None for every other side."""
    home = e.get("home") or {}
    if e.get("b") or not e.get("a") or not e.get("edge") or home.get("face") not in ("a", "b"):
        return None
    own = str(e["edge"]).split("|")[0 if home["face"] == "a" else 1].split(":")[0]
    return own if e["a"] != own else None


def legend_house_face(e):
    """Whether side `e` is the street's face before a legend home's house that is its own wall: a plot home (`home.house` "plot", plot_faces()),
    a hobbit's hill or a model (the edge bake's `home.house` "model": LayoutPlacement.legend_house() and EdgeWays.house_stands()): the house
    is its own front with its own door, so that face lays no wall and no doorway (held "model"). Only the face of the room the home is entered from, a way split into its faces (side_portals.one_face():
    `edge` the pair's key); the home's own face inside its frame keeps its wall. MAPEDIT.907 (decided by Fable, 2026-11-26): the Courtyard of the
    Waterside Inn 17235's south, a kit wall and doorway before Rael's Alcove's hobbit hill, "south still has city wall blocking model entrance"."""
    return (e.get("home") or {}).get("house") in ("model", "plot") and _home_across(e) is not None


def _shell_inside(e, rec, rooms, over, reach, open_world=False):
    if any(over.get(r) == SHELL_STOREY for r in rooms):
        return True
    if len(rooms) > 1 and all(over.get(r) in (SHELL, SHELL_STOREY) for r in rooms):
        return True
    if e.get("portal") or reach is None:
        return True
    if open_world and inside_kit(rec):
        return True
    faces = [(r, d) for r, d in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b"))) if r and over.get(r) == SHELL]
    known = [reach[f] for f in faces if f in reach]
    return not known or any(known)


def under_model(e, rec, over, inside=None, key=None, reach=None, unreached=None, open_world=False):
    """Whether side `e` (record `rec`) is a model room's own (model_rooms(): `over`), held "model" (side_pieces.run()), never laid:
    - a side of a room drawn by a building model: every side and way of it (the model is its walls, its ways the model's doors; the yard
      round it open ground), but a fence or wall the side's words name (a course `by` words of a BUILT kind), and its kit walls and their
      doorways (inside_kit()): laid, and seen only from inside the building (`inside`, when given, gets {key: its building rooms}: the header's
      `inside_only`; the user, 2026-11-17, MAPEDIT.971-975: "no walls in this room" inside a Dunland hut, the model taken off);
    - a side of a room a way-in model stands over: every side but the way the model frames (the room across keeps its course either side
      of the model, FIX.381), and a kit wall whose built face is that room (its outer face is plain: the model shows it);
    - the street's face before a legend home's hill, model or plot house (legend_house_face()).
    `reach` ({(room, side): covered}, side_pieces.run() from model_spans() and hold_proofs.holds_cover()): a building model's room's side that
    is no kit wall is the model's only where the model's drawn footprint covers its line; elsewhere it is laid from its words, nothing over the
    model's spans (decision 9, batch D4b, decided by Fable 2026-11-26: the Private Corral 13235's north, a cell from the
    Dunland round house drawn in the middle of its three rooms, "north is still missing a wall", MAPEDIT.1144/1145); `unreached`, when given, gets
    the key of every such side (the header's `model_unreached`)."""
    if legend_house_face(e):
        return True
    if not over:
        return False
    rooms = [r for r in (e.get("a"), e.get("b")) if r]
    kinds = {over.get(r) for r in rooms}
    if kinds & {SHELL, SHELL_STOREY}:
        if _shell_inside(e, rec, rooms, over, reach, open_world):
            if inside is not None:
                inside[key or e.get("key")] = sorted(r for r in rooms if over.get(r) in (SHELL, SHELL_STOREY))
        elif unreached is not None and len(rooms) == 1:
            unreached.add(key or e.get("key"))
        return False
    if kinds & {"building", "storey", "inside"}:
        from bake.side_pieces import side_compose as sc
        if "inside" in kinds:
            return True
        if inside_kit(rec):
            if inside is not None:
                inside[key or e.get("key")] = sorted(r for r in rooms if over.get(r) in ("building", "storey"))
            return False
        if "storey" not in kinds and reach is not None:
            faces = [(r, d) for r, d in ((e.get("a"), e.get("dir_a")), (e.get("b"), e.get("dir_b"))) if r and over.get(r) == "building"]
            known = [reach[f] for f in faces if f in reach]
            if known and not any(known):
                if unreached is not None:
                    unreached.add(key or e.get("key"))
                return False
        return "storey" in kinds or not (rec.get("by") == "words" and rec.get("blocker") in sc.BUILT)
    if rooms and all(r in over for r in rooms):
        return True
    if "entrance" not in rec and (rec.get("blocker") == sk.KIT or rec.get("kit") or rec.get("reason") == "kit_client"):
        built = [r for k, r in (("a", e.get("a")), ("b", e.get("b"))) if r and (e.get("kit_" + k) or {}).get("built")]
        return bool(built) and all(r in over for r in built)
    return False


def model_unseen(world, e, over, rec=None):
    from bake.side_pieces import hold_proofs
    if legend_house_face(e):
        return []
    rooms = world.get("rooms") or {}
    over, faces = over or {}, [r for r in (e.get("a"), e.get("b")) if r]
    return [r for r in faces if not hold_proofs.holder_stands("model", r, over.get(r), air=hold_proofs.bare_in_air(e, r, (rooms.get(r) or {}).get("terrain", "")),
                                                    beside=any(o in over for o in faces if o != r))]


def whole_buildings(inside, building_of):
    """`inside` ({key: the side's own building rooms}, under_model()) with each list grown to its whole building: every room building_of()
    gives the id of one of the list's own rooms (union_rooms() on building_of). The client shows such a wall while the body stands in one of the listed rooms
    (InsideOnly.shows()), and the model is off from any room of it: listed with the side's own room alone, a house's walls stood only round the
    room the body was in (FIX.653, the user 2026-11-25 at 6165: "Miniature draws rooms only for the room the char is standing in"). Two
    models sharing a side are drawn together (drawn_together()): both come off and both shells show, never a shell beside a standing model
    (FIX.768: The Wavecrest Tavern 110566 and the Well-kept House 110630)."""
    return union_rooms(inside, building_of)


def seen_inside(world, inside, laid):
    """`inside` with the rooms in the open air (hold_proofs.open_air(): a ledge under the model's roof) out of the lists of keys `laid`, the
    walls side_pieces.run() lays for a "model" hold no body in the room sees (B5): those walls are the built room's, never shown round a body
    on the open land beside it (15690's camp walls on 96013 the Ledge, one model over both)."""
    from bake.side_pieces import hold_proofs
    rooms = world.get("rooms") or {}
    return {k: [r for r in v if not hold_proofs.open_air((rooms.get(r) or {}).get("terrain", ""))] if k in laid else v for k, v in inside.items()}


def shown_in(passes):
    rooms = defaultdict(set)
    for one in passes:
        pieces = one.get("pieces") or {}
        for key, seen in (one.get("inside") or {}).items():
            if pieces.get(key):
                rooms[key].update(str(room) for room in seen)
    return dict(rooms)


def building_of(houses):
    return {str(r): str(h["rooms"][0]) for h in houses or () for r in h["rooms"]}


def drawn_together(houses, edges):
    """{room: its group's id}: the rooms one model stands over (building_of()), and every two models whose rooms share a side (a party
    wall) one group, so that the walls shown inside (`inside_only`) and the models taken off (MapRoof.holds() on SidePieces.together)
    are the same rooms (FIX.768)."""
    owner = building_of(houses)
    groups = common.UnionFind(key=lambda room: (len(room), room))
    for room, first in owner.items():
        groups.join(room, first)
    for e in edges or ():
        a, b = str(e.get("a", "")), str(e.get("b", ""))
        if a in owner and b in owner:
            groups.join(a, b)
    return {room: groups.find(room) for room in owner}


def table_buildings(table):
    return drawn_together(list(table.get("houses") or ()) + list((table.get("shells") or {}).values()), table.get("edges"))


def union_rooms(inside, building_of):
    """`inside` ({key: rooms}) with every list the union of the whole buildings of its own rooms (`building_of` {room: id}, building_of()): a
    party wall's list holds both houses, each house's other walls its own rooms only. A room with no building stays as itself. The one join
    rule of a building's rooms (whole_buildings()); rooms are never joined by a list naming them together, only by drawn_together()."""
    rooms_of = defaultdict(set)
    for room, owner in building_of.items():
        rooms_of[owner].add(room)
    return {key: sorted(set(rooms).union(*(rooms_of[building_of[r]] for r in rooms if r in building_of))) for key, rooms in inside.items()}


def inside_kit(rec):
    """Whether side record `rec` is a kit wall (or a way through one, its doorway): under a building model it is the room's wall seen from inside
    (under_model()), the model its outside; a course or a fence is not."""
    return rec.get("blocker") == sk.KIT or bool(rec.get("kit")) or rec.get("reason") == "kit_client"


KNOB_DRAWN = ("knob", "free_rock", "water_rock", "abutment_opening")
KNOB_TABLE = os.path.join(PROJECT, "data", "props", "free_mouths.json")


@code_ran.memo()
def knob_width():
    with open(KNOB_TABLE, encoding="utf-8") as handle:
        table = json.load(handle)
    most_x, most_y = table["knob_most"][:2]
    sizes = [(row["bounds"]["x"][1] - row["bounds"]["x"][0], row["bounds"]["y"][1] - row["bounds"]["y"][0]) for row in table["frames"]]
    return min(wide * min(most_x / wide, most_y / tall) for wide, tall in sizes)


def mouth_knobs_of(folder):
    """{(room, side letter): the drawn word} of the cave ways the game draws as the rock with its hole (mouth_seats.json `drawn`, a word of KNOB_DRAWN: the
    bake's one decision, fact wayin.drawn), the unfound ones left out (an unfound way's side looks as any closed side): their
    own face lays no side pieces either, as a laid mouth's (under_mouth(); FIX.548, 106051 W: the side's green bank stood along the line under and before the
    rock). Empty without the file."""
    from bake.planes import mouth_choice, mouth_land
    path = os.path.join(folder, mouth_land.SEATS)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        drawn = secret_faces.shown(json.load(handle), mouth_choice.DRAWN_KEY)
    return {(key.rsplit(":", 1)[0], mouth_land.SIDES.get(key.rsplit(":", 1)[1], "")): row["drawn"] for key, row in drawn.items()
            if row.get("drawn") in KNOB_DRAWN}


def under_mouth(e, laid, ends, west, north, knobs=()):
    """Whether closure side `e` lies in a cave mouth's land (FEAT.224 E12, held "mouth" by side_pieces.run()): the side's line, at a quarter,
    the middle and three quarters of it (`ends`: its two ends in world units), lies in a mouth's footprint, whichever room the side is
    listed under (the cell beyond a lip's mouth is another room's, whose own one-sided closed side lies on the same line) (`laid`: bake/planes/mouth_land.py laid_of(), {(room, side): {(j, i)}} on the fine grid of the land box `west`, `north`): the
    land stage drew that rock (a lip on the side line where the cell beyond is another room's), so the side lays no stones and no course,
    and stays listed. A way's side is never held here (only closed sides), but the side a laid mouth opens in: its own face ("room:dir|",
    the portal's way) is held whatever its kind and line where the footprint covers it (side_pieces.run() lays its course past the footprint,
    mouth_spans(), E21 rule 2): the mouth's terrace, pocket and inset are that way, no enclosure
    of rocks and no heap leaf across the opening (5533 W, 7645 N, re-check 2026-11-12). `knobs` (mouth_knobs_of()): the ways the game draws as
    the small closed rock: their own face is held alike (the rock is that way, no course or bank along the line under it)."""
    from bake.planes.mouth_land import SIDES
    faces_, owners = _mouth_index(laid, knobs)
    face, _, other = str(e.get("key", "")).partition("|")
    if ":" in face and not other and (face.split(":")[0], SIDES.get(face.split(":")[1], "")) in faces_:
        return True
    if not laid:
        return False
    if not ends or e.get("kind") not in ("closed", "void"):
        return False
    from bake.shared.grid import CELL_UNITS, FINE
    (x0, y0), (x1, y1) = ends
    marks = []
    for t in (0.25, 0.5, 0.75):
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        marks.append((int(math.floor((north + 0.5 - y / CELL_UNITS) * FINE)), int(math.floor((x / CELL_UNITS - west + 0.5) * FINE))))
    first = owners.get(marks[0])
    return bool(first) and any(all(i in (owners.get(m) or ()) for m in marks[1:]) for i in first)


@code_ran.memo(8, key=lambda laid, knobs: (id(laid), id(knobs)))
def _mouth_index(laid, knobs):
    """under_mouth()'s reading of `laid` and `knobs`, made once for the same two objects (the pass reads them for every side)."""
    owners = {}
    for i, points in enumerate((laid or {}).values()):
        for pt in points:
            owners.setdefault(pt, set()).add(i)
    return set(laid or ()) | set(knobs or ()), owners


KNOB = "knob"


def mouth_hold(e, laid, knobs, ends, ground, geo):
    """(spans, length) of side `e` held "mouth" (under_mouth()): the spans (u0, u1) of its line a laid mouth's footprint covers (mouth_spans()),
    the one proof of the hold (hold_proofs.holds_cover(), T4; FIX.799: 266 lines were held whole on three marks, the rest of the line open);
    None for a way's own face drawn as the knob (`knobs`: no footprint, the game's rock is the way). `geo`: a callable giving the side's Geo;
    a side with none has no frame on the land and nothing could be laid on it: held whole."""
    from bake.planes.mouth_land import SIDES
    points = mouth_face(e, laid)
    if points is None:
        face, _, other = str(e.get("key", "")).partition("|")
        if ":" in face and not other and (face.split(":")[0], SIDES.get(face.split(":")[1], "")) in set(knobs or ()):
            return None
        points = mouth_points(e, laid, ends, ground.west, ground.north)
    g = geo()
    if g is None:
        return [(0.0, 1.0)], 1.0
    return (mouth_spans(g, points, ground.west, ground.north) if points is not None else []), g.L


def mouth_points(e, laid, ends, west, north):
    """The footprint (fine points) of the laid mouth that holds closed side `e` (under_mouth()'s three marks on its line), None for none."""
    if not laid or not ends:
        return None
    from bake.shared.grid import CELL_UNITS, FINE
    (x0, y0), (x1, y1) = ends
    marks = [(int(math.floor((north + 0.5 - (y0 + (y1 - y0) * t) / CELL_UNITS) * FINE)), int(math.floor(((x0 + (x1 - x0) * t) / CELL_UNITS - west + 0.5) * FINE)))
             for t in (0.25, 0.5, 0.75)]
    return next((points for points in laid.values() if all(m in points for m in marks)), None)


def mouth_face(e, laid):
    """The footprint (fine points) of the laid mouth whose own way's face edge `e` is ("room:dir|", the portal's way), None for any other
    edge (FEAT.224 E21 rule 2: side_pieces.run() holds such a face only over that footprint)."""
    if not laid:
        return None
    from bake.planes.mouth_land import SIDES
    face, _, other = str(e.get("key", "")).partition("|")
    if ":" not in face or other:
        return None
    return laid.get((face.split(":")[0], SIDES.get(face.split(":")[1], "")))


def mouth_spans(g, points, west, north, step=0.25):
    """The spans (u0, u1) of side `g`'s line (its own units from its start) that lie in a mouth's footprint `points` ({(j, i)} on the fine
    grid of the land box `west`, `north`): the side's own 3-mark test made along its whole line (E21 rule 2). Pure."""
    from bake.shared.grid import CELL_UNITS, FINE
    spans, start = [], None
    us = [k * step for k in range(int(math.floor(g.L / step)) + 1)] + [g.L]
    for u in us:
        x, y = g.xy(u, 0.0)
        inside = (int(math.floor((north + 0.5 - y / CELL_UNITS) * FINE)), int(math.floor((x / CELL_UNITS - west + 0.5) * FINE))) in points
        if inside and start is None:
            start = u
        elif not inside and start is not None:
            spans.append((start, u))
            start = None
    if start is not None:
        spans.append((start, g.L))
    return spans


def course_lines(rooms, edges):
    """{(axis, fixed): [(lo, hi, storey, edge)]} of `edges`, the sides that lay a course, by their line on every storey (line_kept())."""
    from bake.side_pieces import side_stretches as stretches
    out = {}
    for e in edges:
        ln = stretches.line_of(rooms, e)
        if ln is not None:
            out.setdefault(ln[0][:2], []).append((ln[1], ln[2], ln[0][2], e))
    return out


def line_kept(rooms, lines, e, together):
    """Whether another room's course in `lines` (course_lines()) stands where edge `e` would and neither can give way to the other: it is of
    another storey, or its rooms are not drawn together with `e`'s (side_stretches.drawn_together()). A rock's side is then left held whole."""
    from bake.side_pieces import side_stretches as stretches
    ln = stretches.line_of(rooms, e)
    return ln is not None and any(min(hi, ln[2]) - max(lo, ln[1]) > stretches.LEAST and not (rooms_of(e) & rooms_of(o))
                                  and (storey != ln[0][2] or not together(e, o)) for lo, hi, storey, o in lines.get(ln[0][:2], ()))


def face_spans(e, rec, laid, ground, geo, least, knobs=(), kept=lambda e: False):
    face = mouth_face(e, laid)
    rock = face is None and knob_face(e, knobs) == KNOB
    if (face is None and not rock) or "enclosure" not in rec or (rock and kept(e)):
        return None
    g = geo()
    if g is None:
        return None
    if rock:
        flank = (g.L - knob_width()) / 2.0
        return [(flank, g.L - flank)] if flank > least else None
    spans = mouth_spans(g, face, ground.west, ground.north)
    return spans if g.L - sum(b - a for a, b in spans) >= least else None


def knob_face(e, knobs):
    from bake.planes.mouth_land import SIDES
    face, _, other = str(e.get("key", "")).partition("|")
    if ":" not in face or other or not knobs:
        return None
    return dict(knobs).get((face.split(":")[0], SIDES.get(face.split(":")[1], "")))


def off_spans(pieces, spans):
    """`pieces` less those reaching into one of `spans` (u0, u1) of their side's line (each its half length `ar` along it). Pure."""
    if not spans:
        return pieces
    return [p for p in pieces if not any(p.u + p.ar > a and p.u - p.ar < b for a, b in spans)]


TREE_REACH = 0.4


def building_laid_of(folder):
    """The footprints of the buildings stood at a way's side (mouth_seats.json `buildings`, bake/planes/building_fronts.py: the land laid or the room's
    floor levelled under the model, `laid`) as {(room, side letter): {(j, i)}}, read once for side_pieces.run() (off_rows())."""
    import json
    import os
    from bake.planes import mouth_land
    path = os.path.join(folder, mouth_land.SEATS)
    if not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as handle:
        rows = json.load(handle).get("buildings") or {}
    wanted = {(key.rsplit(":", 1)[0], mouth_land.SIDES.get(key.rsplit(":", 1)[1], "")) for key in rows}
    return {key: points for key, points in mouth_land.laid_of(path).items() if key in wanted}


def off_rows(pieces, rows, ground, counts=None):
    """`pieces` less those standing on a building's footprint (`rows`: building_laid_of(), fine points of the land box `ground.west`,
    `ground.north`), each by its reach (its visible radius; a tree by its crown, TREE_REACH of its height), whichever side laid them: nothing of
    a side, a forest's tree or an entrance's thicket, stands in or through the house the bake stood at a way (FIX.539: 101718's hobbit home
    stood inside its room, a tree of the hill's side beyond and the way's own thickets through it). A piece lifted off the land (a canopy's
    crown) stays. `counts` gets the dropped under "off_building_rows". Pure but for `counts`."""
    if not pieces or not rows:
        return pieces
    from bake.shared.grid import CELL_UNITS, FINE
    held = set().union(*rows.values())
    step = CELL_UNITS / FINE

    def on_row(p):
        reach = max(p.wr, TREE_REACH * p.h if p.mesh == "tree" else 0.0)
        i0, i1 = (int(math.floor((x / CELL_UNITS - ground.west + 0.5) * FINE)) for x in (p.x - reach, p.x + reach))
        j0, j1 = (int(math.floor((ground.north + 0.5 - y / CELL_UNITS) * FINE)) for y in (p.y + reach, p.y - reach))
        for j in range(j0, j1 + 1):
            for i in range(i0, i1 + 1):
                if (j, i) in held:
                    x = min(max(p.x, (i / FINE + ground.west - 0.5) * CELL_UNITS), (i / FINE + ground.west - 0.5) * CELL_UNITS + step)
                    y = min(max(p.y, (ground.north + 0.5 - (j + 1) / FINE) * CELL_UNITS), (ground.north + 0.5 - j / FINE) * CELL_UNITS)
                    if math.hypot(p.x - x, p.y - y) < reach or (x == p.x and y == p.y):
                        return True
        return False
    kept = [p for p in pieces if p.lift > 0 or not on_row(p)]
    if counts is not None:
        counts["off_building_rows"] += len(pieces) - len(kept)
    return kept


def row_spans(g, rows, ground):
    if not rows:
        return []
    out = []
    for n in range(int(g.L / 0.5)):
        x, y = g.xy(n * 0.5 + 0.25, 0.0)
        if not off_rows([SimpleNamespace(x=x, y=y, wr=0.5, h=0.0, mesh="", lift=0.0)], rows, ground):
            out.append((n * 0.5, n * 0.5 + 0.5))
    return out


def mouth_ends(world, e):
    """The two ends of edge `e`'s line in world units (coarse_bodies.stretch_of(), plan to world as side_pieces.plan_to_world()), None for none."""
    from bake.coarse_plan import plan_world as pw
    from bake.shared.grid import CELL_UNITS as CELL
    pq = pw.stretch_of(world["rooms"], e)
    return None if pq is None else tuple((p[0] * CELL - CELL / 2.0, p[1] * CELL - CELL / 2.0) for p in pq)


def mouth_laid_of(folder):
    """The cave mouths' footprints of a bake folder (bake/planes/mouth_land.py laid_of() on its mouth_seats.json), read once for side_pieces.run(); a
    course gate's hut (course_faces_of()) is no mouth: its side is the course with the gate in it, laid (FIX.569)."""
    import os
    from bake.planes import mouth_land
    course = course_faces_of(folder)
    return {key: points for key, points in mouth_land.laid_of(os.path.join(folder, mouth_land.SEATS)).items() if key not in course}


def course_faces_of(folder):
    """{(room, side letter)} of the buildings stood behind a course gate (mouth_seats.json `buildings` rows with `course`, bake/planes/building_fronts.py
    COURSE_GAP past the line, FIX.569): their own side is the land's course and its gate, never held for the hut nor cleared off its land."""
    import json
    import os
    from bake.planes import mouth_land
    path = os.path.join(folder, mouth_land.SEATS)
    if not os.path.exists(path):
        return set()
    with open(path, encoding="utf-8") as handle:
        rows = json.load(handle).get("buildings") or {}
    return {(key.rsplit(":", 1)[0], mouth_land.SIDES.get(key.rsplit(":", 1)[1], "")) for key, row in rows.items() if row.get("course")}


def own_rows(rows, e, course):
    """`rows` (building_laid_of()) less a course gate's hut on side `e`'s own face (`course`: course_faces_of()): its terrace reaches the line,
    where the course and the gate stand (FIX.569); every other building's footprint keeps its side's pieces off it."""
    from bake.planes.mouth_land import SIDES
    if not rows or not course:
        return rows
    mine = {(str(e.get(f)), SIDES.get(str(e.get("dir_" + f) or ""), "")) for f in ("a", "b") if e.get(f)}
    return {k: v for k, v in rows.items() if not (k in course and k in mine)}


def twin_unseen(storeys, e, twin):
    """The rooms of edge `e` with which no room of its twin edge `twin` is drawn (side_miniature.drawn_with(), `storeys` its recorded_storeys()):
    a cellar drawn on its house's rectangle (6169 A Storage Cellar under 6168 A Cozy Bedroom) sees none of the house's walls on its line, and
    the house none of the cellar's."""
    from bake.side_pieces import side_miniature
    theirs = [r for r in rooms_of(twin) if r not in rooms_of(e)]
    return [r for r in rooms_of(e) if theirs and not any(side_miniature.drawn_with(storeys or {}, t, r) for t in theirs)]


def way_unseen(world, e, way):
    """Whether exit `way` (a corridor or an edge) is no way through side `e`: a room of the way (not `e`'s) is drawn with no room of `e`
    (side_miniature.drawn_with(), world["mini_storeys"]: another storey of one miniature; a room of the land, of no storey, is drawn with any).
    A cellar drawn on its house's rectangle (6169 under 6168, 9175 under 9174) is drawn alone, so the house's doors on the same line (6168's to
    6166, 9174's out to the land) are never walked through the cellar's wall: that wall stands whole, with no door-wide gap, as any closed side
    with no exit (B5 gaps, 2026-11-28). The one rule of side_kits.lay()'s twin gap (same_place()), a course's cleared ways (side_pieces.run()),
    a small room's ways and T3 (in_way()); bake/tools/closed_opened_census.py counts the gaps it leaves (gap_unseen_way)."""
    from bake.side_pieces import side_miniature
    storeys, mine = world.get("mini_storeys"), rooms_of(e)
    return bool(storeys) and any(not any(side_miniature.drawn_with(storeys, t, r) for r in mine) for t in rooms_of(way) - mine)


def untwinned(sides, by_key, over, rooms=None, storeys=None):
    """{key: record} of the twin sides (side_compose's `same_as`: two rooms on one line) whose twin will not stand for their room, each without
    its `same_as`, laid as its own side, or that room loses its wall (B5, hold_proofs.holder_stands(): a twin holds a side only standing at the
    room's floor): the twin is under a model (under_model(): never laid) while their own room is not (Fornost Erain 3857's east, the twin of
    116181's west under the cottage model at 3856), or the twin's rooms stand more than FLOOR_AGREE under their room (below(), `rooms` {id:
    {floor}}: a tower's top 117951 over its inside 117950, whose walls stand at the inside's floor; not a room in the open air, aired(): the
    land's), or the twin's rooms are not drawn with their room (twin_unseen(), `storeys` side_miniature.recorded_storeys(): another storey of one
    miniature). Only a side with a course or wall to lay (`blocker`): a reason's stays the twin."""
    rooms = rooms or {}
    return {k: {x: v for x, v in rec.items() if x != "same_as"} for k, rec in sides.items() if rec.get("same_as") and k in by_key and "blocker" in rec
            and rec["same_as"] in by_key and ((over and under_model(by_key[rec["same_as"]], sides.get(rec["same_as"]) or {}, over)
                                              and not under_model(by_key[k], rec, over)) or ((below(rooms, by_key[k], by_key[rec["same_as"]])
                                                                                            or twin_unseen(storeys, by_key[k], by_key[rec["same_as"]])) and not aired(rooms, by_key[k])))}


def aired(rooms, e):
    """Whether every room of edge `e` is in the open air (hold_proofs.open_air(); `rooms` {id: {terrain}}): its side is the land's."""
    from bake.side_pieces import hold_proofs
    return all(hold_proofs.open_air((rooms.get(r) or {}).get("terrain", "")) for r in rooms_of(e))


def scale_of(world, e):
    """The scale edge `e` is laid at: the smallest of its faces' rooms drawn smaller than their cell in the world (world["scales"]), 1.0 for none
    and for a land body's edge (coarse_bodies.LINE_BODIES: on the cell's line at full size, coarse_bodies.on_line())."""
    from bake.coarse_plan import plan_world as pw
    if str(e.get("coarse") or "").split(":")[0] in pw.LINE_BODIES:
        return 1.0
    scales = world.get("scales") or {}
    return min([scales[r] for r in rooms_of(e) if r in scales] or [1.0])


FRONT_MOST = 0.6


def is_front(e):
    """Whether way `e` is a miniature's open front: its Portal looks "window" (SpaceEntries.front_look(), the way walked in from the room outside)
    and no door hangs in it (a door's leaf is as wide as the door: a wider gap left open slits beside it, 117674 south's kit door, 2026-11-27)."""
    return ((e.get("portal") or {}).get("look") or "") == "window" and not e.get("door")


def front_width(world, e, width, length):
    """The entrance width (in the side's room units, side_compose's `width`) of edge `e` on a stretch `length` world units long: `width` as
    planned, but a miniature's open front (is_front(): the way walked in from the room outside it, no door in it) opens
    at the larger face's scale, not at the miniature's (scale_of(), the scale the side is laid at): as wide in the world as the full room's door,
    `width` times that scale over the side's, at most FRONT_MOST of the side. FIX.663, the coordinator's pick 2026-11-27 (the user: "pick one,
    I will check later"): The Grey Havens 1616 west into the Elven Village's window 1699 at a third: its knee-high wall's gate was a third of
    a door wide, a slot nobody reads as the way in from the street."""
    s = scale_of(world, e)
    if not is_front(e) or s >= FULL:
        return width
    scales = world.get("scales") or {}
    big = max(scales.get(r, 1.0) for r in rooms_of(e))
    return round(max(width, min(width * big / s, FRONT_MOST * length / s)), 2)


def virtual(P, g, s):
    """Side `g` in room units: as long and as deep as `g` over the room's scale `s`, about the same middle, on the same line."""
    lv = g.L / s
    mx, my = g.xy(g.L / 2.0, 0.0)
    p, q = (mx - g.dx * lv / 2.0, my - g.dy * lv / 2.0), (mx + g.dx * lv / 2.0, my + g.dy * lv / 2.0)
    return P.Geo(g.key, p, q, (g.nx, g.ny), g.lo / s, g.hi / s, g.course, g.lo_t / s, g.lo_t / s + lv, g.forward).seen(g.look)


def in_units(P, g, gv, rec, s):
    """Composed record `rec` of side `g` as laid on its room-unit side `gv`: its points (the joins' corners, the entrance) moved with the side. Its
    lengths along the side (the secondary stretches' `from` and `to`, a join's `units`, the entrance's width, an arch's flank) are a cell side's
    units already (side_compose lays a run cell by cell, `at` a cell long), which is what the room-unit side is in: they stay as composed (FIX.666:
    divided by the scale, 3983 south's field fence ran 8 units past its 1.5-unit side, across Fornost 3952's north exit)."""
    out = dict(rec)
    if rec.get("joins"):
        out["joins"] = [dict(j, corner=[(c + P.PLAN_SHIFT) / P.CELL for c in moved(g, gv, P.plan_to_world(j["corner"]), s)]) for j in rec["joins"]]
    if rec.get("entrance") and rec["entrance"].get("at"):
        at = rec["entrance"]["at"]
        out["entrance"] = dict(rec["entrance"], at=[c + P.PLAN_SHIFT for c in moved(g, gv, (at[0] - P.PLAN_SHIFT, at[1] - P.PLAN_SHIFT), s)])
    return out


def moved(g, gv, pt, s):
    """World point `pt` of side `g`, where it stands on the room-unit side `gv` (its offsets along and across over the scale `s`)."""
    u, v = g.uv(pt[0], pt[1])
    return gv.xy(u / s, v / s)


class Scaled:
    """The land under side `g` as seen from its room-unit side `gv` (virtual()): a point of `gv`'s frame reads the land at the point of `g` it shrinks
    onto, and its height over `z0` (the land at the side's middle) over the scale `s`, so the room-unit side is the real one grown by 1 / `s` about
    its middle in all three directions: what stands there, shrunk back (shrink()), stands on the real land. `ground` is the support surface
    (bake/side_pieces/support.py, FIX.792): the drawn land, which the planes hold at a drawn floor's level over its outline, so a room drawn on its
    plate stands level on it with no level of its own here; a floor NUMBER as the ground (B5's `floor`) hung the side over fallen land."""

    def __init__(self, ground, g, gv, s):
        self.ground, self.g, self.gv, self.s = ground, g, gv, s
        self.mid = float(ground.at(*g.xy(g.L / 2.0, 0.0)))
        self.z0 = self.mid
        self.cuts, self.closed, self.sheet = getattr(ground, "cuts", None), getattr(ground, "closed", None), None
        self.scaled_of = ground

    def real(self, X, Y):
        u, v = self.gv.uv(np.asarray(X, float), np.asarray(Y, float))
        return self.g.xy(u * self.s, v * self.s)

    def at(self, X, Y):
        return self.z0 + (self.ground.at(*self.real(X, Y)) - self.mid) / self.s

    def water_at(self, X, Y):
        """The water's sheet over the room-unit land: as far over `at()` as the real sheet is over the real land where the point shrinks onto, over
        the scale (a side standing level at its floor keeps the depth of the water over the land under it: in_water() reads the same, T9)."""
        RX, RY = self.real(X, Y)
        return self.at(X, Y) + (self.ground.water_at(RX, RY) - self.ground.at(RX, RY)) / self.s

    def cut_span(self, X, Y):
        low, high = self.ground.cut_span(*self.real(X, Y))
        return self.z0 + (low - self.mid) / self.s, self.z0 + (high - self.mid) / self.s

    def cut_at(self, X, Y):
        return self.ground.cut_at(*self.real(X, Y))


def in_way(world, e, way, g=None):
    """Whether a piece of side `e` must keep out of the way of exit `way` (a corridor or a bridge's, T3 and T9): always where `e` is a full room's;
    where `e` is laid at a room's scale, its own rooms' ways and a way across its own line (crosses(), `g` the side): another room's way (a full
    room's, a bridge's, a neighbouring house's) runs up to the small room's side, where the small room is drawn (a miniature village in the field
    a road enters, the houses at a bridge's end, two huts back to back), not through it; but a way on the side's own stretch (a room drawn on the
    same rectangle, or on the same line, with a way where this room's side is closed) is walked through it, so no wall stands across it. The sides of the room a way
    leads into (the way's `to`) are walked into, never across it: their own way keeps its doorway clear (the far wall of a cottage drawn smaller
    than the way is long, 105510 at the courtyard 105508's way north, once MAPEDIT.953 gave such rooms their walls). Never the way of a room
    not drawn with `e`'s (way_unseen(): a house's door over its cellar's wall)."""
    if way_unseen(world, e, way):
        return False
    if scale_of(world, e) >= FULL:
        return True
    if rooms_of(e) & rooms_of(way):
        return True
    return way.get("to") not in rooms_of(e) and g is not None and crosses(g, way)


def storey_apart(world, e, way):
    """Whether way `way` (a corridor or an edge) runs on another storey than side `e`: every room of the way (not `e`'s) stands a way's storey
    from every room of `e` (coarse_bodies.way_apart(), the one rule), so the way never crosses the wall (the coordinator's rule, 2026-12-03, from FIX.834's batch 1: a closed face counts against a
    way only on the way's own storey; 101441 west, the Tower Workshop a storey up over the Dusty Hall's way, the user's own miniature; 102847
    east, Angmar's keep balcony over the Burning Stakes). False where a floor is unknown."""
    from bake.coarse_plan import plan_world as pw
    every = dict(world.get("plates") or {}, **(world.get("rooms") or {}))
    mine = [every.get(r) for r in rooms_of(e)]
    theirs = [every.get(r) for r in rooms_of(way) - rooms_of(e)]
    return bool(mine) and bool(theirs) and all(pw.way_apart(a, b) for a in mine for b in theirs)


def stand_of(world, rid):
    """(west, south, east, north) in cells of room `rid` where the game draws it (world["stands"], side_city.stands_of()), else its own cell; None
    for a room the world does not hold."""
    st = (world.get("stands") or {}).get(rid)
    if st is not None:
        return tuple(st[:4])
    r = world["rooms"].get(rid) or (world.get("plates") or {}).get(rid)
    return None if r is None else (r["x"] - 0.5, r["y"] - 0.5, r["x"] + 0.5, r["y"] + 0.5)


def same_place(world, e, way):
    """Whether exit `way` is a way of a room drawn on the rectangle of a room of side `e`, on its floor (two rooms the layout draws as one
    place: a twin, FIX.532): that way is a real exit of the place the wall stands in, so the wall opens for it (side_kits.lay()). A room
    beside it, a way's storey apart (coarse_bodies.way_apart(), the one rule), on another storey of its miniature (way_unseen()) or unknown to the
    world is another place."""
    from bake.coarse_plan import plan_world as pw
    if way_unseen(world, e, way):
        return False
    every = dict(world.get("plates") or {}, **world["rooms"])
    return any(pw.rects_share(stand_of(world, mine), stand_of(world, other), STAND_TOUCH) and not pw.way_apart(every.get(mine), every.get(other))
               for mine in rooms_of(e) for other in rooms_of(way) - rooms_of(e))


STAND_TOUCH = 0.01


ON_LINE = 0.25


def crosses(g, way):
    """Whether exit `way` runs across side `g`: its axis along the side's normal, its middle on the side's line within the side's stretch."""
    if abs(way["ax"] * g.nx + way["ay"] * g.ny) < 0.9:
        return False
    u, v = g.uv(way["cx"], way["cy"])
    return abs(v) < ON_LINE and -way["hw"] < u < g.L + way["hw"]


def through(gv, w, m):
    """Whether way `w` (in room units) crosses room-unit side `gv` within the doorway of the side's own corridor `m`."""
    return crosses(gv, w) and abs(gv.uv(w["cx"], w["cy"])[0] - m["u"]) < m["hw"]


def on_own(gv, w, mine):
    """Whether way `w` (in room units) crosses room-unit side `gv` within the side's own entrance (`mine`, its corridor): a twin's way through
    the same doorway (two rooms drawn on one rectangle, each with its way there), which the side's own gap and doorway keep (doorway_clear())."""
    return any(through(gv, w, m) for m in mine)


def doorway_clear(gv, mine, ways):
    """The side's own corridors `mine` each as clear as the clearest way of `ways` through its doorway (FIX.949: one doorway, one opening; a
    twin's leaf hangs in it, so the own way clears to the twin's LEAF_CLEAR_H and the twin's way is the own one, on_own()), and as wide as every way
    through it reaches: a full room's way through a small room's doorway is wider than the doorway (T3, 22317 east in the way 20817 east)."""
    from bake.side_pieces import way_clear
    out = []
    for m in mine:
        shared = [w for w in ways if through(gv, w, m)]
        out.append(dict(m, h=min([m.get("h", way_clear.CLEAR_H)] + [w.get("h", way_clear.CLEAR_H) for w in shared]),
                        hw=max([m["hw"]] + [abs(gv.uv(w["cx"], w["cy"])[0] - m["u"]) + w["hw"] for w in shared])))
    return out


def rooms_of(e):
    """The rooms of edge or way `e` (its faces, else its key's)."""
    return {r for r in ((e.get("a"), e.get("b")) if "a" in e else side_key.rooms_of(e.get("key") or "")) if r}


def grown(g, gv, w, s):
    """Way (or bridge) `w` near side `g` as seen on its room-unit side `gv`: its middle moved with the side, its width, length and the height a piece
    in it may have over the scale (the real way stays as clear; a small room's way is as clear as a full room's in its own units: side_pieces.exit_way())."""
    x, y = moved(g, gv, (w["cx"], w["cy"]), s)
    from bake.side_pieces import way_clear
    return dict(w, cx=x, cy=y, hw=w["hw"] / s, hl=w["hl"] / s, h=w.get("h", way_clear.CLEAR_H) / s, **({"w": w["w"] / s} if "w" in w else {}))


def shrink(g, ps, s, z0):
    """Pieces laid on the room-unit side of `g` (virtual(), on Scaled land), shrunk by the scale `s` onto `g` itself about its middle and the land's
    height `z0` there: places and sizes, heights, depths, lifts and the height each stands at."""
    for p in ps:
        p.deep, p.moved = p.deep * s, p.moved * s
        p.u, p.v, p.r, p.wr, p.ar, p.h, p.lift = p.u * s, p.v * s, p.r * s, p.wr * s, p.ar * s, p.h * s, p.lift * s
        p.z = z0 + (p.z - z0) * s
        p.under = None if p.under is None else z0 + (p.under - z0) * s
        p.x, p.y = g.xy(p.u, p.v)
    return ps


def lay(P, world, e, g, rec, ground, near, counts, failures, models=frozenset(), left=None, gaps=None, over=None, yielded=()):
    """lay_at(), one course on the support surface (FIX.792: no course per floor number). None as lay_at()."""
    return lay_at(P, world, e, g, rec, ground, near, counts, failures, models, left, gaps, over, yielded)


def room_units_side(P, world, e, g, rec, ground, near):
    """(the room-unit side frame, its record, its Scaled land, its ways in room units) of edge `e`'s side `g` at the room's scale: what lay_at()
    lays on, and what side_pieces.kit_bare() asks side_kits.stands() on (one place for both)."""
    s = scale_of(world, e)
    gv = virtual(P, g, s)
    rv = in_units(P, g, gv, rec, s)
    land = Scaled(ground, g, gv, s)
    slabs = {k: dict(f, slab=land.mid + (f["slab"] - land.mid) / s) for k, f in (rv.get("faces") or {}).items() if "slab" in f}
    if slabs:
        rv = dict(rv, faces=dict(rv["faces"], **slabs))
    if rv.get("walk"):
        rv = dict(rv, walk=dict(rv["walk"], height=land.z0 + (rv["walk"]["height"] - land.mid) / s))
    mine = [w for w in [P.corridor_of(gv, rv, leaf=P.leaf_way(world, e)) if "entrance" in rv else None] if w]
    if is_front(e):
        mine = [dict(w, hw=max(w["hw"], w["w"] / 2.0)) for w in mine]
    others = [grown(g, gv, w, s) for w in near if w["key"] != g.key and in_way(world, e, w, g)]
    own = doorway_clear(gv, mine, others) + [w for w in others if not on_own(gv, w, mine)]
    return gv, rv, land, own


def ways_beside(world, e, g, gv, near, s):
    """The ways of other rooms at side `g` of edge `e` that its course does not clear (in_way() False) though they are drawn with it, on its
    room-unit side `gv`."""
    return [grown(g, gv, w, s) for w in near if w["key"] != g.key and not in_way(world, e, w, g) and not way_unseen(world, e, w)]


def kit_index(P, ways):
    """side_pieces' corridor index (by cell) of `ways`."""
    index = {}
    for w in ways:
        index.setdefault((int(math.floor(w["cx"] / P.CELL)), int(math.floor(w["cy"] / P.CELL))), []).append(w)
    return index


def lay_at(P, world, e, g, rec, ground, near, counts, failures, models=frozenset(), left=None, gaps=None, over=None, yielded=()):
    """The pieces of edge `e`'s composed record `rec` on side `g`, at the room's scale (scale_of()): (pieces, main kind), or None where this side is
    laid as a full room's (a coarse body's or a canopy's side: the land's and a tree's, not the room's). Laid as side_pieces.run() lays a side, on
    the room-unit side over Scaled land, then shrunk; `near`: the ways near the real side (side_pieces.exit_way()), kept clear after; T0 and T8's gap along
    the room-unit side go into `failures`; `left`, a list, gets the spans a kit wall leaves clear for other rooms' ways (side_kits.lay()); `gaps`, a
    dict, the widest gap left on the room-unit side by its key; `yielded` [(lo, hi)], the stretches of the real side another key owns: a kit wall
    tiles up to them on the room-unit side (side_kits.lay())."""
    from bake.side_pieces import side_bodies as sb
    s = scale_of(world, e)
    if s >= FULL or sb.body_of(rec) or rec.get("blocker") == cn.CANOPY:
        return None
    gv, rv, land, own = room_units_side(P, world, e, g, rec, ground, near)
    rng = random.Random(P.seed_of(g.key, "pieces"))
    if rec.get("blocker") == sk.KIT:
        index = kit_index(P, own)
        clear = []
        ps = shrink(g, sk.lay(P, gv, rv, land, index, clear, over, lambda w: same_place(world, e, w), lambda w: storey_apart(world, e, w),
                           [(lo / s, hi / s) for lo, hi in yielded]), s, land.z0)
        if left is not None:
            left.extend((lo * s, hi * s) for lo, hi in clear)
        counts["small_kit_sides"] += 1
        return ps, sk.KIT
    if "blocker" in rec:
        main = rec["blocker"]
        ps = P.lay_side(gv, rng, rv, False)
    else:
        main = rec["enclosure"]["kind"] if rec["enclosure"]["kind"] in P.SPEC else P.DEFAULT_KIND
        ps = fr.lay_enclosure(P, gv, rng, rv)
    ps = sw.nudge_dry(gv, ps, land, counts)
    ps, _ = P.clear_ways(ps, own, land)
    ps, _ = P.stand_across(gv, land, ps, counts)
    ps, _ = P.clear_ways(ps, own, land)
    ps, _ = sw.out_of_water(ps, land)
    floor = P.rise.floor_of(world, e)
    floor = None if floor is None else land.z0 + (floor - land.z0) / s
    ps, _ = P.clear_ways(P.rise.raised(P, gv, ps, land, floor), own, land)
    beside = ways_beside(world, e, g, gv, near, s)
    doorway = P.exempt_spans(gv, [w for w in beside if crosses(gv, w)]) if "entrance" in rec else []
    ps, left = (ps, 0.0) if fr.free_arch(rec) else \
        P.close_side(gv, rng, main, ps, land, own, counts, (sw.wet_spans(gv, land) if main not in sw.HAND_WET_KINDS else []) + doorway,
                     rec.get("by") == "hand", None, floor, beside)
    ps, _ = sw.out_of_water(ps, land)
    if gaps is not None:
        gaps[g.key] = left
    if left >= gap_rule.GAP_MOST:
        failures["T8" if "entrance" in rec else "T0"].append((g.key, round(left * s, 2)))
    framing = "entrance" in rec and not sb.under_model(g.key, counts, models)
    if framing and not fr.frame_stands(rv, ps, P.entrance_gap(gv, rv)[0]):
        counts["frames_unstood"] += 1
    elif framing:
        fp, tags = fr.frame_pieces(P, gv, rng, fr.as_laid(rv, e.get("door"), main), main)
        fp = fr.stand_frame(P, land, fp, fr.gate_course(ps, *P.entrance_gap(gv, rv), tags))
        fp, _ = P.clear_ways(fp, [w for w in own if w["key"] != g.key], land)
        fp, _ = sw.out_of_water(fp, land)
        ps = ps + fp
        for t in tags:
            counts["entrance_" + t] += 1
        counts["entrances"] += 1
    ps = shrink(g, ps, s, land.z0)
    counts["small_sides"] += 1
    return ps, main


def land_closed(P, world, e, g, ground):
    """gap_rule.land_closed() along side `g` of edge `e`: the spans the land closes, judged on the room-unit side for a side laid at a room's
    scale (as lay() closed it: the land as the room sees it), in `g`'s own units."""
    s = scale_of(world, e)
    if s >= FULL:
        return gap_rule.land_closed(ground, g.xy, np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5))
    gv = virtual(P, g, s)
    return [(a * s, b * s) for a, b in gap_rule.land_closed(Scaled(ground, g, gv, s), gv.xy, np.arange(0.25, gv.L, 0.5), np.arange(gv.lo, gv.hi + 0.01, 0.5))]


def room_units(world, entrances):
    """The `entrances` rows (side_bodies.entrances_of()) with each face's `along` of a room drawn smaller than its cell in its own units: the
    world units from its side's middle over its rectangle's extent along that side (the room's view spans a cell's 16 units over its rectangle).
    Room b's own (`along_b`, the row's sixth) is written where b is such a room."""
    scales, rooms, plates = world.get("scales") or {}, world["rooms"], world.get("plates") or {}
    for key, row in entrances.items():
        along = [row[0], row[5] if len(row) > 5 else row[0]]
        faces = side_key.sides_of(key)
        for i, (rid, side) in enumerate(faces):
            room = rooms.get(rid) or plates.get(rid)
            if rid not in scales or not room or "rect" not in room:
                continue
            x0, y0, x1, y1 = room["rect"]
            extent = (x1 - x0) if side in ("north", "south") else (y1 - y0)
            if extent <= 0:
                continue
            if i == 0:
                row[0] = round(along[0] / extent, 3)
                if len(faces) > 1 and len(row) == 5:
                    row.append(along[1])
            elif len(row) >= 5:
                row[5:] = [round(along[1] / extent, 3)]
    return entrances


def bridge_box(room, along_x):
    """A bridge room's way (side_pieces.bridges_of()): (middle x, y, half width, half length). On its cell, or on its own rectangle (`rect`, a room drawn
    smaller than its cell, FEAT.210: 116924's deck in half a cell): the approach as wide across the deck, in proportion to the room's half
    extent across it, as a full room's (BRIDGE_HALF_W of a cell's half), so the room's own sides beside the deck stay out of it as a full room's;
    as long as the room's half extent along and the near half of each bank."""
    from bake.shared.grid import CELL_UNITS as CELL
    from bake.side_pieces import way_clear
    if "rect" not in room:
        return room["x"] * CELL, room["y"] * CELL, way_clear.BRIDGE_HALF_W, way_clear.BRIDGE_HALF_LEN
    x0, y0, x1, y1 = room["rect"]
    cx, cy = (x0 + x1) / 2.0 * CELL - CELL / 2.0, (y0 + y1) / 2.0 * CELL - CELL / 2.0
    half_x, half_y = (x1 - x0) * CELL / 2.0, (y1 - y0) * CELL / 2.0
    across, along = (half_y, half_x) if along_x else (half_x, half_y)
    return cx, cy, way_clear.BRIDGE_HALF_W * across / (CELL / 2.0), along + way_clear.BRIDGE_HALF_LEN - CELL / 2.0


def deck_along_x(dirs):
    """Whether a bridge room with compass exits `dirs` (names) runs east-west: its deck's way (surface_plates.read_rooms()'s rule, and
    side_pieces.bridges_of()'s)."""
    ew = "east" in dirs or "west" in dirs
    return ew and not ("north" in dirs and "south" in dirs and not ("east" in dirs and "west" in dirs))


def parapet_sides(dirs):
    """The sides of a bridge room with compass exits `dirs` that its deck's parapet holds (deck_sides()): the two across its way."""
    return ("north", "south") if deck_along_x(dirs) else ("east", "west")


def deck_sides(bridges, edges):
    """The closed sides along a bridge's deck, which the bridge draws itself (held "bridge" by side_pieces.run(), the way a city draws its walls):
    of each bridges_of() way, the room's closed or void sides across its way's axis, not its ends. Its words' "low walls that rise on either side"
    are the parapet, which the bridge prop draws (BridgeArch); the side pieces lay no block there. {key}"""
    across = {}
    for b in bridges:
        if b.get("approach"):
            continue
        rid = str(b["key"]).split(":", 1)[1]
        across[rid] = ("north", "south") if b["ax"] else ("east", "west")
    out = set()
    for e in edges:
        if e.get("kind") not in ("closed", "void"):
            continue
        for rk, dk in (("a", "dir_a"), ("b", "dir_b")):
            if e.get(dk) in across.get(str(e.get(rk)), ()):
                out.add(e["key"])
    return out


def span_rooms():
    with open(keyed_table.path_of(BRIDGES), encoding="utf-8") as handle:
        return {str(row["map_id"]) for row in json.load(handle)["rooms"].values() if row.get("role") == "span"}


def span_sides(edges, spans):
    exits = defaultdict(set)
    for e in edges:
        for rk, dk in (("a", "dir_a"), ("b", "dir_b")):
            if str(e.get(rk)) in spans and e.get("kind") not in ("closed", "void") and e.get(dk) in LEVEL:
                exits[str(e[rk])].add(e[dk])
    across = {rid: parapet_sides(dirs) for rid, dirs in exits.items() if dirs <= {"north", "south"} or dirs <= {"east", "west"}}
    return {e["key"]: str(e[rk]) for e in edges if e.get("kind") in ("closed", "void")
            for rk, dk, ck in (("a", "dir_a", "closure_a"), ("b", "dir_b", "closure_b"))
            if e.get(dk) in across.get(str(e.get(rk)), ()) and (e.get(ck) or {}).get("open_by") == "bridge"
            and all((e.get(c) or {}).get("kind", "none") == "none" for c in ("closure_a", "closure_b"))}


def deck_spans(bridges, e, g):
    """FIX.799 E4: the spans (u0, u1) along side `e`'s line (Geo `g`) a bridge's deck runs, whose parapet its prop draws (deck_sides(): the
    bridge's held sides): of each bridges_of() deck (not an approach) of the side's rooms that runs along the line, its length either side of
    its middle. hold_proofs.holds_cover() proves the hold by them."""
    out = []
    for b in bridges:
        if b.get("approach") or str(b["key"]).split(":", 1)[1] not in (str(e.get("a")), str(e.get("b"))):
            continue
        if abs(b["ax"] * g.dx + b["ay"] * g.dy) < 0.7:
            continue
        u = g.uv(b["cx"], b["cy"])[0]
        out.append((u - b["hl"], u + b["hl"]))
    return out


def emptied(P, g, rec, kind, ground, counts, floor=None, k=1.0):
    """The pieces of a small room's side whose own pieces all fell (FEAT.210, 297 the Nan Duin's river edges; the study of 2026-11-11, cause B):
    the shore's fine course on the side's line, each piece moved to the dry land of its band (side_water.nudge_dry()), as a full side whose
    band lies under water (S4b B7). [] where the land closes it or no piece finds dry footing."""
    if P.sb.land_closes(P, g, ground):
        return []
    rng = random.Random(P.seed_of(g.key, "emptied"))
    ps = P.sw.nudge_dry(g, P.lay_course(g, rng, rec.get("fine") or kind if (rec.get("fine") or kind) in P.SPEC else P.DEFAULT_KIND, 0.0, g.L), ground, counts)
    ps, _ = P.stand(ground, ps, side=g)
    ps, _ = P.sw.out_of_water(P.rise.raised(P, g, ps, ground, floor, k), ground)
    counts["small_emptied_relaid"] += 1 if ps else 0
    return ps


def settle(P, g, rec, laid, kind, ground, counts, floor=None, k=1.0):
    """A small room's side as side_pieces.run() keeps it: (pieces, how). A closed side whose own pieces all fell runs the full side's chain (K2):
    the shore's course on its dry line (emptied()); else `land` where the land closes it, `water` where the water covers its whole line, else
    `small_room`. A way's empty side keeps `small_room` (its doorway is the room's). `how` "" where pieces stand."""
    if laid:
        return laid, ""
    if "entrance" in rec or "blocker" not in rec:
        return [], "small_room"
    laid = emptied(P, g, rec, kind, ground, counts, floor, k)
    if laid:
        return laid, ""
    return [], "land" if P.sb.land_closes(P, g, ground) else "water" if P.sw.wholly_wet(g, ground) else "small_room"


def up_tree(world, e):
    """Whether a face of edge `e` is a room up a tree (side_canopy's aloft rooms: found.json bake.aloft, RoomFacts.canopy_of())."""
    aloft = world.get("aloft")
    aloft = cn.aloft_rooms() if aloft is None else aloft
    return any(r in aloft for r in (e.get("a"), e.get("b")) if r)


BARRIER_WORDS, LANDFORM_WORD_KINDS = ("hedgerow", "bramble", "drystone_wall", "ruined_wall", "fence"), ("gully", "ditch", "bank", "ridge", "dune")


def barrier_first(named):
    """`named` without the landforms when a barrier the words name stands in it: a hedge or briar that bars the way draws as itself, not as the gully
    beside it (FIX.490: the weights were a seeded lottery, the V cut won at 5001 north)."""
    return {k: v for k, v in named.items() if k not in LANDFORM_WORD_KINDS} if any(k in BARRIER_WORDS for k in named) else named


def below(rooms, e, twin):
    """Whether twin edge `twin`'s rooms all stand under edge `e`'s first room, not at one floor (coarse_bodies.above(): more than FLOOR_AGREE; B5
    step 5, side_stand.py's one rule: a wall at another floor is no wall at this room's; the old half storey left a twin's wall 1.0 under a small
    room's floor to hold the side, the census saw the room open): a side along a lower room's lone wall is the room's own."""
    from bake.coarse_plan import plan_world as pw
    others = [rooms.get(r) for r in (twin.get("a"), twin.get("b")) if r and r not in (e.get("a"), e.get("b"))]
    return bool(others) and all(pw.above(rooms.get(e["a"]), o) for o in others)
