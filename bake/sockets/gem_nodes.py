"""An AWAY gem's bed as a node of the height solve (the sockets design note, docs/tasks/sockets/design.md 2.1 step 3; the user, 2026-11-22:
"the gem should stand where the reading says it is").

A gem whose rooms are all AWAY from it (an instance front in a cell of its own, gems_hand.json) has no room of its own in the solve: the rooms of
its space are left out of the land. Its bed is put into the solve as one pseudo room, a NODE, and the solve places it as it places every
room's floor, with the same machinery and no new math:
  - id socket_bed.bed_id() (the id the surface's bed plate takes), at the gem's cell (its listed cells' middle, else its away rooms'), on z 0;
  - its exits: the reverse of each way into the space from the world (the space's found.json portals, and the gem's exit table): a way `up`
    into the space makes the node's exit `down` to that room (the story's way up: a storey over it), `down` the other way, a compass walk a
    compass exit (the first solve's walked step and its limit); a CLIMB way stays a climb;
  - the readings: every room of the space stands in for the node (`stand_in`): the readings' facts (the ways' words: a fact between an entering
    room and a room of the space) and the hand's height statements (heights_hand.json HS) naming a room of the space name the node, and the
    entering room's slope words toward the way in are the node's edge (room_heights()'s `stand_in`); facts and statements between two rooms of
    the space name the node twice and drop out, as any a == b;
  - the relief prior: the solve's prior_of() at its cell, as every room's.
After the story's solve (bake.land.solve_stage()), strip() takes the nodes out of the rooms, the heights and the story again, so no later stage
meets a room that is not on the map; their floors go to heights.json `rooms[bed id]` ({"floor", "bed": gem id}) and to the surface stage,
where socket_bed.lay() lays the bed at it (level_source "solve"). A gem resolve() refuses, or one with a room on or atop it, adds no node; nor
does a row whose `level` is "way": its pad stands at the floor of its main way in (socket_bed.main_way_floor()), so it is no weight on the rooms
round it, whose floors stay what they are with no gem there (the tower mill in 117336's own cell pulled that room's floor down by 0.32)."""
from __future__ import annotations

from bake.shared import keys
from bake.sockets import socket_bed
from bake.shared import vocab
from bake.shared.common import WATERY

REVERSE = vocab.opposite(6)     # directions.json: a way into the space, reversed, is the node's exit back


def away_rows(rows):
    """The resolved gem rows (socket_bed.resolve()'s) whose rooms are all AWAY from the gem and that name a space."""
    return [s for s in rows if s.get("space") and s["rooms"] and all(place == "away" for place in s["rooms"].values()) and s.get("level") != "way"]


# An exit flag of the water's (a river's FLOW): never a bed's. A bed is land; the solve's rivers (room_heights(): `flows`, `flagged`) must
# never run through a node, which strip() takes out of the rooms before the land stage walks the rivers (MAPEDIT.562, landing s1122e
# 2026-11-22: the castle's space is also entered by the river under its bridge, 15662 west FLOW; the node took the FLOW exit, became a
# river room, and bake.land.land_stage() met its id after strip(): KeyError).
WATER_FLAGS = frozenset(("FLOW",))


def ways_into(s, space, rooms):
    """[(outside room, direction into the space, room of the space it leads to, flags)] of gem `s`: the space's portals (bake/inputs/spaces.py
    spaces_of(): {room, dir, to}) and the gem's exit table (room, direction), each way once, its flags the outside room's exit's less the
    water's (WATER_FLAGS). A way from a room of water (a river into the space, under a bridge) is the river's, not a way to the bed: left
    out (dropped_ways()); so is a way from a room not beside the gem's cells (beside())."""
    inside = set(space.get("rooms") or ())
    seen, out = set(), []
    wanted = [(p["room"], p["dir"]) for p in space.get("portals") or ()] + [(str(e["room"]), e["direction"]) for e in s.get("exits") or ()]
    for room, direction in wanted:
        if room not in rooms or room in inside or direction not in REVERSE or (room, direction) in seen or watery_way(rooms, room, direction) \
                or not beside(s, rooms[room]):
            continue
        for d, targets, flags in rooms[room]["exits"]:
            hit = next((t for t in targets if t in inside), None) if d == direction else None
            if hit is not None:
                seen.add((room, direction))
                out.append((room, direction, hit, [f for f in flags if f not in WATER_FLAGS]))
                break
    return out


