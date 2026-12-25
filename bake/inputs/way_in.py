"""A room the spaces cut off from the land, heard through the spaces' front rooms. A module of its own: the height solve runs it, and a window
hangs on every file whose code runs in its solve (bake/land/window_pieces.py)."""
from __future__ import annotations

WAY_IN_REACH = 3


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
