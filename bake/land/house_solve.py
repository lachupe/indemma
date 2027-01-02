"""A free-standing house drawn as a model (FEAT.271; docs/tasks/houses/plan.md): its rooms are rooms of the land until the land is made.

The rooms of a space whose hand line says `house_model` are drawn as an instance, so the shipped heights.json has no floor for them. Every stage
that makes the land still needs them: the solve's ways, the story passes' shifts (a room with no floor in one pass has no shift in the next, and
its neighbours took the step: 11360's lost +2.38 was 11357's fall of 2.38), the stamp, the tiles. So they stay ordinary rooms through all of it,
and leave() takes them out of the world's files in the join, just before the pads are cut: every other room keeps the floor it has without the
house. A house's pad is cut on that land, at the floor of its main way in (bake/planes/building_fronts.py), never at a node of the solve.
A space whose line also says `house_apart` was a place of its own before it took a model (a legend home, a miniature the rules made): its rooms were never rooms of the
land and stay out of the solve. Held, they would be new nodes on their map cells: the trial of 2026-11-24 moved 2,046 floors so (tools/house_waves.py stacked_on_land()).
A roof room that leads only down stands over the room under it, as the rules' L-4 stands it for a room of the world (stand_over())."""
from __future__ import annotations

from bake.inputs import core_claims, hand_layers
from bake.shared import grid, outer_crowns


def stand_over(rooms, held_rooms):
    """Each held room whose only way leads down to another held room on its storey stands over it (in place), as L-4 stands such a room of the
    world (an attic drawn beside its mill): once in a space the rule no longer moves it, and it would shape the cell beside the house."""
    for room in sorted(held_rooms):
        row = rooms.get(room) or {}
        ways = row.get("exits") or ()
        if len(ways) != 1 or ways[0][0] != "down":
            continue
        under = next((t for t in ways[0][1] if t in held_rooms and rooms[t]["z"] == row["z"]), None)
        if under is not None:
            row.update(x=rooms[under]["x"], y=rooms[under]["y"], z=rooms[under]["z"] + 1)


def stand_under(rooms, held_rooms):
    """Each of `held_rooms` whose only way leads up to another of them on its storey stands under it (in place): the place the rules' L-4 gave such a
    room while it was a room of the world. Only for a space whose hand line says `house_under`: a house already baked with its cellar beside it
    (the pilot's mill) keeps it there, so that no floor moves."""
    for room in sorted(held_rooms):
        row = rooms.get(room) or {}
        ways = row.get("exits") or ()
        if len(ways) != 1 or ways[0][0] != "up":
            continue
        over = next((t for t in ways[0][1] if t in held_rooms and rooms[t]["z"] == row["z"]), None)
        if over is not None:
            row.update(x=rooms[over]["x"], y=rooms[over]["y"], z=rooms[over]["z"] - 1)


def follow_front(rooms, held_rooms, space):
    front = rooms.get(space.get("front") or "") or {}
    was = front.get("mmapper")
    inside = [rooms[room] for room in sorted(held_rooms) if room in rooms]
    ground = {tuple(cell) for cell in space.get("footprint") or ()}
    if was is None or any("mmapper" in row or (row["x"], row["y"]) in ground for row in inside):
        return
    for row in inside:
        row["mmapper"] = (row["x"], row["y"], row["z"])
        row.update({axis: row[axis] + front[axis] - was[n] for n, axis in enumerate(("x", "y", "z"))})


def named(line, ids, field="rooms"):
    """The map ids of the rooms a hand line names in `field` (`map:<id>` as a spec writes it, or an overlay key, `ids` {key: map id})."""
    return {key[4:] if key.startswith("map:") else (ids or {}).get(key) for key in line.get(field) or ()} - {None}


HOUSE_FIELDS = ("house_model", "house_apart", "house_under", "house_join", "rooms")


def lines(layout=None):
    """{space id: its line's HOUSE_FIELDS} of the hand layer's spaces whose line says `house_model` or `house_join` (`layout`: the hand layer,
    default the shipped one): all held() takes of the layer."""
    said = (hand_layers.read("layout") if layout is None else layout).get("spaces") or {}
    return {id: {field: entry[field] for field in HOUSE_FIELDS if field in entry} for id, entry in sorted(said.items())
            if isinstance(entry, dict) and (entry.get("house_model") or entry.get("house_join"))}


def held(spaces, left_out, absent, layout=None, rooms=None, ids=None):
    """(the rooms that stay in the solve and shape the land, `spaces` without them (a space left with none is gone: the story and the land must
    not treat it as a place), `left_out` without those rooms): the rooms a hand line marks `house_model` names (`layout`: the hand layer, default the
    shipped one; `ids`: {overlay key: map id}), and the rooms a line's `house_join` gives its place, but those the knowledge layer has absent.
    Only the rooms the line names: a room the found layer puts in the house's space besides them (a loft the rules made a miniature of, reached
    from the house) was never a room of the land and stays out (16852 Inside the Barn: its five roof rooms, held, moved 26 floors by up to 4.8).
    A line that names none (the pilot's mill) holds its space's rooms. `rooms`: the map's, a roof room of a house stood over its house (stand_over())."""
    said = lines(layout)
    _marked, own = _named_by(said, spaces, ids)
    kept = (set().union(*own.values()) & set(left_out)) - set(absent) if own else set()
    return kept, *laid(kept, spaces, left_out, layout, rooms, ids)