NEAR = 1.5     # cells: a way into the space is a way to the bed only from a room this near one of the gem's cells


class StandIn(dict):
    """{room of a gem's space: its bed's node}. A fact between such a room and a room outside is the node's only when that outside room stands
    beside the gem (beside()): the Troll Caves' one node at their Maw took the height words of seven entrances up to 30 cells off, so a change at
    the Pool moved the Maw's mountain path by 36 units (2026-11-24). A far entrance's facts are its own way's, as ways_into() already says."""

    def __init__(self, rooms):
        super().__init__()
        self.rooms, self.gems = rooms, {}

    def seen_from(self, room, other):
        """What `room` is to a fact whose other end is `other`: its node, or itself when `other` is a room of the solve far from the gem."""
        node = self.get(room)
        if node is None:
            return room
        far = other in self.rooms and not beside(self.gems[node], self.rooms[other])
        return room if far else node


def seen_table(rooms, ids, stand_in):
    """{room: {target: the bed's node}} of every exit target of the rooms `ids` that is its gem's bed to that room (StandIn.seen_from())."""
    out = {}
    for i in ids:
        for _direction, targets, _flags in rooms[i]["exits"]:
            for t in targets:
                node = stand_in.seen_from(t, i)
                if node != t:
                    out.setdefault(i, {})[t] = node
    return out


def beside(s, room):
    """Whether `room` (x, y cells) stands beside gem `s`'s cells (within NEAR of one): a portal of its space from a room far away (Fornost's
    town entered from its ruins, 20 cells off; a river under a castle's bridge two cells off) is that room's way, not a way to the bed. A gem
    with no listed cells (a size centred on its rooms) takes every way."""
    cells = s.get("cells")
    if not cells or "x" not in room:
        return True
    return any(max(abs(float(room["x"]) - c[0]), abs(float(room["y"]) - c[1])) <= NEAR for c in cells)


def watery_way(rooms, room, direction):
    """Whether the way `direction` out of `room` is the water's: the room is water (WATERY, or under water), or the exit flows (WATER_FLAGS)."""
    if (rooms[room].get("terrain") or "") in WATERY or rooms[room].get("terrain") == "UNDERWATER":
        return True
    return any(d == direction and WATER_FLAGS & set(flags) for d, _targets, flags in rooms[room]["exits"])


def dropped_ways(s, space, rooms):
    """The ways into gem `s`'s space that ways_into() leaves out as the water's: [(outside room, direction)] (gem_fit.py prints them)."""
    inside = set(space.get("rooms") or ())
    wanted = [(p["room"], p["dir"]) for p in space.get("portals") or ()] + [(str(e["room"]), e["direction"]) for e in s.get("exits") or ()]
    out = []
    for room, direction in wanted:
        if room in rooms and room not in inside and direction in REVERSE and watery_way(rooms, room, direction) and (room, direction) not in out:
            out.append((room, direction))
    return out


def merged_space(s, spaces):
    """The space gem `s` is the outside of, as nodes() reads it ({"rooms", "portals"}): its `space`, with the rooms and portals of its `also`
    spaces joined (one model over two places: Fornost's town and its Old Castle); None where its space is not in `spaces`."""
    space = spaces.get(s["space"])
    if space is None or not s.get("also"):
        return space
    out = {"rooms": set(space.get("rooms") or ()), "portals": list(space.get("portals") or ())}
    for other in s["also"]:
        more = spaces.get(other) or {}
        out["rooms"] |= set(more.get("rooms") or ())
        out["portals"] += list(more.get("portals") or ())
    return out


