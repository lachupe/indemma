"""What the spaces tell the height solve of the land: a room they cut off from it is heard through their front rooms, and the doors of one
space follow the land between them. A module of its own: the height solve runs it, and a window hangs on every file whose code runs in its solve
(bake/land/window_pieces.py)."""
from __future__ import annotations

import collections
import itertools

WAY_IN_REACH = 3
DOOR_REACH = 16
DOOR_WEIGHT = 2.0


def door_pairs(rooms, inside, spaces):
    """The pairs (a, b), a < b, of the doors of one space, a door being a room of `inside` with an exit into the space, the two drawn within
    DOOR_REACH cells."""
    space_of = collections.defaultdict(list)
    for sid in sorted(spaces):
        for r in spaces[sid]["rooms"]:
            space_of[r].append(sid)
    doors = collections.defaultdict(set)
    for i in inside:
        for _direction, targets, _flags in rooms[i]["exits"]:
            for t in targets:
                for sid in space_of.get(t, ()):
                    doors[sid].add(i)
    return sorted({(a, b) for found in doors.values() for a, b in itertools.combinations(sorted(found), 2)
                   if max(abs(rooms[a]["x"] - rooms[b]["x"]), abs(rooms[a]["y"] - rooms[b]["y"])) <= DOOR_REACH})


def tie_doors(heard, pairs, ground, silent, edges):
    """`heard` {room: [(neighbour, rise, weight)]} with each of `pairs` added: the two doors want to stand as far apart as the land `ground`
    under them. A pair an exit joins (`edges`) keeps what the exit says, and a silent room is tied to none."""
    tied = {i: list(heard[i]) for i in ground}
    for a, b in pairs:
        if a in tied and b in tied and a not in silent and b not in silent and (a, b) not in edges:
            tied[a].append((b, ground[b] - ground[a], DOOR_WEIGHT))
            tied[b].append((a, ground[a] - ground[b], DOOR_WEIGHT))
    return tied


def way_in_of(spaces):
    """{room of a space: the space's front room} of spaces_of()'s spaces: the front room stands for the space on the land. A room in two
    spaces takes the front of the one whose id sorts last, whatever order the spaces come in."""
    return {r: spaces[sid]["front"] for sid in sorted(spaces) if spaces[sid].get("front") for r in spaces[sid]["rooms"]}


def cut_off_ways(rooms, inside, way_in):
    """The ways of the rooms of `inside` that the spaces cut off from it, every exit of the room leading into a space the land leaves out, heard
    through each space's front room (way_in_of()) where it stands within WAY_IN_REACH cells: {room: [(direction, front room, flags)]}. One rule
    for the solve (room_heights()) and the story (story_links()). A room any exit joins to `inside` has none."""
    out = {}
    for i in inside if way_in else ():
        room = rooms[i]
        if any(t in inside and t != i for _d, targets, _f in room["exits"] for t in targets):
            continue
        for direction, targets, flags in room["exits"]:
            for t in targets:
                j = way_in.get(t)
                if j in inside and j != i and max(abs(rooms[j]["x"] - room["x"]), abs(rooms[j]["y"] - room["y"])) <= WAY_IN_REACH:
                    out.setdefault(i, []).append((direction, j, flags))
    return out