def _named_by(said, spaces, ids):
    marked = {id for id, entry in said.items() if entry.get("house_model") and not entry.get("house_apart") and id in spaces}
    own = {id: (named(said[id], ids) or set(spaces[id]["rooms"])) & set(spaces[id]["rooms"]) for id in marked}
    for id, entry in said.items():
        if entry.get("house_join") and id in spaces:
            own[id] = own.get(id, set()) | (named(entry, ids, "house_join") & set(spaces[id]["rooms"]))
    return marked, own


def laid(kept, spaces, left_out, layout=None, rooms=None, ids=None):
    """held()'s spaces and `left_out` for the rooms `kept` it chose, and its moves of them in `rooms`: step 5 lays the rooms step 5h held so."""
    said = lines(layout)
    marked, own = _named_by(said, spaces, ids)
    if rooms is not None:
        for id in sorted(marked):
            follow_front(rooms, kept & own[id], spaces[id])
        stand_over(rooms, kept)
        for id in sorted(marked):
            if said[id].get("house_under"):
                stand_under(rooms, kept & own[id])
    rest = {id: dict(space, rooms=set(space["rooms"]) - own[id]) if id in own else space for id, space in spaces.items()}
    return {id: space for id, space in rest.items() if space["rooms"]}, set(left_out) - kept


def without(rows, rooms):
    """`rows` {room: ...} without the held `rooms`: what a pass that plans the world as the player sees it reads (the side plan)."""
    return {room: row for room, row in rows.items() if room not in rooms} if rooms else rows


def stamped_houses(spaces, realised):
    """These rooms keep their ordinary miniature pass. They leave only after their floors have shaped the land."""
    held = set()
    for key, site in outer_crowns.land_plots().items():
        if key not in spaces:
            continue
        space, room = spaces[key], site["room"]
        if space["rooms"] != {room} or space["front"] != site["front"] or tuple(realised.get(room, ())) != tuple(site["plot"]):
            raise ValueError(f"{key}: the surveyed miniature or its entrance moved")
        held.add(room)
    return held


def record(rooms, world_rooms, spaces, realised):
    """heights.json's note of the held rooms, for leave(): the rooms, and the cells they leave once they go (spaces.vacated_cells())."""
    rooms = set(rooms) | stamped_houses(spaces, realised)
    if not rooms:
        return {}
    from bake.inputs.spaces import vacated_cells
    return {"house_rooms": sorted(rooms, key=int), "house_vacated": [list(c) for c in sorted(vacated_cells(world_rooms, spaces, realised))]}


def clear_plots(rows, box, left):
    """Each yard's stand area in `rows` (heights.json `rooms`, in place) ends at the inner line of the plot its house keeps (`left`: the rooms that
    leave the land): nobody is stood inside the house. A point on the line itself stays the yard's. `inset` takes the points, so the room's block
    is the same. Returns the yards that gave points."""
    gave = []
    for site in outer_crowns.land_plots().values():
        row = rows.get(site["front"]) or {}
        if site["room"] not in left or not row.get("core"):
            continue
        west, south, wide, high, _level = site["plot"]
        side = "nesw".index(site["way"][0])
        where, span = (grid.east_cells, 0) if side % 2 else (grid.north_cells, 2)
        line, beyond = (south, west, south + high, west + wide)[side], 1 if side < 2 else -1
        first, past = row["core"][span:span + 2]
        keep = [i for i in range(first, past) if beyond * (where(box, i) - line) <= core_claims.EPS]
        if len(keep) == past - first:
            continue
        if not keep:
            raise ValueError(f"{site['front']}: the plot of {site['room']} leaves it no stand area")
        row["core"] = [*row["core"][:span], keep[0], keep[-1] + 1, *row["core"][span + 2:]]
        if row.get("inset"):
            row["inset"] = [n + (past - first - len(keep) if k == side else 0) for k, n in enumerate(row["inset"])]
        gave.append(site["front"])
    return sorted(gave)


def leave(world):
    """The held rooms' rows out of heights.json (in place, once), `vacated` taking the cells they left. The join calls it after every pass that
    holds the land at the rooms' floors and before the pads are cut (bake/planes/mouth_land.py), so each neighbour keeps the floor it has with no house
    there. The note of the rooms stays for drop_plates(). A world without the note is left as it is. Returns how many rooms left."""
    doc = world.load("heights.json")
    rooms = set(doc.get("house_rooms") or ())
    if not rooms or "house_vacated" not in doc:
        return 0
    doc["vacated"] = doc.pop("house_vacated")
    for room in rooms:
        doc["rooms"].pop(room, None)
    clear_plots(doc["rooms"], world.load("world.json")["box"], rooms)
    doc["overlaps"] = [row for row in doc.get("overlaps") or () if not rooms & {str(r) for r in row}]
    world.dump("heights.json", doc, end="\n", separators=(",", ":"))
    return len(rooms)


def drop_plates(world, surface):
    """The held rooms' plates out of `surface` (surface.json as the planes stage last writes it, in place) and the note out of heights.json: the
    join's passes read those plates to the end, so this is the last thing done to either."""
    doc = world.load("heights.json")
    rooms = doc.pop("house_rooms", None)
    if rooms is None:
        return
    for room in rooms:
        surface["plates"].pop(room, None)
    world.dump("heights.json", doc, end="\n", separators=(",", ":"))