def nodes(rows, spaces, rooms):
    """({bed id: the node's room record}, {room of a space: bed id}) for the AWAY gems of `rows` (socket_bed.resolve()'s) whose space is in
    `spaces` (bake/inputs/spaces.py: {space id: {"rooms", "portals"}}) and that are entered from at least one room of `rooms` (the solve's, the
    space's own left out: a room of the space the solve holds stands for itself)."""
    out, stand_in = {}, StandIn(rooms)
    for s in away_rows(rows):
        space = merged_space(s, spaces)
        ways = ways_into(s, space, rooms) if space else []
        if not ways:
            continue
        bid = socket_bed.bed_id(s["id"])
        if s.get("cells"):
            x = sum(c[0] for c in s["cells"]) / len(s["cells"])
            y = sum(c[1] for c in s["cells"]) / len(s["cells"])
        else:
            away = [i for i in s["rooms"] if i in rooms]
            x = sum(rooms[i]["x"] for i in away) / len(away)
            y = sum(rooms[i]["y"] for i in away) / len(away)
        main = next((str(e["room"]) for e in s.get("exits") or () if e.get("main") and str(e["room"]) in rooms), ways[0][0])
        terrain = rooms[main].get("terrain") or "FIELD"
        if terrain in WATERY or terrain == "UNDERWATER":
            terrain = "FIELD"
        out[bid] = {"name": "", "desc": "", "server": "", "terrain": terrain, "x": x, "y": y, "z": 0, "area": rooms[main].get("area", ""),
                    "exits": [(REVERSE[d], [r], flags) for r, d, _to, flags in ways], "bed": s["id"], "space": s["space"]}
        stand_in.gems[bid] = s
        for i in space.get("rooms") or ():
            if str(i) not in rooms:         # (a room of the space the solve stands on the land itself, FEAT.118, is its own)
                stand_in[str(i)] = bid
    return out, stand_in


def enter(rooms, spaces, body, left_out, log):
    """bake.land.solve_stage()'s step before the story: the hand's gem rows resolved as the surface resolves them, their AWAY gems' nodes
    added to `rooms` (in place). Returns (nodes, stand_in, the solve's body: `body` and the nodes)."""
    from bake.inputs import hand_layers
    rows, _refused = socket_bed.resolve(hand_layers.gems(), keys.room_index(rooms),
                                        socket_bed.gem_pieces())
    found, stand_in = nodes(rows, spaces, {i: r for i, r in rooms.items() if i in body and i not in left_out})
    rooms.update(found)
    log("  %d gems' beds are nodes of the solve (%d rooms of their spaces stand in for them)" % (len(found), len(stand_in)))
    return found, stand_in, set(body) | set(found)


def rekey_facts(readings, stand_in):
    """The readings' facts (load_reading_facts()) with every room of a gem's space named as its node (in place); a fact the node now names at
    both ends drops out in the solve as any a == b, and one between a room of the space and a room outside far from the gem leaves the list
    (StandIn.seen_from(): it is that far way's, and the space's rooms are in no solve). Returns `readings`."""
    if not readings or not readings.get("facts"):
        return readings
    kept = []
    for fact in readings["facts"]:
        a, b = stand_in.seen_from(fact["a"], fact["b"]), stand_in.seen_from(fact["b"], fact["a"])
        if a == fact["a"] and a in stand_in or b == fact["b"] and b in stand_in:
            continue
        fact["a"], fact["b"] = a, b
        kept.append(fact)
    readings["facts"] = kept
    return readings


def rekey_statement(entry, stand_in):
    """A hand height statement (story_hand()'s valid entry) with the rooms of a gem's space named as its node: a copy with `rooms` re-keyed
    and `named` the rooms it named, or `entry` itself when it names none, or None when it names one node twice (no relation left). A
    statement that sets a storey (`storey` true, kind storey) is the space's own and is not moved onto the node."""
    if not stand_in or entry.get("kind") == "storey" or entry.get("storey"):
        return entry
    rooms = [stand_in.get(r, r) for r in entry["rooms"]]
    if rooms == entry["rooms"]:
        return entry
    if len(set(rooms)) != len(rooms):
        return None
    return dict(entry, rooms=rooms, named=list(entry["rooms"]))


def rekey_statements(statements, refused, stand_in):
    """story_begin()'s (valid, refused) statements with rekey_statement() applied: one naming a single node twice is refused."""
    if not stand_in:
        return statements, refused
    moved = [(entry, rekey_statement(entry, stand_in)) for entry in statements]
    return ([new for _old, new in moved if new is not None],
            refused + [dict(old, held=False, why="one gem's bed twice") for old, new in moved if new is None])


