
import json
import os

from bake.room_rules.side_records.frame_rect import lattice_rect
from bake.shared import code_ran, meet, vocab
from bake.shared.common import PROJECT

WAY_KINDS = ("opening", "drawn", "open")
OPPOSITE = vocab.opposite(4)
ROOF_WALKS = "data/house_kit/roof_walks.json"


def on_a_side(e):
    return bool(e.get("b")) and e.get("kind") in WAY_KINDS and e.get("dir_a") in OPPOSITE


def between(e, frame_of):
    return on_a_side(e) and frame_of.get(e["a"], "") != frame_of.get(e["b"], "")


def two_storeys(e, frame_of, rows):
    a, b = e["a"], e["b"]
    return frame_of.get(a, "") != "" and a in rows and b in rows and int(rows[a][4]) != int(rows[b][4])


def world_storeys_apart(e, frame_of, off=frozenset()):
    a, b = e["a"], e["b"]
    return frame_of.get(a, "") == "" and frame_of.get(b, "") == "" and (a in off) != (b in off)


def line_of(room, side):
    x0, y0, x1, y1 = room["rect"] if "rect" in room else (room["x"], room["y"], room["x"] + 1, room["y"] + 1)
    return {"north": (y1, x0, x1), "south": (y0, x0, x1), "east": (x1, y0, y1), "west": (x0, y0, y1)}[side]


def share_a_line(room, side, other, other_side):
    (at, lo, hi), (there, low, high) = line_of(room, side), line_of(other, other_side)
    facing = (side in ("north", "south")) == (other_side in ("north", "south"))
    return facing and meet.on_one_line(at, there) and min(hi, high) - max(lo, low) > 0


def open_a_storey_apart(e, rows):
    a, b = e["a"], e["b"]
    if e.get("way_kind") != "open" or e.get("door") or e.get("portal") or not (e.get("kit_a") or e.get("kit_b")):
        return False
    if a not in rows or b not in rows or abs(int(rows[a][4]) - int(rows[b][4])) != 1:
        return False
    return share_a_line({"rect": lattice_rect(rows[a])}, e["dir_a"], {"rect": lattice_rect(rows[b])}, e.get("dir_b") or OPPOSITE[e["dir_a"]])


def long_lone(e, world, rows, off=frozenset()):
    def place(rid):
        if rid in rows:
            return {"rect": lattice_rect(rows[rid])}
        return None if rid in off else (world.get("rooms") or {}).get(rid)
    a, b = place(e["a"]), place(e["b"])
    return a is not None and b is not None and not share_a_line(a, e["dir_a"], b, e.get("dir_b") or OPPOSITE[e["dir_a"]])


def far_jump(e, world, rows, off=frozenset()):
    if not e.get("one_way") or e.get("exit_a") == e.get("exit_b") or e.get("kind") != "drawn" or e.get("through"):
        return False
    return long_lone(e, world, rows, off)


@code_ran.memo()
def walked_roofs():
    with open(os.path.join(PROJECT, ROOF_WALKS), encoding="utf-8") as fh:
        return frozenset(row["room"] for row in json.load(fh)["rooms"].values())


def from_walked_roof(e, k):
    """Whether way `e` arrives on its face `k` ("a" or "b") from a walked roof (data/house_kit/roof_walks.json): a one-way climb or fall down off the
    roof, its room the other face's. Nothing leads in from that face, so the face is laid as the plain closed wall it would be with no way."""
    o = "b" if k == "a" else "a"
    return bool(e.get("one_way")) and bool(e.get("exit_" + o)) and not e.get("exit_" + k) and str(e[o]) in walked_roofs() and str(e[k]) not in walked_roofs()


def apart(e, frame_of, rows, world, off=frozenset()):
    return on_a_side(e) and (between(e, frame_of) or two_storeys(e, frame_of, rows) or world_storeys_apart(e, frame_of, off)
                             or long_lone(e, world, rows, off) or far_jump(e, world, rows, off))