def strip(found, rooms, height, neighbours, solve, story):
    """Takes the nodes `found` (nodes()'s) out of the solve's state again, after the story's solve (in place): the rooms, the heights, the
    first solve's copy, the neighbours, the limits and the story's links, needs and edges. A statement moved onto a node is judged here on
    the solved heights (story_finish() reads floors of the map's rooms only). Returns {bed id: {"floor", "bed"}}, heights.json's rows."""
    if not found:
        return {}
    gone = set(found)
    forget_story(gone, height, story, "a gem's bed")
    out = {b: {"floor": round(float(height.pop(b)), 3), "bed": found[b]["bed"]} for b in sorted(gone, key=int) if b in height}
    for b in gone:
        rooms.pop(b, None)
    forget_solve(gone, neighbours, solve)
    return out


def forget_story(gone, height, story, why):
    """The rooms `gone` out of the story's links, needs and edges (in place), a statement naming one judged first on the solved heights
    (story_finish() reads floors of the map's rooms only); `why` is what such a statement says it was held by."""
    from bake.shared.story_levels import STORY_LEVEL_TOLERANCE, STORY_STEP_DEFAULT, STORY_TOLERANCE
    if story is not None:
        for row in story["statements"]:
            if row.get("named") and row.get("held") is None and gone & set(row["rooms"]) and all(r in height for r in row["rooms"]):
                ends = [height[r] for r in row["rooms"]]
                if row["kind"] == "above":
                    by = float(row["by_at_least"]) if row["by_at_least"] is not None else STORY_STEP_DEFAULT
                    row.update(held=ends[0] - ends[1] >= by - STORY_TOLERANCE, got=round(ends[0] - ends[1], 3))
                else:
                    row.update(held=max(ends) - min(ends) <= STORY_LEVEL_TOLERANCE, got=round(max(ends) - min(ends), 3))
                row["why"] = why if row["held"] else "rounds"
        for key in ("world", "land"):
            story[key] = story[key] - gone
        for key in ("links", "enforced"):
            story[key] = [link for link in story[key] if link["upper"] not in gone and link["lower"] not in gone]
        story["needs"] = {k: v for k, v in story["needs"].items() if not gone & set(k)}
        story["cycle"] = {k for k in story["cycle"] if not gone & set(k)}
        story["statement_edges"] = [e for e in story["statement_edges"] if e[0] not in gone and e[1] not in gone]
        story["unions"] = [g for g in ([r for r in g if r not in gone] for g in story["unions"]) if len(g) > 1]
        for key in ("solved", "held_why", "cluster_of"):
            for b in gone:
                (story.get(key) or {}).pop(b, None)


def forget_solve(gone, neighbours, solve):
    """The rooms `gone` out of the first solve's state (in place): its copy of the heights, the neighbours, the limits, the rivers."""
    for b in gone:
        neighbours.pop(b, None)
        (solve.get("first") or {}).pop(b, None)
    for i in list(neighbours):
        if any(j in gone for j, _, _ in neighbours[i]):
            neighbours[i] = [n for n in neighbours[i] if n[0] not in gone]
    if solve.get("limits"):
        solve["limits"] = [lim for lim in solve["limits"] if lim[0] not in gone and lim[1] not in gone]
    for key in ("flows", "flagged"):          # (a node never joins a river, ways_into(); kept clean here as well: the land stage walks these)
        if solve.get(key):
            solve[key] = [pair for pair in solve[key] if pair[0] not in gone and pair[1] not in gone]


def floors_of(heights_doc):
    """{bed id: floor} of a heights.json document's node rows (strip()'s: a row with `bed`)."""
    return {k: float(v["floor"]) for k, v in (heights_doc.get("rooms") or {}).items() if isinstance(v, dict) and v.get("bed") and "floor" in v}


def give_levels(sockets, floors):
    """Each resolved socket (in place) whose bed has a solved floor in `floors` ({bed id: floor}) gets it as `solved_level`, which
    socket_bed.lay() takes for an away gem (level_source "solve"). Returns how many."""
    n = 0
    for s in sockets:
        f = floors.get(socket_bed.bed_id(s["id"]))
        if f is not None:
            s["solved_level"] = float(f)
            n += 1
    return n
